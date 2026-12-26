package.path="src/?.lua;src/?/init.lua;"..package.path
local S=require("data.schema")
local P=require("data.payload")
local I=require("data.inventory")
local G=require("data.gear")
local Data=require("data.controller")
local Firebase=require("adapters.firebase")
local DataAdapter=require("adapters.data")
local Config=require("core.config")
local Log=require("core.log")
local passed=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    passed=passed+1
end
local function fixture(shared,account,id)
    local f=shared or {values={},decoded={}}
    account,id=account or "Player_1",id or "123"
    local function quote(v)
        return '"'..v:gsub('[%z\1-\31\\"]',function(ch)
            return string.format("\\u%04x",string.byte(ch))
        end)..'"'
    end
    local function json(v)
        if type(v)=="string" then return quote(v) end
        if type(v)=="number" or type(v)=="boolean" then return tostring(v) end
        if v==nil then return "null" end
        assert(type(v)=="table")
        local parts={}
        if #v>0 then
            for i=1,#v do parts[i]=json(v[i]) end
            return "["..table.concat(parts,",").."]"
        end
        local keys={}
        for k in pairs(v) do keys[#keys+1]=k end
        table.sort(keys)
        for i,k in ipairs(keys) do parts[i]=quote(k)..":"..json(v[k]) end
        return "{"..table.concat(parts,",").."}"
    end
    local function encode(v)
        local raw=json(v); f.decoded[raw]=Config.copy(v); return raw
    end
    local function decode(raw) return Config.copy(f.decoded[raw]) end
    local store={read=function(k) return f.values[k] end,compareAndSwap=function(k,old,new)
        if f.values[k]~=old then return false end
        f.values[k]=new; return true
    end}
    local inv={complete=true,account=account,userId=id,items={}}
    for i,name in ipairs(S.items) do inv.items[name]=i end
    local gear={complete=true,account=account,userId=id,count=2,rows={
        {uid="g1",item="Frostbite Katana",icon="123456:0:0",rank="A",pct=76.5,level=5,rarity="Mythic"},
        {uid="g2",item="Frostbite Katana",icon="123456:0:0",rank="B",pct=72,level=1}}}
    local wall,now=1700000000,0
    local reads={inv=0,gear=0}
    local bridge=DataAdapter.bind({approved=true,inventoryReader=function() reads.inv=reads.inv+1; return inv end,
        gearReader=function() reads.gear=reads.gear+1; return gear end},account,id)
    local calls,responses={},{}
    local transport=Firebase.bind({development=true,mode="mock",request=function(req)
        calls[#calls+1]=decode(req.body)
        local result=table.remove(responses,1)
        if result=="timeout" then error("timeout") end
        return {status=result or 200}
    end})
    local host={data=bridge,firebase=transport,store=store,encode=encode,decode=decode,wall=function() return wall end}
    local config=Config.validate()
    local log=Log.new(host.wall,"test")
    local function make() return Data.new(host,function() return config end,id,log) end
    local obj=make(); obj:begin()
    return {obj=obj,host=host,inv=inv,gear=gear,calls=calls,responses=responses,reads=reads,make=make,
        shared=f,encode=encode,decode=decode,config=config,advance=function(n) wall=wall+n;now=now+n end,
        tick=function(paused) obj:step(now,paused or false) end,now=function() return now end,wall=function() return wall end}
end
test("inventory zero is valid, missing is unknown",function()
    local f=fixture(); f.inv.items.Ore=0
    local v=assert(I.read(f.host.data.inventoryReader,"Player_1","123",f.wall()))
    assert(v.items.Ore==0)
    f.inv.items.Ore=nil
    assert(not I.read(f.host.data.inventoryReader,"Player_1","123",f.wall()))
end)
test("inventory rejects invalid counts and identity",function()
    local f=fixture(); f.inv.items.Ore=-1
    assert(not I.read(f.host.data.inventoryReader,"Player_1","123",f.wall()))
    f.inv.items.Ore=0; f.inv.userId="999"
    assert(not I.read(f.host.data.inventoryReader,"Player_1","123",f.wall()))
end)
test("incomplete inventory preserves last good snapshot",function()
    local f=fixture(); f.tick(); local at=f.obj:model().lastSuccessfulInventoryScan
    f.inv.complete=false; f.advance(900); f.tick()
    assert(f.obj.state.inventory.items.Ore and f.obj:model().lastSuccessfulInventoryScan==at)
    assert(f.calls[2]["accounts/Player_1/items/Ore"]==nil)
    assert(f.obj:model().lastInventoryScan==f.wall())
end)
test("gear preserves duplicates and validates unique instance IDs",function()
    local f=fixture(); assert(G.read(f.host.data.gearReader,"Player_1","123",f.wall()).count==2)
    f.gear.rows[2].uid="g1"
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
end)
test("gear requires full count and genuine identity",function()
    local f=fixture(); f.gear.count=3
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
    f.gear.count=2; f.gear.rows[1].item=nil; f.gear.rows[1].icon=nil
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
end)
test("identified gear cannot lose verified fields",function()
    local f=fixture(); f.tick()
    local at=f.obj:model().lastSuccessfulGearScan
    f.gear.rows[1].icon=nil; f.advance(900); f.tick()
    assert(f.obj:model().lastSuccessfulGearScan==at)
    assert(f.obj.state.gear.rows[1].icon=="123456:0:0")
    assert(f.calls[2]["accounts/Player_1/gear"]==nil)
end)
test("missing transport preserves blocked pending",function()
    local f=fixture(); f.host.firebase=nil; f.tick()
    assert(f.obj.status=="Blocked" and f.obj.state.pending.blocked)
    assert(f.obj:model().lastSyncError and not f.obj:model().lastSuccessfulSync)
end)
test("invalid asset quality and upgrade blocked",function()
    local f=fixture(); f.gear.rows[1].icon="fake"
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
    f.gear.rows[1].icon="123"; f.gear.rows[1].pct=101
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
    f.gear.rows[1].pct=50; f.gear.rows[1].level=-1
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
end)
test("empty gear must be explicitly confirmed",function()
    local f=fixture(); f.gear.count=0; f.gear.rows={}
    local g=assert(G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
    assert(S.gearJson(g,f.encode):find('"rows":%[%]'))
    f.gear.complete=false
    assert(not G.read(f.host.data.gearReader,"Player_1","123",f.wall()))
end)
test("gear diff uses UID and multiset without inventing identity",function()
    local old={{uid="a",level=1},{uid="b"},{item="X"},{item="X"}}
    local new={{uid="a",level=2},{uid="c"},{item="X"}}
    local d=S.diff(old,new)
    assert(d.added==1 and d.removed==2 and d.updated==1 and d.unchanged==1)
    d=S.diff({{item="X",level=1}},{{item="X",level=2}})
    assert(d.added==1 and d.removed==1 and d.updated==0)
end)
test("combined schema and history match Dashboard",function()
    local f=fixture(); f.tick()
    local p=f.calls[1]; assert(p["accounts/Player_1/seen"][".sv"]=="timestamp")
    assert(p["accounts/Player_1/items/Blue Gems"].v==1)
    assert(p["accounts/Player_1/items/Ore"].t[".sv"]=="timestamp")
    local g=p["accounts/Player_1/gear"]
    assert(g:find('"bag"') and g:find('"rows"') and g:find('"rank"') and not g:find('"hero"'))
    local slot=tostring(math.floor(f.wall()/300)%2016)
    assert(p["history/Player_1/"..slot.."/items/Ore"]==11)
    for key in pairs(p) do assert(not key:find("__lt__") and not key:find("trade") and not key:find("pm/")) end
end)
test("HTTP 200 acknowledges separate timestamps",function()
    local f=fixture(); f.tick();local m=f.obj:model()
    assert(m.lastSuccessfulInventorySync==f.wall() and m.lastSuccessfulGearSync==f.wall())
    assert(m.lastSuccessfulInventoryScan==f.wall() and not f.obj.state.pending)
end)
test("HTTP 401 and 403 retain pending without success",function()
    for _,code in ipairs({401,403}) do
        local f=fixture(); f.responses[1]=code;f.tick()
        assert(f.obj.state.pending.blocked and not f.obj:model().lastSuccessfulSync)
        f.advance(900);f.tick();assert(#f.calls==1)
    end
end)
test("network timeouts retry at most three times",function()
    local f=fixture(); f.responses[1]="timeout";f.responses[2]="timeout";f.responses[3]="timeout"
    f.tick();f.advance(29);f.tick();assert(#f.calls==1)
    f.advance(1);f.tick();assert(#f.calls==2)
    f.advance(120);f.tick();assert(#f.calls==3 and f.obj.state.pending.blocked)
    f.advance(300);f.tick();assert(#f.calls==3 and not f.obj:model().lastSuccessfulSync)
end)
test("server errors retry and acknowledge",function()
    local f=fixture();f.responses[1]=503;f.tick()
    f.advance(30);f.tick();assert(#f.calls==2 and f.obj:model().lastSuccessfulSync==f.wall())
end)
test("non-200 success code is not an acknowledgement",function()
    local f=fixture();f.responses[1]=204;f.tick()
    assert(f.obj.state.pending.blocked and not f.obj:model().lastSuccessfulSync)
end)
test("pending survives restart and explicit retry",function()
    local f=fixture();f.responses[1]=403;f.tick()
    local again=f.make();again:begin();again:step(0,false);assert(#f.calls==1)
    again:retry();again:step(1,false);again:step(2,false)
    assert(#f.calls==2 and again:model().lastSuccessfulSync==f.wall())
end)
test("stale pending requires fresh scan before retry",function()
    local f=fixture();f.responses[1]=401;f.tick()
    f.advance(901);f.obj:retry();f.tick();f.tick()
    assert(#f.calls==2 and f.obj:model().lastSuccessfulSync==f.wall())
    assert(f.obj.state.lastSuperseded==f.wall())
end)
test("stale pending cannot be sent after failed rescan",function()
    local f=fixture();f.responses[1]=401;f.tick()
    f.advance(901);f.inv.complete=false;f.gear.complete=false;f.obj:retry();f.tick()
    assert(#f.calls==1 and f.obj.state.pending.blocked)
end)
test("successful scan and sync timestamps remain distinct",function()
    local f=fixture();f.responses[1]=403;f.tick();local m=f.obj:model()
    assert(m.lastSuccessfulInventoryScan==f.wall() and not m.lastSuccessfulInventorySync)
    f.advance(10);f.inv.complete=false;f.gear.complete=false;f.obj:reschedule();f.tick()
    m=f.obj:model()
    assert(m.lastInventoryScan==f.wall() and m.lastSuccessfulInventoryScan==f.wall()-10)
end)
test("no per-frame scanning or requests",function()
    local f=fixture();f.tick()
    for _=1,50 do f.advance(1);f.tick() end
    assert(f.reads.inv==1 and f.reads.gear==1 and #f.calls==1)
    f.advance(850);f.tick();assert(f.reads.inv==2 and #f.calls==2)
end)
test("manual pause prevents scanning and sync",function()
    local f=fixture();f.tick(true);assert(f.reads.inv==0 and #f.calls==0)
    f.tick();assert(f.reads.inv==1 and #f.calls==1)
end)
test("account isolation with shared storage",function()
    local a=fixture(nil,"Alice","111");local b=fixture(a.shared,"Bob","222")
    a.tick();b.tick()
    assert(a.calls[1]["accounts/Alice/gear"] and not a.calls[1]["accounts/Bob/gear"])
    assert(b.calls[1]["accounts/Bob/gear"] and not b.calls[1]["accounts/Alice/gear"])
    assert(a.shared.values.APL_v8_dev_111_data_v1 and a.shared.values.APL_v8_dev_222_data_v1)
end)
test("mismatched reader identity never writes",function()
    local f=fixture();f.inv.account="Other";f.gear.userId="999";f.tick()
    assert(#f.calls==0 and not f.obj:model().lastSuccessfulInventoryScan)
end)
test("store conflict prevents transport",function()
    local f=fixture();f.host.store.compareAndSwap=function() return false end
    f.tick();assert(#f.calls==0)
end)
test("bad stored pending cannot write arbitrary paths",function()
    local f=fixture();f.responses[1]=403;f.tick()
    local key="APL_v8_dev_123_data_v1";local state=f.decode(f.shared.values[key])
    state.pending.blocked=false;state.pending.retryAt=f.wall()
    state.pending.inventory.items.Ore=-1
    f.shared.values[key]=f.encode(state)
    local again=f.make();again:begin();again:step(1,false)
    assert(#f.calls==1 and again.status=="Blocked")
end)
test("oversized gear does not prevent valid inventory delivery",function()
    local f=fixture();f.gear.rows={};f.gear.count=500
    for i=1,500 do f.gear.rows[i]={uid="u"..i,item=string.rep("X",100),icon="123"} end
    f.tick();assert(#f.calls==1 and f.calls[1]["accounts/Player_1/gear"]==nil)
    assert(f.obj.state.gearDirty and f.obj:model().lastSuccessfulInventorySync and not f.obj:model().lastSuccessfulGearSync)
end)
test("transport rejects production and non-loopback URLs",function()
    local request=function() error("must not call") end
    assert(not Firebase.bind({development=true,mode="emulator",url="https://x.firebaseio.com",namespace="x",token=function() end,request=request}))
    assert(not Firebase.bind({development=true,mode="emulator",url="http://127.0.0.1:9000.evil",namespace="x",token=function() end,request=request}))
    assert(not Firebase.bind({mode="mock",request=request}))
end)
test("emulator refresh only on explicit expiry",function()
    local tokens,calls={},{}
    local t=assert(Firebase.bind({development=true,mode="emulator",url="http://127.0.0.1:9000",namespace="demo-apl",
        token=function(refresh) tokens[#tokens+1]=refresh; return refresh and "new" or "old" end,
        request=function(req)
            calls[#calls+1]=req
            if #calls==1 then return {status=401,tokenExpired=true} end
            return {status=200}
        end}))
    assert(t.send("{}")==200 and #calls==2 and tokens[2]==true)
    assert(calls[1].url:find("127.0.0.1:9000",1,true))
end)
test("permission denial never refreshes token",function()
    local n=0
    local t=assert(Firebase.bind({development=true,mode="emulator",url="http://localhost:9000",namespace="demo-apl",
        token=function() n=n+1; return "token" end,request=function() return {status=401} end}))
    assert(t.send("{}")==401 and n==1)
end)
test("missing bridge and invalid account blocked",function()
    assert(not DataAdapter.bind({approved=true,inventoryReader=function() end},"bad/name","123"))
    local f=fixture();f.host.data=nil
    local obj=f.make();obj:begin();obj:step(0,false)
    assert(obj.status=="Blocked" and #f.calls==0)
end)
test("settings migration retains intervals and unrelated choices",function()
    local m=require("core.migration").fromV7("v1 Limited 50 items=15,123 main=3 food=1,1,0 foodMinutes=240")
    assert(m.inventoryMinutes==15 and m.foodMinutes==240 and m.banner=="Limited" and m.main=="Raid")
    assert(Config.validate().syncMinutes==15)
end)
test("stop and restart retain pending without worker creation",function()
    local f=fixture();f.responses[1]=503;f.tick();f.obj:stop()
    local again=f.make();again:begin();f.advance(30);again:step(f.now(),false);again:step(f.now()+1,false)
    assert(#f.calls==2 and again:model().lastSuccessfulSync==f.wall())
end)
print("PASS "..passed.." data mock tests (not Firebase or Roblox runtime)")
