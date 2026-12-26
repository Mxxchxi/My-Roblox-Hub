local S=require("data.schema")
local A={}
function A.bind(bridge,account,userId)
    if type(bridge)~="table" or bridge.approved~=true or not S.account(account)
        or type(userId)~="string" or not userId:match("^%d+$")
        or (type(bridge.inventoryReader)~="function" and type(bridge.gearReader)~="function") then return nil end
    return {account=account,userId=userId,inventoryReader=bridge.inventoryReader,gearReader=bridge.gearReader}
end
return A
