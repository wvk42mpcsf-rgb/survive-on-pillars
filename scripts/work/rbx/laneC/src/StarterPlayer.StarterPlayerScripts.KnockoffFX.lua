-- KnockoffFX (Tab, Oct 13 2026, SOP Test v227; v228: the splash is now WaterFX's layered realistic one; Nguyen 8:36 PM: knock-offs "more exaggerated and clip worthy ... but it
-- shouldn't be too easy to knock people off"). CLIENT ONLY, VISUALS ONLY: nothing here touches knockback, hits, damage,
-- cooldowns, physics or who wins. Everything it makes is local (workspace.SOPKnockFX, PlayerGui.KnockoffFXGui).
--   * knocked off = the server's KnockTag marked a hit on that body (LastHitTime) and within 3 s the body drops well below
--     where it was hit, falling fast. Then:
--       - other people's / bots' bodies TUMBLE: their root joint's C0 spins on YOUR screen only (their physics are not ours
--         and are untouched); your own body never gets the spin, so your own movement is exactly as before
--       - a "KNOCKED OFF!" pop over the falling body; if YOU did it, a "YOU KNOCKED <name> OFF!" pop on your screen;
--         if it is you, a "KNOCKED OFF!" pop on yours
--       - when that body hits the water: WaterFX's layered realistic splash (v228), one per impact, with its heavy sound
--   * the round's final elimination (the "Winner" event): ~1 s slow-mo feel on every client: a camera FOV punch, the last
--     splash's particles and the last tumble run at a fraction of the speed, a low splash sound, and a bright win flash.
-- Works with KillCam (v226): the kill cam shows the knocker; this script only paints effects. Reduced Motion: no FOV
-- punch, no screen flash, no tumble (pops and splashes stay).
-- v229 (Nguyen 9:45 PM, kill credit = the last hitter, no time limit): the knock-off also triggers for ANY body that has
--   a recorded hitter this life (the server's LastHitBy) when it drops 12+ studs below where it last stood while falling
--   fast, or at the latest when it hits the water - not only within 3 s of the hit. Nobody hit it this life -> nothing.
-- ROLLBACK: StarterPlayerScripts.KnockoffFX.Disabled = true (or delete it).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local SEA_Y = 0
local KNOCK_WINDOW = 3     -- s after a hit in which a big drop counts as a knock-off
local DROP = 12            -- studs below the spot you were hit at (more than a hop down to a lower pillar)
local FALL_SPEED = -22     -- studs/s downward
local SPIN_TIME = 2.6      -- s max tumble
local POP_RANGE = 260      -- studs: world pops only near the camera
local INK = Color3.fromRGB(17, 17, 21)
local WHITE = Color3.fromRGB(255, 255, 255)
local CORAL = Color3.fromRGB(242, 66, 60)
local YELLOW = Color3.fromRGB(255, 190, 30)
local FONT = Enum.Font.FredokaOne
local SND_SPLASH = "rbxassetid://126105529228330"
local SND_SPLASH_HEAVY = "rbxassetid://9120585252" -- v228: big water splash (same as WaterFX bodies)
local SND_WHOOSH = "rbxassetid://9126229255"
local SND_KO = "rbxassetid://79476956608476"

local function reduced() return player:GetAttribute("ReducedMotion") == true end

local old = workspace:FindFirstChild("SOPKnockFX")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "SOPKnockFX"
if not pcall(function() folder.Parent = workspace end) then folder.Parent = workspace.Terrain end

local function vpart(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name p.Size = size p.CFrame = cf
	p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.CastShadow = false p.Massless = true
	p.Transparency = 1 p.Material = Enum.Material.SmoothPlastic
	p.Parent = folder
	return p
end
local function ns(t) local k = {} for i = 1, #t, 2 do table.insert(k, NumberSequenceKeypoint.new(t[i], t[i + 1])) end return NumberSequence.new(k) end
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0 e.LightInfluence = 1
	for k, v in pairs(props) do e[k] = v end
	e.Parent = parent
	return e
end
local function sound(id, parent, vol, speed)
	local s = Instance.new("Sound")
	s.SoundId = id s.Volume = vol or 1 s.PlaybackSpeed = speed or 1
	s.RollOffMinDistance = 30 s.RollOffMaxDistance = 600
	s.Parent = parent
	pcall(function() s:Play() end)
	Debris:AddItem(s, 6)
	return s
end

---------------------------------------------------------------- where the water is (read only, same rule as WaterFX)
local killPlane, nextLook = nil, 0
local function surfaceY()
	local now = os.clock()
	if (not killPlane or not killPlane.Parent) and now >= nextLook then
		nextLook = now + 2
		local arena = workspace:FindFirstChild("Arena")
		local wc = arena and arena:FindFirstChild("WaterController")
		killPlane = wc and wc:FindFirstChild("KillPlane")
	end
	if killPlane and killPlane.Parent and killPlane.Position.Y > -40 then return math.max(SEA_Y, killPlane.Position.Y - 1) end
	return SEA_Y
end

---------------------------------------------------------------- screen pops (Shop style: chunky FredokaOne, ink stroke)
local gui = Instance.new("ScreenGui")
gui.Name = "KnockoffFXGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 25
gui.Parent = pg
local okDP, DP = pcall(function() return require(RS:WaitForChild("DeviceProfile", 10)) end)
if not okDP then DP = nil end

local popSeq = 0
local popLabel = Instance.new("TextLabel")
popLabel.Name = "Pop"
popLabel.AnchorPoint = Vector2.new(0.5, 0.5)
popLabel.Position = UDim2.fromScale(0.5, 0.3)
popLabel.Size = UDim2.fromOffset(640, 70)
popLabel.BackgroundTransparency = 1
popLabel.Font = FONT
popLabel.TextScaled = true
popLabel.TextColor3 = WHITE
popLabel.Visible = false
popLabel.Parent = gui
local popStroke = Instance.new("UIStroke") popStroke.Thickness = 5 popStroke.Color = INK popStroke.LineJoinMode = Enum.LineJoinMode.Round popStroke.Parent = popLabel
local popGrad = Instance.new("UIGradient") popGrad.Rotation = 90 popGrad.Parent = popLabel
local popScale = Instance.new("UIScale") popScale.Parent = popLabel
local function screenPop(text, top, bottom)
	popSeq += 1
	local my = popSeq
	local hs = (DP and DP.HudScale) or 1
	popLabel.Text = text
	popGrad.Color = ColorSequence.new(top, bottom)
	popLabel.Visible = true
	popLabel.TextTransparency = 0 popStroke.Transparency = 0
	popLabel.Rotation = math.random(-4, 4)
	popScale.Scale = 0.4 * hs
	TweenService:Create(popScale, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = hs }):Play()
	task.delay(1.1, function()
		if my ~= popSeq then return end
		TweenService:Create(popScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1.25 * hs }):Play()
		TweenService:Create(popLabel, TweenInfo.new(0.12), { TextTransparency = 1 }):Play()
		TweenService:Create(popStroke, TweenInfo.new(0.12), { Transparency = 1 }):Play()
		task.delay(0.13, function() if my == popSeq then popLabel.Visible = false end end)
	end)
end

-- a "KNOCKED OFF!" pop that rides over a falling body
local function worldPop(root)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - root.Position).Magnitude > POP_RANGE then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "KnockedOffPop"
	bb.Size = UDim2.fromOffset(230, 56)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = POP_RANGE
	bb.Adornee = root
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1) t.BackgroundTransparency = 1 t.Font = FONT t.TextScaled = true
	t.Text = "KNOCKED OFF!" t.TextColor3 = WHITE t.Rotation = math.random(-6, 6)
	t.Parent = bb
	local st = Instance.new("UIStroke") st.Thickness = 4 st.Color = INK st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = t
	local gr = Instance.new("UIGradient") gr.Rotation = 90 gr.Color = ColorSequence.new(Color3.fromRGB(255, 225, 90), YELLOW:Lerp(CORAL, 0.55)) gr.Parent = t
	local sc = Instance.new("UIScale") sc.Scale = 0.3 sc.Parent = t
	bb.Parent = pg -- (a BillboardGui in PlayerGui with an Adornee renders in the world)
	TweenService:Create(sc, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(1.2, function()
		TweenService:Create(t, TweenInfo.new(0.2), { TextTransparency = 1 }):Play()
		TweenService:Create(st, TweenInfo.new(0.2), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(bb, 1.5)
end

---------------------------------------------------------------- the splash (v228: WaterFX's layered realistic splash)
-- v228: the knock-off splash IS WaterFX's realistic splash (spray crown + column, droplets, foam ring, mist, ripples,
-- heavy sound), sized by the impact speed. WaterFX also splashes every body that hits the water; it recognises the same
-- impact and hands back the one splash, so they never double up. v227's own geyser/spray/shock ring are gone.
local lastSplash = nil -- { t, ems, pos, holder }
local function bigSplash(pos, speed)
	if not _G.SOPWaterSplash then return end
	local s = _G.SOPSplashScale and _G.SOPSplashScale(speed) or math.clamp(1.0 + math.max(0, -speed) / 85, 1.0, 2.4)
	local ok, h = pcall(_G.SOPWaterSplash, pos.X, pos.Z, s, nil, true, { sound = true })
	if ok and type(h) == "table" and h.holder then
		lastSplash = { t = os.clock(), ems = h.ems or {}, pos = pos, holder = h.holder }
	end
end

---------------------------------------------------------------- tracking bodies
local tracked = {} -- [model] = state
local lastTumble = nil
local function rootJoint(model)
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local j = hrp and hrp:FindFirstChild("RootJoint")
	if j and j:IsA("Motor6D") then return j end
	local lt = model:FindFirstChild("LowerTorso")
	j = lt and lt:FindFirstChild("Root")
	if j and j:IsA("Motor6D") then return j end
	return nil
end
local function nameOf(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr.DisplayName end
	return model:GetAttribute("BotDisplayName") or model:GetAttribute("BotName") or model.Name
end
local function inRound(model)
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then return plr:GetAttribute("InRound") == true end
	return model:GetAttribute("IsBot") == true
end

local function endTumble(st)
	local sp = st.spin
	st.spin = nil
	if sp and sp.joint and sp.joint.Parent then pcall(function() sp.joint.C0 = sp.c0 end) end
end
local function startTumble(st, model)
	if reduced() then return end
	endTumble(st)
	local j = rootJoint(model)
	if not j then return end
	local axis = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
	if axis.Magnitude < 0.1 then axis = Vector3.new(1, 0, 0) end
	st.spin = { joint = j, c0 = j.C0, axis = axis.Unit, twist = (math.random() < 0.5 and -1 or 1), angle = 0, t0 = os.clock(), rate = 1 }
	lastTumble = st.spin
end

local function knockedOff(model, st, root)
	st.knocked = true
	st.fallingSince = os.clock()
	local isMe = model == player.Character
	if isMe then
		screenPop("KNOCKED OFF!", Color3.fromRGB(255, 225, 90), CORAL)
	else
		startTumble(st, model)
		worldPop(root)
		if st.hitBy and player.Character and st.hitBy == player.Character.Name then
			screenPop("YOU KNOCKED " .. string.upper(nameOf(model)) .. " OFF!", Color3.fromRGB(255, 240, 120), YELLOW)
			sound(SND_KO, gui, 0.7)
		end
	end
	sound(SND_WHOOSH, root, 0.9, 0.85 + math.random() * 0.3)
end

local function track(model)
	if tracked[model] then return end
	local st = { hitAt = -1e9, hitY = 0, knocked = false, standY = nil, inWater = false }
	tracked[model] = st
	st.conn = model:GetAttributeChangedSignal("LastHitTime"):Connect(function()
		local r = model:FindFirstChild("HumanoidRootPart")
		if not r then return end
		st.hitBy = model:GetAttribute("LastHitBy")
		if st.fallingSince then return end -- already flying off: keep the current knock-off going
		st.hitAt = os.clock()
		st.hitY = r.Position.Y
		st.knocked = false
	end)
end
-- v229: is there something solid between this body and the water (a lower pillar, a platform)? Then it's a hop, not a knock-off.
local rayParams = nil
local function groundBelow(model, pos, sy)
	if not rayParams then
		local okP, rp = pcall(function()
			local p = RaycastParams.new()
			p.FilterType = Enum.RaycastFilterType.Exclude
			p.RespectCanCollide = true
			return p
		end)
		if not okP then return false end
		rayParams = rp
	end
	local ex = { model }
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	local bots = workspace:FindFirstChild("Bots") if bots then table.insert(ex, bots) end
	local fx = workspace:FindFirstChild("SOPKnockFX") if fx then table.insert(ex, fx) end
	rayParams.FilterDescendantsInstances = ex
	local depth = pos.Y - (sy + 1)
	if depth <= 0 then return false end
	local ok, hit = pcall(function() return workspace:Raycast(pos, Vector3.new(0, -depth, 0), rayParams) end)
	return ok and hit ~= nil and not (hit.Instance and hit.Instance:IsA("Terrain"))
end
local function untrack(model)
	local st = tracked[model]
	if not st then return end
	-- the body was removed mid-fall right at the water (an instant respawn): still give it its splash
	if st.fallingSince and st.lastPos and st.lastPos.Y < surfaceY() + 14 then
		st.fallingSince = nil
		pcall(bigSplash, st.lastPos, st.lastVy or -60)
	end
	endTumble(st)
	if st.conn then st.conn:Disconnect() end
	tracked[model] = nil
end

local function scan()
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then track(p.Character) end end
	local bots = workspace:FindFirstChild("Bots")
	if bots then for _, b in bots:GetChildren() do if b:IsA("Model") then track(b) end end end
	for m in pairs(tracked) do if not m.Parent then untrack(m) end end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.5 then acc = 0 scan() end
	local now = os.clock()
	local sy = surfaceY()
	for model, st in pairs(tracked) do
		local r = model:FindFirstChild("HumanoidRootPart")
		if r then
			local pos = r.Position
			st.lastPos = pos
			local vyNow = 0
			pcall(function() vyNow = r.AssemblyLinearVelocity.Y end)
			if math.abs(vyNow) < 2 and pos.Y > sy + 3 then st.standY = pos.Y end -- v229: where this body last stood (or topped out)
			local hitter = model:GetAttribute("LastHitBy") -- v229: the server's last hitter this life (nil = nobody)
			if type(hitter) ~= "string" or hitter == "" then hitter = nil end
			if not st.knocked and pos.Y > sy + 2 and vyNow < FALL_SPEED and inRound(model) then
				local recent = now - st.hitAt < KNOCK_WINDOW and pos.Y < st.hitY - DROP
				local anyLife = hitter ~= nil and st.standY ~= nil and pos.Y < st.standY - DROP -- v229: no time limit
				if anyLife and not recent and groundBelow(model, pos, sy) then anyLife = false end -- dropping onto a lower pillar, not into the sea
				if recent or anyLife then
					if hitter then st.hitBy = hitter end
					knockedOff(model, st, r)
				end
			end
			-- v229: a body with a recorded hitter that reaches the water without having been caught above: knock-off now
			local wet = pos.Y < sy + 2.5
			if wet and not st.inWater and not st.knocked and hitter and inRound(model) then
				st.hitBy = hitter
				knockedOff(model, st, r)
				st.fallingSince = nil
				endTumble(st)
				bigSplash(pos, vyNow)
			end
			if wet then st.inWater = true
			elseif st.inWater and pos.Y > sy + 6 then st.inWater = false st.knocked = false end -- back out (revived): re-armed
			if st.knocked and st.fallingSince then
				local vy = 0
				pcall(function() vy = r.AssemblyLinearVelocity.Y end)
				st.lastVy = vy
				if pos.Y < sy + 2.5 then
					st.fallingSince = nil
					endTumble(st)
					bigSplash(pos, vy)
				elseif st.spin and vy > -4 and now - st.spin.t0 > 0.3 then
					endTumble(st) -- landed on something (a lower pillar, a jelly, a parachute): stop spinning
				elseif now - st.fallingSince > 6 then
					st.fallingSince = nil -- saved (parachute, jelly, double-jump...): no splash
					st.knocked = false -- v229: re-armed (the same life's hitter still counts if they go in later)
					endTumble(st)
				end
			end
		end
		local sp = st.spin
		if sp then
			if not sp.joint.Parent or now - sp.t0 > SPIN_TIME then endTumble(st)
			else
				sp.angle += dt * 13 * sp.rate -- ~2 turns a second, slowed during the final slow-mo
				pcall(function() sp.joint.C0 = sp.c0 * CFrame.fromAxisAngle(sp.axis, sp.angle) * CFrame.Angles(0, sp.angle * 0.35 * sp.twist, 0) end)
			end
		end
	end
end)

---------------------------------------------------------------- the final elimination: ~1 s slow-mo feel + win flash
local flash = Instance.new("Frame")
flash.Name = "WinFlash" flash.Size = UDim2.fromScale(1, 1) flash.BackgroundColor3 = WHITE flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0 flash.Visible = false flash.ZIndex = 1 flash.Parent = gui
local edge = Instance.new("Frame")
edge.Name = "WinGlow" edge.Size = UDim2.fromScale(1, 1) edge.BackgroundColor3 = Color3.fromRGB(255, 214, 80) edge.BackgroundTransparency = 1
edge.BorderSizePixel = 0 edge.Visible = false edge.ZIndex = 1 edge.Parent = gui
local eg = Instance.new("UIGradient")
eg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.25, 0.85), NumberSequenceKeypoint.new(0.75, 0.85), NumberSequenceKeypoint.new(1, 0.1) })
eg.Parent = edge

local slowSeq = 0
local function finalSlowMo()
	slowSeq += 1
	local my = slowSeq
	local now = os.clock()
	-- slow the last splash and the last tumble (only things this script owns)
	if lastSplash and now - lastSplash.t < 2 then
		for _, e in ipairs(lastSplash.ems) do pcall(function() e.TimeScale = 0.25 end) end
		sound(SND_SPLASH_HEAVY, lastSplash.holder, 1.3, 0.5) -- v228: the heavy splash, slowed right down
		local ls = lastSplash
		task.delay(1.0, function() for _, e in ipairs(ls.ems) do pcall(function() e.TimeScale = 1 end) end end)
	end
	if lastTumble and lastTumble.joint and lastTumble.joint.Parent then
		local lt = lastTumble
		lt.rate = 0.25
		task.delay(1.0, function() lt.rate = 1 end)
	end
	if reduced() then return end
	local cam = workspace.CurrentCamera
	if cam then
		local f0 = cam.FieldOfView
		TweenService:Create(cam, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = math.max(30, f0 - 14) }):Play()
		task.delay(0.15, function()
			if my ~= slowSeq then return end
			local tw = TweenService:Create(cam, TweenInfo.new(0.85, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { FieldOfView = f0 })
			tw:Play()
			tw.Completed:Connect(function() if my == slowSeq then cam.FieldOfView = f0 end end)
		end)
	end
	flash.Visible = true flash.BackgroundTransparency = 0.35
	edge.Visible = true edge.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(edge, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(1.15, function() if my == slowSeq then flash.Visible = false edge.Visible = false end end)
end

local ev = RS:WaitForChild("RoundUIEvent", 30)
if ev then
	ev.OnClientEvent:Connect(function(action, text)
		if action == "Winner" and type(text) == "string" and string.find(text, "won the round", 1, true) then
			finalSlowMo()
		end
	end)
end
