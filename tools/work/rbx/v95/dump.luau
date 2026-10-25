local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
fs.writeDir("/home/user/tab/work/rbx/v95/src")
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local n=d:GetFullName():gsub("[^%w%._-]","_")
    fs.writeFile("/home/user/tab/work/rbx/v95/src/"..n..".lua", d.Source)
  end
end
local ws=game:GetService("Workspace")
for _,c in ws:GetChildren() do
  local n=0; for _ in c:GetDescendants() do n+=1 end
  local info=""
  if c:IsA("BasePart") then info=tostring(c.Position).." size "..tostring(c.Size) end
  print(c.ClassName, c.Name, n, info)
end
