-- harness_v16_hud.luau <dev> <skin:0|1> <out.json>
local process = require("@lune/process"); local fs = require("@lune/fs"); local serde = require("@lune/serde"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local SKIN = process.args[2] ~= "0"
local OUT = process.args[3] or ("/tmp/v16_" .. DEV .. (SKIN and "" or "_before") .. ".json")
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", stats = { Coins = 350, Wins = 3, Kills = 7 } })
local imap = serde.decode("json", fs.readFile("/home/user/tab/work/rbx/imagemap.json"))
local hud = L.mountGui("HUD", imap)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
-- the real CurrencyUpdater fills the cash number
L.runLocalScript(find(hud, "CurrencyUpdater"))
if SKIN then
	local s = roblox.Instance.new("LocalScript") s.Name = "HudSkin" s.Source = fs.readFile("/home/user/tab/work/rbx/patch_gui/v16/HudSkin.lua") s.Parent = hud
	L.runLocalScript(s)
end
L.advance(0.5)
-- checks
if SKIN then
	local tiles, styled = 0, 0
	for _, d in hud:GetDescendants() do
		if d.Name == "SkinFace" then tiles += 1 end
		if d.Name == "IconLabelDrop" then styled += 1 end
	end
	L.check(tiles == 7, "7 tiles skinned (6 + Spectate): " .. tiles)
	L.check(styled == 7, "7 labels styled with a drop copy: " .. styled)
	-- wiring untouched: every original button still there with its LocalScript
	local scripts = 0
	for _, d in hud:GetDescendants() do if d:IsA("LocalScript") and d.Parent:IsA("GuiButton") then scripts += 1 end end
	L.check(scripts >= 9, "button LocalScripts still on their buttons: " .. scripts)
	local bar = find(hud, "CashBar")
	L.check(find(bar, "SkinBox") ~= nil and find(bar, "Plus") ~= nil, "cash box + lime plus built")
	L.check(find(bar, "Amount").Text == "350", "cash number from leaderstats via the real CurrencyUpdater: " .. find(bar, "Amount").Text)
	-- the + opens the shop
	local shop = roblox.Instance.new("ScreenGui") shop.Name = "ShopGui" shop.Enabled = false shop.Parent = L.playerGui
	L.fire(L.key(find(bar, "AddCurrency"), "ev.Activated"))
	L.check(shop.Enabled == true, "+ on the cash box opens the shop")
	shop.Enabled = false
	-- hover: gold ring
	local panel
	for _, c in find(hud, "Icons"):GetChildren() do if c.Name == "IconPanel" then panel = c break end end
	local btn = panel:FindFirstChildWhichIsA("ImageButton")
	L.fire(L.key(btn, "ev.SelectionGained"))
	L.advance(0.3)
	local ring = find(panel, "SkinRing"):FindFirstChildOfClass("UIStroke")
	L.check(ring.Thickness == 4 and ring.Transparency == 0, "selection: gold ring on")
	L.fire(L.key(btn, "ev.SelectionLost")) L.advance(0.3)
	L.check(ring.Thickness == 0, "selection lost: ring off")
	L.check(#L.errors == 0, "no script errors")
end
L.writeDump(OUT, { hud })
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
