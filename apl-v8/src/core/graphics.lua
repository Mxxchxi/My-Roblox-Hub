local G={}
function G.apply(host,quality,fps)
    local results={}
    for _,entry in ipairs({{"graphics",quality},{"fps",fps}}) do
        local fn=host[entry[1]]
        local status="unsupported"
        if type(fn)=="function" then
            local ok,value=pcall(fn,entry[2])
            if ok and value=="confirmed" then status="confirmed"
            elseif ok and value=="requested" then status="requested"
            elseif not ok then status="failed" end
        end
        results[entry[1]]=status
    end
    return results
end
return G
