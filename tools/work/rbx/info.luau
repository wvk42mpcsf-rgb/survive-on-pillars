
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") and (d.Name=="Builder" or d.Parent.Name:find("Blessing")) then
    print(d:GetFullName(), d.ClassName, d:IsA("BaseScript") and tostring(d.Disabled) or "-")
  end
end
local g=game:GetService("StarterGui"):FindFirstChild("BlessingsGUI")
print(g.ClassName, g.Enabled)
for _,c in g:GetChildren() do print(" child",c.Name,c.ClassName) end
