-- Run from repository root with Lua 5.4. No network, game or credentials required.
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
    local env=setmetatable({workspace=workspace,game=game,typeof=type,Instance={new=function(c) return object(c) end},
        task={spawn=function(fn,...) tasks[#tasks+1]={fn=fn,args={...}} end,delay=function(_,fn) tasks[#tasks+1]={fn=fn,args={}} end,defer=function(fn) tasks[#tasks+1]={fn=fn,args={}} end,wait=function() error('Background workers are not run by this startup test') end},
        Color3={fromRGB=function(...) return {...} end,new=function(...) return {...} end},ColorSequence={new=function(...) return {...} end},
        UDim={new=function(...) return {...} end},UDim2={fromOffset=function(x,y) return {X=x,Y=y} end,fromScale=function(x,y) return {X=x,Y=y} end,new=function() return {} end},
        Vector2={new=function(x,y) return {X=x,Y=y} end},Enum=setmetatable({},{__index=function(t,k) local v=setmetatable({},{__index=function(_,n) return k..'.'..n end});rawset(t,k,v);return v end}),
        print=function() end,warn=function() end},{__index=_G})
    env._G=env;env.getgenv=function() return env end;env.loadstring=function(s,n) return load(s,n,'t',env) end
    local f={env=env,pg=pg,ui=ui,tasks=tasks,objects=objects,player=player,http=http,services=services}
    return f
end
local function summonFixture()
    local f = fixture({placeId = 127888232241302})
    local function make(kind, name, parent, text)
        local obj = f.env.Instance.new(kind)
        obj.Name, obj.Parent, obj.Text = name, parent, text or ''
        return obj
    end
    local hud = make('Frame', 'HUD', make('ScreenGui', 'RollBrawl', f.pg))
    f.makeFood=make
    f.services.GuiService = {GetGuiInset = function() return {X=0,Y=58} end}
    return f
end
local function preferencesFixture(files, user)
    local f = summonFixture()
    f.player.UserId = user or 42
    f.env.readfile = function(path) return assert(files[path], 'missing file') end
    f.env.writefile = function(path, value) files[path] = value end
    return f
end
do
 local prefs={}
 local function boot()
  local f=preferencesFixture(prefs)
  return assert(load(read('Games/AnimePixelLegends.lua').."\nsavePreferences();return ui,food,rewards,decode","@APL","t",f.env))()
 end
 local ui,food,rewards,decode=boot()
 assert(ui.itemMinutes==15 and food.minutes==290)
 local path="AnimePixelLegends_42_settings_v1.txt"
 local raw=prefs[path]:gsub(" timing=3",""):gsub("foodMinutes=%d+","foodMinutes=300"):gsub("items=%d+,","items=30,"):gsub("guild=%d+","guild=010"):gsub("kitchen=%d+","kitchen=1900000000"):gsub("rewards=%d,%d+","rewards=1,1900000000")
 local prior=raw:gsub("foodMinutes=300","timing=2 foodMinutes=290")
 local old=decode(prior)
 assert(old.foodMinutes==290 and old.due==1900000000 and old.rewardDue==1900000000)
 assert(decode((prior:gsub("foodMinutes=290","foodMinutes=125"))).foodMinutes==125)
 assert(decode((prior:gsub("timing=2","timing=3"))).foodMinutes==290)
 local migrated=decode(raw)
 assert(migrated.guild=="010" and migrated.due==1899999400 and migrated.rewardDue==1900014400)
 assert(decode((raw:gsub("items=30,","items=0,"))).itemMinutes==0)
 prefs[path]=raw
 ui,food,rewards=boot()
 assert(food.minutes==290 and ui.itemMinutes==15)
 local updated=decode(prefs[path])
 assert(updated.rewardDue==1900014400 and updated.guild=="010")
 assert(decode((prefs[path]:gsub("foodMinutes=290","foodMinutes=125"))).foodMinutes==125)
 print("PASS legacy timing migration, inventory OFF, guild flags and subsequent custom settings")
end
local files={}
local f=preferencesFixture(files)
local ui=assert(load((read('Games/AnimePixelLegends.lua'):gsub("    local function sampleGear%(hud%)","    ui.observeGear=observeGear;ui.readBag=readGear;ui.debugLoad=loadout;local function sampleGear(hud)")).."\nreturn ui","@Games/AnimePixelLegends.lua","t",f.env))()
local m,b=f.makeFood,f.foodButton
local screen=f.pg:FindFirstChild('RollBrawl')
local hud=screen:FindFirstChild('HUD')

local d=ui.debugLoad
local http=f.env.game:GetService("HttpService")
local sent={}
function http:JSONEncode(v)
 if v.account then sent[#sent+1]=v end
 return tostring(v)
end
local function obj(parent,k,attrs)
 local v=m("Frame",k,parent)
 for k,a in pairs(attrs or {}) do v:SetAttribute(k,a) end
 return v
end
local h=obj(obj(hud,"TeamSlots"),"Hero1",{HeroName="Alpha",HeroUID="h1",Level=20,AssetId="123",ATK=200})
ui.guild.finish(27,"Complete")
assert(ui.guild.due==7227 and ui.guild.status.Text:find("120 min",1,true))
ui.guild.finish(27,"Timeout",300)
assert(ui.guild.due==327)
local w=obj(h,"Weapon",{GearSlot=2,GearName="W",Grade="A",QualityPercent=80,Enhancement=4,AssetId="456"})
local bag=obj(hud,"Bag")
obj(bag,"Armor",{GearName="Never"})
obj(h,"Gloves",{GearSlot=1,Empty=true})
obj(obj(hud,"EquippedPets"),"Pet1",{PetName="Test",EquippedSlot=1,EquippedHeroUID="h1"})
obj(obj(hud,"EquippedBeasts"),"Beast2",{BeastName="Beast B",Level=10})
obj(hud,"PetCard",{PetName="Never",Equipped=false})
d.scan(hud,true)
assert(not d.warn and d.dirty.lt and d.dirty.lg and d.dirty.lp and d.dirty.lb)
local team=sent[3].rows
assert(team[1].name=="Alpha" and team[1].stats.ATK==200 and team[1].slot==1)
assert(#sent[4].rows==2 and sent[4].rows[1].owner=="h1" and sent[4].rows[2].level==4 and sent[4].rows[1].empty)
assert(#sent[1].rows==1 and #sent[2].rows==1)
local old=d.dirty.lt
h.Visible=false;d.scan(hud,true);assert(d.cache.lt[1].uid=="h1")
h.Visible=true;h:SetAttribute("HeroUID","h2");d.scan(hud,true);assert(d.dirty.lt~=old)
local function serial(t)
 if type(t)=="string" then return string.format("%q",t) end
 if type(t)~="table" then return tostring(t) end
 local out={}
 if #t>0 then for i,v in ipairs(t) do out[i]=serial(v) end; return "["..table.concat(out,",").."]" end
 for k,v in pairs(t) do out[#out+1]=serial(k)..":"..serial(v) end
 table.sort(out);return "{"..table.concat(out,",").."}"
end
function http:JSONEncode(t) return serial(t) end
d.finishTeam();d.previous={};d.cache.lt=nil
local root=obj(hud,"HeroesWindow")
local hero=obj(obj(root,"TeamSlots"),"Hero2",{HeroName="FINAL MOON FANG",Level=80,HeroUID="hero"})
local icon=m("ImageLabel","FighterImage",hero)
icon.Image="rbxassetid://123";icon.ImageRectOffset={X=30,Y=60};icon.ImageRectSize={X=48,Y=48}
local rare=m("TextLabel","RarityLabel",hero);rare.Text="MYTHIC"
local g={"Weapon","Weapon","GearSlot4","Accessory"}
for i,k in ipairs(g) do obj(hero,k,{GearSlot=({2,1,4,3})[i],GearName=({"Fused Devil Scythe","Twin Devil Claws","Twin Devil Mantle","Twin Soul Pendant"})[i],Grade="S",QualityPercent=91,Enhancement=3}) end
for i,k in ipairs({"Pet","Beast"}) do
 local pet=obj(obj(root,"Equipped"..k.."s"),k.."1",{DisplayName=k.." Test",Level=10,Rarity="Rare"})
 local pic=m("ImageLabel",k.."Image",pet);pic.Image="rbxassetid://"..(100+i)
end
d.scan(root,false)
assert(d.cache.lt[1].slot==2 and d.cache.lt[1].rarity=="MYTHIC" and d.cache.lt[1].rect[2]==60)
assert(#d.cache.lg==2 and d.cache.lg[2].owner=="hero")
for _,g in ipairs(d.cache.lg) do assert(g.gearSlot==1 or g.gearSlot==2) end
assert(d.cache.lp[1].icon=="101" and d.cache.lb[1].icon=="102" and d.cache.lb[1].name=="Beast Test")
d.worn({[{icon="222:0:0",kind="Weapon",item="X"}]="NoSuchHero"})
assert(#d.cache.lg==2)
d.worn({[{icon="222:0:0",kind="Weapon",item="X"}]="FINAL MOON FANG"})
assert(#d.cache.lg==2 and d.cache.lg[1].icon~="222","missing slot must not replace gear")
assert(d.cache.lg[1].ownerSlot==2)
local bagPanel=obj(screen,"Inventory")
m("TextLabel","Header",bagPanel,"BAG 2/100")
m("TextLabel","Tab",bagPanel,"GEAR")
local faces,tiles={},{}
for i=1,2 do
 local tile=obj(bagPanel,"Gear",{GearType="Weapon",GearSlot=3-i,SlotIndex=i})
 tiles[i]=tile
 tile.AbsoluteSize={X=100,Y=100};tile.AbsolutePosition={X=0,Y=0}
 local pct=m("TextLabel","Quality",tile,(76-i).."%")
 pct.AbsoluteSize={X=25,Y=12}
 m("TextLabel","Grade",tile,"A")
 m("TextLabel","Upgrade",tile,"+5")
 local art=m("ImageLabel","GearIcon",tile)
 art.Image="rbxassetid://"..(600+i);art.AbsoluteSize={X=78,Y=78};art.AbsolutePosition={X=10,Y=10}
 local p=m("ImageLabel","Portrait",tile)
 p.Image="https://www.roblox.com/asset/?id=123";p.AbsolutePosition={X=1,Y=65};p.AbsoluteSize={X=25,Y=25}
 p.ImageRectOffset={X=30,Y=60};p.ImageRectSize={X=48,Y=48};faces[i]=p
end
local function join()
 d.observed.lg=nil
 local value,_,n,worn=ui.readBag(bagPanel.Parent,bagPanel.Parent:GetDescendants())
 assert(n==2 and value:find("123:30:60",1,true))
 d.worn(worn)
 return d.cache.lg
end
local r=join()
assert(r[1].gearSlot==2 and r[2].gearSlot==1 and r[1].rank=="A" and r[2].pct==74 and r[1].level==5 and r[1].owner=="hero")
local function fresh()
 d.cache.lg=nil;d.dirty.lg=nil;d.last.lg=nil
 return join() or {}
end
faces[1].ImageRectOffset.X=31
assert(#fresh()==1)
tiles[2]:SetAttribute("EquippedByUID","wrong")
local old=d.cache.lg
assert(join()==old and not d.observed.lg)
assert(#fresh()==0)
tiles[2]:SetAttribute("EquippedByUID","hero")
assert(#fresh()==1)
tiles[2]:SetAttribute("Equipped",false)
assert(#fresh()==0)
tiles[2]:SetAttribute("Equipped",true)
tiles[2]:SetAttribute("EquippedByUID",nil)
d.cache.lt[2]={name="Other",uid="other",icon="123",rect={30,60,48,48},slot=3}
assert(#fresh()==0)
d.cache.lt[2]=nil
tiles[2]:SetAttribute("GearSlot",nil)
assert(#fresh()==0,"bag SlotIndex cannot be used")
assert(#d.unslotted==1 and d.unslotted[1].ownerSlot==2)
tiles[2]:SetAttribute("GearSlot",3)
assert(#fresh()==0 and #d.unslotted==0,"out of range")
tiles[2]:SetAttribute("GearSlot",2)
tiles[2]:SetAttribute("EquippedByUID","hero")
d.cache.lt[1].icon=nil;d.cache.lt[1].rect=nil
assert(#fresh()==1 and d.cache.lt[1].icon=="123" and d.cache.lt[1].rect[2]==60)
tiles[2]:SetAttribute("EquipmentSlot",1)
assert(#fresh()==0,"conflicting slot attributes")
tiles[2]:SetAttribute("EquipmentSlot",nil)
tiles[1]:SetAttribute("GearSlot",2)
faces[1].ImageRectOffset.X=30
assert(#fresh()==0,"two items cannot occupy one slot")
local extra=obj(screen,"Heroes")
local profile=obj(extra,"Profile",{HeroUID="hero",HeroName="FINAL MOON FANG",Level=80,Rarity="Secret"})
local picture=m("ImageLabel","HeroIcon",profile)
picture.Image="rbxassetid://789"
d.cache.lt[1].icon=nil;d.cache.lt[1].rarity=nil
d.scan(extra,false)
assert(d.cache.lt[1].icon=="789" and d.cache.lt[1].rarity=="Secret")
print("PASS full bag, atlas, owner conflicts, unequipped, duplicate portrait, two weapons, UID enrichment")
local tc=obj(root,"TradeTest",{InventoryType="Item",ItemId="egg-8",ItemName="Pet Egg",Owned=true,Quantity=5,Locked=false,Equipped=false,Tradable=true})
d.tradeCard(tc)
local tr=d.trade["Item:egg-8"].row
assert(tr.qty==5 and tr.locked==false and tr.equipped==false and tr.tradable==true)
tc:SetAttribute("IsLocked",true);d.tradeCard(tc)
assert(d.trade["Item:egg-8"].row.locked==nil)
tc:SetAttribute("IsLocked",nil)
tiles[1]:SetAttribute("GearUID","piece-1");tiles[1]:SetAttribute("GearName","Blade")
tiles[1]:SetAttribute("Equipped",false)
d.tradeCard(tiles[1],{face="123"})
assert(d.trade["Gear:piece-1"].row.equipped==true)
local gearA=obj(root,"Gear",{GearUID="g-a",Locked=false,Equipped=false,Tradable=true})
local gearB=obj(root,"Gear",{InstanceUID="g-b",Locked=false,Equipped=false,Tradable=true})
local sample={item="Blade",icon="888:0:0",rank="A",pct=73,level=5}
d.tradeCard(gearA,sample)
d.tradeCard(gearB,{item="Blade",icon="888:0:0",rank="S",pct=91,level=2})
local a,b=d.trade["Gear:g-a"].row,d.trade["Gear:g-b"].row
assert(a.qty==1 and b.qty==1 and a.name==b.name and a.id~=b.id and a.rank=="A" and b.pct==91 and b.level==2)
d.tradeCard(obj(root,"Gear",{GearUID="888"}),sample)
assert(not d.trade["Gear:888"],"asset ID is not a gear UID")
print("PASS individual gear quantity, scanner names, distinct gear IDs and shared artwork")
local tick=1000
f.env.os={clock=function()return tick end,time=function()return 1800000000+tick end}
function http:JSONDecode(x)
 if x=="fixture" then return {v=1,url="https://fixture.firebaseio.com",password=string.rep("a",64),webKey=string.rep("b",20)} end
 return {idToken="test"}
end
function http:UrlEncode(x)return x end
local sentPatches={}
f.env.request=function(req)
 if req.Method=="PATCH" then
  sentPatches[#sentPatches+1]=req.Body
  return {StatusCode=200}
 end
 return {StatusCode=200,Body="test"}
end
ui.vault.Text="fixture";ui.vault.FocusLost:Fire()
f.env.task.spawn=function(fn)fn()end
h.Visible=false
ui.itemMinutes=0
ui.syncVault(root)
assert(#sentPatches==1)
tick=tick+899;ui.syncVault(root);assert(#sentPatches==1)
tick=tick+1;ui.syncVault(root);assert(#sentPatches==2)
for _,k in ipairs({"lt","lg","lp","lb","tv"}) do assert(sentPatches[2]:find("accounts/__"..k.."__42",1,true),k) end
print("PASS Firebase PATCH fixtures at 0s and 900s only")
local function flush()
 tick=tick+1
 ui.syncVault(root)
end
local function assertMode(expect,boss)
 local patch=sentPatches[#sentPatches]
 assert(patch:find('accounts/__pm__42',1,true))
 local plain=patch:gsub('\\','')
 assert(plain:find('"mode":"'..expect..'"',1,true) and plain:find('"boss":"'..boss..'"',1,true),plain:sub(-340))
 assert(not plain:find("password") and not plain:find("Boss Rush"))
end
assertMode("OFF","Arsenal Horror")
ui.solo.bosses[3].control.Activated:Fire()
ui.chooseMain(3)
flush();assertMode("Raid","Twin Devils")
assert(#sentPatches==3 and not sentPatches[3]:find("__lg__"))
ui.rush.phase=2;ui.rush.on=true;flush()
ui.rush.phase=0;ui.rush.gameDue=1800008000;flush()
assert(#sentPatches==3)
ui.solo.bosses[2].control.Activated:Fire();flush()
assertMode("Raid","Siege Golem")
ui.solo.diff.Activated:Fire();flush()
assert(sentPatches[#sentPatches]:find("NORMAL"))
ui.story.set("2-5");ui.chooseMain(1);flush()
assertMode("Story","Siege Golem")
assert(sentPatches[#sentPatches]:find("2%-5"))
local function restart(user)
 local other=preferencesFixture(files,user)
 return assert(load(read('Games/AnimePixelLegends.lua').."\nreturn ui","@Games/AnimePixelLegends.lua","t",other.env))()
end
local restored=restart(42)
assert(restored.mainMode==1 and restored.story.value=="2-5" and restored.solo.index==2 and restored.solo.difficulty==1)
assert(restart(43).mainMode==0)
ui.chooseMain(2);flush();assertMode("Infinity","Siege Golem")
ui.chooseMain(0);flush();assertMode("OFF","Siege Golem")
assert(#sentPatches==8)
ui.chooseMain(0);flush();assert(#sentPatches==8)
print("PASS mode selection, boss switch, difficulty, Rush, OFF, rejoin, account isolation")
-- Simulate legacy allowlist. Check receipts outside pcall, not inside the transport.
do
 local paths={}
 local reject="__pm__"
 f.env.request=function(req)
  if req.Method=="PATCH" then
   paths[#paths+1]=req.Body
   if req.Body:find(reject,1,true) then return {StatusCode=403} end
  end
  return {StatusCode=200,Body="test"}
 end
 ui.observeQty("Blue Gems",100)
 tick=tick+900;ui.syncVault(root)
 assert(#paths>=3 and paths[#paths]:find("accounts/TestPlayer/items/Blue Gems",1,true))
 local n=#paths;flush();assert(#paths==n)
 reject="__tv__";paths={}
 ui.observeQty("Blue Gems",101)
 tick=tick+900;ui.syncVault(root)
 assert(d.dirty.tv and paths[#paths]:find("accounts/TestPlayer/items/Blue Gems",1,true))
 assert(paths[2]:find("__pm__",1,true))
 reject="/items/Ore";paths={}
 local names={"Beast Egg","Pet Egg","Mythic Token","Guild Loot Bag","World Boss Loot Bag","Arena Ticket","Elemental Key","Crest Token","Ore","Large XP Scroll","Medium XP Scroll","Small XP Scroll"}
 for i,name in ipairs(names) do ui.observeQty(name,i) end
 local rows={}
 for i=1,34 do rows[i]={item="Blade",rank="A",pct=80,uid="test"..i,icon="888:0:0"} end
 local function gear()
  for i=1,2 do ui.observeGear(serial({count=34,rows=rows}),34,34,{},rows) end
 end
 tick=tick+900;gear();ui.syncVault(root)
 assert(d.lastGearSync==1800000000+tick and d.inventorySync~=d.lastGearSync and not d.dirty.tv)
 assert(paths[2]:find("/gear",1,true) and not paths[2]:find("/items/",1,true))
 assert(paths[#paths]:find("Beast Egg",1,true) and not paths[#paths]:find("Ore",1,true))
 reject="never-reject-fixture";paths={}
 for i=1,3 do
  if i>1 then for j,name in ipairs(names) do ui.observeQty(name,j) end end
  tick=tick+900;gear();ui.syncVault(root)
  assert(#paths==i and d.inventorySync==1800000000+tick and d.lastGearSync==d.inventorySync)
  assert(paths[i]:find("accounts/TestPlayer/items/Ore",1,true))
  assert(paths[i]:find("history/TestPlayer/",1,true))
  if i==1 then assert(not paths[i]:find("items/Beast Egg",1,true)) end
 end
 print("PASS isolated mode, trade, gear 34 and inventory 12, retained rejects, three cycles")
end
do
 local rows={{item="Blade",rank="A",pct=85,uid="one",level=1},{item="Blade",rank="A",pct=85,uid="two",level=1}}
 local function sample()
  ui.observeGear(serial({count=#rows,rows=rows}),#rows,#rows,{},rows)
 end
 local function cycle()
  tick=tick+900;sample();sample();ui.syncVault(root)
 end
 local calls,login=0,0
 f.env.request=function(req)
  if req.Method=="PATCH" then
   calls=calls+1
   if calls==1 then return {StatusCode=401,Body="Auth token expired"} end
   assert(req.Body:find("accounts/TestPlayer/gear",1,true))
  else login=login+1 end
  return {StatusCode=200,Body="test"}
 end
 cycle();assert(login==2 and calls==2 and not d.pendingAt)
 local first=d.lastSyncedScan
 cycle();assert(d.lastSyncedScan==first+900 and d.pendingAt==nil)
 rows[1].level=2;rows[2].uid="new"
 cycle();assert(d.lastSyncedScan==first+1800)
 f.env.request=function(req)
  if req.Method=="PATCH" and req.Body:find("accounts/TestPlayer/gear",1,true) then return {StatusCode=401,Body="Permission denied"} end
  return {StatusCode=200,Body="test"}
 end
 rows[2]=nil
 ui.observeQty("Ore",123);cycle()
 local stamp=d.pendingAt
 assert(stamp==first+2700 and d.lastSyncedScan==first+1800)
 ui.observeGear(nil)
 f.env.request=function() return {StatusCode=200,Body="test"} end
 tick=tick+900;ui.syncVault(root)
 assert(d.lastSyncedScan==stamp and not d.pendingAt)
 local team=d.cache.lt
 d.cache.lt={{slot=1,name="Example",level=15,observedAt=f.env.os.time()}}
 ui.up.scope=1;ui.up.level=true;ui.up.review(obj(screen,"Blank"))
 assert(ui.up.result.Text:find("1 verified matches"),ui.up.result.Text)
 d.cache.lt=team;ui.up.level=false
 print("PASS same rolls, unchanged scan, upgrade, sale, token renewal and independent gear retry")
end

do
 d.finishTeam();d.previous={};d.cache.lt=nil
 local panel=obj(screen,"HeroesWindow")
 local team=obj(panel,"EquippedTeam")
 local total=m("TextLabel","Total",panel,"TEAM 4/4")
 local cards={}
 for i=1,4 do
  local card=obj(team,"Hero"..i,{HeroUID="test"..i,HeroName="Unit "..i,Level=80})
  m("ImageLabel","HeroIcon",card).Image="rbxassetid://"..(100+i)
  m("TextLabel","Rarity",card,"Rare")
  cards[i]=card
 end
 panel.Visible=false
 d.scan(panel,false)
 assert(d.detected==4 and d.gameCount==4 and d.cache.lt[4].icon=="104" and d.cache.lt[2].rarity)
 local last=d.cache.lt[2].observedAt
 d.finishTeam()
 cards[2].Parent=nil;cards[4].Parent=nil
 d.scan(panel,true)
 local info=d.finishTeam()
 assert(info.sent==4 and info.detected==2 and info.teamSlots[2].status=="Unknown")
 assert(d.cache.lt[2].retained and d.cache.lt[2].observedAt==last and d.cache.lt[4].retained)
 local snapshot=d.cache.lt
 local decode=http.JSONDecode
 function http:JSONDecode(raw) return {account=f.player.Name,rows=snapshot} end
 d.previous=nil;d.cache.lt=nil
 d.scan(panel,true)
 assert(d.cache.lt[4].retained and d.cache.lt[4].name=="Unit 4")
 http.JSONDecode=decode
 d.finishTeam()
 obj(team,"Slot2",{IsEmpty=true});obj(team,"Slot4",{Empty=true})
 d.scan(panel,true)
 assert(d.report[2].status=="Unknown" and d.report[2].reason=="empty contradicts team count")
 d.finishTeam()
 total.Text="TEAM 2/4"
 d.scan(panel,true)
 assert(#d.cache.lt==2 and d.report[2].status=="Empty" and d.report[4].status=="Empty")
 d.finishTeam()
 cards[3]:SetAttribute("HeroUID","test1")
 d.scan(panel,true)
 assert(d.detected==0 and d.report[1].reason=="duplicate UID")
 print("PASS hidden 4/4, partial 2/4, last-known after rejoin, explicit empty and UID conflicts")
end

do
 local panel=obj(screen,"Animals")
 panel.Visible=false
 for i,kind in ipairs({"Pet","Beast"}) do
  local container=obj(panel,"Equipped"..kind.."s")
  local card=obj(container,kind.."1",{Level=12,Rarity="Rare",DisplayName="Active "..kind})
  m("ImageLabel",kind.."Icon",card).Image="rbxassetid://"..(800+i)
  obj(container,kind.."2",{Equipped=false,DisplayName="Inactive"})
 end
 d.scan(panel,false)
 for i,k in ipairs({"lp","lb"}) do
  local rows=d.cache[k]
  assert(#rows==1 and rows[1].active and rows[1].icon==tostring(800+i) and rows[1].level==12 and rows[1].rarity=="Rare")
 end
 print("PASS hidden equipped animals, inactive inventory excluded")
end
do
 local panel=obj(screen,"Inventory")
 local grid=obj(panel,"Grid")
 local names={"Blue Gems","Paid Gems","Beast Egg","Pet Egg","Mythic Token","Guild Loot Bag","World Boss Loot Bag","Arena Ticket","Elemental Key","Crest Token","Ore","Large XP Scroll","Medium XP Scroll","Small XP Scroll"}
 local labels={}
 for i,name in ipairs(names) do
  local card=obj(grid,"Card"..i,{Rarity="Rare"})
  m("TextLabel","Name",card,name:upper())
  labels[i]=m("TextLabel","Quantity",card,"x"..i)
  m("ImageLabel","ItemIcon",card).Image="rbxassetid://"..(800+i)
 end
 local tmp=obj(obj(grid,"Template"),"Card",{ItemName="Ore",Quantity=0})
 local rows=d.scanInventory(panel)
 for i,name in ipairs(names) do
  assert(rows[name] and rows[name].qty==i,name)
  assert(d.inventory[name].icon==tostring(800+i) and d.inventory[name].rarity=="Rare")
 end
 labels[1].Text="0"
 labels[2].Text="?"
 labels[3].Text="X1,250"
 obj(grid,"Duplicate",{ItemName="Ore",Quantity=100})
 rows=d.scanInventory(panel)
 assert(rows["Blue Gems"].qty==0 and not rows["Paid Gems"] and rows["Beast Egg"].qty==1250 and not rows.Ore)
 assert(d.inventory["Paid Gems"].icon=="802")
 print("PASS inventory stacks, missing, zero, duplicate and template")
end
do
 local a=ui.manual
 local main=a.resume.Parent
 local function click(button) button.Activated:Fire() end
 local function advance(dt)
  tick=tick+dt
  return a.paused(tick)
 end
 a.release()
 click(a.resume)
 assert(a.closeAt==tick+300 and a.status.Text==a.small.Text)
 assert(advance(41))
 click(a.status)
 assert(a.closeAt==tick+559)
 f.env.workspace.CurrentCamera.ViewportSize={X=320,Y=240}
 click(main:FindFirstChild("Minimize"))
 assert(a.bar.Visible and not main.Visible and a.scale.Scale*380<=312)
 click(a.small)
 assert(a.closeAt==tick+859 and a.small.Text==a.status.Text)
 click(a.bar:FindFirstChild("Restore"))
 assert(main.Visible and not a.bar.Visible and a.closeAt==tick+859)
 click(a.resume)
 assert(not a.paused(tick) and a.small.Text=="AUTO MODE")
 click(main:FindFirstChild("Minimize"))
 local close=m("TextButton","Close",obj(screen,"BagPanel"),"X")
 click(a.toggle)
 assert(a.window==close and a.closeAt==tick+300)
 click(a.small)
 close.Visible=false
 assert(advance(1) and a.untilAt==tick+3)
 assert(advance(2))
 close.Visible=true
 assert(advance(1) and a.window==close and a.closeAt==tick+596)
 close.Visible=false
 assert(advance(1) and advance(2.99) and not advance(.02))
 click(a.toggle)
 assert(advance(299) and not advance(1))
 click(a.toggle)
 click(a.toggle)
 assert(not a.shown and not a.small.Interactable)
 print("PASS Manual shared buttons, time, resize, menu reopen, idle and expiry")
end

-- VIP tests replace only hit testing and input focus in the isolated client.
do
 local prefs={}
 local function boot()
  local z=preferencesFixture(prefs)
  local source=read("Games/AnimePixelLegends.lua"):gsub("local function overButton%(button, x, y%)","local function overButton(button,x,y) if button then return true end")
  source=source:gsub("local function inputBusy%(forFood%)","local function inputBusy(forFood) if forFood then return false end")
  source=source:gsub("    local function endRewards%(run,root%)","    rewards.finishTest=finishRewards;local function endRewards(run,root)")
  local r,h,u=assert(load(source.."\nreturn rewards,history,ui","@VIP","t",z.env))()
  return r,h,u,z
 end
 local r,h,u,z=boot()
 assert(r.vip)
 r.vipButton.Activated:Fire()
 r,h,u,z=boot()
 assert(not r.vip)
 r.vipButton.Activated:Fire()
 r,h,u,z=boot()
 assert(r.vip)
 local screen=z.pg:FindFirstChild("RollBrawl")
 local function node(kind,name,parent,label)
  local v=z.makeFood(kind,name,parent,label)
  v.AbsoluteSize={X=100,Y=30};v.AbsolutePosition={X=0,Y=0}
  return v
 end
 local open=node("TextButton","Shop",screen,"SHOP")
 local root=node("Frame","Store",screen)
 node("TextLabel","Title",root,"SHOP")
 local bundles=node("TextButton","Bundles",root,"BUNDLES")
 node("TextButton","Gems",root,"SUPER GEMS")
 node("TextButton","Passes",root,"GAMEPASSES")
 local purchase=node("TextButton","Purchase",root,"R$ 1,599\n+1,599 VIP XP")
 node("TextButton","Gift",root,"GIFT")
 local x=node("TextButton","Close",root,"X")
 local strip=node("Frame","Progress",root)
 node("TextLabel","Heading",strip,"VIP PROGRESS")
 node("TextLabel","Currency",strip,"SUPER GEMS")
 node("TextButton","Details",strip,"DETAILS")
 local claim=node("TextButton","Collect",strip,"")
 local calls,bad=0,0
 z.env.firesignal=function(signal)
  if signal==open.Activated then root.Visible=true
  elseif signal==bundles.Activated then return
  elseif signal==x.Activated then root.Visible=false
  elseif signal==claim.Activated then calls=calls+1
  else bad=bad+1 end
 end
 local function scenario(text,result,confirm)
  claim.Text=text
  root.Visible=false
  local run={limit=8}
  r.run=run
  for t=0,12 do
   if not r.run then break end
   r.vipTick(run,screen,t)
   if run.sent and confirm then claim.Text="CLAIMED" end
  end
  assert(not root.Visible and not r.run and bad==0)
  assert(h[#h]:find(result,1,true),h[#h])
 end
 scenario("CLAIM\n+75 VIP XP","+75 claimed",true)
 scenario("CLAIM +1,250 VIP XP","+1250 claimed",true)
 scenario("CLAIM +50 VIP XP","Claim unconfirmed")
 assert(calls==3)
 for _,t in ipairs({"CLAIMED","R$ 1,599 +1,599 VIP XP","GIFT","BUY","CLAIM +0 VIP XP","CLAIM +75 VIP XP R$ 99"}) do
  scenario(t,"Not available")
 end
 claim.Interactable=false
 scenario("CLAIM +75 VIP XP","Not available")
 claim.Interactable=true
 claim:SetAttribute("ProductId",42)
 scenario("CLAIM +75 VIP XP","Not available")
 assert(calls==3 and bad==0)
 local now=os.time()
 r.finishTest({vipDue=true,collect=true,checked=3})
 assert(r.due>=now+18000 and r.due<=os.time()+18000 and r.run.vipPhase)
 u.manual.resume.Activated:Fire()
 assert(r.run.interrupted)
 r.vipTick(r.run,screen,os.clock())
 assert(not r.run and not root.Visible and calls==3)
 u.manual.resume.Activated:Fire()
 local due=r.due
 r.finishTest({codes={},checked=0})
 assert(not r.run and r.due==due)
 r.vipButton.Activated:Fire()
 r.finishTest({vipDue=true,collect=true,checked=3})
 assert(not r.run)
 print("PASS VIP shared 5h deadline, Manual interruption, codes-only cycle and OFF")
 print("PASS VIP opt-out/rejoin, exact free claim, variable amount, ambiguous result, locked and paid controls")
end
do
 local panel=obj(screen,"Bag")
 local first=obj(panel,"Item",{ItemName="Guild Loot Bag",Quantity=0})
 local detail=obj(panel,"Detail",{ItemName="Guild Loot Bag",Quantity=0})
 local icon=m("ImageLabel","ItemSprite",first)
 icon.Image="rbxassetid://1485"
 local rows=d.scanInventory(panel)
 assert(rows["Guild Loot Bag"].qty==0 and d.inventory["Guild Loot Bag"].icon=="1485")
 icon.Image=""
 detail:SetAttribute("Quantity",2)
 assert(not d.scanInventory(panel)["Guild Loot Bag"])
 assert(d.inventory["Guild Loot Bag"].icon=="1485")
 local stack=obj(panel,"Stack",{ItemName="Arena Ticket"})
 m("ImageLabel","ItemIcon",stack).Image="rbxassetid://9876"
 assert(not d.scanInventory(panel)["Arena Ticket"] and d.inventory["Arena Ticket"].icon=="9876")
 local seen={}
 local denied=true
 f.env.request=function(req)
  if req.Method=="PATCH" then
   seen[#seen+1]=req.Body
   if denied then return {StatusCode=401,Body='{"error":"Permission denied"}'} end
  end
  return {StatusCode=200,Body="test"}
 end
 tick=tick+900;ui.syncVault(root)
 assert(#seen>0 and table.concat(seen):find("accounts/TestPlayer/items/Guild Loot Bag",1,true))
 denied=false;seen={}
 tick=tick+900;ui.syncVault(root)
 assert(#seen>0 and seen[#seen]:find("accounts/TestPlayer/items/Guild Loot Bag",1,true))
 print("PASS inventory duplicate detail, zero, conflict, missing image/count, 401 pending retry")
end

do
 local z=preferencesFixture({})
 local src=read("Games/AnimePixelLegends.lua"):gsub("local function overButton%(button, x, y%)","local function overButton(button,x,y) if button then return true end")
 src=src:gsub("local function inputBusy%(forFood%)","local function inputBusy(forFood) if forFood then return false end")
 local app,logs=assert(load(src.."\nreturn ui,history","@Receipt","t",z.env))()
 local root=z.pg:FindFirstChild("RollBrawl")
 local make=z.makeFood
 local back=make("Frame","Background",root)
 make("TextLabel","Event",back,"PIXELMAS")
 make("TextButton","Other",back,"NICE!")
 local panel=make("Frame","Receipt",root)
 local title=make("TextLabel","Title",panel,"TRADE COMPLETE!")
 z.pg.DescendantAdded:Fire(title)
 local caption=make("TextLabel","Message",panel,"YOU GOT:")
 make("TextLabel","Gift",panel,"NOTHING (A GIFT FROM YOU!)")
 local nice=make("ImageButton","Ok",panel)
 nice.AbsoluteSize={X=80,Y=22};nice.AbsolutePosition={X=4,Y=6}
 make("TextLabel","Caption",nice,"NICE!")
 local clicks=0
 z.env.firesignal=function(signal)
  assert(signal==nice.Activated)
  clicks=clicks+1
 end
 title.Text="CONFIRM TRADE"
 assert(not app.tradeReceipt(1))
 title.Text="TRADE COMPLETE!"
 caption.Visible=false
 assert(not app.tradeReceipt(2))
 caption.Visible=true
 local duplicate=make("TextButton","Duplicate",panel,"NICE!")
 assert(not app.tradeReceipt(3))
 duplicate.Visible=false
 app.manual.shown=true
 app.tradeReceipt(4)
 assert(clicks==0)
 app.manual.shown=false
 assert(app.tradeReceipt(5) and clicks==1 and logs[#logs]:find("requested"))
 assert(app.tradeReceipt(5.1) and clicks==1)
 panel.Visible=false
 assert(not app.tradeReceipt(6) and logs[#logs]:find("Receipt closed") and back.Visible)
 panel.Visible=true
 for t=7,14 do assert(app.tradeReceipt(t)) end
 assert(clicks==4 and logs[#logs]:find("unconfirmed"))
 print("PASS trade receipt, gift, nested NICE, duplicate, Manual, close verification and retry bound")
end

do
 local z=preferencesFixture({})
 local src=read("Games/AnimePixelLegends.lua"):gsub("local function overButton%(button, x, y%)","local function overButton(button,x,y) if button then return true end")
 src=src:gsub("local function inputBusy%(forFood%)","local function inputBusy(forFood) if forFood then return false end")
 local app=assert(load(src.."\nreturn ui","@Bag","t",z.env))()
 local a=app.manual
 local root=z.pg:FindFirstChild("RollBrawl")
 local make=z.makeFood
 local panel=make("Frame","InventoryWindow",root)
 make("TextLabel","Title",panel,"BAG")
 make("TextButton","Tab",panel,"ALL")
 make("TextButton","Eggs",panel,"EGGS & BAGS")
 make("TextButton","Hatch",panel,"HATCH 10")
 make("TextButton","Other",root,"X")
 local x=make("ImageButton","CloseBag",panel)
 x.AbsoluteSize={X=40,Y=40};x.AbsolutePosition={X=8,Y=8}
 local calls=0
 z.env.firesignal=function(signal) assert(signal==x.Activated);calls=calls+1 end
 for i,b in ipairs({a.resume,a.toggle}) do
  if i==2 then a.resume.Parent:FindFirstChild("Minimize").Activated:Fire() end
  panel.Visible=true
  b.Activated:Fire();b.Activated:Fire()
  local now=os.clock()
  assert(a.shown and a.paused(now) and calls==i)
  assert(a.paused(now+0.5) and calls==i)
  panel.Visible=false
  assert(not a.paused(now+1) and a.small.Text=="AUTO MODE")
 end
 panel.Visible=true
 local extra=make("TextButton","Another",panel,"X")
 a.toggle.Activated:Fire()
 assert(a.paused(a.closeAt))
 local now=a.closeAt
 assert(a.paused(now+1) and calls==2)
 assert(a.paused(now+7) and a.shown and a.bag.failed)
 extra.Visible=false
 a.toggle.Activated:Fire()
 assert(a.paused(os.clock()) and calls==3)
 panel.Visible=false
 assert(not a.paused(os.clock()))
 print("PASS BAG resume: full, mini, timeout, duplicate X, no Hatch, retry and confirmed closure")
end

do
 local store={}
 local function boot()
  local f=preferencesFixture(store)
  local u=assert(load(read('Games/AnimePixelLegends.lua').."\nreturn ui.up","@Upgrade","t",f.env))()
  return u,f
 end
 local u,f=boot()
 assert(not u.level and not u.awaken and u.minutes==15 and u.scope==1)
 u.tab.Activated:Fire()
 assert(u.view.Visible)
 u.autoLevel.Activated:Fire();u.autoAwaken.Activated:Fire();u.Small.Activated:Fire()
 u.reserve.Text="5";u.reserve.FocusLost:Fire()
 u.interval.Text="17";u.interval.FocusLost:Fire()
 u,f=boot()
 assert(u.level and u.awaken and u.allow[1] and not u.allow[2] and u.keep==5 and u.minutes==17 and u.view.Visible)
 local screen=f.pg:FindFirstChild("RollBrawl")
 local make=f.makeFood
 local modal=make("Frame","LevelPanel",screen)
 make("TextLabel","Title",modal,"ASHEN KNIGHT COMMANDER")
 make("TextLabel","Level",modal,"LV 1 / 60")
 make("TextLabel","Bar",modal,"0 / 30 XP")
 local stack=make("Frame","Stack",modal)
 make("TextLabel","Name",stack,"SMALL XP SCROLL")
 make("TextLabel","Gain",stack,"+300 XP")
 local stock=make("TextLabel","Count",stack,"YOU HAVE 9,999")
 local clicks=0
 make("TextButton","Spend",stack,"USE 1").Activated:Connect(function() clicks=clicks+1 end)
 u.check(20)
 assert(u.due==1040 and u.result.Text:find("Equipped status"),u.result.Text)
 u.filter.Activated:Fire()
 u.check(21);assert(u.result.Text:find("Rarity missing"))
 u.filter.Activated:Fire()
 u.check(22);assert(u.result.Text:find("Small x1"),u.result.Text)
 stock.Text="YOU HAVE 5";u.check(23);assert(u.result.Text:find("Insufficient"))
 modal.Visible=false
 local detail=make("Frame","Hero",screen)
 make("TextLabel","HeroName",detail,"SORCERER KING")
 make("TextLabel","Level",detail,"Lv.60 / 60")
 make("TextLabel","Title",detail,"AWAKENING")
 make("TextLabel","Requirement",detail,"LEVEL 60/60")
 local medal=make("TextLabel","Medal",detail,"MEDAL 1/1")
 local awaken=make("TextButton","Awaken",detail,"AWAKEN")
 awaken.Active=true;awaken.Interactable=true
 awaken.Activated:Connect(function() clicks=clicks+1 end)
 u.check(24);assert(u.result.Text:find("Review all costs"),u.result.Text)
 medal.Text="MEDAL 0/1";u.check(25);assert(u.result.Text:find("Not ready"))
 assert(u.plan({lv=70,cap=95,need=301,Small={xp=300,have=7}}):find("Small x2"))
 detail.Visible=false
 local card=make("Frame","Unit",screen)
 for k,v in pairs({HeroUID="A",HeroName="Alpha",Rarity="Mythic",Level=20,MaxLevel=65,Equipped=true}) do card:SetAttribute(k,v) end
 u.scope=2;u.rarity="MYTHIC"
 u.tick(screen:FindFirstChild("HUD"),2000)
 assert(u.result.Text:find("1 verified matches") and u.due==3020,u.result.Text)
 u.tick(screen:FindFirstChild("HUD"),2012)
 assert(u.due==3020)
 u.check(2015);assert(u.due==3020)
 u.busy=true;u.check(3030);assert(u.due==3020);u.busy=false
 assert(clicks==0)
 print("PASS Upgrade review defaults, persistence, reserve, scope, dynamic XP and cap, medals, no spending")
end
-- Rush entry failure must release the main mode without starting the 65m clock.
do
 local z=preferencesFixture({})
 local source=read("Games/AnimePixelLegends.lua"):gsub(
  "    function rush.entryFailed%(req,now,reason%)",
  "    ui.testRushReady=rushReady;ui.testRemaining=remaining;function rush.entryFailed(req,now,reason)")
 local u=assert(load(source.."\nreturn ui","@RushRetry","t",z.env))()
 z.ui.IsMouseButtonPressed=function()return false end
 local t=1000
 z.env.os={clock=function()return t end,time=function()return 1800000000+t end}
 u.rush.on=true;u.rush.phase=0;u.rush.last=0;u.rush.gameDue=0
 u.chooseMain(3)
 assert(u.testRushReady(t))
 local req={mode=u.modes[4],auto=true,opened=true,nextAt=0,untilAt=t}
 u.request=req;u.playTick(t)
 assert(not u.request and u.rush.retry==t+300 and u.rush.phase==0)
 assert(u.rush.last==0 and u.testRemaining()==0 and u.rush.cleanup)
 local hud=z.pg:FindFirstChild("RollBrawl"):FindFirstChild("HUD")
 u.rush.cleanEntry(hud,t)
 assert(not u.rush.cleanup,"empty navigation restored")
 assert(not u.testRushReady(t+299) and not u.testRushReady(t+300))
 u.nav.confirm("Raid",{},"Raid HUD")
 assert(u.testRushReady(t+300))
 -- Main Raid must be able to queue while Rush is cooling down.
 local panel=z.makeFood("Frame","panel",hud)
 z.makeFood("TextLabel","Label",panel,"WAVE 1")
 u.solo.repeatMode=1;u.solo.pending=true;u.solo.after=0
 u.rush.queue(hud,t+1,false)
 assert(not u.request,"Rush must not open navigation during retry")
 u.solo.queue(hud,t+1,false)
 assert(u.request and u.request.mode==u.modes[3] and u.request.solo,
  "main Raid must queue during Rush retry")
 u.request=nil
 -- A normal completed Rush cooldown remains independent.
 u.rush.last=1800000000+t
 assert(u.testRemaining()==65*60 and not u.testRushReady(t+300))
 print("PASS Rush entry timeout, navigation restore, 300s retry and independent 65m cooldown")
end

-- Navigation leases, cross-system recovery, per-system retry and manual handoff.
do
 local z=preferencesFixture({})
 z.ui.IsMouseButtonPressed=function()return false end
 local u=assert(load(read("Games/AnimePixelLegends.lua").."\nreturn ui,food","@Navigation","t",z.env))
 local v,food=u()
 local n=v.nav
 local raid,bag,guild={},{},{}
 assert(n.allow("Raid",raid,"PLAY",100))
 assert(not n.allow("Food",bag,"BAG",100))
 assert(n.once(raid,bag,"PLAY"))
 n.sent(raid,bag,"PLAY")
 assert(not n.once(raid,bag,"PLAY"))
 n.failed("Raid",raid,"timeout",110)
 assert(n.streak==1 and n.retry.Raid==170 and not n.token)
 assert(n.allow("Food",bag,"BAG",170))
 n.failed("Food",bag,"timeout",171)
 assert(n.allow("Guild",guild,"Boss",231))
 n.failed("Guild",guild,"timeout",232)
 assert(n.streak==3 and n.untilAt==292)
 assert(not n.allow("Raid",{}, "PLAY",291))
 assert(n.allow("Raid",{}, "PLAY",292))
 n.release(n.token)
 n.failed("Food",{},"timeout",300)
 n.failed("Food",{},"timeout",360)
 assert(n.retry.Food==660,"third Food timeout backs off for five minutes")
 n.failed("Guild",{},"timeout",420)
 assert(n.streak==6 and n.warned)
 n.confirm("Raid",nil,"Raid HUD")
 assert(n.streak==0)
 local req={auto=true,solo=true}
 v.request=req
 assert(n.allow("Raid",req,"PLAY",500))
 n.reconcile(501,req,food,true)
 assert(not n.token and not v.request)
 v.chooseMain(3)
 n.reconcile(502,nil,food,true)
 n.reconcile(505,nil,food,false)
 assert(n.resumeMain and v.solo.pending)
 n.confirm("Raid",nil,"Raid HUD")
 assert(not n.resumeMain)
 print("PASS navigation ownership, no duplicate sends, recovery, Food backoff, warning and manual release")
end
-- Exercise the actual shared Play path against a simulated game UI.
do
 local z=preferencesFixture({})
 z.ui.IsMouseButtonPressed=function()return false end
 local t=1000
 z.env.os={clock=function()return t end,time=function()return 1800000000+t end}
 local src=read("Games/AnimePixelLegends.lua"):gsub(
  "local function overButton%(button, x, y%)","local function overButton(button,x,y) if button then return true end")
 local u=assert(load(src.."\nreturn ui","@RaidNavigation","t",z.env))()
 local screen=z.pg:FindFirstChild("RollBrawl")
 local hud=screen:FindFirstChild("HUD")
 local function node(kind,name,parent,txt)
  local v=z.makeFood(kind,name,parent,txt)
  v.AbsoluteSize={X=100,Y=30};v.AbsolutePosition={X=0,Y=0}
  return v
 end
 local panel=node("Frame","panel",hud)
 local state=node("TextLabel","Label",panel,"WAVE 1")
 local menuBar=node("Frame","Menu",hud)
 local open=node("TextButton","Tab_play",menuBar,"PLAY")
 local menu=node("Frame","PlayMenu",screen)
 local card=node("Frame","RaidCard",menu)
 node("TextLabel","Title",card,"RAIDS")
 local view=node("TextButton","View",card,"VIEW BOSSES")
 local rushCard=node("Frame","RushCard",menu)
 node("TextLabel","Title",rushCard,"BOSS RUSH")
 local rushBtn=node("TextButton","Rush",rushCard,"START A RUSH")
 local detail=node("Frame","RaidDetail",screen)
 node("TextLabel","Boss",detail,u.solo.bosses[u.solo.index][1])
 node("TextLabel","Difficulty",detail,"DIFFICULTY")
 node("TextButton","Auto",detail,"AUTO RAID: ON")
 local solo=node("TextButton","Solo",detail,"PLAY SOLO")
 menu.Visible=false;detail.Visible=false
 local clicks={}
 z.env.firesignal=function(sig)
  clicks[#clicks+1]=sig
  if sig==open.Activated then menu.Visible=true
  elseif sig==view.Activated then menu.Visible=false;detail.Visible=true
  elseif sig==solo.Activated then detail.Visible=false;state.Text="RAID BOSS"
  elseif sig==rushBtn.Activated then error("Rush must not start during retry") end
 end
 u.rush.on=false;u.event.auto=false;u.event.once=false;u.event.active=false;u.event.transfer=nil
 u.chooseMain(3);u.solo.repeatMode=1
 local function advance(count)
  for i=1,count do
   t=t+0.5
   if u.request then u.playTick(t) end
  end
 end
 u.solo.queue(hud,t,false)
 assert(u.request and u.request.solo)
 advance(10)
 assert(not u.request and state.Text=="RAID BOSS")
 assert(#clicks==3 and clicks[1]==open.Activated and clicks[2]==view.Activated and clicks[3]==solo.Activated)
 -- A failed Rush releases navigation and does not block the next Raid.
 state.Text="WAVE 1";u.rush.on=true
 local req={mode=u.modes[4],auto=true,opened=true,nextAt=0,untilAt=t}
 u.request=req;u.playTick(t)
 assert(not u.request and u.rush.retry==t+300)
 u.rush.cleanEntry(hud,t)
 u.solo.pending=true;u.solo.after=0
 u.solo.queue(hud,t+1,false)
 assert(u.request and u.request.solo)
 advance(10)
 assert(not u.request and state.Text=="RAID BOSS")
 -- Activated was dispatched but the game only responds to the button's
 -- click signal. The fallback must be sent once, then verify the menu.
 state.Text="WAVE 1";u.rush.on=true;u.solo.pending=true;u.solo.after=0
 u.nav.resumeMain=true;u.event.auto=true;u.event.after=0
 local fallback=0
 z.env.firesignal=function(sig)
  if sig==open.MouseButton1Click then fallback=fallback+1;menu.Visible=true
  elseif sig==view.Activated then menu.Visible=false;detail.Visible=true
  elseif sig==solo.Activated then detail.Visible=false;state.Text="RAID BOSS" end
 end
 u.solo.queue(hud,t,false)
 assert(u.request and u.request.solo)
 local pending=u.request
 advance(6)
 assert(pending.playDiagStage==1,"capture UI evidence while PLAY is unconfirmed")
 advance(17)
 assert(fallback==1 and not u.request and state.Text=="RAID BOSS" and not u.nav.resumeMain,
  "one fallback signal must lead to confirmed Raid before optional queues")
 -- A pre-existing card retry must survive the shared duplicate-send guard.
 state.Text="WAVE 1";u.event.auto=false
 u.nav.retry.Raid=nil;u.nav.untilAt=0;u.nav.streak=0;u.nav.resumeMain=nil
 u.solo.pending=true;u.solo.after=0
 local cardSends=0
 local original=z.env.firesignal
 z.env.firesignal=function(sig)
  if sig==open.Activated then menu.Visible=true
  elseif sig==view.Activated then
   cardSends=cardSends+1
   if cardSends==2 then menu.Visible=false;detail.Visible=true end
  elseif sig==solo.Activated then detail.Visible=false;state.Text="RAID BOSS" end
 end
 u.solo.queue(hud,t,false)
 assert(u.request and u.request.solo)
 advance(40)
 assert(cardSends==2 and not u.request and state.Text=="RAID BOSS",
  "existing card retry must not be suppressed by nav.once: "..cardSends.." state="..state.Text.." pending="..tostring(u.request))
 z.env.firesignal=original
 -- Reproduce the live probe: Activated listeners exist, click listeners do not.
 state.Text="WAVE 1";u.event.auto=false
 u.nav.retry.Raid=nil;u.nav.untilAt=0;u.nav.streak=0;u.nav.resumeMain=nil
 u.solo.pending=true;u.solo.after=0
 z.env.getconnections=function(sig)
  if sig==open.Activated then return {{Connected=true},{Connected=true}} end
  return {}
 end
 local sentClick=0
 z.env.firesignal=function(sig) if sig==open.MouseButton1Click then sentClick=sentClick+1 end end
 u.solo.queue(hud,t,false)
 assert(u.request and u.request.solo)
 local failed=u.request
 advance(30)
 assert(failed.playNoClickHandler and sentClick==0 and not u.request)
 assert(u.nav.retry.Raid>=t+290,"unconfirmed PLAY must back off")
 print("PASS unconfirmed PLAY without click handlers skips fallback and backs off")
 print("PASS simulated Raid PLAY > View Bosses > Play Solo, Rush timeout and bounded PLAY signal fallback")
end
-- Hit testing must ignore decorative labels while preserving real blockers.
do
 local z=preferencesFixture({})
 local src=read("Games/AnimePixelLegends.lua"):gsub(
  "local welcome = {untilTime","ui.testOverButton=overButton;local welcome = {untilTime")
 local u=assert(load(src.."\nreturn ui","@HitTest","t",z.env))()
 local screen=z.pg:FindFirstChild("RollBrawl")
 local hud=screen:FindFirstChild("HUD")
 local function node(kind,name,parent)
  local v=z.makeFood(kind,name,parent,"")
  v.Active=false;v.BackgroundTransparency=0
  return v
 end
 local wrapper=node("Frame","Menu",hud)
 local play=node("TextButton","Tab_play",wrapper)
 play.Active=true
 local label=node("TextLabel","TextLabel",wrapper)
 local modal=node("Frame","Modal",screen)
 local other=node("TextButton","Other",screen)
 other.Active=true
 local hits={}
 function z.pg:GetGuiObjectsAtPosition() return hits end
 hits={label,wrapper,play}
 assert(u.testOverButton(play,10,10),"inactive label and ancestor should not block")
 label.Active=true
 hits={label,play}
 local ok,block=u.testOverButton(play,10,10)
 assert(not ok and block==label,"active label remains a blocker")
 label.Active=false
 hits={modal,play}
 ok,block=u.testOverButton(play,10,10)
 assert(not ok and block==modal,"unrelated modal remains a blocker")
 hits={other,play}
 ok,block=u.testOverButton(play,10,10)
 assert(not ok and block==other,"another button remains a blocker")
 hits={label}
 assert(not u.testOverButton(play,10,10),"target must be present in hit test")
 print("PASS navigation hit test: decoration, ancestor, active overlay, modal and missing target")
end
-- Resolve only an unambiguous child with observable button handlers.
do
 local z=preferencesFixture({})
 local u=assert(load(read("Games/AnimePixelLegends.lua").."\nreturn ui","@ButtonProbe","t",z.env))()
 local hud=z.pg:FindFirstChild("RollBrawl"):FindFirstChild("HUD")
 local root=z.makeFood("ImageButton","Tab_play",hud)
 local child=z.makeFood("ImageButton","Inner",root)
 local other=z.makeFood("TextButton","Other",root)
 local handlers={}
 z.env.getconnections=function(signal) return handlers[signal] or {} end
 handlers[child.Activated]={{Connected=true,Enabled=true}}
 assert(u.nav.resolveButton(root)==child)
 handlers[other.MouseButton1Click]={{Connected=true,Enabled=true}}
 assert(u.nav.resolveButton(root)==root,"ambiguous children must not be selected")
 handlers[root.InputBegan]={{Connected=true,Enabled=true}}
 assert(u.nav.resolveButton(root)==root,"keep parent with input handler")
 z.env.getconnections=nil
 assert(u.nav.resolveButton(root)==root,"unsupported inspection preserves existing behavior")
 print("PASS button metadata probe: unique child, ambiguity, parent and unavailable API")
end
