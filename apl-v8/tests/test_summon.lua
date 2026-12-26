package.path="src/?.lua;src/?/init.lua;"..package.path
local Config=require("core.config")
local Nav=require("core.navigation")
local Log=require("core.log")
local Summon=require("summon.controller")
local P=require("summon.protocol")
local Journal=require("summon.journal")
local passed=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    passed=passed+1
end
local function fixture()
    local c=Config.validate({summonEnabled=true})
    local values,encoded={},{}
    local serial=0
    local store={
        read=function(k) return values[k] end,
        compareAndSwap=function(k,old,new)
            if values[k]~=old then return false end
            values[k]=new; return true
        end
    }
    local function encode(t)
        serial=serial+1
        local raw="record:"..serial
        local copy={}
        for k,v in pairs(t) do copy[k]=v end
        encoded[raw]=copy
        return raw
    end
    local function decode(raw) return encoded[raw] end
    local snapshot={ready=true,safeToSummon=true,canSummon=true,stateId="state1",blueGems=1000,offers={}}
    for _,banner in ipairs({"Standard","Limited"}) do
        snapshot.offers[banner]={}
        for _,size in ipairs({1,10,50}) do
            snapshot.offers[banner][size]={allowed=true,requiresConfirmation=false,currency="BlueGems",cost=size*2}
        end
    end
    local requests={}
    local host={store=store,encode=encode,decode=decode,summon={
        observe=function() return snapshot end,
        request=function(r) requests[#requests+1]=r; return "requested" end}}
    local nav=Nav.new()
    local log=Log.new(function() return 100 end,"test")
    local function make()
        return Summon.new(host,nav,function() return c end,"123",log)
    end
    local obj=make()
    obj:begin(false)
    obj:arm()
    local function receipt(status)
        local r=requests[#requests]
        snapshot.stateId="state2"
        snapshot.result={id=r.id,banner=r.banner,size=r.size,currency=r.currency,status=status,
            spent=status=="completed" and r.cost or 0,balanceAfter=1000-r.cost}
    end
    return {c=c,s=snapshot,host=host,nav=nav,obj=obj,requests=requests,make=make,receipt=receipt,values=values}
end
test("all banner and count combinations",function()
    for _,banner in ipairs({"Standard","Limited"}) do
        for _,size in ipairs({1,10,50}) do
            local f=fixture(); f.c.banner=banner; f.c.summonSize=size
            f.obj:step(0,false)
            assert(#f.requests==1 and f.requests[1].banner==banner and f.requests[1].size==size)
            assert(f.requests[1].currency=="BlueGems" and f.obj.status=="Requested")
        end
    end
end)
test("safe state required",function()
    local f=fixture(); f.s.safeToSummon=false; f.obj:step(0,false); assert(#f.requests==0)
    f.s.safeToSummon=true; f.s.ready=false; f.obj:step(1,false); assert(#f.requests==0)
end)
test("no currency substitution",function()
    local f=fixture(); f.s.offers.Standard[10].currency="PaidGems"
    f.obj:step(0,false); assert(#f.requests==0)
end)
test("price and balance required",function()
    local f=fixture(); f.s.blueGems=1; f.obj:step(0,false); assert(#f.requests==0)
    f.s.blueGems=nil; f.obj:step(1,false); assert(#f.requests==0)
    f.s.blueGems=1000; f.s.offers.Standard[10].cost=nil; f.obj:step(2,false); assert(#f.requests==0)
end)
test("manual confirmation cannot be bypassed",function()
    local f=fixture(); f.s.offers.Standard[10].requiresConfirmation=true
    f.obj:step(0,false); assert(#f.requests==0)
end)
test("missing bridge blocks",function()
    local f=fixture(); f.host.summon=nil; f.obj:step(0,false)
    assert(#f.requests==0 and f.obj.status=="Blocked")
end)
test("pending is never resubmitted",function()
    local f=fixture(); f.obj:step(0,false); f.obj:step(1,false); f.obj:step(30,false)
    assert(#f.requests==1 and not f.nav.lease and f.obj.status=="Blocked")
end)
test("receipt must match request",function()
    local f=fixture(); f.obj:step(0,false); f.receipt("completed")
    f.s.result.id="wrong"; f.obj:step(1,false); assert(f.obj.status=="Blocked")
    f.s.result.id=f.requests[1].id; f.s.result.currency="PaidGems"; f.obj:step(2,false)
    assert(f.obj.status=="Blocked" and #f.requests==1)
end)
test("verified completion releases ownership",function()
    local f=fixture(); f.obj:step(0,false); f.receipt("completed"); f.obj:step(1,false)
    assert(f.obj.status=="Confirmed" and not f.nav.lease and #f.requests==1)
end)
test("pending survives restart and disarmed resume",function()
    local f=fixture(); f.obj:step(0,false); f.obj:stop()
    local second=f.make(); second:begin(false); second:step(1,false)
    assert(#f.requests==1 and second.status=="Blocked")
    f.receipt("completed"); second:step(2,false)
    assert(second.status=="Confirmed" and not second.armed)
    second:step(3,false); assert(#f.requests==1)
end)
test("concurrent instance observes pending",function()
    local f=fixture(); local second=f.make(); second:begin(false); second:arm()
    f.obj:step(0,false); second:step(0,false); assert(#f.requests==1)
end)
test("rejection requires acknowledgement and rearm",function()
    local f=fixture(); f.obj:step(0,false); f.receipt("rejected"); f.obj:step(1,false)
    assert(f.obj.status=="Failed" and not f.obj.armed)
    f.obj:step(2,false); assert(#f.requests==1)
    assert(f.obj:acknowledgeFailure()); f.obj:step(3,false); assert(#f.requests==1)
    assert(f.obj:arm()); f.obj:step(4,false); assert(#f.requests==2)
end)
test("pending cannot be acknowledged away",function()
    local f=fixture(); f.obj:step(0,false); assert(not f.obj:acknowledgeFailure())
    f.obj:step(1,false); assert(#f.requests==1)
end)
test("storage failure prevents request",function()
    local f=fixture(); f.host.store.compareAndSwap=function() return false end
    f.obj:step(0,false); assert(#f.requests==0 and not f.nav.lease)
end)
test("missing atomic storage blocks",function()
    local f=fixture(); f.host.store.compareAndSwap=nil
    f.obj:step(0,false); assert(#f.requests==0)
end)
test("submission error preserves pending",function()
    local f=fixture(); f.host.summon.request=function() error("unknown outcome") end
    f.obj:step(0,false); f.obj:step(1,false)
    local j=Journal.new(f.host.store,f.host.encode,f.host.decode,"123")
    assert(j:load().status=="pending" and f.obj.status=="Blocked")
end)
test("manual pause and navigation ownership",function()
    local f=fixture(); f.obj:step(0,true); assert(#f.requests==0)
    local lease=f.nav:acquire("Raid","menu")
    f.obj:step(1,false); assert(#f.requests==0 and f.nav.lease==lease)
    f.nav:release(lease); f.obj:step(2,false); assert(#f.requests==1)
    f.obj:pause(); assert(not f.nav.lease)
end)
test("auto resume requires saved opt in",function()
    local f=fixture(); f.c.autoResume=false
    local a=f.make(); a:begin(true); a:step(0,false); assert(#f.requests==0)
    f.c.autoResume=true
    local b=f.make(); b:begin(true); b:step(1,false); assert(#f.requests==1)
end)
test("defaults and validation",function()
    local c=Config.validate({summonEnabled="true",summonSize=7,banner="Other",page="Summon"})
    assert(not c.summonEnabled and c.summonSize==10 and c.banner=="Standard" and c.page=="Summon")
end)
test("invalid journal remains untouched",function()
    local f=fixture(); local key="APL_v8_dev_123_summon_journal_v1"; f.values[key]="corrupt"
    local a=f.make(); a:begin(true); assert(not a:arm()); a:step(0,false)
    assert(f.values[key]=="corrupt" and #f.requests==0)
end)
test("receipt needs fresh state",function()
    local f=fixture(); f.obj:step(0,false); f.receipt("completed"); f.s.stateId="state1"
    f.obj:step(1,false); assert(f.obj.status=="Blocked")
end)
test("runtime adapter requires explicit approval",function()
    local adapter=require("adapters.summon")
    local bridge={observe=function() end,request=function() end}
    assert(not adapter.bind(bridge))
    bridge.approved=true
    assert(adapter.bind(bridge).request==bridge.request)
    bridge.request=nil
    assert(not adapter.bind(bridge))
end)
test("read failure does not submit",function()
    local f=fixture(); f.host.store.read=function() return nil,"unavailable" end
    f.obj:step(0,false); assert(#f.requests==0 and f.obj.status=="Blocked")
end)
test("unconfirmed request return is not retried",function()
    local f=fixture(); f.host.summon.request=function(r)
        f.requests[#f.requests+1]=r; return nil
    end
    f.obj:step(0,false); f.obj:step(1,false); assert(#f.requests==1)
end)
test("settings do not arm on an unverified load",function()
    local f=fixture(); f.c.autoResume=true
    local a=f.make(); a:begin(false); a:step(0,false)
    assert(#f.requests==0)
end)
test("application settings and pending survive restart",function()
    local f=fixture()
    f.host.store.write=function(k,v) f.values[k]=v; return true end
    local now,frame,connections=0,nil,0
    f.host.clock=function() return now end
    f.host.wall=function() return 100 end
    f.host.menuOpen=function() return false end
    f.host.connectFrame=function(fn)
        frame=fn; connections=connections+1
        return function() connections=connections-1 end
    end
    local App=require("app")
    local app=App.new(f.host,"123")
    assert(app:start())
    assert(app:set("banner","Limited") and app:set("summonSize",50))
    assert(app:set("autoResume",true) and app:set("summonEnabled",true))
    frame(); now=4; frame()
    assert(#f.requests==1 and f.requests[1].banner=="Limited" and connections==1)
    app:stop(); assert(connections==0)
    local again=App.new(f.host,"123")
    assert(again.settings.data.summonSize==50 and again:start())
    now=5; frame(); now=9; frame()
    assert(#f.requests==1 and connections==1)
    f.receipt("completed"); now=10; frame()
    assert(again.summon.status=="Confirmed")
    again:stop(); assert(connections==0)
end)
print("PASS "..passed.." summon mock tests (not Roblox runtime)")
