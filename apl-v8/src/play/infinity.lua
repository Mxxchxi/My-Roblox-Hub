local P=require("play.protocol")
local I={}
function I.plan(s)
    local a=P.open(s)
    if a then return a end
    if s.screen=="play" then return P.action("openInfinity",{},"infinity",P.screen("infinity"),"Open Infinity") end
    if s.screen=="infinity" then return P.action("startInfinity",{},"infinity battle",P.battle("infinity"),"Start Infinity") end
    return nil,"Return to the PLAY menu"
end
return I
