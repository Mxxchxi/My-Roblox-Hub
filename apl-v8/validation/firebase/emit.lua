-- Synthetic fixture only. Emit the actual Lua payload builder's legacy PATCH.
package.path="src/?.lua;src/?/init.lua;"..package.path
local S=require("data.schema")
local P=require("data.payload")
local function encode(v)
    local t=type(v)
    if t=="string" then
        return '"'..v:gsub('[%z\1-\31\\"]',function(ch)
            return string.format("\\u%04x",string.byte(ch))
        end)..'"'
    end
    if t=="number" or t=="boolean" then return tostring(v) end
    assert(t=="table","unsupported JSON value")
    local parts={}
    for k,x in pairs(v) do
        assert(type(k)=="string","object keys required")
        parts[#parts+1]=encode(k)..":"..encode(x)
    end
    table.sort(parts)
    return "{"..table.concat(parts,",").."}"
end
local items={}
for i,name in ipairs(S.items) do items[name]=i end
local state={inventory={at=1700000000,items=items},
    gear={at=1700000000,count=2,rows={
        {item="Test Gear",icon="123456:0:0",rank="A",pct=75,level=5,uid="one"},
        {item="Test Gear",icon="123456:0:0",rank="B",pct=70,level=1,uid="two"}
    }}}
local body,err=P.build(state,"TestPlayer",encode,true,true)
assert(body,err)
print(body)
