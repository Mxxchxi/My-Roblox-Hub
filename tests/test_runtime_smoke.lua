-- Full-file startup/control-flow tests with an isolated Roblox service model.
-- This does not render Roblox UI or validate live networking/game physics.
local function read(path) local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local source=read('Games/StealAnEgg_Diagnostics.lua')
local loader=read('Loader.lua')
local registry=read('GameRegistry.lua')
local tests=0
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
local function check(name,fn) fn();tests=tests+1;print('PASS '..name) end
check('full egg script constructs every tab and starts all automation OFF',function()
    local f=fixture();f:run();local gui=assert(f.pg:FindFirstChild('EggDiagnostics'))
    assert(gui.Enabled and gui.DisplayOrder==1000)
    for _,name in ipairs({'Automation','Settings','Log','Copy log','Select all','Clear log','Auto Hatch: OFF','Collect: OFF','Upgrade: OFF','Train: OFF','Priority: RARITY'}) do f:button(name) end
end)
check('UI stays positively scaled while camera viewport is not ready',function()
    local f=fixture({width=1,height=1});f:run()
    for _,obj in ipairs(f.objects) do if obj.ClassName=='UIScale' then assert(obj.Scale>0 and obj.Scale<=1) end end
end)
check('remaining tabs and priority work before a character humanoid is available',function()
    local f=fixture();f:run()
    for _,name in ipairs({'Settings','Log','Automation'}) do f:button(name).Activated:Fire() end
    f:button('Priority: RARITY').Activated:Fire();f:button('Priority: NEAREST')
end)
check('Alt hides and restores the window and leaves restore control accessible',function()
    local f=fixture();f:run();local frames={};for _,obj in ipairs(f.objects) do if obj.ClassName=='Frame' and obj.Parent==f.pg:FindFirstChild('EggDiagnostics') then frames[#frames+1]=obj end end
    local input={KeyCode=f.env.Enum.KeyCode.LeftAlt};f.ui.InputBegan:Fire(input,false);f.ui.InputEnded:Fire(input)
    assert(not frames[1].Visible and f:button('YUU HUB').Visible)
    f:button('YUU HUB').Activated:Fire();assert(frames[1].Visible)
end)
check('removed pages and placement diagnostic actions have no controls',function()
    local f=fixture();f:run()
    for _,name in ipairs({'Placement','Diagnostics','Auto Place: DISABLED','Mark empty slot','Clear slots',
        'Auto mark empty slots','Manual placement','Record placement: OFF','Scan / Refresh','Copy all','Copy short',
        'Save file','Select ALL','< Page','Page >'}) do assert(not pcall(function() f:button(name) end)) end
end)
check('rerunning egg UI cleans old connections and close stops all tracked listeners',function()
    local f=fixture();f:run();local first=f.pg:FindFirstChild('EggDiagnostics');local connections=f:liveConnections()
    f:run();assert(first.destroyed and first~=f.pg:FindFirstChild('EggDiagnostics') and f:liveConnections()==connections)
    f:button('X').Activated:Fire();assert(not f.pg:FindFirstChild('EggDiagnostics') and f:liveConnections()==0)
end)
check('universal Loader boots the full egg UI and verifies it',function()
    local f=fixture();f:run(loader);assert(f.pg:FindFirstChild('EggDiagnostics') and f:loaderStatus():find('Started ',1,true))
end)
check('malformed commit lookup falls back instead of killing UI startup',function()
    local f=fixture({malformed=true});f:run(loader);assert(f.pg:FindFirstChild('EggDiagnostics') and f:loaderStatus():find('Started ',1,true))
end)
check('unavailable commit lookup falls back to branch',function()
    local f=fixture({apiError=true});f:run(loader);assert(f.pg:FindFirstChild('EggDiagnostics') and f:loaderStatus():find('Started ',1,true))
end)
check('Loader surfaces compile errors with stack context',function()
    local f=fixture({badSource=true});f:run(loader);assert(f:loaderStatus():find('FAILED:',1,true) and f:loaderStatus():find('stack traceback',1,true))
end)
check('unsupported place never starts egg UI',function()
    local f=fixture({placeId=1});f:run(loader);assert(not f.pg:FindFirstChild('EggDiagnostics') and f:loaderStatus():find('Unsupported game',1,true))
end)

-- Replay the Standard menu and visible button events, including the post-toggle
-- "PICK A SUMMON" prompt. Drive the real Loader and its queued GUI worker.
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
            if math.abs(x - center) < 40 and math.abs(y - obj.AbsolutePosition.Y - 10) < 10 then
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
for _,stale in ipairs({false,true}) do
check('Stale APL build recovery, repeated stale='..tostring(stale),function()
    local f=summonFixture()
    f:boot()
    local old=f.hub
    old:SetAttribute('APLVersion','7.9.16')
    local call=f.env.game.HttpGet
    local attempts=0
    function f.env.game:HttpGet(url)
        if url:find('Games/AnimePixelLegends.lua',1,true) then
            attempts=attempts+1
            if stale or attempts==1 then return 'error("Stale script was executed")' end
            assert(url:find('0d74f90fe870aea23e7c6dda9d36723f983d7283',1,true))
        end
        return call(self,url)
    end
    f:run(loader)
    assert(attempts==2,f:loaderStatus())
    local current=f.pg:FindFirstChild('AnimePixelLegendsHub')
    if stale then
        assert(current==old and f:loaderStatus():find('Old APL file',1,true),f:loaderStatus())
    else
        assert(current~=old and current:GetAttribute('APLVersion')=='7.9.22',f:loaderStatus())
    end
end)
end
for _,late in ipairs({false,true}) do
check('Direct APL startup late player='..tostring(late),function()
    local f=summonFixture()
    if late then
        f.services.Players.LocalPlayer=nil
        f.env.task.wait=function() f.services.Players.LocalPlayer=f.player end
    end
    local fn=assert(f.env.loadstring(read('Games/AnimePixelLegends.lua'),'@Games/AnimePixelLegends.lua'))
    fn()
    local hub=assert(f.pg:FindFirstChild('AnimePixelLegendsHub'))
    assert(hub:GetAttribute('StartupReady'))
    assert(hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage'):FindFirstChild('StoryStage'))
end)
end
check('welcome collect gates startup and precedes the first Summon',function()
    local f = summonFixture()
    f:welcomeDialog()
    f:boot(oneLineAuto)
    f:advance(30)
    assert(table.concat(f.clicks, ',') == 'Collect,Summon,AutoSummon,Pull10', f.message.Text)
end)
check('late offline rewards work in menu-only mode without starting a purchase',function()
    local f = summonFixture()
    f:boot()
    f:advance(20)
    f:welcomeDialog()
    f.blocked = f.collect
    f:advance(10)
    assert(#f.clicks == 0)
    f.blocked, f.focused = nil,false
    f:advance(10)
    assert(#f.clicks == 0)
    f.focused = true
    f:advance(20)
    assert(table.concat(f.clicks, ',') == 'Collect')
end)
check('a slow welcome popup cannot be claimed twice on reload',function()
    local f = summonFixture()
    f:welcomeDialog()
    f.slowCollect = true
    f:boot(oneLineAuto)
    f:advance(25)
    f:boot(oneLineAuto)
    f:advance(120)
    assert(f.message.Text:find("Still open"), f.message.Text)
    assert(table.concat(f.clicks, ',') == 'Collect')
    f.dialog.Visible = false
    f:advance(25)
    assert(table.concat(f.clicks, ',') == 'Collect,Summon,AutoSummon,Pull10')
end)
check('ignore other Collect buttons, hidden dialogs and non-idle promotions',function()
    for _, variant in ipairs({'other','hidden','promotion','paid'}) do
        local f = summonFixture()
        f:welcomeDialog()
        if variant == 'other' then f.heading.Text = 'QUESTS' end
        if variant == 'hidden' then f.dialog.Visible = false end
        if variant == 'promotion' then f.away.Text = 'DAILY DEAL' end
        if variant == 'paid' then f.collect.caption.Text = 'COLLECT x2 99' end
        f:boot()
        f:advance(15)
        assert(#f.clicks == 0, variant)
    end
end)
local function preferencesFixture(files, user)
    local f = summonFixture()
    f.player.UserId = user or 42
    f.env.readfile = function(path) return assert(files[path], 'missing file') end
    f.env.writefile = function(path, value) files[path] = value end
    return f
end
check('Every launch enables rewards, craft and eat and selects Taiyaki',function()
    local files={}
    for i=1,2 do
        local f=preferencesFixture(files)
        f.useDefaults=true
        f:boot()
        local food=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('FoodPage')
        assert(food:FindFirstChild('Dish').Text=='TAIYAKI')
        f:button('AUTO REWARDS   ON').Activated:Fire()
        f:button('AUTO CRAFT   ON').Activated:Fire()
        f:button('AUTO EAT   ON').Activated:Fire()
        food:FindFirstChild('Next').Activated:Fire()
        assert(food:FindFirstChild('Dish').Text=='ONIGIRI' and next(files))
    end
end)
check('Discord filters player chat, other users and duplicate Secret announcements',function()
    local f=preferencesFixture({})
    f.player.Name='Test'
    f:boot()
    local previous=f.env.game.GetService
    local receive,count=nil,0
    f.env.game.GetService=function(self,name)
        if name=='TextChatService' then return {MessageReceived={Connect=function(_,fn) receive=fn; return {Disconnect=function() receive=nil end} end}} end
        if name=='HttpService' then return {JSONEncode=function(_,body) return body.content end} end
        return previous(self,name)
    end
    f.env.request=function(req) assert(req.Body:find('TEST | STAR')); count=count+1; return {StatusCode=204} end
    f.env.task.spawn=function(fn) fn() end
    local box=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('DiscordURL')
    box.Text='https://discord.com/api/webhooks/123/fake'
    box.FocusLost:Fire()
    f:button('SECRET ALERTS   OFF').Activated:Fire()
    receive({Text='[SECRET] TEST just got STAR',TextSource={}})
    receive({Text='[SECRET] OTHER just got STAR'})
    for i=1,2 do receive({Text='[SECRET] TEST just got STAR',MessageId='abc'}) end
    assert(count==1 and box.Text=='')
    f:button('SECRET ALERTS   ON').Activated:Fire()
    assert(not receive)
end)
local function rewardsFixture(files,available)
    local f=preferencesFixture(files)
    local make,btn=f.makeFood,f.foodButton
    local hud=f.roll.Parent.Parent
    local more=btn(hud,'Tab_more','MORE',120,700)
    local rewards=btn(hud,'RewardTile','REWARDS',250,280)
    local frame=make('Frame','RewardsFrame',hud)
    f.rewards=frame
    make('TextLabel','Header',frame,'REWARDS')
    local daily=btn(frame,'DailyTab','DAILY',310,160)
    local quests=btn(frame,'QuestTab','QUESTS',580,160)
    local achievements=btn(frame,'AchTab','ACHIEVEMENTS',820,160)
    local codes=btn(frame,'Codes','รหัส',1040,160)
    local view=make('Frame','CodeView',frame)
    view.Visible=false
    f.box=make('TextBox','Input',view,'')
    local redeem=btn(view,'Redeem','แลก',1111,720)
    f.entered={}
    f.lv=make('TextLabel','LevelNum',make('Frame','PlayerLevel',hud),'41')
    local close=btn(frame,'Close','X',1510,85)
    local first=make('Frame','Daily',frame)
    make('TextLabel','Streak',first,'LOGIN STREAK: DAY 2 OF 5')
    local group=make('Frame','Group',first)
    make('TextLabel','Join',group,'JOIN OUR GROUP +900 PAID GEMS')
    btn(group,'PaidGroup','CLAIM',1420,805)
    local login=btn(first,'ClaimDaily','CLAIM DAY 2!',1020,600)
    f.dailyClaim=login
    login.Visible=available
    if not available then make('TextLabel','Wait',first,'CLAIMED! NEXT REWARD IN 14H 36M') end
    local second=make('Frame','Quests',frame)
    make('TextLabel','Reset',second,'NEW MISSIONS IN 14H 36M')
    btn(second,'QuestOne','CLAIM!',1180,315)
    local qa=btn(second,'QuestAll','CLAIM ALL',1230,840)
    local third=make('Frame','Achievements',frame)
    make('TextLabel','Count',third,'ACHIEVEMENTS CLAIMED 12 / 55')
    local aa=btn(third,'AchAll','CLAIM ALL',1370,840)
    f.qa,f.aa=qa,aa
    second.Visible,third.Visible,rewards.Visible,frame.Visible=false,false,false,false
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==codes.Activated then
            view.Visible,first.Visible,second.Visible,third.Visible=true,false,false,false
        elseif ev==redeem.Activated then
            table.insert(f.entered,f.box.Text)
            f.box.Text=''
        elseif ev==more.Activated then rewards.Visible=true
        elseif ev==rewards.Activated then rewards.Visible=false;frame.Visible=true
        elseif ev==daily.Activated then first.Visible,second.Visible,third.Visible=true,false,false
        elseif ev==quests.Activated then first.Visible,second.Visible,third.Visible=false,true,false
        elseif ev==achievements.Activated then first.Visible,second.Visible,third.Visible=false,false,true
        elseif ev==close.Activated then frame.Visible=false end
    end
    return f
end
check('Thai Auto Codes skips locked levels, persists attempts, then submits only newly eligible codes',function()
    local files={}
    local f=rewardsFixture(files,false)
    f.codesOnly=true
    f:boot()
    f:button('REWARDS').Activated:Fire()
    f:button('AUTO CODES   OFF').Activated:Fire()
    f:advance(300)
    assert(table.concat(f.entered,',')=='CONTRACTQUEEN,50KCCU,100KCCU',table.concat(f.clicks,','))
    assert(table.concat(f.clicks,',')=='Tab_more,RewardTile,Codes,Redeem,Redeem,Redeem,Close')
    local g=rewardsFixture(files,false)
    g.codesOnly=true
    g:boot()
    g:advance(130)
    assert(g.hub:GetAttribute('Page')=='Rewards' and g.hub:FindFirstChild('AutoSummon'):FindFirstChild('RewardsPage').Visible)
    assert(#g.clicks==0 and g:button('AUTO CODES   ON'))
    g.lv.Text='55'
    g:advance(340)
    assert(table.concat(g.entered,',')=='150KCCU,200KCCU,310KCCU',table.concat(g.clicks,','))
end)
check('Codes and Rewards share one visit without repeating a code or touching group claim',function()
    local f=rewardsFixture({},false)
    f.lv.Text='120'
    f:boot()
    f:button('REWARDS').Activated:Fire()
    f:button('AUTO CODES   OFF').Activated:Fire()
    assert(f:button('AUTO REWARDS   ON'))
    f:advance(500)
    assert(#f.entered==6 and not f.rewards.Visible,table.concat(f.clicks,','))
    assert(table.concat(f.clicks,',')=='Tab_more,RewardTile,QuestTab,QuestAll,AchTab,AchAll,Codes'..string.rep(',Redeem',6)..',Close')
end)
check('Codes leaves user input untouched',function()
    local f=rewardsFixture({},false)
    f.box.Text='MANUAL'
    f.codesOnly=true
    f:boot()
    f:button('REWARDS').Activated:Fire()
    f:button('AUTO CODES   OFF').Activated:Fire()
    f:advance(120)
    assert(#f.entered==0 and f.box.Text=='MANUAL' and not f.rewards.Visible)
end)
check('Daily selects only the numbered login claim for each day, ignoring the group below',function()
    for day=1,5 do
        local f=rewardsFixture({},true)
        local first=f.dailyClaim.Parent
        first:FindFirstChild('Streak').Text='LOGIN STREAK: DAY '..day..' OF 5 - MISS A DAY AND IT STARTS OVER'
        f.dailyClaim.caption.Text='CLAIM DAY '..day..'!'
        f.dailyClaim.Name='Upper'
        first:FindFirstChild('Group'):FindFirstChild('PaidGroup').Name='ClaimDaily'
        f:boot()
        f:button('REWARDS').Activated:Fire()
        assert(f:button('AUTO REWARDS   ON'))
        f:advance(230)
        assert(table.concat(f.clicks,',')=='Tab_more,RewardTile,Upper,QuestTab,QuestAll,AchTab,AchAll,Close',table.concat(f.clicks,','))
    end
end)
check('Daily never falls back to generic Claim when upper button is wrong, blocked or disabled',function()
    for _,mode in ipairs({'wrong','covered','disabled','generic','claimed'}) do
        local f=rewardsFixture({},true)
        if mode=='wrong' then f.dailyClaim.caption.Text='CLAIM DAY 3!' end
        if mode=='covered' then f.blocked=f.dailyClaim end
        if mode=='disabled' then f.dailyClaim.Interactable=false end
        if mode=='generic' then f.dailyClaim.caption.Text='CLAIM' end
        if mode=='claimed' then f.makeFood('TextLabel','Wait',f.dailyClaim.Parent,'CLAIMED! NEXT REWARD IN 14H') end
        f:boot()
        f:button('REWARDS').Activated:Fire()
        assert(f:button('AUTO REWARDS   ON'))
        f:advance(240)
        assert(table.concat(f.clicks,',')=='Tab_more,RewardTile,QuestTab,QuestAll,AchTab,AchAll,Close',mode)
    end
end)
check('Rewards visits all pages hourly, excluding group and codes, and restores after restart',function()
    local files={}
    local f=rewardsFixture(files,false)
    f:boot()
    f:button('REWARDS').Activated:Fire()
    assert(f:button('AUTO REWARDS   ON'))
    f:button('-').Activated:Fire()
    f:advance(230)
    local expected='Tab_more,RewardTile,QuestTab,QuestAll,AchTab,AchAll,Close'
    assert(table.concat(f.clicks,',')==expected,table.concat(f.clicks,','))
    assert(not f.rewards.Visible)
    local g=rewardsFixture(files,true)
    g.epoch=g.epoch+3500
    g:boot()
    g:advance(80)
    assert(#g.clicks==0 and g:button('AUTO REWARDS   ON'))
    g.epoch=g.epoch+180
    g:advance(230)
    assert(table.concat(g.clicks,',')=='Tab_more,RewardTile,ClaimDaily,QuestTab,QuestAll,AchTab,AchAll,Close',table.concat(g.clicks,','))
end)
check('Rewards skips disabled claims, releases Summon, and OFF persists',function()
    local files={}
    local f=rewardsFixture(files,false)
    f.qa.Interactable=false
    f.aa.Visible=false
    f:boot(oneLineAuto)
    f:button('REWARDS').Activated:Fire()
    assert(f:button('AUTO REWARDS   ON'))
    f:advance(170)
    assert(table.concat(f.clicks,',')=='Tab_more,RewardTile,QuestTab,AchTab,Close,Summon,AutoSummon,Pull10',table.concat(f.clicks,','))
    f:button('AUTO REWARDS   ON').Activated:Fire()
    local g=rewardsFixture(files,true)
    g.epoch=g.epoch+3900
    g:boot()
    g:advance(140)
    assert(table.concat(g.clicks):find('Tab_more'))
end)
check('Rewards restarts from Daily after one hour even when previous tab stayed selected',function()
    local f=rewardsFixture({},false)
    f:boot()
    f:button('REWARDS').Activated:Fire()
    assert(f:button('AUTO REWARDS   ON'))
    f:advance(220)
    assert(#f.clicks==7)
    f.epoch=f.epoch+3600
    f:advance(225)
    assert(table.concat(f.clicks,',',8)=='Tab_more,RewardTile,DailyTab,QuestTab,QuestAll,AchTab,AchAll,Close',table.concat(f.clicks,','))
end)
check('Rewards never substitutes group claim when no daily reward is available',function()
    local f=rewardsFixture({},false)
    f.rewards:FindFirstChild('Daily'):FindFirstChild('Wait').Visible=false
    f:boot()
    f:button('REWARDS').Activated:Fire()
    assert(f:button('AUTO REWARDS   ON'))
    f:advance(220)
    assert(not table.concat(f.clicks,','):find('PaidGroup') and #f.clicks==7)
end)
check('Battle defaults recover after a reset and leave correct settings alone',function()
    local f=preferencesFixture({})
    local hud=f.roll.Parent.Parent
    local speed=f.foodButton(hud,'Speed','1x',800,100)
    local mode=f.foodButton(hud,'AutoMode','MANUAL',980,100)
    local original=f.env.firesignal
    f.env.firesignal=function(ev,...)
        original(ev,...)
        if ev==speed.Activated then speed.caption.Text='2x' end
        if ev==mode.Activated then mode.caption.Text='AUTO' end
    end
    f:boot()
    f:advance(60)
    assert(table.concat(f.clicks,',')=='Speed,Speed,AutoMode',table.concat(f.clicks,','))
    mode.caption.Text='MANUAL'
    f:advance(60)
    assert(table.concat(f.clicks,',')=='Speed,Speed,AutoMode,AutoMode')
end)
check('Speed reaches 3x, handles resets and never cycles an active 3x',function()
    local f=preferencesFixture({})
    local speed=f.foodButton(f.roll.Parent.Parent,'Speed','×3',800,100)
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==speed.Activated then speed.caption.Text=speed.caption.Text=='X1' and '2×' or '3x' end
    end
    f:boot()
    f:advance(60)
    assert(#f.clicks==0)
    speed.caption.Text='X1'
    f:advance(120)
    assert(speed.caption.Text=='3x' and #f.clicks==2)
end)
check('Speed wraps to 1x only once and recovers 2x after a reset',function()
    local f=preferencesFixture({})
    local speed=f.foodButton(f.roll.Parent.Parent,'Speed','2x',800,100)
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==speed.Activated then speed.caption.Text=speed.caption.Text=='2x' and '1x' or '2x' end
    end
    f:boot()
    f:advance(120)
    assert(speed.caption.Text=='2x' and #f.clicks==2)
    speed.caption.Text='1x'
    f:advance(120)
    assert(speed.caption.Text=='2x' and #f.clicks==3)
end)
local function kitchenFixture(files)
    local f=preferencesFixture(files or {})
    local make,button=f.makeFood,f.foodButton
    local hud=f.roll.Parent.Parent
    local root=make('Frame','KitchenPanel',hud)
    f.kitchen=root
    f.freshKitchen=not files or not next(files)
    make('TextLabel','Title',root,'KITCHEN')
    f.buff=make('TextLabel','Buff',root,'NO FOOD ON')
    local recipes=button(root,'Recipes','RECIPES',80,85)
    local bag=button(root,'Bag','FOOD BAG',170,85)
    local cards=make('Frame','Cards',root)
    local card=button(cards,'Fish','TAIYAKI',260,85)
    local stock=make('TextLabel','Count',card,'IN BAG: 0')
    local details=make('Frame','Info',root)
    f.foodTitle=make('TextLabel','Name',details,'ONIGIRI')
    make('TextLabel','Needed',details,'NEEDED')
    make('TextLabel','Owned',details,'OWNED')
    local quantity=make('Frame','Quantity',details)
    make('TextLabel','Plus',quantity,'+')
    local max=button(quantity,'Max','MAX',1150,85)
    f.max,f.stock,f.cookQty=max,stock,1
    f.n=make('TextLabel','Value',quantity,'1')
    local cook=button(details,'Cook','COOK',350,85)
    f.cookBtn=cook
    local inventory=make('Frame','Inventory',root)
    inventory.Visible=false
    local row=make('Frame','Row',inventory)
    make('TextLabel','Name',row,'TAIYAKI')
    f.qty=make('TextLabel','Amount',row,'x0 IN BAG')
    local eat=button(row,'EatFish','EAT',440,85)
    f.eatButton=eat
    local other=make('Frame','Other',inventory)
    make('TextLabel','Name',other,'ONIGIRI')
    make('TextLabel','Amount',other,'x4 IN BAG')
    button(other,'EatOther','EAT',610,85)
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==card.Activated then f.foodTitle.Text='TAIYAKI'
        elseif ev==max.Activated then f.n.Text=tostring(f.cookQty)
        elseif ev==cook.Activated and not f.delayCook then
            local amount=tonumber(stock.Text:match('%d+'))+tonumber(f.n.Text)
            stock.Text='IN BAG: '..amount; f.qty.Text='x'..amount..' IN BAG'
        elseif ev==bag.Activated then cards.Visible,details.Visible,inventory.Visible=false,false,true
        elseif ev==recipes.Activated then cards.Visible,details.Visible,inventory.Visible=true,true,false
        elseif ev==eat.Activated and not f.delayEat then
            local left=tonumber(f.qty.Text:match('x(%d+)'))-1
            f.hours=(f.hours or 0)+1
            f.qty.Text='การกิน 59:53 - x'..left..' ในกระเป๋า'
            f.buff.Text='การกิน: TAIYAKI '..(f.hours-1)..':59:53'
        elseif f.closeFood and ev==f.closeFood.Activated then root.Visible=false end
    end
    f.bagTab=bag
    return f
end
check('Food opens Heroes then Upgrade then Kitchen',function()
    local f=kitchenFixture()
    local hud=f.kitchen.Parent
    local heroes=f.foodButton(hud,'Heroes','HEROES',745,90)
    local upgrade=f.foodButton(hud,'Upgrade','UPGRADE',845,90)
    local open=f.foodButton(hud,'Kitchen','KITCHEN',945,90)
    f.kitchen.Visible,upgrade.Visible,open.Visible=false,false,false
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==heroes.Activated then upgrade.Visible=true
        elseif ev==upgrade.Activated then open.Visible=true
        elseif ev==open.Activated then f.kitchen.Visible=true end
    end
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:advance(125)
    assert(table.concat(f.clicks,',')=='Heroes,Upgrade,Kitchen,Fish,Max,Cook',table.concat(f.clicks,','))
end)
check('both food switches retain navigation when Heroes disappears and Upgrade loads late',function()
    for _,variant in ipairs({'label','sibling','named','thai','generic'}) do
        local f=kitchenFixture()
        local hud=f.kitchen.Parent
        local heroes=f.foodButton(hud,'Tab_heroes','HEROES',745,90)
        local panel=f.makeFood('Frame','HeroesPanel',hud.Parent)
        local tab=f.makeFood('Frame','Tabs',panel)
        local upgrade=f.foodButton(tab,variant=='named' and 'Tab_upgrades' or 'tab_off','UPGRADE',845,90)
        if variant=='generic' then tab.Name='Frame'; upgrade.Name='Button' end
        if variant=='sibling' then upgrade.caption.Parent=tab; upgrade.caption.Active=false; upgrade.caption.BackgroundTransparency=1 end
        if variant=='named' then upgrade.caption.Text='' end
        if variant=='thai' then upgrade.caption.Text='อัปเกรด' end
        local open=f.foodButton(panel,'Kitchen','KITCHEN',945,90)
        f.kitchen.Visible,panel.Visible,open.Visible=false,false,false
        local orig=f.env.firesignal
        f.env.firesignal=function(ev,...)
            orig(ev,...)
            if ev==heroes.Activated then heroes.Visible=false
            elseif ev==upgrade.Activated then open.Visible=true; tab.Visible=false
            elseif ev==open.Activated then f.kitchen.Visible=true; panel.Visible=false end
        end
        f:boot()
        f:button('FOOD').Activated:Fire()
        f:button('AUTO CRAFT   OFF').Activated:Fire()
        f:advance(3)
        f:button('AUTO EAT   OFF').Activated:Fire()
        f:advance(50)
        assert(#f.clicks==1)
        panel.Visible=true
        f:advance(120)
        assert(table.concat(f.clicks,',')=='Tab_heroes,'..upgrade.Name..',Kitchen,Fish,Max,Cook,Bag,EatFish',variant..' '..table.concat(f.clicks,','))
    end
end)
check('Food never toggles Heroes closed while waiting for an unblocked navigation tab',function()
    local f=kitchenFixture()
    local hud=f.kitchen.Parent
    f.kitchen.Visible=false
    f.foodButton(hud,'Tab_heroes','HEROES',745,90)
    local panel=f.makeFood('Frame','Heroes',hud)
    local tab=f.foodButton(panel,'UpgradeTab','UPGRADE',845,90)
    local card=f.makeFood('Frame','HeroCard',panel)
    f.foodButton(card,'Upgrade','UPGRADE',945,90)
    panel.Visible=false
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:advance(55)
    panel.Visible=true
    f.blocked=tab
    f:advance(35)
    assert(table.concat(f.clicks,',')=='Tab_heroes')
    f.blocked=nil
    f:advance(70)
    assert(table.concat(f.clicks,',')=='Tab_heroes,UpgradeTab')
end)
check('Thai Heroes uses Gear-Upgrade-Index row, never the yellow Upgrade next to Delete',function()
    for _,covered in ipairs({true,false}) do
        local f=kitchenFixture()
        local hud=f.kitchen.Parent
        local hero=f.foodButton(hud,'Tab_heroes','ฮีโร่',90,350)
        local pane=f.makeFood('Frame','Heroes',hud)
        f.foodButton(pane,'Blue','ทีม',430,155)
        f.foodButton(pane,'Blue','เกียร์',700,155)
        local tab=f.foodButton(pane,'Blue','อัพเกรด',970,155)
        f.foodButton(pane,'Blue','ดัชนี',1240,155)
        f.foodButton(pane,'Remove','ลบ',1300,550)
        f.foodButton(pane,'Upgrade','อัพเกรด',1500,550)
        local popup=f.makeFood('Frame','UpgradePanel',hud)
        local tile=f.makeFood('Frame','Card',popup)
        local open=f.foodButton(tile,'Hit','ห้องครัว',1260,530)
        open.caption.Parent=tile
        open.caption.Active=false
        open.caption.BackgroundTransparency=1
        f.makeFood('TextLabel','Title',popup,'อัพเกรด')
        f.makeFood('TextLabel','Title',popup,'การตื่นรู้')
        f.makeFood('TextLabel','Title',popup,'ตราสัญลักษณ์')
        f.kitchen.Visible,pane.Visible,popup.Visible=false,false,false
        local orig=f.env.firesignal
        f.env.firesignal=function(ev,...)
            orig(ev,...)
            if ev==hero.Activated then pane.Visible=true
            elseif ev==tab.Activated then popup.Visible=true; pane.Visible=false
            elseif ev==open.Activated then f.kitchen.Visible=true; popup.Visible=false end
        end
        f:boot()
        f:button('FOOD').Activated:Fire()
        f:button('AUTO CRAFT   OFF').Activated:Fire()
        f:button('AUTO EAT   OFF').Activated:Fire()
        if covered then
            f.blocked=tab
            f:advance(40)
            assert(table.concat(f.clicks,',')=='Tab_heroes',table.concat(f.clicks,','))
            f.blocked=nil
        end
        f:advance(130)
        assert(table.concat(f.clicks,',')=='Tab_heroes,Blue,Hit,Fish,Max,Cook,Bag,EatFish',table.concat(f.clicks,','))
    end
end)
check('Food cooldown can shorten a running timer and survives reload',function()
    local files={}
    local f=kitchenFixture(files)
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:advance(120)
    local box=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('FoodPage'):FindFirstChild('FoodMinutes')
    assert(box.Text=='60')
    f.epoch=f.epoch+100
    box.Text='5'
    box.FocusLost:Fire()
    local g=kitchenFixture(files)
    g:boot()
    assert(g.hub:FindFirstChild('AutoSummon'):FindFirstChild('FoodPage'):FindFirstChild('FoodMinutes').Text=='5')
    g.epoch=g.epoch+290
    g:advance(20)
    assert(#g.clicks==0)
    g.epoch=g.epoch+20
    g:advance(100)
    assert(table.concat(g.clicks):find('Cook'))
end)
check('Food stock cap skips full bags and limits partial batches after reload',function()
    local files={}
    local f=kitchenFixture(files)
    f:boot()
    f:button('FOOD').Activated:Fire()
    local box=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('FoodPage'):FindFirstChild('StockLimit')
    box.Text='200'
    box.FocusLost:Fire()
    f.stock.Text='IN BAG: 200'
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:advance(80)
    assert(not table.concat(f.clicks):find('Cook'))
    local g=kitchenFixture(files)
    g.stock.Text='IN BAG: 190'
    g.n.Text='1'
    local plus=g.foodButton(g.n.Parent,'Increase','+',980,85)
    local original=g.env.firesignal
    g.env.firesignal=function(ev,...)
        original(ev,...)
        if ev==plus.Activated then g.n.Text=tostring(tonumber(g.n.Text)+1) end
        if ev==g.cookBtn.Activated then assert(g.n.Text=='10') end
    end
    g:boot()
    g.epoch=g.epoch+3700
    g:advance(100)
    assert(table.concat(g.clicks):find('Fish'..string.rep('Increase',9)..'Cook'),table.concat(g.clicks))
end)
check('Kitchen selects MAX then eats only selected food and persists both flags',function()
    local files={}
    local f=kitchenFixture(files)
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(120)
    assert(table.concat(f.clicks,',')=='Fish,Max,Cook,Bag,EatFish',table.concat(f.clicks,','))
    local g=kitchenFixture(files)
    g:boot()
    assert(g.hub:GetAttribute('Page')=='Food' and g:button('AUTO CRAFT   ON') and g:button('AUTO EAT   ON'))
end)
check('Kitchen avoids duplicate MAX cook when the response is delayed',function()
    for _,mode in ipairs({'max','delay'}) do
        local f=kitchenFixture()
        f.delayCook=true
        if mode=='max' then f.n.Text='25' end
        f:boot()
        f:button('FOOD').Activated:Fire()
        f:button('AUTO CRAFT   OFF').Activated:Fire()
        f:advance(250)
        assert(table.concat(f.clicks,',')=='Fish,Max,Cook',table.concat(f.clicks,','))
    end
end)
check('Food can limit eating to two servings',function()
    local f=kitchenFixture()
    f:boot()
    f.env.firesignal(f.bagTab.Activated,nil,1)
    f.qty.Text='x8 IN BAG'
    f:button('FOOD').Activated:Fire()
    f:button('EAT PER CYCLE   x5').Activated:Fire()
    f:button('EAT PER CYCLE   x1').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(120)
    assert(f.hours==2)
end)
check('Eat continues after the bag disables the button between servings',function()
    local f=kitchenFixture()
    f:boot()
    f.env.firesignal(f.bagTab.Activated,nil,1)
    f.qty.Text='x8 IN BAG'
    f:button('FOOD').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(6)
    assert(f.hours==1)
    f.eatButton.Interactable=false
    f:advance(36)
    f.eatButton.Interactable=true
    f:advance(140)
    assert(f.hours==5,tostring(f.hours))
end)
check('Food Bag x25 never eats over existing buff',function()
    for _,active in ipairs({true,false}) do
        local f=kitchenFixture()
        f:boot()
        f.env.firesignal(f.bagTab.Activated,nil,1)
        f.qty.Text='x25 IN BAG'
        if active then f.buff.Text='DANGO 10:42' end
        f:button('FOOD').Activated:Fire()
        f:button('AUTO EAT   OFF').Activated:Fire()
        f:advance(145)
        assert(table.concat(f.clicks,',')==(active and 'Bag' or 'Bag'..string.rep(',EatFish',5)))
    end
end)
check('Thai Taiyaki MAX replenishes stock, stacks five hours, closes and restores hourly deadline',function()
    local files={}
    local f=kitchenFixture(files)
    f.closeFood=f.foodButton(f.kitchen,'Close','X',1540,80)
    f.stock.Text='ในกระเป๋า: 2'
    f.cookQty=25
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(320)
    assert(table.concat(f.clicks,',')=='Fish,Max,Cook,Bag'..string.rep(',EatFish',5)..',Close',table.concat(f.clicks,','))
    assert(f.qty.Text:find('x22') and not f.kitchen.Visible)
    local g=kitchenFixture(files)
    g.epoch=g.epoch+3500
    g:boot()
    g:advance(40)
    assert(#g.clicks==0)
    g.epoch=g.epoch+150
    g.hours=4
    g.buff.Text='การกิน: TAIYAKI 3:59:53'
    g.cookQty=10
    g:advance(250)
    assert(table.concat(g.clicks,',')=='Fish,Max,Cook,Bag,EatFish',table.concat(g.clicks,','))
end)
check('hourly kitchen uses existing food without ingredients and never retries unconfirmed eat',function()
    local f=kitchenFixture()
    f.cookBtn.Interactable=false
    f.stock.Text='IN BAG: 4'
    f.qty.Text='การกิน 59:53 - x4 ในกระเป๋า'
    f.buff.Text='การกิน: TAIYAKI 59:53'
    f.delayEat=true
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(400)
    assert(table.concat(f.clicks,',')=='Fish,Bag,EatFish',table.concat(f.clicks,','))
end)
check('ingredient shortage closes Kitchen once and stays on cooldown after restart',function()
    for _,mode in ipairs({'noMax','noCook','zero','blank','blocked','disabled','warning','ignored'}) do
        local files={}
        local f=kitchenFixture(files)
        f.closeFood=f.foodButton(f.kitchen,'Close','X',1540,80)
        if mode=='noMax' then f.max.Visible=false end
        if mode=='noCook' then f.cookBtn.Visible=false end
        if mode=='zero' then f.cookQty=0 end
        if mode=='blank' then f.cookQty='--' end
        if mode=='blocked' then f.blocked=f.max end
        if mode=='disabled' then f.cookBtn.Interactable=false end
        if mode=='warning' then f.cookBtn.caption.Text='วัตถุดิบไม่พอ' end
        if mode=='ignored' then f.delayCook=true end
        f:boot()
        f:button('FOOD').Activated:Fire()
        f:button('AUTO CRAFT   OFF').Activated:Fire()
        f:button('AUTO EAT   OFF').Activated:Fire()
        f:advance(310)
        local clicks=table.concat(f.clicks,',')
        assert(not f.kitchen.Visible and clicks:match('Close$'),mode..' '..clicks)
        assert(not clicks:find('EatFish') and (mode=='ignored' or not clicks:find('Cook')),mode)
        local g=kitchenFixture(files)
        g.epoch=g.epoch+3500
        g:boot()
        g:advance(30)
        assert(#g.clicks==0,mode)
    end
end)
check('missing Cook uses leftover stock and closes Kitchen',function()
    local f=kitchenFixture()
    f.closeFood=f.foodButton(f.kitchen,'Close','X',1540,80)
    f.cookBtn.Visible=false
    f.stock.Text='ในกระเป๋า: 2'
    f.qty.Text='x2 ในกระเป๋า'
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:advance(250)
    assert(table.concat(f.clicks,',')=='Fish,Bag,EatFish,EatFish,Close',table.concat(f.clicks,','))
end)
check('hourly Kitchen runs in background before saved Summon then yields back',function()
    local files={}
    local f=kitchenFixture(files)
    f:boot()
    f:button('FOOD').Activated:Fire()
    f:button('AUTO CRAFT   OFF').Activated:Fire()
    f:button('AUTO EAT   OFF').Activated:Fire()
    f:button('SUMMON').Activated:Fire()
    f:button('START AUTO x10').Activated:Fire()
    local g=kitchenFixture(files)
    g.closeFood=g.foodButton(g.kitchen,'Close','X',1540,80)
    g.focused,g.allowBackground=false,true
    g:boot()
    g:advance(160)
    assert(table.concat(g.clicks,',')=='Fish,Max,Cook,Bag,EatFish,Close,Summon,AutoSummon,Pull10',table.concat(g.clicks,','))
end)
check('4950 migrates once and compact bar sits top left',function()
    local files = {['AnimePixelLegends_42_settings_v1.txt']='v1 Standard 50 2 Summon 1 0 4500 1'}
    local f = preferencesFixture(files)
    f:boot()
    local bar = f.hub:FindFirstChild('Restore')
    assert(bar.Visible and bar.Position.X==4 and bar.Position.Y==4 and bar.Size.X==190)
    assert(f.hub:GetAttribute('PityTarget')==4950 and f.hub:GetAttribute('PitySwitch'))
end)
check('low gems closes once, saves an hour and resumes only after expiry',function()
    local files = {}
    local f = preferencesFixture(files)
    f:addClose()
    f.balance.Text='999'
    f:boot(oneLineAuto)
    f:advance(40)
    assert(table.concat(f.clicks, ',')=='Summon,Close' and not f.roll.Visible, f.message.Text)
    local g = preferencesFixture(files)
    g.epoch = g.epoch + 3500
    g:boot()
    g:advance(30)
    assert(#g.clicks==0 and g.message.Text:find('Low gems'))
    g.epoch = g.epoch + 110
    g:advance(30)
    assert(table.concat(g.clicks, ',')=='Summon,AutoSummon,Pull10', g.message.Text)
end)
check('native depleted gems enters cooldown and cancel persists',function()
    local files = {}
    local f=preferencesFixture(files)
    f:addClose()
    f:boot(oneLineAuto)
    f:advance(30)
    f.stop.Visible, f.auto.caption.Text, f.balance.Text=false,'AUTO SUMMON: OFF','0'
    f:advance(25)
    assert(not f.roll.Visible and f.message.Text:find('Low gems'),f.message.Text)
    f:button('CANCEL COOLDOWN').Activated:Fire()
    local g=preferencesFixture(files)
    g.epoch=g.epoch+3700
    g:boot(oneLineAuto)
    g:advance(30)
    assert(#g.clicks==0)
end)
check('Start Auto persists across fresh clients and waits for Collect',function()
    local files = {}
    local f = preferencesFixture(files)
    f:boot()
    f:button('x1').Activated:Fire()
    f:button('START AUTO x1').Activated:Fire()
    f:button('PLAY').Activated:Fire()
    f:button('-').Activated:Fire()
    local g = preferencesFixture(files)
    g:welcomeDialog()
    g:boot()
    g:advance(30)
    assert(g.hub:GetAttribute('Page') == 'Play' and g.hub:GetAttribute('Minimized'))
    assert(table.concat(g.clicks, ',') == 'Collect,Summon,AutoSummon,Pull1',g.message.Text)
    local other = preferencesFixture(files,43)
    other:boot()
    other:advance(30)
    assert(#other.clicks == 0)
end)
check('cancelling or stopping clears the saved start on fresh clients',function()
    for _, button in ipairs({'CANCEL START','STOP REPEAT'}) do
        local files = {}
        local f = preferencesFixture(files)
        f:boot()
        f:button('START AUTO x10').Activated:Fire()
        if button == 'STOP REPEAT' then
            f.lag, f.roll.Visible, f.auto.caption.Text = true, true, 'AUTO: PICK A SUMMON'
            f:advance(25)
        end
        f:button(button).Activated:Fire()
        local g = preferencesFixture(files)
        g:boot(oneLineAuto)
        g:advance(30)
        assert(#g.clicks == 0)
    end
end)
check('native stop overrides auto bootstrap on next join',function()
    local files = {}
    local f = preferencesFixture(files)
    f:boot(oneLineAuto)
    f:advance(30)
    f.stop.Visible, f.auto.caption.Text = false, 'AUTO SUMMON: OFF'
    f:advance(20)
    local g = preferencesFixture(files)
    g:boot(oneLineAuto)
    g:advance(30)
    assert(#g.clicks == 0)
end)
check('APL file preferences restore across clients without storing auto actions',function()
    local files = {}
    local f = preferencesFixture(files)
    f:boot()
    f:button('LIMITED').Activated:Fire()
    f:button('x50').Activated:Fire()
    f:button('LOG').Activated:Fire()
    f.hub:FindFirstChild('AutoSummon'):FindFirstChild('Style').Activated:Fire()
    f:button('PLAY').Activated:Fire()
    f:button('-').Activated:Fire()
    local g = preferencesFixture(files)
    g:boot()
    g:advance(10)
    assert(g.hub:GetAttribute('Page') == 'Play' and g.hub:GetAttribute('Minimized'))
    assert(g.hub:GetAttribute('Style') == 2 and #g.clicks == 0)
    g:button('APL  +').Activated:Fire()
    g:button('SUMMON').Activated:Fire()
    assert(not g.hub:FindFirstChild('AutoSummon'):FindFirstChild('Log').Visible)
    local h = preferencesFixture(files)
    h:boot(oneLineAuto)
    h:advance(25)
    assert(h.selected == h.limitedPull[50])
    local other = preferencesFixture(files, 43)
    other:boot()
    assert(other.hub:GetAttribute('Banner') == 'Standard' and other.hub:GetAttribute('Quantity') == 10)
end)
check('explicit options replace saved preferences while an ordinary reload stays idle',function()
    local files = {['AnimePixelLegends_42_settings_v1.txt']='v1 Limited 50 3 Play 1 0'}
    local f = preferencesFixture(files)
    f:boot((oneLineAuto:gsub('%("auto"%)','("auto",1,"standard")')))
    f:advance(22)
    assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull1')
    local g = preferencesFixture(files)
    g:boot()
    g:advance(22)
    assert(#g.clicks == 0 and g.hub:GetAttribute('Quantity') == 1 and g.hub:GetAttribute('Banner') == 'Standard')
end)
check('malformed and stale preferences never override newer session selections',function()
    local files = {['AnimePixelLegends_42_settings_v1.txt']='v1 Limited 500 9 Play 1 0'}
    local f = preferencesFixture(files)
    f:boot()
    assert(f.hub:GetAttribute('Quantity') == 10 and f.hub:GetAttribute('Style') == 1)
    f.env.writefile = function() return true end
    f:button('x1').Activated:Fire()
    f:button('LIMITED').Activated:Fire()
    f:boot()
    assert(f.hub:GetAttribute('Quantity') == 1 and f.hub:GetAttribute('Banner') == 'Limited')
    local copied
    f.env.setclipboard = function(v) copied = v end
    f:button('LOG').Activated:Fire()
    f:button('COPY').Activated:Fire()
    assert(copied:find('SESSION ONLY',1,true))
end)
check('Limited supports all sizes and never falls through to Standard on reload',function()
    for _, n in ipairs({1,10,50}) do
        local f = summonFixture()
        f:boot((oneLineAuto:gsub('%("auto"%)','("auto",' .. n .. ',"limited")')))
        f:advance(25)
        assert(f.selected == f.limitedPull[n])
        assert(table.concat(f.clicks, ',') == 'Summon,LimitedTab,AutoSummon,Pull' .. n)
        f:boot(oneLineAuto)
        f:advance(20)
        assert(f.hub:GetAttribute('Banner') == 'Limited' and #f.clicks == 4)
    end
end)
check('Thai UI, Limited balance and locked banner while in progress',function()
    local f = summonFixture()
    f.roll.Visible, f.page.Visible, f.limited.Visible = true,false,true
    f.auto.caption.Text = 'อัตโนมัติ: เลือกการอัญเชิญ'
    f.balance.Text = '16,003'
    f:boot()
    f:button('LIMITED').Activated:Fire()
    f:button('x50').Activated:Fire()
    assert(#f.clicks == 0)
    f:button('START AUTO x50').Activated:Fire()
    f:advance(18)
    assert(#f.clicks == 0 and f.message.Text:find('Low gems'))
    f:button('STANDARD').Activated:Fire()
    f.epoch = f.epoch + 3600
    f.balance.Text = '50,000'
    f:advance(18)
    assert(f.selected == f.limitedPull[50] and #f.clicks == 1)
end)
check('Standard switches from Limited using Thai tab and unavailable Limited stays idle',function()
    local f = summonFixture()
    f.roll.Visible, f.page.Visible, f.limited.Visible = true,false,true
    f.standard.caption.Text = 'มาตรฐาน'
    f:boot(oneLineAuto)
    f:advance(20)
    assert(not f.selected and table.concat(f.clicks, ',') == 'tab_off,AutoSummon,Pull10')
    f = summonFixture()
    f.limitedTab.Visible, f.roll.Visible = false,true
    f:boot()
    f:button('LIMITED').Activated:Fire()
    f:button('START AUTO x10').Activated:Fire()
    f:advance(30)
    assert(#f.clicks == 0)
end)
check('explicit auto quantity selects exactly the matching standard button',function()
    for _, n in ipairs({1,10,50}) do
        local f = summonFixture()
        local code = oneLineAuto:gsub('%("auto"%)','("auto",' .. n .. ')')
        f:boot(code)
        f:advance(20)
        assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull' .. n)
        f:boot(oneLineAuto)
        f:advance(20)
        assert(f.hub:GetAttribute('Quantity') == n and #f.clicks == 3)
    end
end)
check('quantity selection is idle until Start and is locked during launch',function()
    for _, n in ipairs({1,10,50}) do
        local f = summonFixture()
        f:boot()
        f:button('x' .. n).Activated:Fire()
        f:advance(6)
        assert(#f.clicks == 0)
        f:button('START AUTO x' .. n).Activated:Fire()
        f:button('x50').Activated:Fire()
        f:advance(20)
        assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull' .. n)
    end
end)
check('wrong size, paid label and insufficient blue gems cannot substitute a pull',function()
    local f = summonFixture()
    f.roll.Visible = true
    f:boot()
    f:button('x1').Activated:Fire()
    f.single.caption.Text = 'x10   1,000'
    f:button('START AUTO x1').Activated:Fire()
    f:advance(15)
    f.single.caption.Text = 'PAID x1   100'
    f:advance(15)
    f.single.caption.Text, f.balance.Text = 'x1   100', '99'
    f:advance(15)
    assert(#f.clicks == 0)
end)
check('one-line auto chooses main despite a stale test ref, without changing shared settings',function()
    for _, offlineLookup in ipairs({false, true}) do
        local f = summonFixture()
        f.env.MyRobloxHubRef = 'feature/anime-pixel-legends'
        f.env.MyRobloxHubAutoSummon = false
        local requested, fetch = {}, f.env.game.HttpGet
        function f.env.game:HttpGet(url)
            table.insert(requested, url)
            if offlineLookup and url:find('api.github.com', 1, true) then error('offline lookup') end
            return fetch(self, url)
        end
        f:boot(oneLineAuto)
        f:advance(15)
        assert(requested[2]:find('/git/ref/heads/main?', 1, true))
        local ref = offlineLookup and 'main' or string.rep('a', 40)
        assert(requested[3]:find('/' .. ref .. '/GameRegistry.lua?', 1, true))
        assert(requested[4]:find('/' .. ref .. '/Games/AnimePixelLegends.lua?', 1, true))
        assert(f.hub:GetAttribute('SummonStep') == 'active')
        assert(f.env.MyRobloxHubRef == 'feature/anime-pixel-legends')
        assert(f.env.MyRobloxHubAutoSummon == false)
        f:boot(oneLineAuto)
        f:advance(12)
        assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull10')
    end
end)
check('one-line auto keeps the original entry point for games without auto startup',function()
    local f = fixture()
    local compile = f.env.loadstring
    local calledWith
    f.env.loadstring = function(code, name)
        local fn, err = compile(code, name)
        if name ~= '@Games/StealAnEgg_Diagnostics.lua' then return fn, err end
        return function(...)
            calledWith = select('#', ...)
            return fn(...)
        end
    end
    f:run(oneLineAuto)
    assert(calledWith == 0 and f.pg:FindFirstChild('EggDiagnostics'))
    f:button('Collect: OFF')
end)
check('Summon opener handles a renamed caption, a wrapped button and a moved HUD control',function()
    for _, variant in ipairs({'caption', 'wrapper', 'moved'}) do
        local f = summonFixture()
        local hud = f.summon.Parent
        f.summon.caption.Name = 'Title'
        f.summon.caption.Text = '<b>SUMMON</b>'
        f.summon.caption.ContentText = 'Summon'
        if variant == 'wrapper' then
            local frame = f.env.Instance.new('Frame')
            frame.Name, frame.Parent = 'Summon', hud
            f.summon.Name, f.summon.Parent = 'HitArea', frame
        elseif variant == 'moved' then
            f.summon.Name = 'OpenMenu'
        end
        f:boot(oneLineAuto)
        f:advance(18)
        assert(table.concat(f.clicks, ',') == f.summon.Name .. ',AutoSummon,Pull10', variant)
    end
end)
check('opener search excludes paid controls and ambiguous menu captions',function()
    local f = summonFixture()
    f.summon.Name = 'OpenMenu'
    local other = f.env.Instance.new('TextButton')
    other.Text, other.Parent = 'SUMMON', f.summon.Parent
    f:boot(oneLineAuto)
    f:advance(8)
    assert(#f.clicks == 0 and f.message.Text:find('Multiple'))
    f.summon.Visible = false
    other.Name = 'PaidRoll'
    f:advance(8)
    assert(#f.clicks == 0 and f.message.Text:find('No Summon'))
end)
check('styles and session log do not trigger summons',function()
    local f = summonFixture()
    f:boot()
    f:advance(8)
    local main = f.hub:FindFirstChild('AutoSummon')
    assert(not main:FindFirstChild('Tools'))
    for i=1,5 do
        assert(f.hub:GetAttribute('Style') == i)
        main:FindFirstChild('Style').Activated:Fire()
    end
    f:button('LOG').Activated:Fire()
    local panel = main:FindFirstChild('Log')
    assert(panel.Visible and table.concat({panel:FindFirstChild('Entry1').Text,panel:FindFirstChild('Entry2').Text,panel:FindFirstChild('Entry3').Text,panel:FindFirstChild('Entry4').Text,panel:FindFirstChild('Entry5').Text}):find('V7.9.22 ready'))
    f:button('CLEAR').Activated:Fire()
    assert(panel:FindFirstChild('Entry1').Text == 'No events yet')
    f:button('CLOSE').Activated:Fire()
    assert(#f.clicks == 0)
    f:button('START AUTO x10').Activated:Fire()
    f:advance(14)
    assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull10')
end)
check('read-only scan finds nested x10 labels and blocked buttons, excludes paid',function()
    local f = summonFixture()
    f.roll.Visible, f.blocked = true, f.pull
    f.pull.Name = 'Choice'
    local face = f.env.Instance.new('Frame')
    face.Name, face.Parent = 'Face', f.pull
    f.pull.caption.Parent = face
    local copied
    f.env.setclipboard = function(v) copied = v end
    f:boot()
    f:advance(25)
    f:button('LOG').Activated:Fire()
    f:button('COPY').Activated:Fire()
    assert(copied:find('FeaturedPage.Choice',1,true) and copied:find('blocked by PaidRoll',1,true), copied)
    assert(not copied:find('PAID X10',1,true) and not copied:find('FeaturedPage.PaidRoll',1,true))
    local _, scans = copied:gsub('x10 candidates','')
    assert(scans == 1)
    f.blocked = nil
    f:button('CLEAR').Activated:Fire()
    f:button('SCAN').Activated:Fire()
    f:button('COPY').Activated:Fire()
    assert(copied:find('clear | 680,765 | X10 1,000',1,true) and #f.clicks == 0, copied)
end)
check('log pages, clipboard and style reload preserve an active session',function()
    local f = summonFixture()
    local copied
    f.env.setclipboard = function(text) copied = text end
    f:boot(oneLineAuto)
    f:advance(30)
    f:button('LOG').Activated:Fire()
    local main = f.hub:FindFirstChild('AutoSummon')
    local row = main:FindFirstChild('Log'):FindFirstChild('Entry1')
    assert(row.Text:find('confirmed by game'))
    f:button('OLDER').Activated:Fire()
    assert(not row.Text:find('confirmed by game'))
    f:button('NEWER').Activated:Fire()
    assert(row.Text:find('confirmed by game'))
    f:button('COPY').Activated:Fire()
    local _, attempts = copied:gsub('Pull10 Activated attempted', '')
    assert(attempts == 1, copied)
    assert(copied:find('V7.9.22 ready') and copied:find('confirmed by game'))
    main:FindFirstChild('Style').Activated:Fire()
    f:boot(oneLineAuto)
    f:advance(20)
    assert(f.hub:GetAttribute('Style') == 2 and #f.clicks == 3)
end)
check('opt-in arms native auto before x10 and never repeats a purchase on reload',function()
    local f = summonFixture()
    f.env.MyRobloxHubAutoSummon = true
    f:boot()
    f:advance(22)
    assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull10')
    assert(f.hub:GetAttribute('SummonStep') == 'active')
    local oldWorker = f.worker
    f.stop.Visible = false
    f:boot()
    assert(coroutine.resume(oldWorker) and coroutine.status(oldWorker) == 'dead')
    f:advance(10)
    assert(#f.clicks == 3)
end)
check('auto waits for focus, Standard tab, valid quote, sufficient blue gems and clear hit test',function()
    local f = summonFixture()
    f.env.MyRobloxHubAutoSummon = true
    f.roll.Visible, f.page.Visible, f.focused = true, false, false
    f:boot()
    f:advance(6)
    assert(#f.clicks == 0)
    f.focused = true
    f.pull.caption.Text = 'PAID x10  800'
    f:advance(10)
    assert(table.concat(f.clicks, ',') == 'tab_off')
    f.pull.caption.Text, f.balance.Text = 'x10   15,000', '14,999'
    f:advance(90)
    assert(#f.clicks == 1)
    f.epoch = f.epoch + 3600
    f.balance.Text, f.blocked = '15,000', f.pull
    f:advance(10)
    assert(table.concat(f.clicks, ',') == 'tab_off,AutoSummon')
    f.blocked = nil
    f:advance(6)
    assert(table.concat(f.clicks, ',') == 'tab_off,AutoSummon,Pull10')
end)
check('slow auto toggle and late x10 responses cannot cause a duplicate click',function()
    local f = summonFixture()
    f.env.MyRobloxHubAutoSummon, f.roll.Visible, f.lag = true, true, true
    f:boot()
    f:advance(12)
    assert(table.concat(f.clicks, ',') == 'AutoSummon')
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    f:advance(10)
    f:boot()
    f:advance(100)
    assert(table.concat(f.clicks, ',') == 'AutoSummon,Pull10')
    assert(f.message.Text:find('unconfirmed',1,true))
end)
check('unchanged gems and an ignored x10 never trigger an automatic retry',function()
    local f = summonFixture()
    f.roll.Visible, f.lag = true, true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    f:boot(oneLineAuto)
    f:advance(4)
    assert(#f.clicks == 0)
    f:advance(140)
    assert(f.message.Text:find('Gems unchanged') and table.concat(f.clicks) == 'Pull10')
end)
check('a deduction without an Auto indicator is not treated as running',function()
    local f = summonFixture()
    f.roll.Visible, f.lag = true, true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    f:boot(oneLineAuto)
    f:advance(10)
    f.balance.Text = '3,101,394'
    f:advance(110)
    assert(f.message.Text:find('decreased') and #f.clicks == 1)
    assert(f.hub:GetAttribute('SummonStep') == 'pull')
end)
local function pityFixture(value, n, target, files)
    local f = preferencesFixture(files or {})
    f.roll.Visible = true
    local function make(parent, name, kind)
        local node = f.env.Instance.new(kind or 'Frame')
        node.Name, node.Parent = name, parent
        return node
    end
    f.pity = make(make(make(f.page,'Pity'),'bar'),'Label','TextLabel')
    f.pity.Text = value
    f.limitedPity = make(make(make(f.limited,'Pity'),'bar'),'Label','TextLabel')
    f.limitedPity.Text = value
    local send = f.env.firesignal
    f.env.firesignal=function(event,...)
        send(event,...)
        if event==f.limitedTab.Activated then f.limitedPity.Text=f.pity.Text
        elseif event==f.standard.Activated then f.pity.Text=f.limitedPity.Text end
    end
    f:boot()
    local main = f.hub:FindFirstChild('AutoSummon')
    f:button('x' .. n).Activated:Fire()
    local box = main:FindFirstChild('PityTarget')
    box.Text = target
    box.FocusLost:Fire()
    main:FindFirstChild('PitySwitch').Activated:Fire()
    f:button('START AUTO x' .. n).Activated:Fire()
    return f
end
check('early Secret closes once and resumes after the grid disappears',function()
    local f=summonFixture()
    f.roll.Visible=true
    local make=f.makeFood
    local meter=make('TextLabel','Label',make('Frame','bar',make('Frame','Pity',f.page)),'110 / 5000')
    f:boot()
    f:button('x1').Activated:Fire()
    f:button('START AUTO x1').Activated:Fire()
    f:advance(10)
    assert(table.concat(f.clicks)== 'Pull1')
    local results=f.foodButton(f.roll.Parent.Parent,'Results','TAP TO CLOSE',1500,100)
    make('TextLabel','PullName',make('Frame','Pull_1',make('Frame','PullGrid',results)),'Secret')
    meter.Text='111 / 5000'
    f:advance(110)
    assert(table.concat(f.clicks,',')=='Pull1,Results',table.concat(f.clicks,','))
    results.Visible=false

    f:advance(26)
    assert(table.concat(f.clicks,',')=='Pull1,Results,Pull1',f.message.Text)
end)
check('single banner guarantee dismisses complete results once and resumes after reset',function()
    local f=summonFixture()
    f.roll.Visible=true
    local make=f.makeFood
    local meter=make('TextLabel','Label',make('Frame','bar',make('Frame','Pity',f.page)),'4999 / 5000')
    f:boot()
    f:button('x1').Activated:Fire()
    f:button('START AUTO x1').Activated:Fire()
    f:advance(10)
    assert(table.concat(f.clicks)== 'Pull1')
    local results=f.foodButton(f.roll.Parent.Parent,'Results','TAP TO CLOSE',1500,100)
    make('TextLabel','PullName',make('Frame','Pull_1',make('Frame','PullGrid',results)),'Mythic')
    f:advance(110)
    assert(table.concat(f.clicks,',')=='Pull1,Results',table.concat(f.clicks,','))
    results.Visible=false
    meter.Text='0 / 5000'
    f:advance(26)
    assert(table.concat(f.clicks,',')=='Pull1,Results,Pull1',f.message.Text)
end)
check('unchanged guarantee meter never retries from a gem decrease alone',function()
    local f=pityFixture('4950 / 5000',50,'4950')
    f:advance(18)
    f.balance.Text='3,052,164'
    f:advance(120)
    assert(table.concat(f.clicks,',')=='LimitedTab,Pull50')
    f:button('STOP REPEAT').Activated:Fire()
    f.limitedPity.Text='0 / 5000'
    f:advance(25)
    assert(#f.clicks==2)
end)
check('two complete guarantee cycles reset Limited to Standard without animation',function()
    local f=pityFixture('4900 / 5000',50,'4950')
    f:advance(10)
    for cycle=1,2 do
        f.pity.Text='4950 / 5000'
        f:advance(30)
        assert(f.hub:GetAttribute('Banner')=='Limited' and f.selected==f.limitedPull[50],f.message.Text)
        if cycle==1 then
            f.limitedPity.Text='5,000 / 5,000'
            f:advance(100)
            assert(#f.clicks==3)
        end
        f.limitedPity.Text='0 / 5,000'
        f:advance(30)
        assert(f.hub:GetAttribute('Banner')=='Standard' and f.clicks[#f.clicks]=='Pull50',f.message.Text)
        if cycle==1 then
            for n=50,4900,50 do
                f.pity.Text=tostring(n)..' / 5000'
                f:advance(22)
            end
        end
    end
    assert(#f.clicks==107,#f.clicks)
end)
check('rollover inside a batch and early mythic with gem change return to source',function()
    for _,start in ipairs({4997,4960}) do
        local f=pityFixture(start..' / 5000',10,'4950')
        f:advance(18)
        if start==4960 then f.balance.Text='3,092,164' end
        f.limitedPity.Text='7 / 5000'
        f:advance(30)
        assert(table.concat(f.clicks,',')=='LimitedTab,Pull10,tab_off,Pull10',f.message.Text)
    end
end)
check('4950 changes to Limited at the configured cutoff',function()
    local f=pityFixture('4,940 / 5,000',10,'4950')
    f:advance(12)
    assert(table.concat(f.clicks)== 'Pull10')
    f.pity.Text='4950 / 5000'
    f:advance(50)
    assert(f.selected==f.limitedPull[10])
end)
check('Standard 4490 to 4500 then Limited x10 without repeating Standard',function()
    local f = pityFixture('4,490 / 5,000',10,'4500')
    f:advance(9)
    assert(table.concat(f.clicks) == 'Pull10')
    f.pity.Text = '4,500 / 5,000'
    f:advance(45)
    assert(table.concat(f.clicks, ',') == 'Pull10,LimitedTab,Pull10')
    assert(f.selected == f.limitedPull[10] and f.hub:GetAttribute('Banner') == 'Limited')
end)
check('Pity trims x50 to x10 then x1 and restores x50 on destination',function()
    local files = {}
    local f = pityFixture('4489 / 5000',50,'4,500',files)
    f:advance(12)
    assert(table.concat(f.clicks) == 'Pull10')
    f.pity.Text = '4499 / 5000'
    f:advance(22)
    assert(table.concat(f.clicks, ',') == 'Pull10,Pull1')
    f.pity.Text = '4500 / 5000'
    f:advance(50)
    assert(f.selected == f.limitedPull[50])
    local g = preferencesFixture(files)
    g:boot()
    assert(g.hub:GetAttribute('Banner') == 'Standard' and g.hub:GetAttribute('Quantity') == 50)
    assert(g.hub:GetAttribute('PitySwitch') and g.hub:GetAttribute('PityTarget') == 4500)
end)
check('Pity routes on entry, respects balance, waits on missing banner or unreadable counter',function()
    for _, reason in ipairs({'missing','insufficient','unreadable','ready'}) do
        local f = pityFixture(reason == 'unreadable' and '--' or '4,964 / 5,000',10,'4200')
        if reason == 'missing' then f.limitedTab.Visible = false end
        if reason == 'insufficient' then f.balance.Text = '9,999' end
        f:advance(50)
        if reason == 'ready' then
            assert(f.selected == f.limitedPull[10])
        else
            assert(not table.concat(f.clicks):find('Pull'), reason)
        end
    end
end)
local function repeatFixture(n)
    local f = summonFixture()
    f.roll.Visible, f.lag = true, true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    local function child(parent, kind, name)
        local obj = f.env.Instance.new(kind)
        obj.Name, obj.Parent = name, parent
        return obj
    end
    f.pity = child(child(child(f.page,'Frame','Pity'),'Frame','bar'),'TextLabel','Label')
    f.pity.Text, f.balance.Text = '1,180 / 5,000', '37,948'
    f:boot((oneLineAuto:gsub('%("auto"%)','("auto",' .. n .. ')')))
    f:advance(8)
    assert(table.concat(f.clicks) == 'Pull' .. n)
    return f, child
end
for _,variant in ipairs({'card','flat','blocked','thai','backdrop','compact','noTitle'}) do
check('Story from Play 6-1 to 2-5 '..variant,function()
    local f=summonFixture()
    local hud=f.roll.Parent.Parent
    local tab=f.foodButton(hud,'Tab_play','PLAY',120,700)
    local menu=f.makeFood('Frame','PlayMenu',hud)
    local card=variant=='flat' and menu or f.makeFood('Frame','StoryCard',menu)
    f.makeFood('TextLabel','Other',menu,'BOSS RUSH')
    f.makeFood('TextLabel','Heading',card,variant=='thai' and 'ดำเนินเรื่องต่อ' or 'CONTINUE STORY')
    f.makeFood('TextLabel','Progress',card,'6-1  HARBOR LANDING')
    local go=f.foodButton(card,'StoryGo',variant=='thai' and 'ดำเนินการต่อ' or 'CONTINUE',1450,350)
    f.foodButton(menu,'Return','RETURN TO BATTLE',1110,180)
    local panel=f.makeFood(variant=='backdrop' and 'ImageButton' or 'Frame','Story',hud)
    f.makeFood('TextLabel','Title',panel,variant=='noTitle' and '' or 'STORY MODE')
    f.foodButton(panel,'World1','WORLD 1',400,180)
    local c=f.foodButton(panel,'Chapter2','CHAPTER 2',1250,170)
    local tile=f.foodButton(panel,'Stage25','2-5',650,610)
    local label=f.makeFood('TextLabel','Selection',panel,'6-1  HARBOR LANDING')
    local start=f.foodButton(panel,'Replay','REPLAY',1500,800)
    menu.Visible=false;panel.Visible=false;tile.Visible=false
    if variant=='blocked' then f.blocked=go end
    local orig=f.env.firesignal
    f.env.firesignal=function(event,...)
        orig(event,...)
        if event==tab.Activated then menu.Visible=true end
        if event==go.Activated then
            menu.Visible=false;panel.Visible=true
            if variant=='compact' then f.hub:FindFirstChild('AutoSummon'):FindFirstChild('Minimize').Activated:Fire() end
        end
        if event==c.Activated then tile.Visible=true end
        if event==tile.Activated then label.Text='2-5  BOSS' end
        if event==start.Activated then panel.Visible=false end
    end
    f:boot()
    f:button('PLAY').Activated:Fire()
    local play=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage')
    play:FindFirstChild('StoryStage').Text='2-5'
    play:FindFirstChild('Mode1').Activated:Fire()
    f:advance(165)
    local expect=variant=='blocked' and 'Tab_play' or 'Tab_play,StoryGo,World1,Chapter2,Stage25,Replay'
    assert(table.concat(f.clicks,',')==expect,variant..' '..table.concat(f.clicks,',')..' '..play:FindFirstChild('PlayStatus').Text)
end)
end
for _,case in ipairs({'normal','locked','invalid','mismatch','world2'}) do
check('Story selection '..case,function()
    local files={}
    local f=preferencesFixture(files)
    local hud=f.roll.Parent.Parent
    local panel=f.makeFood('Frame','Story',hud)
    f.makeFood('TextLabel','Title',panel,'STORY MODE')
    local w=f.foodButton(panel,'World1','WORLD 1',400,180)
    local w2=f.foodButton(panel,'World2','WORLD 2',525,260)
    local c=f.foodButton(panel,'Chapter5','CHAPTER 5',1250,170)
    local tile=f.foodButton(panel,'Stage52','5-2',650,610)
    tile.Visible=false
    tile.Interactable=case~='locked'
    local label=f.makeFood('TextLabel','Selection',panel,'4-2  WRONG')
    local start=f.foodButton(panel,'Replay','REPLAY',1500,800)
    local orig=f.env.firesignal
    f.env.firesignal=function(event,...)
        orig(event,...)
        if event==c.Activated then tile.Visible=true end
        if event==tile.Activated and case~='mismatch' then label.Text='5-2  THE BELL TOWER' end
        if event==start.Activated then panel.Visible=false end
    end
    f:boot()
    f:button('PLAY').Activated:Fire()
    local play=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage')
    if case=='world2' then play:FindFirstChild('StoryWorld').Activated:Fire() end
    local box=play:FindFirstChild('StoryStage')
    box.Text=case=='invalid' and '5-8' or '5-2'
    box.FocusLost:Fire()
    play:FindFirstChild('Mode1').Activated:Fire()
    f:advance(165)
    local expect=({normal='World1,Chapter5,Stage52,Replay',world2='World2,Chapter5,Stage52,Replay',invalid='',locked='World1,Chapter5',mismatch='World1,Chapter5,Stage52'})[case]
    assert(table.concat(f.clicks,',')==expect,case..' '..table.concat(f.clicks,',')..' '..play:FindFirstChild('PlayStatus').Text)
    if case=='world2' then
        local g=preferencesFixture(files)
        g:boot()
        local view=g.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage')
        assert(view:FindFirstChild('StoryWorld').Text=='World 2' and view:FindFirstChild('StoryStage').Text=='5-2')
    end
end)
end
check('Play separates two identical Thai boss actions and sends once',function()
    local f=summonFixture()
    local hud=f.roll.Parent.Parent
    local tab=f.foodButton(hud,'Tab_play','เล่น',120,700)
    local panel=f.makeFood('Frame','PlayMenu',hud)
    local function tile(title,name,x)
        local card=f.makeFood('Frame',name..'Card',panel)
        f.makeFood('TextLabel','Title',card,title)
        return f.foodButton(card,name,'ดูบอส',x,400)
    end
    tile('การโจมตี','RaidTile',500)
    tile('การเร่งธาตุ','ElementTile',900)
    panel.Visible=false
    local orig=f.env.firesignal
    f.env.firesignal=function(event,...)
        orig(event,...)
        if event==tab.Activated then panel.Visible=true end
    end
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('Element Rush').Activated:Fire()
    f:advance(90)
    assert(table.concat(f.clicks,',')=='Tab_play,ElementTile',table.concat(f.clicks,',')..f.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage'):FindFirstChild('PlayStatus').Text)
end)
check('Play shortcuts use matching cards and respect disabled controls',function()
    local cases={
        {'Story','ดำเนินเรื่องต่อ','ดำเนินการต่อ'},
        {'Infinity','อินฟินิตี้','เล่นแบบไม่มีที่สิ้นสุด'},
        {'VIEW BOSSES','RAIDS','VIEW BOSSES'},
        {'Boss Rush','BOSS RUSH','START A RUSH'},
        {'World Boss','บอสโลก','ต่อสู้'},
        {'DPS Dummy','หุ่นจำลอง DPS','ทดสอบ'},
        {'Back to Battle','ACTIVE','กลับสู่การต่อสู้'},
        {'World Boss','WORLD BOSS','FIGHT',true},
    }
    for _,case in ipairs(cases) do
        local f=summonFixture()
        local hud=f.roll.Parent.Parent
        local panel=f.makeFood('Frame','PlayMenu',hud)
        f.makeFood('TextLabel','Other',panel,'ELEMENT RUSH')
        f.makeFood('TextLabel','StoryHeader',panel,'STORY')
        local card=f.makeFood('Frame','Card',panel)
        f.makeFood('TextLabel','Title',card,case[2])
        local target=f.foodButton(card,'Target',case[3],900,400)
        target.Interactable=not case[4]
        f:boot()
        f:button('PLAY').Activated:Fire()
        f:button(case[1]).Activated:Fire()
        f:advance(90)
        assert(table.concat(f.clicks)==(case[4] and '' or 'Target'),case[1])
    end
end)
check('Raid selects a Thai boss, confirms auto, starts solo once and restores settings',function()
    local files={}
    local f=preferencesFixture(files)
    local hud=f.roll.Parent.Parent
    local root=f.makeFood('Frame','RaidWindow',hud)
    f.makeFood('TextLabel','Difficulty',root,'ความยาก')
    local name=f.makeFood('TextLabel','Boss',root,'โกเลมแห่งการล้อม')
    local pick=f.foodButton(root,'Twin','ปีศาจฝาแฝด',800,180)
    local auto=f.foodButton(root,'Repeat','การโจมตีอัตโนมัติ: ปิด',900,920)
    local play=f.foodButton(root,'Solo','เล่นเดี่ยว',450,790)
    f.foodButton(root,'Party','สร้างปาร์ตี้',1000,790)
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==pick.Activated then name.Text='ปีศาจฝาแฝด' end
        if ev==auto.Activated then auto.caption.Text='การโจมตีอัตโนมัติ: เปิด' end
        if ev==play.Activated then root.Visible=false end
    end
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('Twin Devils').Activated:Fire()
    f:button('AUTO RAID   OFF').Activated:Fire()
    f:button('-').Activated:Fire()
    f:advance(100)
    assert(table.concat(f.clicks,',')=='Twin,Repeat,Solo',table.concat(f.clicks,','))
    local g=preferencesFixture(files)
    g:boot()
    assert(g:button('AUTO RAID   ON') and #g.clicks==0)
end)
check('Auto Raid restores solo entry once on reload and never enters party',function()
    local files={}
    local f=preferencesFixture(files)
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RAID   OFF').Activated:Fire()
    local g=preferencesFixture(files)
    local hud=g.roll.Parent.Parent
    local panel=g.makeFood('Frame','panel',hud)
    local state=g.makeFood('TextLabel','Label',panel,'RAID BOSS')
    local r=g.makeFood('Frame','Raid',hud)
    g.makeFood('TextLabel','Difficulty',r,'DIFFICULTY')
    g.makeFood('TextLabel','Boss',r,'ARSENAL HORROR')
    g.foodButton(r,'Party','CREATE PARTY',1000,700)
    g.foodButton(r,'Find','FIND PARTY',1500,700)
    g.foodButton(r,'Solo','PLAY SOLO',500,700)
    g.foodButton(r,'Repeat','AUTO RAID: ON',900,800)
    g:boot()
    g:advance(40)
    assert(#g.clicks==0)
    state.Text='WAVE 1'
    g:advance(220)
    assert(table.concat(g.clicks)== 'Solo',table.concat(g.clicks,','))
end)
check('Auto Raid OFF cancels queued entry',function()
    local f=preferencesFixture({})
    f.foodButton(f.roll.Parent.Parent,'Tab_play','PLAY',120,700)
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RAID   OFF').Activated:Fire()
    f:button('AUTO RAID   ON').Activated:Fire()
    f:advance(50)
    assert(#f.clicks==0)
end)
check('Solo presses only the explicit solo control and ignores party or ambiguous targets',function()
    for _,variant in ipairs({'wrapped','party','ambiguous','missing','disabled'}) do
        local f=preferencesFixture({})
        local r=f.makeFood('Frame','Raid',f.roll.Parent.Parent)
        f.makeFood('TextLabel','Difficulty',r,'DIFFICULTY')
        f.foodButton(r,'Repeat','AUTO RAID: ON',980,900)
        f.makeFood('TextLabel','Name',r,'ARSENAL HORROR')
        f.foodButton(r,'CreateParty','CREATE PARTY',900,770)
        f.foodButton(r,'FindParty','FIND PARTY',1440,770)
        f.foodButton(r,'StartRaid','START RAID',1200,650)
        if variant=='wrapped' then
            local wrap=f.makeFood('Frame','SoloWrap',r)
            f.makeFood('TextLabel','Caption',wrap,'PLAY SOLO')
            f.foodButton(wrap,'SoloHit','',400,770)
        elseif variant~='missing' then
            local b=f.foodButton(r,variant=='party' and 'CreatePartyButton' or 'Solo','PLAY SOLO',400,770)
            if variant=='ambiguous' then f.foodButton(r,'Other','PLAY SOLO',620,770) end
            if variant=='disabled' then b.Interactable=false end
        end
        f:boot()
        f:button('PLAY').Activated:Fire()
        f:button('AUTO RAID   OFF').Activated:Fire()
        f:advance(165)
        assert(table.concat(f.clicks)==(variant=='wrapped' and 'SoloHit' or ''),variant..table.concat(f.clicks))
    end
end)
check('Raid steps through Nightmare to Abyss and waits for each difficulty change',function()
    local f=preferencesFixture({})
    local hud=f.roll.Parent.Parent
    local root=f.makeFood('Frame','Raid',hud)
    f.makeFood('TextLabel','Header',root,'DIFFICULTY')
    f.foodButton(root,'Repeat','AUTO RAID: ON',980,900)
    f.makeFood('TextLabel','Boss',root,'ARSENAL HORROR')
    local diff=f.makeFood('TextLabel','Mode',root,'NORMAL')
    f.foodButton(root,'Next','>>',900,500)
    f.foodButton(root,'Solo','PLAY SOLO',450,790)
    f:boot()
    f:button('PLAY').Activated:Fire()
    for _,v in ipairs({'KEEP','NORMAL','NIGHTMARE'}) do f:button('Difficulty   /   '..v).Activated:Fire() end
    f:button('AUTO RAID   OFF').Activated:Fire()
    f:advance(20)
    assert(table.concat(f.clicks)=='Next')
    diff.Text='NIGHTMARE'
    f:advance(20)
    assert(table.concat(f.clicks)=='NextNext')
    diff.Text='ABYSS'
    f:advance(20)
    assert(table.concat(f.clicks)=='NextNextSolo')
end)
check('Raid opens from Play, waits for matching boss and never starts the wrong raid',function()
    for _,confirm in ipairs({true,false}) do
        local f=summonFixture()
        local hud=f.roll.Parent.Parent
        local menu=f.makeFood('Frame','PlayMenu',hud)
        f.makeFood('TextLabel','Other',menu,'ELEMENT RUSH')
        local card=f.makeFood('Frame','Card',menu)
        f.makeFood('TextLabel','Title',card,'RAID')
        local tile=f.foodButton(card,'Tile','VIEW BOSSES',750,400)
        local root=f.makeFood('Frame','RaidWindow',hud)
        f.makeFood('TextLabel','Difficulty',root,'DIFFICULTY')
        f.foodButton(root,'Repeat','AUTO RAID: ON',980,900)
        local name=f.makeFood('TextLabel','Boss',root,'SIEGE GOLEM')
        local pick=f.foodButton(root,'Pick','ARSENAL HORROR',800,180)
        f.foodButton(root,'Solo','PLAY SOLO',450,790)
        root.Visible=false
        local orig=f.env.firesignal
        f.env.firesignal=function(ev,...)
            orig(ev,...)
            if ev==tile.Activated then menu.Visible=false; root.Visible=true end
            if confirm and ev==pick.Activated then name.Text='ARSENAL HORROR' end
        end
        f:boot()
        f:button('PLAY').Activated:Fire()
        f:button('AUTO RAID   OFF').Activated:Fire()
        f:advance(190)
        assert(table.concat(f.clicks,',')==(confirm and 'Tile,Pick,Solo' or 'Tile,Pick'))
    end
end)
local function rushFixture(files,keepRush)
    local f=preferencesFixture(files)
    local hud=f.roll.Parent.Parent
    local menu=f.makeFood('Frame','MenuPage',hud)
    f.makeFood('TextLabel','Other',menu,'RAIDS')
    local card=f.makeFood('Frame','RushCard',menu)
    f.makeFood('TextLabel','Title',card,'บอสรัช')
    local tile=f.foodButton(card,'Tile','เริ่มการเร่งด่วน',900,400)
    local detail=f.makeFood('Frame','Detail',hud)
    f.makeFood('TextLabel','Title',detail,'บอสรัช')
    f.makeFood('TextLabel','Best',detail,'การวิ่งที่ดีที่สุด: 0 / 10')
    f.start=f.foodButton(detail,'StartRush','เริ่มการเร่งด่วน',1300,700)
    detail.Visible=false
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==tile.Activated then menu.Visible=false; detail.Visible=true end
        if ev==f.start.Activated then detail.Visible=false; menu.Visible=true end
    end
    f.keepRush=keepRush
    f:boot()
    return f
end
for _,main in ipairs({'Raid Boss','Story','Infinity'}) do
for _,result in ipairs({'RUSH CLEARED!','RUSH FAILED!'}) do
check('Priority Rush then '..main..' / '..result,function()
    local files={}
    local f=rushFixture(files)
    local hud=f.roll.Parent.Parent
    local page=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage')
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    if main=='Story' then page:FindFirstChild('StoryStage').Text='2-5' end
    f:button(main).Activated:Fire()
    f:advance(45)
    assert(table.concat(f.clicks,',')=='Tile,StartRush',table.concat(f.clicks,','))
    local win=f.makeFood('Frame','Result',hud)
    f.makeFood('TextLabel','Title',win,result)
    f.foodButton(win,'Egg','HATCH EGG',730,740)
    local exit=f.foodButton(win,'Exit','INFINITE',1300,740)
    local root=f.makeFood('Frame','Destination',hud)
    local start
    if main=='Raid Boss' then
        f.makeFood('TextLabel','Title',root,'ARSENAL HORROR')
        f.makeFood('TextLabel','Difficulty',root,'DIFFICULTY')
        f.foodButton(root,'Auto','AUTO RAID: ON',990,840)
        start=f.foodButton(root,'Solo','PLAY SOLO',450,790)
    elseif main=='Story' then
        f.makeFood('TextLabel','Title',root,'STORY MODE')
        f.makeFood('TextLabel','Selection',root,'2-5  BOSS')
        start=f.foodButton(root,'Stage25','REPLAY',1450,850)
    else
        f.makeFood('TextLabel','Title',root,'INFINITE')
        start=f.foodButton(root,'Endless','PLAY INFINITE',460,810)
    end
    root.Visible=false
    local orig=f.env.firesignal
    f.env.firesignal=function(event,...)
        orig(event,...)
        if event==exit.Activated then win.Visible=false;root.Visible=true end
        if event==start.Activated then root.Visible=false end
    end
    f:advance(85)
    assert(table.concat(f.clicks,',')=='Tile,StartRush,Exit,'..start.Name,main..' '..table.concat(f.clicks,',')..' '..page:FindFirstChild('PlayStatus').Text)
    local g=preferencesFixture(files)
    g:boot()
    assert(g:button('STOP MAIN  •  '..main))
end)
end
end
check('Switching main modes during Rush restores only last choice, Wave is already Infinity',function()
    local f=rushFixture({})
    local hud=f.roll.Parent.Parent
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:button('Raid Boss').Activated:Fire()
    f:advance(35)
    f:button('Story').Activated:Fire()
    f:button('Infinity').Activated:Fire()
    assert(f:button('AUTO RAID   OFF'))
    local result=f.makeFood('Frame','Result',hud)
    f.makeFood('TextLabel','Title',result,'RUSH FAILED!')
    local exit=f.foodButton(result,'Exit','INFINITE',1300,740)
    f.foodButton(hud,'Tab_play','PLAY',120,700)
    local orig=f.env.firesignal
    f.env.firesignal=function(event,...)
        orig(event,...)
        if event==exit.Activated then
            result.Visible=false
            f.makeFood('TextLabel','Label',f.makeFood('Frame','panel',hud),'WAVE 1')
        end
    end
    f:advance(140)
    assert(table.concat(f.clicks,',')=='Tile,StartRush,Exit',table.concat(f.clicks,','))
    f:button('STOP MAIN  •  Infinity').Activated:Fire()
    assert(f:button('Select a main mode'))
end)
check('Own Sidebar does not block Rush, but an unrelated Sidebar still does',function()
    local f=rushFixture({})
    local old=f.pg.GetGuiObjectsAtPosition
    local own=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('Sidebar')
    local other=f.makeFood('TextButton','Sidebar',f.pg)
    local covered=true
    function f.pg:GetGuiObjectsAtPosition(x,y)
        local hits=old(self,x,y)
        if covered then table.insert(hits,1,other) end
        table.insert(hits,1,own)
        return hits
    end
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(35)
    assert(#f.clicks==0)
    covered=false
    f:advance(50)
    assert(table.concat(f.clicks,',')=='Tile,StartRush')
end)
check('Rush reads the 42 minute cooldown on the Play card and resumes solo',function()
    local f=preferencesFixture({})
    local hud=f.roll.Parent.Parent
    local card=f.makeFood('Frame','Rush',hud)
    f.makeFood('TextLabel','Title',card,'BOSS RUSH')
    f.makeFood('TextLabel','Wait',card,'CLEARED? THE BEASTS ARE BACK IN 42M')
    f.foodButton(card,'Start','START A RUSH',1100,670)
    local raids=f.makeFood('Frame','Raids',hud)
    f.makeFood('TextLabel','Title',raids,'RAIDS')
    f.foodButton(raids,'View','VIEW BOSSES',600,670)
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RAID   OFF').Activated:Fire()
    f:button('< PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(60)
    assert(table.concat(f.clicks)== 'View',table.concat(f.clicks,','))
end)
check('Raid View Bosses goes directly to PlaySolo and starts an owned party',function()
    for _,case in ipairs({'solo','party','active','delayed'}) do
        local f=preferencesFixture({})
        local hud=f.roll.Parent.Parent
        local label=f.makeFood('TextLabel','Label',f.makeFood('Frame','panel',hud),case=='active' and 'RAID BOSS' or 'WAVE')
        local card=f.makeFood('Frame','Card',hud)
        f.makeFood('TextLabel','Title',card,'RAIDS')
        local view=f.foodButton(card,'Go','VIEW BOSSES',750,400)
        local r=f.makeFood('Frame','RaidWindow',hud)
        f.makeFood('TextLabel','Difficulty',r,'DIFFICULTY')
        f.foodButton(r,'Repeat','AUTO RAID: ON',980,900)
        f.makeFood('TextLabel','Name',r,'ARSENAL HORROR')
        local solo=f.foodButton(r,'PlaySolo','PLAY SOLO',450,790)
        f.foodButton(r,'CreateParty','CREATE PARTY',980,790)
        f.foodButton(r,'FindParty','FIND PARTY',1450,790)
        local party=f.makeFood('Frame','Party',hud)
        f.player.Name='Test'
        f.makeFood('TextLabel','Title',party,"TEST'S PARTY - 1 / 4 PLAYERS")
        f.foodButton(party,'StartRaid','START RAID',710,700)
        f.foodButton(party,'LeaveParty','CLOSE PARTY',930,700)
        party.Visible=false
        r.Visible=false
        local orig=f.env.firesignal
        f.env.firesignal=function(ev,...)
            orig(ev,...)
            if ev==view.Activated then
                card.Visible=false
                party.Visible=case=='party'
                r.Visible=case~='party'
            elseif ev==solo.Activated then
                r.Visible=false
                if case=='solo' then label.Text='RAID BOSS' end
            end
        end
        f:boot()
        f:button('PLAY').Activated:Fire()
        f:button('AUTO RAID   OFF').Activated:Fire()
        f:advance(30)
        if case=='delayed' then
            card.Visible=true
            label.Text='RAID BOSS'
        end
        f:advance(100)
        assert(table.concat(f.clicks,',')==(case=='active' and '' or case=='party' and 'Go,StartRaid' or 'Go,PlaySolo'),case..table.concat(f.clicks,','))
        if case=='solo' then
            label.Text='WAVE 1'
            card.Visible=true
            f:advance(15)
            assert(table.concat(f.clicks,',')=='Go,PlaySolo,Go,PlaySolo')
        end
    end
end)
check('Auto Rush follows wrapped Play, single visible card and delayed detail',function()
    local f=preferencesFixture({})
    local hud=f.roll.Parent.Parent
    local menu=f.makeFood('Frame','Menu',hud)
    local wrap=f.makeFood('Frame','Tab_play',menu)
    f.makeFood('TextLabel','Title',wrap,'PLAY')
    local open=f.foodButton(wrap,'Open','',100,205)
    local card=f.makeFood('Frame','Card',hud)
    f.makeFood('TextLabel','Title',card,'BOSS RUSH')
    local hit=f.makeFood('Frame','Action',card)
    f.makeFood('TextLabel','Caption',hit,'START A RUSH')
    local tile=f.foodButton(hit,'Tile','',820,690)
    local detail=f.makeFood('Frame','RushPage',hud)
    f.makeFood('TextLabel','Title',detail,'BOSS RUSH')
    f.makeFood('TextLabel','Best',detail,'BEST RUN: 10 / 10')
    local start=f.foodButton(detail,'Start','START RUSH',1400,720)
    card.Visible,detail.Visible=false,false
    local orig=f.env.firesignal
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==open.Activated then wrap.Visible=false end
        if ev==tile.Activated then card.Visible=false end
        if ev==start.Activated then detail.Visible=false end
    end
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(75)
    card.Visible=true
    f:advance(75)
    detail.Visible=true
    f:advance(40)
    assert(table.concat(f.clicks,',')=='Open,Tile,Start',table.concat(f.clicks,','))
end)
check('Auto Rush diagnoses a missing Play button without pressing unrelated controls',function()
    local f=preferencesFixture({})
    f:boot()
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(135)
    f:button('LOG').Activated:Fire()
    local line=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('Log'):FindFirstChild('Entry1').Text
    assert(#f.clicks==0 and line:find('timeout') and line:find('PLAY missing'),line)
end)
check('Auto Rush handles stale Raid Boss HUD and both result dialogs before starting',function()
    for _,countdown in ipairs({false,true,"leave"}) do
        local f=rushFixture({})
        local hud=f.roll.Parent.Parent
        local state=f.makeFood('TextLabel','Label',f.makeFood('Frame','panel',hud),'RAID BOSS')
        f.foodButton(hud,'LiveLeave','LEAVE RAID',210,110)
        f.foodButton(hud,'OtherBack','BACK',320,270)
        local result=f.makeFood('Frame','RaidResult',hud)
        f.makeFood('TextLabel','Header',result,'RAID CLEARED!')
        local stop=f.foodButton(result,'Stop','STOP AUTO',450,670)
        local leave=f.foodButton(result,'Leave','LEAVE',660,670)
        local back=f.foodButton(result,'Back','BACK',590,680)
        stop.Visible,leave.Visible,back.Visible=countdown~=false,countdown~=false,not countdown
        local orig=f.env.firesignal
        f.env.firesignal=function(ev,...)
            orig(ev,...)
            if ev==stop.Activated and countdown~="leave" then
                stop.Visible,leave.Visible,back.Visible=false,false,true
            elseif ev==back.Activated or ev==leave.Activated then result.Visible=false end
        end
        f:button('PLAY').Activated:Fire()
        f:button('Boss Rush').Activated:Fire()
        assert(#f.clicks==0)
        f:button('AUTO RUSH   OFF').Activated:Fire()
        f:advance(35)
        local expected=countdown=='leave' and 'Stop,Leave' or countdown and 'Stop,Back' or 'Back'
        assert(table.concat(f.clicks,',')==expected,table.concat(f.clicks,','))
        state.Text='WAVE 42'
        f:advance(50)
        assert(table.concat(f.clicks,',')==expected..',Tile,StartRush',table.concat(f.clicks,','))
    end
end)
check('Rush waits for raid completion and restores KEEP after clearing',function()
    local f=rushFixture({})
    local hud=f.roll.Parent.Parent
    local panel=f.makeFood('Frame','panel',hud)
    local state=f.makeFood('TextLabel','Label',panel,'RAID BOSS')
    local auto=f.foodButton(hud,'RaidAutoFight','AUTO RAID: ON',340,240)
    f:button('PLAY').Activated:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(25)
    assert(table.concat(f.clicks)== 'RaidAutoFight')
    state.Text='WAVE 30'
    f:advance(40)
    assert(table.concat(f.clicks,',')=='RaidAutoFight,Tile,StartRush')
    local root=f.makeFood('Frame','Result',hud)
    f.makeFood('TextLabel','Title',root,'RUSH CLEARED!')
    f.makeFood('TextLabel','Egg',root,'HATCH EGG')
    f.foodButton(root,'Exit','INFINITE',970,600)
    f:advance(15)
    root.Visible=false
    local r=f.makeFood('Frame','RaidMenu',hud)
    f.makeFood('TextLabel','Difficulty',r,'DIFFICULTY')
    f.makeFood('TextLabel','Name',r,'ARSENAL HORROR')
    local repeatButton=f.foodButton(r,'Repeat','AUTO RAID: OFF',820,800)
    f.foodButton(r,'Solo','PLAY SOLO',480,770)
    f:advance(15)
    repeatButton.caption.Text='AUTO RAID: ON'
    f:advance(25)
    assert(table.concat(f.clicks,',')=='RaidAutoFight,Tile,StartRush,Exit,Repeat,Solo',table.concat(f.clicks,','))
end)
check('Boss Rush opens details, restores the saved five minute interval on reload and repeats minimized',function()
    local files={}
    local f=rushFixture(files)
    f:button('PLAY').Activated:Fire()
    local box=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('PlayPage'):FindFirstChild('RushMinutes')
    box.Text='0'; box.FocusLost:Fire(); assert(box.Text=='65')
    box.Text='5'; box.FocusLost:Fire()
    f:button('AUTO RUSH   OFF').Activated:Fire()
    f:advance(60)
    assert(table.concat(f.clicks,',')=='Tile,StartRush',table.concat(f.clicks,','))
    local hud=f.roll.Parent.Parent
    local result=f.makeFood('Frame','Result',hud)
    local title=f.makeFood('TextLabel','Title',result,'BEAST DEFEATED!')
    f.makeFood('TextLabel','Count',result,'BEAST 5 / 10 DOWN')
    f.foodButton(result,'Bank','QUIT & BANK',1300,660)
    f.foodButton(result,'Continue','CONTINUE!',600,660)
    f.foodButton(result,'Auto','AUTO CONTINUE: OFF',440,700)
    f:advance(35)
    assert(table.concat(f.clicks,',')=='Tile,StartRush,Auto,Continue',table.concat(f.clicks,','))
    f.epoch=f.epoch+100
    title.Text='RUSH CLEARED!'
    f.foodButton(result,'Egg','HATCH EGG',600,740)
    local exit=f.foodButton(result,'Exit','INFINITE',1300,740)
    local orig=f.env.firesignal
    local raid=f.makeFood('Frame','Raid',hud)
    f.makeFood('TextLabel','Difficulty',raid,'DIFFICULTY')
    f.foodButton(raid,'Repeat','AUTO RAID: OFF',980,900)
    f.makeFood('TextLabel','Name',raid,'ARSENAL HORROR')
    local solo=f.foodButton(raid,'Solo','PLAY SOLO',450,790)
    raid.Visible=false
    f.env.firesignal=function(ev,...)
        orig(ev,...)
        if ev==exit.Activated then result.Visible=false; raid.Visible=true end
        if ev==solo.Activated then raid.Visible=false end
    end
    f:advance(50)
    assert(table.concat(f.clicks,',')=='Tile,StartRush,Auto,Continue,Exit',table.concat(f.clicks,','))
    f.hub:FindFirstChild('AutoSummon'):FindFirstChild('Minimize').Activated:Fire()
    local g=rushFixture(files,true)
    g.epoch=g.epoch+370
    g:advance(30)
    assert(#g.clicks==0)
    g.epoch=g.epoch+110
    g:advance(60)
    assert(table.concat(g.clicks,',')=='Tile,StartRush')
end)
check('Boss Rush skips disabled detail action',function()
    local f=rushFixture({})
    f.start.Interactable=false
    f:button('PLAY').Activated:Fire()
    f:button('Boss Rush').Activated:Fire()
    f:advance(150)
    assert(table.concat(f.clicks)== 'Tile')
end)
check('Log replaces details and returns to each tab without Summon overlap',function()
    local f=summonFixture()
    f:boot()
    local main=f.hub:FindFirstChild('AutoSummon')
    for _,name in ipairs({'Play','Rewards','Food','Settings','Overview','Summon'}) do
        f:button(name:upper()).Activated:Fire()
        f:button('LOG').Activated:Fire()
        assert(f.hub:GetAttribute('Page')=='Log' and main:FindFirstChild('Log').Visible)
        for _,key in ipairs({'Launch','PityMeter','StandardBanner','Size50','PlayPage','FoodPage','RewardsPage','Style','Summary'}) do
            assert(not main:FindFirstChild(key).Visible,key)
        end
        f:button('CLOSE').Activated:Fire()
        assert(f.hub:GetAttribute('Page')==name)
    end
    assert(#f.clicks==0)
end)
check('Opening Log while starting Rush preserves the request',function()
    local f=rushFixture({})
    f:button('PLAY').Activated:Fire()
    f:button('Boss Rush').Activated:Fire()
    f:button('LOG').Activated:Fire()
    f:advance(60)
    assert(table.concat(f.clicks,',')=='Tile,StartRush')
end)
check('Play dashboard, left Alt and restore retain tab and log state without game input',function()
    local f = summonFixture()
    local speed = f.env.Instance.new('Frame')
    speed.Name, speed.Parent = 'Speed', f.summon.Parent
    local label = f.env.Instance.new('TextLabel')
    label.Name, label.Text, label.Parent = 'Label', '2x', speed
    f:boot()
    local main = f.hub:FindFirstChild('AutoSummon')
    local play = main:FindFirstChild('PlayPage')
    local restore = f.hub:FindFirstChild('Restore')
    local alt = {KeyCode=f.env.Enum.KeyCode.LeftAlt}
    f:button('LOG').Activated:Fire()
    f:button('PLAY').Activated:Fire()
    local rewards=main:FindFirstChild('RewardsPage')
    assert(not rewards.Visible and not play:FindFirstChild('AutoCodes') and not play:FindFirstChild('AutoRewards'))
    f:button('REWARDS').Activated:Fire()
    assert(rewards.Visible and not play.Visible and rewards:FindFirstChild('AutoCodes') and rewards:FindFirstChild('AutoRewards'))
    f:button('PLAY').Activated:Fire()
    local raidPanel=main:FindFirstChild('RaidPage')
    assert(raidPanel.Visible and raidPanel.Position.X>=play.Position.X+play.Size.X)
    assert(raidPanel:FindFirstChild('Repeat'):FindFirstChild('Switch'))
    assert(play.Visible and play:FindFirstChild('Mode').Text:find('2x'))
    assert(not main:FindFirstChild('Log').Visible and not main:FindFirstChild('Launch').Visible)
    f.ui.InputBegan:Fire(alt,true)
    f.ui.InputBegan:Fire({KeyCode=f.env.Enum.KeyCode.RightAlt},false)
    function f.ui:GetFocusedTextBox() return true end
    f.ui.InputBegan:Fire(alt,false)
    assert(main.Visible)
    function f.ui:GetFocusedTextBox() return nil end
    f.ui.InputBegan:Fire(alt,false)
    assert(not main.Visible and restore.Visible)
    restore.Activated:Fire()
    assert(main.Visible and play.Visible)
    f:button('SUMMON').Activated:Fire()
    assert(not main:FindFirstChild('Log').Visible)
    main:FindFirstChild('Minimize').Activated:Fire()
    assert(restore.Visible and not main.Visible)
    f.ui.InputBegan:Fire(alt,false)
    assert(main.Visible and not restore.Visible and #f.clicks == 0)
    f:boot()
    local live = 0
    for _, handler in ipairs(f.ui.InputBegan.handlers) do
        if handler.Connected then live = live + 1 end
    end
    assert(live == 1)
end)
check('saved auto collects and starts without window focus, respecting overlays',function()
    local files = {}
    local f = preferencesFixture(files)
    f:boot()
    f:button('START AUTO x10').Activated:Fire()
    local g = preferencesFixture(files)
    g:welcomeDialog()
    g.focused, g.allowBackground = false, true
    g.services.GuiService.MenuIsOpen = true
    g:boot()
    g:advance(15)
    assert(#g.clicks == 0)
    g.services.GuiService.MenuIsOpen = false
    g.blocked = g.pull
    g:advance(30)
    assert(table.concat(g.clicks, ',') == 'Collect,Summon,AutoSummon')
    g.blocked = nil
    g:advance(30)
    assert(table.concat(g.clicks, ',') == 'Collect,Summon,AutoSummon,Pull10')
end)
check('background repeat waits for delayed Pity, never resends on focus return',function()
    local f = repeatFixture(1)
    f.focused, f.allowBackground = false, true
    f:advance(110)
    assert(#f.clicks == 1)
    f.pity.Text = '1,181 / 5,000'
    f:advance(25)
    assert(#f.clicks == 2, f.message.Text)
    f.focused = true
    f:advance(15)
    assert(#f.clicks == 2)
end)
check('minimized UI leaves the current repeat worker intact',function()
    local f = repeatFixture(1)
    f:button('PLAY').Activated:Fire()
    f.ui.InputBegan:Fire({KeyCode=f.env.Enum.KeyCode.LeftAlt},false)
    f.pity.Text = '1,181 / 5,000'
    f:advance(22)
    assert(f.hub:GetAttribute('Minimized') and #f.clicks == 2)
end)
check('Pity confirms repeated batches without animation, partial refunds and stop',function()
    for _, n in ipairs({1,10,50}) do
        local f = repeatFixture(n)
        for i=1,3 do
            f.balance.Text = tostring(37948 - i*n*80)
            f.pity.Text = tostring(1180+i*n) .. ' / 5,000'
            f:advance(22)
            assert(#f.clicks == i+1)
        end
        f.pity.Text = tostring(1180+4*n) .. ' / 5,000'
        f:advance(3)
        f:button('STOP REPEAT').Activated:Fire()
        f:advance(120)
        assert(#f.clicks == 4)
    end
end)
check('native Auto takeover, wrong pity increment and price changes prevent repetition',function()
    for _, reason in ipairs({'native','wrong','price','reload','poor'}) do
        local f = repeatFixture(10)
        f.pity.Text = reason == 'wrong' and '1,181 / 5,000' or '1,190 / 5,000'
        f:advance(2)
        if reason == 'native' then f.auto.caption.Text = 'STOP AUTO (1)' end
        if reason == 'price' then f.pull.caption.Text = 'x10 15,000' end
        if reason == 'reload' then f:boot(oneLineAuto) end
        if reason == 'poor' then f.balance.Text = '999' end
        f:advance(120)
        assert(#f.clicks == 1, reason)
    end
end)
check('complete visible results allow another round only after closing',function()
    local f, child = repeatFixture(1)
    local root = child(f.roll.Parent.Parent, 'TextButton','Results')
    child(root,'TextLabel','Label').Text = 'TAP TO CLOSE'
    local grid = child(root,'Frame','PullGrid')
    child(child(grid,'Frame','Pull_1'),'TextLabel','PullName').Text = 'Example'
    f:advance(30)
    assert(#f.clicks == 1)
    root.Visible = false
    f:advance(12)
    assert(#f.clicks == 2)
end)
check('Limited repeat reads only the selected banner pity and price',function()
    local f = summonFixture()
    f.roll.Visible, f.page.Visible, f.limited.Visible, f.lag = true,false,true,true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    local function pity(page)
        for _, key in ipairs({'Pity','bar','Label'}) do
            local obj = f.env.Instance.new(key == 'Label' and 'TextLabel' or 'Frame')
            obj.Parent, obj.Name = page, key
            page = obj
        end
        page.Text = '4,964 / 5,000'
        return page
    end
    local standard, limited = pity(f.page), pity(f.limited)
    f:boot((oneLineAuto:gsub('%("auto"%)','("auto",10,"Limited")')))
    f:advance(9)
    standard.Text = '4,974 / 5,000'
    f:advance(23)
    assert(#f.clicks == 1 and f.selected == f.limitedPull[10])
    limited.Text = '4,974 / 5,000'
    f:advance(23)
    assert(#f.clicks == 2)
    limited.Text = '4,984 / 5,000'
    f.limitedPull[10].caption.Text = 'x10 20,000'
    f:advance(23)
    assert(#f.clicks == 2 and f.message.Text:find('Price changed'))
end)
check('late STOP AUTO counters after timeout are observed without reissuing x10',function()
    local f = summonFixture()
    f.roll.Visible, f.lag = true, true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    local copied
    f.env.setclipboard = function(v) copied = v end
    f:boot(oneLineAuto)
    f:advance(12)
    f.balance.Text = '3,101,394'
    f:advance(400)
    assert(f.message.Text:find('unconfirmed'))
    for i=1,3 do
        f.auto.caption.Text = 'STOP AUTO (' .. i .. ')'
        f:advance(22)
        assert(f.hub:GetAttribute('SummonStep') == 'active')
    end
    f.auto.caption.Text = 'AUTO SUMMON: OFF'
    f:advance(20)
    assert(f.message.Text:find('is off'))
    f:button('LOG').Activated:Fire()
    f:button('COPY').Activated:Fire()
    assert(copied:find('Before | gems 3102164',1,true) and copied:find('Change | gems 3101394',1,true))
    assert(copied:find('STOP AUTO (3)',1,true))
    f:boot(oneLineAuto)
    f:advance(30)
    assert(table.concat(f.clicks, ',') == 'Pull10')
end)
check('short STOP AUTO on unrelated HUD controls is ignored',function()
    local f = summonFixture()
    f.stop.Visible, f.stop.Text = true, 'STOP AUTO (4)'
    f:boot(oneLineAuto)
    f:advance(2)
    assert(f.hub:GetAttribute('SummonStep') ~= 'active')
end)
check('existing native auto, cancellation and unavailable input never click',function()
    local f = summonFixture()
    f.env.MyRobloxHubAutoSummon, f.stop.Visible = true, true
    f:boot()
    f:advance(10)
    assert(#f.clicks == 0)
    f.roll.Visible, f.stop.Visible = true, false
    f:advance(14)
    f:button('START AUTO x10').Activated:Fire()
    f:advance(1)
    f:button('CANCEL START').Activated:Fire()
    f:advance(10)
    assert(#f.clicks == 0)
    f = summonFixture()
    f.env.MyRobloxHubAutoSummon, f.env.firesignal = true, nil
    f:boot()
    f:advance(8)
    assert(#f.clicks == 0 and f.message.Text:find('unavailable'))
end)
check('visible events start x10 without cursor APIs',function()
    local f = summonFixture()
    f:boot(oneLineAuto)
    f:advance(40)
    assert(table.concat(f.clicks, ',') == 'Summon,AutoSummon,Pull10', f.message.Text)
end)
check('lost focus or disabled controls cannot commit the blue gem purchase',function()
    local f = summonFixture()
    f.env.MyRobloxHubAutoSummon, f.roll.Visible = true, true
    f.auto.caption.Text = 'AUTO: PICK A SUMMON'
    f:boot()
    f:advance(1)
    f.focused = false
    f:advance(4)
    assert(#f.clicks == 0)
    f.focused = true
    f.pull.Interactable = false
    f:advance(6)
    assert(#f.clicks == 0)
    f.pull.Interactable = true
    f:advance(5)
    assert(table.concat(f.clicks, ',') == 'Pull10')
end)
check('failed activation stops before spending',function()
    local f = summonFixture()
    f.failure = true
    f:boot(oneLineAuto)
    f:advance(20)
    assert(#f.clicks == 0 and f.message.Text:find('Activation failed'))
end)

check('unexpected Hatch faults disable automation instead of retrying',function()
    local f=fixture();f:run();f:button('Auto Hatch: OFF').Activated:Fire()
    f.player.Character.failClassLookup=true;f:button('Test Hatch once').Activated:Fire()
    local queued=f.tasks[#f.tasks];queued.fn(table.unpack(queued.args))
    f:button('Auto Hatch: OFF')
    local found=false
    for _,obj in ipairs(f.objects) do if obj.ClassName=='TextLabel' and obj.Text:find('mock character lookup fault',1,true) then found=true end end
    assert(found)
end)
local function autoModules(f)
    local storage=f.env.game:GetService('ReplicatedStorage')
    local function make(class,name,parent) local obj=f.env.Instance.new(class);obj.Name=name;obj.Parent=parent;return obj end
    local data=make('Folder','Data',storage);make('ModuleScript','Assets',data);make('ModuleScript','Rarity',data)
    make('ModuleScript','AssetEarnings',make('Folder','Util',make('Folder','Shared',storage)))
    local calls=0
    f.env.require=function(module)
        calls=calls+1
        if module.Name=='Assets' then return {Directory={Raccoon={_id='Raccoon',DisplayName='Raccoon',EarningRate=45,
            Egg={DisplayName='Raccoon Egg'},Rarity={_id='Rare',DisplayName='Rare',Rank=3}}}} end
        if module.Name=='Rarity' then return {Rarities={Rare={_id='Rare',DisplayName='Rare',Rank=3}}} end
        return {LiveRatePerSecond=function() error('must not call exported earnings') end}
    end
    return function() return calls end
end
check('Eggs tab and all manual egg controls are removed',function()
    local f=fixture();f:run()
    for _,name in ipairs({'Eggs','Scan eggs','Read game data','Scan sources','Copy eggs','Apply names','Mode: NEAREST'}) do
        assert(not pcall(function() f:button(name) end))
    end
end)
check('two-tab startup remains OFF without automatic module or report work',function()
    local f=fixture();local calls=autoModules(f)
    f.http.JSONEncode=function() error('removed report encoder must not run') end
    f:run();local r=f:state()
    assert(not r.autoCollect.enabled and calls()==0)
    assert(r.autoCollect.eggSelection.mode=='Rarity' and r.autoCollect.eggSelection.automaticDiscovery.status=='idle')
end)
check('Collect ON automatically loads rank modules with only Automation and Settings',function()
    local f=fixture();local calls=autoModules(f);f:run();assert(calls()==0)
    f:button('Collect: OFF').Activated:Fire();f:tick();f:button('Collect: ON')
    local r=f:state();local e=r.autoCollect.eggSelection
    assert(calls()==3 and e.automaticDiscovery.status=='ready' and e.definitionDiscovery.trigger=='collect_on')
    assert(e.catalog.rarityRanking.ready and e.definitionDiscovery.modules[1].directory.exported==1)
end)
check('automatic discovery reuses cached definitions after OFF ON',function()
    local f=fixture();local calls=autoModules(f);f:run()
    f:button('Collect: OFF').Activated:Fire();f:tick()
    f:button('Collect: ON').Activated:Fire();f:button('Collect: OFF').Activated:Fire();f:tick()
    assert(calls()==3 and f:state().autoCollect.enabled)
end)
check('priority toggle switches Rarity Nearest without loading modules and is locked while Collect runs',function()
    local f=fixture();local calls=autoModules(f);f:run()
    f:button('Priority: RARITY').Activated:Fire();f:button('Priority: NEAREST')
    f:button('Collect: OFF').Activated:Fire();f:button('Priority: NEAREST').Activated:Fire();f:button('Priority: NEAREST')
    f:tick();assert(calls()==0)
    f:button('Collect: ON').Activated:Fire();f:button('Priority: NEAREST').Activated:Fire();f:button('Priority: RARITY')
end)
check('automatic read failure leaves Collect ON and avoids repeated immediate loading',function()
    local f=fixture();autoModules(f);local calls=0;f.env.require=function() calls=calls+1;error('temporary load failure') end
    f:run();f:button('Collect: OFF').Activated:Fire();f:tick();assert(calls==3)
    f:tick();f:button('Collect: ON');assert(calls==3)
    local e=f:state().autoCollect.eggSelection
    assert(e.automaticDiscovery.status=='waiting_retry' and e.automaticDiscovery.retryInSeconds>0)
end)
check('OFF during module initialization cancels discovery and prevents later collection',function()
    local f=fixture();autoModules(f);local calls=0
    f.env.require=function() calls=calls+1;f:button('Collect: ON').Activated:Fire();return {} end
    f:run();f:button('Collect: OFF').Activated:Fire();f:tick();f:button('Collect: OFF')
    local r=f:state();assert(calls==1 and not r.autoCollect.enabled and r.autoCollect.eggSelection.automaticDiscovery.status=='cancelled')
end)
check('scheduler keeps Collect ON and displays retry reason when home is unavailable',function()
    local f=fixture();f:run();f:button('Priority: RARITY').Activated:Fire()
    f:button('Collect: OFF').Activated:Fire();f:tick();f:button('Collect: ON')
    local r=f:state();assert(r.autoCollect.enabled and r.autoCollect.phase=='WAITING_RETRY')
    local visible=false
    for _,obj in ipairs(f.objects) do if obj.ClassName=='TextLabel' and obj.Text:find('Auto home not ready',1,true) then visible=true end end
    assert(visible)
    assert(r.autoCollect.retry.reason:find('Auto home not ready',1,true))
    f:button('Collect: ON').Activated:Fire();local stopped=f:state();assert(not stopped.autoCollect.enabled and not stopped.autoCollect.retry)
end)
check('Log tab renders compact current state and history',function()
    local f=fixture();f:run();f:button('Log').Activated:Fire()
    local text=f:logBox().Text
    assert(text:find('v1.60',1,true) and text:find('hub.ready',1,true) and text:find('Collect: OFF',1,true))
    assert(#text<=18000 and f:logBox().TextEditable and f:logBox().ClearTextOnFocus==false)
end)
check('Copy log verifies clipboard readback against the exact displayed snapshot',function()
    local f=fixture();local copied;f.env.setclipboard=function(text) copied=text end;f.env.getclipboard=function() return copied end
    f:run();f:copyLog()
    assert(copied==f:logBox().Text and f:logHint():find('Copied and verified',1,true))
end)
check('missing clipboard APIs leave the fixed log selected for native copy',function()
    local f=fixture();f:run();f:copyLog();local box=f:logBox()
    assert(box.Text:find('MY ROBLOX HUB',1,true) and box.SelectionStart==1 and box.CursorPosition==#box.Text+1)
    assert(f:logHint():find('Copy not verified',1,true) and f:logHint():find('Ctrl+A / Ctrl+C',1,true))
end)
check('throwing clipboard writer falls back to native selection and can be retried',function()
    local f=fixture();local attempts=0;f.env.setclipboard=function() attempts=attempts+1;error('unavailable clipboard') end
    f:run();f:copyLog();f:copyLog()
    assert(attempts==2 and f:logBox().SelectionStart==1 and f:logHint():find('not verified',1,true))
end)
check('a writer with no reader is never claimed verified',function()
    local f=fixture();local copied;f.env.setclipboard=function(text) copied=text end
    f:run();f:copyLog();assert(copied==f:logBox().Text and f:logHint():find('not verified',1,true))
end)
check('a no-op writer with stale readback leaves the current log selected',function()
    local f=fixture();f.env.setclipboard=function() end;f.env.getclipboard=function() return 'stale clipboard' end
    f:run();f:copyLog();assert(f:logHint():find('not verified',1,true) and f:logBox().Text~='stale clipboard')
end)
check('new events cannot overwrite the snapshot during manual copying',function()
    local f=fixture();f:run();f:copyLog();local captured=f:logBox().Text
    f.probe.log('after.copy','new event after snapshot');f:tick()
    assert(f:logBox().Text==captured)
    f:button('Automation').Activated:Fire();f:button('Log').Activated:Fire()
    assert(f:logBox().Text:find('new event after snapshot',1,true))
end)
check('clicking the log text freezes live updates for Ctrl A Ctrl C',function()
    local f=fixture();f:run();f:button('Log').Activated:Fire();local captured=f:logBox().Text
    f:logBox().Focused:Fire();f.probe.log('after.focus','new event');f:tick()
    assert(f:logBox().Text==captured)
end)
check('Clear log removes history without stopping active collection',function()
    local f=fixture();f:run();f:button('Priority: RARITY').Activated:Fire();f:button('Collect: OFF').Activated:Fire();f:tick()
    f.probe.log('old-history','remove this history');f:copyLog();f:button('Clear log').Activated:Fire()
    assert(f:state().autoCollect.enabled and not f:logBox().Text:find('remove this history',1,true))
    assert(f:logBox().Text:find('buffer 0 / 60',1,true))
end)
check('closing the hub cancels a queued clipboard attempt',function()
    local f=fixture();local writes=0;f.env.setclipboard=function() writes=writes+1 end
    f:run();f:button('Copy log').Activated:Fire();local queued=f.tasks[#f.tasks]
    f:button('X').Activated:Fire();queued.fn(table.unpack(queued.args));assert(writes==0 and f:liveConnections()==0)
end)
check('Clear log invalidates an older queued clipboard snapshot',function()
    local f=fixture();local writes=0;f.env.setclipboard=function() writes=writes+1 end
    f:run();f:button('Copy log').Activated:Fire();local queued=f.tasks[#f.tasks]
    f:button('Clear log').Activated:Fire();queued.fn(table.unpack(queued.args));assert(writes==0)
    f:copyLog();assert(writes==1)
end)
local function snapshotModule(f,response)
    local storage=f.env.game:GetService('ReplicatedStorage')
    local packages=f.env.Instance.new('Folder');packages.Name='Packages';packages.Parent=storage
    local networking=f.env.Instance.new('Folder');networking.Name='Networking';networking.Parent=packages
    local remote=f.env.Instance.new('RemoteFunction');remote.Name='RF/EggWorld/AskFieldEggSnapshot';remote.Parent=networking
    local calls=0
    function remote:InvokeServer(...)
        assert(select('#',...)==0);calls=calls+1
        return type(response)=='function' and response() or response
    end
    return function() return calls end
end
local function bootstrapNow(f)
    local old=f.env.task.spawn;f.env.task.spawn=function(fn) fn() end
    local ok,result=pcall(f.probe.bootstrap);f.env.task.spawn=old
    assert(ok,tostring(result));return result
end
check('full script snapshot bootstrap fills an initially empty cache and exposes the result in Copy log',function()
    local f=fixture();autoModules(f)
    local calls=snapshotModule(f,{Records={{Uid='snapshot-a',AssetCategory='Raccoon',Position={X=3,Y=0,Z=0}}}})
    f:run();f:button('Collect: OFF').Activated:Fire();f:tick()
    assert(bootstrapNow(f) and calls()==1 and f:state().autoCollect.eggSelection.catalog.fieldData.stored==1)
    f:copyLog();assert(f:logBox().Text:find('Field snapshot: received',1,true) and f:logBox().Text:find('imported 1',1,true))
end)
check('OFF during snapshot invocation discards the reply and keeps the button OFF',function()
    local f=fixture();autoModules(f)
    snapshotModule(f,function()
        f:button('Collect: ON').Activated:Fire()
        return {Records={{Uid='snapshot-a',AssetCategory='Raccoon',Position={X=3,Y=0,Z=0}}}}
    end)
    f:run();f:button('Collect: OFF').Activated:Fire();f:tick()
    assert(not bootstrapNow(f));f:button('Collect: OFF')
    assert(f:state().autoCollect.eggSelection.catalog.fieldData.stored==0)
end)
check('snapshot invocation failure remains ON and produces a useful compact log',function()
    local f=fixture();autoModules(f);snapshotModule(f,function() error('missing snapshot parameter') end)
    f:run();f:button('Collect: OFF').Activated:Fire();f:tick();assert(not bootstrapNow(f));f:button('Collect: ON')
    f:copyLog();assert(f:logBox().Text:find('missing snapshot parameter',1,true))
end)
check('copying the log does not invoke snapshot RPCs',function()
    local f=fixture();autoModules(f);local calls=snapshotModule(f,{Records={}})
    f:run();f:copyLog();f:copyLog();assert(calls()==0)
end)
check('pickup input cycles only while Collect is stopped',function()
    local f=fixture();f:run()
    f:button('Pickup input: AUTO').Activated:Fire();f:button('Pickup input: PROMPT').Activated:Fire()
    f:button('Pickup input: KEYBOARD').Activated:Fire();f:button('Pickup input: AUTO')
    f:button('Collect: OFF').Activated:Fire();f:button('Pickup input: AUTO').Activated:Fire()
    f:button('Pickup input: AUTO');f:copyLog()
    assert(f:logBox().Text:find('Pickup input: Auto',1,true))
end)



check('Pixelmas only sends one solo action for a matching Krampus Blizzard panel',function()
    for _,difficulty in ipairs({'BLIZZARD','OTHER'}) do
        local f=preferencesFixture({})
        local hud=f.roll.Parent.Parent
        local root=f.makeFood('Frame','Pixelmas',hud)
        f.makeFood('TextLabel','Title',root,'PIXELMAS')
        f.makeFood('TextLabel','Boss',root,'KRAMPUS')
        f.makeFood('TextLabel','Diff',root,difficulty)
        f.foodButton(root,'Create','CREATE PARTY',680,790)
        f.foodButton(root,'Find','FIND PARTY',920,790)
        f.foodButton(root,'Solo','PLAY SOLO',450,790)
        f:boot()
        f:button('EVENTS').Activated:Fire()
        f:button('PLAY SOLO').Activated:Fire()
        f:advance(40)
        assert(table.concat(f.clicks)==(difficulty=='BLIZZARD' and 'Solo' or ''),table.concat(f.clicks))
    end
end)
check('Pixelmas waits out a raid, opens HUD and resolves wrapped Solo without party labels',function()
    local f=preferencesFixture({})
    local hud=f.roll.Parent.Parent
    local state=f.makeFood('TextLabel','Label',f.makeFood('Frame','panel',hud),'RAID BOSS')
    f.foodButton(hud,'RaidAutoFight','AUTO RAID: ON',340,240)
    f.foodButton(hud,'Gift','PIXELMAS',1740,580)
    f:boot()
    f:button('EVENTS').Activated:Fire()
    f:button('AUTO EVENT  OFF').Activated:Fire()
    f:advance(15)
    assert(table.concat(f.clicks)=='RaidAutoFight',table.concat(f.clicks))
    state.Text='WAVE 15'
    f:advance(15)
    assert(table.concat(f.clicks)=='RaidAutoFightGift',table.concat(f.clicks))
    local root=f.makeFood('Frame','Event',hud)
    f.makeFood('TextLabel','Boss',root,'KRAMPUS')
    f.makeFood('TextLabel','Mode',root,'BLIZZARD')
    local wrap=f.makeFood('Frame','Wrap',root)
    f.makeFood('TextLabel','Title',wrap,'PLAY SOLO')
    f.foodButton(wrap,'SoloHit','',400,770)
    f:advance(12)
    assert(table.concat(f.clicks)=='RaidAutoFightGiftSoloHit',table.concat(f.clicks))
    local toast=f.makeFood('TextLabel','Toast',hud,'LEAVE YOUR CURRENT PARTY FIRST!')
    f:advance(100)
    local msg=f.hub:FindFirstChild('AutoSummon'):FindFirstChild('EventsPage'):FindFirstChild('EventStatus')
    assert(msg.Text:find('Leave current party'),msg.Text)
    assert(#f.clicks==3)
    toast.Visible=false
    f:button('PLAY SOLO').Activated:Fire()
    f:advance(10)
    assert(#f.clicks==4)
    state.Text='RAID BOSS'
    f:advance(15)
    assert(msg.Text=='Event raid running',msg.Text)
end)
print(string.format('%d runtime startup tests passed',tests))
