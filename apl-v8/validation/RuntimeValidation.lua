-- Standalone validation kit. This module never sends game commands.
local V={version="2.1"}
local cases={
    {"core","Core Foundation","Start once, stop and restart. Verify one frame connection and no remaining navigation lease."},
    {"ui","UI and Settings","Check dark UI, minimize/restore and settings. Restart using a development-only store and verify values."},
    {"manual","Manual Mode","Pause, extend by five minutes, open/close a user menu and verify the three-second idle delay."},
    {"raid","Raid","Select a boss and difficulty. Manually verify PLAY > Raids > View Bosses > boss > Play Solo > Start Raid > IN RAID."},
    {"story","Story","Select World and Stage. Verify the actual Story battle and matching stage."},
    {"infinity","Infinity","Select Infinity. Verify the actual battle and that no other main mode starts."},
    {"rush","Boss Rush","Verify readiness, actual completion and 65-minute cooldown. On entry failure verify five-minute retry without blocking Main Mode."},
    {"world","World Boss","Verify game readiness, actual entry and no interruption of an active main battle."},
    {"speed","Battle Speed","Verify 2x and, only if permitted, 3x. Confirm actual speed without repeated requests."},
    {"cleanup","Cleanup","Stop the app during a pending request. Verify no navigation lease or owned UI/frame connection remains."}
}
local allowed={PASS=true,FAIL=true,BLOCKED=true,INCONCLUSIVE=true}
local function short(v)
    if type(v)=="string" then return v:sub(1,160) end
    if type(v)=="boolean" or type(v)=="number" then return v end
    return nil
end
function V.new(environment)
    assert(environment=="studio" or environment=="manual-game" or environment=="mock","invalid environment")
    local self={environment=environment,results={}}
    function self:cases()
        local out={}
        for i,c in ipairs(cases) do out[i]={id=c[1],name=c[2],instruction=c[3]} end
        return out
    end
    function self:record(id,status,evidence)
        if not allowed[status] then return false,"invalid status" end
        local known=false
        for _,c in ipairs(cases) do if c[1]==id then known=true; break end end
        if not known then return false,"unknown case" end
        if type(evidence)~="string" or not evidence:match("%S") then return false,"evidence or reason required" end
        if environment=="mock" and (status=="PASS" or status=="FAIL") then
            return false,"mock results cannot establish runtime outcomes"
        end
        self.results[id]={status=status,evidence=evidence:sub(1,1000),source="operator",time=os.time()}
        return true
    end
    function self:report()
        local rows={}
        for i,c in ipairs(cases) do
            local r=self.results[c[1]] or {status="INCONCLUSIVE",evidence="Not tested",source="none"}
            rows[i]={id=c[1],name=c[2],status=r.status,evidence=r.evidence,source=r.source,time=r.time}
        end
        return {validationVersion=V.version,environment=environment,results=rows}
    end
    -- A snapshot is supporting evidence only. It never marks a test PASS.
    function self:sample(app,observe,now)
        local out={time=os.time(),environment=environment}
        if app then
            local c=app.settings and app.settings.data or {}
            out.settings={}
            for _,k in ipairs({"main","boss","difficulty","storyWorld","storyStage","speed","bossRush","worldBoss","manualMinutes","idleSeconds","minimized","page"}) do
                out.settings[k]=short(c[k])
            end
            if app.manual and type(app.manual.state)=="function" then
                local ok,state,left=pcall(app.manual.state,app.manual,now or os.clock())
                if ok then out.manual={state=short(state),remaining=short(left)} end
            end
            local lease=app.navigation and app.navigation.lease
            out.navigation=lease and {owner=short(lease.owner),state=short(lease.state),expected=short(lease.expected)} or {owner="none"}
            if app.play and type(app.play.model)=="function" then
                local ok,m=pcall(app.play.model,app.play,now or os.clock())
                if ok and type(m)=="table" then
                    out.play={}
                    for _,k in ipairs({"battle","task","status","reason","rushCooldown","rushRetry","worldCooldown"}) do out.play[k]=short(m[k]) end
                end
            end
        end
        if type(observe)=="function" then
            local ok,s=pcall(observe)
            if ok and type(s)=="table" then
                out.gameObservation={}
                for _,k in ipairs({"screen","battle","boss","difficulty","world","stage","battleBoss","battleDifficulty","battleWorld","battleStage","speed","canNavigate","rushReady","worldReady","returnAvailable","canSpeed"}) do
                    out.gameObservation[k]=short(s[k])
                end
            else out.gameObservation="unavailable" end
        else out.gameObservation="no approved observer" end
        return out
    end
    return self
end

-- Studio-only panel. No polling, game input, networking, or file access.
function V.mount(parent,app,observe)
    local run=game:GetService("RunService")
    assert(run:IsStudio() and run:IsClient(),"validation panel requires a Studio client")
    assert(parent,"PlayerGui required")
    assert(not parent:FindFirstChild("APLRuntimeValidation"),"validation panel already mounted")
    local http=game:GetService("HttpService")
    local session=V.new("studio")
    local list=session:cases()
    local index=1
    local connections={}
    local gui=Instance.new("ScreenGui")
    gui.Name="APLRuntimeValidation"
    gui.ResetOnSpawn=false
    local function make(class,name,owner,x,y,w,h)
        local o=Instance.new(class)
        o.Name=name
        o.Position=UDim2.fromOffset(x,y)
        o.Size=UDim2.fromOffset(w,h)
        o.BackgroundColor3=Color3.fromRGB(31,38,50)
        o.BorderSizePixel=0
        if o:IsA("TextLabel") or o:IsA("TextBox") or o:IsA("TextButton") then
            o.TextColor3=Color3.fromRGB(235,240,248)
            o.Font=Enum.Font.Gotham
            o.TextSize=13
            o.Text=""
        end
        o.Parent=owner
        return o
    end
    local function connect(signal,fn) connections[#connections+1]=signal:Connect(fn) end
    local frame=make("Frame","Panel",gui,20,110,530,420)
    frame.Position=UDim2.new(1,-550,0,110)
    local title=make("TextLabel","Title",frame,8,4,450,28)
    title.Text="APL Runtime Validation · Studio"
    local function button(label,x,y,w,fn)
        local b=make("TextButton",label,frame,x,y,w,30)
        b.Text=label
        connect(b.Activated,fn)
    end
    local instruction=make("TextLabel","Instruction",frame,8,36,514,74)
    instruction.TextWrapped=true
    local evidence=make("TextBox","Evidence",frame,8,114,514,54)
    evidence.PlaceholderText="Record observed evidence or blocker"
    evidence.MultiLine=true
    evidence.ClearTextOnFocus=false
    local notice=make("TextLabel","Notice",frame,8,172,514,26)
    local output=make("TextBox","Output",frame,8,274,514,138)
    output.MultiLine=true
    output.ClearTextOnFocus=false
    output.TextXAlignment=Enum.TextXAlignment.Left
    output.TextYAlignment=Enum.TextYAlignment.Top
    local function show()
        local c=list[index]
        instruction.Text=index.."/"..#list.." · "..c.name.."\n"..c.instruction
        local r=session.results[c.id]
        evidence.Text=r and r.evidence or ""
        notice.Text=r and r.status or "Not tested"
    end
    local function record(status)
        local ok,err=session:record(list[index].id,status,evidence.Text)
        notice.Text=ok and status or err
    end
    button("PASS",8,202,80,function() record("PASS") end)
    button("FAIL",92,202,80,function() record("FAIL") end)
    button("BLOCKED",176,202,100,function() record("BLOCKED") end)
    button("INCONCLUSIVE",280,202,130,function() record("INCONCLUSIVE") end)
    button("Prev",8,238,65,function() index=math.max(1,index-1); show() end)
    button("Next",77,238,65,function() index=math.min(#list,index+1); show() end)
    button("Snapshot",146,238,100,function() output.Text=http:JSONEncode(session:sample(app,observe)) end)
    button("Report",250,238,90,function() output.Text=http:JSONEncode(session:report()) end)
    local destroyed=false
    local function close()
        if destroyed then return end
        destroyed=true
        for _,c in ipairs(connections) do c:Disconnect() end
        gui:Destroy()
    end
    button("Close",444,4,78,close)
    show()
    gui.Parent=parent
    return {session=session,close=close}
end
return V
