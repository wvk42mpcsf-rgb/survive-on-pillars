-- apply_v27.luau (Tab, Oct 10 2026): Spectate bar skin (SpectateGUI.SpectateSkin) + Roll phone layout (RollUI.RollView, v26b). TEST = v26.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local SG = game:GetService("StarterGui")
local sp = SG:FindFirstChild("SpectateGUI")
local s = sp:FindFirstChild("SpectateSkin")
if not s then s = roblox.Instance.new("LocalScript") s.Name = "SpectateSkin" s.Parent = sp end
s.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v27/SpectateSkin.lua")
s.Disabled = false
local rv = SG.RollUI:FindFirstChild("RollView")
assert(rv, "no RollView")
rv.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v26/RollView.lua")
for _, c in sp:GetChildren() do print(c.ClassName, c.Name, c:IsA("LuaSourceContainer") and c.Disabled) end
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
