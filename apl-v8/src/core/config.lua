local C = {}
local function integer(v, lo, hi)
    return type(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end
local function copy(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k,v in pairs(t) do r[k] = copy(v) end
    return r
end
C.copy = copy
C.defaults = {
    schema=2, graphics=1, fps=30, speed=2, main="OFF",
    boss="Arsenal Horror", difficulty="KEEP", storyWorld=1, storyStage="",
    bossRush=true, rushMinutes=65, rushRetryMinutes=5, worldBoss=true,
    banner="Standard", summonSize=10, summonEnabled=false, autoResume=false,
    rewards=true, vip=true, rewardMinutes=300, craft=true, eat=true, food="TAIYAKI",
    foodLimit=200, foodAmount=5, foodMinutes=290, guildQuests=true,
    guildBoard=true, pixelmasClaim=true, inventoryMinutes=15, syncMinutes=15,
    guildMinutes=120, manualMinutes=5, idleSeconds=3,
    foodDue=0, eatDue=0, rewardDue=0, guildDue=0, guildRetryUntil=0, pixelmasDue=0, rushLast=0, rushRetryUntil=0, worldRetryUntil=0, inventoryLast=0,
    foodCaps={0,0,0,0,0,0,0,0,0,0}, page="Settings", minimized=false
}
local enums = {
    main={OFF=true,Raid=true,Story=true,Infinity=true},
    boss={["Arsenal Horror"]=true,["Siege Golem"]=true,["Twin Devils"]=true},
    difficulty={KEEP=true,NORMAL=true,NIGHTMARE=true,ABYSS=true},
    banner={Standard=true,Limited=true},
    food={TAIYAKI=true,ONIGIRI=true,DANGO=true,RAMEN=true,["MEAT ON BONE"]=true,
        ["DELUXE SUSHI"]=true,["FIRE CURRY"]=true,["CELESTIAL SHAVED ICE"]=true,
        ["DRAGON BUN"]=true,["COSMIC PARFAIT"]=true},
    page={Play=true,Summon=true,Rewards=true,Food=true,Guild=true,Events=true,Settings=true,Log=true}
}
local ranges = {
    graphics={1,10},fps={1,2147483647},speed={2,3},storyWorld={1,2},
    rushMinutes={1,1440},rushRetryMinutes={1,1440},foodLimit={0,999999},
    foodAmount={1,5},foodMinutes={1,1440},rewardMinutes={1,1440},inventoryMinutes={0,1440},
    syncMinutes={1,1440},guildMinutes={1,1440},manualMinutes={1,60},
    idleSeconds={1,60},foodDue={0,4102444800},eatDue={0,4102444800},rewardDue={0,4102444800},
    guildDue={0,4102444800},guildRetryUntil={0,4102444800},pixelmasDue={0,4102444800},
    rushLast={0,4102444800},rushRetryUntil={0,4102444800},worldRetryUntil={0,4102444800},inventoryLast={0,4102444800}
}
local function valid(k,v)
    if enums[k] then return enums[k][v] == true end
    if ranges[k] then return integer(v, ranges[k][1], ranges[k][2]) end
    if k=="summonSize" then return v==1 or v==10 or v==50 end
    if k=="storyStage" then
        return type(v)=="string" and (v=="" or (#v<=7 and v:match("^%d+%-%d+$")~=nil))
    end
    return type(C.defaults[k])=="boolean" and type(v)=="boolean"
end
function C.validate(input)
    local out=copy(C.defaults)
    if type(input)~="table" then return out end
    for k in pairs(C.defaults) do
        if k=="foodCaps" and type(input[k])=="table" then
            for i=1,10 do if integer(input[k][i],0,999999) then out[k][i]=input[k][i] end end
        elseif k~="schema" and valid(k,input[k]) then out[k]=input[k] end
    end
    return out
end
function C.set(current, key, value)
    if key=="schema" or key=="foodCaps" or C.defaults[key]==nil or not valid(key,value) then return nil,"invalid setting" end
    local out=copy(current); out[key]=value
    return out
end
return C
