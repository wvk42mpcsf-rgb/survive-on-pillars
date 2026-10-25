-- harness_v22_daily.luau <dev>
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
local yday = os.date("%Y-%m-%d", os.time() - 86400)
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { DailyRewardStreak = 2, DailyRewardLastClaimDate = yday } })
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
if not RS:FindFirstChild("ClaimDailyReward") then local e = roblox.Instance.new("RemoteEvent") e.Name = "ClaimDailyReward" e.Parent = RS end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = roblox.Instance.new("ScreenGui") g.Name = "DailyRewardsGUI" g.Parent = L.playerGui
local view = roblox.Instance.new("LocalScript") view.Name = "DailyView"
view.Source = fs.readFile(P .. "v22/DailyView.lua") view.Parent = g
L.runLocalScript(view)
L.advance(0.5)
local frameOld = hud:FindFirstChild("DailyRewards")
L.check(frameOld and frameOld.Visible == false, "old HUD.DailyRewards frame kept hidden")
-- the HUD's 31 button does panel.Visible = not panel.Visible
local FO = L.wrap(frameOld)
FO.Visible = true
L.advance(1.5)
L.check(g.Enabled == true and frameOld.Visible == false, "31 button (frame Visible) -> new panel opens, old frame stays hidden")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
local main = g.Main
local pos0, sc0 = main.Position, main.Fit.Scale
for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "stable over 120 frames")
local pp, ps = L.absRect(main.Pop.Panel)
L.check(math.abs(pp.X + ps.X / 2 - vp[1] / 2) <= 4, "centred horizontally")
local tp = L.absRect(main.Pop.TitleIcon)
L.check(tp.Y >= 58 + 6 - 0.5, string.format("title icon below the top bar: %.1f", tp.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5, "panel bottom on screen")
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y))
L.check(find(g, "Day1"):FindFirstChild("Check", true).Visible and find(g, "Day2"):FindFirstChild("Check", true).Visible, "days 1-2 claimed")
L.check(find(g, "Day3"):FindFirstChild("ClaimTag", true).Visible, "day 3 ready")
L.check(find(g, "Day5"):FindFirstChild("Lock", true).Visible, "day 5 locked")
L.check(find(g, "StreakText").Text == "Streak 3!", "streak text: " .. find(g, "StreakText").Text)
local sp, ss = L.absRect(find(g, "StatusBar"))
L.check(sp.Y + ss.Y <= pp.Y + ps.Y + 0.5, "status bar inside the panel")
local d7p, d7s = L.absRect(find(g, "Day7"))
L.check(d7p.X + d7s.X <= pp.X + ps.X + 0.5 and d7p.Y + d7s.Y <= sp.Y + 0.5, "day 7 inside, above the bar")
L.writeDump("/tmp/v22_" .. DEV .. ".json", { g })
L.remoteLog = {}
L.fire(L.key(find(g, "Day5"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(#L.remoteLog == 0, "locked day fires nothing")
L.fire(L.key(find(g, "Day3"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "ClaimDailyReward", "tap day 3 -> ClaimDailyReward")
L.fire(L.key(find(g, "ClaimAll"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(#L.remoteLog == 1, "no double fire while pending")
L.player:SetAttribute("DailyRewardStreak", 3) L.player:SetAttribute("DailyRewardLastClaimDate", os.date("%Y-%m-%d"))
L.fire(L.key(RS.ClaimDailyReward, "ev.OnClientEvent"), "Claimed", 3, "Free Legendary Potion", 3) L.advance(0.2)
L.check(find(g, "Day3"):FindFirstChild("Check", true).Visible and find(g, "Msg").Text == "Day 3: Free Legendary Potion!", "claimed -> check + toast")
L.check(string.sub(find(g, "NextText").Text, 1, 15) == "Next reward in ", "countdown shows: " .. find(g, "NextText").Text)
L.check(find(g, "ClaimAll"):FindFirstChild("PillText", true).Text == "Claimed!", "pill Claimed!")
L.fire(L.key(find(g, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
L.check(frameOld.Visible == false, "old frame still hidden after close")
FO.Visible = true L.advance(1)
L.check(g.Enabled, "31 again reopens")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
