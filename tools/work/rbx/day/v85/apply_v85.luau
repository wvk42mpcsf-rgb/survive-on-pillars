
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local FILE="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(FILE))
local cu=game:GetService("StarterGui"):FindFirstChild("CrosshairUI")
local s=cu:FindFirstChild("CrosshairBuilder")
assert(s.Source==fs.readFile("/home/user/tab/work/rbx/day/src84/StarterGui.CrosshairUI.CrosshairBuilder.lua"),"unexpected source")
s.Source=fs.readFile("/home/user/tab/work/rbx/day/v85/CrosshairBuilder.lua")
cu:SetAttribute("CrosshairEnabled", false)
fs.writeFile(FILE, roblox.serializePlace(game))
local g2=roblox.deserializePlace(fs.readFile(FILE))
local c2=g2:GetService("StarterGui").CrosshairUI
print("verify attr", c2:GetAttribute("CrosshairEnabled"), "enabled", c2.Enabled, "srcok", c2.CrosshairBuilder.Source==fs.readFile("/home/user/tab/work/rbx/day/v85/CrosshairBuilder.lua"))
