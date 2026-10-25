local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local arena=game.Workspace.Arena
local Vector3=roblox.Vector3
for _,m in arena:GetChildren() do
  if m:IsA("Model") then local mn,mx=Vector3.new(1e9,1e9,1e9),Vector3.new(-1e9,-1e9,-1e9)
    for _,p in m:GetDescendants() do if p:IsA("BasePart") then local q=p.CFrame.Position local h=p.Size/2
      mn=Vector3.new(math.min(mn.X,q.X-h.X),math.min(mn.Y,q.Y-h.Y),math.min(mn.Z,q.Z-h.Z)) mx=Vector3.new(math.max(mx.X,q.X+h.X),math.max(mx.Y,q.Y+h.Y),math.max(mx.Z,q.Z+h.Z)) end end
    print(m.Name, math.floor(mn.X),math.floor(mn.Y),math.floor(mn.Z)," to ",math.floor(mx.X),math.floor(mx.Y),math.floor(mx.Z)) end
end
for _,d in game:GetDescendants() do
  local n=d.Name:lower()
  if (n:find("barrier") or n:find("boundar") or n:find("border") or n:find("killzone")) and not d:IsDescendantOf(arena.ArenaBarrier) then print("OTHER",d:GetFullName(),d.ClassName) end
  if d:IsA("BillboardGui") and d.AlwaysOnTop then print("BBG-AOT",d:GetFullName(),d.MaxDistance) end
end
local ba=game.StarterGui:FindFirstChild("BarrierAlert") print("BarrierAlert",ba and ba.ClassName, ba and ba.Disabled)
for _,s in game:GetDescendants() do if s:IsA("LuaSourceContainer") and (s.Source:find("ArenaBarrier") or s.Source:find("BarrierSigns") or s.Source:find("BarrierFlash")) then print("TOUCHES",s:GetFullName(),s.ClassName) end end
print("lobby?", game.Workspace:FindFirstChild("Lobby") and "yes")
