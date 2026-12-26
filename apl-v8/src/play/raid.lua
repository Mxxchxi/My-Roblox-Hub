local P=require("play.protocol")
local R={}
function R.plan(s,c)
    local a=P.open(s)
    if a then return a end
    if s.screen=="play" then return P.action("openRaids",{},"raids",P.screen("raids"),"Select Raids") end
    if s.screen=="raids" then return P.action("viewBosses",{},"bosses",P.screen("bosses"),"Select View Bosses") end
    if s.screen=="bosses" then
        return P.action("selectRaidBoss",{boss=c.boss},"raidDetail",function(x)
            return x.screen=="raidDetail" and x.boss==c.boss
        end,"Select "..c.boss)
    end
    if s.screen=="raidDetail" then
        if s.boss~=c.boss then
            return P.action("viewBosses",{},"bosses",P.screen("bosses"),"Return to View Bosses")
        end
        if c.difficulty~="KEEP" and s.difficulty~=c.difficulty then
            return P.action("openDifficulty",{},"difficulty",P.screen("difficulty"),"Open Difficulty")
        end
        return P.action("playSolo",{},"solo",function(x)
            return x.screen=="solo" or x.screen=="raidConfirm" or x.battle=="raid"
        end,"Select Play Solo")
    end
    if s.screen=="difficulty" then
        if c.difficulty=="KEEP" then return P.action("backToRaid",{},"raidDetail",P.screen("raidDetail"),"Return to raid details") end
        return P.action("selectDifficulty",{difficulty=c.difficulty},"raidDetail",function(x)
            return x.screen=="raidDetail" and x.difficulty==c.difficulty
        end,"Select "..c.difficulty)
    end
    if s.screen=="solo" or s.screen=="raidConfirm" then
        if s.boss~=c.boss then return nil,"Selected raid boss unverified or differs" end
        if c.difficulty~="KEEP" and s.difficulty~=c.difficulty then return nil,"Raid difficulty unverified" end
        return P.action("startRaid",{},"raid",function(x)
            return x.battle=="raid" and x.battleBoss==c.boss
                and (c.difficulty=="KEEP" or x.battleDifficulty==c.difficulty)
        end,"Select Start Raid")
    end
    return nil,"Return to the PLAY menu"
end
return R
