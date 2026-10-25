
local fs=require("@lune/fs") local roblox=require("@lune/roblox") local process=require("@lune/process")
local IN,OUT=process.args[1],process.args[2]
local g=roblox.deserializePlace(fs.readFile(IN))
local SS=g:GetService("ServerStorage")
local function bail(m) print("ABORT "..m) process.exit(1) end
if SS:FindFirstChild("SOPv464_Removed") then bail("already applied") end
local rig=SS.KitRigs:FindFirstChild("Infinity") or bail("no rig")
local CF=roblox.CFrame
local src={} for _,root in roblox.deserializeModel(fs.readFile("in464.rbxm")) do
  local l=root:GetDescendants() table.insert(l,root) for _,d in l do if d:IsA("MeshPart") then src[d.Name]=d end end end
local old389={} for _,root in roblox.deserializeModel(fs.readFile("/home/user/tab/files/game/infinity-tds/singularity/w/in389.rbxm")) do
  local l=root:GetDescendants() table.insert(l,root) for _,d in l do if d:IsA("MeshPart") then old389[d.Name]=d end end end
-- other users of the old mesh ids anywhere in the place
local OLDIDS={["rbxassetid://107141042996338"]=true,["rbxassetid://101531672835334"]=true,["rbxassetid://118870693812055"]=true}
for _,d in g:GetDescendants() do if d:IsA("MeshPart") then local u=d.MeshContent.Uri if u and OLDIDS[u] then print("user of old mesh: "..d:GetFullName()) end end
  if d:IsA("LuaSourceContainer") then for id in OLDIDS do if d.Source:find(id:sub(14),1,true) then print("script mentions "..id.." "..d:GetFullName()) end end end end
local PROPS={"Anchored","CanCollide","CanTouch","CanQuery","Massless","CastShadow","Locked","CollisionGroup","Transparency","Reflectance","RenderFidelity","Material","Color","DoubleSided","CollisionFidelity"}
local removed=roblox.Instance.new("Folder") removed.Name="SOPv464_Removed" removed.Parent=SS
local MAP={{"Neon_Head","Glow_Head","Head"},{"Neon_HeadCore","Core_Head","Head"},{"Neon_Torso","Glow_Torso","Torso"}}
for _,e in MAP do
  local name,k,boxName=e[1],e[2],e[3]
  local old=rig:FindFirstChild(name) or bail("no "..name)
  local s=src["P464_"..k] or bail("upload lacks "..k)
  local o389=old389["P389_"..k] or bail("389 lacks "..k)
  if old.MeshContent.Uri~=o389.MeshContent.Uri then bail(name.." live mesh is not the v389 one") end
  local m=s:Clone() for _,c in m:GetChildren() do c.Parent=nil end
  m.Name=name
  for _,p in PROPS do local okr,v=pcall(function() return old[p] end) if okr and v~=nil then pcall(function() m[p]=v end) end end
  for an,av in old:GetAttributes() do m:SetAttribute(an,av) end
  m.Size=m.InitialSize/100
  local delta=(s.CFrame.Position-o389.CFrame.Position)/100
  m.CFrame=old.CFrame*CF.new(delta)
  local box=rig[boxName]
  for _,c in old:GetChildren() do c.Parent=m end
  local w=m:FindFirstChild("SkinWeld") or bail("no weld on "..name)
  w.Part0=box w.Part1=m w.C0=box.CFrame:Inverse()*m.CFrame w.C1=CF.new()
  m.Parent=rig old.Parent=removed
  print(name,"mesh",tostring(old.MeshContent.Uri),"->",tostring(m.MeshContent.Uri),"size",tostring(old.Size),"->",tostring(m.Size),"delta",tostring(delta),"children",#m:GetChildren())
end
fs.writeFile(OUT,roblox.serializePlace(g))
print("WROTE",OUT)
