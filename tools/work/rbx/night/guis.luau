local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
for _,g in game:GetService("StarterGui"):GetChildren() do
  if g:IsA("ScreenGui") then
    local nb=0 for _,d in g:GetDescendants() do if d:IsA("GuiButton") then nb+=1 end end
    print(g.Name, "ResetOnSpawn="..tostring((pcall(function() return g.ResetOnSpawn end)) and g.ResetOnSpawn), "buttons="..nb, "Enabled="..tostring(g.Enabled))
  else print(g.ClassName, g.Name) end
end
