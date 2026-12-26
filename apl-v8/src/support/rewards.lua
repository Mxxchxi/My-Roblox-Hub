local P=require("support.protocol")
local R={}
local order={daily=1,quest=2,achievement=3,vip=4}
function R.plan(s,c)
    if type(s.offers)~="table" then return nil,"Reward list unverified" end
    local best,rank
    for _,o in ipairs(s.offers) do
        if P.freeOffer(o) and order[o.category] and
            ((o.category=="vip" and c.vip) or (o.category~="vip" and c.rewards)) then
            local n=order[o.category]
            if not rank or n<rank then best,rank=o,n end
        end
    end
    if best then return P.action("claimReward",best.id) end
    return nil,"No verified free rewards",true
end
return R
