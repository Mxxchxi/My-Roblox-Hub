package.path="src/?.lua;src/?/init.lua;"..package.path
local H=require("data.gear_history")
local M=require("data.mode")
local C=require("core.config")
local values,n={},0
local function encode(v) n=n+1; local k="encoded"..n;values[k]=C.copy(v);return k end
local checks=0
local function check(v) assert(v);checks=checks+1 end
local c=C.copy(C.defaults)
check(M.selection(c,"Player").mode=="OFF")
c.main="Raid";c.boss="Twin Devils";c.bossRush=true
check(M.selection(c,"Player").boss=="Twin Devils")
c.main="Story";c.storyStage="2-5"
check(M.selection(c,"Player").stage=="2-5")
c.main="Infinity";check(M.selection(c,"Player").mode=="Infinity")
c.main="Boss Rush";check(M.selection(c,"Player")==nil)
c.main="Raid"
local sent,codes={}, {401,200}
local host={modeAccount="Player",encode=encode,wall=function() return 1800000000 end,
 firebase={send=function(body) sent[#sent+1]=values[body];return table.remove(codes,1) end}}
local mode=M.new(host,function() return c end,"123",{add=function() end})
mode:step(0,false);check(#sent==0)
mode:step(0,true);check(mode.status=="Blocked" and #sent==1)
mode:step(1,true);check(#sent==1)
c.main="OFF";mode:step(2,true);check(mode.status=="Confirmed" and #sent==2)
check(sent[2]["accounts/__pm__123"].seen[".sv"]=="timestamp")
local gear={rows={{icon="123:0:0"},{icon="123:0:0"}}}
local h=H.append(nil,gear,1800000000,"Player","123",encode)
check(H.valid(h,"Player","123") and h.samples[1].counts["g123:0:0"]==2)
for i=1,20 do h=H.append(h,gear,1800000000+i*900,"Player","123",encode) end
check(#h.samples==21 and h.at==1800018000)
check(not H.valid(h,"Other","123"))
local reset=H.append(h,gear,h.at+1801,"Player","123",encode)
check(#reset.samples==1)
check(H.append(h,gear,h.at-1,"Player","123",encode)==nil)
check(H.append(nil,{rows={{}}},1800000000,"Player","123",encode)==nil)
print("PASS "..checks.." phase 6.1 Lua checks (mock)")
