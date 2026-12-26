local P=require("support.protocol")
local G={}
local priority={[24]=1,[8]=2,[4]=3,[1]=4}
function G.plan(s,c)
    if type(s.offers)~="table" then return nil,"Guild list unverified" end
    local best,rank
    for _,o in ipairs(s.offers) do
        if P.freeOffer(o) then
            local n
            if o.category=="quest" and c.guildQuests then n=0
            elseif o.category=="board" and c.guildBoard and priority[o.hours] then n=priority[o.hours] end
            if n and (not rank or n<rank) then best,rank=o,n end
        end
    end
    if best then return P.action(best.category=="quest" and "claimGuildQuest" or "guildBoard",best.id) end
    return nil,"No verified free guild offers",true
end
return G
