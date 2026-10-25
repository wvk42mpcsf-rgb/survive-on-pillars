local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local serde=require("@lune/serde")
local tools=roblox.deserializeModel(fs.readFile("/home/user/tab/files/game/night/modules/ItemsV2/ItemsV2-Tools-mesh.rbxm"))
local out={}
for _,t in tools do
  local mn={math.huge,math.huge,math.huge}; local mx={-math.huge,-math.huge,-math.huge}; local names={}
  for _,p in t:GetDescendants() do if p:IsA("MeshPart") then
    table.insert(names,p.Name)
    local c=p.CFrame; local s=p.Size
    for _,sx in {-1,1} do for _,sy in {-1,1} do for _,sz in {-1,1} do
      local w=c:PointToWorldSpace(roblox.Vector3.new(sx*s.X/2,sy*s.Y/2,sz*s.Z/2))
      local v={w.X,w.Y,w.Z}
      for i=1,3 do mn[i]=math.min(mn[i],v[i]); mx[i]=math.max(mx[i],v[i]) end
    end end end
  end end
  out[t:GetAttribute("ItemId")]={size={mx[1]-mn[1],mx[2]-mn[2],mx[3]-mn[3]},parts=names}
end
print(serde.encode("json",out))