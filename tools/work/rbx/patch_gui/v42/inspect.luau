local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local arena=game.Workspace:FindFirstChild("Arena")
print("Arena", arena and arena.ClassName, arena and #arena:GetChildren())
for _,c in arena:GetChildren() do print(" ",c.Name,c.ClassName,#c:GetDescendants()) end
local b=arena:FindFirstChild("ArenaBarrier")
for _,p in b:GetChildren() do
  if p:IsA("BasePart") then
  print(p.Name,p.ClassName,"pos",p.CFrame.Position,"size",p.Size,"T",p.Transparency,p.Material,p.Color,"CC",p.CanCollide,"CQ",p.CanQuery,"CT",p.CanTouch, "anch",p.Anchored, "tags", table.concat(p:GetTags(),","))
  for _,d in p:GetChildren() do
    local s=d.Name.." "..d.ClassName
    if d:IsA("SurfaceGui") then s..=" face="..tostring(d.Face).." AOT="..tostring(d.AlwaysOnTop).." MaxD="..d.MaxDistance.." light="..d.LightInfluence.." PPS="..d.PixelsPerStud.." sizing="..tostring(d.SizingMode).." kids="..#d:GetChildren() .. " en="..tostring(d.Enabled) end
    if d:IsA("Decal") or d:IsA("Texture") then s..=" T="..d.Transparency.." "..d.Texture end
    print("   ",s)
  end
  else print(p.Name,p.ClassName) end
end
-- sample a sign
local sg=b:FindFirstChildWhichIsA("BasePart",true):FindFirstChild("BarrierSigns")
if sg then local c=sg:GetChildren() print("signs",#c) local i=c[1] if i then print(i.ClassName,i.Image,i.ImageTransparency,i.Size,i.Position,i.ImageColor3) end end
local fg=b:FindFirstChildWhichIsA("BasePart",true):FindFirstChild("BarrierFlash") if fg then for _,d in fg:GetDescendants() do print("flash",d.Name,d.ClassName) end end
-- any other barrier-ish things anywhere
for _,d in game:GetDescendants() do
  local n=d.Name:lower()
  if (n:find("barrier") or n:find("boundar") or n:find("border") or n:find("wall")) and not d:IsDescendantOf(b) then print("OTHER",d:GetFullName(),d.ClassName) end
  if d:IsA("BillboardGui") and d.AlwaysOnTop then print("BBG-AOT",d:GetFullName(),d.MaxDistance) end
end
print("BarrierAlert", game.StarterGui:FindFirstChild("BarrierAlert") and game.StarterGui.BarrierAlert.ClassName, game.StarterGui.ResetOnSpawn)
