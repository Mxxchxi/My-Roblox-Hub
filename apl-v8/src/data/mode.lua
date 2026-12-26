local S=require("data.schema")
local M={}
function M.selection(c,account)
    if not S.account(account) or type(c)~="table" then return nil end
    if c.main~="Raid" and c.main~="Story" and c.main~="Infinity" and c.main~="OFF" then return nil end
    return {account=account,mode=c.main,boss=c.boss,difficulty=c.difficulty,
        stage=c.storyStage,world=c.storyWorld,auto=c.main~="OFF"}
end
function M.new(host,getConfig,userId,log)
    local self={status="Blocked",reason="Development mode sync not enabled",nextAt=0}
    local signature,attempts,lastSuccess
    function self:step(now,verified)
        local account=host.modeAccount
        if not account or not S.account(account) or type(userId)~="string" or not userId:match("^%d+$")
            or not S.account("__pm__"..userId) then return end
        if not verified or not host.firebase or not host.encode then
            self.status="Blocked"; self.reason="Verified settings and development transport required"; return
        end
        local selection=M.selection(getConfig(),account)
        if not selection then self.status="Blocked"; self.reason="Invalid main mode"; return end
        -- JSON object ordering is not guaranteed, so use an explicit stable signature.
        local key=table.concat({selection.account,selection.mode,selection.boss,selection.difficulty,
            selection.stage or "",tostring(selection.world)},"|")
        if key~=signature then signature=key; attempts=0; self.nextAt=0 end
        if now<self.nextAt or attempts>=3 then return end
        local ok,raw=pcall(host.encode,selection)
        if not ok or type(raw)~="string" then self.status="Blocked"; self.reason="Mode encoding failed"; return end
        local patch={["accounts/__pm__"..userId]={seen={[".sv"]="timestamp"},gear=raw}}
        local encoded,body=pcall(host.encode,patch)
        if not encoded or type(body)~="string" then self.status="Blocked"; self.reason="Mode patch encoding failed"; return end
        local code,err=host.firebase.send(body)
        if code==200 then
            self.status="Confirmed"; self.reason="Development mode acknowledged"; attempts=0
            lastSuccess=host.wall(); self.lastSuccess=lastSuccess; self.nextAt=now+getConfig().syncMinutes*60
        else
            attempts=attempts+1
            local transient=code==nil or code==408 or code==429 or (code and code>=500 and code<=599)
            if not transient then attempts=3 end
            self.status=attempts>=3 and "Blocked" or "Pending"
            self.reason=err or ("Firebase HTTP "..tostring(code or "unknown"))
            self.nextAt=now+(attempts==1 and 30 or 120)
        end
        log:add("Main Mode",self.status,self.status=="Confirmed" and "success" or "failure",self.reason)
    end
    function self:retry() signature=nil; self.nextAt=0 end
    return self
end
return M
