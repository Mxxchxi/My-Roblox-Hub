local S={}
function S.new(onError)
    local self={tasks={},order={},running=false,nextWake=nil}
    function self:add(id,interval,fn,whenPaused)
        assert(not self.tasks[id] and interval>0 and type(fn)=="function","invalid task")
        self.nextWake=nil
        self.tasks[id]={interval=interval,fn=fn,whenPaused=whenPaused==true}
        self.order[#self.order+1]=id
    end
    function self:remove(id)
        self.nextWake=nil
        self.tasks[id]=nil
        for i=#self.order,1,-1 do if self.order[i]==id then table.remove(self.order,i) end end
    end
    function self:reset()
        for _,task in pairs(self.tasks) do task.nextAt=nil end
        self.running=false
        self.nextWake=nil
    end
    function self:step(now,paused)
        if self.running then return end
        if self.nextWake and now<self.nextWake and self.lastPaused==paused then return end
        self.running=true
        self.lastPaused=paused
        local ids={}
        for i,id in ipairs(self.order) do ids[i]=id end
        for _,id in ipairs(ids) do
            local task=self.tasks[id]
            if task and not task.failed and (task.whenPaused or not paused) and (not task.nextAt or now>=task.nextAt) then
                task.nextAt=now+task.interval
                local ok,err=pcall(task.fn,now,paused)
                if not ok then
                    task.failed=true
                    if onError then pcall(onError,id,tostring(err)) end
                end
            end
        end
        local wake=nil
        for _,task in pairs(self.tasks) do
            if not task.failed and (task.whenPaused or not paused) then
                local t=task.nextAt or now
                if not wake or t<wake then wake=t end
            end
        end
        self.nextWake=wake
        self.running=false
    end
    return self
end
return S
