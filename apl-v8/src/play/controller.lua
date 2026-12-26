local P=require("play.protocol")
local Raid=require("play.raid")
local Story=require("play.story")
local Infinity=require("play.infinity")
local Rush=require("play.boss_rush")
local World=require("play.world_boss")
local Battle=require("play.battle")
local C={}
local TIMEOUT=12
local SIDE_RETRY=300
local function signature(s)
    if not s then return "unknown" end
    return table.concat({tostring(s.screen),tostring(s.battle),tostring(s.boss),tostring(s.difficulty),
        tostring(s.world),tostring(s.stage),tostring(s.speed),tostring(s.canNavigate),
        tostring(s.canSpeed),tostring(s.canReturnPlay),tostring(s.returnAvailable)},"|")
end
function C.new(host,nav,getConfig,save,log)
    local self={status="Blocked",reason="No approved game bridge",battle="unknown",
        task=nil,pending=nil,flow=nil,failedKey=nil,rushRetry=0,worldRetry=0,
        worldAwaitNotReady=false,seenRush=nil,seenWorld=false,configKey=nil}
    local function status(state,reason)
        reason=reason or ""
        if self.status~=state or self.reason~=reason then
            self.status,self.reason=state,reason
            log:add("Play",state,state=="Confirmed" and "success" or "info",reason)
        end
    end
    local function release()
        if self.pending then nav:release(self.pending.lease) end
        self.pending=nil
    end
    local function clear()
        release(); self.flow=nil; self.task=nil
    end
    local function deferSide(kind,now,reason)
        if kind=="Boss Rush" then
            local delay=getConfig().rushRetryMinutes*60
            self.rushRetry=now+delay
            save("rushRetryUntil",host.wall()+delay)
        elseif kind=="World Boss" then
            self.worldRetry=now+SIDE_RETRY
            save("worldRetryUntil",host.wall()+SIDE_RETRY)
        end
        clear()
        status("Blocked",kind.." entry deferred: "..reason)
    end
    local function fail(kind,now,key,reason)
        if kind=="Boss Rush" or kind=="World Boss" then deferSide(kind,now,reason)
        else clear(); self.failedKey=key; status("Failed",reason) end
    end
    function self:pause()
        if self.flow or self.pending then clear(); status("Blocked","Manual mode") end
    end
    function self:stop()
        clear(); self.failedKey=nil; self.configKey=nil
    end
    function self:retry()
        clear(); self.failedKey=nil
        status("Requested","Manual retry requested")
    end
    local function observe()
        if not host.play or type(host.play.observe)~="function" then return nil,"No approved game bridge" end
        local ok,s=pcall(host.play.observe)
        if not ok or not P.valid(s) then return nil,"Game state unverified" end
        return s
    end
    local function plan(kind,s,c)
        if kind=="Raid" then return Raid.plan(s,c)
        elseif kind=="Story" then return Story.plan(s,c)
        elseif kind=="Infinity" then return Infinity.plan(s)
        elseif kind=="Boss Rush" then return Rush.plan(s)
        elseif kind=="World Boss" then return World.plan(s)
        elseif kind=="Back to Battle" then return Battle.returnPlan(s)
        elseif kind=="Battle Speed" then return Battle.speedPlan(s,c) end
    end
    function self:step(now,paused)
        if paused then
            if self.flow or self.pending then clear(); status("Blocked","Manual mode") end
            return
        end
        local c=getConfig()
        local configKey=table.concat({c.main,c.boss,c.difficulty,c.storyWorld,c.storyStage,c.bossRush and 1 or 0,
            c.worldBoss and 1 or 0,c.speed,c.rushMinutes},"|")
        if self.configKey and self.configKey~=configKey then clear(); self.failedKey=nil end
        self.configKey=configKey
        local s,err=observe()
        if not s then
            if self.pending and now>=self.pending.deadline then
                fail(self.flow,now,self.pending.key,"Observation timed out")
            elseif not self.pending then clear(); status("Blocked",err) end
            self.battle="unknown"
            return
        end
        self.battle=s.battle
        if s.battle=="bossRush" then
            self.seenRush={id=s.battleId}
        elseif self.seenRush then
            local id=self.seenRush.id
            if id~=nil and s.rushResultId==id and s.rushResult=="completed" then
                save("rushLast",host.wall())
                save("rushRetryUntil",0)
                log:add("Boss Rush","completed","success","Game result confirmed")
            else
                local delay=c.rushRetryMinutes*60
                self.rushRetry=now+delay
                save("rushRetryUntil",host.wall()+delay)
                log:add("Boss Rush","result","unconfirmed","Retry in "..c.rushRetryMinutes.." min",delay)
            end
            self.seenRush=nil
        end
        if s.battle=="worldBoss" then self.seenWorld=true
        elseif self.seenWorld then self.seenWorld=false; self.worldAwaitNotReady=true end
        if s.worldReady==false then self.worldAwaitNotReady=false end
        local key=configKey.."|"..signature(s)
        if self.pending then
            local p=self.pending
            local ok,confirmed=pcall(p.action.check,s)
            if ok and confirmed then
                nav:confirm(p.lease,p.action.expected)
                release()
                status("Confirmed",p.action.name.." observed")
                if s.battle~="none" and s.battle~="paused" then self.flow=nil; self.task=nil end
            elseif s.battle~="none" and s.battle~="paused" and self.flow~="Battle Speed" then
                fail(self.flow,now,p.key,"Battle observed without matching target evidence")
                return
            elseif now>=p.deadline then
                fail(self.flow,now,p.key,p.action.name.." unconfirmed")
                return
            else return end
        end
        -- Never leave an active battle to start a different mode.
        local fighting=s.battle~="none" and s.battle~="paused"
        if fighting then
            clear()
            self.flow="Battle Speed"
            local action,why=Battle.speedPlan(s,c)
            if not action then
                self.flow=nil; self.task=nil
                if why then status("Blocked",why)
                elseif s.battle=="raid" and c.main=="Raid" and (s.battleBoss~=c.boss
                    or (c.difficulty~="KEEP" and s.battleDifficulty~=c.difficulty)) then
                    status("Blocked","Raid active; selected boss or difficulty unverified")
                elseif s.battle=="story" and c.main=="Story" and (s.battleWorld~=c.storyWorld or s.battleStage~=c.storyStage) then
                    status("Blocked","Story active; selected stage unverified")
                else status("Confirmed",s.battle.." battle observed") end
                return
            end
        elseif s.battle=="paused" and s.returnAvailable==true then
            self.flow="Back to Battle"
        elseif not self.flow then
            local wall=host.wall()
            if P.canRequest(s) and Rush.ready(s,c,wall,0) and now>=self.rushRetry and host.wall()>=(c.rushRetryUntil or 0) then
                self.flow="Boss Rush"
            elseif P.canRequest(s) and not self.worldAwaitNotReady and World.ready(s,c,self.worldRetry,now) and host.wall()>=(c.worldRetryUntil or 0) then
                self.flow="World Boss"
            elseif c.main~="OFF" and s.battle=="none" then self.flow=c.main end
        end
        local kind=self.flow
        self.task=kind
        if not kind then
            status("Blocked",s.battle=="paused" and "Battle paused; return unavailable" or "No main mode selected")
            return
        end
        if self.failedKey==key.."|"..kind then return end
        local action,why=plan(kind,s,c)
        if not action and s.canReturnPlay==true and s.screen~="play" and s.battle=="none" and kind~="Battle Speed" and kind~="Back to Battle" then
            action=P.action("returnPlay",{},"play",P.screen("play"),"Return to PLAY")
        end
        if not action then
            if kind=="Boss Rush" or kind=="World Boss" then deferSide(kind,now,why or "No supported step")
            else status("Blocked",why or "No supported step") end
            return
        end
        local can=P.canRequest(s) or (kind=="Back to Battle" and s.battle=="paused" and s.returnAvailable==true and s.canNavigate==true)
            or (kind=="Battle Speed" and s.canSpeed==true and fighting)
        if not can then
            if kind=="Boss Rush" or kind=="World Boss" then deferSide(kind,now,"Navigation unavailable")
            else status("Blocked","Game input unavailable: "..action.hint) end
            return
        end
        local lease=nav:acquire("Play/"..kind,action.expected)
        if not lease then status("Blocked","Navigation owned by another module"); return end
        local requested=false
        if host.play and type(host.play.request)=="function" then
            local ok,result=pcall(host.play.request,action.name,action.args,s)
            requested=ok and result=="requested"
        end
        if not requested then
            nav:release(lease)
            if kind=="Boss Rush" or kind=="World Boss" then deferSide(kind,now,"Manual confirmation required")
            else
                self.failedKey=key.."|"..kind
                status("Blocked","Manual confirmation: "..action.hint)
            end
            return
        end
        self.pending={lease=lease,action=action,deadline=now+TIMEOUT,key=key.."|"..kind}
        status("Requested",action.name.." awaiting "..action.expected)
    end
    function self:model(now)
        local c=getConfig()
        local wall=host.wall()
        return {battle=self.battle,task=self.task or "none",status=self.status,reason=self.reason,
            rushCooldown=c.rushLast>0 and math.max(0,c.rushLast+c.rushMinutes*60-wall) or 0,
            rushRetry=math.max(0,math.ceil(self.rushRetry-now),(c.rushRetryUntil or 0)-wall),
            worldCooldown=math.max(0,math.ceil(self.worldRetry-now),(c.worldRetryUntil or 0)-wall)}
    end
    return self
end
return C
