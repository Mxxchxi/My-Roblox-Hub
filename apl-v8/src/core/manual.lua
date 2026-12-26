local M={}
function M.new(minutes,idleSeconds)
    local self={minutes=minutes,idleSeconds=idleSeconds,untilAt=0,idleUntil=0,menuOpen=nil}
    function self:pause(now)
        self.untilAt=math.max(self.untilAt,now+self.minutes*60)
    end
    function self:extend(now)
        self.untilAt=math.max(now,self.untilAt)+self.minutes*60
    end
    function self:resume() self.untilAt=0 end
    function self:update(now,menuOpen)
        if menuOpen==true then
            self.menuOpen=true
        elseif menuOpen==false then
            if self.menuOpen==true or self.menuOpen==nil then self.idleUntil=now+self.idleSeconds end
            self.menuOpen=false
        else
            self.menuOpen=nil
        end
    end
    function self:state(now)
        local left=math.max(0,math.ceil(self.untilAt-now))
        if left>0 then return "manual",left end
        if self.menuOpen==nil then return "unknown",0 end
        if self.menuOpen then return "menu",0 end
        if now<self.idleUntil then return "idle",math.ceil(self.idleUntil-now) end
        return "auto",0
    end
    function self:blocked(now) return self:state(now)~="auto" end
    return self
end
return M
