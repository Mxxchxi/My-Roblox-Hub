local P={}
function P.text(v)
    return type(v)=="string" and #v>0 and #v<=100 and v:match("^[%w_%.:%-]+$")~=nil
end
function P.int(v)
    return type(v)=="number" and v>=0 and v<=2147483647 and v==math.floor(v)
end
function P.ready(s)
    return type(s)=="table" and s.ready==true and s.safe==true and s.complete==true and P.text(s.stateId)
end
function P.freeOffer(o)
    return type(o)=="table" and P.text(o.id) and o.available==true and o.free==true
        and o.requiresConfirmation==false
end
function P.action(name,target,quantity)
    return {name=name,target=target,quantity=quantity or 1}
end
function P.receipt(s,r)
    local x=type(s)=="table" and s.result
    if type(x)~="table" or x.id~=r.id or x.name~=r.name or x.target~=r.target
        or x.quantity~=r.quantity or x.paid~=false then return nil end
    if x.status=="completed" and P.text(s.stateId) and s.stateId~=r.beforeState then return "completed" end
    if x.status=="rejected" and x.applied==0 then return "rejected" end
end
return P
