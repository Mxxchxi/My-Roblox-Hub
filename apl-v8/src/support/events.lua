local P=require("support.protocol")
local E={}
function E.plan(s)
    if s.ended==true then return nil,"Pixelmas unavailable",true,true end
    if s.available~=true or type(s.offers)~="table" then return nil,"Pixelmas availability unverified" end
    for _,o in ipairs(s.offers) do
        if P.freeOffer(o) and o.category=="claim" then return P.action("claimPixelmas",o.id) end
    end
    return nil,"No verified free Pixelmas claims",true
end
return E
