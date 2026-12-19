-- Exercise the actual Vault readers against a small visible Roblox GUI model.
local f=assert(io.open('Games/AnimePixelLegends.lua'))
local src=f:read('*a');f:close()
local reader=assert(src:match('(local function imageKey.-)local function sampleEggs'))
local env=setmetatable({key='test',log=function() end,isVisible=function(v)return not v.hidden end,
 visibleText=function(v)if not v.hidden then return v.ContentText or v.Text end end,
 scanText=function()return {{t='GEAR'}} end,
 game={GetService=function()return {JSONEncode=function(_,v)return v end} end}}, {__index=_G})
local inspect,readBag,canonical=assert(load(reader..' return inspectEquipment,readGear,canonical','gear','t',env))()
local function node(parent,kind,name,text,x,y,w,h)
 local o={Parent=parent,Name=name,Text=text,children={},AbsoluteSize={X=w or 100,Y=h or 100},AbsolutePosition={X=x or 0,Y=y or 0},ImageRectSize={X=0,Y=0},ImageRectOffset={X=0,Y=0}}
 function o:IsDescendantOf(v)return self.Parent==v or (self.Parent and self.Parent:IsDescendantOf(v)) end
 function o:GetAttribute()end
 function o:IsA(k)return k==kind or k=='GuiObject' end
 function o:GetDescendants()
  local out={}
  for _,v in ipairs(self.children) do
   table.insert(out,v)
   for _,c in ipairs(v:GetDescendants())do table.insert(out,c) end
  end
  return out
 end
 if parent then table.insert(parent.children,o) end
 return o
end
local screen=node(nil,'ScreenGui','screen')
local panel=node(screen,'Frame','popup',nil,0,0,800,840)
node(panel,'TextLabel','Header','EQUIPMENT',200,10)
local caption=node(panel,'TextLabel','Title','GLACIER LEASH',210,140)
caption.ContentText='สายจูงธารน้ำแข็ง'
node(panel,'TextLabel','Stats','STATS: EVERY DROP',40,300)
local art=node(panel,'ImageLabel','Icon',nil,45,110,140,140)
art.Image='rbxassetid://765'
inspect(screen)
local bag=node(screen,'Frame','Inventory')
node(bag,'TextLabel','Count','BAG 1/50')
local tile=node(bag,'Frame','GearCard')
node(tile,'TextLabel','Label','78%',0,0,28,18)
node(tile,'TextLabel','Rank','S',0,0,20,18)
local icon=node(tile,'ImageLabel','Icon')
icon.Image=art.Image
local function row() return readBag(screen).rows[1] end
assert(row().item=='Glacier Leash' and row().pct==78)
icon.Image='rbxassetid://777'
assert(row().item==nil)
local label=node(tile,'TextLabel','Generic','<b>Arsenal Horror’s Maw</b> +8')
assert(row().item=="Arsenal Horror's Maw")
label.hidden=true
assert(row().item=="Arsenal Horror's Maw")
label.hidden=false
label.Text='Frostbite Katana'
assert(row().item=='Frostbite Katana')
label.hidden=true
assert(row().item==nil)
local names={"Arsenal Horror's Maw","Arsenal Horror Rifle","Arsenal Horror Heart","Frostbite Katana","Staff of Seven Jewels","Fused Devil Scythe","Frostfire Bow","Twin Devil Claws","Twin Devil Mantle","Twin Soul Pendant","Glacier Leash"}
for _,n in ipairs(names)do assert(canonical(n:upper())==n,n) end
assert(not canonical('Arsenal Horror'))
print('Gear names, translated popup, unknown IDs and conflicting icons passed')
