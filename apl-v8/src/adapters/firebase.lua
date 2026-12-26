local A={}
-- Only explicitly supplied development transports are accepted. No production URL is supported.
function A.bind(t)
    if type(t)~="table" or t.development~=true or type(t.request)~="function" then return nil end
    local url
    if t.mode=="mock" then url="mock://apl"
    elseif t.mode=="emulator" then
        if type(t.url)~="string" or type(t.namespace)~="string" or not t.namespace:match("^demo%-[a-z0-9%-]+$") then return nil end
        local port=t.url:match("^http://127%.0%.0%.1:(%d+)$") or t.url:match("^http://localhost:(%d+)$")
        if not port or tonumber(port)<1 or tonumber(port)>65535 or type(t.token)~="function" then return nil end
        url=t.url.."/apl.json?ns="..t.namespace
    else return nil end
    local self={}
    function self.send(body)
        local function send(refresh)
            local endpoint=url
            if t.mode=="emulator" then
                local ok,token=pcall(t.token,refresh)
                if not ok or type(token)~="string" or not token:match("^[%w_%.%-]+$") then return nil,"auth unavailable" end
                endpoint=endpoint.."&auth="..token
            end
            local ok,res=pcall(t.request,{method="PATCH",url=endpoint,body=body,contentType="application/json"})
            if not ok or type(res)~="table" then return nil,"network timeout" end
            return tonumber(res.status or res.StatusCode or res.Status),nil,res
        end
        local code,err,res=send(false)
        -- A permission denial is terminal. Refresh only on explicit token-expiry evidence.
        if code==401 and t.mode=="emulator" and res and res.tokenExpired==true then
            code,err=send(true)
        end
        return code,err
    end
    return self
end
return A
