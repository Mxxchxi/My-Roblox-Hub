local L={}
function L.new(wall,version,capacity)
    local self={rows={},capacity=capacity or 200}
    function self:add(module,state,result,reason,cooldown)
        local row={time=wall(),version=version,module=module,state=state,result=result,reason=reason,cooldown=cooldown}
        self.rows[#self.rows+1]=row
        if #self.rows>self.capacity then table.remove(self.rows,1) end
        return row
    end
    function self:clear() self.rows={} end
    function self:format()
        local lines={}
        for i,r in ipairs(self.rows) do
            lines[i]=string.format("%s | %s | %s | %s | %s | %s | %s",tostring(r.time),r.version,
                tostring(r.module),tostring(r.state),tostring(r.result),tostring(r.reason or "-"),tostring(r.cooldown or "-"))
        end
        return table.concat(lines,"\n")
    end
    return self
end
return L
