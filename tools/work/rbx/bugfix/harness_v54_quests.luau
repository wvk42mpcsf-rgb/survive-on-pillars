-- harness_v25_quests.luau <dev>
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { portrait = { 390, 844 }, shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = {} })
local P = "/home/user/tab/work/rbx/patch_gui/"
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end
for _, n in { "DailyQuestUpdate", "ClaimDailyQuest" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local g = L.mountGui("QuestsGUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "QuestsView"
view.Source = fs.readFile(process.args[2] == "0" and "/home/user/tab/work/rbx/bugfix/v54/QuestsView.old.lua" or "/home/user/tab/work/rbx/bugfix/v54/src/QuestsView.lua") view.Parent = g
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
if process.args[2] ~= "0" then
	local pals = {}
	for _, n in { "Quest_elim", "Quest_roll", "Quest_win" } do local f = find(g, n):FindFirstChild("Face", true) local gr = f:FindFirstChildOfClass("UIGradient") pals[#pals + 1] = gr.Color.Keypoints[2].Value:ToHex() end
	L.check(pals[1] ~= pals[2] and pals[2] ~= pals[3] and pals[1] ~= pals[3], "3 quests, 3 colours: " .. table.concat(pals, ","))
	local chips = {} for _, d in find(g, "Quest_elim"):GetDescendants() do if d.Name == "Chip" then table.insert(chips, d) end end
	local w1 = chips[1] and L.absRect(chips[1])
	local even = #chips == 3 for _, cc in chips do local _, s2 = L.absRect(cc) local _, s1 = L.absRect(chips[1]) if math.abs(s2.X - s1.X) > 0.5 then even = false end end
	L.check(even, "reward row = 3 even pills")
	local xp = false for _, d in find(g, "Quest_elim"):GetDescendants() do if d.Name == "ChipIcon" and tostring(d.Image):find("98735241979275") then xp = true end end
	L.check(xp, "XP pill has the XP icon")
	local dim = find(g, "Quest_win"):FindFirstChild("Dim", true)
	L.check(dim and dim.BackgroundColor3:ToHex() ~= "15131f", "claimed = own colour dimmed, not grey")
	local w = find(g, "Quest_win")
	local ck, bar, face = w:FindFirstChild("Check", true), w:FindFirstChild("Bar", true), w:FindFirstChild("Face", true)
	local cp, cs = L.absRect(ck) local bp, bs = L.absRect(bar) local fp, fs = L.absRect(face)
	local inset = 6 -- the check art's own transparent margin
	L.check(cp.X + inset >= bp.X + bs.X - 0.5 or cp.Y + cs.Y - inset <= bp.Y or cp.Y + inset >= bp.Y + bs.Y, string.format("claimed: check clear of the Done! bar (check x %.0f, bar right %.0f)", cp.X, bp.X + bs.X))
	local okc = true
	for _, d in w:GetDescendants() do if d.Name == "Chip" then local p, s = L.absRect(d) if p.X < fp.X or p.X + s.X > fp.X + fs.X + 0.5 or p.Y + s.Y > fp.Y + fs.Y + 0.5 then okc = false end
		local _, ck2 = L.absRect(ck) end end
	L.check(okc, "claimed: reward pills inside the card")
	if DEV == "pc" or DEV == "ipad" then local sp2, ss2 = L.absRect(find(g, "Scroll")) local lastY = 0
		for _, d in w:GetDescendants() do if d.Name == "Chip" then local p, s = L.absRect(d) lastY = math.max(lastY, p.Y + s.Y) end end
		L.check(lastY <= sp2.Y + ss2.Y + 0.5, string.format("all 3 cards visible without scrolling (pills bottom %.0f, list bottom %.0f)", lastY, sp2.Y + ss2.Y)) end
	for _, d in w:GetDescendants() do if d.Name == "Chip" then local p, s = L.absRect(d) L.check(not (p.X < cp.X + cs.X - inset and cp.X + inset < p.X + s.X and p.Y < cp.Y + cs.Y - inset and cp.Y + inset < p.Y + s.Y), "check clear of pill") end end
	local sc = find(g, "Scroll") local wp, ws = L.absRect(w)
	L.check(sc.CanvasSize.Y.Offset >= (w.Position.Y.Offset + ws.Y / (ws.Y > 0 and 1 or 1)) - 1, "scroll reaches the last card's bottom")
end
L.writeDump("/tmp/v54_" .. DEV .. (process.args[2] == "0" and "_before" or "") .. ".json", { g })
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
