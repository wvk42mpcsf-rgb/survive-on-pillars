-- harness_v46_daily.luau <dev>: v46 DailyView (UTC clock + Free Roll pill) on the current SopUI/PanelHud sources.
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
local B = "/home/user/tab/work/rbx/bugfix/"
local utcToday = os.date("!%Y-%m-%d")
local yday = os.date("!%Y-%m-%d", os.time() - 86400)
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { DailyRewardStreak = 2, DailyRewardLastClaimDate = yday, DailyRollClaimedDate = yday } })
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end
module(RS, "PanelHud", B .. "v42src/ReplicatedStorage.PanelHud.lua")
local sop = module(RS, "SopUI", B .. "v42src/ReplicatedStorage.SopUI.lua")
module(sop, "FX", B .. "v42src/ReplicatedStorage.SopUI.FX.lua")
for _, n in ipairs({ "ClaimDailyReward", "ClaimDailyRoll" }) do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = roblox.Instance.new("ScreenGui") g.Name = "DailyRewardsGUI" g.Parent = L.playerGui
local view = roblox.Instance.new("LocalScript") view.Name = "DailyView"
view.Source = fs.readFile(B .. (process.args[2] == "old" and "v42src/StarterGui.DailyRewardsGUI.DailyView.lua" or "v46/DailyView.lua")) view.Parent = g
L.runLocalScript(view)
L.advance(0.5)
local FO = L.wrap(hud:FindFirstChild("DailyRewards")); FO.Visible = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
L.check(g.Enabled == true, "panel opens")
local fr = find(g, "FreeRoll")
L.check(fr ~= nil, "Free Roll pill exists")
if fr then
	local bp, bs = L.absRect(find(g, "StatusBar"))
	local fp, fs2 = L.absRect(fr)
	local cp, cs = L.absRect(find(g, "ClaimAll"))
	local np, ns = L.absRect(find(g, "NextText"))
	local sp, ss = L.absRect(find(g, "StreakText"))
	L.check(fp.X >= bp.X and fp.X + fs2.X <= bp.X + bs.X + 0.5 and fp.Y >= bp.Y - 0.5 and fp.Y + fs2.Y <= bp.Y + bs.Y + 0.5, "Free Roll inside the bar")
	L.check(fp.X + fs2.X <= cp.X - 4, "Free Roll left of Claim, no overlap")
	L.check(np.X + ns.X <= fp.X and sp.X + ss.X <= fp.X, "next/streak text left of Free Roll")
	local scale = fs2.Y / ((DEV == "phone" and 70 or 92) - 20)
	print(string.format("scale %.3f  streak text %.1f pt, next %.1f pt", scale, (DEV == "phone" and 18 or 22) * scale, (DEV == "phone" and 22 or 28) * scale))
	L.check((DEV == "phone" and 18 or 22) * scale >= 11, "smallest bar text >= 11 pt")
	L.check(find(fr, "PillText").Text == "Free Roll!", "unclaimed: Free Roll!")
	L.check(string.find(find(g, "StreakText").Text, "Streak", 1, true) ~= nil, "streak line: " .. find(g, "StreakText").Text)
	L.writeDump("/tmp/v46_daily_" .. DEV .. ".json", { g })
	L.fire(L.key(fr:FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
	local hit = false for _, r in ipairs(L.remoteLog) do if r[1] == "ClaimDailyRoll" then hit = true end end
	L.check(hit, "tap Free Roll -> ClaimDailyRoll")
	L.player:SetAttribute("DailyRollClaimedDate", utcToday) L.advance(0.2)
	L.check(find(fr, "PillText").Text == "Rolled!", "after the claim: Rolled! (grey)")
	L.check(string.find(find(g, "Msg").Text, "+1 Roll", 1, true) ~= nil, "toast: " .. find(g, "Msg").Text)
	L.writeDump("/tmp/v46_daily_" .. DEV .. "_rolled.json", { g })
	local n = #L.remoteLog
	L.fire(L.key(fr:FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
	L.check(#L.remoteLog == n, "claimed: a second tap fires nothing")
end
-- UTC: last claim = UTC today -> claimed (Claimed!)
L.player:SetAttribute("DailyRewardLastClaimDate", utcToday) L.advance(0.2)
L.check(find(g, "ClaimAll"):FindFirstChild("PillText", true).Text == "Claimed!", "claim date = UTC today -> Claimed!")
print(DEV, "fails", L.fails)
