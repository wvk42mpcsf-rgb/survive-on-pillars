-- harness_v29_popups.luau <dev> [popupskin]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { Pass_DoubleCoins = true } })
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
if not RS:FindFirstChild("RoundUIEvent") then local e = roblox.Instance.new("RemoteEvent") e.Name = "RoundUIEvent" e.Parent = RS end
local SG = L.game:GetService("StarterGui")
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local ru = SG.RoundUILocalScript:Clone() ru.Parent = holder
L.runLocalScript(ru)
L.advance(0.3)
local function addScript(name, file)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = fs.readFile(file) s.Parent = holder
	L.runLocalScript(s)
end
addScript("RoundUISkin", P .. "v28/RoundUISkin.lua")
local popSrc = process.args[2] or (P .. "v29/RoundPopupSkin.lua")
addScript("RoundPopupSkin", popSrc)
local SKIN = popSrc:find("RoundPopupSkin") ~= nil
L.advance(0.3)
local ui = L.playerGui:FindFirstChild("RoundUI")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
L.fire(key, "RoundStart", "") L.advance(0.3)
L.fire(key, "TimerUpdate", "37") L.fire(key, "AliveCount", "4")
L.fire(key, "KillFeed", "Nguyen knocked out Bot_3!") L.advance(0.1)
L.fire(key, "WaterDeath", "Bot_5 fell in the water!") L.advance(0.1)
L.fire(key, "ItemReceived", "You got a Luck Potion!") L.advance(0.5)
local feed = find(ui, "KillFeedContainer")
local toasts = {}
for _, c in feed:GetChildren() do if c.Name == "KillToast" then table.insert(toasts, c) end end
L.check(#toasts == 3, "3 toasts (script-driven)")
if SKIN then
	-- the mock does not fire ChildAdded on parenting: deliver it the way Roblox would
	for _, t in toasts do L.fire(L.key(feed, "ev.ChildAdded"), t) end
	L.advance(0.2)
	local n = 0
	for _, t in toasts do if find(t, "SopIcon") then n += 1 end end
	L.check(n == 2, "kill + water toasts got icons, the gift toast kept its emoji (" .. n .. ")")
end
-- renderer ignores UIListLayout: stack the toasts the way the layout would
for i, t in toasts do t.Position = roblox.UDim2.new(1, -300, 0, (i - 1) * 52) end
L.fire(key, "SuddenDeath", "") L.advance(0.3)
L.fire(key, "WaterLevel", "35") L.advance(0.5)
L.writeDump("/tmp/v29_" .. DEV .. "_round.json", { ui })
local wp, ws = L.absRect(find(ui, "WaterLevelBar"))
if SKIN then
	local ip = L.absRect(find(ui, "SopWaterIcon"))
	L.check(ip.Y >= 0 and ip.X >= 0, "water icon on screen")
end
-- winner: me
L.fire(key, "Winner", L.player.Name .. " won the round!") L.advance(1)
local modal = find(ui, "WinnerModal")
L.check(modal.Visible, "winner modal shown (script-driven)")
local row = find(modal, "RewardsRow")
local cards = { find(row, "Reward_VICTORY"), find(row, "Reward_COINS"), find(row, "Reward_PASS XP") }
for i, c in cards do c.Position = roblox.UDim2.new(0, 5 + (i - 1) * (0.31 * 496 + 12), 0, 0) end
if SKIN then
	L.fire(L.key(modal, "ev.Changed"), "Visible")
	L.advance(0.1)
	local v
	for _, c in find(row, "Reward_COINS"):GetChildren() do if c:IsA("TextLabel") and c.Text:sub(1, 1) == "+" then v = c end end
	L.check(row.Visible and v and v.Text == "+200", "winner (me, Double Coins): rewards shown, coins +200: " .. tostring(v and v.Text))
	L.check(find(modal, "SopTrophy") ~= nil, "trophy in place of the crown emoji")
end
L.writeDump("/tmp/v29_" .. DEV .. "_win.json", { ui })
L.fire(L.key(find(modal, "AwesomeBtn"), "ev.MouseButton1Click")) L.advance(1)
L.check(not modal.Visible, "AWESOME! closes (script-driven)")
-- winner: someone else
L.fire(key, "Winner", "Bot_2 won the round!") L.advance(1)
if SKIN then
	L.check(not row.Visible and find(modal, "SopNextTime").Visible, "someone else won: no reward cards, 'Better luck next round!'")
end
L.writeDump("/tmp/v29_" .. DEV .. "_lose.json", { ui })
local mp, ms = L.absRect(modal)
print(string.format("MODAL %s %.0f,%.0f %.0fx%.0f", DEV, mp.X, mp.Y, ms.X, ms.Y))
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
