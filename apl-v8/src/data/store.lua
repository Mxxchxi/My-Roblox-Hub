local S=require("data.schema")
local D={}
function D.new(store,encode,decode,userId,account)
    local key="APL_v8_dev_"..userId.."_data_v1"
    local function call(fn,...)
        if type(fn)~="function" then return nil,"Development storage unavailable" end
        local ok,a,b=pcall(fn,...)
        if not ok then return nil,"Development storage failed" end
        return a,b
    end
    local self={}
    function self:load()
        local raw,err=call(store and store.read,key)
        if err then return nil,nil,err end
        if raw==nil then return {schema=1,userId=userId,account=account,generation=0,invDirty=false,gearDirty=false},nil end
        if type(raw)~="string" then return nil,nil,"Invalid data store" end
        local v=call(decode,raw)
        if type(v)~="table" or v.schema~=1 or v.userId~=userId or v.account~=account
            or not S.integer(v.generation,2147483647) or type(v.invDirty)~="boolean" or type(v.gearDirty)~="boolean" then
            return nil,nil,"Data store identity or schema mismatch"
        end
        for _,k in ipairs({"lastInventoryScan","lastGearScan","lastSuccessfulInventoryScan","lastSuccessfulGearScan",
            "lastSuccessfulInventorySync","lastSuccessfulGearSync","lastSuccessfulSync","lastSuperseded"}) do
            if v[k]~=nil and not S.integer(v[k],4102444800) then return nil,nil,"Invalid data timestamp" end
        end
        if v.inventory then
            local x=v.inventory
            if type(x)~="table" or not S.integer(x.at,4102444800) or type(x.items)~="table" then
                return nil,nil,"Invalid stored inventory"
            end
            for _,name in ipairs(S.items) do
                if not S.integer(x.items[name]) then return nil,nil,"Invalid stored inventory" end
            end
        end
        if v.gear then
            local x=v.gear
            if type(x)~="table" or not S.integer(x.at,4102444800) or not S.gear({
                complete=true,account=account,userId=userId,count=x.count,rows=x.rows},account,userId,x.at) then
                return nil,nil,"Invalid stored gear"
            end
        end
        if (v.invDirty and (not v.inventory or not S.integer(v.invGen,2147483647)))
            or (v.gearDirty and (not v.gear or not S.integer(v.gearGen,2147483647))) then
            return nil,nil,"Invalid stored generation"
        end
        return v,raw
    end
    function self:save(old,v)
        if not store or type(store.compareAndSwap)~="function" then return false,"Atomic development store unavailable" end
        local raw=call(encode,v)
        if type(raw)~="string" then return false,"Data encoding failed" end
        local ok=call(store.compareAndSwap,key,old,raw)
        if ok~=true or call(store.read,key)~=raw then return false,"Data store conflict or readback failed" end
        return true
    end
    return self
end
return D
