local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local ws=game:GetService("Workspace")
local function info(c) if c:IsA("BasePart") then return tostring(c.CFrame.Position).." size "..tostring(c.Size).." cc="..tostring(c.CanCollide).." tr="..tostring(c.Transparency) end return "" end
for _,c in ws:GetChildren() do
  local n=0; for _ in c:GetDescendants() do n+=1 end
  print(c.ClassName, c.Name, n, info(c))
  if c.Name:lower():find("lobby") then for _,d in c:GetChildren() do local m=0; for _ in d:GetDescendants() do m+=1 end print("   ",d.ClassName,d.Name,m,info(d)) end end
end
