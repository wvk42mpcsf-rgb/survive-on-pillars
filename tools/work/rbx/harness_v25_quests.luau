-- harness_v25_quests.luau <dev>
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = {} })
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
for _, n in { "DailyQuestUpdate", "ClaimDailyQuest" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local g = L.mountGui("QuestsGUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "QuestsView"
view.Source = fs.readFile(P .. "v25/QuestsView.lua") view.Parent = g
L.runLocalScript(view)
L.advance(0.3)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local c = g:FindFirstChild("Container")
L.check(c ~= nil and c.Parent == g, "root frame is QuestsGUI.Container (LobbyHUDVisibility / PanelHud hide it)")
local data = {
	{ id = "elim", name = "Knock Out", desc = "Knock 3 players off pillars", goal = 3, progress = 1, claimed = false, rewardCash = 150, rewardXP = 300, rewardRolls = 1 },
	{ id = "roll", name = "Roll Master", desc = "Use the roll 3 times", goal = 3, progress = 3, claimed = false, rewardCash = 100, rewardXP = 200, rewardRolls = 1 },
	{ id = "win", name = "Champion", desc = "Win 1 round", goal = 1, progress = 1, claimed = true, rewardCash = 250, rewardXP = 500, rewardRolls = 2 },
}
L.fire(L.key(RS.DailyQuestUpdate, "ev.OnClientEvent"), data)
L.advance(0.2)
local cp, cs = L.absRect(c)
L.check(cp.X + (46 + 4) * 0.5 >= vp[1] - 80, "closed: panel off-screen right, only the tab shows")
L.fire(L.key(find(g, "Tab"), "ev.MouseButton1Click")) L.advance(0.6)
cp, cs = L.absRect(c)
L.check(cp.X + cs.X <= vp[1] + 1 and cp.X >= 0, string.format("open: drawer on screen (%.0f..%.0f)", cp.X, cp.X + cs.X))
L.check(cp.Y >= 0 and cp.Y + cs.Y <= vp[2] + 1, "open: fits vertically")
print(string.format("DRAWER %s x %.0f y %.0f %0.fx%.0f", DEV, cp.X, cp.Y, cs.X, cs.Y))
L.check(find(g, "Quest_roll"):FindFirstChild("ClaimTag") ~= nil, "finished quest shows Claim!")
L.check(find(g, "Quest_win"):FindFirstChild("Check", true) ~= nil, "claimed quest shows a check")
L.check(find(g, "Quest_elim"):FindFirstChild("BarText", true).Text == "1/3", "progress 1/3")
L.writeDump("/tmp/v25_" .. DEV .. ".json", { g })
L.remoteLog = {}
L.fire(L.key(find(g, "Quest_elim"):FindFirstChild("Button") or find(g, "Tab"), "ev.Nothing")) -- no button on unfinished
L.check(find(g, "Quest_elim"):FindFirstChild("Button") == nil, "unfinished quest has no claim button")
L.fire(L.key(find(g, "Quest_roll"):FindFirstChild("Button"), "ev.MouseButton1Click")) L.advance(0.1)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "ClaimDailyQuest" and L.remoteLog[1][2] == "roll", "tap Roll Master -> ClaimDailyQuest(roll)")
local G = L.wrap(g)
G:SetAttribute("ToggleQuests", 1) L.advance(0.6)
cp = L.absRect(c)
L.check(cp.X > vp[1] - 80, "ToggleQuests attribute closes it")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
