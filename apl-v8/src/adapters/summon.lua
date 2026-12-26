-- Only a game-owner supplied integration can provide this capability.
-- Its request function must enforce the quoted state, currency, price and
-- idempotency key at the game boundary. It must never purchase currency.
local A={}
function A.bind(bridge)
    if type(bridge)~="table" or bridge.approved~=true
        or type(bridge.observe)~="function" or type(bridge.request)~="function" then return nil end
    return {observe=bridge.observe,request=bridge.request}
end
return A
