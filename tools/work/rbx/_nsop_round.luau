-- harness_v28_round.luau <dev> [skinsrc]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ place = "/home/user/tab/files/game/NEWSOP.rbxl", vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { InRound = true } })
local P = "/home/user/tab/work/rbx/patch_gui/"
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end

if not RS:FindFirstChild("RoundUIEvent") then local e = roblox.Instance.new("RemoteEvent") e.Name = "RoundUIEvent" e.Parent = RS end
local SG = L.game:GetService("StarterGui")
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local ru = SG.SOPClientScripts.RoundUILocalScript:Clone() ru.Parent = holder
L.runLocalScript(ru)
L.advance(0.3)
local skinSrc = process.args[2] or "/home/user/tab/tasks/5504af8c-8b12-47c4-b4f5-798cb44a0462/w/srcall/StarterPlayer.StarterPlayerScripts.RoundUISkin.lua"
local sk = roblox.Instance.new("LocalScript") sk.Name = "RoundUISkin" sk.Source = fs.readFile(skinSrc) sk.Parent = holder
L.runLocalScript(sk)
L.advance(0.3)
local ui = L.playerGui:FindFirstChild("RoundUI")
L.check(ui ~= nil, "RoundUI built by RoundUILocalScript")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local SKIN = skinSrc:find("RoundUISkin") ~= nil
if SKIN then L.check(find(ui, "PillarBadge") ~= nil and find(ui, "SopIcon") ~= nil, "skin applied (badge + icons)") end
local ev = RS.RoundUIEvent
local key = L.key(ev, "ev.OnClientEvent")
L.fire(key, "Countdown", "Round starting in 12...") L.advance(1)
local bar = find(ui, "IntermissionBar")
L.check(bar.Visible and find(bar, "TitleText").Text:find("ROUND STARTING") ~= nil, "banner shows ROUND STARTING (script-driven)")
L.check(find(bar, "MsgText").Text == "Round starting in 12...", "message text from the event")
local bp, bs, bk = L.absRect(bar)
print(string.format("BANNER %s %.0f,%.0f %.0fx%.0f k=%.3f", DEV, bp.X, bp.Y, bs.X, bs.Y, bk))
L.check(math.abs(bp.X + bs.X / 2 - vp[1] / 2) <= 2 and bp.Y >= 0 and bp.Y + bs.Y < vp[2] * 0.6, "banner centred at the top")
if SKIN then
	local sh = find(ui, "BannerShadow")
	local sp, ss = L.absRect(sh)
	L.check(math.abs(ss.X - bs.X) < 1 and sp.Y >= bp.Y and sp.Y - bp.Y <= 8, string.format("drop matches banner (%.0fx%.0f vs %.0fx%.0f)", ss.X, ss.Y, bs.X, bs.Y))
	local mp, msz, mk = L.absRect(find(bar, "MsgText"))
	print(string.format("TEXT %s msg %.1f pt title %.1f pt", DEV, 26 * mk, find(bar, "TitleText").TextSize * mk))
	L.check(26 * mk >= 13, "message readable")
end
L.writeDump("/home/user/tab/tasks/5504af8c-8b12-47c4-b4f5-798cb44a0462/w/ru_" .. DEV .. "_banner.json", { ui })
-- round
L.fire(key, "RoundStart", "") L.advance(0.5)
L.fire(key, "TimerUpdate", "42") L.fire(key, "AliveCount", "7") L.advance(0.6)
local ms = find(ui, "MatchStatusContainer")
L.check(ms.Visible and not bar.Visible, "round: timer + players-left shown, banner hidden")
L.check(find(ui, "TimerText").Text == "42s" and find(ui, "AliveText").Text == "7 ALIVE", "timer 42s, 7 ALIVE (script-driven)")
-- the renderer ignores UIListLayout: place the two cards the way the layout would (centred, 14 px apart)
local tc, ac = find(ui, "TimerCard"), find(ui, "AliveCard")
tc.Position = roblox.UDim2.fromOffset(13, 2) ac.Position = roblox.UDim2.fromOffset(187, 2)
L.writeDump("/home/user/tab/tasks/5504af8c-8b12-47c4-b4f5-798cb44a0462/w/ru_" .. DEV .. "_round.json", { ui })
L.fire(key, "TimerUpdate", "8") L.advance(0.3)
L.check(find(ui, "TimerText").TextColor3.R > 0.9, "last 10 s: timer turns red (script-driven)")
L.writeDump("/home/user/tab/tasks/5504af8c-8b12-47c4-b4f5-798cb44a0462/w/ru_" .. DEV .. "_round8.json", { ui })
-- respawn: RoundUILocalScript rebuilds RoundUI; the new one is skinned too
if SKIN then
	local ru2 = SG.SOPClientScripts.RoundUILocalScript:Clone() ru2.Parent = holder
	L.runLocalScript(ru2)
	L.advance(0.3)
	local ui2 = L.playerGui:FindFirstChild("RoundUI")
	L.fire(L.key(L.playerGui, "ev.ChildAdded"), ui2)
	L.advance(0.3)
	L.check(ui2 ~= ui and find(ui2, "PillarBadge") ~= nil, "rebuilt RoundUI skinned too")
end
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
