local P=require("play.protocol")
local W={}
function W.plan(s)
    local a=P.open(s)
    if a then return a end
    if s.screen=="play" then return P.action("openWorldBoss",{},"worldBoss",P.screen("worldBoss"),"Open World Boss") end
    if s.screen=="worldBoss" then return P.action("startWorldBoss",{},"worldBoss battle",P.battle("worldBoss"),"Start World Boss") end
    return nil,"Return to the PLAY menu"
end
function W.ready(s,c,retryAt,now)
    return c.worldBoss and s.worldReady==true and now>=(retryAt or 0)
end
return W
