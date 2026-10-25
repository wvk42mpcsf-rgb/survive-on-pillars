-- apply_v52e.luau <map.json> [out.rbxl]: swap HUD grid icon Image ids (old id -> new id) in StarterGui.HUD.Icons. Look-only.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process"); local serde = require("@lune/serde")
local FILE = "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local OUT = process.args[2] or FILE
local map = serde.decode("json", fs.readFile(process.args[1]))
local game = roblox.deserializePlace(fs.readFile(FILE))
local icons = game:GetService("StarterGui"):FindFirstChild("HUD"):FindFirstChild("Icons")
local n = 0
for _, d in icons:GetDescendants() do
	if d:IsA("ImageButton") or d:IsA("ImageLabel") then
		local ok, im = pcall(function() return d.Image end)
		local id = ok and string.match(im, "%d+")
		if id and map[id] then d.Image = "rbxassetid://" .. map[id] n += 1 print("swap", d:GetFullName(), id, "->", map[id]) end
	end
end
print("swapped", n)
assert(n == 7, "expected 7 swaps")
fs.writeFile(OUT, roblox.serializePlace(game))
