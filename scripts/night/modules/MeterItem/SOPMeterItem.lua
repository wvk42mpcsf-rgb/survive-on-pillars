-- SOPMeterItem (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026.
-- The reusable "meter item" base: a % meter that drains while the item is in use and either RECHARGES (Shield) or is
-- FUEL that never refills (Phoenix Feather, Gust Fan). Pure time math (no Instances), shared by server and client, so
-- every number is unit-tested. Numbers for the Shield are lane B's canonical ones (night/ITEMS-REBUILD.md 3.1).
local Meter = {}
Meter.__index = Meter

-- ===== per-item config (keyed by ItemDefs id; an item is a meter item when ItemDefs.Items[id].kind == "meter") =====
Meter.Items = {
	Shield = {
		mode = "recharge",
		max = 100,
		seconds = 7.0,          -- full meter = 7 s raised (14.29 %/s)
		minToUse = 15,          -- can only raise at >= 15 %
		hitCost = 8,            -- each blocked hit
		heavyCost = 15,         -- blocked explosion / Slam Hammer (or any push at >= HeavyPower)
		heavyPower = 55,        -- a push this strong counts as heavy when the caller doesn't say
		rechargeDelay = 1.25,   -- s after lowering
		rechargePerSec = 12.5,  -- empty -> full in 8 s
		breakLockout = 2.5,     -- 0 % = BROKEN: auto-lowers, 2.5 s lockout, then recharges from 0 (10.5 s to full)
		protect = true,         -- while in use: the SOPShield ForceField (CombatUtil.isProtected = immune to all knockback)
		walkMult = 0.6, jumpMult = 0.8, noSprint = true, noAttack = true,
		color = Color3.fromRGB(59, 163, 255), icon = "act_shield", label = "SHIELD",
	},
	-- examples for the next meter items (ITEMS-REBUILD 3.7 / 3.9); inert until ItemDefs marks them kind = "meter"
	PhoenixFeather = { mode = "fuel", max = 100, seconds = 5.0, minToUse = 1, color = Color3.fromRGB(255, 154, 46), icon = "fx_feather", label = "FEATHER" },
	GustFan = { mode = "fuel", max = 100, seconds = 3.0, minToUse = 1, color = Color3.fromRGB(143, 211, 255), icon = "act_wind", label = "FAN" },
}

function Meter.config(id)
	return id and Meter.Items[id] or nil
end

function Meter.new(cfg, now)
	local self = setmetatable({}, Meter)
	self.cfg = cfg
	self.value = cfg.max
	self.active = false
	self.brokenUntil = nil
	self.rechargeFrom = -math.huge
	self.t = now or 0
	return self
end

function Meter:drainRate() return self.cfg.max / self.cfg.seconds end

-- advance the meter to `now` (exact, piecewise: a step of 10 s == a hundred steps of 0.1 s). Returns "broke"/"empty" if
-- the meter hit 0 during this step, else nil.
function Meter:step(now)
	local c, ev = self.cfg, nil
	if now <= self.t then return nil end
	if self.active and self.paused then -- (ItemsV2) held but not in effect, e.g. a Phoenix Feather on the ground: no drain
		self.t = now
		return nil
	end
	if self.active then
		local tz = self.t + self.value / self:drainRate()
		if now < tz then
			self.value -= self:drainRate() * (now - self.t)
			self.t = now
			return nil
		end
		self.value = 0
		self.active = false
		self.t = tz
		if c.mode == "recharge" then
			self.brokenUntil = tz + (c.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			ev = "broke"
		else
			ev = "empty"
		end
	end
	if c.mode == "recharge" and self.value < c.max then
		local from = math.max(self.t, self.rechargeFrom)
		if now > from then self.value = math.min(c.max, self.value + c.rechargePerSec * (now - from)) end
	end
	if self.brokenUntil and now >= self.brokenUntil then self.brokenUntil = nil end
	self.t = now
	return ev
end

-- try to start using it. Returns ok, reason ("broken" | "low" | "empty" | "active")
function Meter:start(now)
	self:step(now)
	if self.active then return false, "active" end
	if self.brokenUntil then return false, "broken" end
	if self.cfg.mode == "fuel" and self.value <= 0 then return false, "empty" end
	if self.value < (self.cfg.minToUse or 0) then return false, "low" end
	self.active = true
	return true
end

function Meter:stop(now)
	self:step(now)
	if not self.active then return false end
	self.active = false
	self.paused = nil
	self.rechargeFrom = now + (self.cfg.rechargeDelay or 0)
	return true
end

-- a blocked hit while in use. Returns the cost taken and "broke" if it broke the meter.
function Meter:hit(now, heavy)
	self:step(now)
	if not self.active then return 0, nil end
	local cost = heavy and (self.cfg.heavyCost or self.cfg.hitCost or 0) or (self.cfg.hitCost or 0)
	local before = self.value
	self.value = math.max(0, self.value - cost)
	if self.value <= 0 then
		self.active = false
		if self.cfg.mode == "recharge" then
			self.brokenUntil = now + (self.cfg.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			return before, "broke"
		end
		return before, "empty"
	end
	return cost, nil
end

-- (ItemsV2) pause / resume the drain while in use (the item's own code decides, e.g. Feather: only while airborne)
function Meter:setPaused(now, paused)
	self:step(now)
	self.paused = paused and true or nil
end

-- (ItemsV2) spend a lump (Phoenix Feather flap = 20 %). Takes what is left if there is less. Returns the amount taken and
-- "empty" / "broke" when it hit 0.
function Meter:spend(now, amount)
	self:step(now)
	local take = math.min(self.value, math.max(0, amount or 0))
	self.value -= take
	if self.value <= 0 then
		self.value = 0
		self.active = false
		self.paused = nil
		if self.cfg.mode == "recharge" then
			self.brokenUntil = now + (self.cfg.breakLockout or 0)
			self.rechargeFrom = self.brokenUntil
			return take, "broke"
		end
		return take, "empty"
	end
	return take, nil
end

function Meter:refill(now)
	self:step(now)
	self.value = self.cfg.max
	self.brokenUntil = nil
end

function Meter:percent() return math.clamp(self.value / self.cfg.max * 100, 0, 100) end

-- "active" | "broken" | "empty" | "waiting" (lowered, recharge not started) | "recharging" | "ready"
function Meter:state(now)
	self:step(now)
	if self.active then return "active" end
	if self.brokenUntil then return "broken" end
	if self.cfg.mode == "fuel" then return self.value <= 0 and "empty" or "ready" end
	if self.value >= self.cfg.max then return "ready" end
	if now < self.rechargeFrom then return "waiting" end
	return "recharging"
end

-- the client's text for the pill
function Meter.text(state, pct, brokenLeft)
	if state == "broken" then return string.format("BROKEN %.1f", math.max(0, brokenLeft or 0)) end
	if state == "empty" then return "EMPTY" end
	if state == "recharging" then return string.format("RECHARGING %d%%", math.floor(pct + 0.5)) end
	return string.format("%d%%", math.floor(pct + 0.5))
end

return Meter
