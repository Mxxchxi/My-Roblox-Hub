local S=require("data.schema")
local G={}
function G.read(reader,account,userId,at)
    if type(reader)~="function" then return nil,"Gear reader unavailable" end
    local ok,s=pcall(reader)
    if not ok then return nil,"Gear reader failed" end
    return S.gear(s,account,userId,at)
end
return G
