local P=require("support.protocol")
local F={}
function F.craft(s,c)
    if s.food~=c.food or not P.int(s.stock) then return nil,"Food stock unverified" end
    if c.foodLimit<=0 then return nil,"Set a positive stock limit",true end
    if s.stock>=c.foodLimit then return nil,"Stock limit reached",true end
    local r=s.recipe
    if type(r)~="table" or r.allowed~=true or r.requiresConfirmation~=false or r.currency~="Materials"
        or not P.int(r.output) or r.output==0 or not P.int(r.maxBatch)
        or type(r.ingredients)~="table" or type(s.ingredients)~="table" then
        return nil,"Recipe or materials unverified"
    end
    local batch=math.min(r.maxBatch,math.floor((c.foodLimit-s.stock)/r.output))
    local count=0
    for name,needed in pairs(r.ingredients) do
        if not P.text(name) or not P.int(needed) or needed==0 or not P.int(s.ingredients[name]) then
            return nil,"Ingredient quantity unverified"
        end
        count=count+1
        batch=math.min(batch,math.floor(s.ingredients[name]/needed))
    end
    if count==0 then return nil,"Recipe ingredients unverified" end
    if batch<1 then return nil,"Insufficient materials or stock space",true end
    return P.action("craftFood",c.food,batch)
end
function F.eat(s,c)
    if s.food~=c.food or not P.int(s.stock) or not P.int(s.maxEat)
        or s.eatAllowed~=true or s.requiresConfirmation~=false then return nil,"Eating unverified" end
    if s.stock<c.foodAmount or s.maxEat<c.foodAmount then return nil,"Insufficient food or capacity",true end
    return P.action("eatFood",c.food,c.foodAmount)
end
return F
