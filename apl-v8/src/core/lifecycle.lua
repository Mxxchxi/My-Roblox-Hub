local L={}
function L.new(onError)
    local self={generation=0,scope=nil}
    function self:stop()
        local scope=self.scope
        if not scope then return end
        self.scope=nil
        self.generation=self.generation+1
        for i=#scope.resources,1,-1 do
            local ok,err=pcall(scope.resources[i])
            if not ok and onError then onError(tostring(err)) end
        end
        scope.resources={}
    end
    function self:start(init)
        if self.scope then return false,"already running" end
        self.generation=self.generation+1
        local generation=self.generation
        local scope={resources={}}
        self.scope=scope
        function scope:own(dispose)
            assert(type(dispose)=="function","disposer required")
            if self~=self.owner.scope then dispose(); return end
            self.resources[#self.resources+1]=dispose
        end
        function scope:guard(fn)
            return function(...)
                if self.owner.generation==generation and self.owner.scope==self then return fn(...) end
            end
        end
        scope.owner=self
        local ok,err=pcall(init,scope)
        if not ok then self:stop(); return false,tostring(err) end
        return true
    end
    return self
end
return L
