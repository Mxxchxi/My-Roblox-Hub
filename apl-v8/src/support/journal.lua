local P=require("support.protocol")
local J={}
local names={claimReward=true,craftFood=true,eatFood=true,claimGuildQuest=true,guildBoard=true,claimPixelmas=true}
local groups={rewards=true,craft=true,eat=true,guild=true,pixelmas=true}
local function valid(r)
    if type(r)~="table" or r.schema~=1 or not P.int(r.sequence) then return false end
    if type(r.done)~="table" or #r.done>512 then return false end
    for _,v in ipairs(r.done) do
        if type(v)~="table" or not groups[v.group] or not P.text(v.target) then return false end
    end
    if r.status=="idle" then return true end
    return r.status=="pending" and groups[r.group] and names[r.name] and P.text(r.id)
        and P.text(r.beforeState) and type(r.target)=="string" and #r.target>0 and #r.target<=100
        and r.target:match("^[%w_%.:%- ]+$") and P.int(r.quantity) and r.quantity>0
        and type(r.createdAt)=="number" and r.createdAt>=0 and r.createdAt<=4102444800
        and r.createdAt==math.floor(r.createdAt)
end
function J.new(store,encode,decode,userId)
    local key="APL_v8_dev_"..userId.."_support_journal_v1"
    local function call(fn,...)
        if type(fn)~="function" then return nil,"Storage capability unavailable" end
        local ok,a,b=pcall(fn,...)
        if not ok then return nil,"Storage operation failed" end
        return a,b
    end
    local self={}
    function self:load()
        local raw,err=call(store and store.read,key)
        if err then return nil,nil,err end
        if raw==nil then return {schema=1,status="idle",sequence=0,done={}},nil end
        if type(raw)~="string" then return nil,nil,"Invalid support journal" end
        local r=call(decode,raw)
        if not valid(r) then return nil,nil,"Invalid support journal" end
        return r,raw
    end
    function self:replace(old,record)
        if not valid(record) then return false,"Invalid support record" end
        if not store or type(store.compareAndSwap)~="function" then return false,"Atomic storage unavailable" end
        local raw=call(encode,record)
        if type(raw)~="string" then return false,"Journal encoding failed" end
        local ok=call(store.compareAndSwap,key,old,raw)
        if ok~=true then return false,"Journal conflict or write failed" end
        local check=call(store.read,key)
        if check~=raw then return false,"Journal readback failed" end
        return true
    end
    return self
end
return J
