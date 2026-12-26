local P={}
local function whole(v) return type(v)=="number" and v>=0 and v==math.floor(v) and v<=2147483647 end
function P.text(v) return type(v)=="string" and #v>0 and #v<=120 end
function P.whole(v) return whole(v) end
function P.quote(s,banner,size)
    if type(s)~="table" or s.ready~=true or s.safeToSummon~=true or s.canSummon~=true then
        return nil,"Game readiness unverified"
    end
    if not P.text(s.stateId) or not whole(s.blueGems) then return nil,"Balance or state unverified" end
    local offer=type(s.offers)=="table" and type(s.offers[banner])=="table" and s.offers[banner][size]
    if type(offer)~="table" or offer.allowed~=true or offer.requiresConfirmation~=false then
        return nil,"Selected summon requires confirmation or is unavailable"
    end
    if offer.currency~="BlueGems" or not whole(offer.cost) or offer.cost<=0 then
        return nil,"Blue Gems price unverified"
    end
    if s.blueGems<offer.cost then return nil,"Insufficient Blue Gems" end
    return offer.cost
end
function P.receipt(s,r)
    local x=type(s)=="table" and s.result
    if type(x)~="table" or x.id~=r.id or x.banner~=r.banner or x.size~=r.size or x.currency~="BlueGems" then return nil end
    if x.status=="completed" and x.spent==r.cost and whole(x.balanceAfter) and P.text(s.stateId) and s.stateId~=r.beforeState then
        return "completed",x.balanceAfter
    end
    if x.status=="rejected" and x.spent==0 then return "failed" end
    return nil
end
return P
