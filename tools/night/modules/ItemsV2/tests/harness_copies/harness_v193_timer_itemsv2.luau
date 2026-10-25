-- ItemsV2 copy (lane C2, Oct 14 2026): identical to harness_v193_timer.luau except the 8 picked tools are new-roster names and the item-count floor is 14 (was 311).
-- harness_v193_timer.luau (Tab, v193): NEXT ITEM timer. Nguyen 11:19 AM Oct 12.
-- Server: runs the REAL patched RoundSystem item loop + helpers (extracted) on the virtual clock: SOPNextItemAt is set
-- every cycle to give time + 10 s, gives land on it, cleared on round end; static checks for out / reset / crashed round.
-- Client: runs the REAL BackpackUI in the lib_harness emulator: hidden with no attribute / not in round / dead, shows the
-- whole-second number, gold pulse in the last 3 s, "NEW ITEM!" pop at 0, never overlaps the hover tooltip / hotbar / arrow.
-- args: <place> [dumpPrefix]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local luau = require("@lune/luau")
local L = require("../rbx/lib_harness")
local PLACE = process.args[1] or "/tmp/v193.rbxl"
local DUMP = process.args[2]
L.setup({ place = PLACE, vp = roblox.Vector2.new(1280, 720), mouse = true })
local E = roblox.Enum
local game = L.game
local T0 = 1760000000

-- ================= SERVER =================
local rs = game:GetService("ServerScriptService").RoundSystem.Source
L.check(rs:find("local ITEM_INTERVAL = 10", 1, true) ~= nil, "ITEM_INTERVAL still 10")
local hs = rs:find("local NEXT_ITEM_ATTR = \"SOPNextItemAt\"", 1, true)
local he = rs:find("\nlocal function resetToLobby", 1, true)
L.check(hs ~= nil and he ~= nil and hs < he, "helpers defined before resetToLobby")
local helpers = string.sub(rs, hs, he)
local ls = rs:find("\t\ttask.spawn(function()\n\t\t\twhile live() do\n\t\t\t\t-- v193", 1, true)
local le = rs:find("\t-- v68: hard stop well past", 1, true)
L.check(ls ~= nil and le ~= nil, "item loop found")
local loopSrc = string.sub(rs, ls, le - 1)
loopSrc = string.sub(loopSrc, 1, (loopSrc:find("\t\tend)\n\tend\n", 1, true) or #loopSrc) + 6)
-- static: cleared in every way a player stops getting items
local function between(a, b) local i = rs:find(a, 1, true) local j = i and rs:find(b, i, true) return i and j and string.sub(rs, i, j) or "" end
L.check(between("local function removeParticipant", "PlayerEliminated:Fire(p.player"):find("SetAttribute(NEXT_ITEM_ATTR, nil)", 1, true) ~= nil, "cleared when a player goes out (removeParticipant)")
L.check(between("local function resetToLobby", "teleportToLobby"):find("SetAttribute(NEXT_ITEM_ATTR, nil)", 1, true) ~= nil, "cleared on reset to lobby")
L.check(between("local function recoverRound", "for _, key in"):find("clearNextItemAt()", 1, true) ~= nil, "cleared on a crashed round")
L.check(between("\troundActive = false\n\troundSerial += 1\n\tclearNextItemAt()", "leavingConnection:Disconnect()") ~= "", "cleared at round end (right after roundActive = false)")
L.check(select(2, rs:gsub("giveRandomItemToModel%(p%.model%)", "")) == 1 and rs:find("for i = ITEM_INTERVAL, 1, -1 do", 1, true) ~= nil, "bots still in the same 10-step loop")

local function mkPlayer(name)
	local attrs = {}
	return { Name = name, Parent = true, __attrs = attrs,
		SetAttribute = function(_, k, v) attrs[k] = v end, GetAttribute = function(_, k) return attrs[k] end }
end
local p1, p2 = mkPlayer("A"), mkPlayer("B")
local PlayersMock = { GetPlayers = function() return { p1, p2 } end }
local WorkspaceMock = { GetServerTimeNow = function() return T0 + L.now() end }
local env = L.envFor(game:GetService("ServerScriptService").RoundSystem)
env.Players = PlayersMock
env.Workspace = WorkspaceMock
env.guard = function(_, f, ...) local ok, e = pcall(f, ...) if not ok then print("guard err", e) end return ok end
env.ITEM_INTERVAL = 10
env.ItemCap = nil
local alive = { { kind = "player", player = p1 }, { kind = "player", player = p2 }, { kind = "bot", model = {} } }
local isLive = true
local gives = { A = {}, B = {}, bot = {} }
env.aliveParticipants = alive
env.live = function() return isLive end
env.giveRandomItem = function(pl) table.insert(gives[pl.Name], L.now()) end
env.giveRandomItemToModel = function() table.insert(gives.bot, L.now()) end
local chunk = helpers .. "\n" .. loopSrc .. "\nreturn setNextItemAt, clearNextItemAt\n"
local fnC = luau.load(chunk, { debugName = "RoundSystemV193", environment = env, injectGlobals = true })
local setNI, clearNI
L.runCo(function() setNI, clearNI = fnC() end)
local start = L.now()
L.advance(0.01)
local a1 = p1:GetAttribute("SOPNextItemAt")
L.check(type(a1) == "number" and math.abs(a1 - (T0 + start + 10)) < 0.02, ("attribute set at loop start = now + 10 s (%.3f)"):format((a1 or 0) - T0 - start))
L.check(p2:GetAttribute("SOPNextItemAt") == a1, "every player in the round gets the same deadline")
L.advance(9.95)
L.check(#gives.A == 0, "no give before the deadline")
L.advance(0.1)
L.check(#gives.A == 1 and #gives.B == 1 and #gives.bot == 1, "give at the deadline (players + bot)")
L.check(#gives.A == 1 and math.abs(gives.A[1] - (a1 - T0)) < 0.04, ("give landed on SOPNextItemAt (off by %.3f s)"):format(((gives.A[1] or 0) - (a1 - T0))))
local a2 = p1:GetAttribute("SOPNextItemAt")
L.check(type(a2) == "number" and math.abs(a2 - a1 - 10) < 0.05, ("next cycle: attribute = previous + 10 s (%.3f)"):format((a2 or 0) - a1))
-- player B goes out (removeParticipant clears it and drops them from the list)
table.remove(alive, 2)
p2:SetAttribute("SOPNextItemAt", nil)
L.advance(30)
L.check(#gives.A == 4 and #gives.B == 1, ("4 gives in 40 s for A, B stopped (%d, %d)"):format(#gives.A, #gives.B))
local gapsOk = true
for i = 2, #gives.A do if math.abs(gives.A[i] - gives.A[i - 1] - 10) > 0.05 then gapsOk = false print("gap", gives.A[i] - gives.A[i - 1]) end end
L.check(gapsOk, "gives exactly 10 s apart (no task.wait drift)")
L.check(p2:GetAttribute("SOPNextItemAt") == nil, "player who went out is not re-set by the loop")
local a5 = p1:GetAttribute("SOPNextItemAt")
L.check(math.abs(a5 - (T0 + gives.A[4] + 10)) < 0.05, "attribute always = last give + 10 s")
isLive = false
clearNI()
L.advance(11)
L.check(p1:GetAttribute("SOPNextItemAt") == nil and #gives.A == 4, "round end: cleared, no more gives")

-- ================= CLIENT =================
local items = game:GetService("ServerStorage"):FindFirstChild("Items")
local rec = L.rec
local function mockContainer(name, cls)
	local kids = {}
	local c
	c = { Name = name, __kids = kids, ChildAdded = rec(name .. ".add"), ChildRemoved = rec(name .. ".rem"),
		IsA = function(_, x) return x == cls end,
		GetChildren = function() return table.clone(kids) end,
		FindFirstChildOfClass = function() return nil end,
		FindFirstChild = function(_, n) for _, k in kids do if k.Name == n then return k end end return nil end,
		add = function(self, tool) table.insert(kids, tool) L.fire(name .. ".add", tool) end,
		remove = function(self, tool) for i, k in kids do if k == tool then table.remove(kids, i) break end end L.fire(name .. ".rem", tool) end }
	return c
end
local backpack = mockContainer("Backpack", "Backpack")
local humanoid = { Died = rec("hum.Died"), Health = 100, MaxHealth = 100, Parent = true, IsA = function(_, c) return c == "Humanoid" end,
	EquipTool = function() end, UnequipTools = function() end, GetPropertyChangedSignal = function(_, pn) return rec("hum." .. pn) end }
local char = mockContainer("Char", "Model")
char.Name = "Nguyen"
char.FindFirstChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end
char.WaitForChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end
char.FindFirstChildOfClass = function(_, c) if c == "Humanoid" then return humanoid end return nil end
local mt = getmetatable(L.player)
local oldIndex = mt.__index
mt.__index = function(p, k)
	if k == "FindFirstChild" or k == "WaitForChild" then
		return function(_, n) if n == "Backpack" then return backpack end return oldIndex(p, k)(p, n) end
	end
	if k == "Backpack" then return backpack end
	if k == "ChildAdded" then return rec("player.add") end
	if k == "Character" then return char end
	return oldIndex(p, k)
end
local uis = L.services.UserInputService
uis.GetLastInputType = function() return E.UserInputType.MouseMovement end

local bpScript = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI
local cenv = L.envFor(bpScript)
cenv.script = { Name = "BackpackUI", FindFirstAncestorWhichIsA = function() return char end }
local fn = luau.load(bpScript.Source, { debugName = "BackpackUI", environment = cenv, injectGlobals = true })
L.runCo(fn)
L.advance(0.1)
L.check(#L.errors == 0, "BackpackUI ran with no script errors")
local hud = L.playerGui:FindFirstChild("BackpackHUD")
local pill = hud and hud:FindFirstChild("NextItemTimer")
L.check(pill ~= nil, "NextItemTimer pill exists in BackpackHUD")
local function frames(sec) local n = math.max(1, math.floor(sec * 30 + 0.5)) for _ = 1, n do L.advance(1 / 30) L.fire("RenderStepped", 1 / 30) end end
local function snow() return T0 + L.now() end
local P = L.player
frames(0.2)
L.check(pill.Visible == false, "hidden in the lobby (no attribute, not in round)")
P:SetAttribute("InRound", true)
frames(0.2)
L.check(pill.Visible == false, "hidden in round while the attribute is nil (frozen countdown / not receiving)")
P:SetAttribute("InRound", false)
P:SetAttribute("SOPNextItemAt", snow() + 7.0)
frames(0.1)
L.check(pill.Visible == false, "hidden with an attribute but InRound false (spectating / out)")
P:SetAttribute("InRound", true)
P:SetAttribute("SOPNextItemAt", snow() + 7.0 + 1 / 30)
frames(0.4) -- appear anim done
local num, lab, pop, fill = pill:FindFirstChild("Num"), pill:FindFirstChild("Label"), pill:FindFirstChild("Pop"), pill.Track.Fill
L.check(pill.Visible and num.Text == "7" and lab.Text == "NEXT ITEM IN" and not pop.Visible, ("7 s left -> shows \"NEXT ITEM IN 7\" (%s / %s)"):format(lab.Text, num.Text))
local rNow = P:GetAttribute("SOPNextItemAt") - snow()
L.check(math.abs(fill.Size.X.Scale - (1 - rNow / 10)) < 0.01, ("bar = elapsed share of 10 s (%.2f at %.2f s left)"):format(fill.Size.X.Scale, rNow))
L.check(num.TextColor3 == roblox.Color3.new(1, 1, 1), "white number outside the last 3 s")
-- whole seconds all the way down
local seq, okSeq = {}, true
local at = P:GetAttribute("SOPNextItemAt")
for k = 6, 3, -1 do
	local target = at - k - 0.5 -- mid-second
	frames(math.max(0, target - snow()))
	table.insert(seq, num.Text)
	if num.Text ~= tostring(k + 1) then okSeq = false end
end
L.check(okSeq, "counts whole seconds 7..4 mid-second: " .. table.concat(seq, ","))
if DUMP then frames(0) end
-- last 3 s: gold + pulse right after each tick
frames(math.max(0, (at - 3 + 0.08) - snow()))
local gold = roblox.Color3.fromRGB(255, 204, 64)
local nsc = num:FindFirstChildOfClass("UIScale")
L.check(num.Text == "3" and num.TextColor3 == gold, "3 s left: gold number (" .. num.Text .. ")")
L.check(nsc.Scale > 1.15, ("pulse right after the tick (scale %.2f)"):format(nsc.Scale))
L.check(math.abs(pill.Gift.Rotation) > 2, ("gift wiggles (rot %.1f)"):format(pill.Gift.Rotation))
if DUMP then L.writeDump(DUMP .. "_urgent.json", { hud }) end
frames(0.5)
L.check(math.abs(nsc.Scale - 1) < 0.01 and num.TextColor3 == gold, "pulse settles mid-second, stays gold")
frames(math.max(0, (at - 1.5) - snow()))
L.check(num.Text == "2" and num.TextColor3 == gold, "2 s left: gold")
-- 0: pop (predictive, at the deadline), then the server's next deadline arrives
frames(math.max(0, at + 0.1 - snow()))
L.check(pop.Visible and pop.Text == "NEW ITEM!" and not num.Visible and not lab.Visible, "at 0: \"NEW ITEM!\" pop")
if DUMP then L.writeDump(DUMP .. "_pop.json", { hud }) end
P:SetAttribute("SOPNextItemAt", at + 10)
frames(0.3)
L.check(pop.Visible, "pop stays ~0.6 s")
frames(0.4)
L.check(not pop.Visible and num.Visible and num.Text == "10" or num.Text == "9", "after the pop: back to counting from 10 (" .. num.Text .. ")")
L.check(num.TextColor3 == roblox.Color3.new(1, 1, 1), "white again after reset")
-- pop also fires if the next deadline lands a hair BEFORE our clock reaches 0
local at2 = P:GetAttribute("SOPNextItemAt")
frames(math.max(0, at2 - 0.15 - snow()))
P:SetAttribute("SOPNextItemAt", at2 + 10)
frames(1 / 30)
L.check(pop.Visible, "early server update still pops NEW ITEM! for the landed give")
frames(0.8)

-- normal state dump (~7 s left) + 3 tools in the hotbar
local pick = { "Longbow", "Turbo Soda", "Fireball", "Hookshot", "Banana Peel", "Gust Fan", "Freeze Ray", "Swap Blaster" } -- [ItemsV2 copy]
local tools = {}
for i = 1, 6 do local t = items:FindFirstChild(pick[i]) if t then local w = t:Clone() table.insert(tools, w) backpack:add(w) end end
P:SetAttribute("SOPNextItemAt", snow() + 7.4)
frames(0.3)
L.check(num.Text == "8" or num.Text == "7", "with 6 items: still counting (" .. num.Text .. ")")
frames(math.max(0, P:GetAttribute("SOPNextItemAt") - 6.6 - snow()))
if DUMP then L.writeDump(DUMP .. "_normal.json", { hud }) end

local function inter(g1, g2)
	local p, s = L.absRect(g1) local q, t = L.absRect(g2)
	return p.X < q.X + t.X and q.X < p.X + s.X and p.Y < q.Y + t.Y and q.Y < p.Y + s.Y, p, s, q, t
end
local hot = hud.Hotbar
local slots = {}
for _, c in hot:GetChildren() do if c:IsA("GuiButton") and c.Visible then table.insert(slots, c) end end
table.sort(slots, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
L.check(#slots == 6, "6 hotbar slots")
local ov, pp, ps, qp, qs = inter(pill, hot)
L.check(not ov, ("pill sits above the hotbar (pill y %d-%d, hotbar top %d)"):format(pp.Y, pp.Y + ps.Y, qp.Y))
L.check(pp.Y + ps.Y >= qp.Y - 14, "and right on top of it (gap " .. (qp.Y - pp.Y - ps.Y) .. " px)")
L.check(math.abs((pp.X + ps.X / 2) - 640) < 2, "centred")
-- hover tooltips on every slot: never overlap
local tip = hud.Tooltip
local okTip, worst = true, ""
for i, b in slots do
	L.fire(L.key(b, "ev.MouseEnter"))
	-- the emulator has no AutomaticSize: give the tooltip its real-Roblox height (name 13 + line 12 + padding ~ 38 px)
	tip.Size = roblox.UDim2.fromOffset(tip.Size.X.Offset, 38)
	frames(0.5)
	local o, a, as, c, cs = inter(pill, tip)
	if not tip.Visible then okTip = false worst ..= " tip" .. i .. "hidden" end
	if o then okTip = false worst ..= (" slot%d pill(%d,%d %dx%d) tip(%d,%d %dx%d)"):format(i, a.X, a.Y, as.X, as.Y, c.X, c.Y, cs.X, cs.Y) end
	if i == 3 then local tp = L.absRect(tip) local pp3, ps3 = L.absRect(pill) print(("slot3 hover: tooltip top %d, pill %d-%d"):format(tp.Y, pp3.Y, pp3.Y + ps3.Y)) L.check(pp3.Y + ps3.Y <= tp.Y, "pill docked ABOVE the tooltip") end
	if i == 3 and DUMP then L.writeDump(DUMP .. "_tooltip.json", { hud }) end
	L.fire(L.key(b, "ev.MouseLeave"))
	frames(0.5)
end
L.check(okTip, "pill never overlaps the hover tooltip (docks above it while shown)" .. worst)
local _, pb = inter(pill, hot)
L.check(not inter(pill, hot), "back on the hotbar after the tooltip hides")
-- >6 items: the inventory arrow appears above the hotbar centre -> pill docks above it
for i = 7, 8 do local t = items:FindFirstChild(pick[i]) local w = t:Clone() table.insert(tools, w) backpack:add(w) end
frames(0.6)
local tog = hud.Toggle
L.check(tog.Visible and not inter(pill, tog) and not inter(pill, hot), "8 items: pill clears the inventory arrow")
-- inventory open: hidden; closed: back
L.fire(L.key(tog, "ev.MouseButton1Click"))
frames(0.1)
L.check(hud.Overflow.Visible and not pill.Visible, "inventory panel open -> pill hidden")
L.fire(L.key(tog, "ev.MouseButton1Click"))
frames(0.4)
L.check(not hud.Overflow.Visible and pill.Visible, "panel closed -> pill back")
-- full bag (20): says so, no NEW ITEM! pop at 0
for i = 1, 12 do local w = items:FindFirstChild("Longbow"):Clone() backpack:add(w) table.insert(tools, w) end
local at3 = snow() + 2.2
P:SetAttribute("SOPNextItemAt", at3)
frames(0.3)
L.check(lab.Text == "BAG FULL! USE ONE" and not num.Visible, "20 items: \"BAG FULL! USE ONE\" (" .. lab.Text .. ")")
frames(2.1)
L.check(not pop.Visible, "full bag: no NEW ITEM! pop (server skips the give)")
for i = 1, 12 do backpack:remove(table.remove(tools)) end
-- leaving the round / attribute cleared / death -> hidden
P:SetAttribute("SOPNextItemAt", snow() + 5)
frames(0.3)
L.check(pill.Visible, "visible again")
P:SetAttribute("SOPNextItemAt", nil)
frames(0.1)
L.check(not pill.Visible, "attribute cleared (out / round over) -> hidden")
P:SetAttribute("SOPNextItemAt", snow() + 5)
frames(0.1)
P:SetAttribute("InRound", false)
frames(0.1)
L.check(not pill.Visible, "InRound false -> hidden")
P:SetAttribute("InRound", true)
frames(0.1)
L.check(pill.Visible, "back")
P:SetAttribute("SOPNextItemAt", snow() - 5)
frames(0.1)
L.check(not pill.Visible, "stale deadline (server stopped) -> hidden")
P:SetAttribute("SOPNextItemAt", snow() + 5)
frames(0.1)
humanoid.Health = 0
frames(0.1)
L.check(not pill.Visible, "dead -> hidden")
humanoid.Health = 100
frames(0.2)
-- phone: hotbar at DeviceScale 0.7 on an 844x390 screen -> pill scaled (min 0.82), above the hotbar, on screen
L.VP = roblox.Vector2.new(844, 390)
pcall(function() L.camera.ViewportSize = L.VP end)
local ds = Instance and nil
local sc = cenv.Instance.new("UIScale") sc.Name = "DeviceScale" sc.Scale = 0.7
local okSc, scErr = pcall(function() sc.Parent = hot end)
if not okSc then print("scErr", scErr) end
frames(0.6)
print("phone dbg", okSc, hot:FindFirstChild("DeviceScale"), sc.Parent)
local niS = pill:FindFirstChild("NiScale")
local pp2, ps2 = L.absRect(pill)
print(("phone: pill at %d,%d (%dx%d) scale %.2f, hotbar top %d"):format(pp2.X, pp2.Y, ps2.X, ps2.Y, niS.Scale, (L.absRect(hot)).Y))
L.check(okSc and math.abs(niS.Scale - 0.82) < 0.01, ("phone: pill scale %.2f (hotbar 0.7, floor 0.82 so text stays readable)"):format(niS.Scale))
L.check(pp2.Y >= 0 and pp2.Y < 390 and not inter(pill, hot) and not inter(pill, tog), "phone: on screen, above hotbar + arrow")
if DUMP then L.writeDump(DUMP .. "_phone.json", { hud }) end
L.check(#L.errors == 0, "no script errors")
print(("RESULT fails %d errors %d"):format(L.fails, #L.errors))
