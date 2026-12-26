local P=require("summon.protocol")
local Journal=require("summon.journal")
local S={}
local LEASE_SECONDS=12
function S.new(host,nav,getConfig,userId,log)
    local journal=Journal.new(host.store,host.encode,host.decode,userId)
    local self={armed=false,status="Blocked",reason="Not armed",lease=nil,leaseUntil=0,reconcile=false}
    local function status(state,reason)
        if self.status~=state or self.reason~=reason then
            self.status,self.reason=state,reason
            log:add("Summon",state,state=="Confirmed" and "success" or "info",reason)
        end
    end
    local function release()
        if self.lease then nav:release(self.lease); self.lease=nil end
    end
    local function observe()
        if not host.summon or type(host.summon.observe)~="function" then return nil end
        local ok,s=pcall(host.summon.observe)
        if ok and type(s)=="table" then return s end
    end
    function self:model()
        return {status=self.status,reason=self.reason,armed=self.armed}
    end
    function self:begin(loaded)
        local r,_,err=journal:load()
        self.reconcile=r and r.status=="pending" or false
        self.armed=loaded==true and getConfig().autoResume==true and getConfig().summonEnabled==true
        if r and r.status=="failed" then
            self.armed=false
            status("Failed","Game rejected summon; acknowledge before retry")
        elseif not r then
            self.armed=false
            status("Blocked",err or "Journal unavailable")
        else
            status("Blocked",self.reconcile and "Pending result unconfirmed; no further summons"
                or (self.armed and "Awaiting verified game state" or "Not armed"))
        end
    end
    function self:arm()
        local r,_,err=journal:load()
        if not r then self.armed=false; status("Blocked",err or "Journal unavailable"); return false end
        self.reconcile=r.status=="pending"
        if r.status=="failed" then
            self.armed=false; status("Failed","Game rejected summon; acknowledge before retry"); return false
        end
        self.armed=getConfig().summonEnabled==true
        status("Blocked",self.reconcile and "Pending result unconfirmed; no further summons"
            or (self.armed and "Awaiting verified game state" or "Not armed"))
        return self.armed
    end
    function self:pause() release() end
    function self:stop()
        release(); self.armed=false
        if not self.reconcile then status("Blocked","Not armed") end
    end
    -- Only a verified rejection may be acknowledged. Pending requests cannot be cleared here.
    function self:acknowledgeFailure()
        local r,raw,err=journal:load()
        if not r then return false,err end
        if r.status~="failed" then return false,"No verified failure to acknowledge" end
        local ok,why=journal:replace(raw,{schema=1,sequence=r.sequence,status="idle"})
        if ok then
            self.reconcile=false; self.armed=false
            status("Blocked","Failure acknowledged; arm again")
        end
        return ok,why
    end
    function self:step(now,paused)
        if paused then release(); return end
        if self.lease and now>=self.leaseUntil then release() end
        if not self.armed and not self.reconcile then return end
        local r,raw,err=journal:load()
        if not r then release(); self.armed=false; status("Blocked",err or "Journal unavailable"); return end
        self.reconcile=r.status=="pending"
        if self.reconcile then
            local result,balance=P.receipt(observe(),r)
            if not result then status("Blocked","Pending result unconfirmed; no further summons"); return end
            local nextRecord={}
            for k,v in pairs(r) do nextRecord[k]=v end
            nextRecord.status=result
            if result=="completed" then nextRecord.balanceAfter=balance end
            local ok,why=journal:replace(raw,nextRecord)
            release()
            if not ok then status("Blocked",why); return end
            self.reconcile=false
            if result=="failed" then
                self.armed=false
                status("Failed","Game rejected summon; acknowledge before retry")
            else status("Confirmed","Matching game receipt verified") end
            return
        end
        if r.status=="failed" then
            release(); self.armed=false
            status("Failed","Game rejected summon; acknowledge before retry"); return
        end
        local c=getConfig()
        if not c.summonEnabled or not self.armed then release(); status("Blocked","Not armed"); return end
        if not host.summon or type(host.summon.request)~="function" then
            status("Blocked","Manual confirmation required: no approved summon API"); return
        end
        local s=observe()
        local cost,why=P.quote(s,c.banner,c.summonSize)
        if not cost then status("Blocked",why); return end
        if r.status=="completed" and s.stateId==r.beforeState then
            status("Blocked","Waiting for fresh game state"); return
        end
        local lease=nav:acquire("Summon","summon receipt")
        if not lease then status("Blocked","Navigation owned by another module"); return end
        local seq=r.sequence+1
        if seq>2147483647 then nav:release(lease); status("Blocked","Journal sequence exhausted"); return end
        local pending={schema=1,sequence=seq,status="pending",id=userId..":"..tostring(seq),
            beforeState=s.stateId,banner=c.banner,size=c.summonSize,cost=cost}
        local ok,whyWrite=journal:replace(raw,pending)
        if not ok then nav:release(lease); status("Blocked",whyWrite); return end
        self.reconcile=true
        self.lease,self.leaseUntil=lease,now+LEASE_SECONDS
        local sent,result=pcall(host.summon.request,{id=pending.id,banner=pending.banner,size=pending.size,
            currency="BlueGems",cost=pending.cost,stateId=pending.beforeState})
        if not sent or result~="requested" then
            release()
            status("Blocked","Submission unconfirmed; journal retained")
        else status("Requested","Awaiting matching game receipt") end
    end
    return self
end
return S
