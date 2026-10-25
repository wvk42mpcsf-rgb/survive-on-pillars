-- SOP Test v228 (Tab, Oct 13 2026): layered realistic splash (see the splashes section); the rest is v208.
-- SOP Test v208 (Tab, Oct 13 2026): REALISTIC water. Replaces v207's toon look (Nguyen: "more realistic, no cartoony").
-- VISUAL ONLY, on this client. It only READS where the water already is (the server's KillPlane during the rise, else
-- the round's WaterLevel %). The rising water itself (RoundSystem: trigger, speed, heights, timing), the drown check
-- (WaterDeath), WaterImmune, the KillPlane and the timer are NOT touched by this script.
-- The water surface itself is Roblox terrain water (deep teal ocean colour, reflections and swell set on Terrain).
-- This script adds only what terrain water can't do, all in a local folder workspace.SOPWaterFX (anchored, no collision,
-- no touch, no query, no shadow):
--   * subtle broken whitewater + drifting froth where the sea meets each pillar, riding the water as it rises
--   * white spray off the pillars now and then (more while the water rises)
--   * realistic splashes (white spray crown, droplets, mist, a whitewater patch), sized to the impact: players and bots
--     falling in, items/projectiles landing, and a surge of spray round the arena + at every pillar when the rise starts
-- v207's toon foam rings, wave-ring decals, ripple-line sheen and sparkle glints are gone.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer

local SEA_Y = 0            -- normal sea surface (terrain top)
local MAX_Y = 195          -- RoundSystem maxWaterY (read only)
local HIDE_Y = 160         -- above the capitals the pillars are under water: no pillar foam / spray
local CX, CZ, HALF = 200, 0, 362 -- the 724 x 724 water area RoundSystem uses
local IMG_WW = "rbxassetid://87004824439030"     -- broken whitewater lace, fades out from the pillar (v208)
local TEX_SPRAY = "rbxassetid://74946196921889"   -- v228: white spray, 4x4 flipbook (was 242203531, which is a place, not an image: it never showed)
local TEX_CROWN = "rbxassetid://95077985098678"  -- v228: splash crown + jet, 4x4 flipbook (bottom-centred)
local TEX_DROP = "rbxassetid://102205518711597"   -- v228: stretched water droplet (used VelocityParallel)
local IMG_FOAMRING = "rbxassetid://99331804061302" -- v228: broken white foam ring (flat on the water)
local IMG_RIPPLE = "rbxassetid://108341852418180"  -- v228: soft ripple ring
local SND_SPLASH_HEAVY = "rbxassetid://9120585252" -- v228: big water splash (dive in), bodies
local SND_SPLASH_LIGHT = "rbxassetid://126105529228330" -- small splash, items
local TEX_MIST = "rbxassetid://258128463"
local WHITE = Color3.fromRGB(248, 250, 252)
local SPRAY = Color3.fromRGB(226, 234, 240)   -- spray in shadow: a cool off-white, never coloured
local MIST = Color3.fromRGB(236, 241, 245)
local DROPTINT = Color3.fromRGB(214, 244, 248) -- droplets catch a hint of the turquoise water

local old = workspace:FindFirstChild("SOPWaterFX")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPWaterFX"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end -- (the test emulator's workspace is a stand-in)

local function vpart(name, size, cf, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf or CFrame.new(CX, SEA_Y, CZ)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Transparency = 1
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent or folder
	return p
end
local function decal(p, img, tr, z)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.Texture = img
	d.Transparency = tr
	d.ZIndex = z or 1
	d.Color3 = WHITE
	d.Parent = p
	return d
end
local function ns(t) local k = {} for i = 1, #t, 2 do table.insert(k, NumberSequenceKeypoint.new(t[i], t[i + 1])) end return NumberSequence.new(k) end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.LightInfluence = 1 -- lit by the sun like real water spray (no glow)
	if props.Texture == TEX_SPRAY or props.Texture == TEX_CROWN then -- the v228 spray texture is a 4x4 flipbook: play it once over each particle's life
		pcall(function() e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4 e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot end)
	end
	for k, v in pairs(props) do pcall(function() e[k] = v end) end
	e.Parent = parent
	return e
end
local function emit(e, n) if e and n > 0 then pcall(function() e:Emit(math.floor(n)) end) end end

---------------------------------------------------------------- where the water is (read only)
local rising, pct, burstDone = false, 0, false
local killPlane, nextLook = nil, 0
local function findKillPlane()
	local arena = workspace:FindFirstChild("Arena")
	local wc = arena and arena:FindFirstChild("WaterController")
	return wc and wc:FindFirstChild("KillPlane")
end
local function rawSurface() -- continuous water line
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then killPlane = findKillPlane() nextLook = now + 2 end
	if killPlane and killPlane.Parent and killPlane.Position.Y > -40 then
		return math.max(SEA_Y, killPlane.Position.Y - 1) -- the drown line the server sets during the rise
	elseif rising then
		return math.max(SEA_Y, MAX_Y * math.clamp(pct / 100, 0, 1))
	end
	return SEA_Y
end
local function terrainTop() return math.max(SEA_Y, math.floor(rawSurface() / 4) * 4) end -- terrain shows in 4-stud steps
local curY = SEA_Y

---------------------------------------------------------------- pillars: subtle whitewater, froth, spray
local pillars = {} -- [shaft] = data
local function addPillar(shaft, idx)
	local pos = shaft.Position
	local r = math.max(shaft.Size.X, shaft.Size.Z) / 2
	local d = { x = pos.X, z = pos.Z, r = r, spin = math.random() * math.pi * 2, dir = (idx % 2 == 0) and 1 or -1, sprays = {} }
	-- the lace texture puts the pillar edge at 34% of the decal's half-width
	d.ww = vpart("Whitewater", Vector3.new(r * 2 / 0.34, 0.05, r * 2 / 0.34), CFrame.new(pos.X, SEA_Y, pos.Z))
	d.wwD = decal(d.ww, IMG_WW, 0.5, 1)
	-- froth: thin drifting foam right at the waterline
	d.froth = vpart("Froth", Vector3.new(r * 2 + 1, 0.4, r * 2 + 1), CFrame.new(pos.X, SEA_Y, pos.Z))
	d.frothE = emitter(d.froth, {
		Texture = TEX_MIST, Color = ColorSequence.new(WHITE), LightEmission = 0, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Size = ns({ 0, 0.8, 0.5, 1.6, 1, 0.4 }), Transparency = ns({ 0, 0.6, 0.6, 0.75, 1, 1 }), Lifetime = NumberRange.new(1, 2),
		Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, 0.4, 0), Drag = 3, Rate = 4,
	})
	-- spray points around the pillar, tilted outward-up: the swell slapping the stone
	for k = 1, 8 do
		local a = (k / 8) * math.pi * 2
		local att = Instance.new("Attachment")
		att.CFrame = CFrame.new(math.cos(a) * (r + 0.5), 0.2, math.sin(a) * (r + 0.5)) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -math.rad(25))
		att.Parent = d.froth
		d.sprays[k] = emitter(att, {
			Texture = TEX_SPRAY, Color = ColorSequence.new(WHITE, SPRAY), LightEmission = 0,
			Size = ns({ 0, 0.35, 0.3, 0.9, 1, 0.1 }), Transparency = ns({ 0, 0.2, 0.6, 0.45, 1, 1 }), Lifetime = NumberRange.new(0.45, 0.85),
			Speed = NumberRange.new(7, 15), SpreadAngle = Vector2.new(18, 26), Acceleration = Vector3.new(0, -50, 0), Drag = 1.5,
			EmissionDirection = Enum.NormalId.Top,
		})
	end
	-- a puff of fine mist with each slap
	d.mist = emitter(d.froth, {
		Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
		Size = ns({ 0, 1.2, 1, 3.5 }), Transparency = ns({ 0, 0.75, 1, 1 }), Lifetime = NumberRange.new(1, 1.8),
		Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 1.5, 0), Drag = 4,
	})
	pillars[shaft] = d
end
local function scanPillars()
	local arena = workspace:FindFirstChild("Arena")
	if not arena then return end
	local i = 0
	for _, m in arena:GetChildren() do
		if m:IsA("Model") then
			i += 1
			local shaft = m:FindFirstChild("shaft_geom", true)
			if shaft and shaft:IsA("BasePart") and not pillars[shaft] then
				local ok, err = pcall(addPillar, shaft, i)
				if not ok and not _G.SOPWaterFXPillarWarned then _G.SOPWaterFXPillarWarned = true warn("[WaterFX] pillar: " .. tostring(err)) end
			end
		end
	end
	for shaft, d in pairs(pillars) do
		if not shaft.Parent then
			for _, p in ipairs({ d.ww, d.froth }) do pcall(function() p:Destroy() end) end
			pillars[shaft] = nil
		end
	end
end

---------------------------------------------------------------- splashes (v228: layered realistic splash, sized to the impact)
-- Nguyen 8:57 PM Oct 13: "the splashes need to actually be realistic bro not some bs low quality effects".
-- Layers: (1) white crown + column (4x4 flipbook of a real splash, plays once in ~0.85 s), (2) droplets arcing out and
-- falling (stretched droplet, VelocityParallel), (3) a white foam ring spreading flat on the water (~1.5 s) + churned
-- whitewater in the middle, (4) soft light mist, (5) 1-2 ripple rings, (6) a heavy splash sound (bodies) / a light one (items).
-- Scale comes from the impact speed. Particle counts drop when many splashes overlap (12 at once stay light on mobile).
-- One splash per impact: a second call for the same impact (WaterFX's body check + KnockoffFX) returns the first one.
local budget, lastBudget = 10, os.clock()
local recent = {}   -- { x, z, t, s, h }
local sndTimes = {} -- recent splash sounds (cap)
local function splashScale(vy) return math.clamp(1.0 + math.max(0, -(vy or 0)) / 85, 1.0, 2.4) end -- body impact speed -> scale
_G.SOPSplashScale = splashScale
local function splashSound(holder, s, heavy)
	local now = os.clock()
	local n = 0
	for i = #sndTimes, 1, -1 do if now - sndTimes[i] > 0.6 then table.remove(sndTimes, i) else n += 1 end end
	if n >= 3 then return end
	table.insert(sndTimes, now)
	local snd = Instance.new("Sound")
	if heavy then
		snd.SoundId = SND_SPLASH_HEAVY
		snd.Volume = math.min(1.6, 0.75 + 0.35 * s)
		snd.PlaybackSpeed = math.clamp(1.1 - 0.1 * s, 0.82, 1.05) + (math.random() - 0.5) * 0.06 -- bigger = deeper
	else
		snd.SoundId = SND_SPLASH_LIGHT
		snd.Volume = 0.3 + 0.25 * s
		snd.PlaybackSpeed = 1.05 + (math.random() - 0.5) * 0.12
	end
	pcall(function() snd.RollOffMinDistance = 25 snd.RollOffMaxDistance = 520 end)
	snd.Parent = holder
	pcall(function() snd:Play() end)
	return snd
end
local function splash(x, z, scale, y, force, opts)
	opts = type(opts) == "table" and opts or {}
	local now = os.clock()
	scale = math.clamp(scale or 1, 0.4, 2.6)
	for i = #recent, 1, -1 do
		local r = recent[i]
		if now - r.t > 1.6 then table.remove(recent, i)
		elseif now - r.t < 0.7 and (r.x - x) ^ 2 + (r.z - z) ^ 2 < 64 and scale <= r.s * 1.3 then
			return r.h -- same impact already splashed
		end
	end
	budget = math.min(12, budget + (now - lastBudget) * 10) lastBudget = now
	if budget < 1 and not force then return nil end
	budget = math.max(0, budget - 1)
	local s = scale
	local k = (#recent <= 5) and 1 or math.clamp(5 / #recent, 0.4, 1) -- many at once: fewer particles each
	y = (y or curY) + 0.2
	local holder = vpart("Splash", Vector3.new(1, 1, 1), CFrame.new(x, y, z))
	local ems = {}
	local function layer(props, n) local e = emitter(holder, props) emit(e, n * k) table.insert(ems, e) return e end
	-- (1) crown + column: a 16-frame flipbook of a real splash (a white crown wall thrown up, a jet rising in the middle,
	-- both breaking into spray and falling back), played once in ~0.85 s, standing upright on the water (FacingCameraWorldUp)
	local cs = 10 * s -- frame size in studs: the crown peaks ~half of it
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, 0.43 * cs, 0) -- the splash's base sits at the bottom of each frame
	att.Parent = holder
	local crownProps = { Texture = TEX_CROWN, Color = ColorSequence.new(WHITE), LightEmission = 0.2, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Size = ns({ 0, cs, 1, cs * 1.05 }), Transparency = ns({ 0, 0, 0.8, 0.05, 1, 0.3 }), Lifetime = NumberRange.new(0.8, 0.9),
		Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(-5, 5), EmissionDirection = Enum.NormalId.Top }
	local ce = emitter(att, crownProps) emit(ce, 1) table.insert(ems, ce)
	if s >= 1.2 then -- a second, slightly smaller crown just after: the splash has depth, not one flat card
		local att2 = Instance.new("Attachment")
		att2.Position = Vector3.new((math.random() - 0.5) * 0.6, 0.43 * cs * 0.82, (math.random() - 0.5) * 0.6)
		att2.Parent = holder
		crownProps.Size = ns({ 0, cs * 0.82, 1, cs * 0.86 })
		local ce2 = emitter(att2, crownProps) table.insert(ems, ce2)
		task.delay(0.06, function() emit(ce2, 1) end)
	end
	-- (2) droplets: stretched along their flight, arcing out and falling with gravity + a little drag
	layer({ Texture = TEX_DROP, Color = ColorSequence.new(WHITE, DROPTINT), LightEmission = 0.2, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.42 * s, 0.14 * s), NumberSequenceKeypoint.new(1, 0.26 * s, 0.08 * s) }),
		Transparency = ns({ 0, 0, 0.8, 0.1, 1, 1 }), Lifetime = NumberRange.new(0.8, 1.35),
		Speed = NumberRange.new(16 + 9 * s, 30 + 16 * s), SpreadAngle = Vector2.new(58, 58), Acceleration = Vector3.new(0, -110, 0), Drag = 0.6,
		EmissionDirection = Enum.NormalId.Top }, 16 + 18 * s)
	-- (4) soft, light mist hanging after the impact
	layer({ Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0.05,
		Size = ns({ 0, 1.4 * s, 1, 4.6 * s }), Transparency = ns({ 0, 0.82, 0.3, 0.74, 1, 1 }), Lifetime = NumberRange.new(1.2, 2.0),
		Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 1.5, 0), Drag = 4,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12) }, 3 + 4 * s)
	-- (3) white foam ring spreading flat on the water + churned whitewater left in the middle
	local foam = vpart("SplashFoam", Vector3.new(2.5 * s, 0.05, 2.5 * s), CFrame.new(x, y - 0.15, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local fd = decal(foam, IMG_FOAMRING, 0.03, 3)
	local patch = vpart("SplashFoam", Vector3.new(2.5 * s, 0.05, 2.5 * s), CFrame.new(x, y - 0.17, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local pd = decal(patch, IMG_WW, 0.2, 2)
	-- (5) ripple rings running out across the surface
	local rip1 = vpart("SplashRipple", Vector3.new(3 * s, 0.05, 3 * s), CFrame.new(x, y - 0.19, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	local rd1 = decal(rip1, IMG_RIPPLE, 0.35, 1)
	local rip2, rd2
	if s >= 0.9 then
		rip2 = vpart("SplashRipple", Vector3.new(2 * s, 0.05, 2 * s), CFrame.new(x, y - 0.2, z) * CFrame.Angles(0, math.random() * 6.28, 0))
		rd2 = decal(rip2, IMG_RIPPLE, 1, 1)
	end
	pcall(function()
		local qo = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(foam, qo, { Size = Vector3.new((10 + 5 * s) * s / 1.4, 0.05, (10 + 5 * s) * s / 1.4) }):Play()
		TweenService:Create(fd, TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		TweenService:Create(patch, TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(7 * s, 0.05, 7 * s) }):Play()
		TweenService:Create(pd, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		TweenService:Create(rip1, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = Vector3.new((18 + 8 * s) * s / 1.4, 0.05, (18 + 8 * s) * s / 1.4) }):Play()
		TweenService:Create(rd1, TweenInfo.new(1.7, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
		if rip2 then
			task.delay(0.3, function()
				pcall(function()
					rd2.Transparency = 0.5
					TweenService:Create(rip2, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Size = Vector3.new((12 + 6 * s) * s / 1.4, 0.05, (12 + 6 * s) * s / 1.4) }):Play()
					TweenService:Create(rd2, TweenInfo.new(1.5, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
				end)
			end)
		end
	end)
	-- (6) sound: a heavy splash for bodies, a light one for items (the rise surge stays silent)
	local wantSound = opts.sound
	if wantSound == nil then wantSound = not force end
	if wantSound then splashSound(holder, s, opts.heavy ~= false and s >= 1.0) end
	Debris:AddItem(holder, 2.7)
	Debris:AddItem(foam, 1.6)
	Debris:AddItem(patch, 2.7)
	Debris:AddItem(rip1, 1.8)
	if rip2 then Debris:AddItem(rip2, 1.9) end
	local h = { holder = holder, ems = ems, t = now, s = s }
	table.insert(recent, { x = x, z = z, t = now, s = s, h = h })
	return h
end
_G.SOPWaterSplash = splash -- other client scripts may call this (x, z, scale)

local function inArena(p) return math.abs(p.X - CX) < HALF and math.abs(p.Z - CZ) < HALF end

-- anyone hitting the water: every player's body and every bot (falling in, or the water rising over them)
local bodies = {}
local function checkBodies(s)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local h = c and c:FindFirstChild("HumanoidRootPart")
		if h then table.insert(list, h) end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in bots:GetChildren() do local h = b:FindFirstChild("HumanoidRootPart") if h then table.insert(list, h) end end end
	local now = os.clock()
	for _, h in ipairs(list) do
		local pos = h.Position
		local st = bodies[h]
		if not st then
			bodies[h] = { above = pos.Y > s + 1.5, y = pos.Y, t = 0 }
		else
			if st.above and pos.Y < s + 0.5 and st.y - pos.Y < 40 and inArena(pos) and now - st.t > 1.5 then
				st.t = now
				local vy = 0
				pcall(function() vy = h.AssemblyLinearVelocity.Y end)
				splash(pos.X, pos.Z, splashScale(vy), nil, nil, { sound = true })
				st.above = false
			elseif not st.above and pos.Y > s + 1.5 then
				st.above = true
			end
			st.y = pos.Y
		end
	end
	for h in pairs(bodies) do if not h.Parent then bodies[h] = nil end end
end

-- items / projectiles hitting the water: anything new in the world that is not a body
local items, nItems = {}, 0
local function isBody(inst)
	local m = inst:FindFirstAncestorOfClass("Model")
	while m do
		if m:FindFirstChildOfClass("Humanoid") then return true end
		m = m.Parent and m.Parent:FindFirstAncestorOfClass("Model")
	end
	return false
end
pcall(function() workspace.DescendantAdded:Connect(function(inst)
	if nItems >= 160 or not inst:IsA("BasePart") or inst:IsDescendantOf(folder) then return end
	task.defer(function()
		if not inst.Parent or items[inst] or inst.Size.Magnitude > 40 or isBody(inst) then return end
		items[inst] = { y = inst.Position.Y, born = os.clock() }
		nItems += 1
	end)
end) end)
local function checkItems(s)
	local now = os.clock()
	for p, st in pairs(items) do
		local alive = p.Parent ~= nil and now - st.born < 15
		if alive then
			local pos = p.Position
			if st.y > s + 0.3 and pos.Y <= s + 0.3 and st.y - pos.Y < 60 and inArena(pos) then
				splash(pos.X, pos.Z, math.clamp(0.6 + p.Size.Magnitude / 10, 0.6, 1.4), nil, nil, { heavy = false })
				alive = false
			else
				st.y = pos.Y
			end
		end
		if not alive then items[p] = nil nItems -= 1 end
	end
end

-- the moment the water starts rising: spray bursts off every pillar and a surge of white spray runs round the arena edge
local function riseBurst()
	for _, d in pairs(pillars) do
		for _, e in ipairs(d.sprays) do emit(e, 18) end
		emit(d.frothE, 30)
		emit(d.mist, 12)
		splash(d.x + d.r + 2, d.z, 1.5, SEA_Y, true)
	end
	for k = 1, 28 do
		local a = (k / 28) * math.pi * 2
		local p = vpart("RiseSurge", Vector3.new(16, 1, 16), CFrame.new(CX + math.cos(a) * 300, SEA_Y + 0.5, CZ + math.sin(a) * 300))
		local e = emitter(p, { Texture = TEX_SPRAY, Color = ColorSequence.new(WHITE, SPRAY), LightEmission = 0,
			Size = ns({ 0, 1.2, 0.4, 3.2, 1, 0.6 }), Transparency = ns({ 0, 0.1, 0.75, 0.45, 1, 1 }), Lifetime = NumberRange.new(0.9, 1.5),
			Speed = NumberRange.new(30, 55), SpreadAngle = Vector2.new(16, 16), Acceleration = Vector3.new(0, -60, 0), Drag = 0.8,
			EmissionDirection = Enum.NormalId.Top, Rate = 45 })
		local m = emitter(p, { Texture = TEX_MIST, Color = ColorSequence.new(MIST), LightEmission = 0,
			Size = ns({ 0, 3, 1, 9 }), Transparency = ns({ 0, 0.72, 1, 1 }), Lifetime = NumberRange.new(1.5, 2.5),
			Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, 2, 0), Drag = 3,
			EmissionDirection = Enum.NormalId.Top, Rate = 10 })
		task.delay(1.6, function() pcall(function() e.Rate = 0 m.Rate = 0 end) end)
		Debris:AddItem(p, 4.2)
	end
end

task.spawn(function()
	local event = RS:WaitForChild("RoundUIEvent", 10)
	if event then
		event.OnClientEvent:Connect(function(action, v)
			if action == "WaterRising" then
				rising = true pct = 0
				if not burstDone then burstDone = true pcall(riseBurst) end
			elseif action == "SuddenDeath" then rising = true pct = 0
			elseif action == "WaterLevel" then pct = tonumber(v) or pct
			elseif action == "ResetToLobby" or action == "Winner" then rising = false pct = 0 burstDone = false end
		end)
	end
end)

---------------------------------------------------------------- per frame (30 Hz)
local acc, scanAcc, bodyAcc, sprayAcc = 0, 99, 0, 0
local function frame(dt)
	acc += dt scanAcc += dt bodyAcc += dt sprayAcc += dt
	if scanAcc > 3 then scanAcc = 0 scanPillars() end
	if acc < 1 / 30 then return end
	local step = acc acc = 0
	local s = rawSurface()
	local target = terrainTop()
	curY = curY + (target - curY) * math.min(1, step * 5) -- glide between the 4-stud terrain steps
	if math.abs(target - curY) < 0.01 then curY = target end
	local t = os.clock()
	local swell = 0.08 * math.sin(t * 0.9) + 0.04 * math.sin(t * 1.9 + 1) -- follow the terrain swell a little
	local upNow = rising or curY > SEA_Y + 1
	-- pillars
	local hidden = curY > HIDE_Y
	for _, d in pairs(pillars) do
		d.spin += d.dir * step * 0.012 -- the foam drifts slowly, it doesn't spin
		d.ww.CFrame = CFrame.new(d.x, curY + 0.12 + swell, d.z) * CFrame.Angles(0, d.spin, 0)
		d.froth.CFrame = CFrame.new(d.x, curY, d.z)
		d.wwD.Transparency = hidden and 1 or ((upNow and 0.38 or 0.5) + 0.1 * math.sin(t * 0.6 + d.spin * 3))
		d.frothE.Enabled = not hidden
		d.frothE.Rate = upNow and 12 or 4
	end
	-- the swell slapping a pillar now and then (more while the water rises)
	if sprayAcc > (upNow and 0.15 or 0.45) then
		sprayAcc = 0
		local list = {}
		for _, d in pairs(pillars) do table.insert(list, d) end
		if #list > 0 and not hidden then
			local d = list[math.random(1, #list)]
			local k = math.random(1, 8)
			emit(d.sprays[k], upNow and 12 or 6)
			emit(d.sprays[(k % 8) + 1], upNow and 8 or 3)
			emit(d.mist, upNow and 3 or 1)
		end
	end
	if bodyAcc > 0.05 then bodyAcc = 0 checkBodies(s) end
	checkItems(s)
end
RunService.Heartbeat:Connect(function(dt) local ok, err = pcall(frame, dt) if not ok and not _G.SOPWaterFXWarned then _G.SOPWaterFXWarned = true warn("[WaterFX] " .. tostring(err)) end end)
