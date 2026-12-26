local S=require("data.schema")
local I={}
function I.read(reader,account,userId,at)
    if type(reader)~="function" then return nil,"Inventory reader unavailable" end
    local ok,s=pcall(reader)
    if not ok then return nil,"Inventory reader failed" end
    local result,err=S.inventory(s,account,userId,at)
    if not result then return nil,err end
    for _,name in ipairs(S.items) do
        if result.items[name]==nil then return nil,"Inventory quantity unverified: "..name end
    end
    return result
end
return I
