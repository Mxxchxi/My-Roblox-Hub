local function read(path) local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local function fixture(options)
    options=options or {}
    local signals,objects,tasks={},{},{}
    local function signal()
        local s={handlers={}};signals[#signals+1]=s
        function s:Connect(fn)
            local c={Connected=true,fn=fn};function c:Disconnect() self.Connected=false end
            self.handlers[#self.handlers+1]=c;return c
        end
        function s:Fire(...) for _,c in ipairs(self.handlers) do if c.Connected then c.fn(...) end end end
        return s
    end
    local function object(class,name)
        local props={ClassName=class,Name=name or class,Visible=true,Enabled=true,Active=true,Interactable=true,Text='',children={},signals={},attrs={}}
        local obj={}
        local methods={}
        function methods:IsA(kind)
            local button = class == 'TextButton' or class == 'ImageButton'
            return kind == props.ClassName or kind == 'GuiButton' and button
                or kind == 'GuiObject' and (button or class == 'Frame' or class == 'TextLabel' or class == 'TextBox')
                or kind == 'LayerCollector' and class == 'ScreenGui'
        end
        function methods:GetChildren() local r={};for _,c in ipairs(props.children) do r[#r+1]=c end;return r end
        function methods:GetDescendants() local r={};local function visit(n) for _,c in ipairs(n:GetChildren()) do r[#r+1]=c;visit(c) end end;visit(self);return r end
        function methods:FindFirstChild(n) for _,c in ipairs(props.children) do if c.Name==n then return c end end end
        function methods:WaitForChild(n) return self:FindFirstChild(n) end
        function methods:FindFirstChildOfClass(n) if props.failClassLookup then error('mock character lookup fault') end;for _,c in ipairs(props.children) do if c:IsA(n) then return c end end end
        function methods:GetAttributes() return props.attrs end
        function methods:GetAttribute(n) return props.attrs[n] end
        function methods:SetAttribute(n, value) props.attrs[n] = value end
        function methods:GetFullName() return props.Parent and props.Parent:GetFullName()..'.'..props.Name or props.Name end
        function methods:IsDescendantOf(n) local p=props.Parent;while p do if p==n then return true end;p=p.Parent end;return false end
        function methods:GetPropertyChangedSignal(n) props.signals[n]=props.signals[n] or signal();return props.signals[n] end
        function methods:CaptureFocus() end
        function methods:Destroy()
            if props.signals.Destroying then props.signals.Destroying:Fire() end
            for _,c in ipairs(self:GetChildren()) do c:Destroy() end
            self.Parent=nil;props.destroyed=true
            for _,s in pairs(props.signals) do for _,c in ipairs(s.handlers) do c:Disconnect() end end
        end
        setmetatable(obj,{__index=function(_,k)
            if methods[k] then return methods[k] end
            if k=='Focused' or k=='FocusLost' or k=='Activated' or k=='MouseButton1Click' or k=='InputBegan' or k=='InputChanged' or k=='InputEnded' or k=='Destroying' or k=='AncestryChanged' or k=='CharacterAdded' or k=='DescendantAdded' or k=='DescendantRemoving' or k=='PromptShown' then props.signals[k]=props.signals[k] or signal();return props.signals[k] end
            return props[k]
        end,__newindex=function(_,k,v)
            if k=='Text' and props.failWrite then error('mock UI write fault') end
            if k=='Scale' then assert(v>0,'UIScale must stay positive') end
            if k=='Parent' then
                if props.Parent then for i,c in ipairs(props.Parent.children) do if c==obj then table.remove(props.Parent.children,i);break end end end
                props.Parent=v;if v then v.children[#v.children+1]=obj end
                if props.signals.AncestryChanged then props.signals.AncestryChanged:Fire(obj,v) end
            else props[k]=v end
        end})
        objects[#objects+1]=obj;return obj
    end
    local pg=object('PlayerGui','PlayerGui');local player=object('Player','TestPlayer');pg.Parent=player
    player.Name='TestPlayer';player.UserId=42
    local backpack=object('Backpack','Backpack');backpack.Parent=player
    player.Character=object('Model','TestPlayer')
    local workspace=object('Workspace','Workspace')
    workspace.CurrentCamera=object('Camera','Camera');workspace.CurrentCamera.ViewportSize={X=options.width or 1920,Y=options.height or 1080}
    local ui=object('UserInputService');function ui:GetFocusedTextBox() return nil end
    local storage=object('ReplicatedStorage','ReplicatedStorage')
    local http={GenerateGUID=function() return 'test-nonce' end,JSONDecode=function() return options.malformed and {object=123} or {object={sha=string.rep('a',40)}} end}
    function http:JSONEncode(value) self.lastPayload=value;return 'mock json' end
    local services={Players={LocalPlayer=player},HttpService=http,UserInputService=ui,TweenService={},PathfindingService={},ProximityPromptService=object('ProximityPromptService'),ReplicatedStorage=storage}
    local game={PlaceId=options.placeId or 107778070777162,IsLoaded=function() return true end,GetService=function(_,n) return assert(services[n],n) end}
    function game:HttpGet(url)
        if url == 'https://raw.githubusercontent.com/Mxxchxi/My-Roblox-Hub/main/Loader.lua' then return loader end
        if url:find('api.github.com',1,true) then if options.apiError then error('lookup unavailable') end;return 'head' end
        if url:find('GameRegistry.lua',1,true) then return registry end
        if url:find('Games/AnimePixelLegends.lua',1,true) then return read('Games/AnimePixelLegends.lua') end
        if url:find('Games/StealAnEgg_Diagnostics.lua',1,true) then return options.badSource and 'local =' or source end
        error('unexpected download '..url)
    end
    local env=setmetatable({workspace=workspace,game=game,typeof=type,Instance={new=function(c) return object(c) end},
        task={spawn=function(fn,...) tasks[#tasks+1]={fn=fn,args={...}} end,delay=function(_,fn) tasks[#tasks+1]={fn=fn,args={}} end,defer=function(fn) tasks[#tasks+1]={fn=fn,args={}} end,wait=function() error('Background workers are not run by this startup test') end},
        Color3={fromRGB=function(...) return {...} end,new=function(...) return {...} end},ColorSequence={new=function(...) return {...} end},
        UDim={new=function(...) return {...} end},UDim2={fromOffset=function(x,y) return {X=x,Y=y} end,fromScale=function(x,y) return {X=x,Y=y} end,new=function() return {} end},
        Vector2={new=function(x,y) return {X=x,Y=y} end},Enum=setmetatable({},{__index=function(t,k) local v=setmetatable({},{__index=function(_,n) return k..'.'..n end});rawset(t,k,v);return v end}),
        print=function() end,warn=function() end},{__index=_G})
    env._G=env;env.getgenv=function() return env end;env.loadstring=function(s,n) return load(s,n,'t',env) end
    local f={env=env,pg=pg,ui=ui,tasks=tasks,objects=objects,player=player,http=http,services=services}
    function f:run(s)
        if s then
            -- V4 waits for each spawned HTTP request. Leave earlier game workers queued.
            local nextRequest, oldWait = #tasks + 1, env.task.wait
            env.task.wait = function()
                local request = assert(table.remove(tasks, nextRequest), 'No pending Loader request')
                request.fn(table.unpack(request.args))
            end
            assert(load(s,'@Loader.lua','t',env))()
            env.task.wait = oldWait
        else self.probe=assert(load(source..'\nreturn {snapshot=collectSnapshot,logReport=eggLogic.logReport,log=eggLogic.log,bootstrap=eggLogic.bootstrapField}', '@Games/StealAnEgg_Diagnostics.lua','t',env))() end
    end
    function f:button(text) for _,obj in ipairs(pg:GetDescendants()) do if obj.ClassName=='TextButton' and obj.Text==text then return obj end end;error('Button missing: '..text) end
    function f:liveConnections() local n=0;for _,s in ipairs(signals) do for _,c in ipairs(s.handlers) do if c.Connected then n=n+1 end end end;return n end
    function f:loaderStatus() local g=assert(pg:FindFirstChild('MyRobloxHub_LoaderStatus'));return g:FindFirstChildOfClass('TextLabel').Text end
    function f:tick()
        local start=assert(source:find('task.spawn(function()\n    while active do\n        task.wait(1)',1,true))
        local _,count=source:sub(1,start):gsub('\n','');local scheduler
        for _,job in ipairs(tasks) do if debug.getinfo(job.fn,'S').linedefined==count+1 then scheduler=job.fn end end
        assert(scheduler)
        local oldWait,oldSpawn=env.task.wait,env.task.spawn;local ticks=0
        env.task.spawn=function(fn,...) fn(...) end
        env.task.wait=function(seconds)
            if seconds==1 then ticks=ticks+1;if ticks>1 then error('end simulated tick') end end
        end
        local ok,err=pcall(scheduler)
        env.task.wait,env.task.spawn=oldWait,oldSpawn
        assert(not ok and tostring(err):find('end simulated tick',1,true),tostring(err))
    end
    function f:logBox()
        for _,obj in ipairs(objects) do if obj.Name=='LogText' then return obj end end;error('Log TextBox missing')
    end
    function f:logHint()
        for _,obj in ipairs(objects) do if obj.Name=='LogHint' then return obj.Text end end;error('Log hint missing')
    end
    function f:copyLog()
        local oldSpawn,oldWait,oldDefer=env.task.spawn,env.task.wait,env.task.defer
        env.task.spawn=function(fn,...) fn(...) end;env.task.defer=env.task.spawn;env.task.wait=function() end
        self:button('Copy log').Activated:Fire()
        env.task.spawn,env.task.wait,env.task.defer=oldSpawn,oldWait,oldDefer
    end
    function f:state()
        return {autoCollect=self.probe.snapshot(true)}
    end
    return f
end
local function summonFixture()
    local f = fixture({placeId = 127888232241302})
    local function make(kind, name, parent, text)
        local obj = f.env.Instance.new(kind)
        obj.Name, obj.Parent, obj.Text = name, parent, text or ''
        return obj
    end
    local buttons = {}
    local function button(parent, name, text, x, y)
        local obj = make('ImageButton', name, parent)
        obj.AbsolutePosition = {X = x - 40, Y = y - 10}
        obj.AbsoluteSize = {X = 80, Y = 20}
        obj.Interactable = true
        obj.caption = make('TextLabel', 'Label', obj, text)
        buttons[x] = obj
        return obj
    end
    local hud = make('Frame', 'HUD', make('ScreenGui', 'RollBrawl', f.pg))
    function f:welcomeDialog()
        self.dialog = make('Frame','Offline',hud)
        self.heading = make('TextLabel','Title',self.dialog,'WELCOME BACK!')
        self.away = make('TextLabel','Away',self.dialog,'YOUR TEAM KEPT FIGHTING FOR 0H 06M WHILE YOU WERE AWAY')
        self.collect = button(self.dialog,'Collect','COLLECT',960,700)
        self.extra = button(hud,'Quest','COLLECT',1400,700)
    end
    f.makeFood,f.foodButton=make,button
    f.summon = button(hud, 'Summon', 'SUMMON', 1750, 880)
    local currency = make('Frame', 'BlueGems', make('Frame', 'Gems', hud))
    f.balance = make('TextLabel', 'Label', currency, '3,102,164')
    f.roll = make('Frame', 'panel', make('Frame', 'Roll', hud))
    f.roll.Visible = false
    f.page = make('Frame', 'FeaturedPage', f.roll)
    f.standard = button(make('Frame', 'Frame', f.roll), 'tab_off', 'STANDARD', 500, 120)
    f.limited = make('Frame','LimitedPage',f.roll)
    f.limited.Visible = false
    f.limitedTab = button(f.standard.Parent,'LimitedTab',"LIMITED: THE QUEEN'S HOUNDS",300,120)
    f.limitedPull = {
        [1]=button(f.limited,'Pull1','x1 1,000',220,765),
        [10]=button(f.limited,'Pull10','x10 10,000',540,765),
        [50]=button(f.limited,'Pull50','x50 50,000',1060,765),
    }
    f.auto = button(f.roll, 'AutoSummon', 'AUTO SUMMON: OFF', 990, 845)
    f.single = button(f.page, 'Pull1', 'x1   100', 410, 765)
    f.large = button(f.page, 'Pull50', 'x50   5,000', 900, 765)
    f.pull = button(f.page, 'Pull10', 'x10   1,000', 680, 765)
    f.paid = button(f.page, 'PaidRoll', 'PAID x10  800', 1300, 765)
    f.stop = make('TextLabel', 'Label', hud, 'STOP AUTO SUMMON (1)')
    f.stop.Visible = false
    f.clicks, f.focused = {}, true
    local now = 0
    f.epoch = 1800000000
    f.env.os = {clock = function() return now end, time = function() return f.epoch + math.floor(now) end}
    function f:addClose() self.close = button(self.roll, 'Close', 'X', 1510, 112) end
    f.services.GuiService = {GetGuiInset = function() return {X = 0, Y = 58} end}
    function f.ui:IsMouseButtonPressed() return false end
    local function buttonAt(x, y)
        for center, obj in pairs(buttons) do
            if x == center and math.abs(y - obj.AbsolutePosition.Y - 10) < 10 then
                return obj
            end
        end
    end
    function f.pg:GetGuiObjectsAtPosition(x, y)
        local obj = buttonAt(x, y)
        if not obj then return {} end
        if f.blocked == obj then return {f.paid, obj} end
        return {obj.caption, obj}
    end
    f.env.isrbxactive = function() return f.focused end
    f.env.firesignal = function(event, input, count)
        local obj
        assert(event ~= f.pull.MouseButton1Click, 'unexpected legacy click')
        assert(input == nil and count == 1)
        for _, candidate in pairs(buttons) do
            if event == candidate.Activated then obj = candidate end
        end
        if f.failure then error("event unavailable") end
        table.insert(f.clicks, obj and obj.Name or 'miss')
        assert((f.focused or f.allowBackground) and obj and obj ~= f.blocked)
        if obj == f.collect and not f.slowCollect then f.dialog.Visible = false
        elseif obj == f.close then f.roll.Visible = false
        elseif obj == f.summon then f.roll.Visible = true
        elseif obj == f.standard then f.page.Visible, f.limited.Visible = true, false
        elseif obj == f.limitedTab then f.page.Visible, f.limited.Visible = false, true
        elseif obj.Parent == f.limited then f.selected = obj; if not f.lag and f.auto.caption.Text=='AUTO: PICK A SUMMON' then f.stop.Visible = true end
        elseif obj == f.auto and not f.lag then f.auto.caption.Text = 'AUTO: PICK A SUMMON'
        elseif (obj == f.pull or obj == f.single or obj == f.large) and not f.lag and f.auto.caption.Text == 'AUTO: PICK A SUMMON' then f.stop.Visible = true end
    end
    function f:boot(bootstrap)
        local first = #self.tasks + 1
        self:run(bootstrap or loader)
        assert(self:loaderStatus():find('Started Anime Pixel Legends', 1, true), self:loaderStatus())
        self.hub = self.pg:FindFirstChild('AnimePixelLegendsHub')
        self.message = self.hub:FindFirstChild('AutoSummon'):FindFirstChild('Status')
        self.env.task.wait = coroutine.yield
        for index = first, #self.tasks do
            local worker = self.tasks[index].fn
            if debug.getinfo(worker, 'S').source == '@Games/AnimePixelLegends.lua' then
                self.worker = coroutine.create(worker)
            end
        end
        assert(self.worker)
        if not self.hub or self.useDefaults then return end
        if not self.keepRush then self:button('AUTO RUSH   ON').Activated:Fire() end
        if not self.rewards or self.codesOnly then self:button('AUTO REWARDS   ON').Activated:Fire() end
        if not self.kitchen or self.freshKitchen then
            self:button('AUTO CRAFT   ON').Activated:Fire()
            self:button('AUTO EAT   ON').Activated:Fire()
        end
    end
    function f:advance(count)
        for _ = 1, count do
            local ok, wait = coroutine.resume(self.worker)
            assert(ok, wait)
            assert(not self.message.Text:find('Input failed', 1, true),self.message.Text)
            now = now + wait
        end
    end
    return f
end

local oneLineAuto = [[loadstring(game:HttpGet("https://raw.githubusercontent.com/Mxxchxi/My-Roblox-Hub/main/Loader.lua"))("auto")]]
local function preferencesFixture(files, user)
    local f = summonFixture()
    f.player.UserId = user or 42
    f.env.readfile = function(path) return assert(files[path], 'missing file') end
    f.env.writefile = function(path, value) files[path] = value end
    return f
end
local files={}
local f=preferencesFixture(files)
local ui=assert(load(read('Games/AnimePixelLegends.lua').."\nreturn ui","@Games/AnimePixelLegends.lua","t",f.env))()
local e=ui.event
e.tab.Activated:Fire()
assert(e.view.Visible and e.claim and e.quests)
e.questToggle.Activated:Fire()
e.questToggle.Activated:Fire()
assert(e.claim and e.quests)
local m,b=f.makeFood,f.foodButton
local screen=f.pg:FindFirstChild('RollBrawl')
local hud=screen:FindFirstChild('HUD')
local state=m('TextLabel','Label',m('Frame','panel',hud),'WAVE 100')
local g=ui.guild
ui.rush.on=false
g.tab.Activated:Fire()
assert(g.view.Visible and not e.view.Visible and g.boss and g.board and g.claim)
g.check.Activated:Fire()
local function label(root,t)return m("TextLabel","Label",root,t)end
local function frame(p)return m("Frame","Frame",p)end
local guild=frame(screen);guild.Name="GuildWindow"
label(guild,"GUILD")
b(hud,"Guild","GUILD",1200,200)
b(guild,"Boss","BOSS !",1201,200)
b(guild,"Quests","QUESTS !",1202,200)
b(guild,"Board","BOARD",1203,200)
b(guild,"Close","X",1204,200)
local quests=frame(guild);label(quests,"GUILD QUESTS AND MILESTONES")
for i,t in ipairs({"4 / 5","7,500 / 7,500","3 / 3"}) do
 local row=frame(quests);label(row,t);b(row,"Claim"..i,"+300",1210+i,200)
end
local board=frame(guild);label(board,"WEEKLY QUESTS");local free=label(board,"FREE SLOT")
b(board,"OneHour","SEND",1220,100)
b(board,"Day","SEND",1221,400)
b(board,"Recall","RECALL",1222,300)
local picker=frame(screen);label(picker,"PICK A PARTY")
b(picker,"Pick","AUTO-PICK BEST PARTY",1223,500)
local send=b(picker,"Send","SEND FOR 24 HOURS",1224,600)
local boss=frame(guild);label(boss,"THE DAILY GUILD BOSS");label(boss,"DAMAGE TODAY")
local tries=label(boss,"ATTEMPTS TODAY: 3 / 3")
local loot=b(boss,"Loot","CLAIM THE BOSS LOOT!",1230,300)
b(boss,"Fight","FIGHT!",1231,400)
b(boss,"Paid","RESET ATTEMPTS R$ 100",1232,400)
local result=frame(screen);label(result,"YOUR TEAM FELL");label(result,"DAMAGE DONE");b(result,"Back","BACK",1233,300)
guild.Visible=false;quests.Visible=false;board.Visible=false;picker.Visible=false;boss.Visible=false;send.Visible=false;result.Visible=false
local function step(t,expected)
 local n=#f.clicks
 ui.playTick(t)
 assert(#f.clicks==n+(expected and 1 or 0) and f.clicks[n+1]==expected,t..' '..table.concat(f.clicks,',')..' / '..g.status.Text)
end
g.queue(hud,1,false);assert(ui.request and ui.request.guild)
step(1,'Guild');guild.Visible=true;step(2,'Quests');quests.Visible=true;step(3,'Claim2');step(4,'Claim3');step(5)
step(6,'Board');quests.Visible=false;board.Visible=true;step(7,'Day')
picker.Visible=true;step(8,'Pick');send.Visible=true;step(9,'Send')
picker.Visible=false;free.Visible=false;step(10);step(11,'Boss')
board.Visible=false;boss.Visible=true;step(12,'Loot');loot.Visible=false;step(13,'Fight')
guild.Visible=false;state.Text="GUILD BOSS";step(14)
result.Visible=true;step(15,"Back");result.Visible=false;state.Text="WAVE 101";step(16)
step(18,'Guild');guild.Visible=true;tries.Text="ATTEMPTS TODAY: 2 / 3";step(19,'Fight')
guild.Visible=false;state.Text="GUILD BOSS";step(20);state.Text="WAVE 102";step(21);guild.Visible=true
tries.Text="ATTEMPTS TODAY: 0 / 3";step(23);step(25);step(26,"Close");guild.Visible=false;step(27)
assert(not ui.request and g.due==7227)
local f2=preferencesFixture(files)
local u2=assert(load(read('Games/AnimePixelLegends.lua').."\nreturn ui","@Games/AnimePixelLegends.lua","t",f2.env))()
assert(u2.guild.boss and u2.guild.claim and u2.guild.board)

-- Reproduce two requests that never leave Board, including misleading sibling UI.
local sidebar=frame(guild)
label(sidebar,"DAMAGE TODAY")
label(sidebar,"ATTEMPTS TODAY: 3 / 3")
b(sidebar,"SidebarFight","FIGHT!",1333,400)
label(board,"SENT");label(board,"NO NEW BOARD")
local function restart(t)
 guild.Visible=true;boss.Visible=false;board.Visible=true
 g.boss=true;g.claim=false;g.board=false;g.due=0
 g.queue(hud,t,false)
 step(t);step(t+1);step(t+2,"Boss")
end
for _,t in ipairs({100,8000}) do
 restart(t)
 assert(g.status.Text=="Boss tab requested #1")
 boss.Visible=true
 step(t+3);step(t+5,"Boss");step(t+9)
 assert(ui.request.phase=="close" and ui.request.tabFailure=="Tab switch unconfirmed • Boss")
 assert(not ui.request.bossStatus and ui.request.fights==0)
 step(t+10,"Close");guild.Visible=false;step(t+11);assert(g.due==t+11+7200)
end
-- Replay the reported Board -> Boss timeout, then a confirmed recovery.
restart(12000)
step(12005,"Quests");step(12006);step(12009)
assert(ui.request.tabFailure and ui.request.fights==0)
step(12010,"Close");guild.Visible=false;step(12011)
restart(14000)
step(14005,"Quests")
board.Visible=false;quests.Visible=true;step(14006,"Boss")
assert(g.status.Text=="Boss tab requested #2" and ui.request.claims==0)
quests.Visible=false;boss.Visible=true;tries.Text="ATTEMPTS TODAY: 0 / 3"
step(14007);step(14009);step(14010,"Close");guild.Visible=false;step(14011)
print("PASS Board stuck, bounded recovery via verified Quests, no extra fight")
restart(16000)
board.Visible=false;boss.Visible=true
guild:SetAttribute("ActiveTab","Board")
tries.Text="ATTEMPTS TODAY: 3 / 3"
step(16003)
assert(not ui.request.bossStatus)
guild:SetAttribute("ActiveTab","Boss")
local actual=boss:FindFirstChild("Fight")
actual.Visible=false
local paidGroup=frame(boss);paidGroup.Name="ResetAttempts"
b(paidGroup,"PaidChild","FIGHT!",1334,400)
step(16004)
assert(not ui.request.bossStatus)
actual.Visible=true
step(16005,"Fight")
assert(ui.request.fights==1 and ui.request.confirmed==0)
for _,click in ipairs(f.clicks) do assert(click~="Paid" and click~="SidebarFight" and click~="PaidChild") end
print("PASS Quests/Board/Boss, stale Board twice, active tab conflict, missing panel FIGHT, sidebar isolation, no reset")
