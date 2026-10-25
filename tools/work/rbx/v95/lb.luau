local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local Vector3=roblox.Vector3; local CFrame=roblox.CFrame
local ws=game:GetService("Workspace")
local function bbox(root)
  local mn,mx=nil,nil
  for _,d in root:GetDescendants() do if d:IsA("BasePart") then
    local p,s=d.CFrame.Position,d.Size
    local r = math.max(s.X,s.Y,s.Z)/2
    local lo=Vector3.new(p.X-r,p.Y-r,p.Z-r); local hi=Vector3.new(p.X+r,p.Y+r,p.Z+r)
    mn = mn and Vector3.new(math.min(mn.X,lo.X),math.min(mn.Y,lo.Y),math.min(mn.Z,lo.Z)) or lo
    mx = mx and Vector3.new(math.max(mx.X,hi.X),math.max(mx.Y,hi.Y),math.max(mx.Z,hi.Z)) or hi
  end end
  return mn,mx
end
for _,n in {"LeaderboardHub","Arena","GrapplingSystem"} do local a,b=bbox(ws[n]); print(n,a,b) end
for _,c in ws.LeaderboardHub:GetChildren() do local a,b=bbox(c); print("  ",c.ClassName,c.Name,a,b) end
-- anything in Arena above y 300
for _,d in ws.Arena:GetDescendants() do if d:IsA("BasePart") and d.CFrame.Position.Y>300 then print("arena high:",d:GetFullName(),d.CFrame.Position,d.Size) end end
