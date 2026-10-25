-- AimController (Tab, v96 item overhaul): the ONE BedWars-style aiming system every ranged / throwable item shares.
-- Hold (mouse button, screen touch, gamepad R2 or the mobile FIRE button) to draw: the camera eases over the right
-- shoulder, the character turns with the camera, and a thin clean white arc shows exactly where the shot will fly
-- (same Ballistics path the server simulates), fading at the end with a small landing ring. Release to fire.
-- v194: the shot is launched with Ballistics.aimDir (per-item assist from Defs.Ballistics): guns fly straight to the aim
-- point, bows are drop-corrected, thrown things keep a real arc. No crosshair (the arc + ring are the aim).
-- v196: touch aims from the finger (tap = fire at the tapped spot, hold = arc follows the finger), see AimInput.
-- Usage: local aim = AimController.new(def, getOrigin) ; aim:begin() ; aim:update() every frame ; aim:release() -> origin, dir, charge
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))

local AimController = {}
AimController.__index = AimController

local SHOULDER = Vector3.new(1.7, 0.35, 0)
local FOV_DROP = 6
local LINE = Color3.fromRGB(255, 255, 255)
local FULL = Color3.fromRGB(255, 226, 120)

local player = Players.LocalPlayer

-- one shared beam + landing ring (parented to Terrain so attachment CFrames are world CFrames)
local beam, a0, a1, ring
local function ensureVisuals()
	if beam and beam.Parent then return end
	local terrain = Workspace.Terrain
	a0 = Instance.new("Attachment") a0.Name = "SOPAimA0" a0.Parent = terrain
	a1 = Instance.new("Attachment") a1.Name = "SOPAimA1" a1.Parent = terrain
	beam = Instance.new("Beam")
	beam.Name = "SOPAimArc"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = 0.13
	beam.Width1 = 0.09
	beam.FaceCamera = true
	beam.Segments = 64
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 2
	beam.Color = ColorSequence.new(LINE)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(0.08, 0.12),
		NumberSequenceKeypoint.new(0.8, 0.22),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Enabled = false
	beam.Parent = terrain
	ring = Instance.new("Part")
	ring.Name = "SOPAimRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.06, 1.6, 1.6)
	ring.Material = Enum.Material.Neon
	ring.Color = LINE
	ring.Transparency = 1
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = Workspace.CurrentCamera
end

-- v107: items that don't fly a parabola (the Boomerang's out-and-back loop) preview their path as a chain of short
-- straight beam segments instead of the one curved arc beam
local SEGS = 18
local segA, segB
local function ensureSegments()
	if segA and segA[1] and segA[1].Parent then return end
	local terrain = Workspace.Terrain
	segA, segB = {}, {}
	for i = 0, SEGS do
		local a = Instance.new("Attachment") a.Name = "SOPAimSeg" .. i a.Parent = terrain
		segA[i] = a
	end
	for i = 1, SEGS do
		local b = Instance.new("Beam")
		b.Name = "SOPAimSegBeam" .. i
		b.Attachment0 = segA[i - 1] b.Attachment1 = segA[i]
		b.Width0 = 0.11 b.Width1 = 0.11
		b.FaceCamera = true b.Segments = 1
		b.LightEmission = 1 b.LightInfluence = 0 b.Brightness = 2
		b.Color = ColorSequence.new(LINE)
		b.Enabled = false
		b.Parent = terrain
		segB[i] = b
	end
end
local function hideSegments()
	if segB then for i = 1, SEGS do segB[i].Enabled = false end end
end

function AimController.new(def, getOrigin)
	local self = setmetatable({}, AimController)
	self.def = def
	self.getOrigin = getOrigin
	self.charging = false
	self.charge = 0
	return self
end

local function castParams()
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { Workspace.CurrentCamera }
	if player.Character then table.insert(ex, player.Character) end
	local pf = Workspace:FindFirstChild("SOPProjectiles")
	if pf then table.insert(ex, pf) end
	local fx = Workspace:FindFirstChild("SOPItemFX")
	if fx then table.insert(ex, fx) end
	p.FilterDescendantsInstances = ex
	p.IgnoreWater = true
	return p
end
AimController.castParams = castParams

-- the screen point you aim with: the mouse cursor on PC (unless shift lock / first person locks it to the centre),
-- the screen centre on touch and gamepad. v194: no crosshair is drawn anywhere (Nguyen); on PC the normal mouse
-- cursor is the pointer, on touch / gamepad the arc + landing ring that appear while you draw are the aim.
-- v196 (touch aim, AimInput): an override aims from a finger's screen point ({x, y}) or at a fixed world point
-- ({world, assist}: a tap); nil = the normal device aim
local override = nil
function AimController.setOverride(o) override = o end
function AimController.hasOverride() return override ~= nil end
local function padInput()
	local ok, lit = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and string.find(tostring(lit), "Gamepad", 1, true) ~= nil
end
AimController.padInput = padInput
function AimController.screenPoint()
	local cam = Workspace.CurrentCamera
	local vp = cam.ViewportSize
	if override and override.x then return override.x, override.y, true end
	if not padInput() and UserInputService.MouseEnabled and not UserInputService.TouchEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local m = UserInputService:GetMouseLocation()
		return m.X, m.Y, false
	end
	return vp.X / 2, vp.Y / 2, true
end

-- v194 gentle aim help for centre aiming (touch / gamepad / shift lock): if the centre ray passes within ASSIST_DEG of
-- someone's body (and nothing is in the way), the aim point snaps to the middle of their body. Off for the PC mouse.
local ASSIST_DEG, ASSIST_PERP, ASSIST_RANGE = 2.5, 1.4, 260
local function fighterModels()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p.Character then table.insert(list, p.Character) end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(list, m) end end
	return list
end
local function isCharacterPart(inst)
	local m = inst and inst:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end
function AimController.assistTarget(ray, params)
	local o, dir = ray.Origin, ray.Direction.Unit
	local best, bestAng = nil, math.huge
	for _, m in ipairs(fighterModels()) do
		local root = m:FindFirstChild("HumanoidRootPart")
		local hum = m:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local to = root.Position - o
			local along = to:Dot(dir)
			if along > 2 and along < ASSIST_RANGE then
				local perp = (to - dir * along).Magnitude
				local ang = math.deg(math.atan2(perp, along))
				if (ang <= ASSIST_DEG or perp <= ASSIST_PERP) and ang < bestAng then
					local hit = Workspace:Raycast(o, to, params)
					if not hit or hit.Instance:IsDescendantOf(m) then best, bestAng = root, ang end
				end
			end
		end
	end
	return best and best.Position or nil
end

-- where you are aiming in the world (v194: def lets an arcing item aim at a sensible distance when the ray hits sky)
local NO_HIT_RANGE = 80
function AimController.aimPoint(params, def)
	local cam = Workspace.CurrentCamera
	if override and override.world then -- v196: a tap's world point (already assisted when it was tapped)
		local o = cam.CFrame.Position
		local d = override.world - o
		return override.world, { Origin = o, Direction = d.Magnitude > 1e-3 and d.Unit or cam.CFrame.LookVector }, true
	end
	local sx, sy, centred = AimController.screenPoint()
	local ray = cam:ViewportPointToRay(sx, sy)
	params = params or castParams()
	local res = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if centred and not (res and isCharacterPart(res.Instance)) then
		local snap = AimController.assistTarget(ray, params)
		if snap then return snap, ray, true end
	end
	if res then return res.Position, ray, false end
	local far = (def and def.proj and (def.proj.gravity or 0) > 1e-3) and NO_HIT_RANGE or 1000
	return ray.Origin + ray.Direction.Unit * far, ray, false
end

-- the camera's resting FOV / offset, read only when no aim tween is moving them (so quick re-draws never drift them)
local baseFov, baseOffset, settleAt = nil, nil, 0

function AimController:begin()
	if self.charging then return end
	ensureVisuals()
	self.charging = true
	self.t0 = os.clock()
	self.charge = 0
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	self.hum = hum
	local cam = Workspace.CurrentCamera
	local settled = os.clock() >= settleAt
	if settled or not baseFov then baseFov = cam.FieldOfView end
	if hum then
		if settled or not baseOffset then baseOffset = hum.CameraOffset end
		self.prevAuto = hum.AutoRotate
		hum.AutoRotate = false
		if self.offTween then self.offTween:Cancel() end
		self.offTween = TweenService:Create(hum, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CameraOffset = baseOffset + SHOULDER })
		self.offTween:Play()
	end
	if self.fovTween then self.fovTween:Cancel() end
	self.fovTween = TweenService:Create(cam, TweenInfo.new(self.def.chargeTime or 0.6, Enum.EasingStyle.Quad), { FieldOfView = baseFov - FOV_DROP })
	self.fovTween:Play()
	settleAt = math.huge
	beam.Enabled = true
end

function AimController:_restore()
	local hum = self.hum
	if hum and hum.Parent then
		if self.offTween then self.offTween:Cancel() end
		self.offTween = TweenService:Create(hum, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CameraOffset = baseOffset or Vector3.zero })
		self.offTween:Play()
		if self.prevAuto ~= nil then hum.AutoRotate = self.prevAuto end
	end
	local cam = Workspace.CurrentCamera
	if self.fovTween then self.fovTween:Cancel() end
	if baseFov then
		self.fovTween = TweenService:Create(cam, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { FieldOfView = baseFov })
		self.fovTween:Play()
	end
	settleAt = os.clock() + 0.3
	if beam then beam.Enabled = false end
	if ring then ring.Transparency = 1 end
	hideSegments()
end

-- returns origin, dir, charge for the current frame (also draws the arc)
function AimController:update()
	if not self.charging then return nil end
	local def = self.def
	self.charge = math.clamp((os.clock() - self.t0) / (def.chargeTime or 0.6), 0, 1)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	-- the body faces where you aim (the camera direction, or the mouse ray on PC)
	local cam = Workspace.CurrentCamera
	local params = castParams()
	local target, ray = AimController.aimPoint(params, def)
	local look = ray.Direction.Unit
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.05 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
	local origin = self.getOrigin()
	local charge = math.max(self.charge, def.minCharge or 0)
	local speed = Ballistics.speedFor(def.proj, charge)
	-- v194: the launch corrects the drop by the item's assist (guns / bows: lands exactly on the aim point)
	local dir = (target - origin).Magnitude >= 1 and Ballistics.aimDir(def.proj, origin, target, speed, override and override.assist) or look
	dir = dir.Unit
	local v0 = dir * speed
	if def.proj.path then -- v107 Boomerang: preview the whole out-and-back loop, cut where it would hit a wall
		ensureSegments()
		beam.Enabled = false
		local T = Ballistics.pathLife(def.proj, v0)
		local full = self.charge >= 1
		local prev = origin
		local stopped = false
		segA[0].WorldPosition = origin
		for i = 1, SEGS do
			local p = Ballistics.pathPos(def.proj, origin, v0, T * i / SEGS)
			if not stopped then
				local r = Workspace:Raycast(prev, p - prev, params)
				if r then p = r.Position stopped = true end
			else
				p = prev
			end
			segA[i].WorldPosition = p
			local b = segB[i]
			b.Enabled = (p - prev).Magnitude > 0.05
			b.Color = ColorSequence.new(full and FULL or LINE)
			local k0, k1 = (i - 1) / SEGS, i / SEGS -- fades out along the way back
			b.Transparency = NumberSequence.new(0.1 + 0.6 * k0, 0.1 + 0.6 * k1)
			prev = p
		end
		ring.Transparency = 1
		return origin, dir, charge
	end
	local g = def.proj.gravity
	local t1, hitPos, hitInst, normal = Ballistics.trace(origin, v0, g, def.proj.life, 1 / 30, function(a, b)
		local r = Workspace:Raycast(a, b - a, params)
		if r then return r.Position, r.Instance, r.Normal end
		return nil
	end)
	t1 = math.max(t1, 0.02)
	local c0, c1, cf0, cf1 = Ballistics.beamCurve(origin, v0, g, t1)
	a0.WorldCFrame = cf0
	a1.WorldCFrame = cf1
	beam.CurveSize0 = c0
	beam.CurveSize1 = c1
	local full = self.charge >= 1
	beam.Color = ColorSequence.new(full and FULL or LINE)
	beam.Width0 = full and 0.15 or 0.12
	if hitInst then
		local n = normal or Vector3.new(0, 1, 0)
		ring.CFrame = CFrame.lookAt(hitPos, hitPos + n) * CFrame.Angles(0, math.rad(90), 0)
		ring.Color = full and FULL or LINE
		ring.Transparency = 0.35
	else
		ring.Transparency = 1
	end
	return origin, dir, charge
end

function AimController:release()
	if not self.charging then return nil end
	local origin, dir, charge = self:update()
	self.charging = false
	self:_restore()
	return origin, dir, charge
end

function AimController:cancel()
	if not self.charging then return end
	self.charging = false
	self:_restore()
end

return AimController
