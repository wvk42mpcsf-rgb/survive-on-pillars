-- harness_v17_bp.luau <dev> [legacy]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local serde = require("@lune/serde")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local LEGACY = process.args[2] == "legacy"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
local attrs = { BattlePassXP = 3000 * 6 + 1500, BattlePassPremium = false, BP_FreeClaimed_1 = true, BP_FreeClaimed_3 = true }
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = attrs })
local P = "/home/user/tab/work/rbx/patch_gui/"
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end
module(RS, "PanelHud", P .. "v15/PanelHud.lua")
local sop = module(RS, "SopUI", P .. "v17/SopUI.lua")
module(sop, "FX", P .. "v17/SopUI.FX.lua")
for _, n in { "BattlePassClaim", "BattlePassPurchase" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
-- the rest of the lobby, so PanelHud has something to hide
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local bpGui = L.mountGui("BattlePassUI")
local view
if LEGACY then
	view = bpGui:FindFirstChild("BuilderV5")
else
	for _, c in bpGui:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
	view = roblox.Instance.new("LocalScript") view.Name = "BattlePassView" view.Source = fs.readFile(P .. "v17/BattlePassView.lua") view.Parent = bpGui
end
L.runLocalScript(view)
L.advance(0.2)
local G = L.wrap(bpGui)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
if not LEGACY then
	L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
	local main = bpGui.Main
	local pos0, sc0 = main.Position, main.Fit.Scale
	for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
	L.check(main.Position == pos0 and main.Fit.Scale == sc0, "stable over 120 frames")
	-- centred below the top bar (58) within 4 pt: panel + overhang box
	local pp, ps = L.absRect(main.Pop.Panel)
	local cx = pp.X + ps.X / 2
	L.check(math.abs(cx - vp[1] / 2) <= 4, string.format("centred horizontally %.1f vs %.1f", cx, vp[1] / 2))
	local tp = L.absRect(main.Pop.TitleIcon)
	L.check(tp.Y >= 58 + 6 - 0.5, string.format("title icon below the top bar: %.1f", tp.Y))
	L.check(pp.Y + ps.Y <= vp[2] + 0.5, "panel bottom on screen")
	print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y))
	-- states: level 7 (xp 19500): free 1,3 claimed, 5,7 claimable; premium locked (no pass)
	L.check(find(bpGui, "Free1"):FindFirstChild("Check", true).Visible == true, "Free 1 claimed: check")
	L.check(find(bpGui, "Free5"):FindFirstChild("ClaimTag", true).Visible == true, "Free 5 claimable: Claim! tag")
	L.check(find(bpGui, "Premium2"):FindFirstChild("Lock", true).Visible == true, "Premium 2 locked (no pass)")
	L.check(find(bpGui, "Free9"):FindFirstChild("Lock", true).Visible == true, "Free 9 locked (level 7)")
	L.writeDump("/tmp/v17_" .. DEV .. ".json", { bpGui })
	-- claim Free 5
	L.remoteLog = {}
	L.fire(L.key(find(bpGui, "Free5"):FindFirstChild("Button"), "ev.Activated"))
	L.check(L.remoteLog[1] and L.remoteLog[1][1] == "BattlePassClaim" and L.remoteLog[1][2] == "Free" and L.remoteLog[1][3] == 5, "tap Free 5 -> BattlePassClaim(Free, 5)")
	L.player:SetAttribute("BP_FreeClaimed_5", true) L.advance(0.3)
	L.check(find(bpGui, "Free5"):FindFirstChild("Check", true).Visible == true, "server sets the flag -> card shows claimed")
	-- claim all -> Free 7
	L.remoteLog = {}
	L.fire(L.key(find(bpGui, "ClaimAll"):FindFirstChild("Button"), "ev.Activated"))
	L.advance(0.5)
	L.check(#L.remoteLog == 1 and L.remoteLog[1][3] == 7, "Claim All fires the one remaining claim (Free 7): " .. #L.remoteLog)
	L.player:SetAttribute("BP_FreeClaimed_7", true)
	-- premium on
	L.player:SetAttribute("BattlePassPremium", true) L.advance(0.3)
	L.check(find(bpGui, "Premium2"):FindFirstChild("ClaimTag", true).Visible == true, "with the pass: Premium 2 claimable")
	L.player:SetAttribute("BattlePassPremium", false) L.advance(0.3)
	-- close restores
	L.fire(L.key(find(bpGui, "Close"), "ev.Activated"))
	L.advance(0.6)
	L.check(not bpGui.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
	G.Enabled = true L.advance(1.5)
	L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
	-- for the render: scroll the track a little (level 7 view) and settle
	L.advance(1)
end
if LEGACY then L.writeDump("/tmp/v17_" .. DEV .. "_legacy.json", { bpGui }) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
