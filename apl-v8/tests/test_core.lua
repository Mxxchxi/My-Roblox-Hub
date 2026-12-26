package.path="src/?.lua;src/?/init.lua;"..package.path
local Config=require("core.config")
local Migration=require("core.migration")
local Settings=require("core.settings")
local Life=require("core.lifecycle")
local Scheduler=require("core.scheduler")
local Manual=require("core.manual")
local Nav=require("core.navigation")
local Log=require("core.log")
local Graphics=require("core.graphics")
local App=require("app")
local passed=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    passed=passed+1
end
test("defaults and validation",function()
    local d=Config.validate({graphics=11,fps=-1,main="Boss Rush",speed=3,removed=true})
    assert(d.graphics==1 and d.fps==30 and d.main=="OFF" and d.speed==3 and d.removed==nil)
    assert(not Config.set(d,"schema",5))
    assert(not Config.set(d,"unknown",true))
    local v=assert(Config.set(d,"main","Raid"))
    assert(v.main=="Raid" and d.main=="OFF")
end)
local legacy="v1 Limited 50 2 Play 0 0 resume=1 cd=290 food=2,0,1 kitchen=123 rewards=0,456 vip=1 codes=1,abc rush=1,65,789 raid=3,1 cycle=3,0 meals=4,1 ownParty=1 caps=10,20,30,40,50,60,70,80,90,100 timing=3 foodMinutes=290 story=2-5,2 main=3 event=1 items=15,123 roblox=2,60 pixel2=0,1 wb=0 guild=100 up=00000,1,0,15,"
test("legacy allowlist",function()
    local d=assert(Migration.fromV7(legacy))
    assert(d.banner=="Limited" and d.summonSize==50 and d.main=="Raid" and d.boss=="Twin Devils")
    assert(d.difficulty=="ABYSS" and d.storyStage=="2-5" and d.storyWorld==2)
    assert(d.food=="ONIGIRI" and not d.craft and d.eat and d.foodLimit==20 and d.foodAmount==4)
    assert(d.foodCaps[10]==100 and d.graphics==2 and d.fps==60 and not d.worldBoss)
    assert(not d.rewards and not d.guildQuests and not d.guildBoard and d.pixelmasClaim)
    assert(d.codes==nil and d.up==nil and d.event==nil)
    assert(not Migration.fromV7("bad"))
end)
local function storage()
    local files,encoded={},{}
    local s={}
    s.read=function(k) return files[k] end
    s.write=function(k,v) files[k]=v; return true end
    s.readLegacy=function() return legacy end
    s.encode=function(t) local k="encoded"..tostring(#encoded+1); encoded[#encoded+1]=t; encoded[k]=t; return k end
    s.decode=function(k) return encoded[k] end
    return s,files
end
test("migration isolated and readback",function()
    local s,files=storage()
    local a=Settings.new(s,"123")
    assert(a:load()=="migrated in memory")
    assert(a:save() and files[a.key] and not files["123"])
    local b=Settings.new(s,"123")
    assert(b:load()=="loaded" and b.data.boss=="Twin Devils")
    assert(Settings.new(s,"456").key~=a.key)
end)
test("corrupt settings never overwritten",function()
    local s,files=storage()
    local a=Settings.new(s,"123")
    files[a.key]="future"
    assert(a:load()=="invalid v8 settings; writes blocked")
    a:set("fps",60)
    assert(not a:save() and files[a.key]=="future")
end)
test("failed read and write",function()
    local s=storage()
    s.read=function() error("offline") end
    local a=Settings.new(s,"1")
    assert(a:load():match("blocked") and not a:save())
    s=storage()
    s.write=function() return false end
    a=Settings.new(s,"1"); a:load()
    assert(not a:save() and a.dirty)
end)
test("manual timers and idle",function()
    local m=Manual.new(5,3)
    assert(m:blocked(0))
    m:update(0,false); assert(m:state(0)=="idle" and m:state(3)=="auto")
    m:pause(10); m:extend(20)
    local p,left=m:state(20); assert(p=="manual" and left==590)
    m:update(30,true); m:resume()
    assert(m:state(30)=="menu")
    m:update(40,false); assert(m:state(42)=="idle" and m:state(43)=="auto")
    m:update(44,nil); assert(m:blocked(44))
end)
test("navigation ownership and evidence",function()
    local n=Nav.new()
    local lease=assert(n:acquire("raid","panel"))
    assert(not n:acquire("rush","other"))
    assert(not n:confirm(lease,"sent") and n:confirm(lease,"panel"))
    n:cancel(); assert(not n:release(lease))
    local newer=assert(n:acquire("rush","panel"))
    assert(not n:confirm(lease,"panel") and n:release(newer))
end)
test("scheduler no catchup or reentry",function()
    local s=Scheduler.new()
    local n=0
    s:add("a",10,function(now) n=n+1; s:step(now,false) end)
    s:step(0,false); s:step(1,false); s:step(1000,false)
    assert(n==2)
    s:step(1010,true); assert(n==2)
    s:remove("a"); s:step(1020,false); assert(n==2)
end)
test("failed task stops",function()
    local errors=0
    local s=Scheduler.new(function() errors=errors+1 end)
    s:add("bad",1,function() error("bad") end,true)
    s:step(0,true); s:step(2,true); assert(errors==1)
end)
test("lifecycle disposes and invalidates callbacks",function()
    local l=Life.new()
    local guard,count=nil,0
    assert(l:start(function(scope)
        scope:own(function() count=count+1 end)
        guard=scope:guard(function() count=count+10 end)
    end))
    assert(not l:start(function() end))
    guard(); l:stop(); guard(); l:stop(); assert(count==11)
    assert(not l:start(function(scope) scope:own(function() count=count+1 end); error("fail") end))
    assert(count==12)
end)
test("graphics capabilities and log bounds",function()
    local g=Graphics.apply({graphics=function() return "confirmed" end},1,30)
    assert(g.graphics=="confirmed" and g.fps=="unsupported")
    local l=Log.new(function() return 42 end,"v",2)
    l:add("a","a","a"); l:add("b","b","b"); l:add("c","c","c")
    assert(#l.rows==2 and l:format():match("42 | v"))
    l:clear(); assert(l:format()=="")
end)
test("app start stop restart single frame and view",function()
    local now,frame,active,renders,views=0,nil,0,0,0
    local host={clock=function() return now end,wall=function() return 1 end,menuOpen=function() return false end}
    host.connectFrame=function(fn)
        active=active+1; frame=fn
        return function() active=active-1 end
    end
    host.createView=function(cb)
        views=views+1
        return {render=function(_,m) renders=renders+1; assert(m.settings) end,
            destroy=function() views=views-1 end,callbacks=cb}
    end
    local app=App.new(host,"123")
    assert(app:start() and not app:start() and active==1 and views==1)
    frame(); now=4; frame(); assert(not app.manual:blocked(now))
    app:extend(); assert(app.manual:blocked(now))
    app:stop(); frame(); assert(active==0 and views==0)
    assert(app:start() and active==1); app:stop(); assert(active==0 and renders>0)
end)
test("development bundle loads without Roblox globals",function()
    local entry=assert(loadfile("dist/AnimePixelLegendsCore.dev.lua"))()
    assert(entry.version=="8.0.0-phase6.1-dev" and type(entry.new)=="function")
end)
test("legacy read failure blocks migration writes",function()
    local s=storage()
    s.readLegacy=function() return nil,"unavailable" end
    local a=Settings.new(s,"123")
    assert(a:load():match("blocked") and not a:save())
end)
test("write readback mismatch retains pending settings",function()
    local s=storage()
    s.write=function() return true end
    local a=Settings.new(s,"123"); a:load()
    assert(not a:save() and a.dirty)
end)
print("PASS "..passed.." core tests")
