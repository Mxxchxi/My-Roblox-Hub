local S=require("data.schema")
local H={window=18000,gap=1800,maxSamples=32}
local function key(row)
    if row.icon then return "g"..row.icon end
    if row.item then return "n:"..row.item end
end
function H.valid(h,account,userId)
    if type(h)~="table" or h.schema~=1 or h.account~=account or h.userId~=userId
        or not S.account(account) or type(userId)~="string" or not userId:match("^%d+$")
        or not S.account("__v8g__"..userId) or h.gap~=H.gap
        or type(h.samples)~="table" or #h.samples<1 or #h.samples>H.maxSamples then return false end
    local previous=-1
    for i,s in ipairs(h.samples) do
        if type(s)~="table" or not S.integer(s.at,4102444800) or s.at<=previous or type(s.counts)~="table" then return false end
        previous=s.at
        local total=0
        for k,v in pairs(s.counts) do
            if type(k)~="string" or not ((k:sub(1,1)=="g" and S.asset(k:sub(2)))
                or (k:sub(1,2)=="n:" and #k>2 and #k<=122 and not k:find("[%c]")))
                or not S.integer(v,500) or v==0 then return false end
            total=total+v
        end
        if total>500 then return false end
    end
    for k in pairs(h.samples) do
        if type(k)~="number" or k<1 or k>#h.samples or k~=math.floor(k) then return false end
    end
    return h.at==previous
end
-- Store observations, never inferred drop events. Gaps reset coverage.
function H.append(old,gear,wall,account,userId,encode)
    if not S.integer(wall,4102444800) then return nil end
    local samples={}
    if H.valid(old,account,userId) then
        if wall<old.at then return nil end
        if wall==old.at then return old end
        if wall-old.at<=H.gap then
            for i,s in ipairs(old.samples) do samples[i]=s end
        end
    end
    local counts={}
    for _,r in ipairs(gear.rows) do
        local k=key(r)
        if not k then return nil end
        counts[k]=(counts[k] or 0)+1
    end
    samples[#samples+1]={at=wall,counts=counts}
    while #samples>1 and samples[2].at<=wall-H.window do table.remove(samples,1) end
    while #samples>H.maxSamples do table.remove(samples,1) end
    local out={schema=1,account=account,userId=userId,at=wall,gap=H.gap,samples=samples}
    if not H.valid(out,account,userId) then return nil end
    while #samples>0 do
        local ok,raw=pcall(encode,out)
        if ok and type(raw)=="string" and #raw<=31000 then return out end
        if #samples==1 then return nil end
        table.remove(samples,1)
    end
end
return H
