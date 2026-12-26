local S={}
S.items={"Blue Gems","Paid Gems","Pet Egg","Beast Egg","Mythic Token","Guild Loot Bag","World Boss Loot Bag",
    "Arena Ticket","Elemental Key","Crest Token","Ore","Small XP Scroll","Medium XP Scroll","Large XP Scroll"}
local allowed={}
for _,name in ipairs(S.items) do allowed[name]=true end
function S.integer(v,max) return type(v)=="number" and v>=0 and v<=(max or 9007199254740991) and v==math.floor(v) end
function S.account(name) return type(name)=="string" and #name>=1 and #name<=20 and name:match("^[A-Za-z0-9_]+$")~=nil end
function S.asset(v)
    if type(v)~="string" or #v>65 then return nil end
    local id=v:match("^(%d+)$") or v:match("^rbxassetid://(%d+)$")
    if id and #id<=20 and not id:match("^0+$") then return id end
    local a,x,y=v:match("^(%d+):(%d+):(%d+)$")
    if a and #a<=20 and not a:match("^0+$") and #x<=6 and #y<=6 then return a..":"..x..":"..y end
end
local function label(v)
    if type(v)=="string" and #v>0 and #v<=120 and not v:find("[%c]") then return v end
end
function S.identity(s,account,userId)
    return type(s)=="table" and s.complete==true and s.account==account and tostring(s.userId)==userId
        and S.account(account) and type(userId)=="string" and userId:match("^%d+$")~=nil
end
function S.inventory(s,account,userId,at)
    if not S.identity(s,account,userId) or type(s.items)~="table" then return nil,"Inventory completeness or identity unverified" end
    local items,meta,n={},{},0
    for name,v in pairs(s.items) do
        if allowed[name] then
            local qty=type(v)=="table" and v.qty or v
            if not S.integer(qty) then return nil,"Invalid quantity: "..name end
            items[name]=qty; n=n+1
            if type(v)=="table" then
                meta[name]={icon=S.asset(v.icon),rarity=label(v.rarity)}
            end
        end
    end
    if n==0 then return nil,"No verified inventory quantities" end
    return {at=at,items=items,meta=meta}
end
local fields={"item","icon","rarity","rank","pct","level","kind","uid"}
function S.gear(s,account,userId,at)
    if not S.identity(s,account,userId) or not S.integer(s.count,500) or type(s.rows)~="table"
        or #s.rows~=s.count then return nil,"Gear completeness or identity unverified" end
    local rows,ids={},{}
    for i=1,s.count do
        local v=s.rows[i]
        if type(v)~="table" then return nil,"Invalid gear row" end
        local r={item=label(v.item),icon=S.asset(v.icon),rarity=label(v.rarity),rank=label(v.rank),kind=label(v.kind),uid=label(v.uid)}
        if not r.item and not r.icon then return nil,"Gear identity unreadable" end
        if v.icon~=nil and not r.icon then return nil,"Invalid gear asset" end
        if v.pct~=nil then
            if type(v.pct)~="number" or v.pct~=v.pct or v.pct<0 or v.pct>100 then return nil,"Invalid gear quality" end
            r.pct=v.pct
        end
        if v.level~=nil then
            if not S.integer(v.level,2147483647) then return nil,"Invalid gear upgrade" end
            r.level=v.level
        end
        if v.uid~=nil and not r.uid then return nil,"Invalid gear UID" end
        if r.uid then
            if ids[r.uid] then return nil,"Duplicate gear UID" end
            ids[r.uid]=true
        end
        rows[i]=r
    end
    for k in pairs(s.rows) do
        if type(k)~="number" or k<1 or k>s.count or k~=math.floor(k) then return nil,"Sparse gear rows" end
    end
    return {at=at,rows=rows,count=s.count}
end
-- A complete list can still contain an incomplete identified row.
function S.gearCoverage(old,new)
    local byId={}
    for _,r in ipairs(old or {}) do if r.uid then byId[r.uid]=r end end
    for _,r in ipairs(new or {}) do
        local previous=r.uid and byId[r.uid]
        if previous then
            for _,k in ipairs(fields) do
                if previous[k]~=nil and r[k]==nil then
                    return false,"Gear field unverified: "..k
                end
            end
        end
    end
    return true
end
local function signature(r)
    local out={}
    for _,k in ipairs(fields) do
        local v=r[k]
        out[#out+1]=v==nil and "-" or (#tostring(v)..":"..tostring(v))
    end
    return table.concat(out,"|")
end
function S.diff(old,new)
    local a={added=0,removed=0,updated=0,unchanged=0}
    local byId,anonymous={},{}
    for _,r in ipairs(old or {}) do
        if r.uid then byId[r.uid]=r
        else local k=signature(r); anonymous[k]=(anonymous[k] or 0)+1 end
    end
    for _,r in ipairs(new or {}) do
        if r.uid then
            local prev=byId[r.uid]
            if not prev then a.added=a.added+1
            elseif signature(prev)==signature(r) then a.unchanged=a.unchanged+1; byId[r.uid]=nil
            else a.updated=a.updated+1; byId[r.uid]=nil end
        else
            local k=signature(r)
            if (anonymous[k] or 0)>0 then anonymous[k]=anonymous[k]-1; a.unchanged=a.unchanged+1
            else a.added=a.added+1 end
        end
    end
    for _ in pairs(byId) do a.removed=a.removed+1 end
    for _,n in pairs(anonymous) do a.removed=a.removed+n end
    return a
end
-- Dashboard expects a JSON string containing an array, including for an empty bag.
function S.gearJson(g,encode)
    local rows={}
    for i,r in ipairs(g.rows) do
        local ok,raw=pcall(encode,r)
        if not ok or type(raw)~="string" then return nil end
        rows[i]=raw
    end
    return '{"at":'..g.at..',"bag":{"count":'..g.count..',"rows":['..table.concat(rows,",")..']}}'
end
return S
