local Config=require("core.config")
local M={}
local function flag(v)
    if v=="1" then return true end
    if v=="0" then return false end
end
-- Read-only parser for the V7 v1 string. Only an allowlist is copied.
function M.fromV7(raw)
    if type(raw)~="string" or #raw>920 or not raw:match("^v1 ") then return nil,"invalid legacy settings" end
    local banner,size=raw:match("^v1 (%a+) (%d+) ")
    if not banner then return nil,"invalid legacy header" end
    local fields={}
    for k,v in raw:gmatch(" ([%a%d]+)=([^%s]+)") do fields[k]=v end
    local t={banner=banner,summonSize=tonumber(size)}
    local function pair(k) return (fields[k] or ""):match("^(%d+),(%d+)$") end
    local main=tonumber(fields.main)
    t.main=({[0]="OFF",[1]="Story",[2]="Infinity",[3]="Raid"})[main]
    t.autoResume=flag(fields.resume)
    local boss=tonumber((fields.raid or ""):match("^(%d+),%d+$"))
    t.boss=({"Arsenal Horror","Siege Golem","Twin Devils"})[boss or 0]
    local diff=tonumber((fields.cycle or ""):match("^(%d+),%d+$"))
    t.difficulty=({[0]="KEEP",[1]="NORMAL",[2]="NIGHTMARE",[3]="ABYSS"})[diff]
    local story,world=(fields.story or ""):match("^(%d+%-%d+),([12])$")
    t.storyStage,t.storyWorld=story,tonumber(world)
    local rush,minutes,last=(fields.rush or ""):match("^([01]),(%d+),(%d+)$")
    t.bossRush,t.rushMinutes,t.rushLast=flag(rush),tonumber(minutes),tonumber(last)
    t.worldBoss=flag(fields.wb)
    local food,craft,eat=(fields.food or ""):match("^(%d+),([01]),([01])$")
    t.food=({"TAIYAKI","ONIGIRI","DANGO","RAMEN","MEAT ON BONE","DELUXE SUSHI","FIRE CURRY","CELESTIAL SHAVED ICE","DRAGON BUN","COSMIC PARFAIT"})[tonumber(food) or 0]
    t.craft,t.eat=flag(craft),flag(eat)
    t.foodMinutes=tonumber(fields.foodMinutes)
    t.foodDue=tonumber(fields.kitchen)
    local amount=(fields.meals or ""):match("^(%d+),%d+$")
    t.foodAmount=tonumber(amount)
    local caps={}
    for n in (fields.caps or ""):gmatch("%d+") do caps[#caps+1]=tonumber(n) end
    t.foodCaps=caps
    t.foodLimit=caps[tonumber(food) or 1]
    local rewards,due=(fields.rewards or ""):match("^([01]),(%d+)$")
    t.rewards,t.rewardDue=flag(rewards),tonumber(due)
    t.vip=flag(fields.vip)
    local guild=fields.guild or ""
    if #guild==3 then t.guildQuests=flag(guild:sub(2,2)); t.guildBoard=flag(guild:sub(3,3)) end
    local _,claim=(fields.pixel2 or ""):match("^([01]),([01])$")
    t.pixelmasClaim=flag(claim)
    local q,f=pair("roblox"); t.graphics,t.fps=tonumber(q),tonumber(f)
    local im,il=pair("items"); t.inventoryMinutes,t.inventoryLast=tonumber(im),tonumber(il)
    -- No tokens, pairing, pending operations or retired feature settings.
    return Config.validate(t)
end
return M
