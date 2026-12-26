local Settings=require("core.settings")
local Lifecycle=require("core.lifecycle")
local Scheduler=require("core.scheduler")
local Manual=require("core.manual")
local Navigation=require("core.navigation")
local Log=require("core.log")
local Graphics=require("core.graphics")
local Play=require("play.controller")
local Summon=require("summon.controller")
local Support=require("support.controller")
local Data=require("data.controller")
local Mode=require("data.mode")
local A={version="8.0.0-phase6.1-dev"}
function A.new(host,userId)
    assert(host and host.clock and host.wall and host.connectFrame,"host required")
    local log=Log.new(host.wall,A.version,200)
    local store=host.store
    -- Codec belongs to the host. Storage is explicitly supplied and must be development-only.
    local wrapped
    if store then
        wrapped={read=store.read,write=store.write,readLegacy=store.readLegacy,encode=host.encode,decode=host.decode}
    end
    local settings=Settings.new(wrapped,userId)
    local loadResult=settings:load()
    log:add("Settings","load","info",loadResult)
    if store and settings.dirty then
        local ok,err=settings:save()
        if not ok then log:add("Settings","migration save","failure",err) end
    end
    local settingsVerified=loadResult=="loaded" or (settings.dirty==false and not settings.writeBlocked and store~=nil)
    local manual=Manual.new(settings.data.manualMinutes,settings.data.idleSeconds)
    local nav=Navigation.new()
    local life=Lifecycle.new(function(err) log:add("Lifecycle","dispose","failure",err) end)
    local scheduler=Scheduler.new(function(id,err) log:add(id,"task","failure",err) end)
    local view,graphics
    local lastRender
    local self={settings=settings,manual=manual,navigation=nav,log=log}
    local function save()
        local ok,err=settings:save()
        settingsVerified=ok==true
        if not ok then log:add("Settings","save","failure",err) end
        return ok
    end
    local play=Play.new(host,nav,function() return settings.data end,function(k,v)
        local ok=settings:set(k,v)
        if ok then save() end
    end,log)
    self.play=play
    local summon=Summon.new(host,nav,function() return settings.data end,userId,log)
    self.summon=summon
    local support=Support.new(host,nav,function() return settings.data end,function(k,v)
        local ok=settings:set(k,v)
        return ok and save() or false
    end,userId,log)
    self.support=support
    local data=Data.new(host,function() return settings.data end,userId,log)
    self.data=data
    local mode=Mode.new(host,function() return settings.data end,userId,log)
    self.mode=mode
    local function applyGraphics()
        graphics=Graphics.apply(host,settings.data.graphics,settings.data.fps)
        log:add("Graphics","apply","info",graphics.graphics.."/"..graphics.fps)
    end
    local function model()
        local phase,left=manual:state(host.clock())
        local text=phase=="manual" and ("MANUAL "..string.format("%02d:%02d",math.floor(left/60),left%60))
            or (phase=="auto" and "AUTO MODE" or (phase=="idle" and "IDLE "..left.."s" or "WAITING FOR MENU"))
        return {settings=settings.data,page=settings.data.page,minimized=settings.data.minimized,
            play=play:model(host.clock()),summon=summon:model(),support=support:model(),data=data:model(),modeSync={status=mode.status,reason=mode.reason},
            manualText=text,resumeText=phase=="auto" and "MANUAL / PAUSE" or "MANUAL / RESUME",
            status="Graphics: "..(graphics and graphics.graphics or "unsupported").." · FPS: "..(graphics and graphics.fps or "unsupported"),
            log=settings.data.page=="Log" and log:format() or ""}
    end
    local function render()
        if not view then return end
        local m=model()
        local signature=table.concat({m.page,tostring(m.minimized),m.manualText,m.resumeText,m.status,m.log,
            tostring(m.settings.graphics),tostring(m.settings.fps),tostring(m.settings.manualMinutes),tostring(m.settings.idleSeconds),tostring(m.settings.inventoryMinutes),
            tostring(m.settings.syncMinutes),tostring(m.settings.autoResume),m.data.status,m.data.reason,m.modeSync.status,m.modeSync.reason,
            tostring(m.data.lastInventoryScan),tostring(m.data.lastSuccessfulInventoryScan),
            tostring(m.data.lastSuccessfulInventorySync),tostring(m.data.lastGearScan),
            tostring(m.data.lastSuccessfulGearScan),tostring(m.data.lastSuccessfulGearSync),tostring(m.data.lastSyncError),
            tostring(m.data.inventoryError),tostring(m.data.gearError),
            tostring(m.settings.banner),tostring(m.settings.summonSize),tostring(m.settings.summonEnabled),
            m.summon.status,m.summon.reason,tostring(m.summon.armed),
            tostring(m.settings.rewards),tostring(m.settings.vip),tostring(m.settings.rewardMinutes),
            tostring(m.settings.craft),tostring(m.settings.eat),m.settings.food,tostring(m.settings.foodLimit),
            tostring(m.settings.foodAmount),tostring(m.settings.foodMinutes),
            tostring(m.settings.guildQuests),tostring(m.settings.guildBoard),tostring(m.settings.guildMinutes),
            tostring(m.settings.pixelmasClaim),
            m.support.rewards.status or "",m.support.rewards.reason or "",
            m.support.craft.status or "",m.support.craft.reason or "",
            m.support.eat.status or "",m.support.eat.reason or "",
            m.support.guild.status or "",m.support.guild.reason or "",
            m.support.pixelmas.status or "",m.support.pixelmas.reason or "",
            m.page=="Play" and m.play.battle or "",m.page=="Play" and m.play.task or "",
            m.page=="Play" and m.play.status or "",m.page=="Play" and m.play.reason or "",
            m.page=="Play" and tostring(m.play.rushCooldown) or "",m.page=="Play" and tostring(m.play.rushRetry) or "",
            m.page=="Play" and tostring(m.play.worldCooldown) or "",m.settings.main,m.settings.boss,m.settings.difficulty,
            tostring(m.settings.storyWorld),m.settings.storyStage,tostring(m.settings.speed),
            tostring(m.settings.bossRush),tostring(m.settings.worldBoss),tostring(m.settings.rushLast),tostring(m.settings.rushMinutes)},"|")
        if signature~=lastRender then view:render(m); lastRender=signature end
    end
    function self:set(k,v)
        local ok,err=settings:set(k,v)
        if not ok then log:add("Settings","validation","failure",err); return false end
        if k=="graphics" or k=="fps" then applyGraphics() end
        manual.minutes=settings.data.manualMinutes
        manual.idleSeconds=settings.data.idleSeconds
        local saved=save()
        if k=="inventoryMinutes" or k=="syncMinutes" then data:reschedule() end
        if k=="summonEnabled" then
            if v and saved then summon:arm() else summon:stop() end
        end
        render()
        return true
    end
    function self:toggleManual()
        if manual:state(host.clock())=="manual" then manual:resume()
        else manual:pause(host.clock()); play:pause(); summon:pause(); support:pause(); nav:cancel() end
        log:add("Manual","toggle","info",manual:state(host.clock()))
        render()
    end
    function self:extend()
        manual:extend(host.clock()); play:pause(); summon:pause(); support:pause(); nav:cancel()
        log:add("Manual","extend","info")
        render()
    end
    function self:stop()
        life:stop()
        play:stop()
        lastRender=nil
        nav:cancel()
        scheduler:reset()
    end
    function self:start()
        local callbacks={
            extend=function() self:extend() end,
            toggleManual=function() self:toggleManual() end,
            minimize=function() self:set("minimized",not settings.data.minimized) end,
            page=function(page,id)
                if id=="SETTINGS" or id=="LOG" or id=="PLAY" or id=="SUMMON" or id=="REWARDS" or id=="FOOD" or id=="GUILD" or id=="EVENTS" then self:set("page",page)
                else log:add(id,"phase 2+","unavailable","module not implemented"); render() end
            end,
            setting=function(k,v) self:set(k,v) end,
            clearLog=function() log:clear(); render() end,
            copyLog=function() return log:format() end,
            armSummon=function()
                if settings.data.summonEnabled and save() then summon:arm() end
                render()
            end,
            ackSummon=function()
                local ok,err=summon:acknowledgeFailure()
                if not ok then log:add("Summon","acknowledge","failure",err) end
                render()
            end,
            retryData=function() data:retry(); render() end,
            checkSupport=function() support:check(); render() end,
            retryPlay=function() play:retry(); render() end,
            getSetting=function(k) return settings.data[k] end,
            autoResume=function() self:set("autoResume",not settings.data.autoResume) end
        }
        return life:start(function(scope)
            if host.createView then
                view=host.createView(callbacks)
                scope:own(function() view:destroy(); view=nil end)
            end
            applyGraphics()
            scheduler:add("core.ui",0.25,function(now)
                local open=nil
                if host.menuOpen then
                    local ok,value=pcall(host.menuOpen)
                    if ok then open=value end
                end
                manual:update(now,open)
                if manual:blocked(now) and nav.lease then nav:cancel() end
                render()
            end,true)
            scope:own(function() scheduler:remove("core.ui") end)
            scheduler:add("play",0.5,function(now)
                -- Recheck after core.ui updates menu state in this same scheduler pass.
                play:step(now,manual:blocked(now))
                render()
            end,true)
            scope:own(function() scheduler:remove("play"); play:stop() end)
            summon:begin(settingsVerified and not settings.dirty and not settings.writeBlocked)
            scheduler:add("summon",1,function(now)
                summon:step(now,manual:blocked(now))
                render()
            end,true)
            scope:own(function() scheduler:remove("summon"); summon:stop() end)
            support:begin()
            scheduler:add("support",1,function(now)
                local fighting=play.battle=="raid" or play.battle=="story" or play.battle=="infinity"
                    or play.battle=="bossRush" or play.battle=="worldBoss"
                local mainFree=not play.pending and not play.flow and
                    (play.battle=="none" or fighting or (settings.data.main=="OFF" and play.battle=="unknown"))
                support:step(now,manual:blocked(now),mainFree and not summon.lease and (not nav.lease or nav.lease==support.lease),
                    settingsVerified and not settings.dirty and not settings.writeBlocked,fighting)
                render()
            end,true)
            scope:own(function() scheduler:remove("support"); support:stop() end)
            data:begin()
            scheduler:add("data",1,function(now)
                data:step(now,manual:blocked(now))
                if host.modeAccount then mode:step(now,settingsVerified and not settings.dirty and not settings.writeBlocked) end
                render()
            end,true)
            scope:own(function() scheduler:remove("data"); data:stop() end)
            local disconnect=host.connectFrame(scope:guard(function()
                local now=host.clock()
                scheduler:step(now,manual:blocked(now))
            end))
            assert(type(disconnect)=="function","frame disposer required")
            scope:own(disconnect)
            log:add("Core","start","success")
            render()
        end)
    end
    return self
end
return A
