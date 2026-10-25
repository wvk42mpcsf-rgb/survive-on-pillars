local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local serde=require("@lune/serde")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/work/rbx/v95/out.rbxl"))
local ws=game:GetService("Workspace")
local out={}
local function add(root, kind)
  for _,d in root:GetDescendants() do if d:IsA("BasePart") then
    local cf,s=d.CFrame,d.Size; local corners={}
    for _,sx in {-1,1} do for _,sy in {-1,1} do for _,sz in {-1,1} do
      local p=cf:PointToWorldSpace(roblox.Vector3.new(sx*s.X/2,sy*s.Y/2,sz*s.Z/2)); table.insert(corners,{p.X,p.Y,p.Z}) end end end
    local c=d.Color
    table.insert(out,{name=d:GetFullName(),kind=kind,corners=corners,color={c.R,c.G,c.B},tr=d.Transparency})
  end end
end
add(ws.LobbyHub,"lobby"); add(ws.LeaderboardHub,"lb")
fs.writeFile("/home/user/tab/work/rbx/v95/geo.json", serde.encode("json", out))
print(#out)
