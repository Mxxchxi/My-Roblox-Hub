local N={}
function N.new()
    local self={lease=nil,sequence=0}
    function self:acquire(owner,expected)
        if self.lease then return nil,"navigation busy" end
        assert(type(owner)=="string" and owner~="","owner required")
        self.sequence=self.sequence+1
        local lease={id=self.sequence,owner=owner,expected=expected,state="requested"}
        self.lease=lease
        return lease
    end
    function self:confirm(lease,evidence)
        if not lease or self.lease~=lease or evidence==nil or evidence~=lease.expected then return false end
        lease.state="confirmed"
        return true
    end
    function self:release(lease)
        if lease and self.lease==lease then self.lease=nil; return true end
        return false
    end
    function self:cancel() self.lease=nil end
    return self
end
return N
