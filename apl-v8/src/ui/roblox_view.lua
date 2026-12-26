local V={}
function V.new(parent,callbacks,input)
    assert(parent and not parent:FindFirstChild("APLCoreV8Dev"),"development UI already exists")
    local connections={}
    local gui=Instance.new("ScreenGui")
    gui.Name="APLCoreV8Dev"
    gui.ResetOnSpawn=false
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local bg=Color3.fromRGB(21,25,34)
    local panel=Color3.fromRGB(32,38,50)
    local accent=Color3.fromRGB(82,151,235)
    local fg=Color3.fromRGB(232,238,248)
    local function make(class,name,owner,x,y,w,h)
        local o=Instance.new(class)
        o.Name=name
        o.Position=UDim2.fromOffset(x,y)
        o.Size=UDim2.fromOffset(w,h)
        o.BackgroundColor3=panel
        o.BorderSizePixel=0
        if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
            o.Font=Enum.Font.Gotham
            o.TextSize=12
            o.TextColor3=fg
            o.Text=""
        end
        o.Parent=owner
        return o
    end
    local function connect(signal,fn) connections[#connections+1]=signal:Connect(fn) end
    local function button(owner,name,label,x,y,w,h,fn)
        local b=make("TextButton",name,owner,x,y,w,h)
        b.Text=label
        connect(b.Activated,fn)
        return b
    end
    local root=make("Frame","Root",gui,12,70,480,330)
    root.BackgroundColor3=bg
    local title=make("TextLabel","Title",root,8,4,300,28)
    title.Text="APL V8.0 · Development"
    title.BackgroundTransparency=1
    local manual=button(root,"Manual","MANUAL MODE",8,36,155,26,callbacks.extend)
    manual.BackgroundColor3=Color3.fromRGB(130,99,21)
    local resume=button(root,"Resume","MANUAL / RESUME",168,36,142,26,callbacks.toggleManual)
    button(root,"Minimize","−",438,4,34,26,callbacks.minimize)
    local side=make("Frame","Sidebar",root,8,70,102,252)
    local pages={}
    for i,name in ipairs({"PLAY","SUMMON","REWARDS","FOOD","GUILD","EVENTS","SETTINGS","LOG"}) do
        local id=name
        pages[id]=button(side,id,id,2,2+(i-1)*31,98,28,function() local names={PLAY="Play",SUMMON="Summon",REWARDS="Rewards",FOOD="Food",GUILD="Guild",EVENTS="Events",SETTINGS="Settings",LOG="Log"}
            callbacks.page(names[id],id) end)
    end
    local body=make("Frame","Content",root,116,70,356,252)
    local settings=make("ScrollingFrame","Settings",body,0,0,356,252)
    settings.CanvasSize=UDim2.fromOffset(0,550)
    settings.ScrollBarThickness=5
    local play=make("ScrollingFrame","Play",body,0,0,356,252)
    play.CanvasSize=UDim2.fromOffset(0,500)
    play.ScrollBarThickness=5
    local playHeading=make("TextLabel","Heading",play,8,4,340,26)
    playHeading.Text="PLAY · Controllers"
    local controls={}
    local function cycle(key,values,label,y)
        controls[key]={button=button(play,key,label,8,y,340,32,function()
            local value=callbacks.getSetting(key)
            local nextValue=values[1]
            for i,v in ipairs(values) do if v==value then nextValue=values[i%#values+1]; break end end
            callbacks.setting(key,nextValue)
        end),label=label}
    end
    cycle("main",{"OFF","Raid","Story","Infinity"},"Main Mode",36)
    cycle("boss",{"Arsenal Horror","Siege Golem","Twin Devils"},"Raid Boss",72)
    cycle("difficulty",{"KEEP","NORMAL","NIGHTMARE","ABYSS"},"Difficulty",108)
    cycle("storyWorld",{1,2},"Story World",144)
    local stage=make("TextBox","StoryStage",play,8,180,340,32)
    stage.PlaceholderText="Story stage, e.g. 2-5"
    stage.ClearTextOnFocus=false
    connect(stage.FocusLost,function() callbacks.setting("storyStage",stage.Text) end)
    cycle("bossRush",{true,false},"Boss Rush",216)
    cycle("worldBoss",{true,false},"World Boss",252)
    cycle("speed",{2,3},"Battle Speed",288)
    button(play,"Retry","Retry main navigation",8,324,340,32,callbacks.retryPlay)
    local playStatus=make("TextLabel","PlayStatus",play,8,360,340,132)
    playStatus.TextWrapped=true
    playStatus.TextYAlignment=Enum.TextYAlignment.Top
    local summon=make("ScrollingFrame","Summon",body,0,0,356,252)
    summon.CanvasSize=UDim2.fromOffset(0,244)
    summon.ScrollBarThickness=5
    local summonHeading=make("TextLabel","Heading",summon,8,4,340,26)
    summonHeading.Text="SUMMON · Blue Gems"
    local summonButtons={}
    local function summonCycle(key,values,label,y)
        summonButtons[key]=button(summon,key,label,8,y,340,32,function()
            local current=callbacks.getSetting(key)
            local nextValue=values[1]
            for i,v in ipairs(values) do if current==v then nextValue=values[i%#values+1]; break end end
            callbacks.setting(key,nextValue)
        end)
    end
    summonCycle("banner",{"Standard","Limited"},"Banner",36)
    summonCycle("summonSize",{1,10,50},"Count",72)
    summonCycle("summonEnabled",{false,true},"Auto Summon",108)
    button(summon,"Arm","Arm this session",8,144,166,30,callbacks.armSummon)
    button(summon,"Acknowledge","Acknowledge failure",180,144,168,30,callbacks.ackSummon)
    local summonStatus=make("TextLabel","Status",summon,8,180,340,60)
    summonStatus.TextWrapped=true
    summonStatus.TextYAlignment=Enum.TextYAlignment.Top
    local supportPages={}
    local foodNames={"TAIYAKI","ONIGIRI","DANGO","RAMEN","MEAT ON BONE","DELUXE SUSHI","FIRE CURRY","CELESTIAL SHAVED ICE","DRAGON BUN","COSMIC PARFAIT"}
    local function supportPage(name,items,groups)
        local frame=make("ScrollingFrame",name,body,0,0,356,252)
        frame.CanvasSize=UDim2.fromOffset(0,42+#items*38+45+#groups*48)
        frame.ScrollBarThickness=5
        local heading=make("TextLabel","Heading",frame,8,4,340,26)
        heading.Text=name:upper()
        local rows={}
        for i,item in ipairs(items) do
            local key,label,values=item[1],item[2],item[3]
            local y=32+(i-1)*38
            if values then
                rows[key]={label=label,button=button(frame,key,label,8,y,340,32,function()
                    local current=callbacks.getSetting(key)
                    local nextValue=values[1]
                    for j,v in ipairs(values) do if v==current then nextValue=values[j%#values+1]; break end end
                    callbacks.setting(key,nextValue)
                end)}
            else
                local text=make("TextLabel",key.."Label",frame,8,y,208,32)
                text.Text=label
                text.TextXAlignment=Enum.TextXAlignment.Left
                local box=make("TextBox",key,frame,222,y,120,32)
                box.ClearTextOnFocus=false
                rows[key]={box=box}
                connect(box.FocusLost,function()
                    local n=tonumber(box.Text)
                    if n then callbacks.setting(key,n) end
                end)
            end
        end
        local statuses={}
        local y=36+#items*38
        for _,group in ipairs(groups) do
            local status=make("TextLabel",group,frame,8,y,340,44)
            status.TextWrapped=true
            status.TextXAlignment=Enum.TextXAlignment.Left
            statuses[group]=status
            y=y+48
        end
        button(frame,"Check","Recheck status",8,y,340,30,callbacks.checkSupport)
        supportPages[name]={frame=frame,rows=rows,statuses=statuses}
    end
    supportPage("Rewards",{{"rewards","Auto Rewards",{false,true}},{"vip","Auto VIP EXP",{false,true}},
        {"rewardMinutes","Check minutes"}},{"rewards"})
    supportPage("Food",{{"craft","Auto Craft",{false,true}},{"eat","Auto Eat",{false,true}},
        {"food","Food",foodNames},{"foodLimit","Stock limit"},{"foodAmount","Eat amount"},
        {"foodMinutes","Cooldown minutes"}},{"craft","eat"})
    supportPage("Guild",{{"guildQuests","Guild Quests",{false,true}},{"guildBoard","Guild Board",{false,true}},
        {"guildMinutes","Check minutes"}},{"guild"})
    supportPage("Events",{{"pixelmasClaim","Pixelmas Claim",{false,true}}},{"pixelmas"})
    local log=make("Frame","Log",body,0,0,356,252)
    local heading=make("TextLabel","Heading",settings,8,4,340,24)
    heading.Text="Settings · Core Foundation"
    heading.TextXAlignment=Enum.TextXAlignment.Left
    local fields={}
    for i,item in ipairs({{"graphics","Graphics (1–10)"},{"fps","FPS limit"},{"manualMinutes","Manual minutes"},{"idleSeconds","Idle seconds"},{"inventoryMinutes","Inventory minutes"},{"syncMinutes","Dashboard sync minutes"}}) do
        local key=item[1]
        local row=make("TextLabel",key.."Label",settings,8,32+(i-1)*38,208,32)
        row.Text=item[2]
        row.TextXAlignment=Enum.TextXAlignment.Left
        local box=make("TextBox",key,settings,222,32+(i-1)*38,120,32)
        box.ClearTextOnFocus=false
        fields[key]=box
        connect(box.FocusLost,function()
            local n=tonumber(box.Text)
            if n then callbacks.setting(key,n) end
        end)
    end
    local autoResume=button(settings,"AutoResume","",8,262,340,32,callbacks.autoResume)
    local status=make("TextLabel","Status",settings,8,302,340,58)
    status.TextWrapped=true
    local dataStatus=make("TextLabel","DataStatus",settings,8,366,340,136)
    dataStatus.TextWrapped=true
    dataStatus.TextXAlignment=Enum.TextXAlignment.Left
    dataStatus.TextYAlignment=Enum.TextYAlignment.Top
    button(settings,"RetryData","Rescan / retry development sync",8,508,340,32,callbacks.retryData)
    local logBox=make("TextBox","LogText",log,6,6,344,202)
    logBox.ClearTextOnFocus=false
    logBox.MultiLine=true
    logBox.TextEditable=true
    logBox.TextXAlignment=Enum.TextXAlignment.Left
    logBox.TextYAlignment=Enum.TextYAlignment.Top
    button(log,"Clear","Clear log",6,214,100,30,callbacks.clearLog)
    button(log,"Copy","Copy log",112,214,100,30,function()
        logBox.Text=callbacks.copyLog()
        logBox:CaptureFocus()
        logBox.CursorPosition=1
        logBox.SelectionStart=#logBox.Text+1
    end)
    local mini=make("Frame","Mini",gui,12,70,310,34)
    mini.BackgroundColor3=bg
    local miniManual=button(mini,"Manual","MANUAL MODE",2,2,125,30,callbacks.extend)
    miniManual.BackgroundColor3=Color3.fromRGB(130,99,21)
    button(mini,"Resume","MANUAL / RESUME",130,2,130,30,callbacks.toggleManual)
    button(mini,"Restore","+",264,2,44,30,callbacks.minimize)
    if input then
        connect(input.InputBegan,function(event,processed)
            if not processed and event.KeyCode==Enum.KeyCode.LeftAlt then callbacks.minimize() end
        end)
    end
    local self={}
    function self:render(model)
        root.Visible=not model.minimized
        mini.Visible=model.minimized
        settings.Visible=model.page=="Settings"
        play.Visible=model.page=="Play"
        summon.Visible=model.page=="Summon"
        for name,page in pairs(supportPages) do
            page.frame.Visible=model.page==name
            for key,row in pairs(page.rows) do
                local value=model.settings[key]
                if row.button then
                    row.button.Text=row.label..": "..(type(value)=="boolean" and (value and "ON" or "OFF") or tostring(value))
                elseif not row.box:IsFocused() then row.box.Text=tostring(value) end
            end
            for group,label in pairs(page.statuses) do
                local state=model.support[group]
                label.Text=group.." · "..state.status.." · "..state.reason
            end
        end
        summonButtons.banner.Text="Banner: "..model.settings.banner
        summonButtons.summonSize.Text="Count: x"..model.settings.summonSize
        summonButtons.summonEnabled.Text="Auto Summon: "..(model.settings.summonEnabled and "ON" or "OFF")
        summonStatus.Text=model.summon.status.." · "..(model.summon.armed and "Armed" or "Disarmed").."\n"..model.summon.reason
        for key,item in pairs(controls) do
            local value=model.settings[key]
            item.button.Text=item.label..": "..(type(value)=="boolean" and (value and "ON" or "OFF") or tostring(value))
        end
        if not stage:IsFocused() then stage.Text=model.settings.storyStage end
        playStatus.Text="Battle: "..model.play.battle.."\nTask: "..model.play.task.." · "..model.play.status..
            "\nRush cooldown: "..model.play.rushCooldown.."s · Retry: "..model.play.rushRetry.."s\nWorld retry: "..model.play.worldCooldown.."s\n"..model.play.reason
        log.Visible=model.page=="Log"
        manual.Text=model.manualText
        miniManual.Text=model.manualText
        resume.Text=model.resumeText
        for key,box in pairs(fields) do
            if not box:IsFocused() then box.Text=tostring(model.settings[key]) end
        end
        autoResume.Text="Auto Resume: "..(model.settings.autoResume and "ON" or "OFF")
        status.Text=model.status
        local d=model.data
        local function date(t) return t and os.date("!%Y-%m-%d %H:%M",t) or "—" end
        dataStatus.Text="Main Mode sync · "..model.modeSync.status.." · "..model.modeSync.reason.."\nData · "..d.status.." · "..d.reason..
            "\nInventory scan / valid / sync (UTC)\n"..date(d.lastInventoryScan).." / "..date(d.lastSuccessfulInventoryScan).." / "..date(d.lastSuccessfulInventorySync)..
            "\nGear scan / valid / sync (UTC)\n"..date(d.lastGearScan).." / "..date(d.lastSuccessfulGearScan).." / "..date(d.lastSuccessfulGearSync)..
            "\n"..(d.lastSyncError or d.inventoryError or d.gearError or "")
        if not logBox:IsFocused() then logBox.Text=model.log end
        for name,b in pairs(pages) do
            b.BackgroundColor3=name==string.upper(model.page) and accent or panel
        end
    end
    function self:destroy()
        for _,c in ipairs(connections) do c:Disconnect() end
        connections={}
        gui:Destroy()
    end
    gui.Parent=parent
    return self
end
return V
