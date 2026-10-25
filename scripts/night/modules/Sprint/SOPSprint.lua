--!strict
-- SOPSprint (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- Config + the pure stamina state machine shared by SprintServer (authority) and SprintClient (UI prediction).
-- Nothing here touches the world, so the server and the Lune tests run the exact same rules.
local Sprint = {}

Sprint.Config = {
	-- numbers from night/GUI-SYSTEM.md 6.13 (lane B): 16 -> 22, drain 18/s, refill 25/s after 0.8 s, off at 0, FOV +4
	SpeedMult = 22 / 16,      -- 16 -> 22 walk speed while sprinting (a Flash kit's bonus is multiplied too)
	NoStackWithBoosts = true, -- an item speed boost (Energy Drink...) already running = sprint adds nothing on top
	UseStamina = true,        -- false = unlimited sprint
	StaminaMax = 100,
	DrainPerSec = 18,         -- a full bar = ~5.5 s of running
	RegenPerSec = 25,         -- empty -> full in 4 s ...
	RegenDelay = 0.8,         -- ... starting 0.8 s after you stop sprinting
	ExhaustTurnsOff = true,   -- run the bar to 0 and sprint switches OFF (tap again to restart, once there's stamina)
	WindedRecover = 20,       -- after running dry you can't restart until the bar is back to 20
	MovingSpeed = 2,          -- studs/s of horizontal speed that counts as "running" (standing still never drains)
	AllowInLobby = true,
	KeyboardMode = "toggle",  -- "toggle" (tap Shift) or "hold" (hold Shift)
	Keys = { "LeftShift" },   -- keyboard
	PadKeys = { "ButtonL3" }, -- controller: click the left stick (console standard)
	ShiftLockKeys = "LeftControl,RightControl", -- Shift belonged to Roblox shift-lock; it moves to Ctrl (nil = leave it)
	FovKick = 4,              -- camera FOV +4 while sprinting (0 = off). Never fights another script's FOV.
	TickRate = 10,            -- server updates per second
	RemoteName = "SOPSprintRequest",
}

export type State = { on: boolean, stamina: number, winded: boolean, sinceRun: number, active: boolean }

function Sprint.newState(): State
	return { on = false, stamina = Sprint.Config.StaminaMax, winded = false, sinceRun = math.huge, active = false }
end

-- may this state sprint right now (ignoring world eligibility)?
function Sprint.canRun(st: State, cfg: any?): boolean
	local c = cfg or Sprint.Config
	if not st.on then return false end
	if not c.UseStamina then return true end
	return not st.winded and st.stamina > 0
end

-- advance dt seconds. moving = the character is actually running; eligible = the world allows sprinting.
-- returns st.active (true = apply the speed boost now)
function Sprint.step(st: State, dt: number, moving: boolean, eligible: boolean, cfg: any?): boolean
	local c = cfg or Sprint.Config
	if dt < 0 or dt ~= dt then dt = 0 end
	if dt > 1 then dt = 1 end -- a server hitch never drains or refills more than 1 s at once
	local active = eligible and Sprint.canRun(st, c)
	if c.UseStamina then
		if active and moving then
			st.stamina = math.max(0, st.stamina - c.DrainPerSec * dt)
			st.sinceRun = 0
			if st.stamina <= 0 then
				st.winded = true
				active = false
				if c.ExhaustTurnsOff then st.on = false end
			end
		else
			st.sinceRun += dt
			if st.sinceRun >= c.RegenDelay and st.stamina < c.StaminaMax then
				st.stamina = math.min(c.StaminaMax, st.stamina + c.RegenPerSec * dt)
			end
		end
		if st.winded and st.stamina >= c.WindedRecover then st.winded = false end
	else
		st.stamina = c.StaminaMax
		st.winded = false
	end
	st.active = active
	return active
end

-- what a client may ask for: only a boolean. Anything else is ignored by the server.
function Sprint.parseRequest(v: any): boolean?
	if v == true or v == false then return v end
	return nil
end

return Sprint
