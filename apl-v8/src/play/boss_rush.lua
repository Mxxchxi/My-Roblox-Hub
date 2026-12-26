local P=require("play.protocol")
local R={}
function R.plan(s)
    local a=P.open(s)
    if a then return a end
    if s.screen=="play" then return P.action("openBossRush",{},"rush",P.screen("rush"),"Open Boss Rush") end
    if s.screen=="rush" then return P.action("startBossRush",{},"bossRush",P.battle("bossRush"),"Start Boss Rush") end
    return nil,"Return to the PLAY menu"
end
function R.ready(s,c,wall,retryAt)
    if not c.bossRush or s.rushReady~=true then return false end
    return wall>=(c.rushLast or 0)+c.rushMinutes*60 and wall>=(retryAt or 0)
end
return R
