local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
local function v(x) return string.format("(%.2f,%.2f,%.2f)",x.X,x.Y,x.Z) end
local function cf(c) local p=c.Position; local lv=c.LookVector; local uv=c.UpVector; return "pos"..v(p).." look"..v(lv).." up"..v(uv) end
for _,c in ws:GetChildren() do print(c.ClassName,c.Name,#c:GetDescendants()) end
print("== LeaderboardHub")
local hub=ws:FindFirstChild("LeaderboardHub")
for _,d in hub:GetDescendants() do
  if d:IsA("BasePart") then print(d:GetFullName(), d.ClassName, "size"..v(d.Size), cf(d.CFrame), d.Material, d.Transparency, d.Anchored)
  elseif d:IsA("Model") then print("MODEL",d:GetFullName(), "", d.PrimaryPart and d.PrimaryPart.Name)
  elseif d:IsA("SurfaceGui") then print("SG",d:GetFullName(),d.Face, d.Adornee)
  elseif d:IsA("JointInstance") or d:IsA("WeldConstraint") then print("WELD",d:GetFullName(),d.ClassName) end
end
print("== LobbyHub")
local lob=ws:FindFirstChild("LobbyHub")
for _,d in lob:GetChildren() do
  if d:IsA("BasePart") then print(d.Name, d.ClassName, "size"..v(d.Size), cf(d.CFrame), d.Material, d.Transparency)
  else print(d.ClassName,d.Name,#d:GetDescendants()) end
end
