local Config=require("core.config")
local Migration=require("core.migration")
local S={}
function S.new(store, userId)
    assert(type(userId)=="string" and userId:match("^%d+$"),"numeric user id required")
    local self={key="APL_v8_dev_"..userId.."_settings_v2", data=Config.validate(), dirty=false}
    local function call(name,...)
        if not store or type(store[name])~="function" then return nil,"storage unavailable" end
        local ok,a,b=pcall(store[name],...)
        if not ok then return nil,"storage error" end
        return a,b
    end
    function self:load()
        local raw,err=call("read",self.key)
        if type(raw)=="string" then
            local value=call("decode",raw)
            if type(value)=="table" and value.schema==2 then
                self.data=Config.validate(value); self.dirty=false
                return "loaded"
            end
            -- Preserve corrupt or future-schema data until the user resolves it.
            self.writeBlocked=true
            return "invalid v8 settings; writes blocked"
        elseif err then
            self.writeBlocked=true
            return "storage unavailable; writes blocked"
        end
        local legacy,legacyErr
        if store and type(store.readLegacy)=="function" then
            legacy,legacyErr=call("readLegacy",userId)
            if legacyErr then
                self.writeBlocked=true
                return "legacy read failed; writes blocked"
            end
        end
        local migrated=Migration.fromV7(legacy)
        self.data=migrated or Config.validate()
        self.dirty=true
        return migrated and "migrated in memory" or "defaults"
    end
    function self:set(k,v)
        local nextData,err=Config.set(self.data,k,v)
        if not nextData then return false,err end
        self.data=nextData; self.dirty=true
        return true
    end
    function self:save()
        if self.writeBlocked then return false,"writes blocked" end
        if not self.dirty then return true end
        local raw=call("encode",self.data)
        if type(raw)~="string" then return false,"encoding unavailable" end
        local ok,err=call("write",self.key,raw)
        if ok~=true then return false,err or "write failed" end
        local check=call("read",self.key)
        if check~=raw then return false,"readback mismatch" end
        self.dirty=false
        return true
    end
    return self
end
return S
