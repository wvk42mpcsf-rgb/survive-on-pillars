-- apply_v34.luau (Tab, Oct 10 2026): Items panel hints say where potions really come from. TEST = v33.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game = roblox.deserializePlace(fs.readFile(FILE))
local n = 0
for _, d in game:GetDescendants() do
	if d.Name == "ItemsView" and d:IsA("LocalScript") then
		assert(d.Source == fs.readFile("/home/user/tab/work/rbx/patch_gui/v21/ItemsView.lua"), "ItemsView is not v21")
		d.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v34/ItemsView.lua")
		print(d:GetFullName(), #d.Source) n += 1
	end
end
assert(n == 1, "expected one ItemsView")
fs.writeFile(FILE, roblox.serializePlace(game))
print("written")
