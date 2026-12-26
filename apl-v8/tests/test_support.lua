package.path="src/?.lua;src/?/init.lua;"..package.path
local Config=require("core.config")
local Migration=require("core.migration")
local Nav=require("core.navigation")
local Log=require("core.log")
local Support=require("support.controller")
local Adapter=require("adapters.support")
local passed=0
local function test(name,fn)
    local ok,err=pcall(fn)
    if not ok then error(name..": "..tostring(err),0) end
    passed=passed+1
end
local function offer(id,category,extra)
    local o={id=id,category=category,available=true,free=true,requiresConfirmation=false}
    for k,v in pairs(extra or {}) do o[k]=v end
    return o
end
local function fixture()
    local c=Config.validate({rewards=false,vip=false,craft=false,eat=false,guildQuests=false,guildBoard=false,pixelmasClaim=false})
    local wall=10000
    local values,encoded,requests,reads={},{},{},{}
    local serial=0
    local function copy(t) return Config.copy(t) end
    local function encode(t) serial=serial+1; local raw="raw:"..serial; encoded[raw]=copy(t); return raw end
    local store={read=function(k) return values[k] end,write=function(k,v) values[k]=v; return true end,
        compareAndSwap=function(k,old,new) if values[k]~=old then return false end values[k]=new; return true end}
    local states={}
    for _,g in ipairs({"rewards","craft","eat","guild","pixelmas"}) do
        states[g]={ready=true,safe=true,complete=true,stateId=g.."1",offers={},available=true}
    end
    states.craft.food="TAIYAKI"; states.craft.stock=10
    states.craft.recipe={allowed=true,requiresConfirmation=false,currency="Materials",output=1,maxBatch=100,ingredients={ore=2}}
    states.craft.ingredients={ore=50}
    states.eat.food="TAIYAKI"; states.eat.stock=20; states.eat.maxEat=10
    states.eat.eatAllowed=true; states.eat.requiresConfirmation=false
    local host={store=store,encode=encode,decode=function(v) return copy(encoded[v]) end,wall=function() return wall end,
        support={observe=function(g) reads[g]=(reads[g] or 0)+1; return states[g] end,
            request=function(r) requests[#requests+1]=copy(r); return "requested" end}}
    local nav=Nav.new()
    local log=Log.new(host.wall,"test")
    local function save(k,v)
        local nextConfig=Config.set(c,k,v)
        if not nextConfig then return false end
        c=nextConfig; return true
    end
    local function make() return Support.new(host,nav,function() return c end,save,"123",log) end
    local obj=make(); obj:begin()
    local function set(k,v) assert(save(k,v)) end
    local function receipt(status)
        local r=requests[#requests]; local s=states[r.group]
        s.stateId=r.group.."receipt"..#requests
        s.result={id=r.id,name=r.name,target=r.target,quantity=r.quantity,paid=false,status=status,applied=status=="rejected" and 0 or r.quantity}
    end
    return {obj=obj,host=host,states=states,requests=requests,reads=reads,nav=nav,make=make,set=set,
        config=function() return c end,receipt=receipt,values=values,advance=function(n) wall=wall+n end}
end
test("defaults and legacy migration",function()
    local c=Config.validate()
    assert(c.rewards and c.vip and c.craft and c.eat and c.food=="TAIYAKI")
    assert(c.foodMinutes==290 and c.guildMinutes==120)
    local old=Migration.fromV7("v1 Standard 10 resume=1 food=3,0,1 foodMinutes=123 caps=10,20,30 rewards=0,1234 vip=0 guild=010")
    assert(old and not old.craft and old.eat and old.foodMinutes==123 and not old.rewards and not old.vip)
    assert(old.food=="DANGO" and old.foodLimit==30 and old.autoResume)
end)
test("daily quest achievement and VIP selection",function()
    local f=fixture(); f.set("rewards",true); f.set("vip",true)
    f.states.rewards.offers={offer("v","vip"),offer("a","achievement"),offer("q","quest"),offer("d","daily")}
    f.obj:step(0,false,true); assert(f.requests[1].target=="d")
    f.receipt("completed"); f.obj:step(1,false,true); assert(not f.nav.lease)
    f.obj:step(2,false,true); assert(f.requests[2].target=="q")
    f.receipt("completed"); f.obj:step(3,false,true)
    f.obj:step(4,false,true); assert(f.requests[3].target=="a")
    f.receipt("completed"); f.obj:step(5,false,true)
    f.obj:step(6,false,true); assert(f.requests[4].target=="v")
end)
test("VIP independent of rewards",function()
    local f=fixture(); f.set("vip",true)
    f.states.rewards.offers={offer("d","daily"),offer("v","vip")}
    f.obj:step(0,false,true); assert(f.requests[1].target=="v")
end)
test("paid and confirmation offers excluded",function()
    local f=fixture(); f.set("rewards",true)
    f.states.rewards.offers={offer("paid","daily",{free=false}),offer("confirm","quest",{requiresConfirmation=true})}
    f.obj:step(0,false,true); assert(#f.requests==0 and f.config().rewardDue>0)
end)
test("incomplete list does not mark rewards done",function()
    local f=fixture(); f.set("rewards",true); f.states.rewards.complete=false
    f.obj:step(0,false,true); assert(f.config().rewardDue==0 and #f.requests==0)
end)
test("craft respects stock ingredients and batch output",function()
    local f=fixture(); f.set("craft",true); f.set("foodLimit",25)
    f.states.craft.recipe.output=2
    f.obj:step(0,false,true); assert(f.requests[1].quantity==7 and f.requests[1].name=="craftFood")
    f.receipt("completed"); f.obj:step(1,false,true)
    assert(f.config().foodDue==10000+290*60)
end)
test("craft insufficient materials ends safely",function()
    local f=fixture(); f.set("craft",true); f.states.craft.ingredients.ore=1
    f.obj:step(0,false,true); assert(#f.requests==0 and f.config().foodDue>0)
end)
test("craft unknown recipe never guesses",function()
    local f=fixture(); f.set("craft",true); f.states.craft.recipe.ingredients.ore=nil
    f.obj:step(0,false,true); assert(#f.requests==0 and f.config().foodDue==0)
end)
test("craft zero limit blocks spending",function()
    local f=fixture(); f.set("craft",true); f.set("foodLimit",0)
    f.obj:step(0,false,true); assert(#f.requests==0)
end)
test("craft rejects paid recipe",function()
    local f=fixture(); f.set("craft",true); f.states.craft.recipe.currency="Robux"
    f.obj:step(0,false,true); assert(#f.requests==0)
end)
test("eat exact configured quantity and separate cooldown",function()
    local f=fixture(); f.set("eat",true); f.set("foodAmount",3)
    f.obj:step(0,false,true); assert(f.requests[1].name=="eatFood" and f.requests[1].quantity==3)
    f.receipt("completed"); f.obj:step(1,false,true)
    assert(f.config().eatDue==10000+290*60 and f.config().foodDue==0)
end)
test("eat skips insufficient stock",function()
    local f=fixture(); f.set("eat",true); f.states.eat.stock=1
    f.obj:step(0,false,true); assert(#f.requests==0 and f.config().eatDue>0)
end)
test("guild board priority and free only",function()
    local f=fixture(); f.set("guildBoard",true)
    f.states.guild.offers={offer("1h","board",{hours=1}),offer("4h","board",{hours=4}),
        offer("8h","board",{hours=8}),offer("24h","board",{hours=24}),offer("paid","board",{hours=24,free=false})}
    f.obj:step(0,false,true); assert(f.requests[1].target=="24h")
    f.receipt("completed"); f.obj:step(1,false,true)
    f.obj:step(2,false,true); assert(f.requests[2].target=="8h")
    f.receipt("completed"); f.obj:step(3,false,true)
    f.obj:step(4,false,true); assert(f.requests[3].target=="4h")
    f.receipt("completed"); f.obj:step(5,false,true)
    f.obj:step(6,false,true); assert(f.requests[4].target=="1h")
end)
test("guild quests and board toggles",function()
    local f=fixture(); f.set("guildQuests",true)
    f.states.guild.offers={offer("b","board",{hours=24}),offer("q","quest")}
    f.obj:step(0,false,true); assert(f.requests[1].name=="claimGuildQuest")
end)
test("guild failed check retries after five minutes",function()
    local f=fixture(); f.set("guildBoard",true); f.states.guild.ready=false
    f.obj:step(0,false,true); assert(f.config().guildRetryUntil==10300)
    f.states.guild.ready=true; f.states.guild.offers={offer("b","board",{hours=8})}
    f.advance(299); f.obj:step(299,false,true); assert(#f.requests==0)
    f.advance(1); f.obj:step(300,false,true); assert(#f.requests==1)
end)
test("guild successful empty check uses 120 minutes",function()
    local f=fixture(); f.set("guildQuests",true)
    f.obj:step(0,false,true); assert(f.config().guildDue==10000+120*60)
end)
test("Pixelmas only claims",function()
    local f=fixture(); f.set("pixelmasClaim",true)
    f.states.pixelmas.offers={offer("raid","raid"),offer("quest","quest"),offer("claim","claim")}
    f.obj:step(0,false,true); assert(f.requests[1].name=="claimPixelmas" and f.requests[1].target=="claim")
end)
test("ended event stops polling",function()
    local f=fixture(); f.set("pixelmasClaim",true); f.states.pixelmas.ended=true
    f.obj:step(0,false,true); f.obj:step(100,false,true)
    assert(f.reads.pixelmas==1 and f.obj:model().pixelmas.status=="Unavailable")
end)
test("manual and main priority prevent requests",function()
    local f=fixture(); f.set("rewards",true); f.states.rewards.offers={offer("d","daily")}
    f.obj:step(0,true,true); f.obj:step(1,false,false)
    assert(#f.requests==0 and not f.reads.rewards)
end)
test("navigation ownership respected",function()
    local f=fixture(); f.set("rewards",true); f.states.rewards.offers={offer("d","daily")}
    local lease=f.nav:acquire("Play","raid")
    f.obj:step(0,false,true); assert(#f.requests==0 and f.nav.lease==lease)
    f.nav:release(lease); f.obj:step(1,false,true); assert(#f.requests==1)
    f.obj:pause(); assert(not f.nav.lease)
end)
test("unconfirmed result survives restart",function()
    local f=fixture(); f.set("rewards",true); f.states.rewards.offers={offer("d","daily")}
    f.obj:step(0,false,true); f.obj:stop()
    local again=f.make(); again:begin(); again:step(20,false,true)
    assert(#f.requests==1 and not f.nav.lease)
    f.receipt("completed"); again:step(21,false,false)
    again:step(22,false,true); assert(#f.requests==1)
end)
test("mismatched or paid receipt never confirms",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    f.obj:step(0,false,true); f.receipt("completed"); f.states.rewards.result.paid=true
    f.obj:step(1,false,true); assert(f.obj:model().rewards.status=="Blocked" and #f.requests==1)
end)
test("rejection schedules retry without duplicate",function()
    local f=fixture(); f.set("guildBoard",true); f.states.guild.offers={offer("b","board",{hours=1})}
    f.obj:step(0,false,true); f.receipt("rejected"); f.obj:step(1,false,true)
    f.obj:step(2,false,true); assert(#f.requests==1 and f.config().guildRetryUntil==10300)
end)
test("atomic storage required",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    f.host.store.compareAndSwap=nil; f.obj:step(0,false,true)
    assert(#f.requests==0 and not f.nav.lease)
end)
test("submission exception preserves pending",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    local calls=0; f.host.support.request=function() calls=calls+1; error("unknown") end
    f.obj:step(0,false,true); f.obj:step(30,false,true)
    assert(calls==1 and not f.nav.lease)
end)
test("adapter requires approval",function()
    assert(not Adapter.bind({observe=function() end,request=function() end}))
    assert(Adapter.bind({approved=true,observe=function() end,request=function() end}))
end)
test("missing bridge is blocked",function()
    local f=fixture(); f.set("vip",true); f.host.support=nil
    f.obj:step(0,false,true); assert(f.obj:model().rewards.status=="Blocked")
end)
test("concurrent pending is never submitted twice",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    local other=f.make(); other:begin()
    f.obj:step(0,false,true); other:step(1,false,true)
    assert(#f.requests==1)
end)
test("settings failure retains completed food receipt",function()
    local f=fixture(); f.set("eat",true); f.obj:step(0,false,true); f.receipt("completed")
    f.host.store.compareAndSwap=function() return false end
    f.obj:step(1,false,true); f.obj:step(2,false,true)
    assert(#f.requests==1 and f.obj:model().eat.status=="Blocked")
end)
test("unverified settings block new requests",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    f.obj:step(0,false,true,false)
    assert(#f.requests==0 and f.obj:model().rewards.status=="Blocked")
end)
test("application scheduler respects manual and cleans up",function()
    local f=fixture()
    f.host.store.write=function(k,v) f.values[k]=v; return true end
    local now,frame,connections=0,nil,0
    f.host.clock=function() return now end
    f.host.menuOpen=function() return false end
    f.host.connectFrame=function(fn)
        frame=fn; connections=connections+1
        return function() connections=connections-1 end
    end
    f.states.rewards.offers={offer("d","daily")}
    local app=require("app").new(f.host,"123")
    assert(app:set("bossRush",false) and app:set("worldBoss",false))
    assert(app:set("vip",false) and app:set("craft",false) and app:set("eat",false))
    assert(app:set("guildQuests",false) and app:set("guildBoard",false) and app:set("pixelmasClaim",false))
    assert(app:start() and connections==1)
    frame(); app:extend(); now=4; frame(); assert(#f.requests==0)
    app:toggleManual(); now=8; frame(); now=12; frame()
    assert(#f.requests==1 and app.navigation.lease)
    app:stop(); assert(connections==0 and not app.navigation.lease)
end)
test("battle only permits verified non-navigating actions",function()
    local f=fixture(); f.set("vip",true); f.states.rewards.offers={offer("v","vip")}
    f.obj:step(0,false,true,true,true); assert(#f.requests==0)
    f.states.rewards.nonNavigating=true
    f.obj:step(5,false,true,true,true)
    assert(#f.requests==1 and not f.nav.lease)
end)
print("PASS "..passed.." support mock tests (not Roblox runtime)")
