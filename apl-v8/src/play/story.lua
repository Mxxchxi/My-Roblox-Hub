local P=require("play.protocol")
local S={}
function S.plan(s,c)
    local a=P.open(s)
    if a then return a end
    if s.screen=="play" then return P.action("openStory",{},"storyWorlds",P.screen("storyWorlds"),"Open Story") end
    if s.screen=="storyWorlds" then
        return P.action("selectWorld",{world=c.storyWorld},"storyStages",function(x)
            return x.screen=="storyStages" and x.world==c.storyWorld
        end,"Select World "..c.storyWorld)
    end
    if s.screen=="storyStages" then
        if s.world~=c.storyWorld then return P.action("openStory",{},"storyWorlds",P.screen("storyWorlds"),"Return to Story worlds") end
        if c.storyStage=="" then return nil,"Choose a Story stage in Settings" end
        return P.action("selectStage",{stage=c.storyStage},"storyDetail",function(x)
            return x.screen=="storyDetail" and x.world==c.storyWorld and x.stage==c.storyStage
        end,"Select stage "..c.storyStage)
    end
    if s.screen=="storyDetail" then
        if s.world~=c.storyWorld or s.stage~=c.storyStage then
            return P.action("openStory",{},"storyWorlds",P.screen("storyWorlds"),"Return to Story worlds")
        end
        return P.action("startStory",{},"story",function(x)
            return x.battle=="story" and x.battleWorld==c.storyWorld and x.battleStage==c.storyStage
        end,"Start Story")
    end
    return nil,"Return to the PLAY menu"
end
return S
