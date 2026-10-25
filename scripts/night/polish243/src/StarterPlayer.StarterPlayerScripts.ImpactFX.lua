-- ImpactFX (Tab, SOP Test polish, Oct 14 2026). CLIENT ONLY, VISUALS ONLY: nothing here touches knockback, hits, damage,
-- cooldowns, physics, remotes or who wins. Everything it makes is local to this screen (workspace.SOPImpactFX).
--   * HIT SPARKS: every time the server's KnockTag stamps a new hit on a body (LastHitTime changes on a player's character
--     or a bot), a short burst of white-gold sparks flies out of that body in the direction of the hit, with a quick
--     star flash. Makes every hit readable from across the gap. Same trigger KnockoffFX and KillCam already read.
--   * LANDING PUFFS: a body that lands on a pillar top after a big drop or launch (falling faster than 70 studs/s, i.e. a ~12-stud drop; plain jumps don't puff) kicks
--     up a soft dust puff tinted with that pillar's own colour.
-- Settings: off with Low Detail or Disable Visual Effects; Reduced Motion keeps the sparks but drops the star flash.
-- Cheap: at most one burst per body per 0.12 s, nothing further than 260 studs from the camera, parts auto-removed.
-- ROLLBACK: StarterPlayerScripts.ImpactFX.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer

local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local PUFF_TEX = "rbxasset://textures/particles/smoke_main.dds"
local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 205, 70)
local LAND_VY = -70      -- studs/s downward for a landing puff: a ~12-stud drop or a launch (a plain jump lands at ~-50)
local MAX_DIST = 260

local fxFolder = workspace:FindFirstChild("SOPImpactFX")
if not fxFolder then
	fxFolder = Instance.new("Folder")
	fxFolder.Name = "SOPImpactFX"
	fxFolder.Parent = workspace
end

local function fxOff()
	return player:GetAttribute("DisableVisualEffects") == true or player:GetAttribute("LowDetailMode") == true
end
local function reduced() return player:GetAttribute("ReducedMotion") == true end

local function near(pos)
	local cam = workspace.CurrentCamera
	if not cam then return true end
	return (cam.CFrame.Position - pos).Magnitude <= MAX_DIST
end

local function holder(cf, life)
	local p = Instance.new("Part")
	p.Name = "ImpactFX"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = fxFolder
	Debris:AddItem(p, life)
	return p
end

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end

-- the attacker's body by name (KnockTag stores LastHitBy = the hitter's character / bot name)
local function bodyNamed(name)
	if not name then return nil end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character and p.Character.Name == name then return p.Character end
	end
	local bots = workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(name) or nil
end

local function hitBurst(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local pos = root.Position + Vector3.new(0, 0.6, 0)
	if not near(pos) then return false end
	local dir = Vector3.new(0, 1, 0)
	local by = bodyNamed(model:GetAttribute("LastHitBy"))
	local byRoot = by and by:FindFirstChild("HumanoidRootPart")
	if byRoot then
		local d = pos - byRoot.Position
		d = Vector3.new(d.X, math.max(d.Y, 0) + 0.35 * d.Magnitude, d.Z)
		if d.Magnitude > 0.1 then dir = d.Unit end
	end
	-- the holder's top face points along the hit, so EmissionDirection Top sprays the sparks that way
	local look = math.abs(dir.Y) > 0.98 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)
	local cf = CFrame.lookAt(pos, pos + dir, look) * CFrame.Angles(-math.pi / 2, 0, 0)
	local h = holder(cf, 1)
	local sparks = emitter(h, {
		Name = "Sparks", Texture = SPARK_TEX, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(18, 32), SpreadAngle = Vector2.new(38, 38), Drag = 7,
		Lifetime = NumberRange.new(0.16, 0.32), LightEmission = 0.8, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) }),
		Color = ColorSequence.new(WHITE, GOLD), Rotation = NumberRange.new(0, 360),
	})
	sparks:Emit(11)
	if not reduced() then
		local flash = emitter(h, {
			Name = "Flash", Texture = SPARK_TEX, Speed = NumberRange.new(0, 0), LockedToPart = true,
			Lifetime = NumberRange.new(0.12, 0.12), LightEmission = 1, LightInfluence = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3.4), NumberSequenceKeypoint.new(1, 0) }),
			Color = ColorSequence.new(WHITE), Rotation = NumberRange.new(0, 360),
		})
		flash:Emit(1)
	end
	return true
end

local function landPuff(pos, color)
	if not near(pos) then return false end
	local h = holder(CFrame.new(pos + Vector3.new(0, 0.3, 0)), 1.2)
	local tint = color:Lerp(WHITE, 0.55)
	local puff = emitter(h, {
		Name = "Puff", Texture = PUFF_TEX, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(9, 14), SpreadAngle = Vector2.new(85, 85), Drag = 6,
		Acceleration = Vector3.new(0, -4, 0), Lifetime = NumberRange.new(0.35, 0.55), LightInfluence = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 3.2) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(tint), Rotation = NumberRange.new(0, 360),
	})
	puff:Emit(14)
	return true
end

local rayParams = nil
local function pillarBelow(pos)
	local arena = workspace:FindFirstChild("Arena")
	if not arena then return nil end
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.FilterDescendantsInstances = { arena }
	end
	local ok, hit = pcall(function() return workspace:Raycast(pos, Vector3.new(0, -6, 0), rayParams) end)
	if ok and hit and hit.Instance and hit.Instance:IsA("BasePart") then return hit end
	return nil
end

local tracked = {}
local function track(model)
	if tracked[model] then return end
	local st = { lastBurst = 0, vy = 0 }
	tracked[model] = st
	st.conn = model:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		if fxOff() or model:GetAttribute("LastHitTime") == nil then return end
		local now = os.clock()
		if now - st.lastBurst < 0.12 then return end
		st.lastBurst = now
		pcall(hitBurst, model)
	end)
end
local function untrack(model)
	local st = tracked[model]
	if st and st.conn then st.conn:Disconnect() end
	tracked[model] = nil
end

local function scan()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then track(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in ipairs(bots:GetChildren()) do if b:IsA("Model") then track(b) end end end
	for m in pairs(tracked) do if not m.Parent then untrack(m) end end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.5 then acc = 0 scan() end
	if fxOff() then return end
	for model, st in pairs(tracked) do
		local r = model:FindFirstChild("HumanoidRootPart")
		if r then
			local vy = r.AssemblyLinearVelocity.Y
			-- landed: last frame we were dropping fast, now we've stopped, and there's a pillar right under our feet
			if st.vy < LAND_VY and vy > -6 then
				local hit = pillarBelow(r.Position)
				if hit then pcall(landPuff, hit.Position, hit.Instance.Color) end
			end
			st.vy = vy
		end
	end
end)

-- for the Lune harness
_G.SOPImpactFX = { hitBurst = hitBurst, landPuff = landPuff, scan = scan, tracked = tracked }
