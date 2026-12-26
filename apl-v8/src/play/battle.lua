local P=require("play.protocol")
local B={}
function B.returnPlan(s)
    if s.battle=="paused" and s.returnAvailable==true then
        return P.action("backToBattle",{},"battle resumed",function(x)
            return x.battle~="paused" and x.battle~="none"
        end,"Select Back to Battle")
    end
end
function B.speedPlan(s,c)
    if s.battle=="none" or s.battle=="paused" or s.speed==c.speed then return nil end
    if s.canSpeed~=true or type(s.supportedSpeeds)~="table" or s.supportedSpeeds[c.speed]~=true then
        return nil,"Requested speed is not confirmed supported"
    end
    return P.action("setSpeed",{speed=c.speed},"speed "..c.speed,function(x)
        return x.speed==c.speed and x.battle==s.battle and (s.battleId==nil or x.battleId==s.battleId)
    end,"Set battle speed to "..c.speed.."x")
end
return B
