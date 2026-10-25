local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
local sg=game:GetService("StarterGui")
print("ResetPlayerGuiOnSpawn", sg.ResetPlayerGuiOnSpawn)
for _,c in sg:GetChildren() do
  local s=c.ClassName.." "..c.Name
  if c:IsA("ScreenGui") then s=s.." reset="..tostring(c.ResetOnSpawn).." enabled="..tostring(c.Enabled) end
  if c:IsA("LocalScript") then s=s.." disabled="..tostring(c.Disabled) end
  print(s)
end
