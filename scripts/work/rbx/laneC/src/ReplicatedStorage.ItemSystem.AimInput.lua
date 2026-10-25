-- AimInput (Tab, v196): how TOUCH and GAMEPAD players aim and fire the charge / throw items.
-- Why (Nguyen, Oct 12: "I can't aim on iPad... there's no throwing arrow or aim motion"): on touch, Roblox fires the
-- tool's Activated + Deactivated together on a tap, so the draw began and released in the same instant (no arc ever
-- showed) and the shot went to the hidden SCREEN CENTRE, not where you tapped. v194 also hid the centre dot, so nothing
-- on screen said where a tap would go. Now (touch):
--   * TAP a spot in the world      -> the shot goes to the spot you tapped (straight items straight at it, arc items
--                                     solve the arc to land on it when they can reach it).
--   * HOLD a finger still (0.16 s) -> the white arc + landing ring appear and follow your finger; the camera holds
--                                     still while you aim; DRAG to move the ring onto someone; LET GO to fire.
--   * a finger that starts moving straight away is a normal camera drag and never fires.
--   * touches on any button / the hotbar / the joystick (bottom-left) / the jump button are never aim touches.
--   The orange ITEM button still works too (hold = aim from the screen centre, a tiny dot marks the centre).
-- Gamepad: R2 held = draw from the screen centre (tiny centre dot while drawing), release = fire.
-- env: { uis, camera(), clock(), AimController, def(), active(), charging(), down(), up(), freeze(on), menuOpen() }
local AimInput = {}
AimInput.__index = AimInput
AimInput.HOLD_T = 0.16
AimInput.TAP_MOVE = 18

function AimInput.new(env)
	local self = setmetatable({ env = env, conns = {}, phase = nil }, AimInput)
	local uis = env.uis
	table.insert(self.conns, uis.InputBegan:Connect(function(i, gp) self:began(i, gp) end))
	table.insert(self.conns, uis.InputChanged:Connect(function(i, gp) self:changed(i, gp) end))
	table.insert(self.conns, uis.InputEnded:Connect(function(i, gp) self:ended(i, gp) end))
	return self
end

local function isTouch(i) return i.UserInputType == Enum.UserInputType.Touch end
local function isFire(i) return i.KeyCode == Enum.KeyCode.ButtonR2 end
local function pos2(i) return Vector2.new(i.Position.X, i.Position.Y) end

-- the movement thumbstick lives bottom-left (dynamic or classic); a touch that starts there is never an aim
function AimInput:inStickZone(p)
	local cam = self.env.camera()
	local vp = cam and cam.ViewportSize
	if not vp then return false end
	return p.X < vp.X * 0.38 and p.Y > vp.Y * 0.4
end

-- the last world touch anyone made (target items use it so a tap on someone picks them)
function AimInput:recentTouch(maxAge)
	if self.lastTouch and self.env.clock() - self.lastTouchAt <= (maxAge or 0.6) then return self.lastTouch end
	return nil
end

function AimInput:began(i, gp)
	local env = self.env
	if isTouch(i) then
		if gp then return end
		local p = pos2(i)
		if self:inStickZone(p) then return end
		self.lastTouch, self.lastTouchAt = p, env.clock()
		if self.touch or not env.active() then return end
		local AC = env.AimController
		AC.setOverride({ x = p.X, y = p.Y })
		local ok, world = pcall(AC.aimPoint, nil, env.def())
		AC.setOverride(nil)
		self.touch, self.p0, self.p, self.t0, self.phase = i, p, p, env.clock(), "pending"
		self.tapWorld = ok and world or nil
	elseif isFire(i) then
		if self.pad or (env.menuOpen and env.menuOpen()) or not env.active() then return end
		self.pad = true
		env.down()
	end
end

function AimInput:changed(i, _gp)
	if i ~= self.touch or not self.touch then return end
	local p = pos2(i)
	self.p = p
	if self.phase == "pending" and (p - self.p0).Magnitude > AimInput.TAP_MOVE then
		self.phase = "drag" -- a camera drag: never fires
	elseif self.phase == "aim" then
		self.env.AimController.setOverride({ x = p.X, y = p.Y })
	end
end

-- every frame (ItemClient's RenderStepped): a finger held still long enough becomes an aim
function AimInput:step()
	local env = self.env
	if self.phase == "pending" and env.clock() - self.t0 >= AimInput.HOLD_T then
		if not env.active() then self:clearTouch() return end
		self.phase = "aim"
		env.AimController.setOverride({ x = self.p.X, y = self.p.Y })
		env.down()
		if env.charging() then
			env.freeze(true)
		else
			self.phase = "dead" -- cooldown / not in a round: ItemClient already said why
			env.AimController.setOverride(nil)
		end
	end
end

function AimInput:clearTouch()
	if self.phase == "aim" then self.env.freeze(false) end
	self.env.AimController.setOverride(nil)
	self.touch, self.phase, self.tapWorld = nil, nil, nil
end

function AimInput:ended(i, _gp)
	local env = self.env
	if self.touch and i == self.touch then
		local AC = env.AimController
		if self.phase == "pending" then -- a TAP: fire at the tapped spot
			if self.tapWorld and env.active() and (self.p - self.p0).Magnitude <= AimInput.TAP_MOVE then
				AC.setOverride({ world = self.tapWorld, assist = 1 })
				env.down()
				if env.charging() then env.up() end
			end
		elseif self.phase == "aim" then
			AC.setOverride({ x = self.p.X, y = self.p.Y })
			if env.charging() then env.up() end
		end
		self:clearTouch()
	elseif isFire(i) and self.pad then
		self.pad = false
		env.up()
	end
end

function AimInput:aiming() return self.phase == "aim" end

-- unequip / death / round end: let go of everything (camera back to normal)
function AimInput:reset()
	self:clearTouch()
	self.pad = false
end

return AimInput
