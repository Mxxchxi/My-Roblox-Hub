-- A development-only, per-account transaction journal. Atomic compare-and-swap
-- is required for automatic requests across concurrent sessions.
local J={}
local function text(v) return type(v)=="string" and #v>0 and #v<=120 end
local function number(v) return type(v)=="number" and v>=0 and v==math.floor(v) and v<=2147483647 end
local function valid(r)
    if type(r)~="table" or r.schema~=1 or not number(r.sequence) then return false end
    if r.status=="idle" then return true end
    if r.status~="pending" and r.status~="completed" and r.status~="failed" then return false end
    return text(r.id) and text(r.beforeState) and (r.banner=="Standard" or r.banner=="Limited")
        and (r.size==1 or r.size==10 or r.size==50) and number(r.cost) and r.cost>0
        and (r.status~="completed" or number(r.balanceAfter))
end
function J.new(store,encode,decode,userId)
    local self={key="APL_v8_dev_"..userId.."_summon_journal_v1"}
    local function call(fn,...)
        if type(fn)~="function" then return nil,"storage capability unavailable" end
        local ok,a,b=pcall(fn,...)
        if not ok then return nil,"storage operation failed" end
        return a,b
    end
    function self:load()
        local raw,err=call(store and store.read,self.key)
        if err then return nil,nil,err end
        if raw==nil then return {schema=1,sequence=0,status="idle"},nil end
        if type(raw)~="string" then return nil,nil,"invalid journal" end
        local r=call(decode,raw)
        if not valid(r) then return nil,nil,"invalid or unsupported journal" end
        return r,raw
    end
    function self:replace(oldRaw,nextRecord)
        if not valid(nextRecord) then return false,"invalid journal record" end
        if not store or type(store.compareAndSwap)~="function" then return false,"atomic journal unavailable" end
        local raw=call(encode,nextRecord)
        if type(raw)~="string" then return false,"journal encoding failed" end
        local ok=call(store.compareAndSwap,self.key,oldRaw,raw)
        if ok~=true then return false,"journal conflict or write failed" end
        local check=call(store.read,self.key)
        if check~=raw then return false,"journal readback failed" end
        return true,raw
    end
    return self
end
return J
