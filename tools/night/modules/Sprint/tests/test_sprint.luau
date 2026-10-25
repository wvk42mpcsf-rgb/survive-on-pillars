
-- test_sprint.luau — Lune unit + integration tests for the SOP sprint system (runs the shipped sources + the game's real
-- v229 CombatUtil / AntiCheat). Run: cd night/modules && lune run Sprint/tests/test_sprint.luau
local F = require("../../_testlib/fake")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local HERE = "/home/user/tab/files/game/night/modules/Sprint/"
local task = F.task

-- ===== 1. pure state machine =====
do
	local W = F.world()
	local m = W.module(W.RS, "SOPSprint", HERE .. "SOPSprint.lua")
	local S = W.req(m)
	local C = S.Config
	local st = S.newState()
	F.check(not S.step(st, 0.1, true, true), "off by default: no boost")
	st.on = true
	F.check(S.step(st, 0.1, true, true), "on + moving + eligible = boost")
	F.check(F.near(st.stamina, 100 - C.DrainPerSec * 0.1, 1e-6), "drains while running")
	local st2 = S.newState() st2.on = true
	for _ = 1, 50 do S.step(st2, 0.1, false, true) end
	F.check(st2.stamina == 100 and st2.active, "standing still: boost applies, never drains")
	local st3 = S.newState() st3.on = true
	local t = 0
	while st3.on and t < 20 do S.step(st3, 0.1, true, true) t += 0.1 end
	F.check(t > 5.2 and t < 5.9, string.format("full bar lasts ~5.5 s of running (%.1f s)", t))
	F.check(st3.stamina == 0 and st3.winded and not st3.active and st3.on == false, "empty: sprint switches OFF and is winded")
	st3.on = true
	F.check(not S.step(st3, 0.1, true, true), "can't restart while winded")
	for _ = 1, 7 do S.step(st3, 0.1, false, true) end
	F.check(st3.stamina == 0, "no refill during the 0.8 s delay")
	local t2 = 0
	while st3.winded and t2 < 10 do S.step(st3, 0.1, false, true) t2 += 0.1 end
	F.check(not st3.winded and st3.stamina >= C.WindedRecover, "winded clears at the recover threshold")
	F.check(S.step(st3, 0.1, true, true), "restart once recovered (toggle kept on)")
	local st4 = S.newState() st4.on = true
	F.check(not S.step(st4, 0.1, true, false) and st4.stamina == 100, "ineligible world: no boost, no drain")
	local st5 = S.newState() st5.on = true st5.stamina = 50
	S.step(st5, 1000, true, true)
	F.check(st5.stamina > 0, "a huge dt (server hitch) is clamped to 1 s")
	F.check(S.parseRequest(true) == true and S.parseRequest(false) == false and S.parseRequest("true") == nil and S.parseRequest(1) == nil and S.parseRequest(nil) == nil and S.parseRequest({}) == nil, "only real booleans are accepted from clients")
	local cfgNo = table.clone(C) cfgNo.UseStamina = false
	local st6 = S.newState() st6.on = true
	for _ = 1, 200 do S.step(st6, 0.1, true, true, cfgNo) end
	F.check(st6.active and st6.stamina == 100, "UseStamina=false: unlimited")
end

-- ===== 2. server integration with the real CombatUtil =====
local function boot()
	local W = F.world()
	W.module(W.RS, "SOPSprint", HERE .. "SOPSprint.lua")
	W.module(W.SSS, "CombatUtil", F.SRC .. "ServerScriptService.CombatUtil.lua")
	W.module(W.SSS, "AntiCheat", F.SRC .. "ServerScriptService.AntiCheat.lua")
	local rse = F.new("BindableEvent", { Name = "RoundStateEvent" }) rse.Parent = W.SSS
	local srv = W.script(W.SSS, "SprintServer", HERE .. "SprintServer.lua")
	W.run(srv)
	F.advance(0.1)
	local remote = W.RS:FindFirstChild("SOPSprintRequest")
	local CU = W.req(W.SSS.CombatUtil)
	return W, remote, CU, rse
end
local function send(remote, plr, v) remote.OnServerEvent:Fire(plr, v) end
local function run(hum, on) hum.MoveDirection = on and V3.new(1, 0, 0) or V3.new(0, 0, 0) end

do
	local W, remote, CU, rse = boot()
	F.check(remote ~= nil and remote.ClassName == "RemoteEvent", "creates ReplicatedStorage.SOPSprintRequest")
	local p = W.addPlayer("Nguyen")
	F.advance(0.2)
	local hum = W.hum(p)
	F.check(p:GetAttribute("SprintStamina") == 100 and p:GetAttribute("Sprinting") == false, "publishes stamina 100 / not sprinting on join")
	send(remote, p, true)
	F.flush()
	F.check(math.abs(hum.WalkSpeed - 22) < 1e-6, "lobby: sprint on -> WalkSpeed 22 the same frame (" .. hum.WalkSpeed .. ")")
	F.check(p:GetAttribute("Sprinting") == true and p:GetAttribute("SprintOn") == true, "attributes say sprinting")
	run(hum, true)
	F.advance(2)
	local s = p:GetAttribute("SprintStamina")
	F.check(s < 70 and s > 55, "server drains stamina while running (" .. tostring(s) .. ")")
	send(remote, p, false)
	F.flush()
	F.check(hum.WalkSpeed == 16 and not CU.hasMod(hum, "sprint"), "off -> exactly 16 again, modifier gone")
	F.advance(5)
	F.check(p:GetAttribute("SprintStamina") == 100, "refills to 100 when not sprinting")
	-- run dry -> switches off by itself, client is told
	send(remote, p, true) F.flush()
	F.advance(7)
	F.check(p:GetAttribute("SprintOn") == false and p:GetAttribute("SprintWinded") == true and hum.WalkSpeed == 16, "running dry turns sprint OFF server-side, speed back to 16")
	-- exploit attempts
	send(remote, p, "true") send(remote, p, 1) send(remote, p, { on = true }) F.flush()
	F.check(p:GetAttribute("SprintOn") == false and hum.WalkSpeed == 16, "garbage requests are ignored")
	F.advance(6)
	local before = p:GetAttribute("SprintStamina")
	for _ = 1, 200 do send(remote, p, true) send(remote, p, false) end
	F.flush()
	F.check(hum.WalkSpeed == 16 or math.abs(hum.WalkSpeed - 22) < 1e-6, "spamming on/off never leaves a stacked/odd speed (" .. hum.WalkSpeed .. ")")
	F.check((hum:GetAttribute("SOP_SpeedMods") or 0) <= 1, "never more than one sprint modifier")
	F.advance(3)
	send(remote, p, false) F.advance(0.2)
	F.check(hum.WalkSpeed == 16, "after the spam, off = 16")
end

-- ===== 3. round flow races (the reason for safeStop) =====
do
	local W, remote, CU, rse = boot()
	local p = W.addPlayer("Racer")
	F.advance(0.2)
	local hum = W.hum(p)
	-- A) placement where applyKit runs in the same frame as InRound/RoundFrozen (Flash bonus +4)
	send(remote, p, true) F.flush()
	F.check(math.abs(hum.WalkSpeed - 22) < 1e-6, "sprinting in lobby before the round")
	p:SetAttribute("InRound", true) p:SetAttribute("RoundFrozen", true)
	hum.WalkSpeed = 20 -- KitManager.applyKit (16 + Flash bonus 4), same resumption, before deferred handlers
	F.advance(0.3)
	F.check(hum.WalkSpeed == 20, "A: kit speed set during placement is KEPT (sprint did not write a stale 16 over it): " .. hum.WalkSpeed)
	F.check(not CU.hasMod(hum, "sprint"), "A: sprint dropped at placement")
	-- countdown freeze
	local orig = hum.WalkSpeed
	hum.WalkSpeed = 0
	F.advance(2)
	F.check(hum.WalkSpeed == 0, "frozen countdown: sprint never un-freezes you (toggle still on)")
	F.check(p:GetAttribute("SprintOn") == true and p:GetAttribute("Sprinting") == false, "toggle stays on but not sprinting before GO!")
	-- GO!
	p:SetAttribute("RoundFrozen", nil)
	hum.WalkSpeed = orig
	F.advance(0.3)
	F.check(math.abs(hum.WalkSpeed - 20 * 22 / 16) < 1e-6, "after GO!: sprint resumes on the kit speed (20 -> 27.5): " .. hum.WalkSpeed)
	send(remote, p, false) F.flush()
	F.check(hum.WalkSpeed == 20, "off in round -> back to kit speed 20")
	-- B) placement where applyKit runs a frame later
	send(remote, p, true) F.flush()
	p:SetAttribute("InRound", false) F.advance(0.3)
	hum.WalkSpeed = 16 -- lobby reset
	F.advance(0.3)
	send(remote, p, false) F.flush() send(remote, p, true) F.flush()
	p:SetAttribute("InRound", true) p:SetAttribute("RoundFrozen", true)
	F.advance(0.05)
	hum.WalkSpeed = 20
	F.advance(0.3)
	F.check(hum.WalkSpeed == 20 and not CU.hasMod(hum, "sprint"), "B: late applyKit also kept (" .. hum.WalkSpeed .. ")")
	p:SetAttribute("RoundFrozen", nil) F.advance(0.3)
	-- C) Energy Drink running: sprint adds nothing on top; drink ends -> sprint resumes
	F.check(math.abs(hum.WalkSpeed - 27.5) < 1e-6, "C: sprinting at 27.5 before the drink")
	CU.setMod(hum, "item_energy", { mult = 1.35 }, 3)
	F.advance(0.3)
	F.check(math.abs(hum.WalkSpeed - 20 * 1.35) < 1e-6, "C: Energy Drink alone (27) - sprint never stacks on it: " .. hum.WalkSpeed)
	F.advance(3.2)
	F.check(math.abs(hum.WalkSpeed - 27.5) < 1e-6, "C: drink over -> sprint comes back: " .. hum.WalkSpeed)
	-- D) a slow/freeze item while sprinting: freeze wins, then speed returns properly
	CU.freeze(hum, hum.Parent.HumanoidRootPart, 1)
	F.advance(0.3)
	F.check(hum.WalkSpeed == 0, "D: Freeze Gun while sprinting = 0")
	F.advance(1.2)
	F.check(math.abs(hum.WalkSpeed - 27.5) < 1e-6 or hum.WalkSpeed == 20, "D: after the freeze the speed is the kit speed or sprint on it: " .. hum.WalkSpeed)
	-- E) round over: KitManager.resetStats = clearAll + 16
	CU.clearAll(hum) hum.WalkSpeed = 16
	p:SetAttribute("InRound", false)
	rse:Fire("Intermission")
	F.advance(0.5)
	F.check(math.abs(hum.WalkSpeed - 22) < 1e-6 or hum.WalkSpeed == 16, "E: after resetStats the lobby speed is sane: " .. hum.WalkSpeed)
	send(remote, p, false) F.advance(0.2)
	F.check(hum.WalkSpeed == 16, "E: off in lobby = 16")
	-- F) death / respawn while sprinting
	send(remote, p, true) F.flush()
	hum.Health = 0
	F.advance(0.3)
	local ch2, hum2 = W.spawn(p)
	F.advance(0.3)
	F.check(math.abs(hum2.WalkSpeed - 22) < 1e-6 and p:GetAttribute("SprintStamina") == 100, "F: new body sprints at 22 with a full bar (toggle kept)")
	-- G) seated / anchored = no sprint
	hum2.Sit = true F.advance(0.3)
	F.check(hum2.WalkSpeed == 16, "G: seated -> no boost")
	hum2.Sit = false F.advance(0.3)
	-- H) DataLoaded false (not sane) ignored
	local q = W.addPlayer("Loading", { dataLoaded = false })
	F.advance(0.2)
	send(remote, q, true) F.flush()
	F.check(W.hum(q).WalkSpeed == 16, "H: requests before data loaded are ignored")
	-- I) leaving cleans up
	W.removePlayer(p) F.advance(0.3)
	F.check(true, "I: player leaving mid-sprint doesn't error")
end
F.done("sprint")
