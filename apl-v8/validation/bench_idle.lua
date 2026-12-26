-- Synthetic Lua CPU-time and heap observations, not Roblox measurements.
package.path="src/?.lua;src/?/init.lua;"..package.path
local App=require("app")
local apps,frames={},{}
local now,active=0,0
local start=os.clock()
for i=1,15 do
    local host={clock=function() return now end,wall=function() return 1700000000+math.floor(now) end,
        menuOpen=function() return false end}
    local index=i
    host.connectFrame=function(fn)
        frames[index]=fn; active=active+1
        return function() frames[index]=nil; active=active-1 end
    end
    apps[i]=App.new(host,tostring(i))
    assert(apps[i]:start())
end
local startup=os.clock()-start
collectgarbage("collect")
local initial=collectgarbage("count")
local samples={}
for batch=1,3 do
    local t=os.clock()
    for _=1,10000 do
        now=now+1/30
        for i=1,15 do frames[i]() end
    end
    local elapsed=os.clock()-t
    collectgarbage("collect")
    samples[batch]={cpu=elapsed,heap=collectgarbage("count")}
end
for i=1,15 do apps[i]:stop() end
assert(active==0)
print(string.format("Synthetic idle: 15 apps, 30000 frames each, startup CPU %.4fs, initial heap %.1f KiB",startup,initial))
for i,v in ipairs(samples) do
    print(string.format("Batch %d: CPU %.4fs, post-GC heap %.1f KiB",i,v.cpu,v.heap))
end
print("After stop: active frame connections "..active.."; no Roblox or V7 runtime measured")
