-- The game owner must provide an approved, bounded, synchronous integration.
local A={}
function A.bind(bridge)
    if type(bridge)~="table" or bridge.approved~=true or type(bridge.observe)~="function"
        or type(bridge.request)~="function" then return nil end
    return {observe=bridge.observe,request=bridge.request}
end
return A
