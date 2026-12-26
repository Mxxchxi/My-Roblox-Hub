-- The bridge is supplied by the game integration. Screens and results must be
-- observed from the game; a successful request is never evidence of entry.
local P={}
local screens={closed=true,play=true,raids=true,bosses=true,raidDetail=true,difficulty=true,
    solo=true,raidConfirm=true,storyWorlds=true,storyStages=true,storyDetail=true,
    infinity=true,rush=true,worldBoss=true}
local battles={none=true,raid=true,story=true,infinity=true,bossRush=true,worldBoss=true,paused=true}
function P.valid(s)
    return type(s)=="table" and screens[s.screen]==true and battles[s.battle]==true
end
function P.action(name,args,expected,check,hint)
    return {name=name,args=args or {},expected=expected,check=check,hint=hint or name}
end
function P.screen(name) return function(s) return s.screen==name end end
function P.battle(name) return function(s) return s.battle==name end end
function P.open(s)
    if s.screen=="closed" then
        return P.action("openPlay",{},"play",P.screen("play"),"Open PLAY in the game")
    end
end
function P.canRequest(s)
    return P.valid(s) and s.canNavigate==true and s.battle=="none"
end
return P
