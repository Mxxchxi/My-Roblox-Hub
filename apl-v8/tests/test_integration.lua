-- In-process integration only. All game, storage and HTTP capabilities are fakes.
package.path="src/?.lua;src/?/init.lua;"..package.path
local App=require("app")
local Config=require("core.config")
local DataAdapter=require("adapters.data")
local Firebase=require("adapters.firebase")
local Schema=require("data.schema")
local Scheduler=require("core.scheduler")
local PlayAdapter=require("adapters.play")
local passed=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    passed=passed+1
end
local function fixture(id,name,shared)
    local db=shared or {files={},values={},serial=0}
    local now,wall=0,1700000000
    local frame,active,views=nil,0,0
    local menu=false
    local requests,patches={},{}
    local screen={screen="closed",battle="none",canNavigate=true,speed=2}
    local items={}
    for _,k in ipairs(Schema.items) do items[k]=0 end
    local gear={complete=true,account=name,userId=id,count=1,rows={{uid="g1",item="Test Gear",icon="123",level=1}}}
    local inventory={complete=true,account=name,userId=id,items=items}
    local response=200
    local function encode(v)
        db.serial=db.serial+1
        local key="encoded"..db.serial
        db.values[key]=Config.copy(v)
        return key
    end
    -- Test codec stores structured values; payload building uses these opaque test tokens.
    local function decode(v) return Config.copy(db.values[v]) end
    local store={
        read=function(k) return db.files[k] end,
        write=function(k,v) db.files[k]=v; return true end,
        compareAndSwap=function(k,old,v)
            if db.files[k]~=old then return false end
            db.files[k]=v; return true
        end
    }
    local host={
        clock=function() return now end,wall=function() return wall end,
        menuOpen=function() return menu end,store=store,encode=encode,decode=decode,
        connectFrame=function(fn)
            active=active+1; frame=fn
            return function() active=active-1 end
        end,
        createView=function(cb)
            views=views+1
            return {render=function(_,m) assert(m.settings and m.data and m.play) end,
                destroy=function() views=views-1 end,callbacks=cb}
        end,
        play={observe=function() return screen end,request=function(n,a)
            requests[#requests+1]={name=n,args=a}; return "requested"
        end},
        data=DataAdapter.bind({approved=true,inventoryReader=function() return inventory end,
            gearReader=function() return gear end},name,id),
        firebase=Firebase.bind({development=true,mode="mock",request=function(req)
            patches[#patches+1]=decode(req.body)
            if response=="timeout" then error("offline") end
            return {status=response}
        end})
    }
    local app=App.new(host,id)
    local function advance(n)
        now=now+n; wall=wall+n
        if frame then frame() end
    end
    return {app=app,host=host,advance=advance,frame=function() if frame then frame() end end,
        menu=function(v) menu=v end,active=function() return active,views end,
        screen=screen,requests=requests,patches=patches,inventory=inventory,gear=gear,
        response=function(v) response=v end,db=db,wall=function() return wall end}
end
local function ready(f)
    assert(f.app:start()); f.frame(); f.advance(4)
end
test("play adapter requires owner attestation",function()
    assert(not PlayAdapter.bind({observe=function() end}))
    local b=assert(PlayAdapter.bind({approved=true,observe=function() return {} end}))
    assert(type(b.observe)=="function" and b.request==nil)
end)
test("configured side retry remains separate from normal cooldown",function()
    local f=fixture("1","Player1")
    f.app:set("main","Raid"); f.app:set("worldBoss",false); f.app:set("rushRetryMinutes",7)
    f.screen.screen="play"; f.screen.rushReady=true
    ready(f); assert(f.requests[1].name=="openBossRush")
    f.advance(13); f.advance(1)
    assert(f.app.settings.data.rushRetryUntil==f.wall()-1+420)
    assert(f.app.settings.data.rushLast==0)
    f.app:stop()
end)
test("one frame connection across start stop restart",function()
    local f=fixture("1","Player1"); ready(f)
    assert(not f.app:start()); local a,v=f.active(); assert(a==1 and v==1)
    local stale=f.frame; f.app:stop(); a,v=f.active(); assert(a==0 and v==0)
    stale(); assert(f.app:start()); a,v=f.active(); assert(a==1 and v==1)
    f.app:stop(); a,v=f.active(); assert(a==0 and v==0)
end)
test("manual menu idle gates play and data together",function()
    local f=fixture("1","Player1")
    f.app:set("main","Raid"); f.app:set("bossRush",false); f.app:set("worldBoss",false)
    f.menu(true); assert(f.app:start()); f.frame(); f.advance(20)
    assert(#f.requests==0 and #f.patches==0)
    f.menu(false); f.advance(1); f.advance(1); assert(#f.requests==0)
    f.advance(3); assert(#f.requests==1 and #f.patches==1)
    f.app:toggleManual(); f.advance(30); assert(not f.app.navigation.lease)
    f.app:stop()
end)
test("play transitions coexist with data sync",function()
    local f=fixture("1","Player1")
    f.app:set("main","Raid"); f.app:set("boss","Twin Devils")
    f.app:set("bossRush",false); f.app:set("worldBoss",false); ready(f)
    assert(f.requests[1].name=="openPlay" and #f.patches==1)
    f.screen.screen="play"; f.advance(1); assert(f.requests[2].name=="openRaids")
    f.screen.screen="raids"; f.advance(1); assert(f.requests[3].name=="viewBosses")
    f.screen.screen="bosses"; f.advance(1); assert(f.requests[4].name=="selectRaidBoss")
    f.screen.screen="raidDetail"; f.screen.boss="Twin Devils"; f.advance(1)
    assert(f.requests[5].name=="playSolo")
    f.screen.screen="solo"; f.advance(1); assert(f.requests[6].name=="startRaid")
    f.screen.battle="raid"; f.screen.battleBoss="Twin Devils"; f.advance(1)
    assert(f.app.play.battle=="raid" and not f.app.navigation.lease)
    f.app:stop()
end)
test("side failure releases navigation to main",function()
    local f=fixture("1","Player1")
    f.app:set("main","Raid"); f.app:set("worldBoss",false)
    f.screen.screen="play"; f.screen.rushReady=true
    ready(f); assert(f.requests[1].name=="openBossRush")
    f.advance(13); f.advance(1)
    assert(f.requests[2].name=="openRaids" and f.app.play.rushRetry>0)
    f.app:stop()
end)
test("manual cancels outstanding lease and restart retains settings",function()
    local f=fixture("1","Player1")
    f.app:set("main","Raid"); f.app:set("bossRush",false); f.app:set("worldBoss",false)
    ready(f); assert(f.app.navigation.lease)
    f.app:toggleManual(); assert(not f.app.navigation.lease)
    f.app:stop()
    local next=App.new(f.host,"1"); assert(next.settings.data.main=="Raid")
end)
test("permission denial does not prevent play",function()
    local f=fixture("1","Player1"); f.response(403)
    f.app:set("main","Raid"); f.app:set("bossRush",false); f.app:set("worldBoss",false)
    ready(f); assert(f.app.data.status=="Blocked" and #f.requests==1)
    f.advance(60); assert(#f.patches==1); f.app:stop()
end)
test("failed scheduler task does not stop other tasks",function()
    local count,errors=0,0
    local s=Scheduler.new(function() errors=errors+1 end)
    s:add("fail",1,function() error("expected") end)
    s:add("ok",1,function() count=count+1 end)
    for i=1,10 do s:step(i,false) end
    assert(errors==1 and count==10 and s.tasks.fail.failed)
end)
test("data changes reconcile without losing last good snapshot",function()
    local f=fixture("1","Player1"); ready(f)
    local at=f.app.data:model().lastSuccessfulGearScan
    f.gear.rows[1].level=5; f.inventory.items.Ore=10
    f.advance(900)
    assert(#f.patches==2 and f.app.data.lastDiff.updated==1)
    assert(f.app.data:model().lastSuccessfulGearScan>at)
    f.gear.complete=false; f.inventory.complete=false; f.advance(900)
    assert(#f.patches==2 and f.app.data.state.gear.rows[1].level==5)
    f.app:stop()
end)
test("timeout retries bounded without blocking other modules",function()
    local f=fixture("1","Player1"); f.response("timeout"); ready(f)
    f.advance(30); f.advance(120); f.advance(120)
    assert(#f.patches==3 and f.app.data.status=="Blocked")
    assert(not f.app.data:model().lastSuccessfulSync); f.app:stop()
end)
test("failed later scan never relabels pending data as fresh",function()
    local f=fixture("1","Player1"); f.response(503); ready(f)
    assert(#f.patches==1)
    f.inventory.complete=false; f.gear.complete=false; f.response(200)
    f.advance(900); assert(#f.patches==1 and not f.app.data:model().lastSuccessfulSync)
    f.inventory.complete=true; f.gear.complete=true; f.advance(900); f.advance(1)
    assert(#f.patches==2 and f.app.data:model().lastSuccessfulSync)
    f.app:stop()
end)
test("shared development store isolates accounts",function()
    local db={files={},values={},serial=0}
    local a=fixture("1","Player1",db); local b=fixture("2","Player2",db)
    a.inventory.items.Ore=12; b.inventory.items.Ore=34
    ready(a); ready(b)
    assert(db.files.APL_v8_dev_1_data_v1 and db.files.APL_v8_dev_2_data_v1)
    assert(a.patches[1]["accounts/Player1/items/Ore"].v==12)
    assert(b.patches[1]["accounts/Player2/items/Ore"].v==34)
    assert(not a.patches[1]["accounts/Player2/seen"])
    a.app:stop(); b.app:stop()
end)
test("bounded log and repeated lifecycle",function()
    local f=fixture("1","Player1")
    for i=1,100 do assert(f.app:start()); f.frame(); f.app:stop() end
    local a,v=f.active(); assert(a==0 and v==0)
    for i=1,1000 do f.app.log:add("test","tick","info") end
    assert(#f.app.log.rows<=200)
    collectgarbage("collect")
end)
print("PASS "..passed.." integration mock tests (not Roblox or Firebase runtime)")
