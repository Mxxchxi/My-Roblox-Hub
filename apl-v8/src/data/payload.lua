local S=require("data.schema")
local History=require("data.gear_history")
local P={}
function P.build(state,account,encode,includeInv,includeGear)
    if not S.account(account) then return nil,"Invalid account" end
    local patch={}
    local stamp={[".sv"]="timestamp"}
    local base="accounts/"..account
    patch[base.."/seen"]=stamp
    if includeInv then
        local inv=state.inventory
        if not inv or type(inv.items)~="table" or not S.integer(inv.at,4102444800) then return nil,"Invalid inventory" end
        local slot=tostring(math.floor(inv.at/300)%2016)
        for _,name in ipairs(S.items) do
            local v=inv.items[name]
            if not S.integer(v) then return nil,"Incomplete inventory" end
            patch[base.."/items/"..name]={v=v,t=stamp}
            patch["history/"..account.."/"..slot.."/items/"..name]=v
        end
        patch["history/"..account.."/"..slot.."/seen"]=stamp
    end
    if includeGear then
        local gear=state.gear
        if not gear then return nil,"Invalid gear" end
        local raw=S.gearJson(gear,encode)
        -- Byte limit is deliberately conservative relative to Firebase string length.
        if not raw or #raw>32000 then return nil,"Gear exceeds 32000-byte limit or encoding failed" end
        patch[base.."/gear"]=raw
        if state.gearHistory then
            if not History.valid(state.gearHistory,account,state.userId) or state.gearHistory.at~=gear.at then return nil,"Invalid gear history" end
            local ok,history=pcall(encode,state.gearHistory)
            if not ok or type(history)~="string" or #history>32000 then return nil,"Invalid gear history size" end
            patch["accounts/__v8g__"..state.userId]={seen=stamp,gear=history}
        end
    end
    local ok,body=pcall(encode,patch)
    if not ok or type(body)~="string" then return nil,"Patch encoding failed" end
    return body,patch
end
-- Revalidate persisted snapshots before constructing any outbound paths.
function P.restore(p,account,userId,encode)
    if type(p)~="table" then return nil,"Invalid pending payload" end
    local state={}
    if p.invGen then
        local v=p.inventory
        if type(v)~="table" or not S.integer(v.at,4102444800) then return nil,"Invalid pending inventory" end
        local inv=S.inventory({complete=true,account=account,userId=userId,items=v.items},account,userId,v.at)
        if not inv then return nil,"Invalid pending inventory" end
        for _,name in ipairs(S.items) do if inv.items[name]==nil then return nil,"Incomplete pending inventory" end end
        state.inventory=inv
    end
    if p.gearGen then
        local v=p.gear
        if type(v)~="table" or not S.integer(v.at,4102444800) then return nil,"Invalid pending gear" end
        local gear=S.gear({complete=true,account=account,userId=userId,count=v.count,rows=v.rows},account,userId,v.at)
        if not gear then return nil,"Invalid pending gear" end
        state.gear=gear
        if p.gearHistory then
            if not History.valid(p.gearHistory,account,userId) or p.gearHistory.at~=gear.at then return nil,"Invalid pending gear history" end
            state.gearHistory=p.gearHistory; state.userId=userId
        end
    end
    if not p.invGen and not p.gearGen then return nil,"Empty pending payload" end
    return P.build(state,account,encode,p.invGen~=nil,p.gearGen~=nil)
end
return P
