
local SS=game:GetService("ServerStorage"); local CP=game:GetService("ContentProvider")
local rig=SS.KitRigs:FindFirstChild("Seraph"); assert(rig,"no Seraph rig")
local c=rig:Clone(); c.Parent=workspace; c:PivotTo(CFrame.new(0,50,0))
local ids={} local st={}
for _,d in c:GetDescendants() do
  if d:IsA("MeshPart") then table.insert(ids,d.MeshId); if d.TextureID~="" then table.insert(ids,d.TextureID) end end
  if d:IsA("SurfaceAppearance") then table.insert(ids,"rbxassetid://102344247468695") end
  if d:IsA("ParticleEmitter") then table.insert(ids,d.Texture) end
end
CP:PreloadAsync(ids,function(id,status) st[id]=status.Name end)
local bad=0 for id,s in st do if s~="Success" then bad+=1 print("ASSET",id,s) end end
local out={}
for _,d in c:GetChildren() do if d:IsA("MeshPart") then
  local w=d:FindFirstChildOfClass("WeldConstraint")
  table.insert(out,string.format("%s mesh=%s welded=%s",d.Name,tostring(d.MeshSize),tostring(w and w.Active)))
end end
print("assets",#ids,"notSuccess",bad)
for _,l in out do print(l) end
print("SeraphMesh left", SS.KitAvatarMeshes:FindFirstChild("Seraph_Mesh")~=nil)
return bad
