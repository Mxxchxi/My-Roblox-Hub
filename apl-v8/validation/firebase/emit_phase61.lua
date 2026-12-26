-- Synthetic development fixture. Never use against production.
package.path="src/?.lua;src/?/init.lua;"..package.path
local H=require("data.gear_history")
local M=require("data.mode")
local P=require("data.payload")
local C=require("core.config")
local function encode(v)
    local t=type(v)
    if t=="string" then return '"'..v:gsub('[%z\1-\31\\"]',function(ch) return string.format("\\u%04x",string.byte(ch)) end)..'"' end
    if t=="number" or t=="boolean" then return tostring(v) end
    assert(t=="table")
    local parts={}
    if #v>0 then
        for i=1,#v do parts[i]=encode(v[i]) end
        return "["..table.concat(parts,",").."]"
    end
    for k,x in pairs(v) do assert(type(k)=="string");parts[#parts+1]=encode(k)..":"..encode(x) end
    table.sort(parts)
    return "{"..table.concat(parts,",").."}"
end
local now=tonumber(arg and arg[1]) or os.time()
local gear={at=now,count=1,rows={{item="Test Gear",icon="123456:0:0",uid="one",level=5}}}
local history
for i=20,0,-1 do
    local rows={}
    for j=1,21-i do rows[j]={icon="123456:0:0"} end
    history=assert(H.append(history,{rows=rows},now-i*900,"TestPlayer","123",encode))
end
local cfg=C.copy(C.defaults);cfg.main="Raid";cfg.boss="Twin Devils";cfg.difficulty="ABYSS"
local modeBody
local host={modeAccount="TestPlayer",encode=encode,wall=function() return now end,
    firebase={send=function(body) modeBody=body;return 200 end}}
M.new(host,function() return cfg end,"123",{add=function() end}):step(0,true)
local _,patch=P.build({gear=gear,gearHistory=history,userId="123"},"TestPlayer",encode,false,true)
assert(patch and modeBody)
print('{"mode":'..modeBody..',"gear":'..encode(patch)..'}')
