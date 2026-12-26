local P=require("support.protocol")
local Journal=require("support.journal")
local Rewards=require("support.rewards")
local Food=require("support.food")
local Guild=require("support.guild")
local Events=require("support.events")
local C={}
local groups={"rewards","craft","eat","guild","pixelmas"}
local label={rewards="Rewards",craft="Food Craft",eat="Food Eat",guild="Guild",pixelmas="Pixelmas"}
function C.new(host,nav,getConfig,save,userId,log)
    local journal=Journal.new(host.store,host.encode,host.decode,userId)
    local self={states={},next={},ended=false,lease=nil,leaseUntil=0,reconcile=false}
    local function report(group,state,reason)
        local old=self.states[group]
        if not old or old.status~=state or old.reason~=reason then
            self.states[group]={status=state,reason=reason}
            log:add(label[group],state,state=="Confirmed" and "success" or "info",reason)
        end
    end
    local function release()
        if self.lease then nav:release(self.lease); self.lease=nil end
    end
    local function observe(group)
        if not host.support then return nil end
        local ok,s=pcall(host.support.observe,group)
        if ok and type(s)=="table" then return s end
    end
    local function enabled(g,c)
        if g=="rewards" then return c.rewards or c.vip end
        if g=="craft" then return c.craft end
        if g=="eat" then return c.eat end
        if g=="guild" then return c.guildQuests or c.guildBoard end
        return c.pixelmasClaim
    end
    local function dueKey(g)
        return ({rewards="rewardDue",craft="foodDue",eat="eatDue",guild="guildDue",pixelmas="pixelmasDue"})[g]
    end
    local function minutes(g,c)
        if g=="rewards" then return c.rewardMinutes end
        if g=="craft" or g=="eat" then return c.foodMinutes end
        if g=="guild" then return c.guildMinutes end
        return 15
    end
    local function setDue(g,wall,delay)
        local key=dueKey(g)
        return save(key,math.min(4102444800,wall+delay))
    end
    local function failed(g,now,wall,reason)
        local delay=g=="guild" and 300 or 60
        self.next[g]=now+delay
        if g=="guild" then save("guildRetryUntil",math.min(4102444800,wall+delay)) end
        report(g,"Blocked",reason)
    end
    local function plan(g,s,c)
        if g=="rewards" then return Rewards.plan(s,c)
        elseif g=="craft" then return Food.craft(s,c)
        elseif g=="eat" then return Food.eat(s,c)
        elseif g=="guild" then return Guild.plan(s,c)
        else return Events.plan(s) end
    end
    function self:begin()
        self.ended=false
        local r,_,err=journal:load()
        self.reconcile=r and r.status=="pending" or false
        if not r then report("rewards","Blocked",err or "Journal unavailable") end
    end
    function self:pause() release() end
    function self:stop() release() end
    function self:model()
        local out={}
        for _,g in ipairs(groups) do
            out[g]=self.states[g] or {status="Waiting",reason="Not checked"}
        end
        return out
    end
    function self:check()
        self.next={}; self.ended=false
    end
    function self:step(now,paused,allowWork,settingsReady,fighting)
        if paused then release(); return end
        if self.lease and now>=self.leaseUntil then release() end
        local wall=host.wall()
        if self.reconcile then
            if not allowWork then release() end
            local r,raw,err=journal:load()
            if not r then release(); report("rewards","Blocked",err or "Journal unavailable"); return end
            if r.status~="pending" then self.reconcile=false; release(); return end
            local result=P.receipt(observe(r.group),r)
            if not result then report(r.group,"Blocked","Result unconfirmed; request retained"); return end
            release()
            if result=="completed" then
                if r.group=="craft" or r.group=="eat" then
                    if not setDue(r.group,r.createdAt,minutes(r.group,getConfig())*60) then
                        report(r.group,"Blocked","Cooldown save failed"); return
                    end
                end
                report(r.group,"Confirmed","Matching game receipt verified")
            else
                failed(r.group,now,wall,"Game rejected request")
                -- Persist a cooldown before clearing a verified rejection.
                if not setDue(r.group,wall,r.group=="guild" and 300 or 60) then return end
            end
            local done={}
            for _,v in ipairs(r.done) do done[#done+1]=v end
            if result=="completed" and r.group~="craft" and r.group~="eat" then
                if #done>=512 then report(r.group,"Blocked","Claim journal capacity reached"); return end
                done[#done+1]={group=r.group,target=r.target}
            end
            local ok,why=journal:replace(raw,{schema=1,status="idle",sequence=r.sequence,done=done})
            if not ok then report(r.group,"Blocked",why); return end
            self.reconcile=false
            self.next[r.group]=now+1
            return
        end
        if not allowWork then return end
        local c=getConfig()
        if settingsReady==false then
            for _,g in ipairs(groups) do
                if enabled(g,c) then report(g,"Blocked","Settings persistence unverified") end
            end
            return
        end
        for _,g in ipairs(groups) do
            if enabled(g,c) and not (g=="pixelmas" and self.ended)
                and now>=(self.next[g] or 0) and wall>=(c[dueKey(g)] or 0)
                and (g~="guild" or wall>=c.guildRetryUntil) then
                if not host.support then
                    report(g,"Blocked","No approved game bridge")
                else
                    local s=observe(g)
                    if g=="pixelmas" and type(s)=="table" and s.ended==true and P.text(s.stateId) then
                        self.ended=true; report(g,"Unavailable","Pixelmas ended")
                    elseif not P.ready(s) then failed(g,now,wall,"Game state or list unverified")
                    elseif fighting and s.nonNavigating~=true then
                        self.next[g]=now+5
                        report(g,"Waiting","Battle active; non-navigation capability unverified")
                    else
                        -- Suppress already confirmed claim instances while the game still lists them.
                        local record,raw,jerr
                        local originalOffers=s.offers
                        if g=="rewards" or g=="guild" or g=="pixelmas" then
                            record,raw,jerr=journal:load()
                            if not record then report(g,"Blocked",jerr or "Journal unavailable"); return end
                            if record.status=="pending" then self.reconcile=true; return end
                            if type(s.offers)=="table" then
                                local seen,filtered={},{}
                                for _,v in ipairs(record.done) do
                                    if v.group==g then seen[v.target]=true end
                                end
                                for _,o in ipairs(s.offers) do
                                    if type(o)=="table" and not seen[o.id] then filtered[#filtered+1]=o end
                                end
                                local copy={}
                                for k,v in pairs(s) do copy[k]=v end
                                copy.offers=filtered
                                s=copy
                            end
                        end
                        local action,why,done,ended=plan(g,s,c)
                        if ended then self.ended=true; report(g,"Unavailable",why)
                        elseif not action then
                            if done then
                                if setDue(g,wall,minutes(g,c)*60) then
                                    self.next[g]=now+minutes(g,c)*60
                                    report(g,"Waiting",why)
                                else failed(g,now,wall,"Cooldown save failed") end
                            else failed(g,now,wall,why or "Action unverified") end
                        else
                            local r,err=record,nil
                            if not r then r,raw,err=journal:load() end
                            if not r then report(g,"Blocked",err or "Journal unavailable"); return end
                            if r.status=="pending" then self.reconcile=true; return end
                            local lease=nav:acquire("Support/"..g,action.name)
                            if not lease then report(g,"Blocked","Navigation owned by another module"); return end
                            local done={}
                            -- Remove claim IDs only when a complete current list no longer contains them.
                            local present={}
                            if type(originalOffers)=="table" then
                                for _,o in ipairs(originalOffers) do if type(o)=="table" and o.id then present[o.id]=true end end
                            end
                            for _,v in ipairs(r.done) do
                                if v.group~=g or present[v.target] then done[#done+1]=v end
                            end
                            if #done>=512 then nav:release(lease); report(g,"Blocked","Claim journal capacity reached"); return end
                            local seq=r.sequence+1
                            local pending={schema=1,status="pending",sequence=seq,done=done,id=userId..":support:"..seq,
                                group=g,name=action.name,target=action.target,quantity=action.quantity,
                                beforeState=s.stateId,createdAt=wall}
                            local ok,whyWrite=journal:replace(raw,pending)
                            if not ok then nav:release(lease); report(g,"Blocked",whyWrite); return end
                            self.reconcile=true
                            self.lease,self.leaseUntil=lease,now+12
                            local sent,result=pcall(host.support.request,{id=pending.id,group=g,name=pending.name,
                                target=pending.target,quantity=pending.quantity,beforeState=pending.beforeState})
                            if sent and result=="requested" then
                                if s.nonNavigating==true then release() end
                                report(g,"Requested","Awaiting game receipt")
                            else release(); report(g,"Blocked","Submission unconfirmed; request retained") end
                            return
                        end
                    end
                end
            end
        end
    end
    return self
end
return C
