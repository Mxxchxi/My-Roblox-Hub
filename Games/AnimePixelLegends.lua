-- My Roblox Hub | Anime Pixel Legends - Standard and Limited blue gems
local player
do
    local players=game:GetService("Players")
    local deadline=os.clock()+60
    repeat
        player=players.LocalPlayer
        if player and game:IsLoaded() then break end
        task.wait(0.1)
    until os.clock()>=deadline
    assert(player and game:IsLoaded(),"APL startup timed out waiting for game or player")
end
local playerGui = assert(player:WaitForChild("PlayerGui",30),"APL PlayerGui unavailable")
local uiName = "AnimePixelLegendsHub"
local previous = playerGui:FindFirstChild(uiName)
local previousCollect = previous and previous:GetAttribute("WelcomeAttempted")
local previousStep = previous and previous:GetAttribute("SummonStep")
local previousStyle = previous and previous:GetAttribute("Style")
local mode, requested, requestedBanner = ...
local pages = {Standard = "FeaturedPage", Limited = "LimitedPage"}
local bannerNames = {standard = "Standard", limited = "Limited"}
local banner = requestedBanner == nil and "Standard" or bannerNames[tostring(requestedBanner):lower()]
if not banner then error("Choose Standard or Limited") end
local allowed = {[1]=true, [10]=true, [50]=true}
if requested ~= nil and not allowed[requested] then
    error("Summon quantity must be 1, 10 or 50")
end
-- Save the user-selected Auto state per account. Never replay a pending request or save log contents.
local settings = type(getgenv) == "function" and getgenv() or _G
if type(settings) ~= "table" then settings = {} end
local key = "AnimePixelLegends_" .. tostring(player.UserId or 0) .. "_settings_v1"
local path = key .. ".txt"
local read = type(readfile) == "function" and readfile or settings.readfile
local write = type(writefile) == "function" and writefile or settings.writefile
local function decode(raw)
    if type(raw) ~= "string" or #raw > 920 then return end
    local priorUpgrade,up=raw:match("^(v1 .+) up=(%S*)$")
    if priorUpgrade then raw=priorUpgrade end
    local baseGuild,gflags=raw:match("^(v1 .+) guild=([01][01][01])$")
    if baseGuild then raw=baseGuild end
    local priorWorld,autoWorld=raw:match("^(v1 .+) wb=([01])$")
    if priorWorld then raw=priorWorld end
    local beforeTier,eventTier=raw:match("^(v1 .+) frost=([123])$")
    if beforeTier then raw=beforeTier end
    local priorQuest,quests,claim=raw:match("^(v1 .+) pixel2=([01]),([01])$")
    if not priorQuest then
        -- Upgrade the previous OFF/OFF default while retaining mixed preferences.
        priorQuest,quests,claim=raw:match("^(v1 .+) pixel=([01]),([01])$")
        if quests=="0" and claim=="0" then quests,claim="1","1" end
    end
    if priorQuest then raw=priorQuest end
    -- Optional per-account preferences. A malformed pair must not discard other settings.
    local beforeClient,pair=raw:match("^(v1 .+) roblox=(%S*)$")
    local quality,fps
    if beforeClient then
        raw=beforeClient
        local q,f=pair:match("^(%d+),(%d+)$")
        quality,fps=tonumber(q),tonumber(f)
        if not quality or quality<1 or quality>10 then quality=nil end
        if not fps or fps<1 or fps>2147483647 then fps=nil end
    end
    local priorItems,minutesItems,lastItems=raw:match("^(v1 .+) items=(%d+),(%d+)$")
    if priorItems then raw=priorItems end
    local beforeEvent,eventAuto=raw:match("^(v1 .+) event=([01])$")
    if beforeEvent then raw=beforeEvent end
    local beforeMain,main=raw:match("^(v1 .+) main=([0123])$")
    if beforeMain then raw=beforeMain end
    local priorStory,story,world=raw:match("^(v1 .+) story=(%d%d?%d?%-%d%d?%d?),([12])$")
    if priorStory then raw=priorStory end
    local base,interval=raw:match("^(v1 .+) foodMinutes=(%d+)$")
    if base then
        raw=base
        interval=tonumber(interval)
        if interval<1 or interval>1440 then interval=nil end
    end
    local timing=raw:match(" timing=([23])$")
    raw=raw:gsub(" timing=[23]$","")
    local prior,caps=raw:match("^(v1 .+) caps=([%d,]+)$")
    local limits={}
    if prior then
        raw=prior
        for value in caps:gmatch("%d+") do limits[#limits+1]=tonumber(value) end
    end
    local beforeParty,closeOwn=raw:match("^(v1 .+) ownParty=([01])$")
    if beforeParty then raw=beforeParty end
    local prior792,gameDue=raw:match("^(v1 .+) gameDue=(%d+)$")
    if prior792 and #gameDue<=11 then raw=prior792 end
    local body77,servings,resumeRaid=raw:match("^(v1 .+) meals=([1-5]),([01])$")
    if body77 then raw=body77 end
    local prior77,difficulty,phase=raw:match("^(v1 .+) cycle=([0123]),([012])$")
    if prior77 then raw=prior77 end
    local prefix,boss,repeatMode=raw:match("^(v1 .+) raid=([123]),([012])$")
    if prefix then raw=prefix end
    local baseRush,autoRush,minutes,last=raw:match("^(v1 .+) rush=([01]),(%d+),(%d+)$")
    if baseRush then
        if tonumber(minutes)<1 or tonumber(minutes)>1440 or #last>11 then return end
        raw=baseRush
    end
    local prior,autoCode,attempts=raw:match("^(v1 .+) codes=([01]),([%w,]*)$")
    local sent={}
    if prior then
        raw=prior
        for token in attempts:gmatch("%w+") do sent[token]=true end
    end
    local preVip,vip=raw:match("^(v1 .+) vip=([01])$")
    if preVip then raw=preVip end
    local legacy,autoReward,rewardDue=raw:match("^(v1 .+) rewards=([01]),(%d+)$")
    if legacy then raw=legacy end
    local baseFood, due = raw:match("^(v1 .+) kitchen=(%d+)$")
    if baseFood then raw=baseFood end
    local prefs, dish, craft, eat = raw:match("^(v1 .+) food=(%d+),([01]),([01])$")
    if prefs then raw = prefs end
    local body, deadline = raw:match("^(v1 .+) cd=(%d+)$")
    if body then raw = body end
    local resume, flag = raw:match("^(v1 .+) resume=([01])$")
    if resume then raw = resume end
    -- Discard the two retired fields in previously saved preferences.
    raw=raw:match("^(v1 %a+ %d+ %d %a+ [01] [01]) %d+ [01]$") or raw
    local name, size, skin, tab, mini, opened = raw:match("^v1 (%a+) (%d+) ([1-5]) (%a+) ([01]) ([01])$")
    if not name or not pages[name] or not allowed[tonumber(size)] then return end
    if tab ~= "Play" and tab ~= "Summon" and tab ~= "Food" and tab ~= "Upgrade" and tab ~= "Rewards" and tab ~= "Crests" and tab ~= "Guild" and tab ~= "Events" and tab ~= "Overview" and tab ~= "Settings" then return end
    -- Migrate default intervals once, retaining elapsed time and custom values.
    if timing~="3" and (not interval or interval==290 or (not timing and interval==300)) then
        if (tonumber(due) or 0)>0 then due=math.max(0,tonumber(due)+(290-(interval or (timing and 290 or 300)))*60) end
        interval=290
    end
    if not timing then
        if (tonumber(rewardDue) or 0)>0 then rewardDue=tonumber(rewardDue)+14400 end
        if tonumber(minutesItems)~=0 then minutesItems=15 end
    end
    return {up=up,quality=quality,fps=fps,guild=gflags,autoWorld=autoWorld~="0",eventTier=tonumber(eventTier),quests=quests~="0",claim=claim~="0",itemMinutes=tonumber(minutesItems),lastItems=tonumber(lastItems),eventAuto=eventAuto=="1",main=tonumber(main),world=tonumber(world),story=story,foodMinutes=interval,limits=limits,closeOwn=closeOwn=="1",gameDue=tonumber(gameDue),servings=tonumber(servings),resumeRaid=resumeRaid=="1",difficulty=tonumber(difficulty),phase=tonumber(phase),boss=tonumber(boss),repeatMode=tonumber(repeatMode),rush=autoRush=="1", minutes=tonumber(minutes),lastRush=tonumber(last),autoCode=autoCode=="1",sent=sent,vip=vip~="0",autoReward=autoReward=="1", rewardDue=tonumber(rewardDue), due=tonumber(due), dish=tonumber(dish), craft=craft=="1", eat=eat=="1", deadline=tonumber(deadline), restart=flag, name=name, size=tonumber(size), skin=tonumber(skin), tab=tab,
        mini=mini=="1", opened=opened=="1"}
end
local verified, saved, source
if type(read) == "function" then
    local ok, raw = pcall(read, path)
    if ok and decode(raw) then verified = raw end
end
local cached = decode(settings[key])
if cached and settings[key .. "_pending"] then
    saved, source = cached, "SESSION ONLY"
elseif verified then
    saved, source = decode(verified), "LOADED FROM FILE"
else
    saved, source = cached or {}, cached and "SESSION ONLY" or "DEFAULTS"
end
-- Import an existing panel only when upgrading from a version without preferences.
if previous and not saved.name then
    saved.name, saved.size = previous:GetAttribute("Banner"), previous:GetAttribute("Quantity")
    saved.tab, saved.mini = previous:GetAttribute("Page"), previous:GetAttribute("Minimized")
end
if requestedBanner == nil and pages[saved.name] then banner = saved.name end
-- A reload must never relabel a pending or running purchase.
local prior = previous and previous:GetAttribute("Quantity") or 10
local pending = previousStep == "pull" or previousStep == "active"
if pending then banner = previous:GetAttribute("Banner") or "Standard" end
local quantity = pending and prior or requested or (allowed[saved.size] and saved.size) or 10
local batch = "x" .. quantity
local sourceBanner, sourceSize = banner, quantity
if pending and saved.name then sourceBanner, sourceSize = saved.name, saved.size end
local gui = Instance.new("ScreenGui")
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.Name = uiName
gui:SetAttribute("WelcomeAttempted", previousCollect)
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000

local rgb = Color3.fromRGB
-- Name, width, background, secondary surface, highlight, text, corner radius
local styles = {
    {"Graphite", 360, rgb(13,14,18), rgb(32,34,41), rgb(223,227,239), rgb(231,233,241), 7},
    {"Pixel", 280, rgb(37,25,70), rgb(70,47,112), rgb(255,203,84), rgb(255,244,220), 0},
    {"Frost", 290, rgb(239,245,255), rgb(212,226,248), rgb(135,191,255), rgb(19,44,78), 14},
    {"Console", 300, rgb(12,17,15), rgb(30,43,37), rgb(167,238,118), rgb(213,241,218), 3},
    {"Rose", 246, rgb(44,22,38), rgb(81,40,65), rgb(255,159,195), rgb(255,235,246), 16},
}
local styleIndex = saved.skin or previousStyle or 1
local corners, controls = {}, {}
local function make(kind, name, parent, caption)
    local view = Instance.new(kind)
    view.Name = name
    view.BorderSizePixel = 0
    if caption then
        view.Text = caption
        view.TextSize = 12
        view.TextWrapped = true
        view.BackgroundTransparency = kind == "TextLabel" and 1 or 0
        table.insert(controls, view)
    end
    if kind ~= "TextLabel" then
        local corner = Instance.new("UICorner")
        corner.Parent = view
        table.insert(corners, corner)
    end
    view.Parent = parent
    return view
end
local function place(view, x, y, w, h)
    view.Position = UDim2.fromOffset(x, y)
    view.Size = UDim2.fromOffset(w, h)
end
local launcher = make("Frame", "AutoSummon", gui)
local ui = {}
ui.rail=make("Frame","Sidebar",launcher)
ui.card=make("Frame","Details",launcher)
ui.header=make("TextLabel","Section",launcher,"")
ui.home=make("TextButton","OverviewTab",launcher,"OVERVIEW")
ui.settings=make("TextButton","SettingsTab",launcher,"SETTINGS")
ui.help=make("TextLabel","Help",launcher,"Left Alt   /   Minimize or restore")
ui.vault=make("TextBox","VaultSync",launcher,"")
ui.vault.TextWrapped=false
ui.vault.ClipsDescendants=true
ui.client={quality=saved.quality or 1,fps=saved.fps or 30}
do
    local c=ui.client
    c.heading=make("TextLabel","RobloxSettings",launcher,"Roblox Settings")
    c.graphics=make("TextLabel","GraphicsLabel",launcher,"Graphics Quality  /  Manual")
    c.less=make("TextButton","QualityDown",launcher,"-")
    c.more=make("TextButton","QualityUp",launcher,"+")
    c.level=make("TextBox","GraphicsQuality",launcher,tostring(c.quality))
    c.limit=make("TextLabel","LimitLabel",launcher,"FPS Limit")
    c.cap=make("TextBox","FPSLimit",launcher,tostring(c.fps))
    c.level.ClearTextOnFocus=false
    c.cap.ClearTextOnFocus=false
end
ui.itemMinutes=saved.itemMinutes or 15
ui.lastItems=math.min(saved.lastItems or 0,os.time())
ui.itemLabel=make("TextLabel","ItemCheckLabel",launcher,"Item check every")
ui.itemBox=make("TextBox","ItemCheckMinutes",launcher,tostring(ui.itemMinutes))
ui.itemBox.ClearTextOnFocus=false
ui.itemUnit=make("TextLabel","ItemCheckUnit",launcher,"min   (0 = OFF)")
ui.hook=make("TextBox","DiscordURL",launcher,"")
ui.hook.PlaceholderText="Paste Discord webhook URL"
ui.hook.TextWrapped=false
ui.hook.ClipsDescendants=true
ui.alert=make("TextButton","SecretAlerts",launcher,"SECRET ALERTS   OFF")
ui.alertStatus=make("TextLabel","AlertStatus",launcher,"Discord / session only")
ui.summary=make("TextLabel","Summary",launcher,"")
ui.gems=make("TextLabel","Balance",launcher,"")
ui.manual={resume=make("TextButton","ManualResume",launcher,"MANUAL  /  RESUME")}

ui.manual.status=make("TextButton","ManualStatus",launcher,"")
ui.manual.status.Visible=false
ui.track=make("Frame","Track",launcher)
ui.track.ClipsDescendants=true
ui.fill=make("Frame","Progress",ui.track)
local title = make("TextLabel", "Title", launcher, "")
title.TextXAlignment = Enum.TextXAlignment.Left
local style = make("TextButton", "Style", launcher, "")
local notice = make("TextLabel", "Status", launcher, "Uses blue gems until stopped in game")
local action = make("TextButton", "Launch", launcher, "START AUTO " .. batch)
local toggle = make("TextButton", "ShowLog", launcher, "LOG")
local panel = make("Frame", "Log", launcher)
panel.Visible = false
local heading = make("TextLabel", "History", panel, "")
local rows = {}
for i = 1, 5 do
    local row = make("TextLabel", "Entry" .. i, panel, "")
    row.TextXAlignment = Enum.TextXAlignment.Left
    place(row, 12, 32 + (i-1)*37, 276, 36)
    rows[i] = row
end
local scan = make("TextButton", "Scan", panel, "SCAN")
local older = make("TextButton", "Older", panel, "OLDER")
local newer = make("TextButton", "Newer", panel, "NEWER")
local copy = make("TextButton", "Copy", panel, "COPY")
local clear = make("TextButton", "Clear", panel, "CLEAR")
place(heading, 10, 4, 280, 26)
for i, button in ipairs({scan, older, newer, copy, clear}) do
    place(button, 7 + (i-1)*58, 222, 54, 28)
end

local choices = {}
for _, size in ipairs({1,10,50}) do
    choices[size] = make("TextButton", "Size" .. size, launcher, "x" .. size)
end
local banners = {
    Standard = make("TextButton", "StandardBanner", launcher, "STANDARD"),
    Limited = make("TextButton", "LimitedBanner", launcher, "LIMITED"),
}
local pityMeter = make("TextLabel", "PityMeter", launcher, "Pity  -- / --")
ui.quote=make("TextLabel","SummonQuote",launcher,"")
local summonTab = make("TextButton", "SummonTab", launcher, "SUMMON")
local playTab = make("TextButton", "PlayTab", launcher, "PLAY")
local minimize = make("TextButton", "Minimize", launcher, "-")
ui.manual.bar=make("Frame","ManualBar",gui)
ui.manual.scale=Instance.new("UIScale")
ui.manual.scale.Parent=ui.manual.bar
ui.manual.small=make("TextButton","MiniManualStatus",ui.manual.bar,"AUTO MODE")
ui.manual.toggle=make("TextButton","MiniManualResume",ui.manual.bar,"MANUAL  /  RESUME")
local restore = make("TextButton", "Restore", ui.manual.bar, "APL  +")
local playPage = make("Frame", "PlayPage", launcher)
ui.event={tier=saved.eventTier or 3,levels={},quests=saved.quests~=false,claim=saved.claim~=false,questAt=0,auto=saved.eventAuto or false,active=false,after=0}
do
    local c={buttons={},data={
        {"Void Monarch","Secret","0.0005%","+30% HP   +25% ATK   +25% Special\n+15% Defense   +15% Speed   +20% Energy gain"},
        {"Celestial Sovereign","Secret","0.0005%","+40% HP   +20% ATK   +20% Special\n+25% Defense   +10% Speed   +25% Energy gain"},
        {"Drums of Liberation","Mythic","0.033333%","+30% ATK   +25% Speed   +10% Dodge chance"},
        {"Twin Dragon Sovereign","Mythic","0.033333%","+40% Special   +30% Energy gain   +12% Crit chance"},
        {"Moonlight Miracle","Mythic","0.033333%","+45% HP   +15% Defense   +5% Lifesteal"},
        {"Eternal Dragon","Legendary","0.33333%","+30% HP   +10% Defense"},
        {"Phoenix of Rebirth","Legendary","0.33333%","+20% ATK   +4% Lifesteal"},
        {"Perfect Susanoo","Legendary","0.33333%","+25% ATK   +12% Defense"},
    },selected=1}
    ui.crest=c
    c.tab=make("TextButton","CrestsTab",launcher,"CRESTS")
    c.view=make("Frame","CrestsPage",launcher)
    place(c.view,146,56,640,378)
    local function field(kind,key,text,x,y,w,h)
        local v=make(kind,key,c.view,text)
        place(v,x,y,w,h)
        if kind=="TextBox" then v.ClearTextOnFocus=false end
        return v
    end
    local function label(k,t,x,y,w,h)return field("TextLabel",k,t,x,y,w,h) end
    local function btn(k,t,x,y,w,h)return field("TextButton",k,t,x,y,w,h) end
    label("Targets","TARGET CREST   /   1 TOKEN PER ROLL",10,5,300,25)
    for i,row in ipairs(c.data) do
        local b=btn("Target"..i,row[1].."  ·  "..row[2],10,34+(i-1)*42,300,36)
        c.buttons[i]=b
        b.Activated:Connect(function() if not c.run then c.selected=i;c.paint() end end)
    end
    label("HeroTitle","HERO   /   Open Heroes > Crests and hide odds",325,5,305,25)
    c.prev=btn("Previous","<",325,34,35,36)
    c.hero=field("TextBox","Hero","",365,34,225,36)
    c.hero.PlaceholderText="Exact hero name"
    c.next=btn("Next",">",595,34,35,36)
    c.read=btn("UseHero","USE CURRENT HERO",325,77,305,30)
    c.name=label("TargetName","",325,112,305,26)
    c.stats=label("Stats","",325,138,305,51)
    label("Rates","Secret 0.001%   ·   Mythic 0.1%   ·   Legendary 1%",325,189,305,24)
    label("Limit","Max rolls   /   1–10,000",325,218,195,32)
    c.limit=field("TextBox","MaxRolls","1",525,218,105,32)
    c.start=btn("Start","START",325,258,305,38)
    c.note=label("Status","Turn game Auto and Auto Skip OFF.\nReview target or Secret before equipping.",325,300,305,68)
    function c.paint()
        local row=c.data[c.selected]
        c.name.Text=row[1].."   ·   "..row[3]
        c.stats.Text=row[4]
        local skin=styles[styleIndex]
        c.view.BackgroundColor3=skin[3]
        local colors={Secret=rgb(204,175,255),Mythic=rgb(255,115,147),Legendary=rgb(255,210,100)}
        for i,b in ipairs(c.buttons) do
            local color=colors[c.data[i][2]]
            b.BackgroundColor3=i==c.selected and color or skin[4]
            b.TextColor3=i==c.selected and rgb(19,21,31) or color
        end
        c.name.TextColor3=colors[row[2]]
        c.start.Text=c.run and "STOP  /  "..c.run.used.." of "..c.run.limit or "START"
        c.start.BackgroundColor3=c.run and rgb(255,124,133) or skin[5]
        c.start.TextColor3=rgb(18,20,32)
    end
end
do
    local flags=saved.guild or "111"
    local g={boss=flags:sub(1,1)=="1",claim=flags:sub(2,2)=="1",board=flags:sub(3,3)=="1",due=0,interval=2*60*60,
        keys={"boss","claim","board"},names={"AUTO GUILD BOSS","AUTO CLAIM QUESTS","AUTO BOARD"}}
    ui.guild=g
    g.tab=make("TextButton","GuildTab",launcher,"GUILD")
    g.view=make("Frame","GuildPage",launcher)
    g.title=make("TextLabel","GuildTitle",g.view,"GUILD   /   DAILY & WEEKLY")
    for _,k in ipairs(g.keys) do g[k.."Btn"]=make("TextButton","Guild_"..k,g.view,"") end
    g.hint=make("TextLabel","GuildHint",g.view,"Auto-pick   •   24h > 8h > 4h > 1h   •   Free board only")
    g.check=make("TextButton","GuildCheck",g.view,"RUN ENABLED NOW")
    g.status=make("TextLabel","GuildStatus",g.view,"Select tasks   /   Check every 2 hours")
    g.status.TextWrapped=true
end
ui.event.tab=make("TextButton","EventsTab",launcher,"EVENTS")
ui.event.view=make("Frame","EventsPage",launcher)
ui.event.title=make("TextLabel","EventTitle",ui.event.view,"PIXELMAS  /  RAID")
for i,name in ipairs({"LEVEL 1","LEVEL 2","3 • BLIZZARD"}) do
    ui.event.levels[i]=make("TextButton","EventLevel"..i,ui.event.view,name)
end
ui.event.start=make("TextButton","EventStart",ui.event.view,"PLAY SOLO")
ui.event.toggle=make("TextButton","EventAuto",ui.event.view,"AUTO EVENT  OFF")
ui.event.note=make("TextLabel","EventStatus",ui.event.view,"Ready to open Pixelmas")
ui.event.questToggle=make("TextButton","EventQuests",ui.event.view,"")
ui.event.claimToggle=make("TextButton","EventClaim",ui.event.view,"")
ui.event.check=make("TextButton","EventCheck",ui.event.view,"CHECK & CLAIM NOW")
ui.event.qstatus=make("TextLabel","QuestStatus",ui.event.view,"Pixelmas quests  /  60 min")
ui.event.hint=make("TextLabel","EventHint",ui.event.view,"Difficulty applies to Solo, Auto Event and Quests")
-- Read-only upgrade review. The game owns every spending and confirmation control.
ui.up={scope=1,keep=0,minutes=15,due=0,types={"Small","Medium","Large"},allow={false,false,false}}
do
    local u=ui.up
    local bits,scope,keep,mins,rarity=(saved.up or ""):match("^([01][01][01][01][01]),([123]),(%d+),(%d+),([%w_%-]*)$")
    if bits and tonumber(keep)<=999999999 and tonumber(mins)>=1 and tonumber(mins)<=1440 then
        u.level,u.awaken=bits:sub(1,1)=="1",bits:sub(2,2)=="1"
        for i=1,3 do u.allow[i]=bits:sub(i+2,i+2)=="1" end
        u.scope,u.keep,u.minutes,u.rarity=tonumber(scope),tonumber(keep),tonumber(mins),rarity:gsub("_"," ")
    end
    function u.encode()
        local function bit(x) return x and "1" or "0" end
        return bit(u.level)..bit(u.awaken)..bit(u.allow[1])..bit(u.allow[2])..bit(u.allow[3])
            ..","..u.scope..","..u.keep..","..u.minutes..","..(u.rarity or ""):gsub(" ","_")
    end
    u.tab=make("TextButton","UpgradeTab",launcher,"UPGRADE")
    u.view=make("Frame","UpgradePage",launcher)
    local function add(k,x,y,w,h,text,kind)
        local v=make(kind or "TextButton",k,u.view,text)
        u[k]=v
        v.Position=UDim2.fromOffset(x,y)
        v.Size=UDim2.fromOffset(w,h)
        if kind=="TextBox" then v.ClearTextOnFocus=false end
    end
    add("notice",5,1,330,21,"REVIEW ONLY  /  Confirm in game","TextLabel")
    add("autoLevel",6,25,162,30,"")
    add("autoAwaken",172,25,162,30,"")
    add("filter",6,59,162,28,"")
    add("tier",172,59,162,28,u.rarity or "","TextBox")
    u.tier.PlaceholderText="Exact rarity"
    for i,k in ipairs(u.types) do add(k,6+(i-1)*110,91,108,27,"") end
    add("reserveLabel",6,121,96,26,"Keep / type","TextLabel")
    add("reserve",104,121,70,26,tostring(u.keep),"TextBox")
    add("intervalLabel",176,121,99,26,"Check (min)","TextLabel")
    add("interval",276,121,58,26,tostring(u.minutes),"TextBox")
    add("inspect",6,151,328,28,"CHECK OPEN HERO  /  REVIEW")
    add("result",6,181,328,81,"Open Heroes or Level Up. No automatic spending.","TextLabel")
    function u.paint(skin)
        local function flag(v,t,on)
            v.Text=t..(on and " ON" or " OFF")
            v.BackgroundColor3=on and skin[5] or skin[3]
            v.TextColor3=on and rgb(17,24,35) or skin[6]
        end
        flag(u.autoLevel,"Auto Level Up",u.level)
        flag(u.autoAwaken,"Auto Awaken",u.awaken)
        for i,k in ipairs(u.types) do flag(u[k],k,u.allow[i]) end
        u.filter.Text="Scope / "..({"Equipped","Rarity","All"})[u.scope]
        u.view.BackgroundColor3=ui.card.BackgroundColor3
    end
end
local rewards={on=true,vip=saved.vip~=false,due=saved.rewardDue or 0}
rewards.tab=make("TextButton","RewardsTab",launcher,"REWARDS")
rewards.view=make("Frame","RewardsPage",launcher)
rewards.toggle=make("TextButton","AutoRewards",rewards.view,"")
rewards.vipButton=make("TextButton","AutoVipExp",rewards.view,"")
rewards.status=make("TextLabel","RewardStatus",rewards.view,rewards.on and "Queued" or "Daily / Quests / Achievements")
local codes={on=saved.autoCode or false,sent=saved.sent or {},poll=0}
codes.toggle=make("TextButton","AutoCodes",rewards.view,"")
codes.status=make("TextLabel","CodesStatus",rewards.view,codes.on and "Queued" or "More / Rewards / Codes")
local stage = make("TextLabel", "Stage", playPage, "Waiting for HUD")
local level = make("TextLabel", "Level", playPage, "")
local battle = make("TextLabel", "Mode", playPage, "")
local raid = make("TextLabel", "Raid", playPage, "")
ui.modes={
    {"Story",{"CONTINUE STORY","STORY","ดำเนินเรื่องต่อ"},{"CONTINUE","ดำเนินการต่อ","CONTINUE STORY"}},
    {"Infinity",{"INFINITE","INFINITY","อินฟินิตี้"},{"PLAY INFINITE","PLAY INFINITY","PLAY ENDLESS","เล่นแบบไม่มีที่สิ้นสุด","PLAY"}},
    {"Raid Boss",{"RAID","RAIDS","การโจมตี"},{"VIEW BOSSES","VIEW BOSS","ดูบอส"}},
    {"Boss Rush",{"BOSS RUSH","บอสรัช"},{"START A RUSH","เริ่มการเร่งด่วน","เริ่มการเร่ง"}},
    {"Element Rush",{"ELEMENT RUSH","ELEMENTAL RUSH","การเร่งธาตุ"},{"VIEW BOSSES","VIEW BOSS","ดูบอส"}},
    {"World Boss",{"WORLD BOSS","บอสโลก"},{"FIGHT","ต่อสู้"}},
    {"DPS Dummy",{"DPS DUMMY","DPS TRAINING","หุ่นจำลอง DPS"},{"TEST","ทดสอบ"}},
    {"Back to Battle",{},{"BACK TO BATTLE","RETURN TO BATTLE","BACK TO FIGHT","กลับสู่การต่อสู้"}},
}
for i,m in ipairs(ui.modes) do
    m.control=make("TextButton","Mode"..i,playPage,m[1])
    place(m.control,8+(i-1)%2*166,84+math.floor((i-1)/2)*35,158,30)
end
ui.story={value=saved.story,world=saved.world or 1}
ui.story.worldButton=make("TextButton","StoryWorld",playPage,"World "..ui.story.world)
ui.story.box=make("TextBox","StoryStage",playPage,saved.story or "")
ui.story.box.PlaceholderText="5-2"
ui.story.box.ClearTextOnFocus=false
ui.story.reset=make("TextButton","StoryReset",playPage,"Reset")
ui.modes[1].control.Text=saved.story and "Story • "..saved.story or "Story"
ui.mainMode=saved.main or (saved.repeatMode==1 and 3 or 0)
ui.mainPending=ui.mainMode==1 or ui.mainMode==2
ui.stopMain=make("TextButton","StopMain",playPage,"STOP MAIN")
ui.playNote=make("TextLabel","PlayStatus",playPage,"Choose a mode")
place(ui.playNote,6,262,328,26)
ui.rush={gameDue=saved.gameDue or 0,resumeRaid=saved.resumeRaid,phase=saved.phase or 0,on=true,minutes=(saved.minutes and saved.minutes>=1 and saved.minutes<=1440 and saved.minutes%1==0) and saved.minutes or 65,last=saved.lastRush or 0,retry=0}
ui.world={on=saved.autoWorld~=false,toggle=make("TextButton","WorldAuto",playPage,"")}
ui.rush.auto=make("TextButton","RushAuto",playPage,"")
ui.rush.box=make("TextBox","RushMinutes",playPage,tostring(ui.rush.minutes))
ui.rush.box.ClearTextOnFocus=false
ui.rush.timer=make("TextLabel","RushTimer",playPage,"min")
place(ui.rush.auto,8,226,156,34)
place(ui.rush.box,170,226,52,34)
place(ui.rush.timer,224,226,112,34)
ui.solo={closeOwn=saved.closeOwn,difficulty=saved.difficulty or 0,index=saved.boss or 1,repeatMode=ui.mainMode==3 and 1 or 2,bosses={
    {"Arsenal Horror","ARSENAL HORROR","ความสยองขวัญของคลังอาวุธ"},
    {"Siege Golem","SIEGE GOLEM","โกเลมแห่งการล้อม"},
    {"Twin Devils","TWIN DEVILS","ปีศาจฝาแฝด"},
}}
do
    local r=ui.solo
    r.view=make("Frame","RaidPage",launcher)
    place(r.view,154,58,340,290)
    r.back=make("TextButton","Back",r.view,"< PLAY")
    place(r.back,8,4,76,30)
    r.diff=make("TextButton","Difficulty",r.view,"")
    place(r.diff,90,4,244,30)
    for i,b in ipairs(r.bosses) do
        b.control=make("TextButton","Boss"..i,r.view,b[1])
        place(b.control,8,40+(i-1)*37,324,32)
    end
    r.auto=make("TextButton","Repeat",r.view,"")
    r.open=make("TextButton","View",r.view,"VIEW BOSSES")
    r.note=make("TextLabel","RaidStatus",r.view,"")
    place(r.auto,8,154,324,34)
    place(r.open,8,196,324,40)
    place(r.note,6,240,328,46)
end
local dishes = {"TAIYAKI","ONIGIRI","DANGO","RAMEN","MEAT ON BONE","DELUXE SUSHI","FIRE CURRY","CELESTIAL SHAVED ICE","DRAGON BUN","COSMIC PARFAIT"}
local food = {due=saved.due or 0, eaten=0, index=1, craft=true, eat=true, nextAt=0}
food.tab = make("TextButton","FoodTab",launcher,"FOOD")
food.view = make("Frame","FoodPage",launcher)
food.back = make("TextButton","Prev",food.view,"<")
food.name = make("TextLabel","Dish",food.view,"")
food.forward = make("TextButton","Next",food.view,">")
food.cook = make("TextButton","AutoCraft",food.view,"")
food.use = make("TextButton","AutoEat",food.view,"")
food.state = make("TextLabel","FoodStatus",food.view,"Kitchen idle")
food.minutes=saved.foodMinutes or 290
food.timer=make("TextBox","FoodMinutes",food.view,tostring(food.minutes))
food.timer.ClearTextOnFocus=false
food.timerLabel=make("TextLabel","FoodCooldown",food.view,"COOLDOWN (MIN)")
food.caps=saved.limits or {}
for i=1,#dishes do food.caps[i]=food.caps[i] or 0 end
food.cap=make("TextBox","StockLimit",food.view,tostring(food.caps[food.index]))
food.cap.ClearTextOnFocus=false
food.limit=saved.servings or 5
food.amount=make("TextButton","Servings",food.view,"")
food.hint = make("TextLabel","Hint",food.view,"MAX IN BAG   (0 = unlimited)")
local page, compact, logOpen = saved.tab or "Summon", saved.mini or false, saved.opened or false
toggle.Text = logOpen and "CLOSE" or "LOG"
local readyColor
-- Shared navigation and an expanded two-column battle workspace.
do
    local function label(parent,name,text,x,y,w)
        local v=make("TextLabel",name,parent,text)
        place(v,x,y,w,24)
        v.TextXAlignment=Enum.TextXAlignment.Left
        return v
    end
    ui.brand=label(launcher,"GameTitle","Anime Pixel Legends",142,13,156)
    ui.navTitle=label(launcher,"NavTitle","WORKSPACE",16,53,110)
    ui.profile=label(launcher,"Profile","@"..tostring(player.Name),14,334,116)
    ui.switches={}
    for _,button in ipairs({ui.rush.auto,ui.solo.auto,ui.world.toggle}) do
        local track=make("Frame","Switch",button)
        local dot=make("Frame","Knob",track)
        place(track,242,9,32,14)
        ui.switches[button]={track,dot}
    end
    ui.accent=make("Frame","ActiveMarker",launcher)
    ui.scale=Instance.new("UIScale")
    ui.scale.Scale=1
    ui.scale.Parent=launcher
    ui.groups={}
    for _,spec in ipairs({{playPage,"BATTLE STATUS",0,144},{playPage,"MAIN MODE",156,218},
        {ui.solo.view,"RAID CONTROLLER",0,222},{ui.solo.view,"BOSS RUSH",234,140}}) do
        local frame=make("Frame","Group",spec[1])
        place(frame,0,spec[3],310,spec[4])
        frame.ZIndex=0
        local outline=Instance.new("UIStroke")
        outline.Color=rgb(49,51,59)
        outline.Transparency=0.35
        outline.Parent=frame
        local caption=label(spec[1],"GroupTitle",spec[2],14,spec[3]+7,280)
        table.insert(ui.groups,{frame,caption})
    end
    ui.minutesLabel=label(ui.solo.view,"Interval","Cooldown (min)",14,309,110)
    ui.minutesLabel.TextSize=11
    function ui.manual.fit(vp)
        local width=vp and vp.X or 1920
        if width~=ui.manual.width then
            ui.manual.width=width
            ui.manual.scale.Scale=math.max(0.1,math.min(1,(width-8)/380))
        end
    end
    function ui.arrange(active,skin)
        local wide=active=="Play" or active=="Crests"
        ui.header.Visible=wide
        local width,height=wide and 800 or 516,wide and 448 or 366
        local vp=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
        local scale=math.max(0.1,math.min(1,((vp and vp.X or 1920)-24)/width,((vp and vp.Y or 1080)-60)/height))
        ui.scale.Scale=scale
        place(launcher,12,math.max(4,math.min(180,(vp and vp.Y or 1080)-height*scale-50)),width,height)
        place(ui.rail,0,48,132,height-48)
        ui.rail.BackgroundColor3=styleIndex==1 and rgb(16,17,21) or skin[4]
        ui.card.Visible=not wide
        ui.card.BackgroundColor3=styleIndex==1 and rgb(21,22,28) or skin[3]
        ui.header.TextSize=13
        place(ui.header,wide and 336 or 284,12,80,26)
        place(ui.gems,142,26,170,18)
        place(ui.brand,142,5,170,20)
        ui.brand.Text="APL  /  AUTO MODE"
        ui.gems.TextSize=11
        place(ui.manual.resume,width-190,10,136,30)
        ui.manual.resume.BackgroundColor3=skin[5]
        ui.manual.resume.TextColor3=rgb(17,24,35)
        ui.manual.resume.TextSize=11
        place(ui.manual.status,142,6,170,38)
        ui.manual.status.Font=Enum.Font.GothamBold
        ui.manual.status.TextSize=12
        ui.manual.status.BackgroundTransparency=0
        ui.manual.status.BackgroundColor3=rgb(255,201,90)
        ui.manual.status.TextColor3=rgb(38,26,6)
        local m=ui.manual
        place(m.bar,4,4,380,46)
        m.bar.BackgroundColor3=skin[3]
        m.fit(vp)
        place(m.small,4,4,170,38)
        place(m.toggle,184,8,136,30)
        m.toggle.BackgroundColor3,m.toggle.TextColor3=skin[5],rgb(17,24,35)
        m.toggle.TextSize=11
        m.small.TextSize=12
        m.small.Font=Enum.Font.GothamBold
        m.small.BackgroundColor3=m.shown and rgb(255,201,90) or skin[4]
        m.small.TextColor3=m.shown and rgb(38,26,6) or skin[6]
        m.small.Interactable=m.shown==true
        place(minimize,width-42,10,30,28)
        ui.navTitle.TextSize=10
        ui.brand.TextSize=13
        ui.profile.TextSize=10
        ui.profile.TextScaled=false
        place(ui.profile,14,height-32,114,24)
        for _,v in ipairs({ui.navTitle,ui.brand,ui.profile,ui.gems}) do
            v.TextColor3=styleIndex==1 and rgb(163,168,183) or skin[6]
        end
        ui.accent.BackgroundColor3=skin[5]
        for i,v in ipairs({ui.home,summonTab,playTab,ui.crest.tab,ui.event.tab,ui.guild.tab,food.tab,rewards.tab,ui.up.tab,toggle,ui.settings}) do
            local y=80+(i-1)*(wide and 30 or 22)
            place(v,8,y,116,wide and 27 or 20)
            local selected=(v==toggle and logOpen) or v.Name==active.."Tab"
            v.BackgroundTransparency=selected and 0 or 1
            v.BackgroundColor3=skin[4]
            v.TextColor3=selected and skin[5] or (styleIndex==1 and rgb(166,170,184) or skin[6])
            if selected then place(ui.accent,8,y+6,3,18) end
        end
        if active~="Play" then return end
        local r=ui.solo
        playPage.ZIndex=2
        for button,parts in pairs(ui.switches) do
            local on=(button==ui.world.toggle and ui.world.on) or (button==r.auto and r.repeatMode==1) or (button==ui.rush.auto and ui.rush.on)
            parts[1].BackgroundColor3=on and skin[5] or rgb(71,74,86)
            parts[2].BackgroundColor3=on and rgb(24,26,35) or rgb(192,196,207)
            place(parts[2],on and 20 or 2,2,10,10)
            button.BackgroundColor3,button.TextColor3=skin[4],skin[6]
        end
        playPage.BackgroundTransparency,r.view.BackgroundTransparency=1,1
        place(playPage,146,58,310,374)
        place(r.view,474,58,310,374)
        for _,pair in ipairs(ui.groups) do
            pair[1].BackgroundColor3=styleIndex==1 and rgb(21,22,27) or skin[3]
            pair[2].Font=Enum.Font.GothamBold
            pair[2].TextSize=11
        end
        for i,v in ipairs({stage,level,battle,raid}) do
            place(v,14,29+(i-1)*20,282,20)
            v.TextXAlignment=Enum.TextXAlignment.Left
        end
        for i,m in ipairs(ui.modes) do
            place(m.control,12+(i-1)%2*146,192+math.floor((i-1)/2)*36,140,30)
        end
        place(ui.world.toggle,12,111,286,31)
        ui.world.toggle.Text="AUTO WORLD BOSS  "..(ui.world.on and "ON" or "OFF")
        place(ui.groups[2][2],12,163,84,24)
        place(ui.story.worldButton,98,160,66,27)
        place(ui.story.box,168,160,70,27)
        place(ui.story.reset,240,160,58,27)
        place(ui.playNote,12,336,286,32)
        r.back.Visible=false
        place(r.diff,12,36,286,32)
        for i,b in ipairs(r.bosses) do place(b.control,12+(i-1)*97,76,92,40) end
        place(r.auto,12,124,286,32)

        place(r.open,12,164,286,28)
        place(r.note,10,193,290,27)
        place(ui.rush.auto,340,270,286,32)
        place(ui.rush.box,450,306,52,30)
        place(ui.rush.timer,504,306,126,30)
        place(ui.modes[4].control,340,340,286,27)
        ui.groups[4][2].Text="BOSS RUSH   /   TAILED BEAST RUSH"
        for col,index in ipairs({3,1,2}) do
            local control=ui.modes[index].control
            place(control,12+(col-1)*97,192,92,32)
            control.BackgroundColor3=ui.mainMode==index and skin[5] or skin[4]
            control.TextColor3=ui.mainMode==index and rgb(17,24,35) or skin[6]
        end
        place(ui.stopMain,12,229,286,29)
        ui.stopMain.Text=ui.mainMode==0 and "Select a main mode" or "STOP MAIN  •  "..ui.modes[ui.mainMode][1]
        ui.stopMain.Interactable=ui.mainMode~=0
    end
end
local function layout()
    local skin = styles[styleIndex]
    local w,h = 360,366
    local activePage=logOpen and "Log" or page
    local isFood,hideSummon=activePage=="Food",activePage~="Summon"
    launcher.Visible,ui.manual.bar.Visible,restore.Visible=not compact,compact,compact
    panel.Visible=logOpen
    playPage.Visible=activePage=="Play"
    ui.solo.view.Visible=activePage=="Play"
    rewards.view.Visible=activePage=="Rewards"
    ui.event.view.Visible=activePage=="Events"
    ui.event.view.BackgroundColor3=skin[3]
    place(ui.event.view,144,58,360,290)
    place(ui.event.title,12,5,336,28)
    for i,v in ipairs(ui.event.levels) do
        place(v,12+(i-1)*114,36,108,30)
    end
    place(ui.event.start,12,72,164,33)
    place(ui.event.toggle,184,72,164,33)
    place(ui.event.note,12,106,336,22)
    place(ui.event.hint,12,128,336,20)
    place(ui.event.questToggle,12,150,164,34)
    place(ui.event.claimToggle,184,150,164,34)
    place(ui.event.check,12,191,336,34)
    place(ui.event.qstatus,12,231,336,48)
    ui.event.questToggle.Text="AUTO QUESTS  "..(ui.event.quests and "ON" or "OFF")
    ui.event.claimToggle.Text="AUTO CLAIM  "..(ui.event.claim and "ON" or "OFF")
    ui.event.title.Font=Enum.Font.GothamBold
    ui.event.title.TextSize=17
    ui.event.title.BackgroundTransparency=0
    ui.event.title.BackgroundColor3=rgb(112,30,55)
    ui.event.title.TextColor3=rgb(255,232,191)
    ui.event.hint.TextSize=11
    ui.event.note.TextSize=12
    ui.event.toggle.Text=ui.event.auto and "AUTO EVENT  ON" or "AUTO EVENT  OFF"
    if ui.event.auto then
        ui.event.toggle.BackgroundColor3,ui.event.toggle.TextColor3=skin[5],rgb(17,24,35)
    end
    notice.Visible,action.Visible=not hideSummon,not hideSummon
    toggle.Text=panel.Visible and "CLOSE" or "LOG"
    ui.header.Text=activePage
    ui.summary.Visible=activePage=="Overview"
    style.Visible,ui.help.Visible=activePage=="Settings",activePage=="Settings"
    ui.track.Visible=not hideSummon
    gui:SetAttribute("Page", activePage)
    gui:SetAttribute("Minimized", compact)
    gui:SetAttribute("Quantity", quantity)
    gui:SetAttribute("Banner", banner)
    title.Text = "APL   /   V7.9.83"
    gui:SetAttribute("Style", styleIndex)
    style.Text = styleIndex .. "/5  " .. skin[1]
    launcher.BackgroundColor3, panel.BackgroundColor3 = skin[3], skin[3]
    for _, corner in ipairs(corners) do corner.CornerRadius = UDim.new(0, skin[7]) end
    for _, item in ipairs(controls) do
        item.BackgroundColor3, item.TextColor3 = skin[4], skin[6]
        item.Font = (styleIndex == 4 and Enum.Font.Code)
            or (styleIndex == 2 and Enum.Font.Arcade)
            or (item:IsA("TextButton") or item == title) and Enum.Font.GothamBold or Enum.Font.Gotham
    end
    readyColor = skin[5]
    title.TextColor3 = styleIndex == 3 and skin[6] or readyColor
    title.TextSize = styleIndex == 2 and 12 or 14
    action.BackgroundColor3, action.TextColor3 = readyColor, rgb(17,24,35)
    local height = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 1080
    place(launcher,12,math.max(4,math.min(180,height-h-50)),516,h)
    place(ui.rail,0,0,132,h)
    ui.rail.BackgroundColor3=styleIndex==1 and rgb(16,17,27) or skin[4]
    place(ui.card,144,52,w,302)
    ui.card.BackgroundColor3=styleIndex==1 and rgb(29,31,48) or skin[3]
    place(title,14,12,116,28)
    place(ui.header,156,8,140,36)
    ui.header.TextXAlignment=Enum.TextXAlignment.Left
    ui.header.TextSize=20
    place(ui.gems,296,10,166,32)
    ui.gems.TextColor3=styleIndex==1 and rgb(108,204,255) or skin[6]
    place(minimize,470,10,34,32)
    minimize.TextSize=19
    place(restore,326,8,46,30)
    restore.BackgroundColor3,restore.TextColor3=readyColor,rgb(17,24,35)
    place(ui.summary,156,63,336,276)
    place(style,154,58,160,29)
    place(ui.help,318,58,176,29)
    ui.help.TextSize=11
    for _,item in ipairs({ui.itemLabel,ui.itemBox,ui.itemUnit}) do item.Visible=activePage=="Settings" end
    place(ui.itemLabel,154,210,126,28)
    place(ui.itemBox,284,210,68,28)
    place(ui.itemUnit,356,210,138,28)
    place(ui.hook,154,92,340,28)
    place(ui.alert,154,125,156,28)
    place(ui.alertStatus,314,125,180,28)
    ui.alertStatus.TextSize=11
    place(ui.vault,154,158,340,28)
    for _,item in ipairs({ui.hook,ui.alert,ui.alertStatus,ui.vault}) do item.Visible=activePage=="Settings" end
    do
        local c=ui.client
        for _,item in ipairs({c.heading,c.graphics,c.less,c.level,c.more,c.limit,c.cap}) do
            item.Visible=activePage=="Settings"
        end
        place(c.heading,154,242,340,27)
        c.heading.Font=Enum.Font.GothamBold
        c.heading.TextSize=14
        c.heading.TextColor3=readyColor
        c.heading.TextXAlignment=Enum.TextXAlignment.Left
        place(c.graphics,154,272,200,32)
        place(c.less,360,272,35,32)
        place(c.level,399,272,56,32)
        place(c.more,459,272,35,32)
        place(c.limit,154,310,200,32)
        place(c.cap,360,310,134,32)
        c.graphics.TextXAlignment=Enum.TextXAlignment.Left
        c.limit.TextXAlignment=Enum.TextXAlignment.Left
    end
    place(panel,174,73,300,260)
    for i,t in ipairs({ui.home,summonTab,playTab,ui.crest.tab,ui.event.tab,ui.guild.tab,food.tab,rewards.tab,ui.up.tab,toggle,ui.settings}) do
        place(t,10,50+(i-1)*27,112,25)
        t.BackgroundTransparency=0.65
        if t.Name==activePage.."Tab" or (t==toggle and panel.Visible) then
            t.BackgroundTransparency=0
            t.BackgroundColor3,t.TextColor3=readyColor,rgb(17,24,35)
        end
    end
    do
        local g=ui.guild
        g.view.Visible=activePage=="Guild"
        g.view.BackgroundColor3=skin[3]
        place(g.view,144,56,360,296)
        place(g.title,12,4,336,28)
        g.title.TextColor3=readyColor
        for i,k in ipairs(g.keys) do
            local v=g[k.."Btn"]
            place(v,12,36+(i-1)*41,336,35)
            v.Text=g.names[i].."    "..(g[k] and "ON" or "OFF")
            if g[k] then v.BackgroundColor3,v.TextColor3=readyColor,rgb(17,24,35) end
        end
        place(g.hint,12,158,336,25)
        g.hint.TextSize=12
        place(g.check,12,188,336,36)
        place(g.status,12,229,336,54)
        g.status.TextSize=13
    end
    place(ui.track,160,101,328,6)
    ui.track.BackgroundColor3,ui.fill.BackgroundColor3=skin[4],readyColor
    local half=161
    food.view.Visible = isFood
    food.view.BackgroundColor3 = skin[3]
    place(food.view,154,65,w-20,264)
    place(food.back,0,0,26,32)
    place(food.name,28,0,w-76,32)
    place(food.forward,w-46,0,26,32)
    food.name.Text = dishes[food.index]
    food.name.TextColor3 = readyColor
    for i,b in ipairs({food.cook,food.use}) do
        local on = (i==1 and food.craft) or (i==2 and food.eat)
        place(b,0,40+(i-1)*36,w-20,30)
        b.Text = (i==1 and "AUTO CRAFT" or "AUTO EAT") .. (on and "   ON" or "   OFF")
        if on then b.BackgroundColor3,b.TextColor3=readyColor,rgb(17,24,35) end
    end
    place(food.amount,0,112,w-20,30)
    food.amount.Text="EAT PER CYCLE   x"..food.limit
    place(food.state,0,148,w-20,39)
    place(food.hint,0,187,210,30)
    place(food.cap,216,187,116,30)
    food.hint.TextSize = 11
    place(food.timerLabel,0,224,210,30)
    place(food.timer,216,224,116,30)
    ui.up.view.Visible=activePage=="Upgrade"
    place(ui.up.view,154,70,340,266)
    ui.up.paint(skin)
    place(rewards.view,154,70,340,266)
    rewards.view.BackgroundColor3=ui.card.BackgroundColor3
    place(playPage,154,58,340,290)
    place(codes.toggle,6,146,w-32,44)
    place(codes.status,5,194,w-30,40)
    codes.toggle.Text=codes.on and "AUTO CODES   ON" or "AUTO CODES   OFF"
    codes.toggle.BackgroundColor3=codes.on and readyColor or skin[3]
    if codes.on then codes.toggle.TextColor3=rgb(17,24,35) end
    place(rewards.toggle,6,7,w-32,40)
    place(rewards.vipButton,6,93,w-32,40)
    rewards.vipButton.Text=rewards.vip and "AUTO VIP EXP   ON" or "AUTO VIP EXP   OFF"
    rewards.vipButton.BackgroundColor3=rewards.vip and readyColor or skin[3]
    if rewards.vip then rewards.vipButton.TextColor3=rgb(17,24,35) end
    place(rewards.status,5,48,w-30,40)
    rewards.toggle.Text=rewards.on and "AUTO REWARDS   ON" or "AUTO REWARDS   OFF"
    rewards.toggle.BackgroundColor3=rewards.on and readyColor or skin[3]
    if rewards.on then rewards.toggle.TextColor3=rgb(17,24,35) end
    playPage.BackgroundColor3 = skin[4]
    ui.rush.auto.Text=ui.rush.on and "AUTO RUSH   ON" or "AUTO RUSH   OFF"
    if ui.rush.on then ui.rush.auto.BackgroundColor3,ui.rush.auto.TextColor3=readyColor,rgb(17,24,35) end
    local r=ui.solo
    r.view.BackgroundColor3=ui.card.BackgroundColor3
    r.diff.Text="Difficulty   /   "..({"KEEP","NORMAL","NIGHTMARE","ABYSS"})[r.difficulty+1]
    r.auto.Text="AUTO RAID   "..({"KEEP","ON","OFF"})[r.repeatMode+1]
    local selected=r.bosses[r.index].control
    selected.BackgroundColor3,selected.TextColor3=readyColor,rgb(17,24,35)
    stage.TextColor3 = title.TextColor3
    for i, row in ipairs({stage, level, battle, raid}) do
        place(row, 4, 2+(i-1)*20, w-28, 19)
    end
    for name, control in pairs(banners) do
        control.Visible = not hideSummon
        place(control, name == "Limited" and 160 or 166+half, 124, half, 34)
        if name == banner then
            control.BackgroundColor3, control.TextColor3 = readyColor, rgb(17,24,35)
        end
    end
    pityMeter.Visible,ui.quote.Visible=not hideSummon,not hideSummon
    place(pityMeter,160,59,328,38)
    pityMeter.TextSize=16
    place(ui.quote,160,211,328,38)
    ui.quote.BackgroundTransparency=0
    ui.quote.Text=string.upper(banner).."  /  "..batch.."   •   Blue gems"
    ui.quote.TextColor3=styleIndex==3 and skin[6] or readyColor
    local y = 166
    local width = 105
    for i, size in ipairs({1,10,50}) do
        local choice = choices[size]
        choice.Visible = not hideSummon
        place(choice, 160 + (i-1)*(width+6), y, width, 34)
        if size == quantity then
            choice.BackgroundColor3, choice.TextColor3 = readyColor, rgb(17,24,35)
        end
    end
    place(notice,160,252,328,44)
    place(action,160,300,328,40)
    local selectedTier=ui.event.levels[ui.event.tier]
    selectedTier.BackgroundColor3,selectedTier.TextColor3=skin[5],rgb(17,24,35)
    for _,v in ipairs({ui.event.questToggle,ui.event.claimToggle,ui.event.toggle}) do
        if v.Text:match(" ON$") then v.BackgroundColor3,v.TextColor3=skin[5],rgb(17,24,35) end
    end
    ui.crest.view.Visible=activePage=="Crests"
    ui.crest.paint()
    ui.arrange(activePage,skin)
end
local history, offset, started = {}, 0, os.clock()
local function renderLog()
    heading.Text = string.format("SESSION LOG   /   %d events   /   %d of %d",
        #history, 1 + offset/5, math.max(1, math.ceil(#history/5)))
    for i, row in ipairs(rows) do
        row.Text = history[#history-offset-i+1] or (#history == 0 and i == 1 and "No events yet" or "")
    end
    older.Interactable = offset+5 < #history
    newer.Interactable = offset > 0
end
local function log(message)
    local t = math.floor(os.clock()-started)
    if #history == 100 then table.remove(history, 1) end
    table.insert(history, string.format("%02d:%02d   %s", math.floor(t/60), t%60, message))
    if panel.Visible and offset == 0 then renderLog() end
end
local function status(message)
    if notice.Text == message then return end
    notice.Text = message
    log(message)
end
local storageState = verified and "FILE VERIFIED" or nil
local restart = (player.UserId or 0) > 0 and saved.restart or nil
local cooldown = saved.deadline or 0
if cooldown <= os.time() or restart == "0" then cooldown = 0 end
local function savePreferences()
    local selected=table.concat({ui.mainMode,ui.solo.index,ui.solo.difficulty,ui.story.value or "",ui.story.world},"|")
    if selected~=ui.modeRevision then
        ui.modeChanged=true
        ui.modeRevision=selected
    end
    local data = string.format("v1 %s %d %d %s %d %d", sourceBanner, sourceSize, styleIndex, page,
        compact and 1 or 0, logOpen and 1 or 0)
    if restart then data = data .. " resume=" .. restart end
    data = data .. " cd=" .. tostring(cooldown)
    data = data .. string.format(" food=%d,%d,%d",food.index,food.craft and 1 or 0,food.eat and 1 or 0)
    data = data .. " kitchen=" .. tostring(food.due)
    data=data..string.format(" rewards=%d,%d",rewards.on and 1 or 0,rewards.due)
    data=data..(rewards.vip and " vip=1" or " vip=0")
    local attempted={}
    for token in pairs(codes.sent) do attempted[#attempted+1]=token end
    table.sort(attempted)
    data=data..string.format(" codes=%d,%s",codes.on and 1 or 0,table.concat(attempted,","))
    data=data..string.format(" rush=%d,%d,%d",ui.rush.on and 1 or 0,ui.rush.minutes,ui.rush.last)
    data=data..string.format(" raid=%d,%d",ui.solo.index,ui.solo.repeatMode)
    data=data..string.format(" cycle=%d,%d",ui.solo.difficulty,ui.rush.phase)
    data=data..string.format(" meals=%d,%d",food.limit,ui.rush.resumeRaid and 1 or 0)
    if ui.rush.gameDue>os.time() then data=data.." gameDue="..tostring(ui.rush.gameDue) end
    data=data.." ownParty="..(ui.solo.closeOwn and "1" or "0")
    data=data.." caps="..table.concat(food.caps,",").." timing=3 foodMinutes="..food.minutes
    if ui.story.value then data=data.." story="..ui.story.value..","..ui.story.world end
    data=data.." main="..ui.mainMode.." event="..(ui.event.auto and "1" or "0")
    data=data..string.format(" items=%d,%d",ui.itemMinutes,ui.lastItems)
    data=data..string.format(" roblox=%d,%d",ui.client.quality,ui.client.fps)
    data=data.." pixel2="..(ui.event.quests and "1" or "0")..","..(ui.event.claim and "1" or "0")
    if ui.event.tier~=3 then data=data.." frost="..ui.event.tier end
    if not ui.world.on then data=data.." wb=0" end
    -- Missing flags default to ON. Persist explicit OFF choices, including 000.
    data=data.." guild="..(ui.guild.boss and "1" or "0")..(ui.guild.claim and "1" or "0")..(ui.guild.board and "1" or "0")
    if ui.up.encode()~="00000,1,0,15," then data=data.." up="..ui.up.encode() end
    settings[key] = data
    if data == verified then
        settings[key .. "_pending"] = nil
        return
    end
    verified = nil
    settings[key .. "_pending"] = true
    if type(write) == "function" and type(read) == "function" then
        local ok, result = pcall(write, path, data)
        if ok and result ~= false then
            local checked, raw = pcall(read, path)
            if checked and raw == data then
                verified, settings[key .. "_pending"] = data, nil
            end
        end
    end
    local nextState = verified and "FILE VERIFIED" or "SESSION ONLY"
    if nextState ~= storageState then
        storageState = nextState
        log("Settings | " .. storageState)
    end
end
do
    local c=ui.client
    local function graphics(n)
        local get=type(UserSettings)=="function" and UserSettings or settings.UserSettings
        assert(type(get)=="function","UserSettings unavailable")
        local user=get()
        assert(user,"UserSettings missing")
        local ok,gameSettings=pcall(function() return user:GetService("UserGameSettings") end)
        if not ok or not gameSettings then gameSettings=user.GameSettings end
        assert(gameSettings and gameSettings.SavedQualityLevel~=nil,"SavedQualityLevel unavailable")
        -- A specific SavedQualitySetting selects manual quality. Automatic is level 0.
        local level=Enum.SavedQualitySetting["QualityLevel"..n]
        assert(level,"quality level unavailable")
        gameSettings.SavedQualityLevel=level
        assert(gameSettings.SavedQualityLevel==level,"manual level not confirmed")
        return "Manual "..n.."/10"
    end
    local function limit(n)
        local set=type(setfpscap)=="function" and setfpscap or settings.setfpscap
        assert(type(set)=="function","setfpscap unavailable")
        local result=set(n)
        assert(result~=false,"FPS request rejected")
        local get=type(getfpscap)=="function" and getfpscap or settings.getfpscap
        if type(get)~="function" then return n.." requested / readback unavailable" end
        local actual=get()
        assert(tonumber(actual)==n,"requested "..n..", cap reported "..tostring(actual))
        return tostring(n).." confirmed"
    end
    local function apply(key)
        local q=key=="quality"
        local ok,msg=pcall(q and graphics or limit,c[key])
        log("Roblox Settings | "..(q and "Graphics Quality" or "FPS Limit").." • "
            ..(ok and msg or ("WARNING • "..tostring(msg))))
    end
    local function change(key,value)
        local q=key=="quality"
        local box=q and c.level or c.cap
        local n=tonumber(tostring(value):match("^%s*(%d+)%s*$") or "")
        if not n or n<1 or n>(q and 10 or 2147483647) then
            box.Text=tostring(c[key])
            log("Roblox Settings | WARNING • "..(q and "Quality must be 1-10" or "FPS must be a positive integer"))
            return
        end
        box.Text=tostring(n)
        c[key]=n
        savePreferences()
        apply(key)
    end
    c.less.Activated:Connect(function() if c.quality>1 then change("quality",c.quality-1) end end)
    c.more.Activated:Connect(function() if c.quality<10 then change("quality",c.quality+1) end end)
    c.level.FocusLost:Connect(function() change("quality",c.level.Text) end)
    c.cap.FocusLost:Connect(function() change("fps",c.cap.Text) end)
    function c.start()
        apply("quality")
        apply("fps")
    end
end
style.Activated:Connect(function()
    styleIndex = styleIndex % #styles + 1
    layout()
    savePreferences()
end)
toggle.Activated:Connect(function()
    logOpen = not logOpen
    toggle.Text = logOpen and "CLOSE" or "LOG"
    offset = 0
    layout()
    savePreferences()
    renderLog()
end)
older.Activated:Connect(function()
    if offset+5 < #history then offset = offset+5 end
    renderLog()
end)
newer.Activated:Connect(function()
    offset = math.max(0, offset-5)
    renderLog()
end)
copy.Activated:Connect(function()
    if #history == 0 then return end
    local ok = type(setclipboard) == "function" and pcall(setclipboard, table.concat(history, "\n"))
    heading.Text = ok and "Log copied" or "Clipboard unavailable"
end)
clear.Activated:Connect(function()
    history, offset = {}, 0
    renderLog()
end)
layout()
log("Settings | " .. source)
ui.client.start()
savePreferences()
log("V7.9.83 ready · Idle inventory  /  " .. banner .. " " .. batch .. "  /  Blue gems")

local function isVisible(object)
    local current = object
    while current and current ~= playerGui do
        if current:IsA("GuiObject") and not current.Visible then return false end
        if current:IsA("LayerCollector") and not current.Enabled then return false end
        current = current.Parent
    end
    return current == playerGui
end

local function at(parent, ...)
    for _, name in ipairs({...}) do
        parent = parent and parent:FindFirstChild(name)
    end
    return parent
end

local function visibleText(object)
    if object and (object:IsA("TextLabel") or object:IsA("TextButton"))
        and isVisible(object)
    then
        local rendered = object.ContentText
        if rendered and rendered ~= "" then return rendered end
        return object.Text
    end
end

local function buttonCenter(button)
    local pos, size = button.AbsolutePosition, button.AbsoluteSize
    return math.floor(pos.X + size.X / 2), math.floor(pos.Y + size.Y / 2)
end

local function summonButtons(hud)
    local roll = at(hud, "Roll", "panel")
    return roll, at(hud, "Summon"), at(roll, pages[banner], "Pull" .. quantity), at(roll, "AutoSummon")
end

-- A caption may be a sibling of a transparent button or a nested label.
-- Search only for the menu opener, never for a purchase by its caption.
local function isMenuButton(button, hud)
    local node = button
    while node and node ~= hud do
        if node.Name == "Roll" or node.Name == "PaidRoll" or node.Name:match("^Pull") then
            return false
        end
        node = node.Parent
    end
    return node == hud
end

local function openerInside(root)
    if root:IsA("GuiButton") then return root end
    local found
    for _, child in ipairs(root:GetDescendants()) do
        if child:IsA("GuiButton") and isVisible(child) then
            if found then return nil end
            found = child
        end
    end
    return found
end

local function findOpener(hud, direct)
    if direct and isVisible(direct) then
        local button = openerInside(direct)
        if button and isMenuButton(button, hud) then return button end
    end
    local found
    for _, item in ipairs(hud:GetDescendants()) do
        local caption = visibleText(item)
        if caption and (caption:upper():gsub("%s+", "") == "SUMMON" or caption == "อัญเชิญ") then
            local parent = item
            while parent and parent ~= hud and not parent:IsA("GuiButton") do
                parent = parent.Parent
            end
            if parent and parent ~= hud and isMenuButton(parent, hud) then
                if found and found ~= parent then return nil, "Multiple Summon buttons" end
                found = parent
            end
        end
    end
    if found then return found end
    if direct then return nil, "Summon hidden or missing a button" end
    return nil, "No Summon button in HUD"
end

local function numberFrom(text)
    local value = text and text:match("^%s*([%d,]+)%s*$")
    if not value then return end
    if value:match("^%d+$") then return tonumber(value) end
    local first, groups = value:match("^(%d%d?%d?)(,.+)$")
    if not first or groups:gsub(",%d%d%d", "") ~= "" then return end
    return tonumber((value:gsub(",", "")))
end

local function blueGemQuote(hud, pullButton)
    local label = visibleText(at(pullButton, "Label")) or visibleText(pullButton)
    if label then label=label:gsub("×","x"):upper() end
    if pullButton and isVisible(pullButton) and (not label or label=="" or label:match("^%s*X"..quantity.."%s*$")) then
        local amount,priceText
        for _,child in ipairs(pullButton:GetDescendants()) do
            local t=visibleText(child)
            if t then
                t=t:upper():gsub("×","X"):match("^%s*(.-)%s*$")
                if t=="X"..quantity then amount=t
                elseif t=="FREE" or t=="ฟรี" or numberFrom(t) then
                    if priceText and priceText~=t then return end
                    priceText=t
                elseif t~="" then return end
            end
        end
        if amount and priceText then label=amount.." "..priceText end
    end
    local price = numberFrom(label and label:match("^%s*[xX]" .. quantity .. "%s+([%d,]+)%s*$"))
    if price==0 then price=nil end
    if banner=="Standard" and quantity==10 and label and
        (label:match("^%s*X10%s+FREE%s*$") or label:match("^%s*X10%s+ฟรี%s*$")) then price=0 end
    local balance = numberFrom(visibleText(at(hud, "Gems", "BlueGems", "Label")))
    return price, balance
end

local lastGrid
local function readResults(hud, anySize)
    for _, child in ipairs(hud:GetChildren()) do
        local grid = at(child, "PullGrid")
        local closeText = grid and visibleText(at(child, "Label"))
        if closeText and closeText:upper():match("^%s*TAP TO CLOSE%s*$") then
            if anySize then return grid end
            local names = {}
            for index = 1, quantity do
                local name = visibleText(at(grid, "Pull_" .. index, "PullName"))
                if not name or not name:match("%S") then return end
                names[index] = name:match("^%s*(.-)%s*$")
            end
            if at(grid, "Pull_" .. (quantity + 1)) then return end
            return grid, names
        end
    end
end

local function refresh(hud)
    if not hud then return end
    local grid, names = readResults(hud)
    if grid and grid ~= lastGrid then
        log(batch .. " results received")
        for _, name in ipairs(names) do log(name) end
    end
    lastGrid = grid
end

-- Native Auto takes priority. Only verified rounds can schedule another purchase.
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local focused = isrbxactive or isgameactive
local steps = {open = 1, banner = 2, arm = 3, pull = 4}
local launch
local nextStatusCheck, lastActive

-- Only an explicit Auto request or restored Start may run in the background.
local function backgroundAuto()
    return restart == "1" or (mode == "auto" and restart ~= "0")
end
local function inBackground()
    return type(focused) == "function" and not focused()
end
local function inputBusy(forFood)
    if guiService.MenuIsOpen or input:GetFocusedTextBox() then return true end
    if inBackground() then return not forFood and not backgroundAuto() end
    return input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

-- Shared navigation lease. A sent button never counts as a confirmed menu.
ui.nav={failures={},retry={},streak=0,untilAt=0}
do
    local n=ui.nav
    function n.reason()
        if guiService.MenuIsOpen then return "Roblox menu open" end
        if input:GetFocusedTextBox() then return "Text input focused" end
        if inBackground() and not backgroundAuto() then return "Background / manual input" end
        if input:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then return "Mouse held" end
        return "Ready"
    end
    function n.note()
        local now=os.clock()
        local msg=string.format("Navigation | owner=%s current=%s expected=%s lock=%s input=%s failures=%d recovery=%s retry=%ds version=7.9.83",
            n.owner or "none",n.current or "unknown",n.expected or "none",n.owner or "none",
            n.reason(),n.streak,n.untilAt>now and "cooldown" or "ready",math.max(0,math.ceil(n.untilAt-now)))
        if msg~=n.lastLog then n.lastLog=msg;log(msg) end
    end
    function n.allow(name,token,expected,now)
        if not token or n.bagCleanup or now<n.untilAt or now<(n.retry[name] or 0) then return false end
        if n.token and n.token~=token then return false end
        if not n.token then n.token=token;n.owner=name;n.started=now end
        n.expected=expected
        return true
    end
    function n.once(token,obj,step)
        if not token or not obj then return false end
        token.navSent=token.navSent or {}
        return token.navSent[obj]~=step
    end
    function n.sent(token,obj,step)
        token.navSent=token.navSent or {}
        token.navSent[obj]=step
        log("Navigation | "..(n.owner or "unknown").." sent • "..step.." (awaiting confirmation)")
    end
    function n.confirm(name,token,menu)
        if name=="Raid" or name=="Main" then n.resumeMain=nil end
        n.current=menu
        if n.token==token then n.expected=menu end
        n.streak=0
        n.failures[name]=0
    end
    function n.release(token)
        if n.token==token then n.token,n.owner,n.expected,n.started=nil,nil,nil,nil end
    end
    function n.failed(name,token,reason,now)
        if token and token.navFailed then return end
        if token then token.navFailed=true end
        n.failures[name]=(n.failures[name] or 0)+1
        n.streak=n.streak+1
        if name=="Boss Rush" or (name=="Food" and n.failures[name]>=3) then
            n.retry[name]=now+300
            if name=="Food" then n.failures[name]=0 end
        else
            n.retry[name]=now+60
        end
        n.release(token)
        log("Navigation | "..name.." failed • "..reason.." / count "..n.streak)
        pcall(n.note)
        if n.streak>=3 then
            n.untilAt=now+60
            log("Navigation | Recovery • cancel stale navigation / recheck in 60s")
        end
        if n.streak>=5 and not n.warned then
            n.warned=true
            log("Navigation | WARNING • 5 consecutive failures; check Roblox menu and input")
            if type(game.GetService)=="function" then
                pcall(function() game:GetService("StarterGui"):SetCore("SendNotification",
                    {Title="APL Navigation",Text="Repeated navigation failures. Check the game menu.",Duration=8}) end)
            end
        end
    end
    function n.cleanBag(now)
        local c=n.bagCleanup
        if not c then return end
        if not isVisible(c.panel) then n.bagCleanup=nil;return end
        if now-c.started>=8 or c.tries>=2 and now>=c.nextAt then
            n.bagCleanup=nil
            log("Navigation | BAG close unconfirmed • check game menu")
            return
        end
        if now<c.nextAt or inputBusy(true) then return end
        c.nextAt=now+2;c.tries=c.tries+1
        ui.pressBagClose(c.panel)
    end
    function n.reconcile(now,request,food,paused)
        if paused then
            n.wasPaused=true
            if n.token and n.token==request and (request.auto or request.guild or request.main) then
                if request.mode==ui.modes[4] then
                    ui.rush.retry=now+300;ui.rush.phase=0;ui.rush.cleanup=nil
                end
                if request.guild then ui.guild.due=now+60 end
                ui.request=nil
                ui.mainPending=ui.mainMode==1 or ui.mainMode==2
                if ui.mainMode==3 then ui.solo.pending=true;ui.solo.after=0 end
            elseif n.token and n.token==n.inventory then
                n.inventory.cancel="Manual mode"
            elseif n.token and n.token==food.navAttempt and not food.pending then
                food.navAttempt=nil;food.opened=nil;food.step=nil;food.since=nil
                food.nextAt=now+60
            end
            if n.token then n.release(n.token) end
            return
        end
        if n.wasPaused then
            n.wasPaused=nil
            -- A deliberate manual handoff permits an immediate main-mode recheck.
            n.retry.Raid=nil
            n.retry.Main=nil
            n.resumeMain=ui.mainMode~=0 and ui.mainMode~=nil or nil
            if n.resumeMain then
                ui.mainPending=ui.mainMode==1 or ui.mainMode==2
                ui.mainAfter=now
                if ui.mainMode==3 then ui.solo.pending=true;ui.solo.after=0 end
                log("Navigation | Manual released • checking main mode first")
            end
        end
        if ui.mainMode==0 then n.resumeMain=nil end
        if n.token and n.token~=request and n.token~=food.navAttempt and n.token~=n.inventory then n.release(n.token) end
        if n.token and now-(n.started or now)>100 then
            local token,name=n.token,n.owner
            n.failed(name,token,"lease expired",now)
            if request==token then ui.request=nil end
            if food.navAttempt==token then food.navAttempt=nil;food.opened=nil;food.step=nil;food.since=nil end
        end
        if n.streak==0 then n.warned=nil end
    end
end

-- Charge the confirmation timeout only for foreground ticks. Never resend
-- an unconfirmed request when the client resumes after a long frame.
local function expired()
    local now = os.clock()
    local last = launch.checkedAt or launch.sentAt
    launch.checkedAt = now
    if backgroundAuto() and inBackground() then
        launch.sentAt = launch.sentAt + (now - last)
    elseif backgroundAuto() and now - last > 2 then
        launch.sentAt = launch.sentAt + (now - last) - 2
    end
    return now - launch.sentAt > 12
end

local function textOf(button)
    local value = visibleText(at(button, "Label")) or visibleText(button) or ""
    return value:upper():gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function bannerLabel(label)
    if label == "STANDARD" or label == "มาตรฐาน" then return "Standard" end
    if label=="สุนัขล่าเนื้อของราชินี" or label=="QUEEN'S HOUNDS" or label=="THE QUEEN'S HOUNDS" or label == "LIMITED" or label:match("^LIMITED%s*:") or label:match("^จำกัด%s*:") or label == "จำกัด" then
        return "Limited"
    end
end

local function autoState(control)
    local label = textOf(control)
    local value = label:gsub("%s+", "")
    if value == "อัตโนมัติ:เลือกการอัญเชิญ" then return "AUTO: PICK A SUMMON" end
    if value == "อัตโนมัติ:ปิด" or value == "อัญเชิญอัตโนมัติ:ปิด" then return "AUTO SUMMON: OFF" end
    return label
end

local function running(hud)
    -- Short labels are specific to the summon panel. Ignore other auto modes.
    local label = textOf(at(hud, "Roll", "panel", "AutoSummon"))
    if label == "STOP AUTO" or label:match("^STOP AUTO %(%d+%)$")
        or label:match("^หยุดอัตโนมัติ") or label:match("^หยุดการอัญเชิญอัตโนมัติ") then
        return true
    end
    for _, item in ipairs(hud:GetDescendants()) do
        if (item:IsA("TextLabel") or item:IsA("TextButton"))
            and textOf(item):match("^STOP AUTO SUMMON") then
            return true
        end
    end
end

local function readPity(roll, name)
    local label = visibleText(at(roll, pages[name or banner], "Pity", "bar", "Label"))
    if not label then return end
    local value, cap = label:match("^%s*([%d,]+)%s*/%s*([%d,]+)%s*$")
    local n, limit = numberFrom(value), numberFrom(cap)
    if n and limit and n <= limit and limit > 0 then return n, limit end
end

local function nextButton(hud)
    local roll, summon, pull, auto = summonButtons(hud)
    if not roll or not isVisible(roll) then
        local opener, reason = findOpener(hud, summon)
        if opener then return "open", opener, "Opening Summon" end
        return nil, nil, reason
    end

    local target = at(roll, pages[banner])
    local other = at(roll, banner == "Limited" and "FeaturedPage" or "LimitedPage")
    if target and isVisible(target) and other and isVisible(other) then
        return nil, nil, "Waiting for banner transition"
    end
    if not target or not isVisible(target) then
        local tabs = at(roll, "Frame")
        if tabs then
            for _, tab in ipairs(tabs:GetChildren()) do
                if tab:IsA("GuiButton") and isVisible(tab) and bannerLabel(textOf(tab)) == banner then
                    return "banner", tab, "Selecting " .. banner
                end
            end
        end
        return nil, nil, "Waiting for " .. banner .. " " .. batch
    end

    -- Never substitute a paid, free or other-banner button at the same coordinates.
    if not pull or not isVisible(pull) then
        return nil, nil, "Waiting for " .. banner .. " " .. batch
    end
    local price, balance = blueGemQuote(hud, pull)
    if not price or not balance then
        return nil, nil, "Waiting for blue gem balance and " .. batch .. " price"
    end
    if balance < price then
        return nil, nil, string.format("Waiting for %d blue gems", price), price
    end
    local mode = autoState(auto)
    -- Keep both banners under the same worker across the guarantee.
    local pity, limit = readPity(roll)
    if pity and pity == limit then return nil, nil, "Waiting for Pity reset" end
    if price==0 then
        if mode~="AUTO SUMMON: OFF" then return nil,nil,"Turn off in-game Auto before FREE x10" end
        return "pull",pull,"Standard x10 / FREE"
    end
    if pity and mode == "AUTO SUMMON: OFF" then
        return "pull", pull, string.format("%s %s / %d blue gems", banner, batch, price)
    end
    if mode == "AUTO SUMMON: OFF" then
        return "arm", auto, "Enabling Auto Summon"
    end
    if mode == "AUTO: PICK A SUMMON" then
        return "pull", pull, string.format(banner .. " " .. batch .. "  /  %d blue gems", price)
    end
    return nil, nil, "Waiting for the Auto Summon state"
end

-- AbsolutePosition and the PlayerGui hit test use inset-relative coordinates.
local function overButton(button, x, y)
    for _, object in ipairs(playerGui:GetGuiObjectsAtPosition(x, y)) do
        -- Activated targets the game button directly. Only skip this hub's own
        -- overlay, never another ScreenGui with a similar name or a game modal.
        if not object:IsDescendantOf(gui) then
            if object == button then return true end
            if object:IsA("GuiButton") or object:IsA("TextBox") then return false, object end
            -- Labels drawn over a button do not receive input when inactive.
            -- Keep unrelated active controls and opaque panels in the hit test.
            local decoration=(object:IsA("TextLabel") or object:IsA("ImageLabel")) and not object.Active
            local related=object:IsDescendantOf(button) or button:IsDescendantOf(object)
            if not decoration and not related and
                (object.Active or object.BackgroundTransparency < 1) then
                return false, object
            end
        end
    end
    return false
end

-- The offline-reward panel can be added after HUD startup. Match the visible
-- title, idle reward copy and a unique Collect control in the same dialog.
local welcome = {untilTime = os.clock() + 90, nextScan = 0}
local function rewardText(node)
    local text = visibleText(node)
    if not text then return "" end
    return text:upper():gsub("%s+", " "):match("^%s*(.-)%s*$")
end

local function welcomeButton(root, hud)
    local title
    for _, node in ipairs(root:GetDescendants()) do
        if node:IsA("TextLabel") or node:IsA("TextButton") then
            local label = rewardText(node)
            if label:match("^WELCOME BACK[!]*$") or label:match("^ยินดีต้อนรับกลับมา[!]*$") then
                title = node
                break
            end
        end
    end
    if not title then return end
    local group = title.Parent
    while group and group ~= root and group ~= hud do
        local found, idle, ambiguous
        for _, item in ipairs(group:GetDescendants()) do
            local label = rewardText(item)
            if label:find("WHILE YOU WERE AWAY", 1, true) or label:find("KEPT FIGHTING", 1, true)
                or label:match("^IDLE%s*:") or label:find("ออฟไลน์", 1, true) then
                idle = true
            end
            if label == "COLLECT" or label == "รับ" or label == "รับรางวัล" then
                local owner = item
                while owner and owner ~= group and not owner:IsA("GuiButton") do
                    owner = owner.Parent
                end
                if owner and owner ~= group then
                    if found and found ~= owner then ambiguous = true end
                    found = owner
                end
            end
        end
        if idle and found then
            if ambiguous then return title, nil end
            return title, found
        end
        group = group.Parent
    end
    return title, nil
end

local function collectWelcome(hud)
    local now = os.clock()
    if welcome.done then return false end
    if not welcome.title and now > welcome.untilTime then return false end
    if not welcome.title and now < welcome.nextScan and not (launch and launch.candidate) then return false end
    local root = at(playerGui, "RollBrawl")
    if not root then return false end
    welcome.nextScan = now + 0.5
    local title, button = welcomeButton(root, hud)
    if not title then
        if welcome.title then
            welcome.done = true
            status("Welcome Back closed")
            if launch then launch.sentAt, launch.checkedAt = now, nil end
            return true
        end
        return false
    end
    if not welcome.title then log("Welcome Back detected") end
    welcome.title = title
    if launch then launch.candidate = nil end
    local attempted = gui:GetAttribute("WelcomeAttempted")
    if attempted then
        if attempted == "failed" then
            status("Collect unavailable. Use the green Collect button.")
        elseif type(attempted) == "number" and now - attempted >= 10 then
            status("Still open. Use the green Collect button.")
        else
            status("Collect attempted. Waiting for Welcome Back to close.")
        end
        return true
    end
    if not button or not button.Active or not button.Interactable
        or button.AbsoluteSize.X < 8 or button.AbsoluteSize.Y < 8
        or type(focused) ~= "function" or inputBusy() then
        welcome.button = nil
        status("Waiting for Welcome Back / Collect")
        return true
    end
    local x, y = buttonCenter(button)
    if not overButton(button, x, y) then
        welcome.button = nil
        status("Collect is covered")
        return true
    end
    if welcome.button ~= button or welcome.x ~= x or welcome.y ~= y then
        welcome.button, welcome.x, welcome.y = button, x, y
        return true
    end
    if not gui.Parent then return true end
    gui:SetAttribute("WelcomeAttempted", now)
    local ok = pcall(firesignal, button.Activated, nil, 1)
    if ok then
        status("Collect attempted. Waiting for Welcome Back to close.")
    else
        gui:SetAttribute("WelcomeAttempted", "failed")
        status("Collect unavailable. Use the green Collect button.")
    end
    return true
end

-- Read only rendered controls. A scan never changes the purchase target.
local function scanButtons(hud)
    local roll = at(hud, "Roll", "panel")
    local open = roll and isVisible(roll)
    local root = open and roll or hud
    if not root then log("SCAN | HUD unavailable") return end
    local function path(item)
        local parts = {}
        while item and item ~= hud and item ~= playerGui do
            table.insert(parts, 1, item.Name)
            item = item.Parent
        end
        return table.concat(parts, ".")
    end
    local count, matches = 0, 0
    local function inspect(button)
        local captions, seen = {}, {}
        local function collect(node)
            local label = visibleText(node)
            if not label then return end
            label = label:upper():gsub("%s+", " "):match("^%s*(.-)%s*$")
            if label ~= "" and not seen[label] then
                seen[label] = true
                table.insert(captions, label)
            end
        end
        collect(button)
        for _, node in ipairs(button:GetDescendants()) do
            if node:IsA("TextLabel") then
                local owner = node.Parent
                while owner and owner ~= button and not owner:IsA("GuiButton") do owner = owner.Parent end
                if owner == button then collect(node) end
            end
        end
        local caption = table.concat(captions, " "):sub(1, 80)
        local name = path(button)
        local upper = name:upper()
        local paid = upper:find("PAID", 1, true) or caption:find("PAID", 1, true)
        if paid then return end
        local selected = button.Name == "Pull" .. quantity or caption:match("^X" .. quantity .. "%f[%D]")
        if not open and not (seen.SUMMON or button.Name == "Summon") then return end
        if open and not (selected or bannerLabel(caption) or upper:find("AUTOSUMMON",1,true)
            or caption:find("AUTO SUMMON",1,true) or caption:find("PICK A SUMMON",1,true)) then return end
        count = count + 1
        if selected then matches = matches + 1 end
        local x,y = buttonCenter(button)
        local state = "disabled"
        if button.Active and button.Interactable and button.AbsoluteSize.X >= 8 and button.AbsoluteSize.Y >= 8 then
            local hit, blocker = overButton(button,x,y)
            state = hit and "clear" or (blocker and "blocked by " .. blocker.Name or "no hit")
        end
        log("SCAN | " .. name)
        log(string.format("%s | %s | %d,%d | %s", button.ClassName, state, x, y, caption))
    end
    for _, button in ipairs(root:GetDescendants()) do
        if button:IsA("GuiButton") and isVisible(button) then inspect(button) end
    end
    log(open and string.format("SCAN | %d controls | %d " .. batch .. " candidates", count, matches)
        or string.format("SCAN | %d openers | Summon closed", count))
end

local function safeScan(hud)
    local ok, err = pcall(scanButtons, hud)
    if not ok then
        log("SCAN | Could not read controls")
        warn("[Summon scan] " .. tostring(err))
    end
end
scan.Activated:Connect(function()
    offset = 0
    safeScan(at(playerGui, "RollBrawl", "HUD"))
    renderLog()
end)

local function rememberStart(value)
    if (player.UserId or 0) <= 0 then return end
    restart = value and "1" or "0"
    savePreferences()
    log("Auto resume | " .. (value and "ON" or "OFF") .. " / " .. (verified and "FILE VERIFIED" or "SESSION ONLY"))
end

local function finishLaunch(message)
    status(message)
    launch = nil
    action.Text = "START AUTO " .. batch
end

local function showActive()
    gui:SetAttribute("SummonStep", "active")
    finishLaunch("Use STOP AUTO in game to stop.")
    action.Text = "AUTO RUNNING"
    action.Interactable = false
    log("Auto Summon confirmed by game")
    lastActive = os.clock()
    nextStatusCheck = lastActive + 1
end

local observedMode
local function observePanel(hud, panel)
    local label = textOf(at(panel, "AutoSummon"))
    if label ~= "" and label ~= observedMode then
        log("Game | " .. label)
        observedMode = label
    end
end

-- Close only a unique, visible dismissal control inside the Summon dialog.
local function closeRoll(hud)
    local panel = at(hud, "Roll", "panel")
    if not panel or not isVisible(panel) then return true end
    if inputBusy() or running(hud) or readResults(hud, true) then return false end
    local close
    for _, b in ipairs(panel:GetDescendants()) do
        if b:IsA("GuiButton") and isVisible(b) and b.Active and b.Interactable then
            local name = b.Name:lower():gsub("[_%- ]","")
            local caption = textOf(b)
            if name == "close" or name == "closebutton" or name == "closebtn"
                or name == "btnclose" or name == "x" or caption == "X" or caption == "×" then
                if close then return false end
                close = b
            end
        end
    end
    if not close or close.AbsoluteSize.X < 8 or close.AbsoluteSize.Y < 8
        or not overButton(close, buttonCenter(close)) then return false end
    local ok = pcall(firesignal, close.Activated, nil, 1)
    log(ok and "Summon close requested" or "Close unavailable")
    return true
end

local function beginCooldown(hud, price)
    cooldown = os.time() + 3600
    launch = {closeUntil = os.clock() + 8}
    gui:SetAttribute("SummonStep", nil)
    action.Interactable, action.Text = true, "CANCEL COOLDOWN"
    savePreferences()
    log("Low gems / need " .. price .. " / cooldown 1 hour")
end

local function checkFunds(hud)
    local panel, _, pull = summonButtons(hud)
    if not panel or not pull or not isVisible(pull) then return end
    local price, balance = blueGemQuote(hud, pull)
    if price and balance and balance < price then return price end
end

local function checkActive(hud)
    local now = os.clock()
    if not hud or now < nextStatusCheck then return end
    nextStatusCheck = now + 1
    if running(hud) then
        if action.Text == "CHECKING GAME" then showActive() end
        lastActive = now
        return
    end
    local off = autoState(at(hud, "Roll", "panel", "AutoSummon")) == "AUTO SUMMON: OFF"
    local need = off and restart == "1" and checkFunds(hud)
    if need then beginCooldown(hud, need); return end
    if off or now - lastActive >= 5 then
        if off then
            gui:SetAttribute("SummonStep", "stopped")
            rememberStart(false)
        end
        action.Interactable = true
        action.BackgroundColor3 = readyColor
        finishLaunch(off and "Auto Summon is off" or "Auto Summon indicator no longer visible")
    end
end

local function setStep(step)
    gui:SetAttribute("SummonStep", step)
    launch.sentAt = os.clock()
    launch.checkedAt = nil
    launch.candidate = nil
end

local function logQuote(hud, stage)
    local roll, _, pull = summonButtons(hud)
    local _, balance = blueGemQuote(hud, pull)
    local pity = visibleText(at(roll, pages[banner], "Pity", "bar", "Label"))
    log(stage .. " | gems " .. tostring(balance or "?") .. " | pity " .. (pity or "?"))
    return balance
end

local function updateMeter(roll)
    local value, cap = readPity(roll,banner)
    local text = value and ("Pity  " .. value .. " / " .. cap) or "Pity  -- / --"
    if pityMeter.Text ~= text then
        pityMeter.Text = text
        place(ui.fill,0,0,value and cap and cap>0 and math.floor(328*math.min(1,value/cap)) or 0,6)
    end
end

local function roundConfirmed(roll, hud, balance)
    if not launch.price then return end -- previous Loader has no trusted baseline
    local current, cap = readPity(roll)
    local previous = launch.pity
    local expected = previous and previous + quantity
    local guarantee = expected and expected >= launch.cap
    if readResults(hud) then
        launch.sawResults = true
        if not guarantee then return "results" end
    end
    if not current or not previous or cap ~= launch.cap then return end
    -- The UI can show 5000/5000 for a frame. Do not buy again at the cap.
    if current == cap then
        if guarantee then launch.sawCap = true end
        return
    end
    if current < previous then
        local spent = balance and launch.before and balance < launch.before
        local wrapped = guarantee and current == expected - cap
        if wrapped or launch.sawResults or (current < quantity and (spent or launch.sawCap)) then
            return "Pity reset " .. previous .. " -> " .. current
        end
    elseif current == expected then
        return "Pity " .. previous .. " -> " .. current
    end
end

-- Dismiss a complete result for the pending pull once, including early rare pulls.
local function dismissResults(hud)
    if launch.dismissed or inputBusy() then return end
    local grid = readResults(hud)
    local close = grid and grid.Parent
    if not close or not close:IsA("GuiButton") or not close.Active or not close.Interactable
        or not close.AbsoluteSize or close.AbsoluteSize.X < 8 or close.AbsoluteSize.Y < 8
        or not overButton(close, buttonCenter(close)) then return end
    local ok = pcall(firesignal, close.Activated, nil, 1)
    launch.dismissed = ok
    log(ok and "Closing summon results" or "Close summon results manually")
end

local function launchTick(hud)
    if not hud then
        status("Waiting for the game HUD")
        return
    end
    if running(hud) then
        if gui:GetAttribute("SummonStep") == "pull" then logQuote(hud, "Auto") end
        showActive()
        return
    end
    local sent = gui:GetAttribute("SummonStep")
    if launch.nextAt then
        if os.clock() < launch.nextAt then return end
        if readResults(hud, true) then
            dismissResults(hud)
            status("Waiting for results to close")
            launch.candidate = nil
            return
        end
        local roll, _, pull = summonButtons(hud)
        if not pull or not isVisible(pull) then
            status("Waiting for " .. banner .. " " .. batch)
            launch.candidate = nil
            return
        end
        local price = blueGemQuote(hud, pull)
        if price and price * launch.lastSize ~= launch.price * quantity then
            gui:SetAttribute("SummonStep", "stopped")
            rememberStart(false)
            finishLaunch("Price changed. Repeat stopped.")
            return
        end
        if sent == "pull" then sent = nil end
    elseif sent == "pull" then
        local roll, _, pull, auto = summonButtons(hud)
        local _, balance = blueGemQuote(hud, pull)
        local guarantee = launch.pity and launch.pity + quantity >= launch.cap
        local evidence = roundConfirmed(roll, hud, balance)
        if launch.sawResults then dismissResults(hud) end
        if evidence then
            if launch.price==0 then
                gui:SetAttribute("SummonStep","stopped")
                rememberStart(false)
                finishLaunch("FREE x10 confirmed • stopped before paid pulls")
                return
            end
            local completed = (launch.completed or 0) + 1
            logQuote(hud, "Confirmed")
            status("Round " .. completed .. " " .. batch .. " | " .. evidence)
            launch = {
                backgroundLogged = launch.backgroundLogged, completed = completed,
                price = launch.price, lastSize = quantity, nextAt = os.clock() + 1.5,
                guarantee = guarantee, dismissed = launch.dismissed,
            }
            -- Keep "pull" on the GUI until a new round starts. Reloads must
            -- never replay the previous action without its confirmation.
            return
        elseif not launch.changed and launch.before and balance and balance < launch.before then
            launch.changed = true
            logQuote(hud, "Change")
            status("Gems decreased. No results seen yet.")
        end
        if launch.sawCap or (guarantee and (launch.changed or launch.sawResults)) then
            status("Waiting for Pity reset")
            return
        end
        if expired() then
            logQuote(hud, "12s")
            log("Auto label: " .. (textOf(auto) ~= "" and textOf(auto) or "hidden"))
            if launch.changed then
                finishLaunch("Gems decreased. " .. batch .. " unconfirmed.")
            elseif launch.before and balance == launch.before then
                finishLaunch("Gems unchanged. " .. batch .. " unconfirmed.")
            else
                finishLaunch("Previous " .. batch .. " unconfirmed. No retry.")
            end
        end
        return
    end
    if inputBusy() then
        status("Waiting for game focus and a free pointer")
        launch.candidate = nil
        return
    end

    local step, button, message, need = nextButton(hud)
    if need then
        launch.candidate = nil
        if launch.lowPrice ~= need then
            launch.lowPrice, launch.lowSince = need, os.clock()
        elseif os.clock() - launch.lowSince >= 1 then
            beginCooldown(hud, need)
            return
        end
    else
        launch.lowPrice = nil
    end
    if not step then
        status(message)
        launch.candidate = nil
        return
    end
    if sent and steps[step] <= steps[sent] then
        status("Waiting for the game to confirm: " .. sent)
        if expired() then
            gui:SetAttribute("SummonStep", nil)
            finishLaunch("Game did not confirm step: " .. sent)
        end
        return
    end
    if not button:IsA("GuiButton") then
        finishLaunch("Expected a button at " .. button.Name)
        return
    end
    if not isVisible(button) or not button.Active or not button.Interactable or button.AbsoluteSize.X < 8 or button.AbsoluteSize.Y < 8 then
        status("Waiting for " .. button.Name .. " to be enabled")
        launch.candidate = nil
        return
    end

    local x, y = buttonCenter(button)
    if not overButton(button, x, y) then
        status("Waiting for an unobstructed " .. button.Name)
        launch.candidate = nil
        return
    end
    status(message)
    -- Let the panel finish animating before activating its visible control.
    if launch.candidate ~= button or launch.x ~= x or launch.y ~= y or launch.quote ~= message then
        launch.stableSince = os.clock()
        launch.candidate, launch.x, launch.y, launch.quote = button, x, y, message
        return
    end
    -- The selected menu may still be transitioning after the label changes.
    if step == "pull" then
        if os.clock() - launch.stableSince < 0.55 then return end
        if readResults(hud, true) then
            finishLaunch("Previous results still open. No " .. batch .. " requested.")
            return
        end
        launch.price = blueGemQuote(hud, button)
        if launch.price==0 then rememberStart(false) end
        launch.pity, launch.cap = readPity(at(hud, "Roll", "panel"))
        launch.before = logQuote(hud, "Before")
        launch.nextAt = nil
        launch.dismissed, launch.guarantee = nil, nil
    end
    if not gui.Parent or inputBusy() then return end
    if inBackground() and not launch.backgroundLogged then
        log("Background Auto | " .. step)
        launch.backgroundLogged = true
    end
    setStep(step)
    if step == "pull" then action.Text = "STOP REPEAT" end
    -- One visible button event per step. A timeout never triggers a second purchase.
    local ok, err = pcall(firesignal, button.Activated, nil, 1)
    if ok and step == "pull" then
        status("Pull" .. quantity .. " Activated attempted. Checking game.")
    end
    if not ok then
        warn("[Summon] " .. tostring(err))
        finishLaunch("Activation failed on " .. button.Name)
    end
end

local function startLaunch(resume)
    if type(focused) ~= "function" then
        finishLaunch("Window focus check unavailable")
        return
    end
    if type(firesignal) ~= "function" then
        finishLaunch("Button activation unavailable")
        return
    end
    if not resume then
        banner, quantity, batch = sourceBanner, sourceSize, "x" .. sourceSize
        layout()
    end
    launch = {}
    setStep(resume)
    if resume == "pull" then
        action.Text = "CHECKING GAME"
        status("Checking previous " .. batch)
    else
        action.Text = "CANCEL START"
        status("Waiting for Summon")
    end
end

local function selectSummon(name, size)
    local hud = at(playerGui, "RollBrawl", "HUD")
    if launch or not action.Interactable or (hud and running(hud)) then
        log("Stop Auto before changing banner or size")
        return
    end
    sourceBanner, sourceSize = name, size
    banner, quantity, batch = name, size, "x" .. size
    layout()
    savePreferences()
    action.Text = "START AUTO " .. batch
    status(banner .. " " .. batch .. " selected / blue gems")
end
for name, control in pairs(banners) do
    control.Activated:Connect(function() selectSummon(name, sourceSize) end)
end
for size, choice in pairs(choices) do
    choice.Activated:Connect(function() selectSummon(sourceBanner, size) end)
end

action.Activated:Connect(function()
    if not action.Interactable then return end
    if not launch then
        startLaunch(nil)
        if launch then rememberStart(true) end
    elseif cooldown > 0 then
        cooldown = 0
        restore.Text = "APL  +"
        if not ui.manual.shown then ui.manual.small.Text="AUTO MODE" end
        gui:SetAttribute("SummonStep", "stopped")
        rememberStart(false)
        finishLaunch("Cooldown cancelled. Auto off.")
    elseif action.Text == "STOP REPEAT" then
        gui:SetAttribute("SummonStep", "stopped")
        rememberStart(false)
        finishLaunch("Repeat stopped. Check native Auto in game.")
    elseif gui:GetAttribute("SummonStep") ~= "pull" then
        gui:SetAttribute("SummonStep", "cancelled")
        rememberStart(false)
        finishLaunch("Launch cancelled. Check Auto in game.")
    end
end)

-- UI navigation never sends game input or changes the summon state.
local function refreshPlay()
    if compact or page ~= "Play" then return end
    local hud = at(playerGui, "RollBrawl", "HUD")
    local function field(...)
        local text = visibleText(at(hud, ...))
        return text and text ~= "" and text or "--"
    end
    stage.Text = field("panel", "Label")
    level.Text = "LV " .. field("PlayerLevel", "LevelNum") .. "   /   " .. field("PlayerLevel", "bar", "Label")
    battle.Text = "MODE  " .. field("AutoMode", "Label") .. "   /   SPEED  " .. field("Speed", "Label")
    local raidState = field("RaidAutoFight", "Label")
    raid.Text = raidState == "--" and "AUTO RAID  --" or raidState
end
local function navigate(target, minimized, keepLog)
    if not keepLog then logOpen=false; ui.solo.show=false end
    page, compact = target, minimized
    layout()
    savePreferences()
    refreshPlay()
    if panel.Visible then renderLog() end
end
ui.crest.tab.Activated:Connect(function() navigate("Crests",false) end)
ui.guild.tab.Activated:Connect(function() navigate("Guild",false) end)
ui.event.tab.Activated:Connect(function() navigate("Events",false) end)
rewards.tab.Activated:Connect(function() navigate("Rewards",false) end)
ui.home.Activated:Connect(function() navigate("Overview",false) end)
ui.settings.Activated:Connect(function() navigate("Settings",false) end)
summonTab.Activated:Connect(function() navigate("Summon", false) end)
food.tab.Activated:Connect(function() navigate("Food", false) end)
playTab.Activated:Connect(function() navigate("Play", false) end)
minimize.Activated:Connect(function() navigate(page, true, true) end)
restore.Activated:Connect(function() navigate(page, false, true) end)

gui:SetAttribute("StartupReady", true)
gui:SetAttribute("APLVersion","7.9.83")
if previous then previous:Destroy() end
gui.Parent = playerGui
do
    local m=ui.manual
    local duration,idle=300,3
    local function display(paused,now)
        if paused then
            local seconds=math.max(0,math.ceil((m.closeAt or m.untilAt)-now))
            local clock=string.format("%02d:%02d",math.floor(seconds/60),seconds%60)
            local status=m.bag and (m.bag.failed and "Close BAG or retry" or "Closing BAG...") or m.closing and "Closing menu..." or m.window and ("Waiting for menu "..clock)
                or m.explicit and clock or ("Resuming in "..math.max(0,math.ceil(m.untilAt-now)).."s")
            local caption="MANUAL MODE\n"..status
            if m.status.Text~=caption then m.status.Text,m.small.Text=caption,caption end
            if not m.shown and not m.held then log("Manual | Automation paused") end
        else
            m.status.Text,m.small.Text="","AUTO MODE"
        end
        if m.shown==paused then return end
        if paused and rewards.run then rewards.run.interrupted=true end
        m.shown=paused
        m.status.Visible=paused
        m.small.Interactable=paused
        m.small.BackgroundColor3=paused and rgb(255,201,90) or styles[styleIndex][4]
        m.small.TextColor3=paused and rgb(38,26,6) or styles[styleIndex][6]
        ui.brand.Visible=not paused
        ui.gems.Visible=not paused
    end
    function m.release()
        if m.shown then log("Manual | Automation resumed") end
        m.bag=nil
        m.untilAt,m.poll,m.held,m.window=nil,nil,nil,nil
        m.closeAt,m.closing,m.retryAt,m.explicit=nil,nil,nil,nil
        ui.manualUntil=0
        display(false)
    end
    local function toggle()
        if m.untilAt then
            if m.startBagClose(os.clock()) then return end
            return m.release()
        end
        local now=os.clock()
        m.untilAt,m.closeAt,m.explicit,m.poll=now+duration,now+duration,true,0
        m.paused(now)
    end
    local function extend()
        if not m.shown or m.closing then return end
        local now=os.clock()
        local deadline=(m.window or m.explicit) and m.closeAt or m.untilAt
        if now>=deadline then return end
        m.closeAt=deadline+duration
        m.untilAt,m.explicit=m.closeAt,true
        display(true,now)
    end
    m.resume.Activated:Connect(toggle)
    m.toggle.Activated:Connect(toggle)
    m.status.Activated:Connect(extend)
    m.small.Activated:Connect(extend)
    local function target(key)
        local pos=key.Position
        if not pos then return end
        for _,v in ipairs(playerGui:GetGuiObjectsAtPosition(pos.X,pos.Y)) do
            if v:IsDescendantOf(gui) then return "hub" end
            if v:IsA("GuiButton") or v:IsA("TextBox") or v.Active then return "game" end
        end
    end
    function m.begin(key)
        local t=key.UserInputType
        if not t or not gui.Parent or key.KeyCode==Enum.KeyCode.LeftAlt then return end
        local pointer=t==Enum.UserInputType.MouseButton1 or t==Enum.UserInputType.Touch
        if not pointer and t~=Enum.UserInputType.Keyboard and key.KeyCode~=Enum.KeyCode.ButtonA then return end
        if pointer and target(key)=="hub" then return end
        local now=os.clock()
        ui.manualUntil=now+idle
        if input:GetFocusedTextBox() and input:GetFocusedTextBox():IsDescendantOf(gui) then return end
        -- A requested Pixelmas handoff explicitly waits for the user's click.
        if ui.request and ui.request.event and ui.request.handUntil then return end
        if not m.explicit then m.untilAt=now+(pointer and idle or 2) end
        m.poll=0
    end
    local function modal(screen,closeOnly)
        if not screen then return end
        local fallback
        for _,v in ipairs(screen:GetDescendants()) do
            if v:IsA("GuiButton") then
                local n=v.Name:lower():gsub("[_%- ]","")
                local close=n=="x" or n=="xbutton" or n=="btnclose" or n=="exit" or n:match("^close") or n:match("close$")
                if not close then
                    local t=v:IsA("TextButton") and v.Text or visibleText(at(v,"Label"))
                    close=t=="X" or t=="×" or t=="✕" or t=="CLOSE" or t=="ปิด"
                end
                if close and v.Parent and v.Parent.Name~="HUD" and isVisible(v) then
                    if not closeOnly then return v end
                    -- Never use a confirmation, exit-battle or close-party action as a menu X.
                    local label=(visibleText(v) or ""):upper()
                    if label=="" then label=(visibleText(at(v,"Label")) or ""):upper() end
                    local x=label=="X" or label=="×" or label=="✕" or label=="CLOSE" or label=="ปิด"
                    local icon=label=="" and (n=="close" or n=="btnclose" or n=="closebtn" or n=="closebutton"
                        or n=="x" or n=="xbutton" or n=="closewindow" or n=="closemenu" or n=="windowclose")
                    if (x or icon) and v.Active and v.Interactable and v.AbsoluteSize.X>=8 and v.AbsoluteSize.Y>=8
                        and overButton(v,buttonCenter(v)) then return v end
                end
            elseif not fallback and (v:IsA("Frame") or v:IsA("CanvasGroup")) then
                local n=v.Name:lower()
                if (n:match("window$") or n:match("modal$") or (n=="panel" and v.Parent and v.Parent.Name=="Roll")) and isVisible(v) then
                    local size=v.AbsoluteSize
                    if size and size.X>100 and size.Y>80 then fallback=v end
                end
            end
        end
        if not closeOnly then return fallback end
    end
    function m.startBagClose(now)
        local panel=ui.visibleBag()
        if not panel then return false end
        m.bag={panel=panel,nextAt=now,deadline=now+6}
        m.window,m.closing=panel,now
        log("Manual | Closing BAG")
        display(true,now)
        return true
    end
    function m.checkBag(now)
        local state=m.bag
        if not isVisible(state.panel) then
            local replacement=ui.visibleBag()
            if replacement then state.panel=replacement
            else
                log("Manual | BAG closed")
                m.release()
                return false
            end
        end
        if state.failed then return true end
        if now>=state.deadline then
            state.failed=true
            log("Manual | BAG close unconfirmed • press RESUME to retry")
            display(true,now)
        elseif now>=state.nextAt and not inputBusy(true) then
            state.nextAt=now+1.5
            if ui.pressBagClose(state.panel) then log("Manual | BAG close requested") end
        end
        return true
    end
    local function timeout(now)
        local screen=at(playerGui,"RollBrawl")
        if not m.closing then
            m.closing=now
            log("Manual | Timer expired • closing menu")
        end
        if not modal(screen) then
            log("Manual | Menu closed")
            m.release()
            return false
        end
        if now-m.closing>=6 then
            log("Manual | WARNING • menu close unconfirmed after 6s")
            m.release()
            return false
        end
        if now>=(m.retryAt or 0) and not inputBusy(true) then
            m.retryAt=now+1.5
            local close=modal(screen,true)
            if close and type(firesignal)=="function" then
                local ok=pcall(firesignal,close.Activated,nil,1)
                if ok and not modal(screen) then
                    log("Manual | Menu closed")
                    m.release()
                    return false
                end
            end
        end
        display(true,now)
        return true
    end
    function m.paused(now)
        if not m.untilAt then return false end
        if m.bag then return m.checkBag(now) end
        if (m.window or m.explicit) and m.closeAt and now>=m.closeAt then
            if not m.closing and m.startBagClose(now) then return true end
            return timeout(now)
        end
        if m.window and isVisible(m.window) then display(true,now);return true end
        if m.window or now>=(m.poll or 0) or now>=m.untilAt then
            m.poll=now+0.45
            local previous=m.window
            m.window=modal(at(playerGui,"RollBrawl"))
            if m.window then
                if not m.held then log("Manual | Menu open • automation paused") end
                if not m.closeAt or m.closeAt<=now then m.closeAt=now+duration end
                m.held=true
            elseif previous then
                m.explicit=nil
                m.untilAt=now+idle
            end
        end
        if not m.window and now>=m.untilAt then
            if m.startBagClose(now) then return true end
            m.release();return false
        end
        display(true,now)
        return true
    end
end
local hotkey = input.InputBegan:Connect(function(key, processed)
    pcall(ui.manual.begin,key)
    if processed or key.KeyCode ~= Enum.KeyCode.LeftAlt or not gui.Parent then return end
    if input:GetFocusedTextBox() or guiService.MenuIsOpen then return end
    navigate(page, not compact, true)
end)
gui.Destroying:Connect(function() hotkey:Disconnect() end)
gui.AncestryChanged:Connect(function()
    if not gui.Parent then hotkey:Disconnect() end
end)
gui:SetAttribute("SummonStep", previousStep)
if restart then log("Auto resume | " .. (restart == "1" and "ON" or "OFF") .. " / " .. source) end
do
    local endpoint,listener
    local seen={}
    local function disconnect()
        if listener then listener:Disconnect() end
        listener,endpoint=nil,nil
        ui.alert.Text="SECRET ALERTS   OFF"
    end
    gui.Destroying:Connect(disconnect)
    ui.hook.FocusLost:Connect(function()
        local url=ui.hook.Text:match("^%s*(.-)%s*$")
        ui.hook.Text=""
        if url=="" then return end
        disconnect()
        if not url:match("^https://discord%.com/api/webhooks/%d+/[%w_%-%.]+$") then
            ui.alertStatus.Text="Invalid Discord webhook URL"
            return
        end
        endpoint=url
        ui.alertStatus.Text="URL ready / enable alerts"
    end)
    ui.alert.Activated:Connect(function()
        if listener then
            disconnect()
            ui.alertStatus.Text="Off / URL cleared"
            return
        end
        if not endpoint then ui.alertStatus.Text="Paste webhook URL first"; return end
        local post=request or http_request or settings.request
        if type(post)~="function" then ui.alertStatus.Text="HTTP request unavailable"; return end
        local function receive(message)
            if message.TextSource or not endpoint then return end
            local line=message.Text:gsub("<[^>]*>",""):gsub("%s+"," ")
            local who,item=line:match("^%s*%[SECRET%]%s*([%w_]+) just got (.+)$")
            if not who or who:lower()~=player.Name:lower() then return end
            local id=message.MessageId
            local now=os.clock()
            local key=id and id~="" and id or line
            for k,expiry in pairs(seen) do if now>=expiry then seen[k]=nil end end
            if seen[key] then return end
            seen[key]=now+(key==line and 3 or 120)
            local url=endpoint
            task.spawn(function()
                if endpoint~=url then return end
                local ok,response=pcall(function()
                    local body=game:GetService("HttpService"):JSONEncode({
                        content="Anime Pixel Legends | SECRET | "..who.." | "..item:sub(1,500),
                        allowed_mentions={parse={}}
                    })
                    return post({Url=url,Method="POST",Headers={["Content-Type"]="application/json"},Body=body})
                end)
                if endpoint~=url then return end
                local status=ok and response and tonumber(response.StatusCode)
                ui.alertStatus.Text=status and status>=200 and status<300 and "Secret alert sent" or "Delivery failed / "..tostring(status or "HTTP")
                log("Discord | "..ui.alertStatus.Text)
            end)
        end
        local ok,connection=pcall(function()
            return game:GetService("TextChatService").MessageReceived:Connect(receive)
        end)
        if not ok then ui.alertStatus.Text="Game chat unavailable"; return end
        listener=connection
        ui.alert.Text="SECRET ALERTS   ON"
        ui.alertStatus.Text="Watching your SECRET announcements"
    end)
end
local autoDefault = mode == "auto" or settings.MyRobloxHubAutoSummon == true
if restart == "1" or (restart == nil and autoDefault) then
    if cooldown > os.time() then
        launch = {}
        action.Text = "CANCEL COOLDOWN"
        log("Cooldown restored")
    elseif previousStep == "active" then
        status("Checking previous Auto state")
        action.Interactable = false
        action.Text = "CHECKING GAME"
        lastActive = os.clock()
        nextStatusCheck = lastActive
    elseif previousStep == "stopped" then
        status("Auto Summon is off")
    elseif previousStep == "cancelled" then
        status("Launch cancelled for this session")
    else
        startLaunch(previousStep)
        if launch and restart == nil and mode == "auto" and not requested and not requestedBanner then
            rememberStart(true)
        end
    end
end

-- Food reads the visible Kitchen only. A request remains pending until the
-- selected row changes, even when an animation takes several seconds.
do
    local function note(t)
        if food.state.Text ~= t then food.state.Text=t; log("Food | "..t) end
    end
    local function changed()
        if not (food.craft or food.eat) then
            food.entered,food.bagAt,food.root=nil,nil,nil
            food.due,food.eaten,food.cooked,food.maxAt,food.closing=0,0,nil,nil,nil
            ui.nav.release(food.navAttempt);food.navAttempt=nil
            food.pending,food.step,food.opened,food.since,food.reported=nil,nil,nil,nil,nil
        end
        food.nextAt,food.last,food.tries=0,nil,0
        layout()
        savePreferences()
        note((food.craft or food.eat) and ("Ready / "..dishes[food.index]) or "Kitchen idle")
    end
    local function selectDish(delta)
        if food.craft or food.eat then note("Turn off both switches to change food"); return end
        food.index=(food.index-1+delta)%#dishes+1
        food.cap.Text=tostring(food.caps[food.index])
        changed()
    end
    food.timer.FocusLost:Connect(function()
        local value=tonumber(food.timer.Text)
        if value and value%1==0 and value>=1 and value<=1440 then
            value=math.floor(value)
            if food.due>os.time() then
                food.due=food.due+60*(value-food.minutes)
            end
            food.minutes=value
            savePreferences()
        else
            note("Cooldown must be 1-1440 minutes")
        end
        food.timer.Text=tostring(food.minutes)
    end)
    food.cap.FocusLost:Connect(function()
        local n=tonumber(food.cap.Text)
        if n and n>=0 and n<=999999 and n%1==0 then
            food.caps[food.index]=math.floor(n)
            savePreferences()
        end
        food.cap.Text=tostring(food.caps[food.index])
    end)
    food.back.Activated:Connect(function() selectDish(-1) end)
    food.forward.Activated:Connect(function() selectDish(1) end)
    food.cook.Activated:Connect(function() food.craft=not food.craft; changed() end)
    food.amount.Activated:Connect(function()
        food.limit=food.limit%5+1
        layout()
        savePreferences()
    end)
    food.use.Activated:Connect(function() food.eat=not food.eat; changed() end)
    local thaiFood={
        ["รหัส"]="CODES",["โค้ด"]="CODES",["แลก"]="REDEEM",["แลกรหัส"]="REDEEM",
        ["เพิ่มเติม"]="MORE",["รางวัล"]="REWARDS",["รายวัน"]="DAILY",["ประจำวัน"]="DAILY",
        ["ภารกิจ"]="QUESTS",["เควส"]="QUESTS",["ความสำเร็จ"]="ACHIEVEMENTS",["ผลงาน"]="ACHIEVEMENTS",
        ["รับทั้งหมด"]="CLAIM ALL",["รับทั้งหมด!"]="CLAIM ALL",["รับรางวัลทั้งหมด"]="CLAIM ALL",
        ["รับรางวัลรายวัน"]="CLAIM DAILY",["รับ"]="CLAIM",["รับรางวัล"]="CLAIM",
        ["สูตรอาหาร"]="RECIPES", ["ถุงอาหาร"]="FOOD BAG", ["กระเป๋าอาหาร"]="FOOD BAG",
        ["ต้องการ"]="NEEDED", ["จำเป็น"]="NEEDED", ["ที่ต้องการ"]="NEEDED",
        ["เป็นเจ้าของ"]="OWNED", ["มีอยู่"]="OWNED", ["ที่มี"]="OWNED", ["มี"]="OWNED",
        ["ทำอาหาร"]="COOK", ["ปรุงอาหาร"]="COOK", ["ปรุง"]="COOK", ["ทำ"]="COOK",
        ["สูงสุด"]="MAX", ["มากสุด"]="MAX", ["แม็กซ์"]="MAX",
        ["กิน"]="EAT", ["ทาน"]="EAT", ["กินอาหาร"]="EAT", ["ไม่มีอาหาร"]="NO FOOD ON",
        ["ไม่มีอาหารอยู่"]="NO FOOD ON", ["ไม่มีอาหารเปิด"]="NO FOOD ON",
        ["ไทยากิ"]="TAIYAKI", ["ทายากิ"]="TAIYAKI",
    }
    local function scanText(root,nodes)
        local list={}
        for _,v in ipairs(nodes or root:GetDescendants()) do
            local t=rewardText(v)
            -- Roblox may translate the rendered caption but preserve its source.
            if t:find("[^%w%s%p]") and v.Text and v.Text:match("^[%w%s%p]+$") and v.Text:find("%a") then
                t=v.Text:upper():gsub("%s+"," "):match("^%s*(.-)%s*$")
            end
            if v:IsA("TextBox") and isVisible(v) then t=v.Text end
            if t~="" then
                t=t:gsub("ในกระเป๋า","IN BAG"):gsub("ในถุง","IN BAG"):gsub("×","X")
                list[#list+1]={v=v,t=thaiFood[t] or t}
            end
        end
        return list
    end
    local function owner(v,root)
        while v and v~=root do
            if v:IsA("GuiButton") then return v end
            v=v.Parent
        end
    end
    local function button(list,root,a,b)
        local found
        for _,r in ipairs(list) do
            if r.t==a or r.t==b then
                local obj=owner(r.v,root)
                if obj and found and obj~=found then return nil end
                found=obj or found
            end
        end
        return found
    end
    local function has(list,t)
        for _,r in ipairs(list) do if r.t==t then return true end end
    end
    local function kitchen(list,screen)
        -- BAG owns both the category strip and the recipe/inventory content.
        for _,line in ipairs(list) do
            if line.t=="KITCHEN" or line.t=="ครัว" or line.t=="ห้องครัว" then
                local p=line.v.Parent
                local fallback
                while p and p~=screen and p.Name~="HUD" do
                    local sub=scanText(p)
                    if has(sub,"FOOD BAG") and has(sub,"RECIPES") then
                        fallback=p
                        if has(sub,"BAG") or has(sub,"กระเป๋า") then return p,sub end
                    end
                    p=p.Parent
                end
                if fallback then return fallback,scanText(fallback) end
            end
        end
    end
    local function send(obj,label,kind,before)
        if not obj or not obj.Active or not obj.Interactable or not isVisible(obj)
            or obj.AbsoluteSize.X<8 or obj.AbsoluteSize.Y<8 or not overButton(obj,buttonCenter(obj)) then
            note("Waiting for "..label)
            return
        end
        if label=="Closing Kitchen" then
            return pcall(firesignal,obj.Activated,nil,1)
        end
        if food.last==obj and os.clock()-food.sent<4 then return end
        if food.last==obj and food.tries>=2 then note("Check "..label); food.nextAt=os.clock()+30; return end
        food.navAttempt=food.navAttempt or {}
        local nav=ui.nav
        if not nav.allow("Food",food.navAttempt,label,os.clock()) then return false end
        if label:find("Opening",1,true) and not nav.once(food.navAttempt,obj,label) then return false end
        food.tries=food.last==obj and food.tries+1 or 1
        food.last,food.sent=obj,os.clock()
        if kind then food.pending={kind=kind,before=before,deadline=food.sent+15} end
        local ok=pcall(firesignal,obj.Activated,nil,1)
        if not ok then nav.release(food.navAttempt);food.navAttempt=nil end
        if ok and label:find("Opening",1,true) then nav.sent(food.navAttempt,obj,label) end
        note(ok and label or ("Could not activate "..label))
        return ok
    end
do
    local nextGear, gearPending, lastGear, candidate = 0,nil,nil,nil
    local function imageKey(o,structural)
        if not (o:IsA("ImageLabel") or o:IsA("ImageButton")) or (not structural and not isVisible(o)) then return end
        if (o.ImageTransparency or 0)>=1 then return end
        local src=tostring(o.Image or "")
        local id=src:match("^rbxassetid://(%d+)") or src:match("[?&]id=(%d+)") or src:match("^(%d+)$")
        if id and id~="0" then
            local offset=o.ImageRectOffset
            return id..":"..(offset and offset.X or 0)..":"..(offset and offset.Y or 0),id
        end
    end
    local function cleanName(s)
        if type(s)~="string" then return end
        s=s:gsub("<.->",""):gsub("%s+"," "):match("^%s*(.-)%s*$")
        if #s>1 and #s<=120 and not s:match("^%d+$") then return s end
    end
    -- Only canonical equipment names are learned. Never infer identity from rolls.
    local aliases,learned={},{}
    local mapFile=key.."_gear_names_v1.json"
    local function normalizeGear(s)
        if type(s)~="string" then return "" end
        return (s:gsub("<.->",""):lower():gsub("%s*%+%d+%s*$",""):gsub("[^a-z0-9]",""))
    end
    for _,name in ipairs({
        "Arsenal Horror's Maw","Arsenal Horror Rifle","Arsenal Horror Heart",
        "Frostbite Katana","Staff of Seven Jewels","Fused Devil Scythe",
        "Frostfire Bow","Twin Devil Claws","Twin Devil Mantle","Twin Soul Pendant","Glacier Leash","High Shaman Crown"
    }) do aliases[normalizeGear(name)]=name end
    aliases.arsenalhorrormaw=aliases.arsenalhorrorsmaw
    local function canonical(s)
        local n=normalizeGear(s)
        return aliases[n] or aliases[(n:gsub("^secret",""):gsub("^mythic",""):gsub("^limited",""))]
    end
    local function merge(a,b)
        if a==false or b==false or (a and b and a~=b) then return false end
        return a or b
    end
    local function gearLabel(v)
        if not isVisible(v) then return end
        local n=merge(canonical(v:GetAttribute("GearName")),canonical(v:GetAttribute("ItemName")))
        if v.Name=="GearName" or v.Name=="EquipmentName" then
            local label=cleanName(visibleText(v))
            if label and not label:match("^%+") and not label:find("%%") and label:upper()~="GEAR" then
                n=merge(n,canonical(label) or label)
            end
        end
        n=merge(n,canonical(v.Name))
        local txt=visibleText(v)
        if txt then n=merge(n,merge(canonical(txt),canonical(v.Text))) end
        return n
    end
    -- Explicit asset mapping shared with Dashboard matchReference.
    learned["135171715005845:0:0"]="Fused Devil Scythe"
    local dirty=false
    local function learn(id,name)
        if not id or name==nil then return end
        local value=merge(learned[id],name)
        if learned[id]==value then return end
        learned[id],dirty=value,true
        log("Vault | "..(value or "Conflicting gear names").." / "..id)
    end
    pcall(function()
        local saved=game:GetService("HttpService"):JSONDecode(read(mapFile))
        for id,name in pairs(saved) do
            if type(id)=="string" and id:match("^%d+:0:0$") then
                if name==false then learned[id]=false else learned[id]=canonical(name) end
            end
        end
    end)
    local function saveNames()
        if not dirty or type(write)~="function" then return end
        local ok=pcall(function() write(mapFile,game:GetService("HttpService"):JSONEncode(learned)) end)
        if ok then dirty=false end
    end
    -- Constrain the portrait to the Equipment popup, away from raid drop tiles.
    local function inspectEquipment(screen,nodes)
        for _,title in ipairs(nodes) do
            local text=visibleText(title)
            if text and (normalizeGear(title.Text)=="equipment" or normalizeGear(text)=="equipment" or text=="อุปกรณ์") then
                local panel=title.Parent
                while panel and panel~=screen do
                    if panel:IsA("GuiObject") then
                        local p,s=panel.AbsolutePosition,panel.AbsoluteSize
                        local name,id,conflict,stats=nil,nil,false,false
                        for _,v in ipairs(panel:GetDescendants()) do
                            if v:IsA("GuiObject") and isVisible(v) and s.X>0 and s.Y>0 then
                                local pos,size=v.AbsolutePosition,v.AbsoluteSize
                                local x,y=(pos.X-p.X)/s.X,(pos.Y-p.Y)/s.Y
                                local t=visibleText(v)
                                if t and y>0.23 and (normalizeGear(v.Text):match("^stats") or normalizeGear(v.Text):match("^passive") or t:find("สถิติ",1,true)) then stats=true end
                                if y>=0 and y<0.32 and x>=0.18 and t then name=merge(name,gearLabel(v)) end
                                if x>=0 and x<0.22 and y>=0.04 and y<0.29 and size.X/s.X>=0.10 and size.X/s.X<=0.23 and math.abs(size.X-size.Y)<size.X*0.2 then
                                    local k=imageKey(v)
                                    local tag=v.Name:lower()
                                    if k and k:match(":0:0$") and v.ImageRectSize.X==0 and v.ImageRectSize.Y==0 and not tag:find("frame") and not tag:find("border") and not tag:find("glow") and not tag:find("background") then
                                        if id and id~=k then conflict=true end
                                        id=k
                                    end
                                end
                            end
                        end
                        if stats then
                            if name and id and not conflict then learn(id,name) end
                            return
                        end
                    end
                    panel=panel.Parent
                end
            end
        end
    end
    -- Only numbered equipment evidence. SlotIndex on a bag tile is inventory order.
    local function gearNumber(v,inCard)
        local value
        local function take(raw)
            if raw==nil then return end
            local n=tonumber(raw)
            if not n or n%1~=0 or n<1 or n>2 or (value~=nil and value~=n) then value=false
            else value=n end
        end
        take(v:GetAttribute("GearSlot"))
        take(v:GetAttribute("EquipmentSlot"))
        take(v:GetAttribute("EquippedGearSlot"))
        if inCard then
            local k=v.Name:lower():gsub("[ _%-]","")
            take(k:match("^gearslot(%d+)$") or k:match("^gear(%d+)$") or k:match("^equipmentslot(%d+)$"))
            local parent=v.Parent and v.Parent.Name:lower():gsub("[ _%-]","")
            if parent=="gear" or parent=="gearslots" or parent=="equipment" then
                take(k:match("^slot(%d+)$"))
                take(v:GetAttribute("SlotIndex"))
            end
        end
        return value
    end
    local loadout={profiles={},observed={},opened=setmetatable({},{__mode="k"}),dirty={},last={},next=0,cache={},notes={}}
    -- Observe explicit inventory metadata on cards already visited by the scanner.
    -- Asset IDs are artwork, never ownership or inventory IDs.
    function loadout.tradeCard(v,gear)
        local function a(k) return v:GetAttribute(k) end
        local function flag(k)
            local x,y=a(k),a("Is"..k)
            if x==nil then x=y end
            if type(x)=="boolean" and (y==nil or x==y) then return x end
        end
        local kind=gear and "Gear" or a("InventoryType")
        if kind~="Gear" and kind~="Pet" and kind~="Beast" and kind~="Item" then return end
        if not gear and (kind=="Gear" or a("Owned")~=true) then return end
        local id=a(kind.."UID") or (kind=="Item" and a("ItemId")) or a("InstanceUID")
        if type(id)=="number" and id>0 and id<9007199254740992 and id%1==0 then id=tostring(id) end
        if type(id)~="string" or #id>80 or not id:match("^[%w_%-]+$") or id=="0" then return end
        if gear and (id==tostring(gear.icon or ""):match("^(%d+)")
            or (a("GearUID") and a("InstanceUID") and tostring(a("GearUID"))~=tostring(a("InstanceUID")))) then return end
        local name=cleanName(a(kind.."Name") or a("ItemName")) or (gear and cleanName(gear.item))
        if not name then return end
        local equipped=flag("Equipped")
        if a("Active")==true or a("IsActive")==true or a("EquippedByUID") or a("WearerUID") or a("EquippedByName")
            or a("EquippedHeroUID") or a("EquippedFighterUID") or a("EquippedBySlot") or a("EquippedHeroSlot")
            or (gear and (gear.face or gear.hero or gear.owner or gear.ownerSlot or gear.gearSlot or gear.slotConflict)) then equipped=true end
        local allowed=flag("Tradable")
        if a("Tradeable")~=nil then
            if allowed==nil then allowed=flag("Tradeable") elseif flag("Tradeable")~=allowed then allowed=nil end
        end
        local row={id=id,kind=kind,name=name,qty=kind=="Item" and tonumber(a("Quantity")) or 1,
            locked=flag("Locked"),equipped=equipped,tradable=allowed,rarity=cleanName(a("Rarity")),
            icon=gear and gear.icon or imageKey(v),at=os.time()}
        if kind=="Item" and not tonumber(a("Quantity")) then return end
        if gear then
            row.rank,row.pct,row.level,row.rarity=gear.rank,gear.pct,gear.level,gear.rarity
        elseif kind~="Item" then
            row.level=tonumber(a("Level"))
        end
        local key=kind..":"..id
        loadout.trade=loadout.trade or {}
        local old=loadout.trade[key]
        if old and old.node~=v then loadout.trade[key]={conflict=true};return end
        loadout.trade[key]={node=v,row=row}
    end
    function loadout.tradePayload()
        local rows={}
        for _,entry in pairs(loadout.trade or {}) do
            if entry.row and entry.node.Parent and #rows<150 and os.time()-entry.row.at<=300 then
                rows[#rows+1]=entry.row
            end
        end
        local http=game:GetService("HttpService")
        local pack={account=player.Name,uid=tostring(player.UserId),at=os.time(),rows=rows}
        local body=http:JSONEncode(pack)
        if #body>31000 then pack.rows={};body=http:JSONEncode(pack) end
        return body
    end
    local function readGear(screen,nodes)
        local tradeTiles={}
        local header,count
        for _,o in ipairs(nodes) do
            local text=visibleText(o)
            if text then
                local n=text:upper():match("^BAG%s*(%d+)%s*/%s*%d+") or text:match("^กระเป๋า%s*(%d+)%s*/%s*%d+")
                if n then header,count=o,tonumber(n);break end
            end
        end
        if not header then return end
        loadout.scanAt=os.time()
        if count>500 then loadout.scanIssue="gear bag exceeds scanner limit";return end
        local root=header.Parent
        while root and root~=screen do
            local found=false
            for _,line in ipairs(scanText(root)) do
                if line.t=="GEAR" or line.t=="เกียร์" or line.t:find("SALVAGE",1,true) or line.t:find("BLACKSMITH",1,true) then found=true;break end
            end
            if found then break end
            root=root.Parent
        end
        if not root or root==screen then loadout.scanIssue="gear panel not verified";return end
        local ids={}
        local items,seen,wearers={},{},{}
        for _,o in ipairs(root:GetDescendants()) do
            local pct=(visibleText(o) or ""):gsub("<.->",""):match("^%s*(%d+%.?%d*)%s*%%%s*$")
            if pct and tonumber(pct)<=100 then
                local tile=o
                while tile and tile~=root do
                    if tile:GetAttribute("GearUID") or tile:GetAttribute("GearName") or tile:GetAttribute("GearRarity") then break end
                    if not tile:IsA("GuiObject") then break end
                    local size=tile.AbsoluteSize
                    if size and o.AbsoluteSize and size.Y>0 and size.X/size.Y>0.78 and size.X/size.Y<1.28 and size.X>o.AbsoluteSize.X*1.25 then break end
                    tile=tile.Parent
                end
                if tile and tile~=root and tile:IsA("GuiObject") and not seen[tile] then
                    seen[tile]=true
                    local row={pct=tonumber(pct),hero=cleanName(tile:GetAttribute("HeroName") or tile:GetAttribute("FighterName")),item=cleanName(tile:GetAttribute("GearName") or tile:GetAttribute("ItemName"))}
                    row.kind=cleanName(tile:GetAttribute("GearType") or tile:GetAttribute("SlotType") or tile:GetAttribute("EquipmentType"))
                    row.rarity=cleanName(tile:GetAttribute("Rarity") or tile:GetAttribute("GearRarity"))
                    local size,pos=tile.AbsoluteSize,tile.AbsolutePosition
                    local iconScore=0
                    local faceConflict=false
                    local function evidence(...)
                        local result
                        for i=1,select("#",...) do
                            local x=tile:GetAttribute((select(i,...)))
                            if x and x~="" and tostring(x)~="0" then result=merge(result,tostring(x)) end
                        end
                        return result
                    end
                    local who=evidence("EquippedByUID","EquippedHeroUID","EquippedFighterUID","WearerUID")
                    local where=evidence("EquippedBySlot","EquippedHeroSlot")
                    row.owner=who or nil
                    row.ownerSlot=tonumber(where)
                    local gearSlot=gearNumber(tile,false)
                    local match=gearLabel(tile)
                    local explicit=evidence("EquippedByName","EquippedHeroName")
                    local owner=cleanName(explicit)
                    for _,v in ipairs(tile:GetDescendants()) do
                        local txt=(visibleText(v) or ""):gsub("<.->",""):gsub("%s","")
                        row.rank=row.rank or txt:match("^([A-Z][+]?)$")
                        row.level=row.level or tonumber(txt:match("^%+(%d+)$"))
                        match=merge(match,gearLabel(v))
                        local tag=v.Name:lower():gsub("[ _%-]","")
                        local childSlot=gearNumber(v,false)
                        if childSlot~=nil and gearSlot~=false then
                            if childSlot==false then gearSlot=false else gearSlot=merge(gearSlot,childSlot) end
                        end
                        if tag=="gearslot" or tag=="equipmentslot" then
                            local n=tonumber(txt:match("^[12]$") or txt:upper():match("^GEAR([12])$") or "")
                            if n and gearSlot~=false then gearSlot=merge(gearSlot,n) end
                        end
                        if tag=="equippedby" or tag=="equippedbyimage" or tag=="heroportrait" or tag=="fighterportrait" then
                            local wearer=v:GetAttribute("EquippedHeroUID") or v:GetAttribute("EquippedFighterUID") or v:GetAttribute("WearerUID")
                            if wearer and tostring(wearer)~="0" and tostring(wearer)~="" then
                                who=merge(who,tostring(wearer))
                                row.owner=who or nil
                            end
                        end
                        if tag=="equippedby" then owner=merge(owner,cleanName(visibleText(v))) end
                        if tag=="heroname" or tag=="fightername" or tag=="equippedby" then row.hero=merge(row.hero,cleanName(visibleText(v))) end
                        if tag=="geartype" or tag=="slottype" then row.kind=row.kind or cleanName(txt) end
                        if tag=="rarity" or tag=="gearrarity" then row.rarity=row.rarity or cleanName(txt) end
                        if tag=="gearname" or tag=="itemname" then row.item=row.item or cleanName(visibleText(v)) end
                        local id=imageKey(v)
                        if id then
                            local w=v.AbsoluteSize.X/size.X
                            local x=(v.AbsolutePosition.X-pos.X)/size.X
                            local y=(v.AbsolutePosition.Y-pos.Y)/size.Y
                            if tag=="fighterportrait" or tag=="heroportrait" or tag=="equippedbyimage" or w>=0.16 and w<=0.54 and x<0.22 and y>=0.43 and y<1 and x>=0 then
                                local rect=v.ImageRectSize
                                if row.face and row.face~=id then faceConflict=true end
                                row.face=id
                                if rect and rect.X>0 and rect.Y>0 then row.faceSize={rect.X,rect.Y} end
                            elseif w>0.54 and w<=1.08 and not tag:find("frame") and not tag:find("border") and not tag:find("background") and not tag:find("glow") and not tag:find("rarity") then
                                local rect=v.ImageRectSize
                                local named=tag:find("icon") or tag:find("gear") or tag:find("item") or tag:find("art")
                                local score=named and 3 or (w<0.99 and 1 or 0)
                                if score>iconScore and (not rect or (rect.X==0 and rect.Y==0)) then
                                    row.icon=id
                                    iconScore=score
                                end
                            end
                        end
                    end
                    if row.rank then
                        local id=evidence("GearUID","InstanceUID")
                        if id==false then loadout.scanIssue="conflicting gear IDs";return end
                        if id and #id<=80 and id:match("^[%w_%-]+$") and id~=tostring(row.icon):match("^(%d+)") then
                            if ids[id] then loadout.scanIssue="duplicate gear UID";return end
                            ids[id]=true
                            row.uid=id
                        end
                        local flag=tile:GetAttribute("Equipped")
                        local other=tile:GetAttribute("IsEquipped")
                        if flag==nil then flag=other end
                        if type(flag)=="boolean" and (other==nil or flag==other) and (flag or not (who or row.face or owner or where)) then row.equipped=flag end
                        row.matched=match
                        items[#items+1]=row
                        if faceConflict then row.face=nil;row.faceSize=nil end
                        local valid=who~=false and where~=false and owner~=false and row.hero~=false
                            and tile:GetAttribute("Equipped")~=false and tile:GetAttribute("IsEquipped")~=false
                        if valid and explicit~=false and (not where or row.ownerSlot) and (owner or row.owner or row.ownerSlot or row.face) then
                            if not owner and row.face and row.hero and (tile:GetAttribute("Equipped")==true or tile:GetAttribute("IsEquipped")==true) then
                                owner=row.hero
                            end
                            row.wearerName=owner
                            if row.face and (owner or row.owner) then row.wearerVerified=true end
                            row.gearSlot=gearSlot or nil
                            if gearSlot==false then row.slotConflict=true end
                            wearers[row]=owner or true
                        end
                        if tile:GetAttribute("GearUID") or tile:GetAttribute("InstanceUID") then tradeTiles[row]=tile end
                    end
                end
            end
        end
        if #items~=count then loadout.scanIssue="gear cards "..#items.."/"..count;return end
        for _,r in ipairs(items) do learn(r.icon,merge(r.matched,canonical(r.item) or r.item)) end
        local named=0
        for _,r in ipairs(items) do
            if r.matched==false then
                r.item=nil
            elseif r.matched then
                r.item=r.matched
                named=named+1
            else
                r.item=r.item or learned[r.icon] or nil
                if r.item then named=named+1 end
            end
            if not r.icon and not r.item then loadout.scanIssue="gear identity unreadable";return end
            r.matched=nil
            -- Only use the scanner's resolved row after the full bag count is verified.
            if tradeTiles[r] then pcall(loadout.tradeCard,tradeTiles[r],r) end
        end
        local faces={}
        for _,r in ipairs(items) do if r.face then faces[r.face]=true end end
        local names={}
        if next(faces) then
            for _,v in ipairs(nodes) do
                if (v:IsA("ImageLabel") or v:IsA("ImageButton")) and not v:IsDescendantOf(root) then
                    local id=imageKey(v)
                    if faces[id] then
                        local parent=v.Parent
                        for depth=1,3 do
                            if not parent or parent==screen then break end
                            local name=cleanName(visibleText(at(parent,"HeroName") or at(parent,"FighterName") or at(parent,"NameLabel") or at(parent,"Name")))
                            if name then
                                if names[id]==nil then names[id]=name elseif names[id]~=name then names[id]=false end
                                break
                            end
                            parent=parent.Parent
                        end
                    end
                end
            end
        end
        for _,r in ipairs(items) do
            if names[r.face]==false and not (r.owner or r.ownerSlot or type(wearers[r])=="string") then wearers[r]=nil end
            r.hero=r.hero or names[r.face] or nil
        end
        local body=count==0 and '{"count":0,"rows":[]}' or game:GetService("HttpService"):JSONEncode({count=count,rows=items})
        return body,named,count,wearers,items
    end
    -- Only accept exact inventory identities and counts. Never infer missing stacks.
    local inventoryNames={
        ["ไข่สัตว์ร้าย"]="Beast Egg",["ไข่สัตว์เลี้ยง"]="Pet Egg",
    }
    for _,name in ipairs({"Blue Gems","Paid Gems","Beast Egg","Pet Egg","Mythic Token","Guild Loot Bag",
        "World Boss Loot Bag","Arena Ticket","Elemental Key","Crest Token","Ore","Large XP Scroll","Medium XP Scroll","Small XP Scroll"}) do
        inventoryNames[name:upper()]=name
    end
    loadout.inventory={}
    local function itemText(v)
        if v:IsA("TextLabel") or v:IsA("TextButton") then
            return (v.Text or ""):gsub("<.->",""):upper():gsub("×","X"):gsub("%s+"," "):match("^%s*(.-)%s*$")
        end
        return ""
    end
    local function itemName(v)
        local title=inventoryNames[itemText(v)]
        local attr=inventoryNames[tostring(v:GetAttribute("ItemName") or ""):upper()]
        if title and attr and title~=attr then return false end
        return title or attr
    end
    local function itemPanel(header,screen)
        local p=header.Parent
        while p and p~=screen and p.Name~="HUD" do
            local list=scanText(p)
            local all=button(list,p,"ALL","ทั้งหมด")
            local tab=all
            for _,line in ipairs(list) do
                if line.t=="ALL" or line.t=="ทั้งหมด" then tab=true end
            end
            if tab and (has(list,"BAG") or has(list,"INVENTORY") or has(list,"คลัง")) then return p,all end
            if tab then
                for _,child in ipairs(p:GetDescendants()) do
                    if itemName(child) then return p,all end
                end
            end
            p=p.Parent
        end
    end
    local function usable(v,root)
        while v and v~=root do
            if v:IsA("GuiObject") and v.Visible==false then return false end
            if v.Name:lower():find("template") or v:GetAttribute("IsTemplate")==true then return false end
            v=v.Parent
        end
        return v==root
    end
    local function inspectStack(card,name)
        local qty,icon,rect,tier,priority=nil,nil,nil,nil,0
        local function count(raw)
            if raw==nil then return end
            local n=numberFrom(tostring(raw))
            if not n or n>9007199254740991 then qty=false else qty=merge(qty,n) end
        end
        count(card:GetAttribute("Quantity"))
        count(card:GetAttribute("OwnedCount"))
        tier=cleanName(card:GetAttribute("Rarity"))
        local nodes=card:GetDescendants()
        nodes[#nodes+1]=card
        for _,v in ipairs(nodes) do
            if usable(v,card) then
            local other=itemName(v)
            if other==false or (other and other~=name) then return false end
            local k=v.Name:lower():gsub("[ _%-]","")
            local t=itemText(v)
            local raw=t:match("^X%s*([%d,]+)$") or t:match("^OWNED%s*:%s*([%d,]+)$") or t:match("^([%d,]+)%s*X$")
            if not raw and (k=="quantity" or k=="count" or k=="amount" or k=="owned") then raw=t:match("^([%d,]+)$") end
            count(raw)
            if k=="rarity" or k=="raritylabel" or k=="itemrarity" then tier=tier or cleanName(t) end
            local score=(k=="itemicon" or k=="itemimage" or k=="itemsprite") and 3 or (k=="icon" or k=="sprite" or k=="art" or k=="thumbnail") and 2 or (v==card or k=="imagelabel" or k=="image") and 1 or 0
            if score>0 and score>=priority then
                local id,asset=imageKey(v,true)
                if id then
                    local size,off=v.ImageRectSize,v.ImageRectOffset
                    local crop=size and off and size.X>0 and size.Y>0 and {off.X,off.Y,size.X,size.Y} or nil
                    if score>priority then icon,rect,priority=asset,crop,score
                    elseif icon~=asset or table.concat(crop or {},",")~=table.concat(rect or {},",") then icon=false end
                end
            end
            end
        end
        return {qty=qty,icon=icon or nil,rect=icon and rect or nil,rarity=tier}
    end
    function loadout.rememberItem(name,row)
        if not row or not (row.icon or row.rarity) then return end
        local saved=loadout.inventory[name] or {}
        if row.icon then saved.icon,saved.rect=row.icon,row.rect end
        if row.rarity then saved.rarity=row.rarity end
        loadout.inventory[name]=saved
    end
    function loadout.scanInventory(panel)
        local rows,seen,art,conflicts={},{},{},{}
        for _,v in ipairs(panel:GetDescendants()) do
            local name=itemName(v)
            if name and usable(v,panel) then
                local card=v:GetAttribute("ItemName") and v or v.Parent
                while card and card~=panel and not card:IsA("ScrollingFrame") do
                    if card.Name:lower():find("template") or card:GetAttribute("IsTemplate")==true then break end
                    local row=inspectStack(card,name)
                    if not row then break end
                    if row.icon and not conflicts[name] then
                        local prev=art[name]
                        if prev and (prev.icon~=row.icon or table.concat(prev.rect or {},",")~=table.concat(row.rect or {},",")) then
                            art[name],conflicts[name]=nil,true
                        else art[name]=row end
                    end
                    if row.qty==false then rows[name]=false;break end
                    if row.qty~=nil then
                        if not seen[card] then
                            seen[card]=true
                            local old=rows[name]
                            if old==nil then rows[name]=row
                            elseif old and old.qty==row.qty then old.rarity=old.rarity or row.rarity
                            else rows[name]=false end
                            if card:GetAttribute("InventoryType")=="Item" then pcall(loadout.tradeCard,card) end
                        end
                        break
                    end
                    card=card.Parent
                end
            end
        end
        local matched,images=0,0
        for name,row in pairs(art) do
            loadout.rememberItem(name,row)
            images=images+1
        end
        for name,row in pairs(rows) do
            if row then
                ui.observeQty(name,row.qty)
                if row.rarity then loadout.rememberItem(name,{rarity=row.rarity}) end
                matched=matched+1
            end
        end
        loadout.note("BAG ALL",matched.." counts / "..images.." images / unknown retained")
        return rows
    end
    local function sampleInventory(screen,nodes)
        -- Reuse the open bag and elapsed scan window, including manual openings.
        if loadout.bagRead and loadout.bagRead.Parent and isVisible(loadout.bagRead) then return end
        loadout.bagRead=nil
        for _,line in ipairs(scanText(screen,nodes)) do
            if (line.t=="BAG" and not owner(line.v,screen)) or line.t=="INVENTORY" or line.t=="คลัง" or line.t=="EGGS & BAGS" or line.t=="ไข่และถุง" then
                local panel=itemPanel(line.v,screen)
                if panel then loadout.scanInventory(panel);loadout.bagRead=panel;return end
            end
        end
    end

    -- One bounded ledger per UserId. The sender is write-only, so keep a
    -- durable local checkpoint and send idempotent replacements, never POSTs.
    local drops={path=key.."_drops_v1.json"}
    function drops.observe(bag,now,interval)
        local counts={}
        local function event(id,q,from)
            return {id,now,q,from,player.Name.."/"..now.."/"..id}
        end
        for _,row in ipairs(bag.rows) do
            local id=row.icon and row.icon:match("^(%d+):0:0$")
            if not id then return end -- an unresolved icon can fake a disappearance
            counts["g"..id]=(counts["g"..id] or 0)+1
        end
        if #bag.rows~=bag.count then return end
        local http=game:GetService("HttpService")
        local d=drops.state
        if not d then
            local ok,old=pcall(function() return http:JSONDecode(read(drops.path)) end)
            if ok and type(old)=="table" and old.account==player.Name and type(old.events)=="table"
                and type(old.last)=="table" and type(old.counts)=="table" and type(old.at)=="number" then
                d=old
            else
                d={account=player.Name,events={},last={},counts={},at=0}
            end
        end
        if now<=d.at then return end
        local same=true
        for id,n in pairs(counts) do if d.counts[id]~=n then same=false end end
        for id,n in pairs(d.counts) do if counts[id]~=n then same=false end end
        if same and drops.state and now-d.at<60 then return end
        local gap=math.min(3600,interval*60+600)
        local tracking=d.at>0 and now-d.at<=gap and (drops.state or same)
        if not tracking then d.since=now end
        local keep={}
        for _,event in ipairs(d.events) do
            if event[2]>now-86400 then keep[#keep+1]=event end
        end
        -- Tuple: asset key, observation time, signed quantity, interval start, event ID.
        -- Unique event ID = account / observation second / asset key.
        if tracking and not same then
            local net=bag.count
            for _,n in pairs(d.counts) do net=net-n end
            local lost=0
            for id,n in pairs(d.counts) do
                local decrease=n-(counts[id] or 0)
                if decrease>0 then
                    keep[#keep+1]=event(id,-decrease,d.at)
                    lost=lost+decrease
                end
            end
            -- Ignore equal-size swaps and ambiguous replacements.
            if net>0 and lost==0 then
                for id,n in pairs(counts) do
                    local q=n-(d.counts[id] or 0)
                    if q>0 then
                        keep[#keep+1]=event(id,q,d.at)
                        d.last[id]=now
                    end
                end
            end
        end
        d.events,d.at,d.counts,d.gap=keep,now,counts,gap
        local value=http:JSONEncode(d)
        if #value>31000 then log("Vault | Drop history too large");return end
        drops.state,drops.pending=d,value
        if not pcall(write,drops.path,value) and not drops.warned then
            drops.warned=true;log("Vault | Drop checkpoint unavailable")
        end
    end
    -- Read only visible combat/team slots and explicit equipped relationships.
    -- No selection changes, remotes, or inventory navigation.

    function loadout.encode(rows,body,diagnostics)
        local http=game:GetService("HttpService")
        local diag=diagnostics and ',"diagnostics":'..http:JSONEncode(diagnostics) or ""
        return '{"account":'..http:JSONEncode(player.Name)..',"at":'..os.time()..diag..',"rows":'..(body or (#rows==0 and "[]" or http:JSONEncode(rows)))..'}'
    end
    function loadout.note(key,msg)
        if loadout.notes[key]~=msg then
            loadout.notes[key]=msg
            log("Loadout | "..key.." • "..msg)
        end
    end
    do
        local types={weapon="Weapon",gloves="Gloves",armor="Armor",accessory="Accessory"}
        local function tag(v) return v.Name:lower():gsub("[^a-z0-9]","") end
        local function attr(v,...)
            for i=1,select("#",...) do
                local k=select(i,...)
                local x=v:GetAttribute(k)
                if x~=nil and x~="" then return x end
            end
            return nil
        end
        local function text(v)
            local s=visibleText(v)
            if s then return (s:gsub("<.->",""):gsub("%s+"," "):match("^%s*(.-)%s*$")) end
        end
        local function slot(n)
            n=tonumber(n)
            if n and n%1==0 and n>0 and n<=20 then return n end
        end
        local function asset(s)
            return s and tostring(s):match("^rbxassetid://(%d+)$") or s and tostring(s):match("^(%d+)$")
        end
        local function uid(s)
            if s and s~=0 and s~="0" then return tostring(s) end
        end
        local function gearKind(v)
            local name=attr(v,"GearType","EquipmentType","SlotType") or v.Name
            return types[tostring(name):lower():gsub("[^a-z]",""):gsub("^equipped",""):gsub("slot$","")]
        end
        local stats={atk="ATK",attack="ATK",defense="DEF",def="DEF",hp="HP",maxhp="Max HP",speed="Speed",power="Power",special="Special",crit="Crit"}
        local rarities={COMMON=true,UNCOMMON=true,RARE=true,EPIC=true,LEGENDARY=true,MYTHIC=true,SECRET=true,LIMITED=true}
        local formation={["BACK L"]=1,["BACK R"]=2,["FRONT R"]=3,["FRONT L"]=4}
        local function describe(v,kind,structural)
            local gear=types[kind:lower()] or kind=="Gear"
            local name=attr(v,kind.."Name",gear and "GearName" or "DisplayName",gear and "ItemName" or kind=="Hero" and "FighterName" or "AnimalName")
            local r={kind=kind,name=cleanName(name),icon=asset(attr(v,"AssetId","ImageId","IconId")),
                rarity=cleanName(attr(v,"Rarity",kind.."Rarity","RarityName","FighterRarity")),level=tonumber(attr(v,gear and "Enhancement" or "Level","Level")),stats={}}
            if gear then r.rank=attr(v,"Grade","Rank");r.pct=tonumber(attr(v,"QualityPercent","QualityPct")) end
            local nodes=v:GetDescendants()
            table.insert(nodes,1,v)
            local best,possible,conflict=0,nil,false
            local declared=r.icon
            local viewport=false
            for _,n in ipairs(nodes) do
                local p=n
                while p and p~=v and not gearKind(p) and not (not gear and gearNumber(p,true)) and tag(p)~="equipment" and tag(p)~="gear" and not tag(p):find("crest",1,true) and tag(p)~="badge" and tag(p)~="element" and tag(p)~="class" do p=p.Parent end
                if p==v and (structural or isVisible(n)) then
                    local k,t=tag(n),text(n)
                    if structural and (n:IsA("TextLabel") or n:IsA("TextButton")) then t=(n.Text or ""):gsub("<.->","") end
                    if n:IsA("ViewportFrame") then viewport=true end
                    if t and #t<=120 then
                        local u=t:upper()
                        local raw=(n.Text or ""):gsub("<.->",""):upper()
                        if rarities[raw] then r.rarity=r.rarity or raw end
                        local tier=raw:match("^%s*(%a+)%s+[%-|]%s+") or raw:match("^RARITY:%s*(%a+)$")
                        if tier and rarities[tier] then r.rarity=r.rarity or tier end
                        if t=="ความลับ" then r.rarity=r.rarity or "Secret" end
                        if k=="name" or k=="namelabel" or k==kind:lower().."name" or kind=="Hero" and k=="fightername"
                            or gear and (k=="gearname" or k=="itemname") then r.name=r.name or cleanName(t) end
                        if k=="rarity" or k=="gearrarity" or k=="raritylabel" or k==kind:lower().."rarity" or rarities[u] then r.rarity=r.rarity or cleanName(t) end
                        if gear then
                            r.rank=r.rank or u:match("^([A-S]%+?)$")
                            r.pct=r.pct or tonumber(u:match("^(%d+)%s*%%$"))
                            r.level=r.level or tonumber(u:match("^%+(%d+)$"))
                        else
                            r.level=r.level or tonumber(u:match("^LV%.?%s*(%d+)$") or u:match("^LEVEL%s*(%d+)$") or u:match("^เลเวล%s*(%d+)$") or u:match("^LV%.?%s*(%d+)%s*/%s*%d+$") or ((k=="level" or k=="lv") and u:match("^(%d+)$") or nil))
                        end
                        if not gear and not formation[u] and not rarities[raw] and u~="EQUIPPED" and u~="IN TEAM" and (k=="label" or k=="title" or k=="textlabel") and not rarities[u] and u:match("^[A-Z][A-Z '%-]+$") and u~="READY" and u~="AUTO" and not stats[k] then
                            if possible==nil then possible=t elseif possible~=t then possible=false end
                        end
                        if stats[k] then r.stats[stats[k]]=t end
                        if kind=="Hero" and k~="level" and k~="lv" and u:match("^[%d,.KM]+%s*/%s*[%d,.KM]+$") then r.stats.HP=t end
                    end
                    -- Preserve the real sprite rectangle. Never substitute an adjacent badge.
                    if (n:IsA("ImageLabel") or n:IsA("ImageButton")) and (n.ImageTransparency or 0)<1 then
                        local _,id=imageKey(n,structural)
                        local specific=k==kind:lower().."icon" or k==kind:lower().."image" or k==kind:lower().."portrait"
                            or kind=="Hero" and (k=="fightericon" or k=="fighterimage" or k=="fighterportrait" or k=="uniticon")
                            or gear and (k=="gearicon" or k=="itemicon")
                        local generic=k=="portrait" or k=="face" or k=="art" or k=="sprite" or k=="icon" or k=="image" or k=="imagelabel" or n==v
                        -- Match explicit portrait nodes, including sprite subframes. Unknown images
                        -- are not a safe identity source (buttons, badges, effects).
                        local parentTag=n.Parent and tag(n.Parent) or ""
                        local portrait=parentTag=="portrait" or parentTag==kind:lower().."portrait"
                            or parentTag==kind:lower().."image" or parentTag=="fighterimage"
                        if id and id~="0" and (specific or generic or portrait) then
                            local rect,off=n.ImageRectSize,n.ImageRectOffset
                            local score=(specific or portrait) and 4 or (k=="portrait" or k=="sprite" or k=="face") and 3 or k=="icon" and 2 or 1
                            if score>best then
                                best,conflict=score,false
                                r.icon=id;r.rect=nil
                                if rect and off and rect.X>0 and rect.Y>0 then r.rect={off.X,off.Y,rect.X,rect.Y} end
                            elseif score==best and (id~=r.icon or (r.rect and off and (off.X~=r.rect[1] or off.Y~=r.rect[2]))) then conflict=true end
                        end
                    end
                end
            end
            if conflict or (declared and declared~=r.icon) then r.icon=declared;r.rect=nil end
            if r.icon and not gear then
                if declared and declared==r.icon then r.imageSource="attribute"
                elseif best>=3 then r.imageSource="portrait" end
            end
            if not r.icon then
                r.imageIssue=conflict and "ambiguous" or viewport and "viewport" or "no_asset"
            end
            for _,k in ipairs({"ATK","HP","MaxHP","Defense","Speed","Power","Special","Crit"}) do
                local val=attr(v,k)
                if type(val)=="number" then r.stats[stats[k:lower()]]=val end
            end
            if kind=="Hero" then
                r.cap=tonumber(attr(v,"MaxLevel","LevelCap"))
                for _,label in ipairs(nodes) do
                    local a,b=(text(label) or ""):upper():match("^LV%.?%s*(%d+)%s*/%s*(%d+)$")
                    if a and (not r.level or tonumber(a)==r.level) then
                        r.level=tonumber(a)
                        r.cap=merge(r.cap,tonumber(b))
                    end
                end
            end
            if not gear and not r.name and possible then r.name=cleanName(possible) end
            if gear then r.name=r.name or learned[(r.icon or "")..":0:0"] or nil end
            return r
        end
        local function sameOwner(a,b)
            if a.owner and b.owner then return a.owner==b.owner end
            return a.ownerSlot and a.ownerSlot==b.ownerSlot and a.heroName and a.heroName==b.heroName
                and not (a.owner or b.owner)
        end
        local function preserveGear(rows,old)
            local merged={}
            for _,r in ipairs(rows) do
                local duplicate=false
                for _,other in ipairs(rows) do
                    if other~=r and r.gearSlot and other.gearSlot==r.gearSlot and sameOwner(r,other) then duplicate=true end
                end
                if duplicate then
                    loadout.note("Gear "..r.gearSlot,"duplicate slot evidence; keeping previous observation")
                elseif r.gearSlot then
                    r.observedAt=os.time()
                    merged[#merged+1]=r
                end
            end
            if #merged==0 then return end
            for _,prior in ipairs(old) do
                if prior.gearSlot then
                    local current
                    for _,row in ipairs(merged) do
                        if row.gearSlot==prior.gearSlot and sameOwner(row,prior) then current=row;break end
                    end
                    if current and not current.empty and not prior.empty and
                        ((current.icon and current.icon==prior.icon) or (current.name and current.name==prior.name))
                        and not (current.name and prior.name and current.name~=prior.name)
                        and not (current.icon and prior.icon and current.icon~=prior.icon) then
                        current.icon=current.icon or prior.icon
                        current.name=current.name or prior.name
                        current.rarity=current.rarity or prior.rarity
                    elseif not current then
                        for _,hero in ipairs(loadout.cache.lt or {}) do
                            if sameOwner(prior,{owner=hero.uid,ownerSlot=hero.slot,heroName=hero.name}) then
                                local copy={}
                                for k,v in pairs(prior) do copy[k]=v end
                                if not loadout.observed.lg then copy.retained=true end
                                merged[#merged+1]=copy
                                break
                            end
                        end
                    end
                end
            end
            return merged
        end
        local function stage(part,rows)
            local icons,rare,empty=0,0,0
            local old=loadout.cache[part] or {}
            if part=="lg" then
                local numbered=false
                for _,g in ipairs(rows) do if g.gearSlot then numbered=true end end
                if not numbered then
                    loadout.note("Gear","no explicit equipment slot; not replacing previous slots")
                    return
                end
                rows=preserveGear(rows,old)
                if not rows then return end
            end
            for _,r in ipairs(rows) do
                if part~="lg" then
                    local profile=r.uid and loadout.profiles[r.kind..":"..r.uid]
                    if profile==nil and not r.icon and r.name and r.imageIssue~="ambiguous" then
                        local named=loadout.profiles[r.kind.."|"..r.name:upper()]
                        if named and named.icon then r.icon,r.rect,r.imageSource=named.icon,named.rect,"profile" end
                    end
                    if profile and (not r.name or not profile.name or r.name==profile.name) then
                        if not r.icon then r.icon,r.rect,r.imageSource=profile.icon,profile.rect,profile.imageSource end
                        r.rarity=r.rarity or profile.rarity
                        r.level=r.level or profile.level
                        r.name=r.name or profile.name
                    end
                    for _,prior in ipairs(old) do
                        if (r.uid and prior.uid==r.uid or (prior.slot and prior.slot==r.slot and r.name and prior.name==r.name and not (r.uid and prior.uid)))
                            and (not prior.icon or not r.icon or prior.icon==r.icon) then
                            r.name=r.name or prior.name
                            r.level=r.level or prior.level
                            if not r.icon and r.imageIssue~="ambiguous" then
                                r.icon,r.rect,r.imageSource=prior.icon,prior.rect,prior.imageSource
                            end
                            r.rarity=r.rarity or prior.rarity
                            -- A name and level alone cannot prove a UID.
                        end
                    end
                end
                if r.icon then r.imageIssue=nil;icons=icons+1 end
                if part~="lg" and (not r.icon or not r.name or not r.level or not r.rarity) then
                    loadout.note(r.kind.." "..tostring(r.slot or r.uid or "?"),
                        (r.icon and "image OK" or r.imageIssue or "no_asset")..(r.name and "" or " / no name")
                        ..(r.level and "" or " / no level")..(r.rarity and "" or " / no rarity"))
                end
                if r.rarity then rare=rare+1 end
                if r.empty then empty=empty+1 end
            end
            loadout.note("UI "..part,"rows "..#rows.." / icons "..icons.." / rarity "..rare.." / empty "..empty)
            local http=game:GetService("HttpService")
            local body=#rows==0 and "[]" or http:JSONEncode(rows)
            if #body>30000 then loadout.note("Payload "..part,"too large");return end
            loadout.cache[part]=rows
            loadout.observed[part]=true
            if body==loadout.last[part] then return end
            local payload=#rows>0 and http:JSONEncode({account=player.Name,at=os.time(),rows=rows}) or loadout.encode(rows,body)
            if #payload<=31000 then loadout.last[part]=body;loadout.dirty[part]=payload end
        end
        local checkpoint=key.."_team_v2.json"
        function loadout.resolve(cards,empty)
            if not loadout.previous then
                loadout.previous={}
                pcall(function()
                    local data=game:GetService("HttpService"):JSONDecode(read(checkpoint))
                    if data.account~=player.Name then return end
                    for _,r in ipairs(data.rows) do
                        if slot(r.slot) and r.slot<=4 and r.kind=="Hero" and type(r.name)=="string" and type(r.observedAt)=="number" then
                            loadout.previous[r.slot]=r
                        end
                    end
                end)
            end
            local current,issues,seen={}, {}, {}
            for v,r in pairs(cards) do
                local n=slot(attr(v,"TeamSlot","EquippedTeamSlot","ActiveTeamSlot","SlotIndex","Slot"))
                local parent=tag(v.Parent)
                if not n and (parent=="equippedteam" or parent=="teamslots" or parent=="activefighters" or parent=="equippedheroes") then
                    n=slot(tag(v):match("(%d+)$"))
                end
                for _,child in ipairs(v:GetDescendants()) do
                    if child:IsA("TextLabel") then
                        local pos=formation[(child.Text or ""):upper()]
                        if pos and n and n~=pos then issues[n]="slot conflict";issues[pos]="slot conflict" end
                        n=n or pos
                    end
                end
                r.slot=n
                r.uid=uid(attr(v,"HeroUID","FighterUID","UnitUID","UID"))
                if n and n<=4 then
                    local prior=current[n]
                    if prior and (prior.name~=r.name or prior.uid and r.uid and prior.uid~=r.uid) then issues[n]="conflicting cards" end
                    if r.uid and seen[r.uid] and seen[r.uid]~=n then issues[n]="duplicate UID";issues[seen[r.uid]]="duplicate UID" end
                    if r.uid then seen[r.uid]=n end
                    if not prior or r.uid then current[n]=r end
                else cards[v]=nil;loadout.note("Team","unverified position") end
            end
            local blanks=0
            for i=1,4 do if empty[i] then blanks=blanks+1 end end
            if loadout.gameCount and blanks+loadout.gameCount>4 then
                for i=1,4 do if empty[i] then issues[i]="empty contradicts team count" end end
            end
            local cycle=loadout.cycle or {}
            loadout.cycle=cycle
            local rows,report,count={}, {},0
            for i=1,4 do
                if empty[i] and current[i] then issues[i]="empty conflict" end
                if issues[i] then cycle[i]={reason=issues[i]}
                elseif current[i] then
                    current[i].observedAt=os.time()
                    cycle[i]=current[i]
                elseif empty[i] then cycle[i]={empty=true,observedAt=os.time()} end
                local r=cycle[i] or {}
                if r.empty then loadout.previous[i]=nil
                elseif r.name then loadout.previous[i]=r;count=count+1 end
                local last=loadout.previous[i]
                if not r.name and last and last.uid and seen[last.uid] and seen[last.uid]~=i and not issues[seen[last.uid]] then
                    last=nil;loadout.previous[i]=nil
                end
                local info={slot=i,status=r.name and "Equipped" or r.empty and "Empty" or "Unknown",observedAt=r.observedAt or last and last.observedAt}
                if info.status=="Unknown" then info.reason=r.reason or "no verified slot or name" end
                report[i]=info
                if last then
                    local row={}
                    for k,v in pairs(last) do row[k]=v end
                    row.retained=not r.name or nil
                    rows[#rows+1]=row
                end
            end
            for v,r in pairs(cards) do if issues[r.slot] then cards[v]=nil end end
            loadout.report,loadout.detected=report,count
            stage("lt",rows)
            for _,r in ipairs(rows) do if not r.retained then loadout.previous[r.slot]=r end end
            loadout.note("Detected",count.."/4")
        end
        function loadout.finishTeam()
            if not loadout.report then loadout.resolve({},{}) end
            local rows=loadout.cache.lt or {}
            if write then pcall(function()
                write(checkpoint,game:GetService("HttpService"):JSONEncode({account=player.Name,rows=rows}))
            end) end
            local d={teamSlots=loadout.report,detected=loadout.detected,gameCount=loadout.gameCount,sent=#rows}
            loadout.report,loadout.gameCount,loadout.cycle=nil,nil,nil
            return d
        end
        local function collect(root,hud)
            local vacant,cards,linked={}, {}, {}
            local function activeNode(v)
                while v and v~=root do
                    if v.Name:lower():find("template") or v:GetAttribute("Active")==false or v:GetAttribute("IsActiveTeam")==false then return false end
                    v=v.Parent
                end
                return true
            end
            local pets={Pet={},Beast={}}
            local empty,bad={},{}
            local nodes=root:GetDescendants()
            if tag(root)=="equippedpets" or tag(root)=="equippedbeasts" then
                if attr(root,"EquippedCount")==0 then empty[tag(root)=="equippedpets" and "Pet" or "Beast"]=true end
            end
            local profiles={}
            local trace,labels={},{}
            local evidence={rarity=0,gear=0,pet=0,beast=0}
            for _,v in ipairs(nodes) do
                local gui=v:IsA("GuiObject")
                local visible=gui and isVisible(v)
                if hud and gui then
                    local k=tag(v)
                    if k:find("rarity",1,true) then evidence.rarity=evidence.rarity+1 end
                    if k:find("gearslot",1,true) or k:find("equipmentslot",1,true) then evidence.gear=evidence.gear+1 end
                    if k:find("pet",1,true) then evidence.pet=evidence.pet+1 end
                    if k:find("beast",1,true) then evidence.beast=evidence.beast+1 end
                end
                local parent=gui and tag(v.Parent)
                local teamRow=parent=="equippedteam" or parent=="teamslots" or parent=="activefighters" or parent=="equippedheroes"
                local explicit=gui and slot(attr(v,"TeamSlot","EquippedTeamSlot","ActiveTeamSlot"))
                if gui and v:IsA("TextLabel") then
                    local total=(v.Text or ""):upper():match("^%s*TEAM%s*([0-4])%s*/%s*4%s*$")
                    if total then loadout.gameCount=tonumber(total) end
                    if formation[(v.Text or ""):upper()] and activeNode(v) then
                        local node=v.Parent
                        for depth=1,3 do
                            if not node or node==root then break end
                            if cards[node] then break end
                            local r=describe(node,"Hero",true)
                            if r.name and r.level and attr(node,"Equipped","IsEquipped")~=false then cards[node]=r;break end
                            node=node.Parent
                        end
                    end
                end
                if gui and (teamRow or (explicit and (attr(v,"HeroName","FighterName","HeroUID","FighterUID","Empty","IsEmpty")~=nil
                    or tag(v):match("^hero") or tag(v):match("^fighter") or tag(v):match("slot")))) and activeNode(v) then
                    local n=explicit or slot(attr(v,"SlotIndex","Slot") or tag(v):match("(%d+)$"))
                    if n and attr(v,"Empty","IsEmpty")==true then vacant[n]=true end
                    if attr(v,"Equipped")~=false and attr(v,"IsEquipped")~=false then
                        local r=describe(v,"Hero",true)
                        if r.name and r.name:upper()~="EMPTY" and not formation[r.name:upper()] then cards[v]=r end
                    end
                end
                local kind,target,dest
                if visible then
                    if v:GetAttribute("InventoryType") then pcall(loadout.tradeCard,v) end
                    local k,parent=tag(v),tag(v.Parent)
                    if #trace<12 and (v:IsA("ImageLabel") or v:IsA("ImageButton")) and not labels[k] then
                        labels[k]=true;trace[#trace+1]=parent.."/"..k
                    end
                    local t=hud and text(v)
                    local card=v
                    if t and t:upper():match("^[%d,.KM]+%s*/%s*[%d,.KM]+$") then
                        -- A HUD fighter card must also contain a level and name.
                        for i=1,4 do
                            card=card.Parent
                            if not card or card==root then break end
                            if cards[card] then break else
                                local r=describe(card,"Hero")
                                if r.level and r.name and r.stats.HP then
                                    cards[card]=r
                                    break
                                end
                            end
                        end
                    end
                    -- Profile cards are evidence of appearance only, never team membership.
                    if not hud and not cards[v] and not gearKind(v) and not gearNumber(v,false) then
                        local category=attr(v,"HeroUID","FighterUID") and "Hero"
                            or attr(v,"PetUID") and "Pet" or attr(v,"BeastUID") and "Beast"
                        if not category then
                            if at(v,"HeroName") or at(v,"FighterName") then category="Hero"
                            elseif at(v,"PetName") then category="Pet"
                            elseif at(v,"BeastName") then category="Beast" end
                        end
                        if category then
                            local id=uid(attr(v,category.."UID",category=="Hero" and "FighterUID" or category.."UID"))
                            local profile=describe(v,category)
                            local function record(key)
                                local prior=profiles[key]
                                if prior==nil then profiles[key]=profile
                                elseif prior and (prior.icon~=profile.icon or prior.name~=profile.name or
                                    table.concat(prior.rect or {},":")~=table.concat(profile.rect or {},":")) then profiles[key]=false end
                            end
                            if id then record(category..":"..id) end
                            if profile.name and profile.imageSource then record(category.."|"..profile.name:upper()) end
                        end
                    end
                    kind=gearKind(v)
                    target=uid(attr(v,"EquippedByUID","EquippedHeroUID","EquippedFighterUID","WearerUID"))
                    local wearer=cleanName(attr(v,"EquippedByName","EquippedHeroName") or text(at(v,"EquippedBy")))
                    dest=slot(attr(v,"EquippedBySlot","EquippedHeroSlot"))
                    if (target or dest or wearer) and attr(v,"Equipped")~=false and attr(v,"IsEquipped")~=false then
                        local number=gearNumber(v,false)
                        if number or kind then
                            linked[#linked+1]={v=v,kind=kind or "Gear",number=number or nil,target=target,dest=dest,heroName=wearer}
                        end
                    end
                end
                -- Read active animals from structured state even if their panel is collapsed.
                if gui and (visible or parent=="equippedpets" or parent=="equippedbeasts" or parent=="activepets" or parent=="activebeasts"
                    or attr(v,"ActivePet","ActiveBeast","Equipped","IsEquipped")==true) and (visible or activeNode(v)) then
                    local k=tag(v)
                    if not visible then
                        kind=gearKind(v)
                        target=uid(attr(v,"EquippedByUID","EquippedHeroUID","EquippedFighterUID","WearerUID"))
                        dest=slot(attr(v,"EquippedBySlot","EquippedHeroSlot"))
                    end
                    local animal=(parent=="equippedpets" or parent=="activepets" or parent=="petslots") and "Pet"
                        or (parent=="equippedbeasts" or parent=="activebeasts" or parent=="beastslots") and "Beast"
                    local marked=at(v,"Equipped") or at(v,"EquippedBadge")
                    local active=attr(v,"Equipped","IsEquipped","ActivePet","ActiveBeast")
                    local category=attr(v,"InventoryType","Type")
                    if (category=="Pet" or category=="Beast") and attr(v,"IsEquipped")~=false and attr(v,"Equipped")~=false
                        and attr(v,"IsActive")==true and attr(v,category.."UID",category.."Name") then
                        active=true
                    end
                    if active==nil and marked and marked:IsA("GuiObject") and isVisible(marked) then
                        active=marked:IsA("ImageLabel") or (text(marked) or ""):upper()=="EQUIPPED" or text(marked)=="สวมใส่แล้ว"
                    end
                    if k=="equippedpets" or k=="equippedbeasts" then
                        if attr(v,"EquippedCount")==0 then empty[k=="equippedpets" and "Pet" or "Beast"]=true end
                    end
                    if active==true and attr(v,"IsEquipped")~=false then
                        if isVisible(v) and attr(v,"HeroName","FighterName","HeroUID","FighterUID") and not kind and not cards[v] then
                            local r=describe(v,"Hero")
                            if r.name and slot(attr(v,"TeamSlot","EquippedTeamSlot","ActiveTeamSlot")) then cards[v]=r end
                        end
                        if attr(v,"ActivePet")==true or attr(v,"PetName","PetUID") or k=="pet" or k=="petcard" or attr(v,"Type","InventoryType")=="Pet" then animal="Pet"
                        elseif attr(v,"ActiveBeast")==true or attr(v,"BeastName","BeastUID") or k=="beast" or k=="beastcard" or attr(v,"Type","InventoryType")=="Beast" then animal="Beast" end
                    end
                    if animal and (active==true or (parent~="petslots" and parent~="beastslots")) and active~=false and attr(v,"IsEquipped")~=false and attr(v,"Empty","IsEmpty")~=true then
                        local r=describe(v,animal,true)
                        r.active=true;r.observedAt=os.time()
                        r.slot=slot(attr(v,"EquippedSlot","Slot","SlotIndex") or k:match("(%d+)$"))
                        r.uid=uid(attr(v,animal.."UID","UID","InstanceId"))
                        r.owner=target;r.ownerSlot=dest
                        if (r.name or r.icon) and (r.slot or r.uid or r.name) then
                            local id=r.uid or tostring(r.slot or r.name)
                            if pets[animal][id] then bad[animal]=true end
                            pets[animal][id]=r
                        elseif not r.name and not r.icon and attr(v,"Empty")~=true and not v:IsA("TextLabel") then bad[animal]=true end
                    end
                end
            end
            for key,profile in pairs(profiles) do
                local old=loadout.profiles[key]
                if old==false or (old and profile and (old.icon~=profile.icon or table.concat(old.rect or {},":")~=table.concat(profile.rect or {},":"))) then
                    loadout.profiles[key]=false
                else loadout.profiles[key]=profile end
            end
            for _,part in ipairs({"lt","lp","lb"}) do
                local changed=false
                for _,r in ipairs(loadout.cache[part] or {}) do
                    if loadout.observed[part] and ((r.uid and profiles[r.kind..":"..r.uid]) or (r.name and profiles[r.kind.."|"..r.name:upper()])) then changed=true end
                end
                if changed then stage(part,loadout.cache[part]) end
            end
            if hud then
                loadout.note("HUD nodes","rarity "..evidence.rarity.." / gear slots "..evidence.gear.." / pet "..evidence.pet.." / beast "..evidence.beast.." (names only)")
            end
            loadout.note("Scan "..root.Name,"images "..table.concat(trace,","):sub(1,190).." / gear links "..#linked)
            for kind,set in pairs(pets) do
                local rows={}
                for _,r in pairs(set) do rows[#rows+1]=r end
                table.sort(rows,function(a,b) return tostring(a.slot or a.uid)<tostring(b.slot or b.uid) end)
                if empty[kind] and #rows>0 then bad[kind]=true end
                if bad[kind] then loadout.note(kind,"ambiguous or incomplete slots") end
                if not bad[kind] and (#rows>0 or empty[kind]) then
                    stage(kind=="Pet" and "lp" or "lb",rows)
                elseif hud and #rows==0 then loadout.note(kind,"no visible active card or explicit empty count") end
            end
            if hud or next(cards) or next(vacant) then loadout.resolve(cards,vacant) end
            local nested={}
            for v,r in pairs(cards) do
                for _,node in ipairs(v:GetDescendants()) do
                    if node:IsA("GuiObject") and activeNode(node) and (isVisible(node) or gearNumber(node,true)) then
                        local number=gearNumber(node,true)
                        local kind=gearKind(node)
                        if number or kind then
                            nested[node]=true
                            local id=uid(attr(node,"EquippedByUID","EquippedHeroUID","EquippedFighterUID","WearerUID"))
                            local dest=slot(attr(node,"EquippedHeroSlot","EquippedBySlot"))
                            local name=cleanName(attr(node,"EquippedByName","EquippedHeroName") or text(at(node,"EquippedBy")))
                            if (id and id~=r.uid) or (dest and (r.displayOnly or dest~=r.slot))
                                or (name and name:upper()~=r.name:upper()) then
                                loadout.note("Gear "..tostring(number or "?"),"owner conflicts with hero card")
                            elseif attr(node,"Equipped")~=false and attr(node,"IsEquipped")~=false then
                                linked[#linked+1]={v=node,kind=kind or "Gear",number=number or nil,
                                    target=r.uid,dest=r.slot,heroName=r.name,card=true}
                            end
                        end
                    end
                end
            end
            local equipped,seen={},{}
            for _,link in ipairs(linked) do
                local v=link.v
                if (link.card or not nested[v]) and link.number then
                    local g=describe(v,link.kind,link.card)
                    g.gearSlot=link.number
                    g.empty=attr(v,"Empty","IsEmpty")==true
                    if g.empty or g.name or g.icon then
                        if seen[v] then loadout.note("Gear","duplicate UI node");return end
                        seen[v]=true
                        g.owner,g.ownerSlot,g.heroName=link.target,link.dest,link.heroName
                        equipped[#equipped+1]=g
                    end
                end
            end
            if #equipped>0 then
                table.sort(equipped,function(a,b)return tostring(a.owner or a.ownerSlot or a.heroName)..a.kind<tostring(b.owner or b.ownerSlot or b.heroName)..b.kind end)
                stage("lg",equipped)
            end
        end
        -- Resolve the stable bag against this cycle's team, including atlas coordinates.
        function loadout.worn(wearers)
            local team={}
            for _,r in ipairs(loadout.cache.lt or {}) do if not r.retained then team[#team+1]=r end end
            if not wearers or #team==0 then return end
            local rows,portraits={},{}
            loadout.unslotted={}
            local candidates,conflicts=0,0
            for item,explicit in pairs(wearers) do
                candidates=candidates+1
                if item.slotConflict then conflicts=conflicts+1 end
                local name=type(explicit)=="string" and explicit or nil
                local match
                for _,hero in ipairs(team) do
                    local rect=hero.rect
                    local face=hero.icon and (hero.icon..":"..(rect and rect[1] or 0)..":"..(rect and rect[2] or 0))
                    local size=item.faceSize
                    local same=item.face and face==item.face and ((not rect and not size)
                        or (rect and size and rect[3]==size[1] and rect[4]==size[2]))
                    if (item.owner or name or same or (item.ownerSlot and not hero.displayOnly))
                        and (not item.owner or hero.uid==item.owner)
                        and (not item.ownerSlot or (not hero.displayOnly and hero.slot==item.ownerSlot))
                        and (not name or hero.name:upper()==name:upper())
                        and (not item.hero or hero.name:upper()==item.hero:upper())
                        and (not item.face or not face or same) then
                        if match then match=nil;break end
                        match=hero
                    end
                end
                if match and not match.icon and item.face and (name or item.owner) and match.imageIssue~="ambiguous" then
                    local id,x,y=item.face:match("^(%d+):(%d+):(%d+)$")
                    local size=item.faceSize
                    if id and (size or (x=="0" and y=="0")) then
                        local key=item.face..(size and ":"..size[1]..":"..size[2] or "")
                        local previous=portraits[match]
                        if previous==nil then
                            portraits[match]={key=key,icon=id,rect=size and {tonumber(x),tonumber(y),size[1],size[2]} or nil}
                        elseif not previous or previous.key~=key then portraits[match]=false end
                    end
                end
                if match and not item.slotConflict and (item.icon or item.item) then
                    local kind=types[tostring(item.kind):lower()] or "Unresolved"
                    rows[#rows+1]={owner=match.uid,ownerSlot=match.slot,heroName=match.name,kind=kind,gearSlot=item.gearSlot,
                        icon=tostring(item.icon):match("^(%d+):0:0$"),name=item.item,level=item.level,rank=item.rank,pct=item.pct,rarity=item.rarity}
                end
            end
            local changed=false
            for hero,pic in pairs(portraits) do
                if pic then
                    hero.icon,hero.rect,hero.imageSource=pic.icon,pic.rect,"wearer"
                    changed=true
                else loadout.note("Hero "..hero.slot,"conflicting wearer portraits") end
            end
            if changed then stage("lt",loadout.cache.lt) end
            table.sort(rows,function(a,b)
                if a.ownerSlot~=b.ownerSlot then return a.ownerSlot<b.ownerSlot end
                return a.kind..tostring(a.icon or a.name)<b.kind..tostring(b.icon or b.name)
            end)
            local unnumbered=0
            for _,row in ipairs(rows) do if not row.gearSlot then unnumbered=unnumbered+1 end end
            for _,row in ipairs(rows) do
                if not row.gearSlot and #loadout.unslotted<8 then loadout.unslotted[#loadout.unslotted+1]=row end
            end
            loadout.coverage={candidates=candidates,matched=#rows,unnumbered=unnumbered,conflicts=conflicts}
            loadout.note("Inventory owners","matched "..#rows.."/"..candidates.." / without gear slot "..unnumbered.." / invalid slots "..conflicts)
            if #rows>0 then
                stage("lg",rows)
            elseif not loadout.observed.lg then
                loadout.note("Gear","no unique current wearer; existing data retained")
            end
        end
        function loadout.scan(root,hud)
            if not root then return end
            local ok,err=pcall(collect,root,hud)
            if not ok then loadout.panelIssue="loadout panel scan error" end
            if not ok and not loadout.warn then log("Vault | Loadout • "..tostring(err));loadout.warn=true end
        end
    end
    function loadout.panels(hud)
        local now=os.clock()
        local screen=at(playerGui,"RollBrawl") or hud
        if not screen then return end
        if now>=loadout.next then
            local function panels(container,depth)
            for _,panel in ipairs(container:GetChildren()) do
                local k=panel.Name:lower()
                if panel~=hud and (k:find("hero",1,true) or k:find("pet",1,true) or k:find("beast",1,true) or k:find("gear",1,true) or k:find("equipment",1,true) or k:find("fighter",1,true) or k=="bagwindow") and isVisible(panel) then
                    if not loadout.opened[panel] or now>=loadout.opened[panel] then
                        loadout.scan(panel,false)
                        loadout.opened[panel]=now+900
                    end
                elseif loadout.opened[panel] and not isVisible(panel) then loadout.opened[panel]=nil
                elseif depth>0 and (panel==hud or k=="windows" or k=="menus" or k=="panels" or k=="main" or k=="content" or k=="ui") and isVisible(panel) then
                    panels(panel,depth-1)
                end
            end
            end
            loadout.next=now+2
            panels(screen,3)
        end
    end
    -- Compare multisets without reordering the rows used by image matching.
    function loadout.snapshotKeys(rows)
        local keys,ids={},{}
        for _,r in ipairs(rows) do
            local k=r.uid and "uid:"..r.uid or table.concat({"roll",r.icon or r.item,r.rank,r.pct},"|")
            local fields={}
            for name,v in pairs(r) do
                fields[#fields+1]=name.."="..(type(v)=="table" and table.concat(v,",") or tostring(v))
            end
            table.sort(fields)
            local sig=table.concat(fields,"\31")
            keys[#keys+1]=sig
            ids[k]=ids[k] or {}
            ids[k][sig]=(ids[k][sig] or 0)+1
        end
        table.sort(keys)
        return table.concat(keys,"\30"),ids
    end
    function loadout.diffGear(old,new)
        local added,removed,updated=0,0,0
        for k,group in pairs(old) do
            local left,right=0,0
            for sig,n in pairs(group) do left=left+math.max(0,n-((new[k] or {})[sig] or 0)) end
            for sig,n in pairs(new[k] or {}) do right=right+math.max(0,n-(group[sig] or 0)) end
            updated=updated+math.min(left,right)
            added=added+math.max(0,right-left)
            removed=removed+math.max(0,left-right)
        end
        for k,group in pairs(new) do
            if not old[k] then for _,n in pairs(group) do added=added+n end end
        end
        log("Vault | Snapshot added: "..added.." / removed: "..removed.." / updated: "..updated)
    end
    local function observeGear(value,named,count,wearers,items)
        if not value then candidate=nil;return end
        local fingerprint,groups=loadout.snapshotKeys(items)
        if candidate~=fingerprint then
            candidate=fingerprint
            loadout.scanIssue="waiting for second full gear read"
            return
        end
        local at=os.time()
        local snapshot='{"at":'..at..',"bag":'..value..'}'
        if #snapshot>31000 then loadout.scanIssue="gear payload too large: "..#snapshot;return end
        loadout.bag=wearers
        loadout.scanIssue=nil
        if fingerprint==lastGear and loadout.stableAt and at-loadout.stableAt<900 and not loadout.awaitGear then return end
        local ok=pcall(drops.observe,{count=count,rows=items},at,ui.itemMinutes)
        if not ok then log("Vault | Drop observation skipped") end
        if loadout.groups then loadout.diffGear(loadout.groups,groups) end
        loadout.groups=groups
        loadout.stableAt=at
        loadout.awaitGear=nil
        lastGear=fingerprint
        gearPending=snapshot
        loadout.pendingAt,loadout.pendingCount=at,count
        log("Vault | Gear scan complete: "..count.." items / names "..named.."/"..count)
        log("Vault | Snapshot queued • "..#snapshot.."B")
    end
    do
        local u=ui.up
        local function report(msg)
            u.result.Text=msg
            log("Upgrade | "..msg:gsub("\n"," / "))
        end
        local function changed()
            u.due=0
            u.result.Text="Settings changed. Recheck before using materials."
            layout()
            savePreferences()
        end
        u.tab.Activated:Connect(function() navigate("Upgrade",false) end)
        u.autoLevel.Activated:Connect(function() u.level=not u.level;changed() end)
        u.autoAwaken.Activated:Connect(function() u.awaken=not u.awaken;changed() end)
        u.filter.Activated:Connect(function() u.scope=u.scope%3+1;changed() end)
        for i,k in ipairs(u.types) do
            u[k].Activated:Connect(function() u.allow[i]=not u.allow[i];changed() end)
        end
        for _,pair in ipairs({{"reserve","keep",0,999999999},{"interval","minutes",1,1440}}) do
            local v,key=u[pair[1]],pair[2]
            v.FocusLost:Connect(function()
                local n=tonumber(v.Text:match("^%d+$") or "")
                if n and n>=pair[3] and n<=pair[4] then u[key]=n;changed() end
                v.Text=tostring(u[key])
            end)
        end
        u.tier.FocusLost:Connect(function()
            local t=u.tier.Text:upper():match("^%s*(.-)%s*$")
            u.rarity=#t<=32 and t:match("^[%w %-]*$") or ""
            u.tier.Text=u.rarity
            changed()
        end)
        function u.plan(r)
            if u.scope==1 and r.equipped~=true then return "Equipped status unverified or not equipped" end
            if u.scope==2 and (not u.rarity or u.rarity=="" or r.rarity~=u.rarity) then return "Rarity missing or outside filter" end
            if not r.lv or not r.cap or r.lv<1 or r.lv>r.cap then return "Level / cap unverified" end
            if r.lv==r.cap then
                if not u.awaken then return "Max level" end
                if r.finished then return "Already awakened or no further form" end
                if not r.cost or not r.req then return "Open Heroes to verify awakening requirements" end
                return r.cost.." / "..r.req.."\n"..(r.ready and "Review all costs and confirm in game" or "Not ready or requirements unverified")
            end
            if not u.level then return "Level check OFF" end
            if not r.need or r.need<=0 then return "Open LEVEL UP to verify XP" end
            local best,over,qty,total=nil,nil,nil,0
            for i,k in ipairs(u.types) do
                local row=r[k]
                if u.allow[i] and row and row.xp and row.xp>0 and row.have then
                    local available=math.max(0,row.have-u.keep)
                    total=total+available*row.xp
                    local n=math.ceil(r.need/row.xp)
                    local waste=n*row.xp-r.need
                    if available>=n and (not over or waste<over or waste==over and n<qty) then
                        best,over,qty=k,waste,n
                    end
                end
            end
            if total<r.need then return "Insufficient verified XP above reserve" end
            if not best then return "Mixed scrolls required / review manually" end
            return "Next level: "..r.need.." XP / "..best.." x"..qty.."\nUse one, then recheck in game"
        end
        local function number(s) return tonumber((s:gsub(",",""))) end
        local function readPanel(panel)
            local r={panel=panel}
            local function put(key,v)
                if v==nil then return end
                if r[key]~=nil and r[key]~=v then r.conflict=true end
                r[key]=v
            end
            local names={}
            for _,line in ipairs(scanText(panel)) do
                local t,v=line.t,line.v
                local k=v.Name:lower()
                local lv,cap=t:match("^LV%.?%s*(%d+)%s*/%s*(%d+)$")
                if lv then put("lv",tonumber(lv));put("cap",tonumber(cap)) end
                local x,y=t:match("^([%d,]+)%s*/%s*([%d,]+)%s*XP$")
                if x and number(y) and number(x) then put("need",number(y)-number(x)) end
                if t=="REMOVE" then r.remove=true end
                if t=="SWAP IN" or t=="ADD TO TEAM" then r.swap=true end
                if t=="AWAKENING" then r.awakePanel=true end
                if t=="AWAKENED!" or t:find("NOTHING TO AWAKEN",1,true) then r.finished=true end
                if t=="AWAKEN" and v:IsA("GuiButton") and v.Active and v.Interactable then r.button=true end
                if k=="rarity" or k=="raritylabel" then put("rarity",t) end
                if k=="heroname" or k=="fightername" or k=="namelabel" then put("name",t) end
                if t:match("^[A-Z][A-Z '%-]+$") and not t:find("XP SCROLL",1,true) and t~="X" and t~="CLOSE" then names[t]=true end
                local label,a,b=t:match("^([A-Z][A-Z '%-]*)%s+([%d,]+)%s*/%s*([%d,]+)$")
                if label and label~="LV" and number(a) and number(b) then
                    if label=="LEVEL" then put("req",t);r.met=number(a)>=number(b) and number(a)==r.lv
                    else
                        r.cost=(r.cost and r.cost.." + " or "")..t
                        r.enough=r.enough~=false and number(a)>=number(b) and number(b)>0
                    end
                end
                for _,kind in ipairs(u.types) do
                    if t==kind:upper().." XP SCROLL" then
                        local row=v.Parent
                        while row and row~=panel do
                            local xp,have,count=nil,nil,0
                            for _,l in ipairs(scanText(row)) do
                                if l.t:match("XP SCROLL$") then count=count+1 end
                                local gain=l.t:match("^%+([%d,]+)%s*XP$")
                                local held=l.t:match("^YOU HAVE%s*:?%s*([%d,]+)$")
                                if gain then xp=merge(xp,number(gain)) end
                                if held then have=merge(have,number(held)) end
                            end
                            if count~=1 then break end
                            if xp and have then put(kind,{xp=xp,have=have});break end
                            row=row.Parent
                        end
                    end
                end
            end
            if not r.lv or not (r.awakePanel or r.Small or r.Medium or r.Large) then return end
            local hero=panel:GetAttribute("HeroName") or panel:GetAttribute("FighterName")
            if type(hero)=="string" then put("name",hero:upper()) end
            if not r.name and next(names) and not next(names,next(names)) then r.name=next(names) end
            local tier=panel:GetAttribute("Rarity")
            if type(tier)=="string" then put("rarity",tier:upper()) end
            r.uid=panel:GetAttribute("HeroUID") or panel:GetAttribute("FighterUID")
            if r.uid=="" or tostring(r.uid)=="0" then r.uid=nil end
            r.equipped=not r.swap and (r.remove or panel:GetAttribute("Equipped")==true)
            r.ready=r.met and r.enough and r.button
            return r
        end
        -- Review only instantiated cards. Missing or conflicting IDs cannot be
        -- joined by portrait, rarity or roster position.
        local function roster(screen)
            local byId={}
            -- No UID is needed to review a verified team slot. Never join by name alone.
            for _,hero in ipairs(loadout.cache.lt or {}) do
                if hero.slot and hero.name then
                    local id=hero.uid and tostring(hero.uid) or ("slot:"..hero.slot)
                    if hero.retained or not hero.observedAt or os.time()-hero.observedAt>900 then
                        log("Upgrade | "..hero.name.." • cached slot; waiting for current team")
                    else
                        byId[id]={name=hero.name:upper(),lv=hero.level,rarity=hero.rarity and hero.rarity:upper(),
                            equipped=true,slot=hero.slot,cap=hero.cap,icon=hero.icon}
                    end
                end
            end
            for _,card in ipairs(screen:GetDescendants()) do
                if card:IsA("GuiObject") and isVisible(card) and not card.Name:lower():find("template") then
                    local id=card:GetAttribute("HeroUID") or card:GetAttribute("FighterUID")
                    local name=card:GetAttribute("HeroName") or card:GetAttribute("FighterName")
                    local lv=tonumber(card:GetAttribute("Level"))
                    if id and tostring(id)~="" and tostring(id)~="0" and type(name)=="string" and name~="" and lv then
                        local cap=tonumber(card:GetAttribute("MaxLevel"))
                        local tier=card:GetAttribute("Rarity")
                        local equipped=card:GetAttribute("Equipped")
                        local k=tostring(id)
                        local old=byId[k]
                        if not old then
                            old={name=name:upper(),lv=lv}
                            byId[k]=old
                        end
                        old.lv=old.lv or lv
                        if old.name~=name:upper() or old.lv~=lv then old.conflict=true end
                        if cap then old.cap=merge(old.cap,cap) end
                        if type(tier)=="string" then old.rarity=merge(old.rarity,tier:upper()) end
                        if type(equipped)=="boolean" then
                            if old.equipped~=nil and old.equipped~=equipped then old.conflict=true end
                            old.equipped=equipped
                        end
                    end
                end
            end
            local count=0
            for _,r in pairs(byId) do
                if not r.conflict and (u.scope==3 or u.scope==1 and r.equipped or
                    u.scope==2 and u.rarity and u.rarity~="" and r.rarity==u.rarity) then
                    count=count+1
                    log("Upgrade | "..r.name.." • "..tostring(r.lv or "?").."/"..tostring(r.cap or "?").." • "..u.plan(r))
                else
                    log("Upgrade | "..r.name.." • skipped: "..(r.conflict and "conflicting identity" or u.scope==1 and "not verified equipped" or "rarity "..tostring(r.rarity or "unknown").." / filter "..tostring(u.rarity or "?")))
                end
            end
            return byId,count
        end
        function u.review(screen)
            if not u.level and not u.awaken then return report("Both checks OFF") end
            if not screen then return report("Waiting for Heroes") end
            log("Upgrade | Level "..(u.level and "ON" or "OFF").." / Awaken "..(u.awaken and "ON" or "OFF").." / "..u.filter.Text)
            local hud=at(screen,"HUD")
            if hud then loadout.scan(hud,true) end
            local cards,count=roster(screen)
            local result,detail,visited=nil,nil,{}
            for _,line in ipairs(scanText(screen)) do
                if line.t:match("^LV%.?%s*%d+%s*/%s*%d+$") then
                    local p=line.v.Parent
                    while p and p~=screen and not visited[p] do
                        visited[p]=true
                        local r=readPanel(p)
                        if r then
                            if r.awakePanel then
                                if detail then return report("Ambiguous hero selection") end
                                detail=r
                            else
                                if result then return report("Ambiguous XP panel") end
                                result=r
                            end
                            break
                        end
                        p=p.Parent
                    end
                end
            end
            local r=result or detail
            if not r then return report(count.." verified matches / see Log. Open Heroes or LEVEL UP.") end
            if r.conflict or not r.name or r.name=="" then return report("Hero or level ambiguous / skipped") end
            if result and detail and not detail.conflict and detail.name==r.name and detail.lv==r.lv and detail.cap==r.cap
                and (not r.uid or not detail.uid or r.uid==detail.uid) then
                r.equipped=detail.equipped
                r.rarity=r.rarity or detail.rarity
                r.uid=r.uid or detail.uid
            end
            local card=r.uid and cards[tostring(r.uid)]
            if card then
                if card.conflict or card.name~=r.name or card.lv and card.lv~=r.lv or card.cap==false or card.cap and card.cap~=r.cap
                    or card.equipped==false and r.equipped or card.equipped and r.swap then return report("Conflicting hero state / recheck") end
                r.equipped=r.equipped or card.equipped
                r.rarity=r.rarity or card.rarity
            end
            local prev=u.previous
            if prev and prev.uid and prev.uid==r.uid then
                if prev.name~=r.name then
                    log("Upgrade | Form changed • "..prev.name.." > "..r.name.." / verify Awaken in game")
                elseif r.lv>prev.lv then log("Upgrade | Level observed • "..r.name.." "..prev.lv.." > "..r.lv) end
                for _,k in ipairs(u.types) do
                    if prev[k] and r[k] and prev[k].have>r[k].have then
                        log("Upgrade | "..k.." scroll balance decreased by "..(prev[k].have-r[k].have))
                    end
                end
            end
            u.previous=r
            for _,k in ipairs(u.types) do
                if r[k] and r[k].have then ui.observeQty(k.." XP Scroll",r[k].have) end
            end
            if detail and not detail.conflict then
                local root=detail.panel
                while root.Parent and root.Parent~=screen and root.Parent.Name~="HUD" do root=root.Parent end
                loadout.scan(root,false)
            end
            report(r.name.."  /  Lv "..r.lv.." / "..r.cap.."\n"..u.plan(r))
        end
        function u.check(now)
            if u.busy or now<(u.cool or 0) then return end
            u.busy,u.cool=true,now+0.5
            if now>=u.due then u.due=now+u.minutes*60 end
            local ok=pcall(u.review,at(playerGui,"RollBrawl"))
            u.busy=false
            if not ok then report("Panel unreadable / skipped") end
            if u.level or u.awaken then log("Upgrade | Next review in "..math.ceil((u.due-now)/60).." min") end
        end
        function u.tick(hud,now)
            if not (u.level or u.awaken) or now<u.due or now<(u.retry or 0) then return end
            u.retry=now+10
            local state=rewardText(at(hud,"panel","Label"))
            if ui.solo.raidTitle(state) or state:find("BOSS RUSH",1,true) or ui.rush.phase~=0 or ui.world.active
                or ui.event.active or running(hud) or readResults(hud,true) then return end
            u.check(now)
        end
        u.inspect.Activated:Connect(function() u.check(os.clock()) end)
    end
    local function sampleGear(hud)
        local now=os.clock()
        if now<nextGear then return end
        nextGear=now+2
        local screen=at(playerGui,"RollBrawl") or hud
        local nodes=screen:GetDescendants()
        -- Only inspect explicitly marked cards while inventory is already visible.
        if now>=(loadout.nextInventoryProof or 0) then
            loadout.nextInventoryProof=now+60
            for _,v in ipairs(nodes) do
                if v:IsA("GuiObject") and v:GetAttribute("InventoryType") and isVisible(v) then
                    pcall(loadout.tradeCard,v)
                end
            end
        end
        sampleInventory(screen,nodes)
        pcall(inspectEquipment,screen,nodes)
        local value,named,count,wearers,items=readGear(screen,nodes)
        saveNames()
        observeGear(value,named,count,wearers,items)
    end
    -- Persisted selections only. Interruptions (Rush, events, food) never choose this value.
    local function mainSettings()
        local m,r,st=ui.mainMode,ui.solo,ui.story
        local mode=({[0]="OFF","Story","Infinity","Raid"})[m]
        local boss=r.bosses[r.index]
        local difficulty=({"KEEP","NORMAL","NIGHTMARE","ABYSS"})[r.difficulty+1]
        if not mode or not boss or not difficulty then return end
        local signature=table.concat({mode,boss[1],difficulty,st.value or "",st.world},"|")
        return signature,{account=player.Name,mode=mode,boss=boss[1],difficulty=difficulty,
            stage=st.value,world=st.world,auto=m~=0}
    end
    local modeSync={}
    local pathVault=key.."_vault.txt"
    local token,nextSend,pending=nil,0,{}
    local config,generation=nil,0
    local function status(msg)
        ui.vault.PlaceholderText="APL Vault / "..msg
    end
    -- Persist failed deliveries only. Never checkpoint credentials or an inferred scan time.
    function loadout.checkpoint(clear)
        local file=key.."_vault_pending.json"
        if clear and not loadout.savedQueue then return end
        loadout.savedQueue=true
        local ok=pcall(function()
            local value=clear and "{}" or game:GetService("HttpService"):JSONEncode({
                account=player.Name,url=config.url,items=pending,gear=gearPending,parts=loadout.dirty,ledger=drops.pending})
            write(file,value)
        end)
        if ok then loadout.savedQueue=not clear else log("Vault | Local retry checkpoint unavailable") end
    end
    function loadout.restoreQueue()
        local http=game:GetService("HttpService")
        local q=http:JSONDecode(read(key.."_vault_pending.json"))
        if type(q)~="table" or q.account~=player.Name or q.url~=config.url then return end
        loadout.savedQueue=true
        if type(q.items)=="table" then
            for k,v in pairs(q.items) do
                if type(k)=="string" and #k<=80 and not k:find("[%.%$#%[%]/%c]") then ui.observeQty(k,v) end
            end
        end
        for _,k in ipairs({"lt","lg","lp","lb","tv"}) do
            local v=type(q.parts)=="table" and q.parts[k]
            if type(v)=="string" and #v<=31000 then loadout.dirty[k]=v end
        end
        if type(q.ledger)=="string" and #q.ledger<=31000 then drops.pending=q.ledger end
        if type(q.gear)~="string" or #q.gear>31000 then return end
        local g=http:JSONDecode(q.gear)
        if type(g.at)~="number" or g.at<=0 or g.at>os.time() or type(g.bag.rows)~="table" or #g.bag.rows~=g.bag.count then return end
        gearPending=q.gear
        loadout.pendingAt,loadout.pendingCount=g.at,g.bag.count
        log("Vault | Restored pending gear • scanned "..g.at)
    end
    local function setKey(raw,save)
        raw=raw:match("^%s*(.-)%s*$")
        if raw=="OFF" then raw="" end
        local nextConfig
        if raw~="" then
            local decoded,value=pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
            if not decoded or type(value)~="table" or value.v~=1 or type(value.password)~="string" or #value.password~=64 or not value.password:match("^[a-f0-9]+$") then
                status("Invalid pairing / copy from Dashboard") return
            end
            local url,webKey=value.url,value.webKey
            if type(url)~="string" or not (url:match("^https://[a-z0-9%-]+%.firebaseio%.com$") or url:match("^https://[a-z0-9%-]+%.[a-z0-9%-]+%.firebasedatabase%.app$")) or type(webKey)~="string" or #webKey<20 or #webKey>128 or not webKey:match("^[A-Za-z0-9_%-]+$") then
                status("Invalid Firebase configuration") return
            end
            nextConfig={url=url,webKey=webKey,password=value.password}
        end
        generation=generation+1
        config=nextConfig
        token=config and config.password or nil
        pending,nextSend={},0
        loadout.report,loadout.cycle,loadout.previous,loadout.gameCount=nil,nil,nil,nil
        modeSync={}
        ui.modeChanged=true
        gearPending,lastGear,candidate=nil,nil,nil
        loadout.groups,loadout.pendingAt,loadout.pendingCount=nil,nil,nil
        loadout.lastGearSync,loadout.lastSyncedScan,loadout.inventorySync=nil,nil,nil
        loadout.scanAt,loadout.stableAt,loadout.awaitGear,loadout.scanIssue=nil,nil,nil,nil
        loadout.trade,loadout.nextInventoryProof=nil,nil
        loadout.bag,loadout.observed=nil,{}
        loadout.profiles={}
        loadout.opened=setmetatable({},{__mode="k"})
        drops.state,drops.pending=nil,nil
        loadout.last,loadout.dirty,loadout.cache,loadout.notes={},{},{},{}
        status(token and "Paired / OFF to clear" or "Paste pairing from Dashboard")
        if save and not token then loadout.savedQueue=true;loadout.checkpoint(true) end
        if save and not pcall(write,pathVault,raw) then log("Vault | Key change not saved") end
    end
    local ok,old=pcall(read,pathVault)
    setKey(ok and type(old)=="string" and old or "",false)
    ui.vault.FocusLost:Connect(function()
        local raw=ui.vault.Text
        ui.vault.Text=""
        if raw~="" then setKey(raw,true) end
    end)
    function ui.observeQty(n,v)
        if token and type(v)=="number" and v>=0 and v<=9007199254740991 and v%1==0 then pending[n]=v end
    end
    if token then pcall(loadout.restoreQueue) end
    -- Pairing is stored locally; no Firebase configuration or credentials in git.
    -- Persist the start of each attempt, including interrupted scans.
    local state,checkAt=nil,os.clock()+12
    ui.itemBox.FocusLost:Connect(function()
        local n=tonumber(ui.itemBox.Text:match("^%s*(%d+)%s*$") or "")
        if n and n<=1440 then
            if n~=ui.itemMinutes then
                ui.itemMinutes=n
                if state then state.cancel="Interval changed" end
                savePreferences()
                log("Vault | Item check "..(n==0 and "OFF" or "every "..n.." min"))
            end
        else log("Vault | Enter 0–1440 whole minutes") end
        ui.itemBox.Text=tostring(ui.itemMinutes)
    end)
    local function stopScan(now,reason)
        if state then
            if reason:find("Timeout",1,true) or reason:find("failed",1,true) then
                ui.nav.failed("Inventory",state,reason,now)
            else
                if reason=="Inventory check finished" then ui.nav.confirm("Inventory",state,"Inventory complete") end
                ui.nav.release(state)
            end
            ui.nav.inventory=nil
        end
        if state and loadout.awaitGear then
            loadout.scanIssue=reason.." / "..(loadout.scanIssue or "gear not observed")
            log("Vault | Gear scan failed • "..loadout.scanIssue.." • existing data retained")
            loadout.awaitGear=nil
            candidate=nil
        end
        loadout.scanResult=reason
        state=nil
        checkAt=now+1
        log("Vault | "..reason)
        return false
    end
    function ui.closeFor(screen,anchor)
        local p=anchor and anchor.Parent
        while p and p~=screen and p.Name~="HUD" do
            local found
            for _,v in ipairs(p:GetDescendants()) do
                if v:IsA("GuiButton") and isVisible(v) then
                    local n=v.Name:lower():gsub("[_%- ]","")
                    local label=rewardText(v)
                    if label=="" then label=rewardText(at(v,"Label")) end
                    if n=="close" or n=="closebtn" or n=="closebutton" or n=="btnclose" or n=="xbutton"
                        or n=="closebag" or n=="closeinventory" or n=="closegear" or n=="closeheroes"
                        or n=="exit" or n=="x" or label=="X" or label=="×" or label=="✕" or label=="CLOSE" or label=="ปิด" then
                        if found then return end
                        found=v
                    end
                end
            end
            if found then return found end
            p=p.Parent
        end
    end
    local function activateNav(v)
        if not v or not isVisible(v) or not overButton(v,buttonCenter(v)) then return false end
        return pcall(firesignal,v.Activated,nil,1)
    end
    function ui.visibleBag()
        local screen=at(playerGui,"RollBrawl")
        if not screen then return end
        for _,r in ipairs(scanText(screen)) do
            if r.t=="BAG" or r.t=="INVENTORY" or r.t=="กระเป๋า" or r.t=="คลัง" then
                local p=r.v.Parent
                while p and p~=screen and p.Name~="HUD" do
                    local lines=scanText(p)
                    if (has(lines,"ALL") or has(lines,"ทั้งหมด")) and
                        (has(lines,"EGGS & BAGS") or has(lines,"ไข่และถุง") or has(lines,"KITCHEN") or has(lines,"ครัว")) then
                        return p
                    end
                    p=p.Parent
                end
            end
        end
    end
    function ui.pressBagClose(panel)
        local found
        for _,b in ipairs(panel:GetDescendants()) do
            if b:IsA("GuiButton") and isVisible(b) then
                local name=b.Name:lower():gsub("[ _%-]","")
                local label=rewardText(b)
                if label=="" then label=rewardText(at(b,"Label")) end
                local named=name=="close" or name=="closebtn" or name=="closebutton" or name=="btnclose"
                    or name=="x" or name=="xbutton" or name=="closebag" or name=="closeinventory"
                if (label=="" and named) or label=="X" or label=="×" or label=="✕" or label=="CLOSE" or label=="ปิด" then
                    if found then return false end
                    found=b
                end
            end
        end
        return found and found.Active and found.Interactable and activateNav(found)
    end
    local function idleInventory(hud,now,free)
        if not state and token and ui.itemMinutes>0 and not free and os.time()>=ui.lastItems+ui.itemMinutes*60 then
            loadout.scanResult="waiting for idle game"
        end
        if not state and (ui.itemMinutes==0 or not token or not free
            or os.time()<ui.lastItems+ui.itemMinutes*60) then return false end
        if now<checkAt then return state~=nil end
        checkAt=now+0.5
        local busy=not hud or type(firesignal)~="function" or inputBusy(true)
        local paused=busy or not free or not token or ui.itemMinutes==0 or now<(ui.manualUntil or 0)
        if paused and not state then return false end
        if paused then state.cancel=state.cancel or "Scan interrupted" end
        if busy then return true end
        local screen=at(playerGui,"RollBrawl") or hud
        local list=scanText(screen)
        local bag,heroes,gear
        for _,r in ipairs(list) do
            local t=r.t
            if (t=="BAG" and not owner(r.v,screen) and itemPanel(r.v,screen)) or t=="INVENTORY" or t=="คลัง" or t:find("EGGS & BAGS",1,true) or t:find("ไข่และถุง",1,true) then bag=r.v end
            if t=="HEROES" or t=="ฮีโร่" or t=="ฮีโร" then
                if not owner(r.v,screen) then heroes=r.v end
            end
            if t:match("^BAG%s*%d+%s*/") or t:match("^กระเป๋า%s*%d+%s*/") then gear=r.v end
        end
        local tab=button(list,screen,"GEAR","เกียร์")
        if not state then
            local roll=at(hud,"Roll","panel")
            if bag or heroes or gear or tab or (roll and isVisible(roll)) or running(hud) or readResults(hud,true) then return false end
            local open=button(list,screen,"BAG","กระเป๋า")
            local attempt={step="bag",since=now}
            if not ui.nav.allow("Inventory",attempt,"BAG",now) then return false end
            if not activateNav(open) then
                ui.nav.release(attempt);checkAt=now+10;return false
            end
            state=attempt;ui.nav.inventory=state
            ui.nav.sent(state,open,"BAG")
            loadout.scanResult="scan started"
            ui.lastItems=os.time()
            savePreferences()
            candidate=nil
            loadout.awaitGear=true
            loadout.scanAt=ui.lastItems
            loadout.bag,loadout.scanIssue=nil,nil
            log("Vault | Inventory scan started")
            return true
        end
        local s=state
        if s.step=="bag" and bag then ui.nav.current="BAG" end
        local age=now-s.since
        if age>(s.step=="gear" and 14 or 8) then s.cancel=s.cancel or ("Timeout / "..s.step) end
        local function move(step) s.step,s.since,s.retry=step,now,nil;return true end
        -- Only dismiss windows reached by this scan. Wait for disappearance
        -- before opening another window, even if activation returned success.
        local function closeOwned(anchor)
            if now<(s.retry or 0) then return end
            s.retry=now+1.5
            activateNav(ui.closeFor(screen,anchor))
        end
        if s.cancel then
            s.cleanup=s.cleanup or now
            local anchor
            if s.step=="bag" then anchor=bag
            elseif s.step~="heroes" then
                if s.step=="gear" or s.step=="done" then anchor=gear end
                anchor=anchor or heroes or tab
            end
            if anchor then
                if now-s.cleanup>=8 then return stopScan(now,s.cancel.." / close not confirmed") end
                closeOwned(anchor)
            elseif age>=2 or s.step=="heroes" or s.step=="exit" then
                return stopScan(now,s.cancel)
            end
            return true
        end
        if s.step=="bag" then
            if bag and not s.allRequested then
                local panel,all=itemPanel(bag,screen)
                if panel and all and all.Active and all.Interactable and all:GetAttribute("Selected")~=true then
                    if activateNav(all) then s.allRequested=true;loadout.bagRead=nil;return true end
                end
            end
            if bag and age>=4 then
                if not s.sampled then
                    local panel=itemPanel(bag,screen)
                    if panel then
                        local rows=loadout.scanInventory(panel)
                        if not next(rows) and age<7 then return true end
                        local n=0
                        for _,row in pairs(rows) do if row then n=n+1 end end
                        log("Vault | BAG ALL • "..n.." quantities • unread retained")
                    else
                        if age<7 then return true end
                        loadout.note("BAG ALL","inventory panel unavailable")
                        log("Vault | Inventory panel unavailable • existing data retained")
                    end
                    s.sampled=true
                end
                closeOwned(bag)
            elseif not bag and s.sampled then return move("heroes") end
        elseif s.step=="heroes" and not bag and age>=1 then
            if tab or heroes or gear then return stopScan(now,"Heroes already open") end
            local open=button(list,screen,"HEROES","ฮีโร่") or button(list,screen,"HERO","ฮีโร")
            if activateNav(open) then return move("tab") end
        elseif s.step=="tab" and tab and not bag and not gear then
            if not s.heroesRead then
                -- Capture only the visible Heroes panel containing the real gear tab.
                local panel=tab
                while panel and panel.Parent and panel.Parent~=screen and panel.Parent~=hud do panel=panel.Parent end
                if panel and panel~=hud and panel~=screen and not loadout.opened[panel] then
                    loadout.scan(panel,false)
                    loadout.opened[panel]=now+900
                end
                s.heroesRead=true
            end
            if activateNav(tab) then candidate=nil;nextGear=now+0.5;return move("gear") end
        elseif s.step=="gear" and gear and not loadout.awaitGear and age>=2 then
            closeOwned(gear)
            return move("done")
        elseif s.step=="done" then
            if gear then closeOwned(gear)
            elseif heroes or tab then return move("exit")
            else return stopScan(now,"Inventory check finished") end
        elseif s.step=="exit" then
            if heroes or tab then closeOwned(heroes or tab)
            else return stopScan(now,"Inventory check finished") end
        end
        return true
    end
    function ui.idleInventory(hud,now,free)
        local ok,result=pcall(idleInventory,hud,now,free)
        if ok then return result end
        if state then
            state.cancel="Inventory check failed"
            state.failedAt=state.failedAt or now
            if now-state.failedAt<10 then return true end
        end
        return stopScan(now,"Inventory check skipped")
    end
    function ui.syncVault(hud,roll)
        if not token or not config then return end
        if roll and isVisible(roll) then ui.observeQty("Pity",readPity(roll)) end
        local ok=pcall(loadout.panels,hud)
        if not ok then loadout.note("UI","panel scan failed") end
        if ui.itemMinutes>0 and not pcall(sampleGear,hud) then
            candidate=nil
            loadout.scanIssue="gear scanner error"
        end
        local now,sync=os.clock(),modeSync
        local untilInventory=ui.lastItems+900-os.time()
        local align=ui.itemMinutes==15 and untilInventory<=20 and not gearPending and now>=nextSend
        if (align or state) and now>=nextSend then sync.waitSince=sync.waitSince or now else sync.waitSince=nil end
        local regular=now>=nextSend and (not state and not align or now-(sync.waitSince or now)>=45)
        if sync.sending or (not regular and not ui.modeChanged) then return end
        if not regular and sync.revision==ui.modeRevision and now<(sync.retry or 0) then return end
        local signature,selection=mainSettings()
        ui.modeChanged=false
        sync.revision=ui.modeRevision
        if not regular and (not signature or signature==sync.sent) then return end
        local parts,teamSent,teamDetected={}
        if regular then
            nextSend=now+900
            sync.waitSince=nil
            loadout.coverage=nil
            -- Check existing team containers outside HUD once per regular sync.
            local screen=at(playerGui,"RollBrawl")
            if screen and hud and screen~=hud then
                for _,v in ipairs(screen:GetDescendants()) do
                    local k=v.Name:lower():gsub("[^a-z0-9]","")
                    if k=="equippedteam" or k=="teamslots" or k=="equippedheroes" or k=="activefighters" or k=="equippedpets" or k=="activepets" or k=="equippedbeasts" or k=="activebeasts" then
                        local p=v
                        while p and p~=hud and p~=screen and p:GetAttribute("Active")~=false and not p.Name:lower():find("template") do p=p.Parent end
                        if p==screen then loadout.scan(v,false) end
                    end
                end
            end
            loadout.scan(hud,true)
            if loadout.observed.lt and loadout.bag then
                local joined=pcall(loadout.worn,loadout.bag)
                if not joined then loadout.panelIssue="gear owner join failed";loadout.note("Gear","join failed") end
            end
            for i=1,2 do
                local filled,empty=0,0
                for _,row in ipairs(loadout.observed.lg and loadout.cache.lg or {}) do
                    if row.gearSlot==i and not row.retained then
                        if row.empty then empty=empty+1 else filled=filled+1 end
                    end
                end
                loadout.note("Gear "..i,"verified "..filled.." / empty "..empty..(filled+empty==0 and " / no current slot evidence" or ""))
            end
            local diagnostics={version="7.9.83",bag=loadout.coverage,slots=loadout.observed.lg==true,
                pet=loadout.observed.lp==true,beast=loadout.observed.lb==true}
            for k,v in pairs(loadout.finishTeam()) do diagnostics[k]=v end
            local function current(part)
                return loadout.observed[part] and loadout.cache[part] or {}
            end
            local pictures,matched=0,0
            for _,r in ipairs(current("lt")) do if not r.retained and r.icon then pictures=pictures+1 end end
            for _,g in ipairs(current("lg")) do
                if not g.retained and not g.empty and g.gearSlot then
                    for _,h in ipairs(current("lt")) do
                        if not h.retained and (g.owner or g.ownerSlot or g.heroName) and (not g.owner or h.uid==g.owner)
                            and (not g.ownerSlot or h.slot==g.ownerSlot) and (not g.heroName or h.name:upper()==g.heroName:upper()) then matched=matched+1;break end
                    end
                end
            end
            diagnostics.images=pictures
            diagnostics.numbered=matched
            diagnostics.pets=#current("lp")
            diagnostics.beasts=#current("lb")
            diagnostics.unslotted=loadout.unslotted
            diagnostics.lastScan=loadout.scanAt
            diagnostics.stableAt=loadout.stableAt
            diagnostics.gearAttempt=loadout.scanAt
            diagnostics.gearSnapshotAt=loadout.pendingAt
            diagnostics.gearSyncedAt=loadout.lastSyncedScan
            diagnostics.inventorySync=loadout.inventorySync
            diagnostics.gearLastSync=loadout.lastGearSync
            diagnostics.gearIssue=loadout.scanIssue or (loadout.awaitGear and "scan pending" or nil)
            diagnostics.attempt=ui.lastItems
            diagnostics.scanResult=loadout.scanResult
            diagnostics.previousSync=loadout.syncResult
            diagnostics.errorReason=loadout.panelIssue or loadout.scanIssue or (not loadout.stableAt and "no verified gear scan yet")
                or (loadout.coverage and loadout.coverage.unnumbered>0 and "missing explicit gear slot") or nil
            loadout.panelIssue=nil
            loadout.unslotted=nil
            teamSent,teamDetected=diagnostics.sent,diagnostics.detected
            local rarity=0
            for _,hero in ipairs(current("lt")) do if not hero.retained and hero.rarity then rarity=rarity+1 end end
            loadout.note("Current team","images "..pictures.."/"..teamDetected.." • rarity "..rarity.."/"..teamDetected)
            for _,info in ipairs(diagnostics.teamSlots) do
                loadout.note("Slot "..info.slot,info.status..(info.reason and " / "..info.reason or "")..(info.status=="Unknown" and info.observedAt and " / cached" or ""))
            end
            if diagnostics.errorReason then
                loadout.note("Scan issue",diagnostics.errorReason)
                local remaining=math.max(0,ui.lastItems+ui.itemMinutes*60-os.time())
                local reason=ui.itemMinutes==0 and "disabled" or state and state.step
                    or remaining>0 and ("next in "..remaining.."s") or now<checkAt and "startup or navigation delay"
                    or loadout.scanResult or "waiting for available UI"
                loadout.note("Inventory check",reason.." / "..(loadout.stableAt and "last stable "..loadout.stableAt or "no stable scan yet"))
            end
            local tradeOK,tradeBody=pcall(loadout.tradePayload)
            if tradeOK and tradeBody and not loadout.dirty.tv then loadout.dirty.tv=tradeBody end
            parts.tv=loadout.dirty.tv
            loadout.trade=nil
            loadout.bag=nil
            loadout.profiles={}
            for _,kind in ipairs({"Blue","Paid"}) do
                local group=at(hud,"Gems",kind.."Gems")
                if group then loadout.rememberItem(kind.." Gems",inspectStack(group,kind.." Gems")) end
            end
            diagnostics.inventory=loadout.inventory
            local report={}
            for _,key in ipairs({"lt","lg","lp","lb"}) do
                local value=loadout.dirty[key]
                if key=="lt" and value and not gearPending then
                    value=value:gsub('"gearSnapshotAt":%d+,',''):gsub(',"gearSnapshotAt":%d+','')
                    loadout.dirty[key]=value
                end
                if loadout.observed[key] and loadout.cache[key] then
                    local body=loadout.encode(loadout.cache[key],loadout.last[key],key=="lt" and diagnostics or nil)
                    if #body>31000 and key=="lt" then
                        diagnostics.inventory=nil;diagnostics.unslotted=nil
                        diagnostics.errorReason="unplaced gear exceeds payload limit"
                        body=loadout.encode(loadout.cache[key],loadout.last[key],diagnostics)
                    end
                    if #body<=31000 then value=body;loadout.dirty[key]=body end
                    loadout.observed[key]=nil
                end
                parts[key]=value
                report[#report+1]=key.."="..(value and #value.."B" or loadout.last[key] and "unchanged" or "unread")
            end
            log("Loadout | Payload • "..table.concat(report," "))
            for _,kind in ipairs({"Blue","Paid"}) do
                ui.observeQty(kind.." Gems",numberFrom(visibleText(at(hud,"Gems",kind.."Gems","Label"))))
            end
        end
        local post=request or http_request or settings.request
        if type(post)~="function" then status("HTTP unavailable") return end
        local data,current,currentConfig,currentGeneration=regular and pending or {},token,config,generation
        local gearAccepted,partial,delivered,ledgerOK=false,false,{},false
        local snapshotAt,snapshotCount=loadout.pendingAt,loadout.pendingCount
        local snapshot,ledger
        if regular then snapshot,ledger=gearPending,drops.pending;pending={} end
        sync.sending=true
        local accepted=false
        task.spawn(function()
            local sent,res=pcall(function()
                local http=game:GetService("HttpService")
                local headers={["Content-Type"]="application/json"}
                local function authenticate()
                local auth=post({Url="https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key="..currentConfig.webKey,
                    Method="POST",Headers=headers,Body=http:JSONEncode({email="sender@apl.invalid",password=current,returnSecureToken=true})})
                if not auth or tonumber(auth.StatusCode or auth.Status)~=200 then
                    log("Vault | Firebase sign-in failed • HTTP "..tostring(auth and (auth.StatusCode or auth.Status) or "unavailable"))
                    return nil,auth
                end
                return http:JSONDecode(auth.Body).idToken
                end
                local id,err=authenticate()
                if not id then return err end
                if type(id)~="string" or generation~=currentGeneration or not gui.Parent then return end
                local stamp={[".sv"]="timestamp"}
                local update={["accounts/"..player.Name.."/seen"]=stamp}
                if snapshot then update["accounts/"..player.Name.."/gear"]=snapshot end
                local slot=tostring(math.floor(os.time()/300)%2016)
                for name,value in pairs(data) do
                    update["accounts/"..player.Name.."/items/"..name]={v=value,t=stamp}
                end
                if next(data) then update["history/"..player.Name.."/"..slot]={seen=stamp,items=data} end
                local renewed,expired=false,false
                local function patch()
                    if expired or generation~=currentGeneration or not gui.Parent then return end
                    local response=post({Url=currentConfig.url.."/apl.json?auth="..http:UrlEncode(id),Method="PATCH",
                        Headers=headers,Body=http:JSONEncode(update)})
                    if response and tonumber(response.StatusCode or response.Status)==401 then
                        local why=tostring(response.Body or ""):lower()
                        local reason=why:find("permission denied",1,true) and "permission denied"
                            or why:find("expired",1,true) and "token expired" or "authorization rejected"
                        log("Vault | Firebase PATCH 401 • "..reason)
                        if reason=="token expired" or why:find("invalid token",1,true) or why:find("invalid auth",1,true) then
                            expired=true
                            if not renewed then
                                renewed=true
                                id=authenticate()
                                if type(id)=="string" then expired=false;return patch() end
                            end
                            return nil
                        end
                    end
                    return response
                end
                local path="accounts/__gd__"..tostring(player.UserId)
                if ledger then update[path]={seen=stamp,gear=ledger} end
                local function partPath(part) return "accounts/__"..part.."__"..tostring(player.UserId) end
                for part,value in pairs(parts) do update[partPath(part)]={seen=stamp,gear=value} end
                local modePath=partPath("pm")
                if selection then
                    update[modePath]={seen=stamp,gear=http:JSONEncode(selection)}
                end
                local base="accounts/"..player.Name
                local history="history/"..player.Name.."/"..slot
                local function send(label,body)
                    update=body
                    local result=patch()
                    local code=result and tonumber(result.StatusCode or result.Status)
                    log("Vault | "..label.." • HTTP "..tostring(code or "failed"))
                    return result,code
                end
                local function rejected(code) return code==400 or code==401 or code==403 end
                local full=update
                local result,code=send("Combined",full)
                if code==200 then
                    accepted=selection~=nil
                    gearAccepted=snapshot~=nil
                    delivered=parts
                    ledgerOK=ledger~=nil
                    return result
                end
                if not regular or not rejected(code) then return result end
                -- A failed atomic write identifies no individual failing path.
                -- Keep receipts separate, including when the inventory retry fails.
                local function inventory(values)
                    local body={[base.."/seen"]=stamp}
                    for name in pairs(values) do
                        local k=base.."/items/"..name
                        body[k]=full[k]
                    end
                    body[history]={seen=stamp,items=values}
                    return body
                end
                if snapshot then
                    local _,c=send("Gear-only",{[base.."/seen"]=stamp,[base.."/gear"]=snapshot})
                    gearAccepted=c==200
                    partial=not gearAccepted
                end
                local function extension(label,key)
                    local record=full[key]
                    if not record then return false end
                    if #record.gear>32000 then
                        partial=true
                        log("Vault | "..label.." too large • "..#record.gear.."B")
                        return false
                    end
                    local _,c=send(label.." ("..#record.gear.."B)",{[key]=record})
                    if c~=200 then partial=true end
                    return c==200
                end
                if selection then accepted=extension("Main settings",modePath) end
                if ledger then ledgerOK=extension("Drop history",path) end
                for key,value in pairs(parts) do
                    local k=partPath(key)
                    -- A separately sent team receipt cannot timestamp the gear PATCH.
                    if key=="lt" then
                        full[k].gear=value:gsub('"gearSnapshotAt":%d+,',''):gsub(',"gearSnapshotAt":%d+','')
                    end
                    if extension("Metadata "..key,k) then delivered[key]=value end
                end
                if not next(data) then return result end
                result,code=send("Inventory + history",inventory(data))
                if rejected(code) then
                    local legacy,extra,labels={},{},{}
                    for name,v in pairs(data) do
                        if inventoryNames[name:upper()] and name~="Blue Gems" and name~="Paid Gems" and name~="Pet Egg" and name~="Beast Egg" then
                            extra[name]=v
                        else legacy[name]=v end
                        labels[#labels+1]=name
                    end
                    table.sort(labels)
                    log("Inventory | Rejected batch fields • "..table.concat(labels,", "))
                    if next(legacy) and next(extra) then
                        local _,c=send("Legacy inventory + history",inventory(legacy))
                        if c==200 then
                            for k in pairs(legacy) do data[k]=nil end
                            log("Inventory | New item paths pending • check accounts and history rules")
                        end
                    end
                end
                return result
            end)
            if generation~=currentGeneration or not gui.Parent then return end
            local code=sent and res and tonumber(res.StatusCode or res.Status)
            sync.sending=false
            if accepted then
                sync.sent, sync.retry=signature,nil
            elseif signature then
                -- A rejected extension must not stall existing inventory delivery.
                if not ui.modeChanged then
                    sync.retry=os.clock()+((code==400 or code==401 or code==403 or code==200) and 300 or 30)
                    ui.modeChanged=true
                end
            end
            if not regular then return end
            if gearAccepted then
                loadout.lastGearSync,loadout.lastSyncedScan=os.time(),snapshotAt
                log("Vault | Firebase accepted: "..tostring(snapshotCount).." items • Last successful gear sync: "..loadout.lastGearSync)
                if snapshot==gearPending then gearPending=nil;loadout.pendingAt,loadout.pendingCount=nil,nil end
            elseif snapshot then
                log("Vault | Gear pending • snapshot retained")
            end
            loadout.syncResult=delivered.lt and "HTTP 200" or "loadout not acknowledged"
            if delivered.lt then log("Team | Firebase accepted "..tostring(teamSent).." rows • current "..teamDetected.."/4 • cached "..(teamSent-teamDetected)) end
            for part,value in pairs(delivered) do
                if loadout.dirty[part]==value then loadout.dirty[part]=nil end
            end
            if ledgerOK and ledger==drops.pending then drops.pending=nil end
            if next(data) then
                local total=0
                for _ in pairs(data) do total=total+1 end
                if code==200 then
                    local bagCount=0
                    for name in pairs(data) do
                        if inventoryNames[name:upper()] and name~="Blue Gems" and name~="Paid Gems" then bagCount=bagCount+1 end
                    end
                    if bagCount>0 then loadout.inventorySync=os.time() end
                    log("Inventory | "..total.." quantities • accepted • Last successful inventory sync: "..tostring(loadout.inventorySync or "no BAG receipt"))
                else
                    partial=true
                    for k,v in pairs(data) do if pending[k]==nil then pending[k]=v end end
                    log("Inventory | "..total.." pending • HTTP "..tostring(code or "failed"))
                end
            end
            status((partial or gearPending or next(loadout.dirty)) and "Partial / pending" or code==200 and "Synced / OFF to clear" or "Check sync log")
            loadout.checkpoint(not next(pending) and not gearPending and not next(loadout.dirty) and not drops.pending)
        end)
    end
end
    local function findRow(root,list,name)
        for _,r in ipairs(list) do
            if r.t==name then
                local p=r.v.Parent
                while p and p~=root do
                    local sub=scanText(p)
                    local bag,stock
                    for _,v in ipairs(sub) do
                        local n=v.t:match("X%s*([%d,]+)%s*IN BAG%s*$")
                        local m=v.t:match("^IN BAG%s*:%s*([%d,]+)$")
                        if n or m then
                            if stock then return end
                            bag,stock=n~=nil,numberFrom(n or m)
                        end
                    end
                    if stock then return p,sub,stock,bag,owner(r.v,root) end
                    p=p.Parent
                end
            end
        end
    end
    -- Accept MAX only from the selected recipe's own detail panel.
    local function recipe(root,cook,name)
        local p=cook and cook.Parent
        while p and p~=root do
            local sub=scanText(p)
            if has(sub,name) and has(sub,"MAX") and has(sub,"+") then
                for _,r in ipairs(sub) do
                    if r.t:find("IN BAG",1,true) then return end
                end
                local max=button(sub,p,"MAX")
                local group=max and max.Parent
                while group and group~=p.Parent do
                    local controls=scanText(group)
                    if has(controls,"+") then
                        local num,count,minus,plus=nil,0
                        for _,v in ipairs(controls) do
                            local n=numberFrom(v.t)
                            if n then num,count=n,count+1 end
                            if v.t=="-" or v.t=="−" then minus=v.v end
                            if v.t=="+" then plus=v.v end
                        end
                        if count==1 then return max,num,group end
                        if minus and plus and minus.AbsoluteSize and plus.AbsoluteSize then
                            local a,y=buttonCenter(minus)
                            local b=buttonCenter(plus)
                            for _,v in ipairs(controls) do
                                if numberFrom(v.t) and v.v.AbsoluteSize then
                                    local x,cy=buttonCenter(v.v)
                                    if x>a and x<b and math.abs(y-cy)<20 then return max,numberFrom(v.t),group end
                                end
                            end
                        end
                    end
                    group=group.Parent
                end
                return max
            end
            p=p.Parent
        end
    end
    local function closeKitchen(root)
        local close
        for _,obj in ipairs(root:GetDescendants()) do
            if obj:IsA("GuiButton") and isVisible(obj) then
                local key=obj.Name:lower():gsub("[_%- ]","")
                local label=textOf(obj)
                if key=="close" or key=="closebutton" or key=="closebtn" or key=="btnclose" or key=="exit" or key=="xbutton" or key=="closekitchen"
                    or key=="x" or label=="X" or label=="×" then
                    if close then return false end
                    close=obj
                end
            end
        end
        return close and send(close,"Closing Kitchen")
    end
    function food.navFail(why,now)
        local bag=food.root and isVisible(food.root) and food.root or ui.visibleBag()
        ui.nav.failed("Food",food.navAttempt,why,now)
        food.navAttempt=nil
        food.step,food.opened,food.since,food.last,food.entered,food.root=nil,nil,nil,nil,nil,nil
        food.nextAt=now+60
        if bag then ui.nav.bagCleanup={panel=bag,started=now,nextAt=now,tries=0} end
        note(why.." • retry scheduled")
    end
    local function rest(root,why)
        if why=="Kitchen timeout" then food.navFail(why,os.clock());return end
        if why:lower():find("timeout",1,true) or why:lower():find("unconfirmed",1,true) then
            ui.nav.failed("Food",food.navAttempt,why,os.clock())
        else
            ui.nav.release(food.navAttempt)
        end
        food.navAttempt=nil
        food.due=os.time()+60*food.minutes
        food.closing,food.closedAt=root,os.clock()
        food.entered,food.bagAt=nil,nil
        food.closeSent,food.root=nil,nil
        food.opened,food.last,food.pending,food.cooked,food.maxAt,food.eaten=false,nil,nil,nil,nil,0
        food.step,food.waitSince,food.since=nil,nil,nil
        food.refreshUntil,food.tries,food.reported=nil,0,nil
        savePreferences()
        if root and isVisible(root) and not inputBusy(true) then food.closeSent=closeKitchen(root) end
        note(why.." / cooldown "..food.minutes.." min")
    end
    -- Run before the shared busy check, even without a Kitchen panel or input.
    function food.expire(now)
        local q=food.pending
        local why
        if q and now>=(q.deadline or ((food.sent or now)+15)) then
            why=q.kind.." unconfirmed after 15s"
        elseif food.entered and now-food.entered>=45 then
            why="Kitchen timeout"
        elseif food.opened and food.since and now-food.since>=20 then
            food.navFail("BAG / KITCHEN timeout",now)
            return
        end
        if not why then return end
        local root=food.root
        if not root or not isVisible(root) then root=nil end
        if ui.mainMode==3 and not ui.event.active and not ui.event.transfer then
            ui.solo.pending=true
            ui.solo.after=0
            ui.event.resumeAfterFood=now+12
        end
        rest(root,why.." • released queue")
    end
    local function buffSeconds(list,sub,name)
        local function timer(t)
            local hours=t:match("(%d+)%s*H") or t:match("(%d+)%s*ชั่วโมง")
            if hours then return tonumber(hours)*3600+(tonumber(t:match("(%d+)%s*M") or t:match("(%d+)%s*นาที")) or 0)*60 end
            local h,m,s=t:match("(%d+):(%d%d):(%d%d)")
            if not h then h=0; m,s=t:match("(%d+):(%d%d)") end
            if m then return tonumber(h)*3600+tonumber(m)*60+tonumber(s) end
        end
        for _,r in ipairs(list) do
            if r.t:find(name,1,true) and timer(r.t) then return timer(r.t) end
        end
        for _,r in ipairs(sub or {}) do
            if timer(r.t) then return timer(r.t) end
        end
        if has(list,"NO FOOD ON") then return 0 end
    end
    local function navKey(t)
        return t:upper():gsub("[%s_%-]+",""):gsub("[!>]+$","")
    end
    local function foodTab(root,list,want)
        local found
        for _,r in ipairs(list) do
            local t=r.t
            if t==want or (want=="BAG" and t=="กระเป๋า")
                or (want=="KITCHEN" and (t=="ครัว" or t=="ห้องครัว")) then
                local b=owner(r.v,root)
                if not b and r.v.Parent~=root and r.v.Parent.Name~="HUD" then
                    local inner=openerInside(r.v.Parent)
                    if inner and (textOf(inner)=="" or textOf(inner)==t) then b=inner end
                end
                if b and found and b~=found then return nil end
                found=b or found
            end
        end
        if found then return found end
        for _,v in ipairs(root:GetDescendants()) do
            if v:IsA("GuiButton") and isVisible(v) then
                local key=navKey(v.Name):gsub("^TAB",""):gsub("TAB$",""):gsub("BUTTON$","")
                if key==navKey(want) and textOf(v)=="" then
                    if found and found~=v then return nil end
                    found=v
                end
            end
        end
        return found
    end
    local function navigateFood(screen,all,hud)
        local now=os.clock()
        if food.since and now-food.since>15 then
            food.navFail("BAG / KITCHEN timeout",now)
            return
        end
        if food.step==3 then note("Waiting for RECIPES / FOOD BAG");return end
        local tab=foodTab(screen,all,"KITCHEN")
        if tab then
            if send(tab,"Opening KITCHEN") then
                food.step,food.opened,food.since=3,true,now
            end
            return
        end
        if food.step==2 then note("Waiting for KITCHEN");return end
        local direct=at(hud,"Menu","Tab_bag") or at(hud,"Menu","Tab_Bag")
        local bag=direct and isVisible(direct) and openerInside(direct) or foodTab(hud,scanText(hud),"BAG")
        if send(bag,"Opening BAG") then
            food.step,food.opened,food.since=2,true,now
        end
    end
    -- Use the Rewards window containing all three tabs, never HUD-wide Claim buttons.
    local rewardTabs={"DAILY","QUESTS","ACHIEVEMENTS"}
    local function rewardNote(msg)
        if rewards.status.Text~=msg then
            rewards.status.Text=msg
            log("Rewards | "..msg)
        end
    end
    local function rewardWindow(screen,items)
        for _,item in ipairs(items) do
            if item.t=="QUESTS" then
                local p=item.v.Parent
                while p and p~=screen do
                    local list=scanText(p)
                    if has(list,"REWARDS") and has(list,"DAILY") and has(list,"ACHIEVEMENTS") then
                        return p,list
                    end
                    p=p.Parent
                end
            end
        end
    end
    local function rewardPress(obj)
        if not obj or not obj:IsA("GuiButton") or not obj.Active or not obj.Interactable or not isVisible(obj)
            or obj.AbsoluteSize.X<8 or obj.AbsoluteSize.Y<8 or not overButton(obj,buttonCenter(obj)) then return false end
        return pcall(firesignal,obj.Activated,nil,1)
    end
    -- Dismiss only a completed trade receipt, never a trade offer or confirmation.
    do
        local titles,active,nextCheck={},nil,0
        local pending=setmetatable({},{__mode="k"})
        local function watch(v)
            if (v:IsA("TextLabel") or v:IsA("TextButton")) and not v:IsDescendantOf(gui) then
                pending[v]=2
            end
        end
        for _,v in ipairs(playerGui:GetDescendants()) do watch(v) end
        local added=playerGui.DescendantAdded:Connect(watch)
        gui.Destroying:Connect(function() added:Disconnect() end)
        local function receiptButton(title)
            local panel=title.Parent
            while panel and panel~=playerGui and not panel:IsA("LayerCollector") and panel.Name~="HUD" do
                local list=scanText(panel)
                if has(list,"YOU GOT:") and has(list,"NICE!") then
                    if has(list,"PIXELMAS") or has(list,"ACCEPT") or has(list,"CONFIRM") then return end
                    local b=button(list,panel,"NICE!")
                    if not b or b:IsA("TextButton") and rewardText(b)~="" and rewardText(b)~="NICE!" then return end
                    for _,line in ipairs(list) do
                        if line.v:IsDescendantOf(b) and line.t~="NICE!" then return end
                    end
                    return b
                end
                panel=panel.Parent
            end
        end
        local function complete(v)
            return v and v:IsDescendantOf(playerGui) and rewardText(v)=="TRADE COMPLETE!"
        end
        function ui.tradeReceipt(now)
            if ui.manual.shown or now<nextCheck then return active~=nil end
            nextCheck=now+0.5
            if active and not complete(active.title) then
                log("Trade | Receipt closed")
                active=nil
            end
            if not active then
                for v,tries in pairs(pending) do
                    if (v.Text or ""):upper():find("TRADE COMPLETE!",1,true) then
                        titles[v]=true
                        pending[v]=nil
                    else pending[v]=tries>1 and tries-1 or nil end
                end
                for title in pairs(titles) do
                    if not title:IsDescendantOf(playerGui) then titles[title]=nil end
                    if complete(title) and receiptButton(title) then
                        active={title=title,attempts=0}
                        log("Trade | Receipt detected")
                        break
                    end
                end
            end
            if not active then return false end
            if active.attempts>=3 then
                if not active.warned then
                    active.warned=true
                    log("Trade | Receipt close unconfirmed • press NICE!")
                end
                return true
            end
            if not inputBusy(true) then
                local b=receiptButton(active.title)
                nextCheck=now+1
                if b and rewardPress(b) then
                    active.attempts=active.attempts+1
                    log("Trade | NICE! requested")
                end
            end
            return true
        end
    end
    do
        local c=ui.crest
        local catalog={}
        for _,row in ipairs(c.data) do catalog[row[1]:upper()]=row[2] end
        local function norm(t)return t:upper():gsub("%s+"," "):match("^%s*(.-)%s*$") end
        local function finish(msg)
            c.run=nil
            c.note.Text=msg
            c.paint()
            log("Crests | "..msg)
        end
        local function center(v)
            return v.AbsolutePosition.X+v.AbsoluteSize.X/2,v.AbsolutePosition.Y+v.AbsoluteSize.Y/2
        end
        -- Read the hero between the token heading and current crest, never from the odds grid.
        local function read(entries)
            local screen=at(playerGui,"RollBrawl")
            if not screen then return end
            local all=entries or scanText(screen)
            local roll=button(all,screen,"REROLL CREST","ROLL CREST")
            if not roll then return end
            local root=roll.Parent
            while root and root~=screen and root.Name~="HUD" do
                local list=scanText(root)
                if has(list,"CREST TOKENS") then
                    local rx,ry=center(roll)
                    local ty,hero,hy,stock,current,rarity
                    for _,v in ipairs(list) do
                        if v.t=="CREST TOKENS" then ty=select(2,center(v.v)) end
                    end
                    if not ty or ry<=ty then return end
                    for _,v in ipairs(list) do
                        local x,y=center(v.v)
                        local t=v.t
                        local q=t:gsub(",",""):match("^X?%s*(%d+)$")
                        if q and y<ty and ty-y<(ry-ty)*0.25 and x<rx+roll.AbsoluteSize.X/2 then stock=tonumber(q) end
                        if y>ty and y<ty+(ry-ty)*0.23 and t:find("%a") and not owner(v.v,root)
                            and not t:find("ODDS",1,true) and not catalog[t] and not t:find("CREST",1,true) then
                            if not hy or y<hy then hero,hy=t,y end
                        end
                        if y>ty and y<ry and x>rx then
                            if catalog[t] then current=t end
                            rarity=t:match("^(%a+) CREST$") or rarity
                        end
                    end
                    local panel=root
                    while panel and panel~=screen and panel.Name~="HUD" do
                        local items=scanText(panel)
                        if has(items,"CRESTS") and (has(items,"TEAM") or has(items,"AWAKEN")) then
                            -- Each card includes a second caption for its equipped crest.
                            -- Keep only the top name, excluding the filter row and search box.
                            local heroes,seen,cards,buttons={},{},{},{}
                            local filters={ALL=true,["IN TEAM"]=true,["NO CREST"]=true,TEAM=true,GEAR=true,
                                CRESTS=true,AWAKEN=true,HEROES=true,LOCKED=true,["SHOW ODDS"]=true,["HIDE ODDS"]=true}
                            for _,v in ipairs(items) do
                                local name=v.t
                                local b=owner(v.v,panel)
                                if b and not v.v:IsDescendantOf(root) and not filters[name] and not catalog[name]
                                    and name:find("%a") and not v.v:IsA("TextBox") then
                                    local x,y=center(v.v)
                                    if x<rx and y>ty and (not cards[b] or cards[b].y>y) then
                                        cards[b]={name=name,y=y}
                                    end
                                end
                            end
                            for _,v in ipairs(items) do
                                local b=owner(v.v,panel)
                                if cards[b] and cards[b].name==v.t then
                                    local name=v.t
                                    if not seen[name] then
                                        heroes[#heroes+1]=name
                                        buttons[name]=b
                                        seen[name]=true
                                    elseif buttons[name]~=b then buttons[name]=nil end
                                end
                            end
                            return {screen=screen,all=all,roll=roll,hero=hero,stock=stock,current=current,
                                first=has(list,"ROLL CREST") and has(list,"NO CREST YET"),rarity=rarity,buttons=buttons,
                                heroes=heroes,panel=panel,items=items,odds=has(items,"HIDE ODDS")}
                        end
                        panel=panel.Parent
                    end
                    return
                end
                root=root.Parent
            end
        end
        local function choose(delta)
            if c.run then return end
            local v=read()
            if not v then return finish("Open Heroes > Crests in game first") end
            if delta==0 then
                if not v.hero then return finish("Cannot verify hero name") end
                c.hero.Text=v.hero
            else
                if v.odds or #v.heroes==0 then return finish("Hide odds or select hero in game, then USE CURRENT HERO") end
                local i=delta==1 and 0 or 1
                for j,name in ipairs(v.heroes) do if name==norm(c.hero.Text) then i=j end end
                c.hero.Text=v.heroes[(i-1+delta)%#v.heroes+1]
            end
            c.note.Text="Active: "..(v.hero or "?").."  /  Tokens: "..(v.stock or "?").."\nTurn off game Auto and Auto Skip"
        end
        c.prev.Activated:Connect(function()choose(-1)end)
        c.next.Activated:Connect(function()choose(1)end)
        c.read.Activated:Connect(function()choose(0)end)
        c.start.Activated:Connect(function()
            if c.run then return finish("Stopped • check any pending roll") end
            local limit=tonumber(c.limit.Text)
            if not limit or limit%1~=0 or limit<1 or limit>10000 then return finish("Enter 1–10,000 rolls") end
            local hero=norm(c.hero.Text)
            if hero=="" then return finish("Choose a hero first") end
            if ui.request or launch or rewards.run or food.entered or food.opened or food.pending or ui.checkingItems then
                return finish("Busy • finish current action first")
            end
            c.run={hero=hero,target=c.data[c.selected][1]:upper(),used=0,limit=limit,phase="select",nextAt=os.clock()+0.3,deadline=os.clock()+12}
            c.note.Text="Checking "..hero
            c.paint()
        end)
        -- Require a hero-specific comparison. Ignore the old (left) crest.
        local function result(keep,equip,screen,r)
            local p=keep.Parent
            while p and p~=screen and p.Name~="HUD" do
                if equip:IsDescendantOf(p) then
                    local list=scanText(p)
                    if has(list,"CREST TOKENS") or has(list,"REROLL CREST") then return end
                    local marker,hero,oldHero
                    for _,line in ipairs(list) do
                        local t=line.t:gsub("’","'")
                        hero=t:match("^CHANGE (.+)'S CREST%?$") or hero
                        oldHero=t:match("^NOW ON (.+)$") or oldHero
                        if t=="NEW CREST!" or t=="NEW CREST" then marker=line.v end
                    end
                    local expected=r.hero:gsub("’","'")
                    if (hero and hero~=expected) or (oldHero and oldHero~=expected) then return "wrong" end
                    if marker and (hero or oldHero) then
                        local lx=center(keep)
                        local ex,ey=center(equip)
                        local mx,my=center(marker)
                        local mid=(lx+ex)/2
                        if ex<=lx or mx<=mid or my>=ey then return end
                        local found,grade
                        for _,line in ipairs(list) do
                            local x,y=center(line.v)
                            if x>mid and y>my and y<ey then
                                local t=line.t
                                if catalog[t] then
                                    if found and found~=t then return end
                                    found=t
                                end
                                local tier=t:match("^(%a+) CREST$")
                                if tier=="SECRET" then return "review",found or "SECRET" end
                                if tier then grade=tier end
                            end
                        end
                        if found==r.target or catalog[found]=="Secret" then return "review",found end
                        if found and grade==catalog[found]:upper() then return "skip",found end
                        if not found and (grade=="COMMON" or grade=="EPIC") then return "skip",grade end
                        return
                    end
                end
                p=p.Parent
            end
        end
        function c.tick(now)
            local r=c.run
            if not r then return end
            if launch or ui.request or page~="Crests" or logOpen or compact or norm(c.hero.Text)~=r.hero or tonumber(c.limit.Text)~=r.limit then return finish("Stopped • selection or page changed") end
            if now<r.nextAt then return end
            r.nextAt=now+0.45
            if now>r.deadline then return finish("No confirmation • check result in game") end
            if inputBusy(true) then return end
            local screen=at(playerGui,"RollBrawl")
            if not screen then return end
            local all=scanText(screen)
            local keep=button(all,screen,"KEEP OLD","KEEP OLD CREST")
            local equip=button(all,screen,"EQUIP NEW","EQUIP NEW CREST")
            if keep or equip then
                if r.phase=="kept" then return end
                if r.phase~="result" then return finish("Resolve existing roll in game first") end
                if not keep or not equip then return end
                local action,name=result(keep,equip,screen,r)
                if action=="review" then return finish(name.." • review and EQUIP NEW in game") end
                if action=="wrong" then return finish("Hero mismatch • review in game") end
                if action~="skip" then r.seen=nil;return end
                -- Wait for the comparison to settle before discarding a roll.
                if r.seen~=name or r.keep~=keep then r.seen,r.keep=name,keep;return end
                if r.used>=r.limit then return finish("Limit reached • review last roll") end
                if not rewardPress(keep) then return finish("KEEP OLD blocked") end
                r.phase="kept"
                r.deadline=now+6
                return
            end
            if r.phase=="result" then return end
            local v=read(all)
            if not v or not v.hero then
                if r.phase=="first" or r.phase=="kept" then return end
                return finish("Open Heroes > Crests • cannot verify hero")
            end
            if v.odds then return finish("Press HIDE ODDS in game") end
            if has(v.items,"STOP AUTO") or has(v.items,"AUTO: ON") or has(v.items,"AUTO ON") then return finish("Stop game Auto first") end
            if v.hero~=r.hero then
                if r.phase=="switch" then return end
                if r.phase~="select" then return finish("Hero changed • stopped") end
                local b=v.buttons[r.hero]
                if not b or not rewardPress(b) then return finish("Select hero in game then USE CURRENT HERO") end
                r.phase="switch"
                return
            end
            if v.current==r.target or catalog[v.current]=="Secret" or v.rarity=="SECRET" then
                return finish("Equipped • "..(v.current or "SECRET"))
            end
            if r.used>0 and v.first and r.phase~="first" then return finish("Crest changed • check hero") end
            if r.phase=="first" then
                -- First roll equips immediately and has no KEEP OLD prompt.
                if v.first or not has(v.items,"REROLL CREST") or not v.stock or v.stock==r.before then return end
                if v.stock~=r.before-1 then return finish("Balance changed • stopped") end
                local equipped=v.current or (v.rarity=="COMMON" or v.rarity=="EPIC") and v.rarity
                if not equipped then return end
                if r.initial~=equipped then r.initial=equipped;return end
                log("Crests | First equipped • "..equipped)
                if r.used>=r.limit then return finish("First equipped • "..equipped.." / limit reached") end
                r.phase="verify"
                return
            end
            if not v.first and not v.current and v.rarity~="COMMON" and v.rarity~="EPIC" then
                return finish("Cannot verify equipped crest")
            end
            if has(v.items,"ROLL CREST") and not v.first then return finish("Check first crest in game") end
            if not v.stock or v.stock<1 then return finish("No tokens or unreadable balance") end
            if r.phase=="kept" then
                if v.stock==r.before then return end
                if v.stock~=r.before-1 then return finish("Balance changed • stopped") end
            end
            if r.used>=r.limit then return finish("Limit reached") end
            if r.phase=="switch" then
                r.phase="verify"
                return
            end
            if not rewardPress(v.roll) then return finish("Reroll blocked • check game panel") end
            r.seen,r.keep=nil,nil
            r.old,r.before,r.phase,r.deadline=v.current,v.stock,v.first and "first" or "result",now+10
            r.used=r.used+1
            c.note.Text=r.hero.." • "..r.used.." / "..r.limit.."\nWaiting for result"
            c.paint()
        end
        function c.stop()finish("Stopped • check Crests panel")end
    end
    do
    local speedButton, speedRetry, probing, capped
    local autoRetry=0
    local manual={MANUAL=true,["แมนนวล"]=true,["ด้วยตนเอง"]=true,["กำหนดเอง"]=true}
    function ui.applyBattleDefaults(hud,now)
        if not hud or now<(ui.battlePoll or 0) then return end
        ui.battlePoll=now+0.4
        if inputBusy(true) then return end
        local speed=at(hud,"Speed")
        if speed and speed~=speedButton then
            speedButton,speedRetry,probing,capped=speed,0,nil,false
        end
        local value=rewardText(at(speed,"Label")):gsub("%s",""):gsub("×","X")
        local rate=tonumber(value:match("^(%d+)X$") or value:match("^X(%d+)$") or "")
        -- Probe 2x once per control. Some modes wrap to 1x, others stay at 2x.
        if rate and rate>=3 then
            if probing then log("Play | Speed confirmed "..rate.."x") end
            probing,capped,speedRetry=nil,false,0
        elseif rate==1 or rate==2 then
            if probing and (rate==1 or now>=probing) then
                probing,capped,speedRetry=nil,true,0
                log("Play | 3x unavailable or unconfirmed, keeping 2x")
            end
            if rate==1 and now>=speedRetry and rewardPress(openerInside(speed)) then
                speedRetry=now+4
                log("Play | Speed requested 2x")
                return
            elseif rate==2 and not capped and not probing and rewardPress(openerInside(speed)) then
                probing=now+4
                log("Play | Speed requested 3x")
                return
            end
        end
        local mode=at(hud,"AutoMode")
        if not manual[rewardText(at(mode,"Label")):gsub("%s","")] then
            autoRetry=0
        elseif now>=autoRetry and rewardPress(openerInside(mode)) then
            autoRetry=now+4
            log("Play | AutoMode requested AUTO")
        end
    end
    end
    -- Bind an action only within its own card. Raid and Element share a caption.
    local function matches(names,text)
        for _,name in ipairs(names) do if name==text then return true end end
    end
    local function rushWait(req,reason)
        if req.reason==reason then return end
        if req.solo then
            req.reason=reason
            ui.solo.note.Text=reason
            log("Solo | "..reason)
            return
        end
        if req.mode~=ui.modes[4] then return end
        req.reason=reason
        ui.playNote.Text=reason
        log("Rush | "..reason)
    end
    local function rushButton(label,root)
        local obj=owner(label,root)
        if obj then return obj end
        local wrap=label.Parent
        if wrap and wrap~=root then return openerInside(wrap) end
    end
    -- Some HUD buttons are wrappers. Inspect only connection metadata when
    -- the executor exposes it; never invoke, disable or replace connections.
    function ui.nav.resolveButton(root)
        if not root or not root:IsA("GuiButton") or type(getconnections)~="function" then return root,nil end
        local function count(v)
            local counts={}
            for _,signal in ipairs({"Activated","MouseButton1Click","InputBegan"}) do
                local ok,items=pcall(function() return getconnections(v[signal]) end)
                if not ok or type(items)~="table" then return nil end
                local n=0
                for _,c in ipairs(items) do
                    local a,enabled=pcall(function() return c.Enabled end)
                    local b,connected=pcall(function() return c.Connected end)
                    if (not a or enabled~=false) and (not b or connected~=false) then n=n+1 end
                end
                counts[#counts+1]=n
            end
            return counts
        end
        local parent=count(root)
        if not parent then return root,nil end
        local chosen,chosenCounts,children=nil,nil,0
        if parent[1]+parent[2]+parent[3]==0 then
            for _,v in ipairs(root:GetDescendants()) do
                if v:IsA("GuiButton") and v.Active and v.Interactable and isVisible(v) then
                    local c=count(v)
                    if c and c[1]+c[2]>0 then
                        children=children+1;chosen=v;chosenCounts=c
                    end
                end
            end
        end
        local result=children==1 and chosen or root
        log("Navigation | Button probe • "..root.Name.." "..root.ClassName
            .." handlers A/C/I="..table.concat(parent,"/").." child matches="..children
            .." selected="..result.Name)
        return result,children==1 and chosenCounts or parent
    end
    local function rushPress(req,obj,step)
        if step=="PLAY" and obj then
            if req.playRoot~=obj then
                req.playRoot=obj
                req.playResolved,req.playHandlers=ui.nav.resolveButton(obj)
            end
            obj=req.playResolved or obj
        end
        if not obj then rushWait(req,step.." missing or ambiguous"); return false end
        if not obj.Active or not obj.Interactable or not isVisible(obj) then
            rushWait(req,step.." disabled: "..obj.Name); return false
        end
        local ok,block=overButton(obj,buttonCenter(obj))
        if not ok then
            rushWait(req,step.." blocked: "..(block and block.Name or "outside view"))
            return false
        end
        local nav=ui.nav
        local name=req.event and "Pixelmas" or req.solo and "Raid" or req.mode==ui.modes[4] and "Boss Rush" or "Main"
        if not nav.allow(name,req,step,os.clock()) or not nav.once(req,obj,step) then return false end
        if not rewardPress(obj) then nav.release(req);rushWait(req,step.." activation failed"); return false end
        nav.sent(req,obj,step)
        req.untilAt=os.clock()+12
        if step=="PLAY" then
            req.playSentAt=os.clock()
            req.playButton=obj
            ui.playNote.Text="PLAY sent • waiting for menu"
        end
        rushWait(req,step.." sent: "..obj.Name)
        return true
    end
    local function playOpener(screen,list)
        local direct=at(screen,"HUD","Menu","Tab_play") or at(screen,"HUD","Menu","Tab_Play")
        if direct and isVisible(direct) then return openerInside(direct) end
        return button(list,screen,"PLAY","เล่น")
    end
    -- Activated can be dispatched without the game opening its menu. Only
    -- try the button's second UI signal once, while the original HUD opener
    -- is still present and no menu or dialog has appeared.
    local function checkPlaySignal(req,screen,list,now)
        if not req.opened or not req.playSentAt or req.playRetryChecked
            or now-req.playSentAt<3 or req.navConfirmed then return end
        req.playRetryChecked=true
        for _,mode in ipairs(ui.modes) do
            if #mode[2]>0 then
                for _,line in ipairs(list) do
                    if matches(mode[2],line.t) then
                        log("Navigation | PLAY retry skipped • destination visible")
                        return
                    end
                end
            end
        end
        if has(list,"PLAY SOLO") or has(list,"VIEW BOSSES") or has(list,"START RUSH") then return end
        local hud=at(screen,"HUD")
        for _,v in ipairs(screen:GetDescendants()) do
            if v:IsA("GuiButton") and isVisible(v) and not (hud and v:IsDescendantOf(hud)) then
                local n=v.Name:lower():gsub("[_%- ]","")
                local t=rewardText(v)
                if n=="close" or n=="closebtn" or n=="closebutton" or n=="xbutton"
                    or n=="x" or t=="×" or t=="✕" or t=="CLOSE" then
                    log("Navigation | PLAY retry skipped • dialog visible")
                    return
                end
            end
        end
        local root=playOpener(screen,list)
        local obj=req.playButton
        if root~=req.playRoot or not obj or (obj~=root and not obj:IsDescendantOf(root))
            or not obj.Active or not obj.Interactable
            or not isVisible(obj) or not overButton(obj,buttonCenter(obj)) or inputBusy(true) then return end
        if req.playHandlers and req.playHandlers[2]==0 then
            req.playNoClickHandler=true
            log("Navigation | PLAY fallback skipped • no MouseButton1Click handler detected")
            return
        end
        local ok=pcall(function() firesignal(obj.MouseButton1Click) end)
        req.playFallback=ok
        log("Navigation | PLAY MouseButton1Click "..(ok and "sent • awaiting menu" or "unavailable"))
    end
    function ui.nav.inspectPlay(req,screen,list,now)
        if not req.opened or not req.playSentAt or req.navConfirmed then return end
        local age=now-req.playSentAt
        local stage=age>=7 and 2 or age>=2 and 1 or 0
        if stage==0 or stage<=(req.playDiagStage or 0) then return end
        req.playDiagStage=stage
        local obj=req.playButton
        local path="missing"
        if obj then
            local ok,name=pcall(function() return obj:GetFullName() end)
            path=ok and name or obj.Name
        end
        local evidence={}
        for _,line in ipairs(list) do
            local t=line.t
            if t=="PLAY" or t=="RAIDS" or t=="RAID" or t=="BOSS RUSH" or t=="INFINITY"
                or t=="STORY" or t=="VIEW BOSSES" or t=="PLAY SOLO" or t=="BAG"
                or t=="เล่น" or t=="บอสรัช" or t=="การโจมตี" then
                if #evidence<8 then evidence[#evidence+1]=t end
            end
        end
        local roots={}
        for _,v in ipairs(screen:GetChildren()) do
            if v:IsA("GuiObject") and isVisible(v) and v.Name~="HUD" and #roots<6 then roots[#roots+1]=v.Name end
        end
        local destinationLabels={}
        if req.mode then
            for _,line in ipairs(list) do
                if matches(req.mode[2],line.t) and not destinationLabels[line.t] then
                    destinationLabels[#destinationLabels+1]=line.t
                    destinationLabels[line.t]=true
                end
            end
        end
        log("Navigation | PLAY unconfirmed "..stage.." • target="..path
            .." class="..(obj and obj.ClassName or "?").." visible="..tostring(obj and isVisible(obj) or false)
            .." labels="..table.concat(evidence,"/").." panels="..table.concat(roots,"/")
            .." destination labels="..(#destinationLabels>0 and table.concat(destinationLabels,"/") or "none"))
    end
    local function playTarget(screen,list,mode)
        local found
        for _,line in ipairs(list) do
            if matches(mode[3],line.t) then
                local obj=owner(line.v,screen)
                if mode==ui.modes[4] and not obj then obj=rushButton(line.v,screen) end
                local node=obj
                while node and node~=screen do
                    local titles,correct={},#mode[2]==0
                    for _,entry in ipairs(list) do
                        if entry.v:IsDescendantOf(node) or entry.v==node then
                            for _,other in ipairs(ui.modes) do
                                if matches(other[2],entry.t) then
                                    titles[other]=true
                                    if other==mode then correct=true end
                                end
                            end
                        end
                    end
                    if correct then
                        for other in pairs(titles) do if other~=mode then correct=false end end
                        if correct then
                            if found and found~=obj then return end
                            found=obj
                        end
                    end
                    if next(titles) or correct then break end
                    node=node.Parent
                end
            end
        end
        return found
    end
    local function playDone(msg)
        local req=ui.request
        if req then
            local name=req.event and "Pixelmas" or req.solo and "Raid" or req.mode==ui.modes[4] and "Boss Rush" or "Main"
            local lower=msg:lower()
            if req.auto and (lower:find("timeout",1,true) or lower:find("unconfirmed",1,true)) then
                local failedAt=os.clock()
                ui.nav.failed(name,req,msg,failedAt)
                if req.playNoClickHandler and (name=="Raid" or name=="Main") then
                    ui.nav.retry[name]=failedAt+300
                    log("Navigation | "..name.." • PLAY did not open menu; retry in 5 min or open manually")
                end
                if req.main then ui.mainPending=true;ui.mainAfter=os.clock()+60 end
                if req.solo then ui.solo.pending=true;ui.solo.after=os.clock()+60 end
            else
                ui.nav.release(req)
                if lower:find("raid hud detected",1,true) or lower:find("in raid",1,true) or lower:find("hud confirmed",1,true)
                    or (req.main and lower:find(" active",1,true)) then
                    ui.nav.confirm(name,req,"Main / combat HUD")
                end
            end
        end
        if ui.request and ui.request.mode==ui.modes[3] then ui.solo.note.Text=msg end
        ui.playNote.Text=msg
        ui.request=nil
        log("Play | "..msg)
    end
    do
        local st=ui.story
        st.worldButton.Activated:Connect(function()
            st.world=st.world%2+1
            st.worldButton.Text="World "..st.world
            savePreferences()
        end)
        function st.parse(t)
            local a,b=t:match("^%s*(%d%d?%d?)%s*[-/]%s*(%d%d?%d?)%s*$")
            if a and tonumber(a)>0 and tonumber(b)>0 and tonumber(b)<=5 then return tonumber(a).."-"..tonumber(b) end
        end
        function st.set(value)
            st.value=value
            st.box.Text=value or ""
            ui.modes[1].control.Text=value and "Story • "..value or "Story"
            savePreferences()
        end
        st.box.FocusLost:Connect(function()
            local t=st.box.Text
            local value=st.parse(t)
            if value or t:match("^%s*$") then
                st.set(value)
                ui.playNote.Text=value and "Story • "..value or "Continue Story"
            else
                ui.playNote.Text="Use chapter-stage, e.g. 7-4"
            end
        end)
        st.reset.Activated:Connect(function() st.set(nil); ui.playNote.Text="Continue Story" end)
        local function stageCode(text)
            text=text:gsub("–","-"):gsub("—","-")
            local a,b=text:match("^(%d+)%s*%-%s*(%d+)%f[%D]")
            if a then return st.parse(a.."-"..b) end
        end
        local function find(lines,root,test)
            local hit
            for _,line in ipairs(lines) do
                if test(line.t) then
                    local b=owner(line.v,root)
                    if b and hit and hit~=b then return nil end
                    hit=b or hit
                end
            end
            return hit
        end
        local function press(req,obj,key)
            if not obj or req[key] then return end
            local parent=obj.Parent
            while parent and parent~=playerGui do
                if parent:IsA("ScrollingFrame") and req.centered~=obj then
                    req.centered=obj
                    local off={X=obj.AbsolutePosition.X-parent.AbsolutePosition.X,Y=obj.AbsolutePosition.Y-parent.AbsolutePosition.Y}
                    parent.CanvasPosition=Vector2.new(math.max(0,parent.CanvasPosition.X+off.X-parent.AbsoluteSize.X/2),
                        math.max(0,parent.CanvasPosition.Y+off.Y-parent.AbsoluteSize.Y/2))
                    return
                end
                parent=parent.Parent
            end
            if not rewardPress(obj) then
                local _,block=overButton(obj,buttonCenter(obj))
                req.reason=key.." blocked • "..(block and block.Name or obj.Name)
                ui.playNote.Text=req.reason
                return
            end
            req[key]=true
            req.reason="Waiting after "..key
            ui.playNote.Text="Story "..req.story.." • "..key
            log(ui.playNote.Text.." / "..obj.Name)
            req.untilAt=os.clock()+12
            if key=="start" then req.sent=obj; st.hold=os.clock()+8; st.started=req.story end
        end
        local titles={"STORY","STORY MODE","STORY STAGES","SELECT STAGE","STAGE SELECT","SELECT CHAPTER","SELECT WORLD","เนื้อเรื่อง","โหมดเนื้อเรื่อง","เลือกด่าน","เลือกบท","เลือกโลก"}
        -- The Story backdrop may itself be a GuiButton. Treat it as
        -- a boundary, never as the owner of a title or a stage label.
        local function panel(screen,list)
            local function inspect(node)
                local sub=scanText(node)
                local worlds,chapters,stages=0,0,0
                for _,entry in ipairs(sub) do
                    local t=entry.t
                    if t:match("^WORLD %d+") or t:match("^โลก %d+") then worlds=worlds+1 end
                    if t:match("^CHAPTER %d+") or t:match("^บทที่ %d+") or t:match("^บท %d+") then chapters=chapters+1 end
                    if stageCode(t) then stages=stages+1 end
                end
                if worlds+chapters+stages>0 and (worlds+chapters>0 or stages>=2 or has(sub,"REPLAY") or has(sub,"เล่นซ้ำ")) then
                    return node,sub
                end
            end
            local direct=at(screen,"HUD","Story") or at(screen,"Story")
            if direct and isVisible(direct) then
                local root,sub=inspect(direct)
                if root then st.modal=root;return root,sub end
            end
            for _,line in ipairs(list) do
                if matches(titles,line.t) or line.t=="WORLD 1" or line.t=="โลก 1" then
                    local node=line.v.Parent
                    while node and node~=screen and node.Name~="HUD" do
                        local root,sub=inspect(node)
                        if root and (node.Name=="Story" or has(sub,"STORY MODE") or has(sub,"โหมดเนื้อเรื่อง")
                            or has(sub,"REPLAY") or has(sub,"เล่นซ้ำ")) then st.modal=root;return root,sub end
                        node=node.Parent
                    end
                end
            end
        end
        function st.busy(hud,now)
            if ui.request and ui.request.story then return true end
            if st.modal and isVisible(st.modal) then return true end
            st.modal=nil
            if now<(st.hold or 0) then return true end
            if st.started then
                local title=rewardText(at(hud,"panel","Label"))
                if title:find("STORY",1,true) or title:find("STAGE",1,true) or title:find("ด่าน",1,true)
                    or stageCode(title)==st.started then return true end
                st.started=nil
            end
            local direct=at(hud,"Story") or at(hud and hud.Parent,"Story")
            if direct and isVisible(direct) and now>=(st.check or 0) then
                st.check=now+0.6
                panel(hud.Parent,{})
                return st.modal~=nil
            end
            return false
        end
        function st.tick(req,screen,list)
            local target=req.story
            local chapter=target:match("^%d+")
            local hud=rewardText(at(screen,"HUD","panel","Label"))
            if req.stage and stageCode(hud)==target and (hud:find("STAGE") or hud:find("STORY") or hud:find("ด่าน")) then
                playDone("Story • "..target.." active");return
            end
            local root,sub=panel(screen,list)
            if root then
                if not req.detected then
                    req.detected=true
                    log("Story | Panel "..root.Name.." / "..#sub.." labels / World "..req.world.." • "..target)
                end
                local world=find(sub,root,function(t)
                    return t=="WORLD "..req.world or t=="โลก "..req.world
                end)
                if world and not req.worldPick then
                    local alt=find(sub,root,function(t)
                        return t=="WORLD "..(3-req.world) or t=="โลก "..(3-req.world)
                    end)
                    if alt and world.BackgroundColor3 and alt.BackgroundColor3 and world.BackgroundColor3.R
                        and alt.BackgroundColor3.R and world.BackgroundColor3.R>alt.BackgroundColor3.R+0.15 then
                        req.worldPick=true
                        log("Story | World "..req.world.." already selected")
                    end
                end
                if world and not req.worldPick then
                    for _,v in ipairs(world:GetDescendants()) do
                        if v.Name:lower():match("^lock") and isVisible(v) then
                            playDone("Story • World locked");return
                        end
                    end
                    if world.Interactable and world.Active then
                        press(req,world,"worldPick")
                        req.worldAt=os.clock()
                        return
                    end
                    req.reason="World unavailable";return
                end
                if req.world==2 and not req.worldPick then req.reason="World 2 unavailable";return end
                if req.worldAt and os.clock()-req.worldAt<0.55 then return end
                if world then
                    for _,v in ipairs(world:GetDescendants()) do
                        if v.Name:lower():find("lock",1,true) and isVisible(v) then
                            playDone("Story • World locked");return
                        end
                    end
                    local other=find(sub,root,function(t)
                        return t=="WORLD "..(3-req.world) or t=="โลก "..(3-req.world)
                    end)
                    if other and world.BackgroundColor3 and other.BackgroundColor3
                        and other.BackgroundColor3.R and world.BackgroundColor3.R and other.BackgroundColor3.R>world.BackgroundColor3.R+0.15 then
                        req.reason="World selection unconfirmed";return
                    end
                end
                local chosen=false
                for _,line in ipairs(sub) do
                    if stageCode(line.t)==target and not owner(line.v,root) then
                        if line.t:match("^%d+%s*%-%s*%d+%s+%S") or (line.t==target and req.stage) then chosen=true end
                    end
                end
                if chosen then
                    local start=find(sub,root,function(t)
                        return matches({"REPLAY","PLAY AGAIN","START","START STAGE","PLAY","FIGHT","เล่นซ้ำ","เล่นอีกครั้ง","เริ่ม","เริ่มด่าน","เล่น","ต่อสู้"},t)
                    end)
                    if start then press(req,start,"start");return end
                    req.reason="Waiting for Replay / Play";return
                end
                local tile=find(sub,root,function(t) return stageCode(t)==target end)
                if tile then press(req,tile,"stage");return end
                local card=find(sub,root,function(t)
                    return matches({"CHAPTER "..chapter,"บท "..chapter,"บทที่ "..chapter},t)
                end)
                if card and not req.chapter then press(req,card,"chapter");return end
                req.reason="Stage unavailable or locked"
                return
            end
            if req.stage or req.chapter or req.worldPick then return end
            local pick=find(list,screen,function(t)
                return matches({"SELECT STAGE","STAGE SELECT","VIEW STAGES","CHANGE STAGE","เลือกด่าน","เปลี่ยนด่าน","STORY","STORY MODE","เนื้อเรื่อง"},t)
            end)
            if req.selector then
                req.reason="Continue sent • waiting for Story Mode"
                ui.playNote.Text=req.reason
                return
            end
            local go=playTarget(screen,list,ui.modes[1])
            if pick and pick~=go then press(req,pick,"selector");return end
            local storyTitle=has(list,"CONTINUE STORY") or has(list,"ดำเนินเรื่องต่อ")
            if storyTitle then
                -- Some layouts keep the title and action in separate frames.
                local action,ambiguous
                for _,line in ipairs(list) do
                    if line.t=="CONTINUE" or line.t=="ดำเนินการต่อ" then
                        local obj=rushButton(line.v,screen)
                        if obj and action and action~=obj then ambiguous=true end
                        action=obj or action
                    end
                end
                if action and not ambiguous then go=action end
                if not go or ambiguous then
                    req.reason="Continue missing or ambiguous"
                    ui.playNote.Text=req.reason
                    return
                end
            end
            if go then
                press(req,go,"selector")
                if not req.selector then ui.playNote.Text=req.reason or "Checking Continue" end
                return
            end
            if req.opened or has(list,"BOSS RUSH") or has(list,"บอสรัช") then
                req.reason="Waiting for Continue Story"
                ui.playNote.Text=req.reason
                return
            end
            press(req,playOpener(screen,list),"opened")
        end
    end
    local rush=ui.rush
    local function remaining()
        return math.max(0,math.max(rush.gameDue,rush.last+60*rush.minutes)-os.time())
    end
    local function rushReady(now)
        return rush.on and rush.phase==0 and not rush.cleanup and remaining()==0 and now>=(rush.retry or 0)
            and now>=ui.nav.untilAt and not ui.nav.resumeMain and not (ui.nav.streak>0 and ui.mainMode~=0)
    end
    function rush.entryFailed(req,now,reason)
        ui.nav.failed("Boss Rush",req,reason,now)
        rush.retry=now+300
        rush.phase=0
        rush.seen=nil
        rush.cleanup=(req.opened or req.tile or req.sent) and {owned=true, nextAt=now, started=now} or nil
        rush.paused=nil
        ui.mainPending=ui.mainMode==1 or ui.mainMode==2
        ui.mainAfter=now
        if ui.mainMode==3 then ui.solo.after=0 end
        if ui.request==req then ui.request=nil end
        ui.playNote.Text="Boss Rush retry in 5 min"
        log("Boss Rush | Entry failed • retry in 5 min • "..reason)
        log("Boss Rush | Returning to main mode")
    end
    function rush.cleanEntry(hud,now)
        local c=rush.cleanup
        if not c or not hud or inputBusy(true) or now<c.nextAt then return end
        c.nextAt=now+1.5
        local screen=at(playerGui,"RollBrawl")
        if not screen then return end
        local state=rewardText(at(hud,"panel","Label"))
        if state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true) then return end
        local list=scanText(screen)
        local detail,start=rush.detail(screen,list)
        local anchor=start
        for _,mode in ipairs(ui.modes) do
            if mode~=ui.modes[8] then
                local target=playTarget(screen,list,mode)
                if target then anchor=anchor or target;break end
            end
        end
        if detail or anchor then
            if not c.owned then
                -- Leave a menu opened by the player alone.
                return
            end
            local close=anchor and ui.closeFor(screen,anchor)
            if not close then
                if now-c.started>=12 then
                    c.nextAt=now+30;c.started=now
                    log("Boss Rush | Navigation close unconfirmed • retry cleanup")
                end
                return
            end
            if close.Active and close.Interactable then
                rewardPress(close)
                if now-c.started>=12 then c.nextAt=now+30;c.started=now end
            end
            return
        end
        rush.cleanup=nil
        rush.paused=nil
        ui.mainPending=ui.mainMode==1 or ui.mainMode==2
        ui.mainAfter=now
        if ui.mainMode==3 then ui.solo.after=0 end
        log("Boss Rush | Navigation restored • Retry cooldown active")
    end
    rush.box.FocusLost:Connect(function()
        local n=tonumber(rush.box.Text)
        if n and n>=1 and n<=1440 and n%1==0 then
            rush.minutes=n
            savePreferences()
        else
            ui.playNote.Text="Enter 1–1440 whole minutes"
        end
        rush.box.Text=tostring(rush.minutes)
    end)
    rush.auto.Activated:Connect(function()
        rush.on=not rush.on
        if not rush.on and rush.phase==0 and rush.paused and rush.resumeRaid then
            local auto=at(playerGui,"RollBrawl","HUD","RaidAutoFight")
            if rewardText(at(auto,"Label")):gsub("%s","")=="AUTORAID:OFF" then rewardPress(auto) end
            rush.paused=nil
        end
        if not rush.on and rush.phase==0 then rush.resumeRaid=false; rush.round=nil; rush.exit=nil end
        if not rush.on and rush.phase==0 and ui.request and ui.request.mode==ui.modes[4] then playDone("Auto Rush stopped") end
        layout()
        savePreferences()
    end)
    -- Phase 1 watches a running Rush. Phase 2 waits for the results to close
    -- before restoring the selected main mode. No timer starts on a start attempt.
    local function finishRush(reason)
        if rush.phase~=1 then return end
        rush.last=os.time()
        rush.phase=2
        rush.retry=0
        rush.round,rush.seen,rush.enabledFor,rush.exit=nil,nil,nil,nil
        savePreferences()
        log("Boss Rush | "..reason.." • cooldown "..rush.minutes.." min")
    end
    local function monitorRush(screen,now)
        local list=scanText(screen)
        local clear,step,stage,loss
        for _,line in ipairs(list) do
            local t=line.t
            if t:find("RUSH CLEARED",1,true) or t:find("เคลียร์บอสรัช",1,true) then clear=line.v end
            if t:match("^BOSS RUSH DEFEAT") or t:match("^RUSH DEFEAT") or t:match("^BOSS RUSH FAILED")
                or t:match("^RUSH FAILED") or t:match("^RUSH OVER") or t:match("^DEFEAT[!%s]*$")
                or t:match("^YOU LOST[!%s]*$") or t:match("^พ่ายแพ้[!%s]*$") or t:match("^แพ้[!%s]*$")
                or t:match("^บอสรัชล้มเหลว") then loss=line.v end
            if t:find("BEAST DEFEATED",1,true) or t:find("เอาชนะสัตว์ร้าย",1,true) then step=line.v end
            stage=stage or t:match("BEAST (%d+)%s*/%s*10 DOWN")
        end
        if clear or (loss and not step) then
            finishRush(clear and "10/10 cleared" or "defeat")
            local root=(clear or loss).Parent
            while root and root~=screen do
                local sub=scanText(root)
                local exit=button(sub,root,"INFINITE","อินฟินิตี้")
                if exit and (loss or has(sub,"HATCH EGG")) then
                    if not rush.exit then rush.exit=rewardPress(exit) end
                    break
                end
                root=root.Parent
            end
            return true
        end
        if rush.phase==2 then return false end
        if step then
            local root=step.Parent
            while root and root~=screen do
                local sub=scanText(root)
                local go=button(sub,root,"CONTINUE!","ดำเนินการต่อ!")
                if go and (has(sub,"QUIT & BANK") or has(sub,"ออกและเก็บ")) then
                    local off=button(sub,root,"AUTO CONTINUE: OFF","AUTO CONTINUE OFF")
                    local key=stage or go
                    if off and rush.enabledFor~=key then
                        if rewardPress(off) then rush.enabledFor=key end
                    elseif rush.round~=key and rewardPress(go) then
                        rush.round=key
                        log("Boss Rush | Continue "..tostring(stage or ""))
                    end
                    break
                end
                root=root.Parent
            end
        else
            rush.round=nil
        end
        return true
    end
    -- The HUD continues to say RAID BOSS until the result dialog is dismissed.
    -- Restrict navigation to the result container, never the live Leave Raid button.
    local function raidOutcome(screen)
        local title
        for _,v in ipairs(screen:GetDescendants()) do
            local t=rewardText(v):gsub("!+$","")
            if t=="RAID CLEARED" or t=="RAID FAILED" or t=="เคลียร์เรดแล้ว"
                or t=="เคลียร์การโจมตีแล้ว" or t=="การโจมตีสำเร็จ" then
                title=v
                break
            end
        end
        return title
    end
    local function raidResult(screen,now,forEvent)
        local title=raidOutcome(screen)
        if not title then
            rush.result=nil
            return false
        end
        local result=rush.result
        if not result or result.title~=title then
            result={title=title,started=now}
            rush.result=result
        end
        local root=title.Parent
        while root and root~=screen and root.Name~="HUD" do
            local list=scanText(root)
            local stop=button(list,root,"STOP AUTO","หยุดอัตโนมัติ")
            local back=button(list,root,"BACK","กลับ")
            local leave=button(list,root,"LEAVE","ออก")
            local target=stop or back or leave
            if target then
                if stop and result["STOP AUTO"] and leave and now-result.started>1 then
                    target=leave
                    stop,back=nil,nil
                end
                local key=stop and "STOP AUTO" or back and "BACK" or "LEAVE"
                if not result[key] and rewardPress(target) then
                    result[key]=true
                    if stop and not forEvent then rush.resumeRaid=true; savePreferences() end
                    log("Boss Rush | Raid result • "..key)
                    ui.playNote.Text="Closing Raid • "..key
                elseif now-result.started>8 and not result.warned then
                    result.warned=true
                    log("Boss Rush | Raid result still open • "..key)
                end
                return true
            end
            root=root.Parent
        end
        ui.playNote.Text="Waiting for Raid result buttons"
        return true
    end
    -- Rush priority suspends solo.queue. Recover an already open Play panel
    -- before either scheduler tries to pause RaidAutoFight under the overlay.
    function ui.solo.recoverPlay(hud,now)
        local r=ui.solo
        if now<(r.menuPoll or 0) then return false end
        r.menuPoll=now+1
        if not r.raidTitle(rewardText(at(hud,"panel","Label"))) then return false end
        local screen=at(playerGui,"RollBrawl")
        if not screen then return false end
        local entries=scanText(screen)
        local back,card
        for _,line in ipairs(entries) do
            if matches(ui.modes[8][3],line.t) then back=true end
            if matches(ui.modes[3][3],line.t) or matches(ui.modes[4][2],line.t)
                or matches(ui.modes[1][2],line.t) then card=true end
        end
        if not (back and card) then return false end
        r.menuPoll=now+12
        ui.request={mode=ui.modes[3],solo=true,auto=true,closingPlay=true,
            dismissOnly=true,nextAt=0,untilAt=now+7}
        ui.playNote.Text="Raid • closing Play"
        log("Raid | Play overlay detected • returning to battle")
        return true
    end
    function rush.queue(hud,now,busy)
        local left=remaining()
        if rush.cleanup then rush.cleanEntry(hud,now);return end
        rush.timer.Text=rush.phase==1 and "In Rush" or now<(rush.retry or 0) and "Retry • "..math.ceil(rush.retry-now).."s" or left>0 and string.format("min  %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60) or "min  •  Ready"
        if (not rush.on and rush.phase==0) or busy or ui.request or not hud or now<(rush.poll or 0) then return end
        if rush.phase==0 and not rushReady(now) then return end
        rush.poll=now+0.45
        if inputBusy(true) then return end
        if rush.phase==0 and ui.story.modal and isVisible(ui.story.modal) then
            local close
            for _,obj in ipairs(ui.story.modal:GetDescendants()) do
                if obj:IsA("GuiButton") and isVisible(obj) then
                    local name=obj.Name:lower():gsub("[_%- ]","")
                    if name=="close" or name=="closebtn" or name=="closebutton" or name=="closestory"
                        or name=="x" or rewardText(obj)=="X" then
                        if close then close=nil;break end
                        close=obj
                    end
                end
            end
            if close and now>=(rush.closeAfter or 0) and rewardPress(close) then
                rush.closeAfter=now+3
                log("Boss Rush | Closing Story menu")
            else
                ui.playNote.Text="Rush ready • close Story menu"
            end
            return
        end
        local screen=at(playerGui,"RollBrawl") or hud
        local state=(visibleText(at(hud,"panel","Label")) or ""):upper()
        local inRush=state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true)
        if inRush and rush.phase==0 and left==0 then rush.phase=1; savePreferences() end
        if rush.phase~=0 then
            if monitorRush(screen,now) then
                if rush.phase==1 then
                    if inRush or rush.round then rush.seen=now end
                    if not rush.seen then rush.seen=now end
                    if now-rush.seen>25 and state~="" and not inRush then
                        finishRush("run ended without clear")
                    end
                end
                return
            end
        end
        if now<rush.retry or (left>0 and rush.phase==0) then return end
        if launch and cooldown==0 and gui:GetAttribute("SummonStep") and not (launch.nextAt and now>=launch.nextAt) then return end
        if running(hud) or readResults(hud,true) then return end
        if rush.phase==0 and raidResult(screen,now) then
            rush.settle=now+1
            rush.reserve=now+2
            return
        end
        if now<(rush.settle or 0) then return end
        local inRaid=state:find("RAID BOSS",1,true) or state:find("บอสการบุกรุก",1,true)
        if rush.phase==2 then
            rush.exit,rush.seen=nil,nil
            if ui.mainMode==1 or ui.mainMode==2 then
                rush.phase=0; rush.resumeRaid=false; rush.paused=nil
                ui.mainPending=true; ui.mainAfter=now+0.5
                ui.story.started=nil;ui.story.hold=0
                log("Boss Rush | Returning to "..ui.modes[ui.mainMode][1])
                savePreferences()
                return
            end
            if inRaid or (ui.solo.repeatMode~=1 and not rush.resumeRaid) then
                rush.phase=0; rush.resumeRaid=false; savePreferences(); return
            end
            rush.retry=now+30
            ui.request={mode=ui.modes[3],solo=true,auto=true,restore=true,nextAt=0,untilAt=now+18}
            ui.solo.note.Text="Opening Play for Solo Raid"
            log("Boss Rush | Returning to "..ui.solo.bosses[ui.solo.index][1])
            return
        end
        if inRaid then
            if ui.solo.recoverPlay(hud,now) then return end
            local auto=at(hud,"RaidAutoFight")
            local label=rewardText(at(auto,"Label")):gsub("%s","")
            if not rush.paused and (label=="AUTORAID:ON" or label=="การโจมตีอัตโนมัติ:เปิด") then
                rush.paused=rewardPress(auto)
                if rush.paused then rush.resumeRaid=true; savePreferences() end
            end
            ui.playNote.Text="Waiting for Raid to finish"
            return
        end
        rush.paused=nil
        rush.retry=now+300
        ui.request={mode=ui.modes[4],auto=true,nextAt=0,untilAt=now+12}
        ui.playNote.Text="Opening Boss Rush"
    end
    -- Require both the detail heading and a run-specific stat before starting.
    function rush.detail(screen,list)
        local detail,found=false,nil
        for _,line in ipairs(list) do
            if matches(ui.modes[4][2],line.t) or line.t=="TAILED BEAST RUSH" then
                local root=line.v.Parent
                while root and root~=screen and root.Name~="HUD" do
                    local inside=scanText(root)
                    local stats=has(inside,"TAILED BEAST RUSH")
                    for _,r in ipairs(inside) do
                        if r.t:find("BEST RUN",1,true) or r.t:find("การวิ่งที่ดีที่สุด",1,true)
                            or r.t:match("^10%s*BOSSES$") or r.t:match("^10%s*บอส$") then stats=true end
                    end
                    if stats then
                        detail=true
                        for _,entry in ipairs(inside) do
                            if matches({"START RUSH","START BOSS RUSH","เริ่มการเร่งด่วน","เริ่มการเร่ง"},entry.t) then
                                local b=rushButton(entry.v,root)
                                if b and found and found~=b then return true end
                                found=b or found
                            end
                        end
                        if found then break end
                    end
                    root=root.Parent
                end
            end
        end
        return detail,found
    end
    local solo=ui.solo
    do
        local w=ui.world
        local function report(msg)
            ui.playNote.Text="World Boss • "..msg
            if w.status~=msg then log("World Boss | "..msg);w.status=msg end
        end
        local function resume(now)
            w.again,w.attempts,w.gap,w.resultAt=nil,nil,nil,nil
            w.fightButton,w.againButton,w.coveredAt,w.closeAt,w.closeSent=nil,nil,nil,nil,nil
            w.active,w.paused,w.waiting,w.sent,w.opened,w.back,w.started=nil,nil,nil,nil,nil,nil,nil
            ui.mainPending=ui.mainMode==1 or ui.mainMode==2
            solo.pending=ui.mainMode==3
            ui.mainAfter,solo.after=now+1,now+1
        end
        w.toggle.Activated:Connect(function()
            w.on=not w.on
            w.poll,w.retry,w.hold=0,0,false
            if not w.on and not w.active then w.endedPanel=nil;resume(os.clock()) end
            report(w.on and "Watching for spawn" or "Auto off")
            layout()
            savePreferences()
        end)
        local function readWorld(screen,hud)
            local state=rewardText(at(hud,"panel","Label"))
            local battle=state=="WORLD BOSS" or state=="บอสโลก"
            local live,dead,alert,detail,result,anchor
            local list=scanText(screen)
            for _,line in ipairs(list) do
                local t=line.t
                if t:match("^WORLD BOSS IS UP") and not t:find("00:00 LEFT",1,true) then
                    live=true
                    alert=owner(line.v,screen)
                elseif t:match("^WORLD BOSS DEFEATED") or t:match("^WORLD BOSS ESCAPED") or t:match("^WORLD BOSS .-NEXT IN") then
                    dead=true
                elseif t=="YOUR TEAM FELL" or t=="ทีมของคุณพ่ายแพ้" or t=="ทีมของคุณล้มลง"
                    or t=="FIGHT AGAIN" or t=="ต่อสู้อีกครั้ง" then
                    result=line.v
                elseif (t=="WORLD BOSS" or t=="บอสโลก") and not detail then
                    local p=line.v.Parent
                    while p and p~=screen and p~=hud do
                        local sub=scanText(p)
                        local marker,here,ended
                        for _,entry in ipairs(sub) do
                            local label=entry.t
                            -- The departure countdown can keep ticking at zero HP.
                            local status=label:gsub("<.->",""):gsub("[%s!]+$","")
                            local hp=status:gsub(",","")
                            if status=="DEFEATED" or status=="ESCAPED" or status=="พ่ายแพ้" or status=="หลบหนี"
                                or hp:match("^0%s*/%s*[1-9]%d*%s*HP$") or hp:match("^0%s*/%s*[1-9]%d*%s*พลังชีวิต$") then
                                ended=true
                            end
                            if label:match("^HE IS HERE") or label:match("^HE LEAVES IN")
                                or label:find("เขาจะออกเดินทางใน",1,true)==1 then here=true end
                            if label:match("^TOP DAMAGE %(ALL SERVERS%)") or label=="BAGS BY YOUR DAMAGE"
                                or label:find("ดาเมจสูงสุด",1,true)==1 then marker=true end
                        end
                        if here or marker then
                            if here then live=true end
                            detail,anchor=p,line.v
                            if ended then dead=true end
                            if ended or button(sub,p,"FIGHT","ต่อสู้") then break end
                        end
                        p=p.Parent
                    end
                end
                if t=="WORLD BOSS DEFEATED!" or t=="WORLD BOSS ESCAPED!" then result=line.v end
            end
            local popup
            if result then
                local p=result.Parent
                while p and p~=screen and p~=hud do
                    local sub=scanText(p)
                    local again=button(sub,p,"FIGHT AGAIN","ต่อสู้อีกครั้ง")
                    local back=button(sub,p,"BACK","กลับ")
                    if (again or back) and (has(sub,"DAMAGE DONE") or (again and back))
                        and (battle or w.active or has(sub,"WORLD BOSS DEFEATED!") or has(sub,"WORLD BOSS ESCAPED!")) then
                        popup={again=again,back=back}
                        break
                    end
                    p=p.Parent
                end
            end
            local fighting=has(list,"END FIGHT") or has(list,"จบการต่อสู้") or has(list,"สิ้นสุดการต่อสู้") or has(list,"ยุติการต่อสู้")
            return state,battle,live and not dead,alert,detail,popup,list,dead,anchor,fighting
        end
        local function update(hud,now,busy)
            if not hud or ui.request or (not w.on and not w.active) then return false end
            local screen=hud.Parent
            if not screen then return false end
            local state,battle,live,alert,detail,popup,list,dead,anchor,fighting=readWorld(screen,hud)
            local rushDue=rush.phase~=0 or rushReady(now)
                or state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true)
            local blocked=busy or inputBusy(true) or running(hud) or readResults(hud,true) or (launch and cooldown==0)
            if popup then
                w.fightButton,w.coveredAt,w.closeAt,w.closeSent=nil,nil,nil,nil
                w.active=true
                if blocked or now<(w.resultAt or 0) then return true end
                local again=w.on and live and not rushDue and popup.again
                if again and w.againButton~=again then
                    w.againButton=again
                    w.againReady=now+1.5
                end
                if again and now<w.againReady then return true end
                local target=again or popup.back
                if target and rewardPress(target) then
                    w.resultAt=now+3
                    w.back=not again
                    w.again=again and now or nil
                    w.sent,w.attempts,w.started=nil,nil,nil
                    report(again and "Fight Again" or "Back")
                end
                return true
            end
            w.resultAt,w.againButton=nil,nil
            if not detail then
                if w.closeSent then report("Boss panel closed") end
                w.fightButton,w.coveredAt,w.closeAt,w.closeSent=nil,nil,nil,nil
            end
            -- Keep ownership through BACK and late-arriving ended panels, even
            -- when the battle HUD has already switched back to waves.
            if detail and dead then w.endedPanel=true end
            if not detail and w.endedPanel then
                w.endedPanel=nil
                resume(now)
                w.staleTitle=true
                w.retry=now+5
                report("Returning to main mode")
                return false
            end
            -- The HUD and detail window can be visible together. A confirmed
            -- battle must never be treated as another invitation to fight.
            local covered=battle and (fighting or (w.active and not w.again and not w.back)
                or (w.sent and now-w.sent>=3))
            if detail and (w.endedPanel or covered or (w.sent and fighting and state=="")) then
                w.coveredAt=w.coveredAt or now
                if blocked or (not w.endedPanel and now-w.coveredAt<1) or now<(w.closeAt or 0) then return true end
                local x=ui.closeFor(detail.Parent,anchor)
                w.closeAt=now+(w.closeSent and 6 or 2)
                if x and x:IsDescendantOf(detail) and rewardPress(x) then
                    w.closeSent=true
                    report(w.endedPanel and "World Boss ended • closing panel" or "Closing boss panel • checking HUD")
                else
                    report("Waiting for World Boss close button")
                end
                return true
            end
            w.coveredAt=nil
            -- The previous WORLD BOSS title remains behind the score panel.
            -- Fight Again may open the boss detail instead of starting combat.
            if fighting or not battle then w.staleTitle=nil end
            if not detail and battle and not dead and not w.back and not w.staleTitle then
                if (w.again or w.sent) and not fighting then
                    if now-(w.again or w.sent)<8 then return true end
                    resume(now)
                    w.staleTitle=true
                    w.retry=now+5
                    report("No combat controls • retry in 5s")
                    return false
                end
                if not w.active or w.again or w.sent then report("In battle") end
                w.again,w.attempts,w.gap=nil,nil,nil
                w.active=true;w.sent=nil;w.started=nil;w.opened=nil
                return true
            end
            if detail and (w.active or w.started) and (rushDue or not w.on) and not blocked then
                local x=ui.closeFor(detail.Parent,anchor)
                if now>=(w.closeAt or 0) and x and x:IsDescendantOf(detail) and rewardPress(x) then
                    w.closeAt=now+2
                    report("Closing World Boss")
                    return true
                end
            end
            if w.active then
                if not detail and not dead and not w.back and (state=="" or w.again) then
                    w.gap=w.gap or now
                    if now-w.gap<3 then return true end
                end
                local leaving=w.back or not live or not w.on or rushDue
                resume(now)
                if leaving then
                    w.retry=now+5
                    report("Returning to main mode")
                    return false
                end
            end
            if rushDue or not w.on or now<(w.retry or 0) then return false end
            if w.started and now-w.started>=18 then
                resume(now);w.retry=now+30
                report("Entry unconfirmed • retry in 30s")
                return false
            end
            if not live and (dead or not w.started) then
                if w.waiting or w.started then resume(now) end
                return false
            end
            if blocked then return w.waiting~=nil or w.started~=nil end
            if ui.event.active then return false end
            if not detail and (solo.raidTitle(state) or w.waiting) then
                w.waiting=w.waiting or now
                if now-w.waiting>150 then
                    resume(now);w.retry=now+30;report("Raid still running");return false
                end
                if raidResult(screen,now,true) or solo.recoverPlay(hud,now) then return true end
                if solo.raidTitle(state) then
                    local auto=at(hud,"RaidAutoFight")
                    local text=rewardText(at(auto,"Label")):gsub("%s","")
                    if (text=="AUTORAID:ON" or text=="การโจมตีอัตโนมัติ:เปิด") and now>=(w.paused or 0)
                        and rewardPress(auto) then w.paused=now+5 end
                    report("Waiting for raid to finish")
                    return true
                end
                if state=="" then return true end
                w.waiting=nil
            end
            w.started=w.started or now
            if w.sent and (not detail or now-w.sent<4 or w.attempts>=2) then return true end
            if detail and not live then return true end
            if detail then
                local fight=button(scanText(detail),detail,"FIGHT","ต่อสู้")
                if fight and w.fightButton~=fight then
                    w.fightButton=fight
                    w.fightReady=now+1.5
                end
                if fight and now<w.fightReady then return true end
                if rewardPress(fight) then
                    w.sent=now;w.attempts=(w.attempts or 0)+1
                    report(w.attempts==1 and "Fight sent • waiting for HUD" or "Retry Fight • waiting for HUD")
                else
                    report(fight and "Fight disabled or covered" or "Waiting for Fight button")
                end
                return true
            end
            local tile=playTarget(screen,list,ui.modes[6])
            if tile and not w.tile then
                local p=tile.Parent
                while p and p~=screen do
                    if p:IsA("ScrollingFrame") and not w.scrolled then
                        w.scrolled=true
                        p.CanvasPosition=Vector2.new(p.CanvasPosition.X,math.max(0,p.CanvasPosition.Y+tile.AbsolutePosition.Y-p.AbsolutePosition.Y-p.AbsoluteSize.Y/2))
                        return true
                    end
                    p=p.Parent
                end
                if rewardPress(tile) then w.tile=true;report("World Boss card") end
            elseif not w.opened and not w.tile then
                if alert and rewardPress(alert) then w.opened=now;report("Spawn banner")
                elseif rewardPress(playOpener(screen,list)) then w.opened=now;w.play=true;report("Opening Play") end
            elseif w.opened and not w.play and not w.tile and now-w.opened>=3 then
                if rewardPress(playOpener(screen,list)) then w.play=true;report("Opening Play") end
            end
            return true
        end
        function w.queue(hud,now,busy)
            if now<(w.poll or 0) then return w.hold end
            if not w.started then w.tile,w.play,w.scrolled=nil,nil,nil end
            w.hold=update(hud,now,busy) or false
            w.poll=now+(w.hold and 0.6 or 2)
            return w.hold
        end
    end
    solo.back.Activated:Connect(function()
        if ui.request and ui.request.solo and not ui.request.auto then playDone("Raid cancelled") end
        solo.show=false
        layout()
    end)
    for i,b in ipairs(solo.bosses) do
        b.control.Activated:Connect(function()
            if ui.request then return end
            solo.index=i
            solo.note.Text=b[1]
            layout()
            savePreferences()
        end)
    end
    solo.diff.Activated:Connect(function()
        if ui.request then return end
        solo.difficulty=(solo.difficulty+1)%4
        layout()
        savePreferences()
    end)
    -- Only queue entry on enable or reload. The game handles subsequent rounds.
    solo.pending=solo.repeatMode==1
    solo.after=0
    -- Each selection owns the next entry. A Rush can interrupt that entry
    -- between UI actions, but never changes the selected mode.
    function ui.chooseMain(index)
        if ui.event.active then
            ui.playNote.Text="Waiting for Pixelmas raid to finish"
        end
        local req=ui.request
        if req and req.mode~=ui.modes[4] then
            if req.main or req.autoSolo or req.restore then playDone("Switching main mode")
            else ui.playNote.Text="Finish current action first";return end
        end
        if index==1 then
            local t=ui.story.box.Text
            local value=ui.story.parse(t)
            if not value and not t:match("^%s*$") then
                ui.playNote.Text="Use chapter-stage, e.g. 2-5";return
            end
            ui.story.set(value)
        end
        ui.mainMode=index
        ui.mainPending=index==1 or index==2
        ui.mainAfter=0
        solo.repeatMode=index==3 and 1 or 2
        solo.pending=index==3
        solo.after=0
        rush.resumeRaid=false
        if index~=1 then ui.story.started=nil;ui.story.hold=0 end
        solo.note.Text=solo.pending and "Solo Raid queued" or "Automatic entry off"
        ui.playNote.Text=index==0 and "Main mode stopped" or "Main • "..ui.modes[index][1]
        log("Play | "..ui.playNote.Text)
        layout()
        savePreferences()
    end
    ui.stopMain.Activated:Connect(function() ui.chooseMain(0) end)
    solo.auto.Activated:Connect(function()
        ui.chooseMain(ui.mainMode==3 and 0 or 3)
    end)
    function ui.mainQueue(hud,now,busy)
        if now<ui.nav.untilAt or now<(ui.nav.retry.Main or 0) then return end
        local n=ui.mainMode
        if ui.event.active then return end
        if n~=1 and n~=2 then return end
        if busy or not hud or ui.request or now<(ui.mainAfter or 0) then return end
        if rush.cleanup or rush.phase~=0 or rushReady(now) then return end
        if inputBusy(true) or launch and cooldown==0 or running(hud) or readResults(hud,true) then return end
        local state=rewardText(at(hud,"panel","Label"))
        if state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true) then return end
        if state:find("RAID BOSS",1,true) or state:find("บอสการบุกรุก",1,true) then
            if ui.solo.recoverPlay(hud,now) then return end
            local toggle=at(hud,"RaidAutoFight")
            local text=rewardText(at(toggle,"Label")):gsub("%s","")
            if text=="AUTORAID:ON" or text=="การโจมตีอัตโนมัติ:เปิด" then
                rewardPress(toggle);ui.mainAfter=now+2
            end
            ui.playNote.Text="Waiting for Raid to finish"
            return
        end
        local wave=state:match("^WAVE%s*%d") or state:match("^คลื่น%s*%d")
        if n==2 and (wave or state=="INFINITE" or state=="INFINITY" or state=="อินฟินิตี้") then
            if ui.mainPending then ui.playNote.Text="Infinity • active" end
            ui.mainPending=false
            return
        end
        if not ui.mainPending and not (n==1 and wave) then return end
        if n==1 and ui.story.value and state:find(ui.story.value,1,true)
            and (state:find("STAGE",1,true) or state:find("STORY",1,true) or state:find("ด่าน",1,true)) then
            local chapter,stageNumber=state:match("(%d+)%s*%-%s*(%d+)")
            if chapter and chapter.."-"..stageNumber==ui.story.value then ui.mainPending=false;return end
        end
        if raidResult(at(playerGui,"RollBrawl") or hud,now) then ui.mainAfter=now+1;return end
        ui.mainPending=false
        ui.mainAfter=now+30
        ui.request={mode=ui.modes[n],main=true,story=n==1 and ui.story.value or nil,
            world=ui.story.world,untilAt=now+18,nextAt=0}
        ui.playNote.Text="Opening "..ui.modes[n][1]
        log("Play | "..ui.playNote.Text)
    end
    local function soloButton(label,root)
        local target=owner(label,root)
        if not target and label.Parent and label.Parent~=root then
            target=openerInside(label.Parent)
        end
        if not target then return end
        local key=target.Name:upper():gsub("[^A-Z]","")
        if key:find("PARTY",1,true) or key:find("LOBBY",1,true) or key=="STARTRAID" then return end
        for _,entry in ipairs(scanText(target)) do
            if entry.t:find("PARTY",1,true) or entry.t:find("ปาร์ตี้",1,true) or entry.t=="START RAID" then return end
        end
        return target
    end
    do
        local e=ui.event
        local function note(msg)
            if e.note.Text~=msg then e.note.Text=msg;log("Pixelmas | "..msg) end
        end
        local function stop(reason)
            ui.request=nil
            e.after=os.clock()+30
            note(reason)
        end
        local function qnote(msg)
            if e.qstatus.Text~=msg then e.qstatus.Text=msg;log("Pixelmas quests | "..msg) end
        end
        local function toggleQuest(key)
            e[key]=not e[key]
            e.questAt=0
            if e[key] then e.blocked=false;e.after=0 end
            if key=="quests" and not e.quests then e.transfer=nil;e.paused=nil end
            qnote((e.quests or e.claim) and "Check queued • every 60 min" or "Quest checks off")
            layout()
            savePreferences()
        end
        e.questToggle.Activated:Connect(function()toggleQuest("quests")end)
        e.claimToggle.Activated:Connect(function()toggleQuest("claim")end)
        e.check.Activated:Connect(function()
            if ui.request and ui.request.quest then return end
            e.manual=true;e.questAt=0;e.after=0
            qnote("Check and claim queued")
        end)
        function e.eventLauncher(screen,label)
            local hud=at(screen,"HUD")
            if not hud or not label:IsDescendantOf(hud) then return end
            local p=label
            while p and p~=hud do
                if p.Name=="PixelmasWindow" then return end
                p=p.Parent
            end
            local b=rushButton(label,hud)
            if not b then return end
            local name=b.Name:lower()
            if name=="x" or name:find("close",1,true) or name:find("exit",1,true) then return end
            return b
        end
        function e.sendEvent(req,b,now)
            if not b or not b.Active or not b.Interactable or not isVisible(b)
                or b.AbsoluteSize.X<8 or b.AbsoluteSize.Y<8 or not overButton(b,buttonCenter(b)) then return false end
            local click=req.retryClick or (e.preferClick and not req.opened)
            req.retryClick=nil
            -- The shortcut may do setup on press/release. Never click through an open modal.
            if click and b.MouseButton1Down and b.MouseButton1Up then
                local x,y=buttonCenter(b)
                if pcall(firesignal,b.MouseButton1Down,x,y) then
                    pcall(firesignal,b.MouseButton1Up,x,y)
                    req.pressAt=now
                end
            end
            local sent=click and (req.pressAt or pcall(firesignal,b.MouseButton1Click))
            if not sent and not rewardPress(b) then return false end
            req.retryLaunch=nil
            req.launchButton=b
            req.launchKind=req.pressAt and "Press" or sent and "Click" or "Activated"
            req.launchTime=now
            note("Pixelmas requested • "..req.launchKind.." / "..b.Name)
            return true
        end
        function e.completeLaunch(req,screen,now)
            local b=req.launchButton
            if not b or req.readyPanel or req.sent or req.closing or req.tab
                or req.waiting or req.taken or req.inRaid then return false end
            if req.launchKind~="Press" and req.launchKind~="Click" then return false end
            if inputBusy(true) or now-req.launchTime<(req.pressAt and 0.6 or 2) then return true end
            local hud=at(screen,"HUD")
            if not hud or not b:IsDescendantOf(hud) or not b.Active or not b.Interactable
                or not isVisible(b) or not overButton(b,buttonCenter(b)) then return true end
            local click=req.pressAt and pcall(firesignal,b.MouseButton1Click)
            req.pressAt=nil
            req.launchKind=click and "Click" or "Activated"
            if not click then rewardPress(b) end
            req.launchTime,req.lostAt,req.missingAt=now,now,now
            note("No Pixelmas window • "..req.launchKind)
            return true
        end
        function e.panelFailed(now,msg)
            ui.request=nil
            e.after,e.questAt=now+300,now+3600
            e.questRaid,e.transfer,e.once=nil,nil,false
            ui.mainPending=ui.mainMode==1 or ui.mainMode==2
            solo.pending=ui.mainMode==3
            ui.mainAfter,solo.after=0,0
            note(msg.." • retry in 5 min")
            qnote(msg.." • retry in 60 min")
        end
        local function questWindow(screen,list)
            local opener
            for _,line in ipairs(list) do
                if line.t:gsub("%s","")=="PIXELMAS" then
                    local p=line.v.Parent
                    while p and p~=screen and p.Name~="HUD" do
                        local sub=scanText(p)
                        local tab=button(sub,p,"QUESTS","ภารกิจ") or button(sub,p,"QUEST","เควส")
                        if tab and (has(sub,"SHARDS") or has(sub,"RAID") or has(sub,"การโจมตี")) then
                            return p,sub,tab,line.v
                        end
                        p=p.Parent
                    end
                    opener=e.eventLauncher(screen,line.v) or opener
                end
            end
            return nil,nil,nil,nil,opener
        end
        local goals={
            ["WIN KRAMPUS RAIDS"]="Raid",["DEFEAT KRAMPUS"]="Raid",
            ["CLEAR WAVES"]="Waves",["DEFEAT ENEMIES"]="Enemies",
            ["USE SPECIALS"]="Specials",["DEFEAT BOSSES"]="Bosses"
        }
        local function goal(t)
            return goals[t] or (t:match("^CLAIM ALL") and "Bonus")
        end
        -- Stop at the individual row. Never use a sibling quest's action.
        local function readRow(root,line,key)
            local p=line.v.Parent
            while p and p~=root do
                local row=scanText(p)
                local r={key=key}
                for _,v in ipairs(row) do
                    local t=v.t:gsub("!+$","")
                    if v.v~=line.v and goal(t) then return end
                    local a,z=t:gsub(",",""):match("(%d+)%s*/%s*(%d+)")
                    if a and tonumber(z)>0 then
                        if r.a then return end
                        r.a,r.z=tonumber(a),tonumber(z)
                    end
                    if t=="CLAIMED" or t=="รับแล้ว" then r.done=true end
                    if t=="CLAIM" or t=="CLAIM REWARD" or t=="รับ" or t=="รับรางวัล" then
                        local btn=owner(v.v,p)
                        if btn and btn.Active and btn.Interactable then
                            if r.btn and r.btn~=btn then return end
                            r.btn=btn
                        end
                    end
                end
                if key=="Raid" then
                    r.go=button(row,p,"GO","ไป")
                    r.accept=button(row,p,"ACCEPT QUEST","รับภารกิจ") or button(row,p,"ACCEPT","รับเควส")
                end
                if r.a or r.done or r.accept or (key=="Bonus" and r.btn) then
                    r.pending=not r.done and r.a and r.a<r.z
                    if r.pending or r.done then r.btn=nil end
                    return r
                end
                p=p.Parent
            end
        end
        local function inspect(root,list)
            local rows,count,done={},0,0
            local pick,farm
            for _,line in ipairs(list) do
                local key=goal(line.t)
                if key and not rows[key] then
                    local r=readRow(root,line,key)
                    if r then
                        rows[key]=r
                        if r.btn then
                            count=count+1
                            if not pick or pick.key=="Bonus" then pick=r end
                        elseif r.done then done=done+1
                        elseif r.pending and key~="Raid" and key~="Bonus" then farm=farm or key end
                    end
                end
            end
            local raid=rows.Raid or {}
            return pick,raid.pending,count,done,raid.a and raid.a.."/"..raid.z or "",rows,raid.accept,farm
        end
        local function endCheck(req,msg,now)
            if req.auto and (msg:lower():find("timeout",1,true) or msg:lower():find("timed out",1,true)
                or msg:lower():find("not found",1,true) or msg:lower():find("unavailable",1,true)) then
                ui.nav.failed("Pixelmas",req,msg,now)
            else ui.nav.release(req) end
            ui.request=nil
            e.questAt=now+3600
            if req.transfer and e.quests and msg==req.closing then
                -- Re-read progress after the raid, since it can finish a daily.
                e.transfer=now+150
                e.questAt=0
                e.poll=0
                e.paused=nil
            end
            if req.farm and e.quests and msg==req.closing and rush.phase==0 and not rushReady(os.clock()) then
                local state=rewardText(at(playerGui,"RollBrawl","HUD","panel","Label"))
                if state~="" and not solo.raidTitle(state) and not state:find("RUSH",1,true) then
                    e.farmUntil=now+60
                    e.questAt=e.farmUntil
                    if not (state:match("^WAVE") or state:match("^คลื่น") or state=="INFINITY" or state=="INFINITE" or state=="อินฟินิตี้") then
                        ui.request={mode=ui.modes[2],main=true,farming=true,untilAt=now+18,nextAt=0}
                    end
                    msg=req.farm.." • Infinity / check in 1 min"
                end
            end
            qnote(msg)
        end
        function e.questTick(req,screen,now)
            local root,list,tab,title,open=questWindow(screen,scanText(screen))
            if now>=req.untilAt then
                if not inputBusy(true) and root and req.opened and not req.closing then rewardPress(ui.closeFor(screen,title)) end
                if not root and not req.closing then e.panelFailed(now,"Pixelmas panel not found");return end
                endCheck(req,req.problem or "Check timed out",now);return
            end
            if inputBusy(true) then return end
            if req.closing then
                if not root then endCheck(req,req.closing,now);return end
                if not req.closeAt or now>=req.closeAt then
                    req.closeAt=now+1.5
                    rewardPress(ui.closeFor(screen,title))
                end
                return
            end
            local function finish(msg)
                if root and (req.opened or req.farm or req.transfer) then
                    req.closing=msg;req.problem=msg.." • close Pixelmas";req.untilAt=now+5
                else endCheck(req,msg,now) end
            end
            if not req.manual and not e.claim and not e.quests then finish("Quest checks off");return end
            if not root then
                if req.inRaid and not req.tab and not req.opened and not open and e.quests and not req.manual
                    and now>=req.untilAt-22 then
                    req.transfer=true
                    req.closing="Pixelmas unavailable • check after raid"
                    endCheck(req,req.closing,now);return
                end
                if req.inRaid and now>=req.untilAt-6 and not req.waiting then
                    e.failedRaidUI=true
                    endCheck(req,"Pixelmas unavailable in raid • deferred",now)
                    return
                end
                req.problem="Pixelmas panel not found"
                if req.opened and not req.waiting and not req.taken and not req.reopened and open then
                    req.lostAt=req.lostAt or now
                    if now-req.lostAt>=4 and e.sendEvent(req,open,now) then
                        req.reopened=true
                        req.tab=nil
                        req.nextAt=now+1
                        qnote("Panel missing • retrying once")
                    end
                elseif not req.opened and not req.tab and open then req.opened=e.sendEvent(req,open,now) end
                return
            end
            req.lostAt=nil
            if not req.tab then
                req.problem="QUESTS tab blocked"
                if rewardPress(tab) then req.tab=true;req.nextAt=now+0.8;req.problem="Waiting for quests" end
                return
            end
            if has(list,"PLAY SOLO") or has(list,"เล่นเดี่ยว") then
                if now>req.untilAt-20 then finish("Quest tab not confirmed") end
                return
            end
            local pick,pending,count,done,progress,rows,accept,farm=inspect(root,list)
            if req.waiting then
                local current=rows[req.waiting]
                local advanced=rows.Bonus and rows.Bonus.a and req.before and rows.Bonus.a>req.before
                if (current and current.done) or (advanced and not (current and current.btn)) then
                    qnote(req.waiting.." claimed • "..count.." ready")
                    req.waiting=nil
                    req.nextAt=now+1
                elseif now>=req.confirmBy then finish(req.waiting.." claim unconfirmed • check Pixelmas") end
                return
            end
            if not next(rows) then req.problem="Waiting for Pixelmas quest rows";return end
            if rows.Bonus and not rows.Bonus.done and not rows.Bonus.btn and
                ((rows.Bonus.a and rows.Bonus.a==rows.Bonus.z) or done==5) and (req.manual or e.claim) then
                req.bonusBy=req.bonusBy or now+2
                if now<req.bonusBy then return end
                finish("Bonus • waiting for CLAIM");return
            end
            local target=pick and pick.btn
            if (req.manual or e.claim) and target then
                local p=target.Parent
                while p and p~=root do
                    if p:IsA("ScrollingFrame") then
                        local y=target.AbsolutePosition.Y-p.AbsolutePosition.Y
                        if y<0 or y+target.AbsoluteSize.Y>p.AbsoluteSize.Y then
                            p.CanvasPosition=Vector2.new(p.CanvasPosition.X,math.max(0,p.CanvasPosition.Y+y-p.AbsoluteSize.Y/2))
                            req.problem="Reward out of view";return
                        end
                        break
                    end
                    p=p.Parent
                end
                if rewardPress(target) then
                    req.waiting,req.before,req.confirmBy=pick.key,rows.Bonus and rows.Bonus.a,now+4
                    qnote(pick.key.." • claim sent")
                else req.problem="Claim button blocked" end
                return
            end
            local msg="Ready "..count.."  /  Claimed "..done
            if progress~="" then msg=msg.."  /  Raid "..progress end
            if accept and e.quests and not req.manual then
                if not req.taken then
                    if not rewardPress(accept) then finish("Accept quest blocked");return end
                    req.taken=accept;req.acceptBy=now+4
                    qnote("Accept sent • checking raid quest")
                elseif now>=req.acceptBy then finish("Accept unconfirmed • check quest") end
                return
            end
            if not pending then e.questRaid=nil end
            if e.quests and not req.manual and (farm or (pending and not e.blocked)) then
                local battle=rewardText(at(screen,"HUD","panel","Label"))
                if req.inRaid or solo.raidTitle(battle) then
                    req.transfer=true
                    finish((pending and "Krampus" or farm).." • queued after raid")
                    return
                end
            end
            if pending and e.quests and not req.manual and not e.blocked then
                if rush.on and remaining()==0 then finish("Boss Rush ready");return end
                if e.lastProgress==progress and e.questRaid then
                    e.questRaid=nil
                    finish("Raid progress unchanged • retry in 5 min")
                    return
                end
                local raid=button(list,root,"RAID","การโจมตี")
                local go=rows.Raid.go
                if go and rewardPress(go) then
                    req.goAt=now
                    note("Win Krampus Raids • GO sent")
                elseif not rewardPress(raid) then finish("Raid tab blocked");return end
                e.lastProgress=progress;e.questRaid=true
                req.quest=nil;req.tab=true;req.fromQuest=true
                req.untilAt=now+20;req.nextAt=now+0.7
                e.questAt=now+3600
                qnote("Krampus • "..progress)
                return
            end
            if e.quests and not req.manual then
                local mark=farm and (farm.."/"..rows[farm].a.."/"..rows[farm].z)
                if mark and mark==e.farmMark and now<(e.farmCheck or 0) then
                    msg=farm.." unchanged • retry in 5 min"
                    e.farmMark=nil
                else
                    req.farm=farm
                    e.farmMark,e.farmCheck=mark,now+150
                end
            end
            finish(msg)
        end
        e.start.Activated:Connect(function()
            if e.active or (ui.request and ui.request.event) then return end
            e.once=true
            e.blocked=false
            e.after=0
            note("Solo queued")
        end)
        e.toggle.Activated:Connect(function()
            e.auto=not e.auto
            e.blocked=false
            e.after=0
            if not e.auto and ui.request and ui.request.event and ui.request.auto and not ui.request.quest and not ui.request.fromQuest and not ui.request.sent then
                ui.request=nil
            end
            note(e.auto and "Auto event queued" or "Auto event off")
            layout()
            savePreferences()
        end)
        function e.queue(hud,now,busy)
            if ui.mainMode==3 and now<(e.resumeAfterFood or 0) and not (e.active or e.once or e.manual or e.auto or e.transfer) then
                return
            end
            if e.farmUntil then
                if e.quests and now<e.farmUntil and not e.manual and not e.once and rush.phase==0
                    and not rushReady(os.clock()) then return end
                e.farmUntil=nil
                if ui.request and ui.request.farming then ui.request=nil end
                ui.mainPending=ui.mainMode==1 or ui.mainMode==2
                solo.pending=ui.mainMode==3
                ui.mainAfter,solo.after=0,0
                e.poll=0
            end
            if e.transfer and (not (e.quests or e.claim or e.manual) or now>=e.transfer) then
                e.manual=nil
                if e.quests or e.claim then
                    e.questAt=now+60
                    qnote("Raid still active • retry in 1 min")
                end
                e.transfer=nil
                e.paused=nil
            end
            local due=e.manual or ((e.quests or e.claim) and now>=e.questAt)
            if not (e.active or due or ((e.once or e.auto) and not e.blocked)) or now<e.after then return end
            if not hud then note("Waiting for HUD");return end
            if ui.request then
                if not ui.request.event then note("Waiting for "..ui.request.mode[1]) end
                return
            end
            if busy or inputBusy(true) or running(hud) or readResults(hud,true) or (launch and cooldown==0) then
                note("Waiting for current action");return
            end
            local state=rewardText(at(hud,"panel","Label"))
            if rush.phase~=0 or rushReady(now)
                or state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true) then
                note("Waiting for Boss Rush");return
            end
            if now<(e.poll or 0) then return end
            e.poll=now+0.45
            local inRaid=solo.raidTitle(state)
            local scanRaid=inRaid and due and not e.active and not e.once and not e.transfer
            -- Pixelmas can mount an empty window during battle. Reserve the
            -- gap before the next main raid, including for a manual check.
            if scanRaid and ui.mainMode==3 then
                e.transfer=now+150
                e.paused=nil
                qnote("Checking Pixelmas after current raid")
                scanRaid=false
            end
            if scanRaid and e.failedRaidUI then
                qnote("Pixelmas unavailable in raid • waiting for battle to end")
                return
            end
            if not inRaid and state~="" then e.failedRaidUI=nil end
            if scanRaid then
                if raidOutcome(hud.Parent or hud) then
                    note("Checking quests after raid results")
                    if e.quests and not e.manual then raidResult(hud.Parent or hud,now,true) end
                    return
                end
                if solo.recoverPlay(hud,now) then return end
                ui.request={mode={"Pixelmas quests"},event=true,quest=true,inRaid=true,manual=e.manual,auto=true,untilAt=now+25,nextAt=0}
                e.manual=nil;e.questAt=now+3600
                qnote("Checking Pixelmas quests during raid")
                return
            end
            if raidResult(at(playerGui,"RollBrawl") or hud,now,true) then
                note("Waiting for raid result to close");return
            end
            if inRaid then
                if solo.recoverPlay(hud,now) then return end
                local auto=at(hud,"RaidAutoFight")
                local label=rewardText(at(auto,"Label")):gsub("%s","")
                if label=="" then label=rewardText(auto):gsub("%s","") end
                if label=="" and auto then
                    for _,line in ipairs(scanText(auto)) do
                        local t=line.t:gsub("%s","")
                        if t=="AUTORAID:ON" or t=="การโจมตีอัตโนมัติ:เปิด" then label=t;break end
                    end
                end
                if (label=="AUTORAID:ON" or label=="การโจมตีอัตโนมัติ:เปิด") and now>=(e.paused or 0) then
                    if rewardPress(auto) then
                        e.paused=now+4
                        note("Auto Raid pause sent • finishing current raid")
                    end
                end
                note(e.active and "Event raid running" or "Waiting for current raid to end")
                return
            end
            if e.transfer and state=="" then return end
            if e.transfer then
                e.transfer=nil
                e.questAt=0
                due=true
                solo.pending=ui.mainMode==3
                solo.after=0
            end
            e.paused=nil
            if e.active then
                if state=="" then return end
                e.active=false
                if e.quests or e.claim then e.questAt=now+1;e.after=now+1 end
                ui.mainPending=ui.mainMode==1 or ui.mainMode==2
                solo.pending=ui.mainMode==3
                ui.mainAfter,solo.after=0,0
                note("Raid ended")
                if not e.auto and not (e.claim or e.quests) then return end
                ui.mainAfter,solo.after=now+3,now+3
                e.after=now+2
                return
            end
            if due and not e.once then
                ui.request={mode={"Pixelmas quests"},event=true,quest=true,manual=e.manual,auto=true,untilAt=now+25,nextAt=0}
                e.manual=nil;e.questAt=now+3600
                qnote("Checking Pixelmas quests")
                return
            end
            ui.request={mode={"Pixelmas"},event=true,auto=not e.once,untilAt=now+20,nextAt=0}
            e.once=false
            note("Opening Pixelmas")
        end
        -- A partially loaded PixelmasWindow can show only a title and X.
        -- Do not mistake the PIXELMAS launcher on the HUD for that modal.
        local function pixelPanel(screen)
            local root=screen:FindFirstChild("PixelmasWindow",true)
            if not root then
                root=screen:FindFirstChild("Pixelmas",true)
                if root and root:IsA("GuiButton") then return end
            end
            if not root or not isVisible(root) then return end
            local list=scanText(root)
            local title
            for _,line in ipairs(list) do
                if line.t:gsub("%s","")=="PIXELMAS" then title=line.v;break end
            end
            local close=title and ui.closeFor(screen,title)
            if close then
                local p=close.Parent
                while p and p~=root do p=p.Parent end
                if not p then close=nil end
            end
            if not close then
                for _,v in ipairs(root:GetDescendants()) do
                    if v:IsA("GuiButton") and isVisible(v) and v.Name:lower():find("close",1,true) then
                        if close then close=nil;break end
                        close=v
                    end
                end
            end
            -- The HUD shortcut also says PIXELMAS but has no window X.
            if close or (title and root.Name=="PixelmasWindow") then return root,close,list end
        end
        function e.guard(req,screen,now)
            local root,x,list=pixelPanel(screen)
            if not root then
                req.blankAt=nil
                if not req.dismiss then
                    if req.handUntil then
                        if now<req.handUntil then return true end
                        req.handUntil=nil
                    end
                    if req.event and now<req.untilAt and e.completeLaunch(req,screen,now) then return true end
                    return false
                end
                if not req.event then
                    req.hiddenAt=req.hiddenAt or now
                    if now-req.hiddenAt<1 then return true end
                end
                local why=req.dismiss
                req.dismiss,req.closeTry,req.closePoll=nil,nil,nil
                if not req.event then
                    note("Pixelmas closed • resuming Play")
                    req.nextAt=now+0.5
                elseif req.retryPanel then
                    req.retryPanel=nil
                    req.reopened=true
                    req.tabRetryAt,req.tabRetried=nil,nil
                    req.frostMove,req.frostSteps=nil,nil
                    req.opened,req.tab,req.reason,req.problem=nil,nil,nil,nil
                    req.retryClick=req.launchKind~="Click"
                    req.retryLaunch=true
                    if req.launchKind=="Click" then e.preferClick=false end
                    req.launchButton,req.launchKind,req.pressAt=nil,nil,nil
                    req.missingAt,req.lostAt,req.readyPanel=nil,nil,nil
                    req.untilAt=now+22;req.nextAt=now+2
                    if req.manual or req.auto==false then
                        req.handUntil=now+15
                        req.nextAt=now+0.3
                        req.untilAt=req.handUntil+22
                        note("Open PIXELMAS manually • 15s")
                    else
                        note("Pixelmas closed • reopening once")
                    end
                elseif why=="Empty Pixelmas window" or why=="Waiting for Pixelmas panel" or why=="Pixelmas panel not found" then
                    e.panelFailed(now,why)
                else
                    if req.fromQuest and not req.sent then e.questRaid=nil end
                    if req.quest or req.fromQuest then e.questAt=now+3600;qnote(why.." • retry in 60 min") end
                    stop(why.." • Pixelmas closed")
                end
                return true
            end
            req.hiddenAt=nil
            if req.event and not req.dismiss then
                req.pressAt=nil
                req.launchButton=nil
                if req.handUntil or req.retryLaunch then
                    req.handUntil,req.retryLaunch,req.retryClick=nil,nil,nil
                    req.opened=true
                    req.untilAt=now+25
                    note("Pixelmas window detected • using existing panel")
                end
            end
            if not req.dismiss then
                if not req.event and req.solo and not req.closingPlay
                    and solo.raidTitle(rewardText(at(screen,"HUD","panel","Label"))) then
                    -- An actual raid HUD takes priority over transient menu frames.
                    local auto=at(screen,"HUD","RaidAutoFight")
                    if auto and isVisible(auto) and not has(list,"PLAY SOLO") and not has(list,"QUESTS") then
                        return false
                    end
                end
                if not req.event then
                    req.dismiss="Pixelmas blocking Play"
                elseif now>=req.untilAt then
                    req.dismiss=req.problem or req.reason or "Event timeout"
                elseif req.closing or req.sent then
                    return false
                else
                    local ready=has(list,"QUESTS") or has(list,"เควส") or has(list,"ภารกิจ")
                        or has(list,"PLAY SOLO") or has(list,"เล่นเดี่ยว")
                    if ready then
                        if not req.readyPanel then
                            if req.launchKind then e.preferClick=req.launchKind~="Activated" end
                            note("Pixelmas ready • "..(req.launchKind or "already open"))
                        end
                        req.readyPanel=true;req.blankAt=nil;return false
                    end
                    req.blankAt=req.blankAt or now
                    if not req.blankLogged and now-req.blankAt>=2 then
                        req.blankLogged=true
                        log("Pixelmas | Waiting for tabs • "..#root:GetDescendants().." objects / "..#list.." labels")
                    end
                    if now-req.blankAt<8 then return true end
                    log("Pixelmas | Empty after 8s • visible labels "..#list)
                    req.dismiss="Empty Pixelmas window"
                    if req.inRaid then e.failedRaidUI=true end
                    req.retryPanel=not req.inRaid and not req.reopened and not req.waiting and not req.taken
                end
                if req.event or now>=(e.noticeAt or 0) then
                    note(req.dismiss.." • closing")
                    e.noticeAt=now+10
                end
            end
            if inputBusy(true) or now<(req.closePoll or 0) then return true end
            if not req.event then
                if now<(e.nextDismiss or 0) then return true end
                if now>=(e.dismissReset or 0) then
                    e.dismissReset=now+30
                    e.dismissCount=0
                end
                e.dismissCount=e.dismissCount+1
                e.nextDismiss=now+(e.dismissCount>=2 and 10 or 2)
            end
            req.closeTry=(req.closeTry or 0)+1
            req.closePoll=now+(req.closeTry>=3 and 10 or 1.5)
            if not rewardPress(x) or req.closeTry>=3 then
                note("Waiting for Pixelmas X • Play paused")
            end
            return true
        end
        for i,v in ipairs(e.levels) do
            v.Activated:Connect(function()
                e.tier=i
                layout()
                savePreferences()
                note("Krampus difficulty • "..v.Text)
            end)
        end
        local function eventArrow(root,list,right)
            local found
            for _,v in ipairs(list) do
                if v.t==(right and ">" or "<") or v.t==(right and ">>" or "<<")
                    or v.t==(right and "›" or "‹") then
                    local b=owner(v.v,root)
                    if b and found and b~=found then return end
                    found=b or found
                end
            end
            if found then return found end
            for _,v in ipairs(root:GetDescendants()) do
                if v:IsA("GuiButton") and isVisible(v) then
                    local key=v.Name:lower():gsub("[^a-z]",""):gsub("difficulty",""):gsub("diff",""):gsub("arrow",""):gsub("button","")
                    if (right and (key=="right" or key=="next")) or
                        (not right and (key=="left" or key=="prev" or key=="previous")) then
                        if found then return end
                        found=v
                    end
                end
            end
            return found
        end
        -- Use the boss level on the same row as BOSS LV to acknowledge
        -- a difficulty change. Shard balances and team power can change too.
        local function bossLevel(list)
            for _,line in ipairs(list) do
                if line.t:match("^BOSS LV") then
                    local inline=line.t:match("(%d+)$")
                    if inline then return tonumber(inline) end
                    local p=line.v.AbsolutePosition
                    local y=p.Y+line.v.AbsoluteSize.Y/2
                    local found
                    for _,v in ipairs(list) do
                        local q=v.v.AbsolutePosition
                        if v.t:match("^%d+$") and q.X>p.X and
                            math.abs(q.Y+v.v.AbsoluteSize.Y/2-y)<math.max(6,line.v.AbsoluteSize.Y*0.6) then
                            if found and found~=tonumber(v.t) then return end
                            found=tonumber(v.t)
                        end
                    end
                    return found
                end
            end
        end
        local function eventDifficulty(req,root,list,now,waitFor)
            local left,right=eventArrow(root,list,false),eventArrow(root,list,true)
            local current,ice
            for _,v in ipairs(list) do
                if v.t:match("^BLIZZARD%f[%A]") then ice=true end
                local i=v.t:match("%(([123])%s*/%s*3%)$")
                if i and (v.t:find("DIFFICULTY",1,true) or v.v.Name:lower():find("diff",1,true)) then current=tonumber(i) end
            end
            if ice then current=3 end
            if not current and left and right then
                if left.Interactable==false and right.Interactable then current=1
                elseif right.Interactable==false and left.Interactable then current=3 end
            end
            local lv=bossLevel(list)
            local move=req.frostMove
            if move then
                local changed=lv and move.lv and (lv-move.lv)*move.dir>0
                if not current and changed and move.from then current=move.from+move.dir end
                if (not current and not changed) or (current and current==move.from) then
                    waitFor("Waiting for difficulty update")
                    return false
                end
                req.frostMove=nil
            end
            -- If the first two titles are unknown, locate Blizzard first.
            if current==e.tier then return true end
            local up=not current or current<e.tier
            local arrow
            if up then arrow=right else arrow=left end
            if (req.frostSteps or 0)>=4 or not arrow then
                waitFor("Cannot verify event level "..e.tier)
                return false
            end
            if rewardPress(arrow) then
                req.frostSteps=(req.frostSteps or 0)+1
                req.frostMove={from=current,lv=lv,dir=up and 1 or -1}
                req.nextAt=now+0.8
                waitFor("Event difficulty "..(up and ">" or "<").." • target "..e.tier)
            else waitFor("Event difficulty arrow blocked") end
            return false
        end
        function e.tick(req,screen,now)
            if req.quest then e.questTick(req,screen,now);return end
            if req.fromQuest and not e.quests and not req.sent then stop("Quest raid cancelled");return end
            if now>=req.untilAt then
                if req.fromQuest and not req.sent then e.questRaid=nil end
                if not req.sent and (req.reason=="Waiting for Pixelmas panel" or req.reason=="Pixelmas button missing or covered" or not req.readyPanel and req.opened) then
                    e.panelFailed(now,"Pixelmas panel not found");return
                end
                stop("Timeout • "..(req.reason or "no raid confirmation"));return
            end
            if inputBusy(true) then return end
            local hud=at(screen,"HUD")
            local state=rewardText(at(hud,"panel","Label"))
            local list=scanText(screen)
            for _,line in ipairs(list) do
                if line.t:find("LEAVE YOUR CURRENT PARTY",1,true) or line.t:find("ALREADY IN A PARTY",1,true)
                    or line.t=="CLOSE PARTY" or line.t=="LEAVE PARTY" then
                    e.blocked=true
                    stop("Leave current party, then press PLAY SOLO")
                    return
                end
            end
            if state:find("RAID BOSS",1,true) or state:find("บอสการบุกรุก",1,true) then
                e.active=req.sent or false
                e.once=not req.sent and not req.auto
                ui.request=nil
                note(req.sent and "Raid HUD detected after Solo" or "Waiting for current raid")
                return
            end
            if req.sent then return end
            local function waitFor(msg) req.reason=msg;note(msg) end
            local target,opener,raidTab
            local panel=false
            local eventRoot,_,inside=pixelPanel(screen)
            if not eventRoot then eventRoot,inside=questWindow(screen,list) end
            if eventRoot then
                local boss,stats,shards
                for _,v in ipairs(inside) do
                    if v.t:find("KRAMPUS",1,true) and not goal(v.t) then boss=true end
                    if v.t:match("^BOSS LV") then stats=true end
                    if v.t:find("FROST SHARDS",1,true) or v.t=="GLACIER LEASH" then shards=true end
                end
                if boss or (stats and shards) then
                    for _,v in ipairs(inside) do
                        if v.t=="PLAY SOLO" or v.t=="เล่นเดี่ยว" or v.t=="START SOLO" or v.t=="SOLO RAID" then
                            local b=soloButton(v.v,eventRoot)
                            if not b or (target and b~=target) then waitFor("Solo missing or ambiguous");return end
                            target=b
                        end
                    end
                end
            end
            for _,line in ipairs(list) do
                local t=line.t:gsub("%s+"," "):gsub("[!]+$","")
                if t:gsub("%s","")=="PIXELMAS" then
                    local node=line.v.Parent
                    while node and node~=screen and node~=hud do
                        local sub=scanText(node)
                        if (has(sub,"SHARDS") or has(sub,"RAID")) and has(sub,"QUESTS") then
                            panel=true
                            raidTab=button(sub,node,"RAID","การโจมตี")
                            break
                        end
                        node=node.Parent
                    end
                    if not panel then
                        local b=e.eventLauncher(screen,line.v)
                        if b and b~=opener and opener then waitFor("Multiple Pixelmas buttons");return end
                        opener=b or opener
                    end
                end
            end
            if target then
                if not eventDifficulty(req,eventRoot,inside,now,waitFor) then return end
                if rewardPress(target) then
                    req.sent=true;req.untilAt=now+15
                    waitFor("Solo sent • level "..e.tier.." / waiting for Raid HUD")
                else waitFor("Solo disabled or covered") end
            elseif panel then
                req.missingAt=nil
                if not req.tab and raidTab then req.tab=rewardPress(raidTab) end
                -- A second tap on a selected tab can dismiss the game panel.
                if req.goAt and now-req.goAt>=3 and raidTab and not req.tabRetried then
                    for _,v in ipairs(list) do
                        if goal(v.t)=="Raid" then
                            req.tabRetried=true
                            note(rewardPress(raidTab) and "GO unchanged • RAID tab sent" or "RAID tab blocked")
                            break
                        end
                    end
                end
                if not req.reportAt then req.reportAt=now+4 end
                if now>=req.reportAt then
                    req.reportAt=math.huge
                    local labels={}
                    local root,_,entries=pixelPanel(screen)
                    for _,entry in ipairs(entries or {}) do
                        local label=entry.t
                        if #labels<12 and (owner(entry.v,root) or label:find("KRAMPUS",1,true)
                            or label:find("BLIZZARD",1,true)) then
                            labels[#labels+1]=label:sub(1,48)
                        end
                    end
                    log("Pixelmas | RAID controls • "..table.concat(labels," / "))
                end
                waitFor("Waiting for Krampus on RAID tab")
            elseif req.opened or (req.fromQuest and not req.retryLaunch) then
                req.missingAt=req.missingAt or now
                if now-req.missingAt>=3 and not req.reopened and opener and e.sendEvent(req,opener,now) then
                    req.reopened=true;req.opened=true;req.tab=nil;req.goAt=nil
                    req.nextAt=now+1
                    waitFor("Pixelmas disappeared • reopened once")
                else waitFor("Waiting for Pixelmas panel") end
            elseif opener and e.sendEvent(req,opener,now) then
                req.opened=true;req.reason="Waiting for Pixelmas panel"
            else waitFor("Pixelmas button missing or covered") end
        end
    end
    -- A menu caption such as "BEAT A RAID BOSS" is not a combat title.
    function solo.raidTitle(t)
        return t=="RAID BOSS" or t=="บอสการบุกรุก"
    end
    function solo.raidView(title,entries,hud,now)
        local recent=now and now<(solo.confirmedUntil or 0) and title==""
        if not solo.raidTitle(title) and not recent then return false end
        local back,raidBanner,otherBanner,card,quests,shards
        for _,line in ipairs(entries) do
            local t=line.t
            if t=="QUESTS" or t=="ภารกิจ" then quests=true end
            if t=="SHARDS" or t=="CRYSTALS" then shards=true end
            if matches(ui.modes[8][3],t) then back=true end
            if matches(ui.modes[3][3],t) or matches(ui.modes[3][2],t) then card=true end
            if t=="CLOSE PARTY" or t=="ปิดปาร์ตี้" or t=="START RAID"
                or t=="PLAY SOLO" or t=="เล่นเดี่ยว" or t=="CREATE PARTY" or t=="สร้างปาร์ตี้" then return false end
            if t:find("ACTIVE NOW",1,true) or t:find("เปิดใช้งานแล้วในขณะนี้",1,true) then
                if t:match("^RAID BOSS%s") or t:match("^บอสการบุกรุก%s") then raidBanner=true
                else otherBanner=true end
            end
            if t:match("^WAVE%s*%d") or t:match("^คลื่น%s*%d") then otherBanner=true end
        end
        if quests and shards and not back then return true end
        if back or card then
            local toggle=hud and at(hud,"RaidAutoFight")
            local confirmed=recent or (now and now<(solo.confirmedUntil or 0))
            local inBattle=toggle and isVisible(toggle)
            if confirmed or inBattle or (raidBanner and not otherBanner) then return false,true end
            return false
        end
        if otherBanner or recent then return false end
        return true
    end
    function solo.queue(hud,now,busy)
        if now<ui.nav.untilAt or now<(ui.nav.retry.Raid or 0) then return end
        if ui.event.active then return end
        if not ui.nav.resumeMain then
            if ui.event.transfer and now<ui.event.transfer then return end
            if ui.event.farmUntil and now<ui.event.farmUntil then return end
            if ui.event.once or (ui.event.auto and not ui.event.blocked and now>=ui.event.after) then return end
        end
        if ui.mainMode~=3 then return ui.mainQueue(hud,now,busy) end
        if solo.repeatMode~=1 or busy or not hud or ui.request or ui.story.busy(hud,now) then return end
        if rush.cleanup or rush.phase~=0 or rushReady(now) then return end
        if launch and cooldown==0 and gui:GetAttribute("SummonStep") and not (launch.nextAt and now>=launch.nextAt) then return end
        if running(hud) or readResults(hud,true) or inputBusy(true) then return end
        local state=rewardText(at(hud,"panel","Label"))
        if state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true) then return end
        if state=="" and now<(solo.confirmedUntil or 0) then return end
        if solo.raidTitle(state) then
            if now<(solo.checkAt or 0) then return end
            solo.checkAt=now+2
            local active,back=solo.raidView(state,scanText(hud.Parent),hud,now)
            if back then
                ui.request={mode=ui.modes[3],solo=true,auto=true,autoSolo=true,closingPlay=true,nextAt=0,untilAt=now+10}
                return
            end
            if not active and now<(solo.confirmedUntil or 0) then return end
            if active then
                solo.confirmedUntil=now+5
                solo.after=0
                solo.pending=true
                solo.note.Text="In Raid"
                return
            end
            solo.pending=true
        end
        if not solo.raidTitle(state) and state~="" then solo.confirmedUntil=nil end
        if now<solo.after then return end
        if not solo.pending and not (state:find("WAVE",1,true) or state:find("คลื่น",1,true) or state:find("BEAT A RAID BOSS",1,true)) then return end
        solo.pending=false
        solo.after=now+25
        ui.request={mode=ui.modes[3],solo=true,auto=true,autoSolo=true,nextAt=0,untilAt=now+18}
        solo.note.Text="Auto Solo • "..solo.bosses[solo.index][1]
        log(solo.note.Text)
    end
    local function requestRaid(start)
        if ui.request and ui.request.solo then return end
        local busy=ui.request and ui.request.mode[1] or rewards.run and "Rewards"
            or (food.entered or food.pending or food.opened) and "Food" or (launch and cooldown==0) and "Summon"
        if busy then
            if start then solo.pending=true; solo.after=0 end
            solo.note.Text=(start and "Solo queued • " or "Waiting for ")..busy
            log("Solo | "..solo.note.Text)
            return
        end
        if start then solo.pending=false end
        ui.request={mode=ui.modes[3],solo=start,nextAt=0,untilAt=os.clock()+15}
        solo.note.Text="Opening Raid"
    end
    solo.open.Activated:Connect(function() requestRaid(false) end)
    -- Only accept an explicit solo action. A shared container may also
    -- include Create Party and Find Party, so never press its first button.
    local function raidStep(screen,list,req)
        local root,inside,play
        for _,line in ipairs(list) do
            if matches({"PLAY SOLO","เล่นเดี่ยว"},line.t) then
                local node=line.v.Parent
                while node and node~=screen do
                    local sub=scanText(node)
                    if has(sub,"DIFFICULTY") or has(sub,"ความยาก") then
                        local target=soloButton(line.v,node)
                        if not target or (root and (root~=node or play~=target)) then
                            rushWait(req,"PLAY SOLO missing or ambiguous")
                            return true
                        end
                        root,inside,play=node,sub,target
                        break
                    end
                    node=node.Parent
                end
            end
        end
        if not root then
            if has(list,"CREATE PARTY") or has(list,"FIND PARTY") or has(list,"สร้างปาร์ตี้") then
                rushWait(req,"Waiting for PLAY SOLO only")
                return true
            end
            if req.tile and not req.detail and not req.sent and (req.cardAttempts or 0)<3
                and os.clock()>=(req.cardRetry or math.huge) then
                local card=playTarget(screen,list,req.mode)
                if card then
                    -- The existing bounded card retry must release only its own
                    -- send marker. The shared lock still owns the request.
                    if req.navSent and req.navSent[card]=="Raids card" then
                        req.navSent[card]=nil
                    end
                    req.tile=nil
                    log("Solo | Raids card still visible • retry existing card action")
                end
            end
            return req.tile or req.detail
        end
        if not req.detail then log("Solo | Raid selection open") end
        req.detail=true
        local chosen,tab
        for _,line in ipairs(inside) do
            for i,b in ipairs(solo.bosses) do
                if matches(b,line.t) or rewardText(line.v)==b[3] then
                    local btn=owner(line.v,root)
                    if not btn then
                        if chosen and chosen~=i then return true end
                        chosen=i
                    elseif i==solo.index then
                        if tab and tab~=btn then return true end
                        tab=btn
                    end
                end
            end
        end
        if chosen~=solo.index then
            solo.note.Text="Waiting for "..solo.bosses[solo.index][1]
            if tab and not req.picked then
                req.picked=rewardPress(tab)
                if req.picked then log("Solo | Select "..solo.bosses[solo.index][1]) end
            end
            return true
        end
        if solo.difficulty~=0 then
            local current
            for i,names in ipairs({{"NORMAL","ปกติ"},{"NIGHTMARE","ฝันร้าย"},{"ABYSS","เหว","ห้วงลึก"}}) do
                for _,entry in ipairs(inside) do
                    if matches(names,entry.t) then
                        if current and current~=i then return true end
                        current=i
                    end
                end
            end
            if not current then solo.note.Text="Waiting for difficulty"; return true end
            if current~=solo.difficulty then
                if req.from==current or (req.moves or 0)>=2 then return true end
                local up=current<solo.difficulty
                local arrow=button(inside,root,up and ">>" or "<<",up and "»" or "«")
                if not arrow then
                    for _,obj in ipairs(root:GetDescendants()) do
                        if obj:IsA("GuiButton") and isVisible(obj) and matches(up and
                            {"NextDifficulty","DifficultyNext","DiffNext","DiffRight"} or
                            {"PrevDifficulty","DifficultyPrev","DiffPrev","DiffLeft"},obj.Name) then
                            if arrow then return true end
                            arrow=obj
                        end
                    end
                end
                if rewardPress(arrow) then
                    req.from=current
                    req.moves=(req.moves or 0)+1
                    log("Solo | Difficulty "..(up and ">>" or "<<"))
                end
                solo.note.Text="Selecting difficulty"
                return true
            end
        end
        local desired=solo.repeatMode
        if req.restore and rush.resumeRaid then desired=1 end
        if desired~=0 then
            local state,toggleButton
            for _,line in ipairs(inside) do
                local t=line.t:gsub("%s",""):gsub(":","")
                if t=="AUTORAIDON" or t=="การโจมตีอัตโนมัติเปิด" then state=1
                elseif t=="AUTORAIDOFF" or t=="การโจมตีอัตโนมัติปิด" then state=2
                else t=nil end
                if t then toggleButton=owner(line.v,root); break end
            end
            if state~=desired then
                solo.note.Text="Checking Auto Raid"
                if toggleButton and not req.changed then req.changed=rewardPress(toggleButton) end
                return true
            end
        end
        if rushPress(req,play,"PLAY SOLO") then
            req.sent=play
            if req.restore then rush.phase=0; rush.resumeRaid=false; req.restore=nil; savePreferences() end
            solo.pending=false
            req.untilAt=os.clock()+15
            solo.note.Text="Solo sent • "..solo.bosses[chosen][1]
            log(solo.note.Text)
        end
        return true
    end
    for _,mode in ipairs(ui.modes) do
        mode.control.Activated:Connect(function()
            for index=1,3 do
                if mode==ui.modes[index] then ui.chooseMain(index);return end
            end
            if ui.request then return end
            if mode==ui.modes[4] then
                local state=rewardText(at(playerGui,"RollBrawl","HUD","panel","Label"))
                if state:find("RAID BOSS",1,true) or state:find("บอสการบุกรุก",1,true) then
                    playDone(rush.on and "Waiting for Raid to finish" or "Finish Raid first or enable AUTO RUSH")
                    return
                end
            end
            if mode==ui.modes[4] and remaining()>0 then playDone("Boss Rush • cooldown"); return end
            if rewards.run or food.entered or food.pending or food.opened or (launch and cooldown==0) then
                playDone("Busy • finish the current action first")
                return
            end
            ui.request={mode=mode,untilAt=os.clock()+12,nextAt=0}
            ui.playNote.Text="Opening "..mode[1]
        end)
    end
    function ui.guild.init()
        local g=ui.guild
        local function note(msg)
            if g.status.Text~=msg then g.status.Text=msg;log("Guild | "..msg) end
        end
        for _,key in ipairs(g.keys) do
            local k=key
            g[k.."Btn"].Activated:Connect(function()
                g[k]=not g[k]
                g.due=os.clock()+3
                note(k..(g[k] and " enabled" or " disabled"))
                layout();savePreferences()
            end)
        end
        g.check.Activated:Connect(function()
            if not (g.boss or g.claim or g.board) then note("Enable a guild task first");return end
            if ui.request and ui.request.guild then note("Guild cycle running");return end
            g.due=0;note("Queued • waiting for a free screen")
        end)
        function g.finish(now,msg,delay)
            local req=ui.request
            if req and req.guild then
                if msg:find("Timeout",1,true) or msg:find("unconfirmed",1,true) or msg:find("unavailable",1,true) then
                    ui.nav.failed("Guild",req,msg,now)
                else ui.nav.release(req) end
                ui.request=nil
            end
            delay=delay or g.interval
            g.due=now+delay
            ui.mainPending=ui.mainMode==1 or ui.mainMode==2
            solo.pending=ui.mainMode==3
            solo.after,ui.mainAfter=now+1,now+1
            note(msg.." • next in "..math.ceil(delay/60).." min")
        end
        function g.queue(hud,now,busy)
            if now<(ui.nav.retry.Guild or 0) or now<ui.nav.untilAt then return end
            if not (g.claim or g.board or g.boss) or now<g.due or ui.request or not hud or busy
                or rush.cleanup or rush.phase~=0 or rushReady(now)
                or ui.event.active or ui.event.transfer or ui.story.busy(hud,now)
                or inputBusy(true) or running(hud) or readResults(hud,true) or (launch and cooldown==0) then return end
            local state=rewardText(at(hud,"panel","Label"))
            if state:find("RUSH",1,true) or state:find("WORLD BOSS",1,true) or state:find("บอสโลก",1,true)
                or state:find("STORY",1,true) then return end
            ui.request={guild=true,mode={"Guild"},nextAt=0,deadline=now+90,phase="wait",used={},fights=0,claims=0,confirmed=0,slots=0}
            note("Checking guild")
        end
        local function clean(t)
            return (t:gsub("<.->",""):gsub("^%s+",""):gsub("[%s!]+$",""))
        end
        local aliases={
            ["กระดาน"]="BOARD",["บอร์ด"]="BOARD",["ภารกิจ"]="QUESTS",
            ["เควส"]="QUESTS",["บอส"]="BOSS",["กิลด์"]="GUILD",
        }
        local function find(list,root,a,b)
            local target
            for _,line in ipairs(list) do
                local t=clean(line.t)
                if t==a or t==b or aliases[t]==a then
                    local v=owner(line.v,root)
                    if target and v and target~=v then return end
                    target=v or target
                end
            end
            return target
        end
        local function window(screen,list,title,other,marker)
            for _,line in ipairs(list) do
                if clean(line.t)==title or clean(line.t)==other then
                    local p=line.v.Parent
                    while p and p~=screen and p.Name~="HUD" do
                        local sub=scanText(p)
                        if marker(sub,p) then return p,sub,line.v end
                        p=p.Parent
                    end
                end
            end
        end
        local function progress(v,root)
            local p=v.Parent
            while p and p~=root do
                local count,done=0,false
                for _,line in ipairs(scanText(p)) do
                    local a,b=line.t:gsub(",",""):match("^(%d+)%s*/%s*(%d+)$")
                    if a then count=count+1;done=tonumber(b)>0 and tonumber(a)>=tonumber(b) end
                end
                if count>0 then return count==1 and done end
                p=p.Parent
            end
        end
        local function press(r,v,msg,now)
            if not v or r.used[v] then return false end
            if not ui.nav.allow("Guild",r,r.phase,now) then return false end
            local navigation=msg=="Opening Guild" or msg:find("tab requested",1,true)
            -- Tab retries require the existing verified current-tab checks in g.tick.
            if not rewardPress(v) then
                local p=v.Parent
                while p do
                    if p:IsA("ScrollingFrame") then
                        p.CanvasPosition=Vector2.new(p.CanvasPosition.X,math.max(0,p.CanvasPosition.Y+v.AbsolutePosition.Y-p.AbsolutePosition.Y-p.AbsoluteSize.Y/2))
                        break
                    end
                    p=p.Parent
                end
                return false
            end
            if navigation then ui.nav.sent(r,v,r.phase) end
            r.nextAt=now+1
            note(msg)
            return true
        end
        local function advance(r,now)
            r.phase=({wait="quests",quests="board",board="boss",boss="close"})[r.phase] or "close"
            r.tabAt=nil;r.tabWait=nil;r.tabRetried=nil;r.nextAt=now+0.5
        end
        local function finish(r,now,msg)
            r.phase="close";r.reason=msg;r.deadline=now+5
        end
        local function bossAction(list,root,loot)
            local found
            for _,line in ipairs(list) do
                local t=clean(line.t)
                local match
                if loot then
                    match=t=="CLAIM THE BOSS LOOT" or t=="CLAIM BOSS LOOT" or t=="รับรางวัลบอส"
                else
                    match=t=="FIGHT" or t=="FIGHT BOSS" or t=="ต่อสู้" or t=="สู้"
                end
                if match then
                    local v=owner(line.v,root)
                    if not v and line.v.Parent~=root then
                        local candidate=openerInside(line.v.Parent)
                        if candidate then
                            local n=candidate.Name:upper()
                            if n:find(loot and "CLAIM" or "FIGHT",1,true) then v=candidate end
                        end
                    end
                    if v then
                        local name=v.Name:upper()
                        local blocked=name:find("RESET",1,true) or name:find("BUY",1,true) or name:find("ROBUX",1,true)
                            or name:find("PAID",1,true) or name:find("PURCHASE",1,true) or name:find("PREMIUM",1,true)
                            or name:find("SHOP",1,true) or name:find("CLOSE",1,true)
                        local parent=v.Parent
                        while parent and parent~=root do
                            local n=parent.Name:upper()
                            if n:find("RESET",1,true) or n:find("ROBUX",1,true) or n:find("PURCHASE",1,true) or n:find("PAID",1,true) then blocked=true end
                            parent=parent.Parent
                        end
                        for _,detail in ipairs(scanText(v)) do
                            local x=detail.t
                            if x:find("RESET",1,true) or x:find("R$",1,true) or x:find("ROBUX",1,true) or x:find("VIP XP",1,true) then blocked=true end
                        end
                        if not blocked then
                            if found and found~=v then return nil,"ambiguous" end
                            found=v
                        end
                    end
                end
            end
            if not found then return nil,"missing" end
            if not found.Active or not found.Interactable then return found,"disabled" end
            return found,"ready"
        end
        -- A tab click is only a request. Resolve fresh visible content every tick.
        local function guildContent(root,list,r)
            local board,quests,title,duplicate=false,false,nil,false
            local marker,damageSeen,attemptSeen,fightSeen
            local selected=root:GetAttribute("ActiveTab")
            if type(selected)=="string" then selected=clean(selected:upper());selected=aliases[selected] or selected else selected=nil end
            for _,line in ipairs(list) do
                local t=clean(line.t)
                if t=="SENT" or t=="ส่งแล้ว" or t=="WEEKLY QUESTS" or t=="FREE SLOT" or t=="QUEST TAKEN"
                    or t=="เควสรายสัปดาห์" or t=="รับเควสแล้ว" or t:find("NEW BOARD",1,true) or t:find("กระดานใหม่",1,true) then
                    board=true;marker=marker or t:sub(1,48)
                end
                if t:find("DAMAGE TODAY",1,true) or t:find("ความเสียหายวันนี้",1,true) then damageSeen=true end
                if t:find("ATTEMPTS",1,true) and not t:find("RESET",1,true) or t:find("ครั้งที่ลองวันนี้",1,true) then attemptSeen=true end
                if t=="FIGHT" or t=="FIGHT BOSS" or t=="ต่อสู้" then fightSeen=true end
                if t=="GUILD QUESTS AND MILESTONES" or t=="MILESTONES" or t=="ภารกิจกิลด์และเหตุการณ์สำคัญ" or t=="เหตุการณ์สำคัญ" then quests=true end
                if t=="THE DAILY GUILD BOSS" or t=="บอสกิลด์ประจำวัน" then
                    if title then duplicate=true end
                    title=line.v
                end
            end
            for _,name in ipairs({"BOARD","QUESTS","BOSS"}) do
                local tab=find(list,root,name,name)
                if tab and (tab:GetAttribute("Selected")==true or tab:GetAttribute("IsSelected")==true) then
                    if selected and selected~=name then return "Conflict" end
                    selected=name
                end
            end
            if r.phase=="boss" then
                local proof="Board="..(marker or "-").." / selected="..tostring(selected or "-").." / Boss title="..(title and "yes" or "no")
                    .." / damage="..(damageSeen and "yes" or "no").." / attempts label="..(attemptSeen and "yes" or "no").." / fight label="..(fightSeen and "yes" or "no")
                if proof~=r.tabProof then log("Guild | Window evidence • "..proof);r.tabProof=proof end
            end
            if board then
                if title or quests or selected and selected~="BOARD" then return "Board",nil,nil,true end
                return "Board"
            end
            if quests then return "Quests",nil,nil,selected and selected~="QUESTS" end
            if not title or duplicate or selected and selected~="BOSS" then return "Unknown" end
            local panel=title.Parent
            while panel and panel~=root do
                local sub,tries,damage={},0,0
                for _,line in ipairs(list) do
                    if line.v:IsDescendantOf(panel) then
                        local t=clean(line.t)
                        if t=="BOARD" or t=="BOSS" or t=="QUESTS" or aliases[t] then return "Mixed" end
                        sub[#sub+1]=line
                        if t:match("^ATTEMPTS TODAY") or t:match("^ATTEMPTS LEFT") or t:find("ครั้งที่ลองวันนี้",1,true)
                            or t:match("^ครั้งวันนี้") or t:match("^จำนวนครั้งที่เหลือ") then tries=tries+1 end
                        if t:match("^DAMAGE TODAY") or t:match("^ความเสียหายวันนี้") then damage=damage+1 end
                    end
                end
                if tries==1 and damage==1 then
                    local fight=bossAction(sub,panel,false)
                    if fight then return "Boss",panel,sub end
                end
                panel=panel.Parent
            end
            return "Boss incomplete"
        end
        local function attempts(list,root)
            for _,line in ipairs(list) do
                local t=clean(line.t):gsub(",","")
                if t:find("ATTEMPTS TODAY",1,true) or t:find("ATTEMPTS LEFT",1,true)
                    or t:find("ครั้งที่ลองวันนี้",1,true)
                    or t:find("ครั้งวันนี้",1,true) or t:find("จำนวนครั้งที่เหลือ",1,true) then
                    local a,b=t:match("(%d+)%s*/%s*(%d+)")
                    if not a then
                        for _,v in ipairs(scanText(line.v.Parent)) do
                            local x,y=clean(v.t):match("^(%d+)%s*/%s*(%d+)$")
                            if x and y=="3" then
                                if a then return end
                                a,b=x,y
                            end
                        end
                    end
                    if a and tonumber(b)>0 and tonumber(a)<=tonumber(b) then return tonumber(a),tonumber(b) end
                end
            end
        end
        -- Only refresh a fully taken weekly board. Active expeditions are independent.
        local function freeLabel(x)
            return x:match("^NEW BOARD%s*:%s*FREE$") or x:match("^กระดานใหม่%s*:%s*ฟรี$")
        end
        local function freeBoard(r,list,root,now)
            local taken,sent,available,refresh=0,0,false,nil
            for _,line in ipairs(list) do
                local t=clean(line.t)
                if t=="QUEST TAKEN" or t=="รับเควสแล้ว" then taken=taken+1 end
                if t=="SENT" or t=="ส่งแล้ว" then sent=sent+1 end
                if t=="SEND" or t=="ส่ง" then available=true end
                if t:match("^0%s+LEFT THIS WEEK") then return false end
                if freeLabel(t) and freeLabel(clean(rewardText(line.v))) then
                    local v=owner(line.v,root)
                    if not v or refresh and refresh~=v then return false end
                    refresh=v
                end
            end
            if r.refreshAt then
                if available then
                    note("Board • new quests visible")
                    r.refreshAt=nil
                elseif now-r.refreshAt<5 then return true
                else note("Board • refresh unconfirmed");r.refreshAt=nil end
                return false
            end
            if available or not refresh or r.refreshed or (taken~=4 and sent~=4) then return false end
            local function paid(t)
                return t:find("R$",1,true) or t:find("ROBUX",1,true) or t:find("GEM",1,true)
                    or t:find("BUY",1,true) or t:find("PAID",1,true) or t:find("PURCHASE",1,true)
                    or t:find("TOKEN",1,true) or t:find("เพชร",1,true) or t:find("อัญมณี",1,true)
            end
            if paid(refresh.Name:upper()) or paid(rewardText(refresh)) then return false end
            for _,detail in ipairs(scanText(refresh)) do
                if paid(detail.t) or paid(rewardText(detail.v)) then return false end
            end
            if press(r,refresh,"Board • free refresh requested",now) then
                r.refreshAt=now;r.refreshed=true
                return true
            end
            note("Board • free refresh unavailable")
            return false
        end
        function g.tick(r,screen,now)
            if now>=r.deadline then
                if r.phase=="close" or not screen or r.phase=="battle" or r.phase=="wait" then
                    g.finish(now,"Timeout / "..r.phase,300);return
                end
                finish(r,now,"Timeout / "..r.phase)
            end
            if not screen or inputBusy(true) then return end
            local hud=at(screen,"HUD")
            local state=rewardText(at(hud,"panel","Label"))
            if r.phase=="wait" then
                if not (g.boss or g.claim or g.board) then g.finish(now,"Disabled");return end
                if raidResult(screen,now,true) then r.nextAt=now+1;return end
                if solo.raidTitle(state) then
                    local auto=at(hud,"RaidAutoFight")
                    local t=rewardText(at(auto,"Label"))
                    if t=="" then t=rewardText(auto) end
                    t=t:gsub("%s","")
                    if (t=="AUTORAID:ON" or t=="การโจมตีอัตโนมัติ:เปิด") and ui.mainMode==3 and not r.paused then
                        r.paused=press(r,auto,"Finishing current raid",now)
                    end
                    note("Waiting for raid to finish");r.nextAt=now+1;return
                end
                if state=="" and r.paused then return end
                advance(r,now);r.deadline=now+85
            end
            local all=scanText(screen)
            local root,list,title=window(screen,all,"GUILD","กิลด์",function(sub,p)
                return find(sub,p,"BOARD","บอร์ด") and find(sub,p,"BOSS","บอส")
            end)
            local picker,party,head=window(screen,all,"PICK A PARTY","เลือกปาร์ตี้",function(sub,p)
                return find(sub,p,"AUTO-PICK BEST PARTY","เลือกปาร์ตี้ที่ดีที่สุดอัตโนมัติ")
            end)
            if r.phase=="battle" then
                local fighting=state:find("GUILD BOSS",1,true) or state:find("บอสกิล",1,true)
                if fighting and not r.inFight then
                    r.inFight=true
                    note("Guild boss • battle HUD detected")
                end
                for _,line in ipairs(all) do
                    if line.t:find("DAMAGE DONE",1,true) or line.t:find("YOUR TEAM FELL",1,true)
                        or r.inFight and (line.t:find("ทีมของคุณล้ม",1,true) or line.t:find("ความเสียหายที่ทำ",1,true))
                        or line.t:find("GUILD BOSS",1,true) and line.t:find("RESULT",1,true) then
                        local p=line.v.Parent
                        while p and p~=screen and p~=hud do
                            local sub=scanText(p)
                            local back=find(sub,p,"BACK","กลับ") or find(sub,p,"LEAVE","ออก")
                            if back and (r.inFight or has(sub,"DAMAGE DONE")) then
                                if not r.back and press(r,back,"Boss result • BACK",now) then r.back=true;r.inFight=true end
                                return
                            end
                            p=p.Parent
                        end
                    end
                end
                if fighting then
                    if root and not r.closed then r.closed=press(r,ui.closeFor(screen,title),"Closing guild overlay",now) end
                    r.nextAt=now+1;return
                end
                if not root then r.left=true end
                if not r.inFight and not (root and r.left) then
                    if now-r.fightAt>12 then finish(r,now,"Boss start unconfirmed") end
                    return
                end
                if state=="" and not root then return end
                r.phase="boss";r.tabAt=nil;r.openAt=nil;r.first=nil;r.deadline=now+30;r.nextAt=now+2
                r.inFight,r.left,r.closed,r.back=nil,nil,nil,nil
                r.bossAt=nil;r.bossStatus=nil;r.panelVerified=nil;r.tabRetried=nil;r.currentTab=nil;r.viaQuests=nil;r.tabProof=nil
                note("Rechecking boss attempts");return
            end
            if picker then
                if not r.picking then g.finish(now,"Existing party left untouched",5*60);return end
                if r.phase=="close" or not g.board or now-r.picking>10 then
                    if not r.backAt and press(r,find(party,picker,"BACK","กลับ") or ui.closeFor(screen,head),"Party unavailable • back",now) then r.backAt=now end
                    return
                end
                if not r.picked then
                    r.picked=press(r,find(party,picker,"AUTO-PICK BEST PARTY","เลือกปาร์ตี้ที่ดีที่สุดอัตโนมัติ"),"Board • Auto-pick best party",now)
                    return
                end
                if not r.sent then
                    for _,line in ipairs(party) do
                        if line.t:match("^SEND FOR %d+ HOURS?$") then
                            r.sent=press(r,owner(line.v,picker),"Board • "..line.t,now)
                            if r.sent then r.sends=(r.sends or 0)+1 end
                            return
                        end
                    end
                end
                return
            end
            if r.phase=="close" then
                if not root then
                    log("Guild | Quest claims requested "..r.claims.." • Board slots filled "..r.slots.."/"..(r.sends or 0).." requested")
                    g.finish(now,r.reason or r.tabFailure or ("Boss attempts used "..r.confirmed.." / "..r.fights.." requested"),r.reason and 300 or nil)
                    return
                end
                if not r.closeAt or now-r.closeAt>=2 then
                    if press(r,ui.closeFor(screen,title),"Closing Guild",now) then r.closeAt=now end
                end
                return
            end
            if not root then
                if not r.openAt then
                    local open=hud and find(scanText(hud),hud,"GUILD","กิลด์")
                    if hud and not open then
                        for _,line in ipairs(scanText(hud)) do
                            if clean(line.t)=="GUILD" or clean(line.t)=="กิลด์" then
                                open=rushButton(line.v,hud);break
                            end
                        end
                    end
                    if not open and hud then
                        local named=at(hud,"Guild")
                        if named and named:IsA("GuiButton") then open=named end
                    end
                    if not r.guildResolved and open then r.guildResolved=ui.nav.resolveButton(open) end
                    open=r.guildResolved or open
                    if press(r,open,"Opening Guild",now) then r.openAt=now end
                    r.first=r.first or now
                end
                if now-(r.openAt or r.first)>10 then finish(r,now,"Guild tabs unavailable") end
                return
            end
            if r.phase=="quests" and not g.claim or r.phase=="board" and not g.board or r.phase=="boss" and not g.boss then advance(r,now);return end
            local quests=r.phase=="quests"
            local board=r.phase=="board"
            local current,panel,content,conflict=guildContent(root,list,r)
            if r.currentTab~=current then
                log("Guild | Current tab: "..current);r.currentTab=current
            end
            local wanted=quests and "Quests" or board and "Board" or "Boss"
            if current~=wanted or conflict then
                r.tabWait=r.tabWait or now
                if now-r.tabWait>6 then
                    note(wanted.." tab unconfirmed")
                    if r.phase=="boss" then
                        r.tabFailure="Tab switch unconfirmed • Boss"
                        log("Guild | "..r.tabFailure)
                    end
                    advance(r,now)
                elseif r.phase=="boss" and r.viaQuests and (current~="Quests" or conflict) then
                    -- Navigation only. Do not execute quest or board actions during recovery.
                    return
                elseif r.phase=="boss" and current=="Board" and not conflict and r.tabAt
                    and not r.tabRetried and now-r.tabAt>=3 and find(list,root,"QUESTS","เควส") then
                    local tab=find(list,root,"QUESTS","เควส")
                    if press(r,tab,"Board still visible • Quests recovery requested",now) then
                        r.viaQuests=true
                    else note("Quests recovery blocked");r.nextAt=now+0.5 end
                elseif current~="Boss incomplete" and (not r.tabAt or (now-r.tabAt>=3 and not r.tabRetried)) then
                    local tab=find(list,root,quests and "QUESTS" or board and "BOARD" or "BOSS",quests and "เควส" or board and "บอร์ด" or "บอส")
                    if press(r,tab,wanted.." tab requested #"..(r.tabAt and "2" or "1"),now) then
                        if r.viaQuests then r.viaQuests=nil;r.tabWait=now end
                        r.tabRetried=r.tabAt~=nil;r.tabAt=now
                    else note("Tab missing or covered • "..r.phase);r.nextAt=now+0.5 end
                end
                return
            end
            r.tabWait=nil;r.viaQuests=nil
            if panel then
                root,list=panel,content
                if not r.panelVerified then log("Guild | Boss panel detected");r.panelVerified=true end
            end
            if quests then
                for _,line in ipairs(list) do
                    if line.t:match("^%+[%d,]+$") or clean(line.t)=="CLAIM" then
                        local v=owner(line.v,root)
                        if v and not r.used[v] and progress(v,root) then
                            if press(r,v,"Quest reward #"..(r.claims+1).." requested • "..line.t,now) then
                                r.claims=r.claims+1;r.used[v]=true;return
                            end
                            r.used[v]=(r.tried==v) or nil;r.tried=v;return
                        end
                    end
                end
            elseif board then
                local free=0
                for _,line in ipairs(list) do if clean(line.t)=="FREE SLOT" or clean(line.t)=="ช่องว่าง" then free=free+1 end end
                if r.picking then
                    if not r.picked and not r.backAt and now-r.picking<5 then return end
                    if r.sent then
                        if free<r.freeBefore and (free>0 or has(list,"RECALL") or now-(r.slotWait or now)>=1) then
                            r.slots=r.slots+1
                            note("Board • slot filled / "..free.." free")
                        else
                            r.slotWait=r.slotWait or now
                            if now-r.slotWait<3 then return end
                            note("Board • send unconfirmed, free slots unchanged")
                        end
                        r.slotWait=nil
                    end
                    r.picking,r.picked,r.sent,r.backAt=nil,nil,nil,nil
                end
                local send
                for _,line in ipairs(list) do
                    local v=owner(line.v,root)
                    if v and not r.used[v] then
                        if clean(line.t)=="CLAIM" or clean(line.t)=="COLLECT" then
                            if press(r,v,"Collect expedition",now) then r.used[v]=true;return end
                        elseif (line.t=="SEND" or line.t=="ส่ง") and (not send or v.AbsolutePosition.Y>send.AbsolutePosition.Y) then send=v end
                    end
                end
                if freeBoard(r,list,root,now) then return end
                if send and free>0 and (r.jobs or 0)<4 then
                    if press(r,send,"Board • opening party",now) then
                        r.freeBefore=free;r.used[send]=true;r.picking=now;r.jobs=(r.jobs or 0)+1
                    else r.used[send]=true end
                    return
                end
            else
                local loot,lootState=bossAction(list,root,true)
                local fight,fightState=bossAction(list,root,false)
                local left,total=attempts(list,root)
                local status="Attempts: "..(left and left.."/"..total or "?").." • FIGHT "..fightState.." • loot "..lootState
                if status~=r.bossStatus then log("Guild | "..status);r.bossStatus=status end
                r.bossAt=r.bossAt or now
                if left and r.previous and left<r.previous and (left>0 or now-r.bossAt>=2) then
                    r.confirmed=r.confirmed+1
                    r.previous=nil
                    note("Boss attempt confirmed • "..left.." left")
                end
                if loot and not r.used[loot] and not r.lootSent and lootState=="ready" then
                    if press(r,loot,"Boss loot requested",now) then
                        r.used[loot]=true;r.lootSent=true;r.bossAt=now;return
                    end
                    if now-r.bossAt<3 then return end
                    note("Boss loot button blocked")
                end
                if left==0 then
                    if now-r.bossAt<2 then note("Checking 0 attempts • waiting for refresh");return end
                    note("No free attempts remaining • no reset")
                elseif r.fights>=3 and not r.previous then
                    note("Three attempts requested • stopped")
                else
                    local why
                    if not left then why="Attempts unreadable"
                    elseif r.previous then why="Attempts unchanged after FIGHT"
                    elseif not fight or fightState~="ready" then why="FIGHT "..fightState
                    elseif press(r,fight,"Guild boss • FIGHT / "..left.." remaining",now) then
                        r.previous=left;r.fights=r.fights+1;r.phase="battle";r.fightAt=now;r.deadline=now+180
                        r.lootSent=nil
                        return
                    else why="FIGHT blocked or covered" end
                    if now-r.bossAt<8 then note("Waiting • "..why);return end
                    local actions={}
                    for _,line in ipairs(list) do
                        local v=owner(line.v,root)
                        if v and #actions<16 then actions[#actions+1]=v.Name.."="..line.t end
                    end
                    log("Guild | "..why.." • visible buttons • "..table.concat(actions," / "))
                    finish(r,now,why);return
                end
            end
            advance(r,now)
        end
    end
    ui.guild.init()

    function ui.playTick(now)
        local req=ui.request
        if now<req.nextAt then return end
        local ownerName=req.guild and "Guild" or req.event and "Pixelmas" or req.solo and "Raid"
            or req.mode==ui.modes[4] and "Boss Rush" or "Main"
        if not ui.nav.allow(ownerName,req,req.guild and "Guild" or (req.mode and req.mode[1]) or "menu",now) then return end
        req.nextAt=now+0.3
        local window=at(playerGui,"RollBrawl")
        if req.guild then
            local ok,err=pcall(ui.guild.tick,req,window,now)
            if not ok then ui.guild.finish(now,"Error • "..tostring(err),120) end
            return
        end
        if window and ui.event.guard(req,window,now) then return end
        if req.event then
            local screen=window
            if screen then ui.event.tick(req,screen,now)
            elseif now>=req.untilAt then ui.request=nil; ui.event.note.Text="RollBrawl unavailable" end
            return
        end
        if req.solo then
            local hud=at(playerGui,"RollBrawl","HUD")
            local title=rewardText(at(hud,"panel","Label"))
            local screen=at(playerGui,"RollBrawl")
            local entries=screen and scanText(screen) or {}
            local active,back=solo.raidView(title,entries,hud,now)
            if back or req.closingPlay then
                local anchor
                for _,line in ipairs(entries) do
                    if matches(ui.modes[8][3],line.t) then anchor=line.v;break end
                    if matches(ui.modes[3][2],line.t) then anchor=line.v end
                end
                if back or anchor then
                    req.raidSeen=nil
                    req.closingPlay=true
                    req.hiddenOnce=nil
                    if now>=req.untilAt then playDone("Solo | Play close unconfirmed");return end
                    if inputBusy(true) or now<(req.closeNext or 0) or (req.closeTries or 0)>=3 then return end
                    req.closeNext=now+1.5
                    req.closeTries=(req.closeTries or 0)+1
                    local target=playTarget(screen,entries,ui.modes[8])
                    if not target or req.closeTries==2 then target=ui.closeFor(screen,anchor) or target end
                    local sent=target and rewardPress(target)
                    log("Raid | Close Play "..req.closeTries.." • "..(sent and target.Name or "blocked / missing"))
                    return
                end
                if req.dismissOnly then
                    if not screen then
                        if now>=req.untilAt then playDone("Raid | Play close unconfirmed") end
                        return
                    end
                    if not req.hiddenOnce then req.hiddenOnce=true;return end
                    playDone("Raid | Play closed • checking battle")
                    return
                end
                if not active then
                    if now>=req.untilAt then playDone("Solo | Waiting for Raid HUD after Play closed") end
                    return
                end
            end
            if active then
                -- Require two consecutive combat samples after menu transitions.
                if not req.raidSeen then req.raidSeen=true;return end
                if req.restore then rush.phase=0; rush.resumeRaid=false; savePreferences() end
                solo.pending=solo.repeatMode==1
                solo.after=0
                solo.confirmedUntil=now+5
                playDone(req.closingPlay and "Solo | IN RAID • Play closed" or "Solo | IN RAID • Raid HUD detected")
                return
            end
            req.raidSeen=nil
            if has(entries,"CLOSE PARTY") then
                local owned=false
                for _,entry in ipairs(entries) do
                    local who=entry.t:gsub("’","'"):match("^%s*([%w_]+)'S PARTY")
                    if who then owned=who==(player.Name or ""):upper(); break end
                end
                if not owned then playDone("Raid | Waiting for party leader"); return end
                if not req.partyStarted then
                    local start=button(entries,screen,"START RAID")
                    if rushPress(req,start,"START RAID") then
                        req.partyStarted=true
                        req.sent=start
                        req.untilAt=now+15
                    end
                elseif now>=req.untilAt then
                    playDone("Raid | Start unconfirmed • check game error")
                end
                return
            end
            if req.sent then
                if now>=req.untilAt then
                    if req.restore then rush.phase=0; rush.resumeRaid=false; savePreferences() end
                    playDone("Solo | Unconfirmed • no Raid HUD")
                end
                return
            end
        end
        if req.sent then
            if req.mode==ui.modes[4] and req.auto then
                local state=rewardText(at(playerGui,"RollBrawl","HUD","panel","Label"))
                if state:find("BOSS RUSH",1,true) or state:find("บอสรัช",1,true) then
                    rush.phase=1; rush.seen=now
                    savePreferences()
                    playDone("Boss Rush • HUD confirmed")
                elseif now>=req.untilAt then
                    rush.entryFailed(req,now,"start unconfirmed")
                    savePreferences()
                end
                return
            end
            if not isVisible(req.sent) then
                playDone(req.mode[1].." • start screen closed")
            elseif now>=req.untilAt then
                if req.mode==ui.modes[4] and req.auto then
                    rush.entryFailed(req,now,"start unconfirmed")
                    savePreferences()
                    return
                end
                playDone(req.mode[1].." • start unconfirmed, check game")
            end
            return
        end
        if now>=req.untilAt or (not req.auto and not req.main and ((not req.story and (page~="Play" or compact)) or launch and cooldown==0)) then
            if req.story then
                local view=at(playerGui,"RollBrawl","HUD","Story") or at(playerGui,"RollBrawl","Story")
                if view and isVisible(view) then
                    local labels={}
                    for _,entry in ipairs(scanText(view)) do
                        if #labels>=8 then break end
                        labels[#labels+1]=entry.t:sub(1,40)
                    end
                    log("Story | Visible labels • "..table.concat(labels," / "))
                end
                playDone("Story "..req.story.." • "..(req.reason or "Check stage list"))
            elseif req.solo and now>=req.untilAt then
                local reason=solo.note.Text~="" and solo.note.Text or "waiting for Play menu"
                if req.opened and not req.navConfirmed then
                    reason=req.playFallback and "PLAY signals sent • menu unconfirmed" or "PLAY sent • menu unconfirmed"
                end
                playDone("Solo timeout • "..reason)
            elseif req.mode==ui.modes[4] and now>=req.untilAt then
                if req.auto then
                    rush.entryFailed(req,now,"timeout • "..(req.reason or "waiting for UI"))
                    savePreferences()
                    return
                end
                playDone("Boss Rush timeout • "..(req.reason or "waiting for UI"))
            else
                playDone(req.mode[1].." • cancelled or unavailable")
            end
            return
        end
        local screen=at(playerGui,"RollBrawl")
        if not screen then rushWait(req,"RollBrawl not loaded"); return end
        if inputBusy(true) then rushWait(req,"Waiting for input release"); return end
        if req.auto then
            local hud=at(screen,"HUD")
            local roll=at(hud,"Roll","panel")
            if roll and isVisible(roll) then
                rushWait(req,"Waiting for Summon to close")
                if not req.closed then req.closed=closeRoll(hud) end
                return
            end
        end
        local list=scanText(screen)
        checkPlaySignal(req,screen,list,now)
        ui.nav.inspectPlay(req,screen,list,now)
        if req.story then ui.story.tick(req,screen,list); return end
        if req.solo and raidStep(screen,list,req) then return end
        if req.opened and not req.navConfirmed and playTarget(screen,list,req.mode) then
            log("Navigation | Play destination confirmed • "..req.mode[1])
            req.navConfirmed=true
            ui.nav.current="Play destination"
        end
        if req.main then
            local direct=playTarget(screen,list,req.mode)
            if direct then req.mainTarget=direct else req.mainTarget=nil end
        end
        if req.mode==ui.modes[4] then
            local state=rewardText(at(screen,"HUD","panel","Label"))
            if state:find("RAID BOSS",1,true) or state:find("บอสการบุกรุก",1,true) then
                rush.retry=0
                playDone("Boss Rush • Raid still active")
                return
            end
            local detail,start=rush.detail(screen,list)
            if detail then
                if rushPress(req,start,"START RUSH") then
                    -- A sent START is not evidence of a running Rush.
                    req.sent=start
                    req.untilAt=now+5
                    log("Play | Boss Rush • start sent")
                    ui.playNote.Text="Checking Boss Rush"
                end
                return
            end
            if req.tile then rushWait(req,"Waiting for TAILED BEAST RUSH"); return end
            for _,entry in ipairs(list) do
                local minutes=tonumber(entry.t:match("BEASTS ARE BACK IN%s*(%d+)%s*M"))
                if minutes and minutes>0 and minutes<=60 and has(list,"BOSS RUSH") then
                    rush.gameDue=os.time()+minutes*60
                    rush.retry=0
                    if req.auto and (ui.mainMode~=0 or rush.resumeRaid) then rush.phase=2 end
                    savePreferences()
                    playDone("Boss Rush • game cooldown "..minutes.." min")
                    return
                end
            end
            local tile=playTarget(screen,list,req.mode)
            if not tile then
                if has(list,"BOSS RUSH") or has(list,"บอสรัช") then
                    rushWait(req,"Rush title found • no matching action")
                elseif not req.opened then
                    req.opened=rushPress(req,playOpener(screen,list),"PLAY")
                else
                    rushWait(req,"PLAY sent • waiting for Boss Rush card")
                end
                return
            end
            req.rushTarget=tile
        end
        local count=0
        for _,mode in ipairs(ui.modes) do
            for _,line in ipairs(list) do
                if matches(mode[2],line.t) then count=count+1; break end
            end
        end
        local raidCard=req.solo and playTarget(screen,list,req.mode)
        if count<2 and not req.mainTarget and not req.rushTarget and not raidCard then
            if not req.opened then req.opened=rushPress(req,playOpener(screen,list),"PLAY") end
            return
        end
        local obj=req.mainTarget or req.rushTarget or raidCard or playTarget(screen,list,req.mode)
        if not obj then rushWait(req,"Waiting for "..req.mode[1]); return end
        local scroll=obj.Parent
        while scroll and scroll~=screen do
            if scroll:IsA("ScrollingFrame") and not req.scrolled then
                req.scrolled=true
                local y=scroll.CanvasPosition.Y+obj.AbsolutePosition.Y-scroll.AbsolutePosition.Y
                scroll.CanvasPosition=Vector2.new(scroll.CanvasPosition.X,math.max(0,y-scroll.AbsoluteSize.Y/2))
                return
            end
            scroll=scroll.Parent
        end
        local sent
        if req.solo then
            sent=rushPress(req,obj,"Raids card")
            if not sent then return end
        elseif req.rushTarget then
            sent=rushPress(req,obj,"Rush card")
            if not sent then return end
        else
            sent=rewardPress(obj)
        end
        if sent and req.solo then
            req.cardAttempts=(req.cardAttempts or 0)+1
            req.cardRetry=now+2
            req.tile=true
            req.untilAt=now+15
            solo.note.Text="Waiting for Raid details"
            log("Solo | Raids card sent • awaiting View Bosses / Raid details")
            return
        end
        if sent and req.mode==ui.modes[4] then
            req.tile=true
            ui.playNote.Text="Waiting for START RUSH"
            return
        end
        playDone(req.mode[1]..(sent and " • action sent" or " • blocked or disabled"))
    end
    local function activeRewardPage(list)
        for _,r in ipairs(list) do
            local s=r.t
            if s:find("LOGIN STREAK",1,true) or s:find("NEXT REWARD IN",1,true)
                or s:find("เข้าสู่ระบบต่อเนื่อง",1,true) or s:find("รางวัลถัดไป",1,true) then return 1 end
            if s:find("NEW MISSIONS IN",1,true) or s:find("ภารกิจใหม่",1,true) then return 2 end
            if s:find("ACHIEVEMENTS CLAIMED",1,true) or s:find("รับความสำเร็จ",1,true) then return 3 end
        end
    end
    -- Daily and the group offer are siblings. Generic CLAIM never identifies login.
    local function dailyReward(root,list)
        local streak,found,day
        for _,r in ipairs(list) do
            local t=r.t
            if t:find("CLAIMED!",1,true) or t:find("NEXT REWARD IN",1,true)
                or t:find("รางวัลถัดไป",1,true) or t:find("รับแล้ว",1,true) then return end
            local current=t:match("LOGIN STREAK%s*:%s*DAY%s+(%d+)%s+OF%s+%d+")
                or t:match("เข้าสู่ระบบต่อเนื่อง.-วันที่%s*(%d+)")
            if current then streak=tonumber(current) end
            local n=tonumber(t:match("^CLAIM%s+DAY%s+(%d+)%s*!?$")
                or t:match("^รับรางวัลวันที่%s*(%d+)%s*!?$") or t:match("^รับวันที่%s*(%d+)%s*!?$"))
            if n and n>=1 and n<=5 then
                local obj=owner(r.v,root)
                if obj then
                    local p=obj
                    while p and p~=root do
                        local key=p.Name:upper()
                        if key:find("GROUP",1,true) or key:find("PAID",1,true) then return end
                        p=p.Parent
                    end
                    if found and (obj~=found or day~=n) then return end
                    found,day=obj,n
                end
            end
        end
        if found and (not streak or streak==day) then return found,day end
    end
    -- Public promo list, checked 2026-12-17. Track attempts by exact code per account.
    local promos={{"CONTRACTQUEEN",0},{"50KCCU",30},{"100KCCU",40},{"150KCCU",50},{"200KCCU",50},{"310KCCU",55}}
    local function promoQueue(hud)
        local raw=visibleText(at(hud,"PlayerLevel","LevelNum")) or ""
        local lv=tonumber(raw:match("%d+"))
        local result,locked={},0
        for _,entry in ipairs(promos) do
            if not codes.sent[entry[1]] then
                if lv and lv<entry[2] then locked=locked+1
                else result[#result+1]=entry[1] end
            end
        end
        return result,locked,lv
    end
    local function codeNote(msg)
        if codes.status.Text~=msg then codes.status.Text=msg; log("Codes | "..msg) end
    end
    local function codeResponse(list)
        for _,r in ipairs(list) do
            if not r.v:IsA("TextBox") then
                local t=r.t
                if t:find("ALREADY REDEEM",1,true) or t:find("ALREADY USED",1,true) or t:find("ใช้ไปแล้ว",1,true) then return "Used",t end
                if t:find("INVALID CODE",1,true) or t:find("EXPIRED",1,true) or t:find("หมดอายุ",1,true) or t:find("รหัสไม่ถูกต้อง",1,true) then return "Invalid/expired",t end
                if t:find("REQUIRED LEVEL",1,true) or t:find("REQUIRES LEVEL",1,true) or t:find("ต้องมีเลเวล",1,true) then return "Level locked",t end
                if t:find("SUCCESSFULLY REDEEMED",1,true) or t:find("CODE REDEEMED",1,true) or t:find("แลกสำเร็จ",1,true) then return "Redeemed",t end
            end
        end
    end
    local function codeTick(run,root,list,now)
        local code=run.codes[1]
        if not codes.on or not code then return false end
        if not run.submitted and not run.tabAt and not button(list,root,"REDEEM","REDEEM!") then
            if rewardPress(button(list,root,"CODES","CODE")) then run.tabAt=now end
            codeNote("Opening Codes")
            return true
        end
        local redeem=button(list,root,"REDEEM","REDEEM!")
        local box
        for _,v in ipairs(root:GetDescendants()) do
            if v:IsA("TextBox") and isVisible(v) and v.TextEditable~=false then
                if box then codeNote("Multiple fields / skipped"); return false end
                box=v
            end
        end
        if run.submitted then
            local result,reply=codeResponse(list)
            if not reply or reply==run.prior then
                if now-run.submitted<3 then return true end
                result="Sent / unconfirmed"
            elseif now-run.submitted<1.5 then return true end
            codeNote(code.." / "..result)
            if result=="Level locked" then
                codes.sent[code]=nil
                codes.lockLevel=run.level or -1
                savePreferences()
            end
            table.remove(run.codes,1)
            run.submitted,run.filled=nil,nil
            return #run.codes>0
        end
        if not redeem or not box then
            codeNote("Waiting for code field / Redeem")
            return true
        end
        if not run.filled then
            if box.Text~="" and box.Text~=run.previous and box.Text~=code then
                codeNote("Field occupied / skipped")
                return false
            end
            box.Text=code
            run.filled=box
            codeNote("Entering "..code)
            return true
        end
        if box~=run.filled or box.Text~=code then codeNote("Field changed / stopped"); return false end
        local _,prior=codeResponse(list)
        if rewardPress(redeem) then
            run.prior,run.previous,run.submitted=prior,code,now
            codes.sent[code]=true
            savePreferences()
            codeNote("Sent "..code)
        end
        return true
    end
    codes.toggle.Activated:Connect(function()
        codes.on=not codes.on
        codes.poll,codes.lockLevel=0,nil
        layout()
        savePreferences()
        codeNote(codes.on and "Queued" or "Off")
    end)
    -- Only the precise free action in the VIP strip is eligible. Never press a
    -- price, DETAILS, GIFT, or a generic claim elsewhere in the shop.
    do
        local function caption(b,tab)
            if not b or not b:IsA("GuiButton") or not isVisible(b) then return "" end
            local parts={}
            local function add(v)
                local t=rewardText(v)
                if t~="" then parts[#parts+1]=t end
            end
            add(b)
            for _,v in ipairs(b:GetDescendants()) do
                if v:IsA("GuiButton") or v:IsA("TextBox") then return nil end
                add(v)
            end
            local nodes=b:GetDescendants()
            nodes[#nodes+1]=b
            for _,v in ipairs(nodes) do
                local key=navKey(v.Name)
                for _,word in ipairs({"BUY","PURCHASE","GIFT","ROBUX","PRICE","PRODUCT","GAMEPASS","SUPERGEM","BUNDLE"}) do
                    if not (tab and word=="BUNDLE") and key:find(word,1,true) then return nil end
                end
                if v:GetAttribute("ProductId") or v:GetAttribute("GamePassId") or v:GetAttribute("Price") then return nil end
            end
            return table.concat(parts," ")
        end
        local function shop(screen,list)
            for _,r in ipairs(list) do
                if r.t=="BUNDLES" then
                    local p=r.v.Parent
                    while p and p~=screen and p.Name~="HUD" do
                        local lines=scanText(p)
                        if has(lines,"SHOP") and has(lines,"GAMEPASSES") and has(lines,"SUPER GEMS") then
                            return p,lines
                        end
                        p=p.Parent
                    end
                end
            end
        end
        local function strip(root,lines)
            local label
            for _,r in ipairs(lines) do
                if r.t=="VIP PROGRESS" then
                    if label then return end
                    label=r.v
                end
            end
            local p=label and label.Parent
            while p and p~=root do
                local rows=scanText(p)
                if has(rows,"BUNDLES") or has(rows,"GIFT") then return end
                if has(rows,"DETAILS") and has(rows,"SUPER GEMS") then return p end
                p=p.Parent
            end
        end
        local function free(panel)
            local claim,xp
            for _,v in ipairs(panel:GetDescendants()) do
                if v:IsA("GuiButton") and isVisible(v) then
                    local raw=(caption(v) or ""):match("^CLAIM %+(%d[%d,]*) VIP XP$")
                    local n=raw and numberFrom(raw)
                    if n and n>0 then
                        if claim then return end
                        claim,xp=v,n
                    end
                end
            end
            if claim and claim.Active and claim.Interactable then return claim,xp end
        end
        local function note(text) log("VIP EXP | "..text) end
        function rewards.vipTick(run,screen,now)
            local function stop(msg)
                if msg then note(msg) end
                rewards.run=nil
            end
            local unknown=run.sent and "Claim unconfirmed" or "Not available"
            if run.interrupted or ui.manual.shown or not screen then return stop(unknown) end
            if inputBusy(true) then
                if now>=run.limit then stop(unknown) end
                return
            end
            local list=scanText(screen)
            local root,lines=shop(screen,list)
            if not run.open then
                if root or not rewards.vip or now>=run.limit then return stop(unknown) end
                local b=button(list,screen,"SHOP")
                if caption(b)~="SHOP" or not rewardPress(b) then return stop(unknown) end
                run.open=true
                return
            end
            if not root then
                if run.closed then return stop() end
                if run.root or now>=run.limit then return stop(unknown) end
                return
            end
            if run.root and root~=run.root then return stop(unknown) end
            run.root=root
            if run.closed then
                if now>=run.closed+2 then stop("Shop close unconfirmed") end
                return
            end
            local function finish(msg)
                note(msg)
                local x=button(lines,root,"X","×") or button(lines,root,"✕")
                if not x then
                    for _,v in ipairs(root:GetDescendants()) do
                        local key=navKey(v.Name)
                        if v:IsA("ImageButton") and isVisible(v) and (key=="CLOSE" or key=="CLOSEBUTTON" or key=="X")
                            and (v.Parent==root or v.Parent.Parent==root) then
                            if x then return stop("Shop close ambiguous") end
                            x=v
                        end
                    end
                end
                local t=caption(x)
                local icon=x and x:IsA("ImageButton") and t=="" and not x:GetAttribute("ProductId")
                    and not x:GetAttribute("GamePassId") and not x:GetAttribute("Price")
                if (icon or t=="X" or t=="×" or t=="✕") and rewardPress(x) then run.closed=now
                else stop("Shop close unconfirmed") end
            end
            local panel=strip(root,lines)
            if run.sent then
                if panel==run.panel and run.sent:IsDescendantOf(panel) and caption(run.sent)=="CLAIMED" then
                    return finish("+"..run.xp.." claimed")
                end
                if now>=run.verify then finish(unknown) end
                return
            end
            if not rewards.vip or now>=run.limit then return finish(unknown) end
            if not panel then
                local tab=button(lines,root,"BUNDLES")
                if not run.tab and caption(tab,true)=="BUNDLES" then
                    run.tab=true
                    rewardPress(tab)
                end
                return
            end
            local claim,xp=free(panel)
            if not claim then
                run.loaded=run.loaded or now
                if now-run.loaded>=1 then finish(unknown) end
                return
            end
            note("Claim available")
            if not rewardPress(claim) then return finish("Claim unconfirmed") end
            run.sent,run.panel,run.xp,run.verify=claim,panel,xp,now+4
        end
    end
    local function finishRewards(run)
        rewards.run=nil
        if run.vipDue then rewards.due=os.time()+18000 end
        if run.collect and rewards.on then
            rewards.due=os.time()+18000
            rewardNote("Checked "..run.checked.."/3  /  Next in 5h")
        elseif not rewards.on then rewards.status.Text="Off" end
        if run.codes and #run.codes>0 and codes.on then
            codes.poll=os.clock()+1800
            codeNote("Incomplete / retry in 30m")
        end
        savePreferences()
        if run.vipDue and rewards.vip and not run.interrupted and not (run.root and isVisible(run.root)) then
            local now=os.clock()
            rewards.run={vipPhase=true,nextAt=now,limit=now+8}
            log("VIP EXP | Checking")
        end
    end
    local function endRewards(run,root)
        if not root or not isVisible(root) then finishRewards(run); return end
        local close
        for _,b in ipairs(root:GetDescendants()) do
            if b:IsA("GuiButton") and isVisible(b) then
                local k=navKey(b.Name)
                if k=="CLOSE" or k=="CLOSEBUTTON" or k=="CLOSEBTN" or k=="BTNCLOSE"
                    or k=="X" or textOf(b)=="X" or textOf(b)=="×" then
                    if close then close=nil; break end
                    close=b
                end
            end
        end
        if not run.closeSent then run.closeSent=rewardPress(close) end
        run.closing=run.closing or os.clock()
        if os.clock()-run.closing>=4 then
            log("Rewards | Close not confirmed")
            finishRewards(run)
        end
    end
    local function rewardTick(hud,run,now)
        if now<run.nextAt then return end
        run.nextAt=now+0.8
        if run.vipPhase then
            if not hud or running(hud) or readResults(hud,true) then run.interrupted=true end
            return rewards.vipTick(run,at(playerGui,"RollBrawl"),now)
        end
        if now-run.started>55 then finishRewards(run); return end
        if inputBusy(true) then rewardNote("Waiting for game input"); return end
        if run.closing then endRewards(run,run.root); return end
        if not hud then return end
        local roll=at(hud,"Roll","panel")
        if roll and isVisible(roll) then
            if not run.closedRoll then run.closedRoll=closeRoll(hud) end
            rewardNote("Waiting for Summon to close")
            return
        end
        if launch and launch.nextAt and cooldown==0 then startLaunch(nil) end
        local screen=at(playerGui,"RollBrawl") or hud
        local all=scanText(screen)
        local root,list=rewardWindow(screen,all)
        if not root then
            if run.root then finishRewards(run); return end
            local tile=button(all,screen,"REWARDS","REWARD")
            if not tile then
                for _,line in ipairs(all) do
                    if line.t=="REWARDS" and line.v.Parent~=screen and line.v.Parent~=hud then
                        local inner=openerInside(line.v.Parent)
                        if inner and navKey(inner.Name):find("REWARD",1,true) then tile=inner; break end
                    end
                end
            end
            if tile and not run.opened then
                run.opened=rewardPress(tile)
                rewardNote("Opening Rewards")
            elseif not run.more and not run.opened then
                run.more=rewardPress(button(all,screen,"MORE") or at(hud,"Menu","Tab_more"))
                rewardNote("More > Rewards")
            end
            return
        end
        run.root=root
        local tab=run.collect and rewards.on and rewardTabs[run.index]
        if not tab and run.codes and now-run.started<=48 and codeTick(run,root,list,now) then return end
        if not tab or now-run.started>48 then endRewards(run,root); return end
        run.since=run.since or now
        local current=activeRewardPage(list)
        if not run.sent and current~=run.index and now-run.since<7 then
            if not run.selected then run.selected=rewardPress(button(list,root,tab)) end
            rewardNote("Opening "..tab)
            return
        end
        if not run.sent and current==run.index then
            local claim,day
            if run.index==1 then claim,day=dailyReward(root,list)
            else claim=button(list,root,"CLAIM ALL","CLAIM ALL!") end
            if claim and rewardPress(claim) then
                run.sent=now
                rewardNote(tab..(day and (" DAY "..day) or "").." / claim sent")
                return
            end
            if now-run.since<2 then return end
        end
        if run.sent and now-run.sent<1.5 then return end
        if current==run.index or run.sent then run.checked=run.checked+1 end
        rewardNote(tab..(run.sent and " / requested" or current==run.index and " / no available claim" or " / page not detected"))
        run.index=run.index+1
        run.since,run.sent,run.selected=nil,nil,nil
    end
    rewards.vipButton.Activated:Connect(function()
        rewards.vip=not rewards.vip
        layout()
        savePreferences()
    end)
    rewards.toggle.Activated:Connect(function()
        rewards.on=not rewards.on
        rewards.due=0
        if not rewards.on and not (rewards.run and (rewards.run.codes or rewards.run.vipPhase)) then
            local run=rewards.run
            if run and run.root and isVisible(run.root) and not inputBusy(true) then
                endRewards(run,run.root)
            end
            rewards.run=nil
        end
        layout()
        savePreferences()
        rewardNote(rewards.on and "Queued" or "Off")
    end)
    function rewards.queue(hud,now,busy)
        if rewards.run then return true end
        if not rewards.on and not codes.on and not rewards.vip then return false end
        local queue,locked,lv
        if codes.on and now>=codes.poll and hud then
            queue,locked,lv=promoQueue(hud)
            if codes.lockLevel==(lv or -1) then queue={}; locked=locked+1 end
            if #queue==0 then
                codes.poll=now+10
                codes.status.Text=locked>0 and ("Waiting for level / "..locked) or "No new codes / see Log"
                queue=nil
            end
        end
        local left=rewards.due-os.time()
        if rewards.on and left>0 then
            rewards.status.Text=string.format("Next check  %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
        end
        if not queue and (not (rewards.on or rewards.vip) or left>0) then return false end
        if busy or not hud or now<(rewards.poll or 0) then return false end
        if rewards.on and left<=0 then rewards.status.Text="Queued / waiting for game" end
        rewards.poll=now+1
        if launch and cooldown==0 and gui:GetAttribute("SummonStep") and
            not (launch.nextAt and now>=launch.nextAt) then return false end
        if readResults(hud,true) or running(hud) or inputBusy(true) then return false end
        rewards.run={started=now,nextAt=now,index=1,checked=0,vipDue=rewards.vip and left<=0,collect=rewards.on and left<=0,codes=queue,level=lv}
        if not rewards.run.collect and not queue then finishRewards(rewards.run) end
        return true
    end
    function rewards.tick(hud,now)
        local ok,err=pcall(rewardTick,hud,rewards.run,now)
        if not ok then
            log("Rewards | "..tostring(err))
            if rewards.run and rewards.run.vipPhase then
                log("VIP EXP | Claim unconfirmed")
                rewards.run=nil
            elseif rewards.run then
                rewards.run.interrupted=true
                finishRewards(rewards.run)
            end
        end
    end

    function food.tick(hud)
        if not (food.craft or food.eat) or not hud or os.clock()<food.nextAt
            or os.clock()<(ui.nav.retry.Food or 0) or os.clock()<ui.nav.untilAt
            or (ui.nav.streak>0 and ui.mainMode~=0) or ui.nav.resumeMain or ui.nav.bagCleanup then return end
        food.nextAt=os.clock()+1
        if food.due>os.time() then
            if food.closing and not inputBusy(true) then
                if not isVisible(food.closing) then food.closing=nil
                elseif os.clock()-food.closedAt<10 then
                    if not food.closeSent or (food.closeSent==true and os.clock()-food.closedAt>=4) then
                        local retry=food.closeSent
                        if closeKitchen(food.closing) then food.closeSent=retry and "retried" or true end
                    end
                else
                    log("Food | Kitchen close not confirmed")
                    food.closing=nil
                end
            end
            local left=food.due-os.time()
            food.state.Text=string.format("Kitchen  /  %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
            return
        end
        if food.due>0 then
            food.due,food.closing=0,nil
            log("Food | Starting scheduled cycle")
        end
        if inputBusy(true) or type(firesignal)~="function" then note("Waiting for game input"); return end
        local roll=at(hud,"Roll","panel")
        if roll and isVisible(roll) then note("Waiting for Summon to close"); return end
        local screen=at(playerGui,"RollBrawl") or hud
        local all=scanText(screen)
        local root,list=kitchen(all,screen)
        if not root then
            if food.pending then note("Waiting for "..food.pending.kind.." confirmation"); return end
            navigateFood(screen,all,hud)
            return
        end
        food.step,food.since,food.reported=nil,nil,nil
        if food.navAttempt and not food.entered then ui.nav.confirm("Food",food.navAttempt,"Kitchen") end
        local now=os.clock()
        food.root=root
        food.entered=food.entered or now
        if now-food.entered>=45 then
            rest(root,"Kitchen timeout")
            return
        end
        local name=dishes[food.index]
        if ui.vaultScanAt==nil or now>=ui.vaultScanAt then
            ui.vaultScanAt=now+3
            for _,dish in ipairs(dishes) do
                local _,_,qty=findRow(root,list,dish)
                ui.observeQty(dish,qty)
            end
        end
        local row,sub,stock,bag,card=findRow(root,list,name)
        ui.observeQty(name,stock)
        if food.pending then
            local q=food.pending
            if stock and ((q.kind=="cook" and stock>q.before) or (q.kind=="eat" and stock<q.before)) then
                food.pending,food.last=nil,nil
                if q.kind=="eat" then
                    food.eaten=food.eaten+1
                    food.refreshUntil=now+7
                    note("Ate "..name.." / "..stock.." left")
                    if stock==0 or food.eaten>=food.limit then rest(root,"Finished "..name) end
                else
                    food.cooked=true
                    note("Cooked "..(stock-q.before).." "..name)
                end
            else
                note("Waiting for "..q.kind.." confirmation")
            end
            return
        end
        -- Some builds replace COOK with an ingredient warning, remove MAX
        -- or leave the amount blank. A missing control must not stall the loop.
        if food.craft and not food.cooked then
            local cook=button(list,root,"COOK")
            local max,n,group=recipe(root,cook,name)
            local cap=food.caps[food.index]
            local room=cap>0 and stock and cap-stock
            local shortage=has(list,"NOT ENOUGH INGREDIENTS") or has(list,"MISSING INGREDIENTS")
                or has(list,"วัตถุดิบไม่พอ") or has(list,"ส่วนผสมไม่พอ")
            local unavailable=max and (n==0 or not cook.Active or not cook.Interactable
                or (not food.maxAt and (not max.Active or not max.Interactable)))
            if room and room<=0 then
                food.cooked=true
                note("Stock full / "..stock.." of "..cap)
            elseif (row and not bag and (shortage or unavailable)) or now-food.entered>=10 then
                food.cooked=true
                food.last=nil
                note((shortage or unavailable) and "Ingredients unavailable / checking bag" or "Craft timeout / checking bag")
            elseif bag or not row then
                if not has(list,"COOK") then send(foodTab(root,list,"RECIPES"),"RECIPES")
                else note("Find "..name.." in Kitchen") end
                return
            elseif not max then
                if card and food.last~=card then send(card,"Select "..name)
                else note("Waiting for recipe / MAX") end
                return
            elseif room and n and n~=room and (not food.maxAt or n>room) then
                local controls=scanText(group)
                local step
                if n>room then step=button(controls,group,"-","−")
                else step=button(controls,group,"+") end
                if n<room and (not step or not step.Active or not step.Interactable) then
                    if send(max,"MAX / "..name) then food.maxAt=now end
                elseif step and step.Active and step.Interactable and overButton(step,buttonCenter(step)) then
                    for i=1,math.min(12,math.abs(room-n)) do
                        if not pcall(firesignal,step.Activated,nil,1) then break end
                        local _,updated=recipe(root,cook,name)
                        if updated==n and n<room then
                            if send(max,"MAX / "..name) then food.maxAt=now end
                            break
                        end
                        if not updated or updated==room then break end
                        n=updated
                    end
                    food.nextAt=now+0.15
                end
                return
            elseif room and n and n==room then
                send(cook,"Cook x"..n.." "..name,"cook",stock)
                return
            elseif not food.maxAt then
                if send(max,"MAX / "..name) then food.maxAt=now end
                return
            elseif not n then
                note("Waiting for MAX quantity")
                return
            else
                if now-food.maxAt>=0.9 then send(cook,"Cook MAX x"..n.." "..name,"cook",stock) end
                return
            end
        end
        if not food.eat or (bag and stock==0) then rest(root,name.." x"..tostring(stock or 0)); return end
        if not bag then
            food.bagAt=food.bagAt or now
            if now-food.bagAt>=8 then rest(root,"Bag unavailable"); return end
            send(foodTab(root,list,"FOOD BAG"),"FOOD BAG")
            return
        end
        local remaining=buffSeconds(list,sub,name)
        local eat=button(sub,row,"EAT") or button(sub,row,"EAT AGAIN","กินอีก")
        if food.refreshUntil and now<food.refreshUntil and
            (not remaining or not eat or not eat.Active or not eat.Interactable) then
            note("Refreshing Food Bag / ate "..food.eaten)
            return
        end
        if not remaining or remaining>4*3600 or food.eaten>=food.limit or not eat or not eat.Active or not eat.Interactable then
            rest(root,not remaining and "Other or unknown buff" or "Food limit reached")
            return
        end
        send(eat,"Eat "..name,"eat",stock)

    end
end

local function cooldownTick(hud)
    local left = cooldown - os.time()
    if left <= 0 then
        cooldown = 0
        restore.Text = "APL  +"
        if not ui.manual.shown then ui.manual.small.Text="AUTO MODE" end
        savePreferences()
        log("Cooldown finished / checking gems")
        startLaunch(nil)
        return
    end
    if launch.closeUntil then
        if os.clock() > launch.closeUntil then
            log("Close button not confirmed / cooldown continues")
            launch.closeUntil = nil
        elseif hud and closeRoll(hud) then
            launch.closeUntil = nil
        end
    end
    local clock = string.format("%02d:%02d:%02d", math.floor(left/3600), math.floor(left/60)%60, left%60)
    notice.Text = "Low gems / " .. clock
    ui.manual.small.Text="AUTO MODE  /  "..clock
    restore.Text = "APL  +"
end

task.defer(function()
    local lastPanel, scanAt, scanMode
    local kitchenUntil, retryKitchen, closingRoll
    local nextObservation, nextPlay = 0, 0
    while gui.Parent do
        if page == "Play" and not compact and os.clock() >= nextPlay then
            nextPlay = os.clock() + 0.5
            refreshPlay()
        end
        local hud = at(playerGui, "RollBrawl", "HUD")
        -- Keep display and passive observations live, but suspend every automated
        -- input path (including timeout cleanup) while a player owns a menu.
        if compact and workspace.CurrentCamera then ui.manual.fit(workspace.CurrentCamera.ViewportSize) end
        local manualOK,paused=pcall(ui.manual.paused,os.clock())
        if not manualOK then
            if ui.manual.bag then manualOK,paused=true,true else ui.manual.release() end
        end
        if manualOK and not paused then
            local ok,receipt=pcall(ui.tradeReceipt,os.clock())
            paused=ok and receipt
        end
        if manualOK and paused then ui.nav.reconcile(os.clock(),ui.request,food,true) end
        if not (manualOK and paused) then
        local ready, waiting = pcall(collectWelcome, hud)
        -- Yield only before launch or between confirmed rounds. Never interrupt
        -- a pending purchase or close an active in-game Auto session.
        local now=os.clock()
        ui.nav.reconcile(now,ui.request,food,false)
        ui.nav.cleanBag(now)
        if (ui.nav.token or ui.nav.streak>0) and now>=(ui.nav.logAt or 0) then
            ui.nav.logAt=now+15
            pcall(ui.nav.note)
        end
        local expired,problem=pcall(food.expire,now)
        if not expired then log("Food | Cleanup error • "..tostring(problem)) end
        local due=(food.craft or food.eat) and os.time()>=food.due
        if kitchenUntil and (not launch or not due or now>=kitchenUntil) then
            if due and launch then retryKitchen=now+60 end
            kitchenUntil,closingRoll=nil,nil
        end
        local checking=ui.crest.run~=nil or ui.idleInventory(hud,now,ready and not waiting and not ui.request and not rewards.run
            and now>=ui.nav.untilAt and ui.nav.streak==0 and not ui.nav.resumeMain and not ui.nav.token and not ui.nav.bagCleanup
            and not kitchenUntil and not due and not food.entered and not food.opened and not food.pending
            and (not launch or (cooldown>os.time()+25 and not launch.closeUntil))
            and not (ui.rush.on and ui.rush.phase~=0) and not ui.rush.resumeRaid and now>=(ui.rush.reserve or 0))
        ui.checkingItems=checking and not ui.crest.run
        if ui.crest.run then
            local ok,err=pcall(ui.crest.tick,now)
            if not ok then ui.crest.stop();log("Crests | "..tostring(err)) end
        end
        if not checking then
        if ready and not waiting then
            local state=rewardText(at(hud,"panel","Label"))
            if (ui.nav.streak>0 or ui.nav.resumeMain) and not ui.request then
                if ui.mainMode==3 and ui.solo.raidTitle(state) then
                    ui.nav.confirm("Raid",nil,"Raid HUD")
                elseif ui.mainMode==2 and (state=="INFINITE" or state=="INFINITY" or state:match("^WAVE%s*%d")) then
                    ui.nav.confirm("Main",nil,"Infinity HUD")
                elseif ui.mainMode==1 and ui.story.value and state:find(ui.story.value,1,true)
                    and (state:find("STORY",1,true) or state:find("STAGE",1,true)) then
                    ui.nav.confirm("Main",nil,"Story HUD")
                end
            end
            local busy=ui.nav.bagCleanup or rewards.run or kitchenUntil or food.entered or food.opened or food.pending
                or now<ui.nav.untilAt or (launch and launch.closeUntil)
            if not busy and not ui.request then
                local applied,problem=pcall(ui.applyBattleDefaults,hud,now)
                if not applied then log("Play | "..tostring(problem)) end
            end
            if (ui.nav.streak>0 or ui.nav.resumeMain) and not busy and not ui.request and now>=ui.nav.untilAt then
                if ui.mainMode==3 then
                    ui.solo.pending=true
                    pcall(ui.solo.queue,hud,now,false)
                else pcall(ui.mainQueue,hud,now,false) end
            end
            local optionalBusy=busy or ui.nav.resumeMain or (ui.nav.streak>0 and ui.mainMode~=0)
            local worldOK,hold=pcall(ui.world.queue,hud,now,optionalBusy)
            if not worldOK then
                log("World Boss | "..tostring(hold))
                ui.world.poll=now+15;ui.world.hold=false
            end
            if not (worldOK and hold) then
                local ok,err=true,nil
                if ui.rush.cleanup or ui.rush.phase~=0 or
                    (now>=ui.nav.untilAt and now>=(ui.nav.retry["Boss Rush"] or 0)) then
                    local rushBusy=optionalBusy
                    if ui.rush.phase~=0 then rushBusy=busy end
                    ok,err=pcall(ui.rush.queue,hud,now,rushBusy)
                end
                if now>=ui.guild.due and (ui.guild.claim or ui.guild.board or ui.guild.boss) then
                    local okGuild,errGuild=pcall(ui.guild.queue,hud,now,optionalBusy)
                    if not okGuild then ui.guild.due=now+300;log("Guild | "..tostring(errGuild)) end
                end
                local eventOk,eventErr=pcall(ui.event.queue,hud,now,optionalBusy)
                if not eventOk then ui.event.after=now+30; log("Pixelmas | "..tostring(eventErr)) end
                local success,failure=pcall(ui.solo.queue,hud,now,busy)
                if not success then ui.solo.after=now+5; log("Solo | "..tostring(failure)) end
                if not ok then ui.rush.poll=now+5; log("Rush | "..tostring(err)) end
            end
        end
        local playing=ui.request and ready and not waiting
        if playing then
            local ok,err=pcall(ui.playTick,now)
            if not ok then
                local req=ui.request
                if req and req.auto and req.mode==ui.modes[4] then
                    ui.rush.entryFailed(req,now,"navigation error")
                else
                    if req then
                        local name=req.guild and "Guild" or req.event and "Pixelmas" or req.solo and "Raid" or "Main"
                        ui.nav.failed(name,req,"navigation error",now)
                        if req.main then ui.mainPending=true;ui.mainAfter=now+60 end
                        if req.solo then ui.solo.pending=true;ui.solo.after=now+60 end
                    end
                    ui.request=nil; ui.playNote.Text="Play scan failed"
                end
                log(tostring(err))
            end
        end
        if ready and not waiting and ui.rush.on and now<(ui.rush.reserve or 0) then playing=true end
        if ui.world.hold and ui.world.started and not ui.world.active and not rewards.run and not food.pending and not food.opened and not food.entered then playing=true end
        local rewarding=not playing and ready and not waiting and rewards.queue(hud,now,kitchenUntil or food.pending
            or food.entered or food.opened or (launch and launch.closeUntil))
        if not playing and not rewarding and ready and not waiting and hud and launch and cooldown==0 and due and not kitchenUntil
            and now>=(retryKitchen or 0) and (not gui:GetAttribute("SummonStep") or
                (launch.nextAt and now>=launch.nextAt)) and not readResults(hud,true) and not running(hud) then
            kitchenUntil=now+60
            status("Kitchen / Summon queued")
        end
        if not ready then
            status("Welcome check failed. See console.")
            if not welcome.failed then warn("[Welcome] " .. tostring(waiting)) end
            welcome.failed = true
        elseif waiting then
            -- Keep the existing summon worker paused until the modal disappears.
        elseif playing then
            -- One request owns menu navigation for this tick.
        elseif rewarding then
            rewards.tick(hud,now)
        elseif kitchenUntil then
            local popup=at(hud,"Roll","panel")
            if popup and isVisible(popup) then
                if not closingRoll then
                    local ok,sent=pcall(closeRoll,hud)
                    closingRoll=ok and sent
                end
            elseif launch.nextAt then
                startLaunch(nil)
            end
        elseif launch then
            local ok, failure = pcall(cooldown > 0 and cooldownTick or launchTick, hud)
            if not ok then
                warn("[Summon] " .. tostring(failure))
                finishLaunch("Input failed. See console for details.")
            end
        elseif not action.Interactable then
            checkActive(hud)
        elseif hud and os.clock() >= nextObservation then
            -- A late indicator may also be a manual start. Observe only.
            nextObservation = os.clock() + 1
            local step = gui:GetAttribute("SummonStep")
            if (step == "pull" or step == "active") and running(hud) then
                logQuote(hud, "Late Auto")
                showActive()
            end
        end
        if not playing and not rewarding and ready and not waiting and (kitchenUntil or food.due>os.time() or not launch or (cooldown > 0 and not launch.closeUntil)) then
            local ok,err=pcall(food.tick,hud)
            if not ok then
                food.nextAt=os.clock()+30
                food.state.Text="Kitchen scan failed"
                log("Food | "..tostring(err))
            end
        end
        end -- idle inventory navigation
        end -- manual menu guard
        local roll = at(hud, "Roll", "panel")
        if manualOK and not paused and (ui.up.level or ui.up.awaken) and os.clock()>=ui.up.due
            and not ui.request and not rewards.run and not ui.checkingItems and not food.entered
            and not ui.crest.run and not ui.guild.run and not ui.event.run and hud then pcall(ui.up.tick,hud,os.clock()) end
        pcall(ui.syncVault,hud,roll)
        updateMeter(roll)
        if ui.quote.Visible and hud then
            local selected=at(roll,pages[banner],"Pull"..quantity)
            local cost=selected and isVisible(selected) and blueGemQuote(hud,selected)
            local quote=cost==0 and "FREE • one batch" or cost and (cost.." blue gems") or "Blue gems"
            ui.quote.Text=banner:upper().."  /  "..batch.."   •   "..quote
        end
        ui.gems.Text="Blue gems   "..(visibleText(at(hud,"Gems","BlueGems","Label")) or "--")
        if page=="Overview" then
                ui.summary.Text=action.Text.."\n\n"..banner.."  /  "..batch.."\n\n"..pityMeter.Text.."\n\n"..dishes[food.index].."   ·   "..food.state.Text.."\n\n"..rewards.status.Text.."\n\n"..codes.status.Text
        end
        if roll and isVisible(roll) then
            observePanel(hud, roll)
            local mode = textOf(at(roll, "AutoSummon")):gsub("%d+", "#")
            if roll ~= lastPanel or mode ~= scanMode then
                lastPanel, scanMode, scanAt = roll, mode, os.clock() + 0.3
            elseif scanAt and os.clock() >= scanAt then
                scanAt = nil
                safeScan(hud)
            end
        else
            lastPanel, scanAt, scanMode = nil, nil, nil
        end
        refresh(hud)
        task.wait(launch and 0.15 or 0.1)
    end
end)

