local A={}
-- Attestation must come from the game owner. Observation alone permits manual guidance.
function A.bind(bridge)
    if type(bridge)~="table" or bridge.approved~=true or type(bridge.observe)~="function" then return nil end
    return {observe=bridge.observe,request=type(bridge.request)=="function" and bridge.request or nil}
end
return A
