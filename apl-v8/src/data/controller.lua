local S=require("data.schema")
local Inventory=require("data.inventory")
local Gear=require("data.gear")
local Payload=require("data.payload")
local Store=require("data.store")
local History=require("data.gear_history")
local C={}
local function copy(t)
    local out={}
    for k,v in pairs(t) do out[k]=v end
    return out
end
function C.new(host,getConfig,userId,log)
    local bridge=host.data
    local db=bridge and Store.new(host.store,host.encode,host.decode,userId,bridge.account)
    local self={state=nil,raw=nil,nextScan=0,nextSync=0,status="Blocked",reason="No approved data bridge",
        forceRetry=false,lastDiff=nil}
    local function report(status,reason)
        if self.status~=status or self.reason~=reason then
            self.status,self.reason=status,reason
            log:add("Data",status,status=="Confirmed" and "success" or "info",reason)
        end
    end
    local function load()
        if not db then return false end
        local state,raw,err=db:load()
        if not state then report("Blocked",err or "Data store unavailable"); return false end
        self.state,self.raw=state,raw
        return true
    end
    local function save(state)
        local ok,err=db:save(self.raw,state)
        if not ok then report("Blocked",err); load(); return false end
        return load()
    end
    local function scan(wall)
        local state=copy(self.state)
        local inv,ie=Inventory.read(bridge.inventoryReader,bridge.account,userId,wall)
        local gear,ge=Gear.read(bridge.gearReader,bridge.account,userId,wall)
        if gear and state.gear then
            local covered,why=S.gearCoverage(state.gear.rows,gear.rows)
            if not covered then gear=nil; ge=why end
        end
        state.lastInventoryScan=wall; state.lastGearScan=wall
        state.inventoryValid=inv~=nil; state.gearValid=gear~=nil
        if inv or gear then
            if state.generation>=2147483647 then report("Blocked","Data generation exhausted"); return end
            state.generation=state.generation+1
        end
        if inv then
            local previous=state.inventory and state.inventory.meta or {}
            for _,name in ipairs(S.items) do
                local old=previous[name]
                if old then
                    local current=inv.meta[name] or {}
                    current.icon=current.icon or old.icon; current.rarity=current.rarity or old.rarity
                    inv.meta[name]=current
                end
            end
            state.inventory=inv; state.invDirty=true; state.invGen=state.generation
            state.lastSuccessfulInventoryScan=wall; state.inventoryError=nil
        else state.inventoryError=ie end
        if gear then
            self.lastDiff=S.diff(state.gear and state.gear.rows,gear.rows)
            state.gear=gear; state.gearDirty=true; state.gearGen=state.generation
            state.gearHistory=History.append(state.gearHistory,gear,wall,bridge.account,userId,host.encode)
            state.lastSuccessfulGearScan=wall; state.gearError=nil
        else state.gearError=ge end
        if save(state) then
            if not inv and not gear then report("Blocked","Inventory and gear scans unverified") end
            if not inv then log:add("Inventory","scan","failure",ie) end
            if not gear then log:add("Gear","scan","failure",ge) end
            if gear then
                local d=self.lastDiff
                log:add("Gear","scan","success","Added "..d.added.." / Removed "..d.removed.." / Updated "..d.updated.." / Unchanged "..d.unchanged)
            end
        end
    end
    local function queue(wall)
        local s=self.state
        if not s.invDirty and not s.gearDirty then return end
        local inv=s.invDirty and s.inventoryValid and s.inventory and wall>=s.inventory.at and wall-s.inventory.at<=900
        local gear=s.gearDirty and s.gearValid and s.gear and wall>=s.gear.at and wall-s.gear.at<=900
        if not inv and not gear then report("Blocked","No fresh verified snapshot to queue"); return end
        local body,err=Payload.build(s,bridge.account,host.encode,inv,gear)
        if not body and gear and inv then
            -- Inventory can still be delivered while an oversized gear snapshot remains dirty.
            gear=false
            body,err=Payload.build(s,bridge.account,host.encode,inv,false)
            log:add("Gear","payload","failure","Gear retained; payload exceeds schema limit")
        end
        if not body then report("Blocked",err); return end
        local n=copy(s)
        n.pending={createdAt=wall,invGen=inv and s.invGen or nil,gearGen=gear and s.gearGen or nil,
            inventory=inv and s.inventory or nil,gear=gear and s.gear or nil,gearHistory=gear and s.gearHistory or nil,
            attempts=0,retryAt=wall,blocked=false}
        if save(n) then report("Pending","Verified snapshot queued") end
    end
    local function process(wall)
        local s=self.state
        local p=s.pending
        if not p then return end
        if type(p)~="table" or not S.integer(p.createdAt,4102444800)
            or not S.integer(p.attempts,3) or not S.integer(p.retryAt,4102444800)
            or (p.invGen~=nil and not S.integer(p.invGen,2147483647))
            or (p.gearGen~=nil and not S.integer(p.gearGen,2147483647)) then
            report("Blocked","Invalid pending payload"); return
        end
        local newer=(not p.invGen or (s.invDirty and s.inventoryValid and s.invGen and s.invGen>p.invGen))
            and (not p.gearGen or (s.gearDirty and s.gearValid and s.gearGen and s.gearGen>p.gearGen))
        local hasNew=(p.invGen and s.invGen and s.invGen>p.invGen)
            or (p.gearGen and s.gearGen and s.gearGen>p.gearGen)
        if newer and hasNew and (self.forceRetry or not p.blocked) then
            local valid,why=Payload.restore(p,bridge.account,userId,host.encode)
            if not valid then report("Blocked",why or "Invalid pending payload"); return end
            self.forceRetry=false
            local n=copy(s); n.pending=nil; n.lastSuperseded=wall
            if save(n) then queue(wall) end
            return
        end
        if self.forceRetry then
            self.forceRetry=false
            local stale=wall<p.createdAt or wall-p.createdAt>900
                or (p.invGen and p.inventory and (wall<p.inventory.at or wall-p.inventory.at>900))
                or (p.gearGen and p.gear and (wall<p.gear.at or wall-p.gear.at>900))
            if stale and not newer then
                report("Blocked","Pending snapshot stale; fresh scans required"); return
            end
            local n=copy(s)
            if stale then
                n.pending=nil; n.lastSuperseded=wall
                if save(n) then queue(wall) end
                return
            end
            local q=copy(p); q.attempts=0; q.blocked=false; q.retryAt=wall
            n.pending=q
            if not save(n) then return end
            s,p=self.state,self.state.pending
        end
        if p.blocked then report("Blocked",s.lastSyncError or "Retry limit reached"); return end
        -- A failed later scan invalidates any older pending snapshot for that scope.
        if (p.invGen and not s.inventoryValid) or (p.gearGen and not s.gearValid) then
            report("Blocked","Pending snapshot requires a fresh verified scan"); return
        end
        if wall<p.createdAt or wall-p.createdAt>900 then
            local n=copy(s); n.pending=copy(p); n.pending.blocked=true
            n.lastSyncError="Pending snapshot stale; fresh scans required"
            save(n); report("Blocked",n.lastSyncError); return
        end
        if wall<p.retryAt then return end
        if p.attempts>=3 then report("Blocked","Retry limit reached"); return end
        if not host.firebase then
            local n=copy(s); n.pending=copy(p); n.pending.blocked=true
            n.lastSyncError="Development transport unavailable"
            save(n); report("Blocked",n.lastSyncError); return
        end
        local body,why=Payload.restore(p,bridge.account,userId,host.encode)
        if not body then report("Blocked",why or "Invalid pending payload"); return end
        if (p.invGen and (wall<p.inventory.at or wall-p.inventory.at>900))
            or (p.gearGen and (wall<p.gear.at or wall-p.gear.at>900)) then
            local n=copy(s); n.pending=copy(p); n.pending.blocked=true
            n.lastSyncError="Pending snapshot stale; fresh scans required"
            save(n); report("Blocked",n.lastSyncError); return
        end
        -- Persist the attempt before sending, so a restart cannot reset the retry limit.
        local n=copy(s); n.pending=copy(p); n.pending.attempts=p.attempts+1
        if not save(n) then return end
        local saved=self.state.pending
        if not saved or saved.createdAt~=p.createdAt or saved.invGen~=p.invGen
            or saved.gearGen~=p.gearGen or saved.attempts~=n.pending.attempts then
            report("Blocked","Pending payload changed concurrently"); return
        end
        p=saved
        local code,err=host.firebase.send(body)
        local result=copy(self.state)
        if code==200 then
            if p.invGen then
                result.lastSuccessfulInventorySync=wall
                if result.invGen==p.invGen then result.invDirty=false end
            end
            if p.gearGen then
                result.lastSuccessfulGearSync=wall
                if result.gearGen==p.gearGen then result.gearDirty=false end
            end
            result.lastSuccessfulSync=wall; result.lastSyncError=nil; result.pending=nil
            if save(result) then report("Confirmed","Firebase HTTP 200 acknowledged") end
        else
            local reason=err or ("Firebase HTTP "..tostring(code or "unknown"))
            result.lastSyncError=reason; result.pending=copy(p)
            local transient=code==nil or code==408 or code==429 or (code and code>=500 and code<=599)
            result.pending.blocked=not transient or p.attempts>=3
            result.pending.retryAt=wall+(p.attempts==1 and 30 or 120)
            if save(result) then report(result.pending.blocked and "Blocked" or "Pending",reason) end
        end
    end
    function self:begin()
        self.nextScan,self.nextSync=0,0
        if not bridge then report("Blocked","No approved inventory and gear readers"); return end
        if load() then report("Waiting","Awaiting verified scans") end
    end
    function self:stop() self.nextScan,self.nextSync=0,0 end
    function self:reschedule() self.nextScan,self.nextSync=0,0 end
    function self:retry()
        self.forceRetry=true; self.nextScan=0; self.nextSync=0
    end
    function self:model()
        local s=self.state or {}
        return {status=self.status,reason=self.reason,lastInventoryScan=s.lastInventoryScan,
            lastSuccessfulInventoryScan=s.lastSuccessfulInventoryScan,lastSuccessfulInventorySync=s.lastSuccessfulInventorySync,
            lastGearScan=s.lastGearScan,lastSuccessfulGearScan=s.lastSuccessfulGearScan,
            lastSuccessfulGearSync=s.lastSuccessfulGearSync,lastSuccessfulSync=s.lastSuccessfulSync,
            lastSyncError=s.lastSyncError,inventoryError=s.inventoryError,gearError=s.gearError}
    end
    function self:step(now,paused)
        if paused or not bridge then return end
        if not self.state and not load() then return end
        local wall=host.wall()
        local c=getConfig()
        if c.inventoryMinutes>0 and now>=self.nextScan then
            self.nextScan=now+c.inventoryMinutes*60
            if not load() then return end
            scan(wall)
        end
        if now>=self.nextSync then
            self.nextSync=now+c.syncMinutes*60
            if not load() then return end
            if not self.state.pending then queue(wall) end
        end
        if self.state and self.state.pending then process(wall) end
    end
    return self
end
return C
