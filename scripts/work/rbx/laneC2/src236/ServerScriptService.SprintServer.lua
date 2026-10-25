-- SprintServer (ServerScriptService Script) — Tab, lane C, Oct 14 2026. Server-validated sprint for Survive On Pillars.
-- The client only says "I want sprint on/off" (a boolean). The server owns the stamina, decides when the boost applies,
-- and applies it through the game's ONE speed system (CombatUtil.setMod "sprint"), so freezes, slows and Energy Drink
-- still combine correctly. It never sprints before GO! (RoundFrozen), while frozen/anchored/seated/dead, or with 0 speed.
--
-- Why the careful stop (safeStop): CombatUtil remembers the WalkSpeed it saw when the first modifier started and puts it
-- back when the last one ends. RoundSystem (countdown freeze / GO!) and KitManager.applyKit set WalkSpeed directly. If one
-- of them changed the speed while sprint was the only modifier, ending sprint normally would write the stale speed back
-- (e.g. undo a countdown freeze or a Flash bonus). So: if WalkSpeed is still exactly what sprint produced, end it normally;
-- if someone else has set it since, drop sprint's bookkeeping WITHOUT touching WalkSpeed (their value wins).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Sprint = require(RS:WaitForChild("SOPSprint"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)
local C = Sprint.Config

local remote = RS:FindFirstChild(C.RemoteName)
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = C.RemoteName
	remote.Parent = RS
end

local MOD = "sprint"
local states = {} -- [Player] = { st = State, expect = number?, hum = Humanoid? }

local function rec(plr)
	local r = states[plr]
	if not r then
		r = { st = Sprint.newState() }
		states[plr] = r
	end
	return r
end

local function humOf(plr)
	local ch = plr.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil, nil end
	return hum, root
end

-- world rules: can this player's body sprint right now?
local function eligible(plr, hum, root)
	if not hum then return false end
	if plr:GetAttribute("RoundFrozen") then return false end -- nothing before GO!
	local ch = hum.Parent
	if plr:GetAttribute("SprintBlocked") or (ch and ch:GetAttribute("SprintBlocked")) then return false end -- e.g. Shield raised (MeterItem)
	if not C.AllowInLobby and not plr:GetAttribute("InRound") then return false end
	if hum.Sit or hum.PlatformStand then return false end
	if root.Anchored then return false end
	if CombatUtil.hasMod(hum, "freeze") then return false end
	local mine = CombatUtil.hasMod(hum, MOD)
	if hum.WalkSpeed <= 0.5 and not mine then return false end
	if C.NoStackWithBoosts then
		-- another speed boost is running: sprint never stacks on top of it (GUI-SYSTEM 6.13)
		local base = CombatUtil.baseSpeed(hum)
		if not mine and CombatUtil.hasAnyMod(hum) and hum.WalkSpeed > base * 1.05 then return false end
		if mine and (hum:GetAttribute("SOP_SpeedMods") or 1) > 1 and hum.WalkSpeed > base * C.SpeedMult * 1.05 then return false end
	end
	return true
end

local function isMoving(hum, root)
	local md = hum.MoveDirection
	if md and md.Magnitude > 0.1 then return true end
	local v = root.AssemblyLinearVelocity
	return v ~= nil and Vector3.new(v.X, 0, v.Z).Magnitude >= C.MovingSpeed
end

-- end the boost without ever writing a stale speed back (see the header)
local function safeStop(r, hum)
	hum = hum or r.hum
	r.applied = false
	if not hum or not hum.Parent then r.expect = nil return end
	if not CombatUtil.hasMod(hum, MOD) then r.expect = nil return end
	local mods = hum:GetAttribute("SOP_SpeedMods") or 1
	local untouched = r.expect ~= nil and math.abs(hum.WalkSpeed - r.expect) < 0.01
	if mods > 1 or untouched then
		CombatUtil.clearMod(hum, MOD) -- normal path: the speed system restores / recomputes
	else
		CombatUtil.clearAll(hum) -- sprint was the only modifier and someone else set WalkSpeed since: keep theirs
	end
	r.expect = nil
end

local function start(r, hum)
	if CombatUtil.setMod(hum, MOD, { mult = C.SpeedMult }) then
		r.applied = true
		r.hum = hum
		r.expect = hum.WalkSpeed
	end
end

local function publish(plr, r)
	local st = r.st
	local s = math.floor(st.stamina + 0.5)
	if plr:GetAttribute("SprintStamina") ~= s then plr:SetAttribute("SprintStamina", s) end
	if plr:GetAttribute("Sprinting") ~= st.active then plr:SetAttribute("Sprinting", st.active) end
	if plr:GetAttribute("SprintOn") ~= st.on then plr:SetAttribute("SprintOn", st.on) end
	if plr:GetAttribute("SprintWinded") ~= st.winded then plr:SetAttribute("SprintWinded", st.winded) end
end

local function tick(plr, r, dt)
	local hum, root = humOf(plr)
	if r.hum and r.hum ~= hum then -- body changed: the old humanoid's modifier dies with it
		if r.applied and r.hum.Parent then safeStop(r, r.hum) end
		r.applied, r.expect, r.hum = false, nil, nil
	end
	local ok = hum ~= nil and eligible(plr, hum, root)
	local moving = ok and isMoving(hum, root)
	local active = Sprint.step(r.st, dt, moving, ok)
	if active then
		if not r.applied or not CombatUtil.hasMod(hum, MOD) then
			r.applied = false
			start(r, hum)
		end
	elseif r.applied then
		safeStop(r, hum)
	end
	publish(plr, r)
end

remote.OnServerEvent:Connect(function(plr, want)
	if AntiCheat then
		if not AntiCheat:isSane(plr) then return end
		if not AntiCheat:rateLimit(plr, "SOPSprint", 12, 2) then return end
	end
	local v = Sprint.parseRequest(want)
	if v == nil then return end
	local r = rec(plr)
	if r.st.on == v then return end
	r.st.on = v
	tick(plr, r, 0) -- respond this frame, not at the next tick
end)

local function hookPlayer(plr)
	local r = rec(plr)
	publish(plr, r)
	-- placement into a round / GO! / back to lobby: stop now (before the round code touches speeds), re-evaluate next tick
	for _, a in ipairs({ "RoundFrozen", "InRound" }) do
		plr:GetAttributeChangedSignal(a):Connect(function()
			local rr = states[plr]
			if rr and rr.applied then safeStop(rr) end
		end)
	end
	plr.CharacterAdded:Connect(function()
		local rr = states[plr]
		if not rr then return end
		rr.applied, rr.expect, rr.hum = false, nil, nil
		rr.st.stamina = C.StaminaMax -- a new life starts with a full bar (the "on" choice is kept)
		rr.st.winded = false
		publish(plr, rr)
	end)
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerRemoving:Connect(function(plr) states[plr] = nil end)

-- round reset to the lobby: drop every boost (KitManager.resetStats also clears modifiers; this is belt and braces)
task.spawn(function()
	local ev = SSS:WaitForChild("RoundStateEvent", 30)
	if ev and ev:IsA("BindableEvent") then
		ev.Event:Connect(function(state)
			if state ~= "Intermission" then return end
			for _, r in pairs(states) do if r.applied then safeStop(r) end end
		end)
	end
end)

-- the tick loop: only players who are sprinting or refilling cost anything
local acc = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	acc += dt
	local step = 1 / C.TickRate
	if acc < step then return end
	local d = acc
	acc = 0
	for plr, r in pairs(states) do
		if plr.Parent then
			if r.st.on or r.applied or r.st.stamina < C.StaminaMax then
				local ok, err = pcall(tick, plr, r, d)
				if not ok then warn("[SprintServer] " .. tostring(err)) end
			end
		else
			states[plr] = nil
		end
	end
end)
