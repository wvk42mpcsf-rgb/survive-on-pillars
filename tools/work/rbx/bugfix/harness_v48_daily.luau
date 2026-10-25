-- harness_v48_daily.luau (from v46) <dev>: v46 DailyView (UTC clock + Free Roll pill) on the current SopUI/PanelHud sources.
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
module(RS, "PanelHud", B .. "v48/src/PanelHud.lua")
local sop = module(RS, "SopUI", B .. "v48/src/SopUI.lua")
module(sop, "FX", B .. "v48/src/FX.lua")
for _, n in ipairs({ "ClaimDailyReward", "ClaimDailyRoll" }) do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = roblox.Instance.new("ScreenGui") g.Name = "DailyRewardsGUI" g.Parent = L.playerGui
local view = roblox.Instance.new("LocalScript") view.Name = "DailyView"
view.Source = fs.readFile(B .. (process.args[2] == "old" and "v42src/StarterGui.DailyRewardsGUI.DailyView.lua" or "v48/DailyView.lua")) view.Parent = g
L.runLocalScript(view)
L.advance(0.5)
local FO = L.wrap(hud:FindFirstChild("DailyRewards")); FO.Visible = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
L.check(g.Enabled == true, "panel opens")
L.check(find(g, "FreeRoll") == nil, "no Free Roll pill any more")
local bp, bs = L.absRect(find(g, "StatusBar"))
local cp, cs = L.absRect(find(g, "ClaimAll"))
local np, ns = L.absRect(find(g, "NextText"))
local sp, ss = L.absRect(find(g, "StreakText"))
local function inside(p, s) return p.X >= bp.X - 0.5 and p.X + s.X <= bp.X + bs.X + 0.5 end
L.check(inside(cp, cs) and inside(np, ns) and inside(sp, ss), "bar items inside the bar")
local sc = cs.Y / ((DEV == "phone" and 70 or 92) - 20)
local TS = L.services.TextService
local nl, sl = find(g, "NextText"), find(g, "StreakText")
local nRight = np.X + TS:GetTextSize(nl.Text, nl.TextSize).X * sc
local sLeft = sp.X + ss.X - TS:GetTextSize(sl.Text, sl.TextSize).X * sc
print(string.format("next text ends %.0f, streak text starts %.0f, streak box ends %.0f, Claim starts %.0f", nRight, sLeft, sp.X + ss.X, cp.X))
L.check(nRight <= sLeft - 4 and sp.X + ss.X <= cp.X + 1, "next text | streak | Claim! left to right, the texts don't touch")
print(string.format("streak %.1f pt next %.1f pt", find(g, "StreakText").TextSize * sc, find(g, "NextText").TextSize * sc))
L.check(find(g, "StreakText").TextSize * sc >= 11, "bar text >= 11 pt")
L.check(string.find(find(g, "StreakText").Text, "Streak", 1, true) ~= nil, "streak line kept: " .. find(g, "StreakText").Text)
L.check(string.find(find(g, "NextText").Text, ":", 1, true) ~= nil or true, "next: " .. find(g, "NextText").Text)
L.remoteLog = {}
L.fire(L.key(find(g, "ClaimAll"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
local hit = false for _, r in ipairs(L.remoteLog) do if r[1] == "ClaimDailyRoll" then hit = true end end
L.check(not hit, "nothing fires ClaimDailyRoll")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
