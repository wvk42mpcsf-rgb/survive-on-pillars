-- ItemClient (Tab, v96 ITEM OVERHAUL, Oct 12 2026): the client side of every round item, in ONE place.
-- Tools carry no scripts any more; this watches what you hold (ItemDefs id) and does input, animation, aiming
-- (ItemSystem.AimController), local feedback and every item effect other people cause (ItemRemotes.ItemFX).
-- PC: hold left mouse to draw/charge (mouse aims while drawing), click to swing/use. Mobile: hold the screen or the
-- FIRE button, drag to aim, release. Gamepad: hold/release R2.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local TNT_BEEP = "rbxassetid://7743999789" -- v201: the game's own countdown Beep (SoundManager.Beep), reused for the TNT 5-4-3-2-1

local player = Players.LocalPlayer
local ItemSystem = RS:WaitForChild("ItemSystem", 30)
if not ItemSystem then return end
local Defs = require(ItemSystem:WaitForChild("ItemDefs"))
local Ballistics = require(ItemSystem:WaitForChild("Ballistics"))
local AimController = require(ItemSystem:WaitForChild("AimController"))
local AimInput = require(ItemSystem:WaitForChild("AimInput")) -- v196 touch / gamepad aim
local PFX = require(ItemSystem:WaitForChild("ProjectileFX"))
local Anims = require(ItemSystem:WaitForChild("ItemAnims"))
local remotes = RS:WaitForChild("ItemRemotes", 30)
if not remotes then return end
local actionEv = remotes:WaitForChild("ItemAction")
local fxEv = remotes:WaitForChild("ItemFX")

local WHITE = Color3.fromRGB(255, 255, 255)
local GOLD = Color3.fromRGB(255, 226, 120)

-- ===================== sounds & small effects =====================
local function sound(name, at, volMul)
	local s = Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id
	snd.Volume = (s.vol or 0.5) * (volMul or 1)
	snd.PlaybackSpeed = s.speed or (0.95 + math.random() * 0.1)
	snd.RollOffMinDistance = 12
	snd.RollOffMaxDistance = 160
	if typeof(at) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = Workspace.Terrain
		snd.Parent = a
		Debris:AddItem(a, 4)
	elseif typeof(at) == "Instance" then
		snd.Parent = at
	else
		snd.Parent = Workspace.CurrentCamera -- 2D (UI) sound
	end
	snd:Play()
	Debris:AddItem(snd, 4)
	return snd
end

local function burst(pos, color, count, speed, size, texture)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.25, 0.45)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 6
	pe.LightEmission = 0.9
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(color)
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = a
	pe:Emit(count)
	Debris:AddItem(a, 1)
end

local function ringFx(pos, color, from, to, dur)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.15, from, from)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.2
	p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
	p.Parent = PFX.folder()
	TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.05, to, to), Transparency = 1 }):Play()
	Debris:AddItem(p, dur + 0.1)
end

local function flashModel(model, color)
	if not model or not model.Parent then return end
	local h = Instance.new("Highlight")
	h.FillColor = color or WHITE
	h.FillTransparency = 0.35
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = model
	TweenService:Create(h, TweenInfo.new(0.28), { FillTransparency = 1 }):Play()
	Debris:AddItem(h, 0.35)
end

local shakeUntil, shakeMag = 0, 0
local function shake(mag, dur)
	shakeMag = math.max(shakeMag, mag)
	shakeUntil = math.max(shakeUntil, os.clock() + dur)
end
RunService:BindToRenderStep("SOPItemShake", Enum.RenderPriority.Camera.Value + 1, function()
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) * shakeMag
		local cam = Workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.Angles(math.rad((math.random() - 0.5) * k), math.rad((math.random() - 0.5) * k), 0)
	else
		shakeMag = 0
	end
end)

-- ===================== reticle =====================
local pg = player:WaitForChild("PlayerGui")
local old = pg:FindFirstChild("SOPAimGui")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPAimGui"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Enabled = false
gui.Parent = pg
local center = Instance.new("Frame")
center.AnchorPoint = Vector2.new(0.5, 0.5)
center.Position = UDim2.fromScale(0.5, 0.5)
center.Size = UDim2.fromOffset(60, 60)
center.BackgroundTransparency = 1
center.Parent = gui
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = WHITE
dot.BorderSizePixel = 0
dot.Parent = center
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
local function stroke(f) local s = Instance.new("UIStroke") s.Thickness = 1 s.Color = Color3.new(0, 0, 0) s.Transparency = 0.55 s.Parent = f end
stroke(dot)
local ticks = {}
for i, d in ipairs({ Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }) do
	local t = Instance.new("Frame")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Size = (d.X == 0) and UDim2.fromOffset(2, 8) or UDim2.fromOffset(8, 2)
	t.BackgroundColor3 = WHITE
	t.BorderSizePixel = 0
	t.Parent = center
	stroke(t)
	ticks[i] = { f = t, d = d }
end
local function setSpread(px)
	for _, t in ipairs(ticks) do t.f.Position = UDim2.new(0.5, t.d.X * px, 0.5, t.d.Y * px) end
end
setSpread(13)
-- v194 (Nguyen: "there shouldn't be a crosshair especially on mobile and Xbox"): the dot + ticks are never shown on any
-- device and the PC mouse cursor is never hidden. The aim is the arc + landing ring while you draw (and the purple
-- highlight on your target for point-and-click items). The charge bar and the hit marker flash stay.
dot.Visible = false
for _, t in ipairs(ticks) do t.f.Visible = false end
local barBack = Instance.new("Frame")
barBack.AnchorPoint = Vector2.new(0.5, 0)
barBack.Position = UDim2.new(0.5, 0, 0.5, 26)
barBack.Size = UDim2.fromOffset(54, 4)
barBack.BackgroundColor3 = Color3.new(0, 0, 0)
barBack.BackgroundTransparency = 0.55
barBack.BorderSizePixel = 0
barBack.Visible = false
barBack.Parent = gui
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(0, 1)
bar.BackgroundColor3 = WHITE
bar.BorderSizePixel = 0
bar.Parent = barBack
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
local hitmark = {}
for i = 1, 4 do
	local h = Instance.new("Frame")
	h.AnchorPoint = Vector2.new(0.5, 0.5)
	h.Size = UDim2.fromOffset(2, 9)
	h.Rotation = 45 + 90 * (i - 1)
	local a = math.rad(45 + 90 * (i - 1))
	h.Position = UDim2.new(0.5, math.sin(a) * 11, 0.5, -math.cos(a) * 11)
	h.BackgroundColor3 = WHITE
	h.BackgroundTransparency = 1
	h.BorderSizePixel = 0
	h.Parent = center
	hitmark[i] = h
end
local function showHitmarker(big)
	for _, h in ipairs(hitmark) do
		h.BackgroundTransparency = 0
		h.BackgroundColor3 = big and GOLD or WHITE
		TweenService:Create(h, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	end
end
local note = Instance.new("TextLabel")
note.AnchorPoint = Vector2.new(0.5, 0)
note.Position = UDim2.new(0.5, 0, 0.5, 36)
note.Size = UDim2.fromOffset(200, 22)
note.BackgroundTransparency = 1
note.Font = Enum.Font.GothamBold
note.TextSize = 15
note.TextColor3 = WHITE
note.TextStrokeTransparency = 0.5
note.TextTransparency = 1
note.Text = ""
local noteGui = pg:FindFirstChild("SOPItemNote")
if noteGui then noteGui:Destroy() end
noteGui = Instance.new("ScreenGui")
noteGui.Name = "SOPItemNote"
noteGui.IgnoreGuiInset = true
noteGui.ResetOnSpawn = false
noteGui.DisplayOrder = 5
noteGui.Parent = pg
note.Parent = noteGui -- always visible (the reticle gui is only on for aimed items)
local function flashNote(text)
	if not gui.Enabled then note.Position = UDim2.new(0.5, 0, 0.5, 36) end
	note.Text = text
	note.TextTransparency = 0
	TweenService:Create(note, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
end

-- v108: what is this item? The first 2 times you pull out each item (per session) a small card above the hotbar names it.
-- v191 (Nguyen 10:38 AM Oct 12: "it shouldn't have the description of what that item does when they get it that's too much"):
-- the card shows the NAME only now; the description lives in the hotbar/backpack hover tooltip (BackpackUI).
local hintCard = Instance.new("Frame")
hintCard.Name = "ItemHint"
hintCard.AnchorPoint = Vector2.new(0.5, 1)
hintCard.Position = UDim2.new(0.5, 0, 1, -168)
hintCard.Size = UDim2.new(0.7, 0, 0, 0)
hintCard.AutomaticSize = Enum.AutomaticSize.Y
hintCard.BackgroundColor3 = Color3.new(0, 0, 0)
hintCard.BackgroundTransparency = 1
hintCard.BorderSizePixel = 0
hintCard.Visible = false
hintCard.Parent = noteGui
do
	local lim = Instance.new("UISizeConstraint") lim.MaxSize = Vector2.new(440, 200) lim.Parent = hintCard
	Instance.new("UICorner", hintCard).CornerRadius = UDim.new(0, 10)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6) pad.PaddingBottom = UDim.new(0, 7) pad.PaddingLeft = UDim.new(0, 12) pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = hintCard
	local lay = Instance.new("UIListLayout") lay.HorizontalAlignment = Enum.HorizontalAlignment.Center lay.Padding = UDim.new(0, 2)
	lay.SortOrder = Enum.SortOrder.LayoutOrder lay.Parent = hintCard
end
local function hintLabel(name, order, font, size)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.LayoutOrder = order
	l.Size = UDim2.new(1, 0, 0, 0)
	l.AutomaticSize = Enum.AutomaticSize.Y
	l.BackgroundTransparency = 1
	l.Font = font
	l.TextSize = size
	l.TextWrapped = true
	l.TextColor3 = WHITE
	l.TextStrokeTransparency = 0.6
	l.TextTransparency = 1
	l.Parent = hintCard
	return l
end
local hintTitle = hintLabel("Title", 1, Enum.Font.FredokaOne, 18)
hintTitle.TextStrokeTransparency = 0.35
local hintBody = hintLabel("Body", 2, Enum.Font.GothamMedium, 13)
local hintSeen, hintTok = {}, 0
local function showHint(def)
	if not def or not def.tool then return end
	local n = (hintSeen[def.id] or 0) + 1
	hintSeen[def.id] = n
	if n > 2 then return end
	hintTok += 1
	local tok = hintTok
	hintTitle.Text = string.upper(def.tool)
	-- the item colour lifted toward white: dark item colours (Fishing Rod navy, Bow brown) were unreadable on the dark card
	hintTitle.TextColor3 = (def.color or WHITE):Lerp(WHITE, 0.5)
	hintBody.Text = "" -- v191: no description on receive (hover a slot to read it)
	hintBody.Visible = false
	if UIS.TouchEnabled and (def.kind == "charge" or def.kind == "throw") then -- v196: how to aim on touch
		hintBody.Text = "Tap a spot to throw there \u{2022} Hold + drag to aim, let go to fire"
		hintBody.Visible = true
	end
	-- small (phone) screens: sit a bit lower so the card clears the character in the middle of the screen
	local vh = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.Y or 720
	hintCard.Position = UDim2.new(0.5, 0, 1, -math.clamp(math.floor(vh * 0.23), 124, 168))
	hintCard.Visible = true
	hintCard.BackgroundTransparency = 0.45
	hintTitle.TextTransparency = 0
	hintBody.TextTransparency = hintBody.Visible and 0 or 1
	task.delay(hintBody.Visible and 3.2 or 1.4, function()
		if tok ~= hintTok then return end
		local ti = TweenInfo.new(0.5)
		TweenService:Create(hintCard, ti, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(hintTitle, ti, { TextTransparency = 1 }):Play()
		TweenService:Create(hintBody, ti, { TextTransparency = 1 }):Play()
		task.delay(0.55, function() if tok == hintTok then hintCard.Visible = false end end)
	end)
end

-- swap target preview
local preview = Instance.new("Highlight")
preview.Name = "SOPSwapPreview"
preview.FillColor = Color3.fromRGB(175, 120, 255)
preview.FillTransparency = 0.7
preview.OutlineColor = Color3.fromRGB(205, 170, 255)
preview.OutlineTransparency = 0.1
preview.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
preview.Enabled = false
preview.Parent = gui

local iconHidden = false
local function setMouseIcon(hidden)
	if hidden == iconHidden then return end
	iconHidden = hidden
	UIS.MouseIconEnabled = not hidden
end

local featherConn, jumpConn = nil, nil -- Feather (see startFeather)
-- ===================== state =====================
local cur = nil      -- { tool, id, def, hum, char, aim, conns, holding }
local gustFx = setmetatable({}, { __mode = "k" }) -- v111 Wind Fan streams per character
local lassoFx = setmetatable({}, { __mode = "k" }) -- v113 Lasso rope per roped character
local localCd = {}   -- [id] = os.clock() when usable again
local nonceSeq = 0
local swingN = 0

local function now() return os.clock() end
local function ready(id) return (localCd[id] or 0) <= now() end
-- nothing happens before GO! or outside a round (the server refuses it too); say so instead of a dead click
local lastWaitNote = 0
local function canAct()
	if player:GetAttribute("InRound") == true and not player:GetAttribute("RoundFrozen") then return true end
	if now() - lastWaitNote > 1 and flashNote then
		lastWaitNote = now()
		flashNote(player:GetAttribute("InRound") == true and "Wait for GO!" or "Items work in a round")
	end
	return false
end

local function handleOf(tool)
	local h = tool and tool:FindFirstChild("Handle")
	return (h and h:IsA("BasePart")) and h or nil
end

local function aimOrigin()
	local char = player.Character
	-- v101: left-hand Bow / Slingshot: the arc starts just in front of the bow, where the nocked shot is
	local lroot = cur and cur.def.leftHold and cur.tool:FindFirstChild("HoldRoot")
	local lnock = lroot and lroot:FindFirstChild("Nock")
	if lnock and lroot:IsA("BasePart") then
		local rest = lnock:GetAttribute("Rest")
		if typeof(rest) == "Vector3" then
			local cam = Workspace.CurrentCamera
			local look = cam and cam.CFrame.LookVector or lroot.CFrame.LookVector
			local head = char and char:FindFirstChild("Head")
			local o = lroot.CFrame:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) + look * 0.6 -- the arrow rest on the grip line
			if not head or (o - head.Position).Magnitude < 6 then return o end
		end
	end
	local h = cur and handleOf(cur.tool)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	local base = (h and h.Position) or (head and head.Position) or (root and root.Position) or Vector3.zero
	-- start the shot a little in front of the hand so it never clips the shooter
	local cam = Workspace.CurrentCamera
	local look = cam and cam.CFrame.LookVector or Vector3.new(0, 0, -1)
	return base + look * 1.2
end

-- the fighters a swap can target (players in the round + bots), never yourself
local function fighters()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and p:GetAttribute("InRound") and p.Character then
			local r = p.Character:FindFirstChild("HumanoidRootPart")
			local h = p.Character:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = p.Character, root = r }) end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			local r = m:FindFirstChild("HumanoidRootPart")
			local h = m:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(list, { model = m, root = r }) end
		end
	end
	return list
end

local aimInput -- v196 (AimInput, made below)
local function aimRay()
	local cam = Workspace.CurrentCamera
	local tp = aimInput and UIS.TouchEnabled and aimInput:recentTouch(0.6) -- v196: a tap on someone picks them
	if tp then return cam:ViewportPointToRay(tp.X, tp.Y) end
	if not AimController.padInput() and UIS.MouseEnabled and not UIS.TouchEnabled and UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local m = UIS:GetMouseLocation()
		return cam:ViewportPointToRay(m.X, m.Y)
	end
	local vp = cam.ViewportSize
	return cam:ViewportPointToRay(vp.X / 2, vp.Y / 2)
end

local function swapCandidate(def)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return nil end
	local ray = aimRay()
	local best, bestScore = nil, math.huge
	for _, e in ipairs(fighters()) do
		local p = e.root.Position
		local fromHead = (p - head.Position).Magnitude
		local fallingAway = p.Y < head.Position.Y - 10 and e.root.AssemblyLinearVelocity.Y < -20 -- v108 (same rule as the server)
		if fromHead <= def.range and not fallingAway then
			local to = p - ray.Origin
			local along = to:Dot(ray.Direction.Unit)
			if along > 0 then
				local perp = (to - ray.Direction.Unit * along).Magnitude
				local ang = math.deg(math.atan2(perp, along))
				if ang <= def.coneDeg + 3 or perp <= 4 then
					local score = ang + fromHead * 0.02
					if score < bestScore then best, bestScore = e, score end
				end
			end
		end
	end
	return best
end

local function playLocal(name, fade, speed)
	if not cur or not name then return nil end
	return Anims.play(cur.hum, name, fade, speed)
end

local function swordTrail(tool, on)
	if not tool then return end
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("Trail") and d.Name == "SlashTrail" then d.Enabled = on end
	end
end

-- ===================== actions =====================
local function fire()
	if not cur or not cur.aim or not cur.aim.charging then return end
	local def, id = cur.def, cur.id
	local origin, dir, charge = cur.aim:release()
	Anims.stop(cur.hum, def.anims.charge, 0.05)
	playLocal(def.anims.fire, 0.03)
	if not origin then return end
	nonceSeq += 1
	local key = PFX.spawn(id, origin, dir * Ballistics.speedFor(def.proj, charge), def.proj.gravity, def.proj.life, player.Character)
	PFX.linkNonce(nonceSeq, key)
	sound(def.sounds.fire, handleOf(cur.tool), 0.8 + 0.4 * charge)
	actionEv:FireServer(id, { phase = "fire", origin = origin, dir = dir, charge = charge, nonce = nonceSeq })
	localCd[id] = now() + def.cooldown
	if def.proj.path == "boomerang" then -- v108: no second throw while it's still out (the server holds it too)
		localCd[id] = now() + math.max(def.cooldown, Ballistics.boomerangTime(Ballistics.speedFor(def.proj, charge)))
	end
	if def.kind == "throw" then -- the thing in your hand is what flew; a fresh one appears a beat later (if any are left)
		local tool = cur.tool
		for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end
		local back = def.proj.path == "boomerang" and Ballistics.boomerangTime(Ballistics.speedFor(def.proj, charge)) or nil -- v107
		task.delay(back or math.max(0.3, def.cooldown * 0.8), function()
			if tool.Parent then for _, p in ipairs(tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end end
		end)
	end
	barBack.Visible = false
	setSpread(13)
	task.delay(0.35, function() if cur and cur.id == id then playLocal(def.anims.idle, 0.2) end end)
end

local function swing()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) or not canAct() then return end
	localCd[id] = now() + def.cooldown
	swingN += 1
	local list = def.anims.swing
	playLocal(list[(swingN - 1) % #list + 1], 0.04, 1.1)
	sound(def.sounds.swing, handleOf(cur.tool))
	local tool = cur.tool
	swordTrail(tool, true)
	task.delay(0.28, function() swordTrail(tool, false) end)
	local cam = Workspace.CurrentCamera
	actionEv:FireServer(id, { phase = "swing", dir = cam.CFrame.LookVector })
end

local function useSelf()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) or cur.tool:GetAttribute("UsedUp") then return end
	if not canAct() then return end
	-- self items are one use (the server removes the tool; this only stops double taps); placeables (Banana Peel x2,
	-- Bear Trap, TNT) can go down again after their own cooldown (v106: was a flat 1.5 s for both)
	localCd[id] = now() + (def.useTime or 0) + (def.kind == "place" and (def.cooldown or 0.6) or 1.5)
	if def.kind == "gust" then localCd[id] = now() + (def.duration or (def.effect and 0 or 2)) + (def.cooldown or 1) end -- v111 Wind Fan
	if def.kind == "pulse" then localCd[id] = now() + (def.cooldown or 2) end -- v113 Thunder Drum
	if def.kind == "drill" then localCd[id] = now() + (def.duration or 1.5) + (def.cooldown or 1) end -- v126 Drill
	if def.kind == "remote" then localCd[id] = now() + (def.cooldown or 0.6) end -- v123 Teleport Remote (2 clicks)
	if def.kind == "dash" or def.kind == "yoyo" then localCd[id] = now() + (def.cooldown or 0.9) end -- v121 Jetpack (3 blasts) / v122 Yo-Yo
	playLocal(def.anims.use, 0.08)
	-- v107: placeables go down where you're LOOKING (the camera), so a Jump Pad faces the way you mean to fly
	local cam = Workspace.CurrentCamera
	actionEv:FireServer(id, { phase = "use", dir = (def.kind == "place" or def.kind == "dash" or def.kind == "yoyo" or def.kind == "confetti" or def.effect == "hose" or def.effect == "dryer" or def.effect == "vac") and cam and cam.CFrame.LookVector or nil }) -- v121: a Jetpack blasts where you look
end

local function useTarget()
	if not cur then return end
	local def, id = cur.def, cur.id
	if not ready(id) or not canAct() then return end -- v108: say "Wait for GO!" instead of a silent dead click
	local cand = swapCandidate(def)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not cand or not head then
		flashNote(def.effect and "No one in range" or "No one to swap with")
		sound("HitMarker", nil, 0.6)
		return
	end
	localCd[id] = now() + def.cooldown
	playLocal(def.anims.use, 0.04)
	actionEv:FireServer(id, { phase = "use", dir = (cand.root.Position - head.Position).Unit })
end

local itemLockUntil, itemLockWhy = 0, "" -- v115 (this screen's own clock)
local function onDown()
	if not cur then return end
	cur.holding = true
	if cur.hum.Health <= 0 then return end -- v108: nothing from a dead character
	if os.clock() < itemLockUntil then flashNote(itemLockWhy) return end -- v115: sticky hands / frozen
	if not canAct() then return end
	local def, id = cur.def, cur.id
	if def.kind == "charge" or def.kind == "throw" then
		if not ready(id) or cur.tool:GetAttribute("UsedUp") then return end
		if cur.aim.charging then return end -- v196: R2 + the tool's own Activated can both arrive for one press
		cur.aim:begin()
		cur.fullDing = false
		Anims.stop(cur.hum, def.anims.idle, 0.1)
		playLocal(def.anims.charge, 0.1)
		sound(def.sounds.charge, handleOf(cur.tool))
		barBack.Visible = true
		actionEv:FireServer(id, { phase = "start" })
	elseif def.kind == "melee" then
		swing()
		-- hold to keep swinging (mobile friendly)
		local c = cur
		task.spawn(function()
			while cur == c and c.holding do
				task.wait(0.05)
				if cur == c and c.holding and ready(id) then swing() end
			end
		end)
	elseif def.kind == "self" or def.kind == "place" or def.kind == "gust" or def.kind == "pulse" or def.kind == "roll" or def.kind == "dash" or def.kind == "yoyo" or def.kind == "remote" or def.kind == "drill" or def.kind == "confetti" then
		useSelf()
	elseif def.kind == "target" then
		useTarget()
	end
end

local function onUp()
	if not cur then return end
	cur.holding = false
	if cur.aim and cur.aim.charging then fire() end
end

-- ===================== equip / unequip =====================
local function unequip()
	local c = cur
	if not c then return end
	cur = nil
	if aimInput then aimInput:reset() end -- v196: let go of any touch aim (camera back to normal)
	for _, cn in ipairs(c.conns) do cn:Disconnect() end
	if c.aim and c.aim.charging then
		c.aim:cancel()
		actionEv:FireServer(c.id, { phase = "cancel" })
	end
	if c.hum then Anims.stopAll(c.hum, 0.15) end
	gui.Enabled = false
	barBack.Visible = false
	dot.Visible = false
	preview.Enabled = false
	preview.Adornee = nil
	setMouseIcon(false)
end

local function equip(tool)
	unequip()
	local id = Defs.idForTool(tool)
	local def = id and Defs.Items[id]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not def or not hum then return end
	local c = { tool = tool, id = id, def = def, hum = hum, char = char, conns = {}, holding = false }
	cur = c
	if def.kind == "charge" or def.kind == "throw" then c.aim = AimController.new(def, aimOrigin) end
	-- v196: on touch the tool's Activated + Deactivated arrive together on a tap (the draw could never show and the
	-- shot went to the screen centre); aimed items on touch are driven by AimInput instead (tap / hold-drag-release)
	local function touchOwned()
		return c.aim ~= nil and UIS:GetLastInputType() == Enum.UserInputType.Touch
	end
	table.insert(c.conns, tool.Activated:Connect(function() if not touchOwned() then onDown() end end))
	table.insert(c.conns, tool.Deactivated:Connect(function() if not touchOwned() then onUp() end end))
	Anims.play(hum, def.anims.equip, 0.05)
	Anims.play(hum, def.anims.idle, 0.2)
	sound(def.sounds.equip, handleOf(tool), 0.8)
	local ranged = def.kind == "charge" or def.kind == "throw" or def.kind == "target"
	gui.Enabled = ranged
	pcall(showHint, def)
	-- touch: the game's own ITEM button (ControlSystem) sends press / hold / release here through _G.SOPItemInput
end

-- the ITEM button / X key path (ControlSystem): pressed = true, released = false
_G.SOPItemInput = function(down)
	if down then onDown() else onUp() end
end

-- v196 touch aim: while a finger aims, the camera holds its angle (it still follows you) so the ring tracks the finger
local frozenCam = nil
local function freezeCam(on)
	local cam = Workspace.CurrentCamera
	if on then
		if frozenCam or not cam then return end
		local root = cur and cur.char and cur.char:FindFirstChild("HumanoidRootPart")
		if not root or cam.CameraType ~= Enum.CameraType.Custom then return end
		local cf = cam.CFrame
		frozenCam = { root = root, off = cf.Position - root.Position, rot = cf - cf.Position }
		cam.CameraType = Enum.CameraType.Scriptable
	elseif frozenCam then
		frozenCam = nil
		if cam and cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
	end
end
local GuiService = game:GetService("GuiService")
aimInput = AimInput.new({
	uis = UIS,
	camera = function() return Workspace.CurrentCamera end,
	clock = os.clock,
	AimController = AimController,
	def = function() return cur and cur.def end,
	active = function()
		return cur ~= nil and cur.aim ~= nil and cur.hum ~= nil and cur.hum.Health > 0
	end,
	charging = function() return cur ~= nil and cur.aim ~= nil and cur.aim.charging == true end,
	down = function() onDown() end,
	up = function() onUp() end,
	freeze = freezeCam,
	menuOpen = function() return GuiService.SelectedObject ~= nil end,
})

RunService.RenderStepped:Connect(function()
	aimInput:step()
	if frozenCam then
		local cam = Workspace.CurrentCamera
		if frozenCam.root.Parent and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CFrame = CFrame.new(frozenCam.root.Position + frozenCam.off) * frozenCam.rot
		else
			freezeCam(false)
		end
	end
	local c = cur
	if not c then setMouseIcon(false) return end
	if gui.Enabled then -- the reticle sits where you aim (mouse cursor on PC, screen centre otherwise)
		local sx, sy, centred = AimController.screenPoint()
		center.Position = UDim2.fromOffset(sx, sy)
		barBack.Position = UDim2.fromOffset(sx, sy + 26)
		note.Position = UDim2.fromOffset(sx, sy + 36)
		setMouseIcon(false) -- v194: keep the real cursor (no crosshair replaces it)
		-- v196: one tiny dot marks the screen centre ONLY while drawing from the centre on touch (ITEM button) or gamepad
		dot.Visible = centred and c.aim ~= nil and c.aim.charging and not AimController.hasOverride()
			and (UIS.TouchEnabled or AimController.padInput())
	else
		setMouseIcon(false)
		dot.Visible = false
	end
	if c.aim and c.aim.charging and os.clock() - (c.aim.t0 or os.clock()) > 10 then
		-- safety net: a draw nobody released (lost input) is put away instead of staying on screen
		c.aim:cancel()
		actionEv:FireServer(c.id, { phase = "cancel" })
		Anims.stop(c.hum, c.def.anims.charge, 0.1)
		playLocal(c.def.anims.idle, 0.2)
		barBack.Visible = false
	end
	if c.aim and c.aim.charging then
		c.aim:update()
		local ch = c.aim.charge
		bar.Size = UDim2.fromScale(math.max(ch, c.def.minCharge or 0), 1)
		bar.BackgroundColor3 = ch >= 1 and GOLD or WHITE
		if ch >= 1 and not c.fullDing then c.fullDing = true sound("HitMarker", nil, 0.45) end -- "fully drawn" tick
		setSpread(13 - 8 * ch)
	end
	if c.def.kind == "target" then
		local cand = swapCandidate(c.def)
		preview.Adornee = cand and cand.model or nil
		preview.Enabled = cand ~= nil
	end
end)

local function hookCharacter(char)
	unequip()
	-- v108: dying mid-draw dropped you into the respawn wait still in the over-the-shoulder aim with the arc showing;
	-- now everything (aim, camera, arc, swap preview) lets go the moment you die
	task.spawn(function()
		local hum = char:WaitForChild("Humanoid", 10)
		if hum then hum.Died:Connect(function() if cur and cur.char == char then unequip() end end) end
	end)
	char.ChildAdded:Connect(function(ch)
		if ch:IsA("Tool") and Defs.idForTool(ch) then equip(ch) end
	end)
	char.ChildRemoved:Connect(function(ch)
		if cur and ch == cur.tool then unequip() end
	end)
	for _, ch in ipairs(char:GetChildren()) do
		if ch:IsA("Tool") and Defs.idForTool(ch) then equip(ch) break end
	end
end
if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)
player.CharacterRemoving:Connect(function() unequip() if featherConn then featherConn:Disconnect() featherConn = nil end if jumpConn then jumpConn:Disconnect() jumpConn = nil end end)

-- ===================== Feather (your own character: you own its physics) =====================
local function startFeather(char, flaps, dur)
	if featherConn then featherConn:Disconnect() featherConn = nil end
	if jumpConn then jumpConn:Disconnect() jumpConn = nil end
	local def = Defs.Items.Feather
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	local left, lastFlap = flaps, 0
	-- v106: the window is timed on THIS client (the server's FeatherUntil is its own os.clock, a different clock;
	-- comparing it with GetServerTimeNow ended the slow fall + flaps on the very first frame)
	local untilT = now() + (tonumber(dur) or def.duration or 7)
	flashNote(("FEATHER! slow fall + %d flaps (jump in the air)"):format(left))
	featherConn = RunService.Heartbeat:Connect(function()
		if not char.Parent or hum.Health <= 0 or now() > untilT then
			if featherConn then featherConn:Disconnect() featherConn = nil end
			if jumpConn then jumpConn:Disconnect() jumpConn = nil end
			return
		end
		local v = root.AssemblyLinearVelocity
		local cap = def.fallCap or 16
		if v.Y < -cap and not root:FindFirstChild("SOPItemKnock") then root.AssemblyLinearVelocity = Vector3.new(v.X, -cap, v.Z) end
	end)
	jumpConn = UIS.JumpRequest:Connect(function()
		if left <= 0 or now() - lastFlap < 0.35 then return end
		local st = hum:GetState()
		if st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Jumping then return end
		if st == Enum.HumanoidStateType.Jumping and root.AssemblyLinearVelocity.Y > 5 then return end -- the normal jump, not a flap
		left -= 1
		lastFlap = now()
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, def.flapSpeed or 40, v.Z)
		burst(root.Position - Vector3.new(0, 1.5, 0), WHITE, 12, 10, 0.35)
		sound("Flap", root)
		flashNote(left > 0 and ("%d flap left"):format(left) or "no flaps left")
	end)
end


-- ===================== v101: left-hand Bow / Slingshot: the string follows the drawing hand =====================
-- Drawn on EVERY screen for every archer (players and bots): the bow's string is two Beams through a "Nock" attachment;
-- while that character's draw animation plays, the nock is pulled from its rest to the right hand, and a nocked arrow
-- (or pebble) sits on the string. Nothing here is sent anywhere; it reads the replicated animation tracks.
local nockVis = {} -- [tool] = { model, kind, seen }
local function idNum(s) return s and string.match(tostring(s), "%d+") or nil end
local animNumCache = {}
local function animNum(rig, name)
	local key = rig .. "/" .. tostring(name)
	local v = animNumCache[key]
	if v == nil then v = idNum(Defs.Anims[rig] and Defs.Anims[rig][name]) or false animNumCache[key] = v end
	return v or nil
end
local function drawAmount(char, def)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator or hum.Health <= 0 then return 0 end
	local rig = hum.RigType == Enum.HumanoidRigType.R6 and "R6" or "R15"
	local want = animNum(rig, def.anims.charge)
	if not want then return 0 end
	local amt = 0
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		local a = tr.Animation
		if a and idNum(a.AnimationId) == want then
			amt = math.max(amt, math.clamp(tr.TimePosition / (def.leftHold.drawTime or 0.4), 0, 1) * math.clamp(tr.WeightCurrent, 0, 1))
		end
	end
	return amt
end
local function makeNocked(kind)
	local m
	local assets = ItemSystem:FindFirstChild("Assets")
	local src = kind == "Arrow" and assets and assets:FindFirstChild("Arrow")
	if src then
		m = src:Clone()
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end
		end
	else
		m = Instance.new("Part")
		m.Shape = Enum.PartType.Ball
		m.Size = Vector3.new(0.45, 0.45, 0.45)
		m.Color = Color3.fromRGB(120, 116, 110)
		m.Material = Enum.Material.Slate
		m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false
	end
	m.Name = "NockedShot"
	return { model = m, kind = src and "Arrow" or "Pebble" }
end
local function updateLeftHold(tool, char)
	local id = Defs.idForTool(tool)
	local def = id and Defs.Items[id]
	if not def or not def.leftHold then return end
	local root = tool:FindFirstChild("HoldRoot")
	local nock = root and root:FindFirstChild("Nock")
	if not nock or not root:IsA("BasePart") then return end
	local rest = nock:GetAttribute("Rest")
	if typeof(rest) ~= "Vector3" then rest = Vector3.zero end
	local amt = drawAmount(char, def)
	local rh = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local ga = rh and rh:FindFirstChild("RightGripAttachment")
	local handW = (ga and ga:IsA("Attachment")) and ga.WorldPosition or (rh and rh:IsA("BasePart") and rh.Position) or nil
	local rcf = root.CFrame
	if amt > 0.01 and handW then
		local restW = rcf:PointToWorldSpace(rest)
		nock.Position = rcf:PointToObjectSpace(restW:Lerp(handW, amt))
	elseif nock.Position ~= rest then
		nock.Position = rest
	end
	local vis = nockVis[tool]
	if amt > 0.05 then
		if not vis then vis = makeNocked(def.leftHold.nocked) nockVis[tool] = vis end
		vis.seen = true
		local nw = nock.WorldPosition
		local through = rcf:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) -- the arrow rest on the grip line
		local dir = through - nw
		dir = dir.Magnitude > 0.2 and dir.Unit or rcf.LookVector
		if vis.kind == "Arrow" then
			vis.model:PivotTo(CFrame.lookAt(nw + dir * 1.5, nw + dir * 3))
		else
			vis.model.CFrame = CFrame.new(nw + dir * 0.15)
		end
		if vis.model.Parent ~= Workspace then vis.model.Parent = Workspace end
	elseif vis then
		vis.seen = true
		vis.model.Parent = nil
	end
end
local function scanLeftHold(char)
	if not char then return end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c:GetAttribute("LeftHold") == true then
			local ok, err = pcall(updateLeftHold, c, char)
			if not ok then warn("[ItemClient] leftHold: " .. tostring(err)) c:SetAttribute("LeftHold", false) end
		end
	end
end
-- v198 (iPad perf): finding WHO holds a bow/slingshot walked every player's and bot's children every frame
-- (~13 characters x ~25 children = ~330 child checks per frame). Now: the full search runs 5x a second (your own
-- character is still checked every frame so your draw is instant); every frame only the found holders are updated.
local lhHolders = {} -- { {tool, char}, ... }
local lhNextScan = 0
local function lhCollect(char, out)
	if not char then return end
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") and c:GetAttribute("LeftHold") == true then table.insert(out, { c, char }) end
	end
end
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	local myChar = player.Character
	if now >= lhNextScan then
		lhNextScan = now + 0.2
		local list = {}
		for _, p in ipairs(Players:GetPlayers()) do if p.Character ~= myChar then lhCollect(p.Character, list) end end
		local bots = Workspace:FindFirstChild("Bots")
		if bots then for _, m in ipairs(bots:GetChildren()) do lhCollect(m, list) end end
		lhHolders = list
	end
	for _, v in pairs(nockVis) do v.seen = false end
	scanLeftHold(myChar)
	for _, h in ipairs(lhHolders) do
		local c, char = h[1], h[2]
		if c.Parent == char and c:GetAttribute("LeftHold") == true then
			local ok, err = pcall(updateLeftHold, c, char)
			if not ok then warn("[ItemClient] leftHold: " .. tostring(err)) c:SetAttribute("LeftHold", false) end
		end
	end
	for tool, v in pairs(nockVis) do
		if not v.seen then v.model:Destroy() nockVis[tool] = nil end
	end
end)

-- ===================== effects other people (and the server) cause =====================
local function headOf(model) return model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")) end

-- v126 Spring Shoes: jump again in mid-air (this screen moves its own character)
local springLeft, springNext = 0, 0
UIS.JumpRequest:Connect(function()
	if springLeft <= 0 then return end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and r) or hum.Health <= 0 or char:GetAttribute("SOPSpringJumps") == nil then springLeft = 0 return end
	if os.clock() < springNext then return end
	local st = hum:GetState()
	if st ~= Enum.HumanoidStateType.Freefall then return end
	springLeft -= 1
	springNext = os.clock() + 0.25
	local v = r.AssemblyLinearVelocity
	r.AssemblyLinearVelocity = Vector3.new(v.X, 58, v.Z)
	sound("Boing", r, 1.1)
	burst(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(120, 200, 255), 12, 10, 0.4)
	flashNote(springLeft > 0 and ("BOING! " .. springLeft .. " air jumps left") or "BOING! (last one)")
end)
-- v197 (worker b466771e): shared client visuals for the 15 new items (one local so the main chunk stays light)
local V197 = {}
function V197.model(name, scale)
	local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild(name)
	local m = tpl and tpl:Clone()
	if not m then return nil end
	if name == "Quill" then for _, n in ipairs({ "Quill_Bottle", "Quill_Ink", "Quill_Label" }) do local q = m:FindFirstChild(n) if q then q:Destroy() end end end
	pcall(function() m:ScaleTo(scale or 5) end)
	for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
	m.Parent = Workspace
	return m
end
-- fly an asset from a point to a (moving) person in T seconds, hopping, then call done(pos)
function V197.fly(name, scale, from, victim, T, hop, spin, done)
	local vr = victim and victim:FindFirstChild("HumanoidRootPart")
	if typeof(from) ~= "Vector3" or not vr then return end
	local m = V197.model(name, scale)
	local ball
	if not m then
		ball = Instance.new("Part") ball.Shape = Enum.PartType.Ball ball.Size = Vector3.new(0.8, 0.8, 0.8) ball.Anchored = true ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false
		ball.CastShadow = false ball.Position = from ball.Parent = Workspace
		m = ball
	end
	Debris:AddItem(m, T + 0.3)
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent do
			local k = math.clamp((os.clock() - t0) / T, 0, 1)
			local tgt = vr.Parent and vr.Position or from
			local p = from:Lerp(tgt, k) + Vector3.new(0, math.sin(k * math.pi) * (hop or 3), 0)
			local look = Vector3.new(tgt.X - from.X, 0, tgt.Z - from.Z)
			if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
			local cf = CFrame.lookAt(p, p + look.Unit) * CFrame.Angles(0, (spin or 0) * (os.clock() - t0), 0)
			pcall(function() if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end end)
			if k >= 1 then
				m:Destroy()
				if done then done(tgt) end
				break
			end
			task.wait()
		end
	end)
end
-- a word that pops over someone's head
function V197.pop(victim, text, color, life)
	local head = victim and victim:FindFirstChild("Head")
	if not head then return end
	local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(150, 42) bb.StudsOffset = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 150
	local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = text tl.TextColor3 = color or Color3.new(1, 1, 1)
	tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
	bb.Adornee = head bb.Parent = head
	TweenService:Create(bb, TweenInfo.new(life or 1), { StudsOffset = Vector3.new(0, 5.2, 0) }):Play()
	Debris:AddItem(bb, life or 1)
end
-- a thin glowing tether between two parts for dur seconds
function V197.tether(a, b, color, dur, width)
	if not (a and b) then return end
	local a0 = Instance.new("Attachment") a0.Parent = a
	local a1 = Instance.new("Attachment") a1.Parent = b
	local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = width or 0.2 bm.Width1 = width or 0.2 bm.FaceCamera = true
	bm.Color = ColorSequence.new(color or Color3.new(1, 1, 1)) bm.LightEmission = 0.3 bm.Segments = 8 bm.CurveSize0 = -1 bm.CurveSize1 = 1 bm.Parent = a
	Debris:AddItem(a0, dur) Debris:AddItem(a1, dur) Debris:AddItem(bm, dur)
end
fxEv.OnClientEvent:Connect(function(kind, ...)
	local a = table.pack(...)
	if kind == "proj" then
		local sid, itemId, origin, v0, g, shooter, ownerId, nonce = a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8]
		local def = Defs.Items[itemId]
		local key = (ownerId == player.UserId and nonce ~= 0) and PFX.keyForNonce(nonce) or nil
		if not key then
			key = PFX.spawn(itemId, origin, v0, g, def and def.proj and def.proj.life or 3, shooter)
			if def then sound(def.sounds.fire, origin, 0.9) end
		end
		PFX.linkServer(sid, key)
	elseif kind == "projEnd" then
		local sid, pos, normal, how = a[1], a[2], a[3], a[4]
		local key = PFX.keyForServer(sid)
		local pdef = key and Defs.Items[PFX.itemOf(key) or ""]
		if key then PFX.finish(key, pos, how) end
		if pdef and pdef.proj and pdef.proj.puff and (how == "world" or how == "char") then
			burst(pos, pdef.proj.puff, 14, 12, 0.55, "rbxasset://textures/particles/smoke_main.dds")
			if how == "world" then sound(pdef.sounds.hit, pos, 0.8) end
		elseif how == "water" then
			burst(pos, Color3.fromRGB(150, 205, 255), 16, 14, 0.5, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 235, 255), 1, 6, 0.4)
		elseif how == "world" then
			burst(pos, Color3.fromRGB(235, 225, 205), 6, 8, 0.35, "rbxasset://textures/particles/smoke_main.dds")
		elseif how == "block" then
			burst(pos, Color3.fromRGB(120, 210, 255), 10, 14, 0.4)
			sound("ShieldBlock", pos)
		elseif how == "pan" then
			burst(pos, Color3.fromRGB(255, 240, 200), 12, 18, 0.35)
			sound("Pan", pos)
		elseif how == "catch" then -- v107 Boomerang back in the hand
			sound("Whoosh", pos, 1.3)
			burst(pos, Color3.fromRGB(255, 205, 150), 6, 6, 0.3)
		end
	elseif kind == "hit" then
		local itemId, pos, model, attackerId, power = a[1], a[2], a[3], a[4], a[5]
		local def = Defs.Items[itemId]
		burst(pos, WHITE, 10, 18, 0.45)
		burst(pos, def and def.color or GOLD, 8, 12, 0.35)
		ringFx(pos, WHITE, 1, 5, 0.25)
		if def then sound(def.sounds.hit, pos) end
		flashModel(model, WHITE)
		if model == player.Character then
			shake(1.6, 0.22)
			if def and def.proj and def.proj.slow then flashNote("FROSTED! slowed for a moment") end -- v106 Ice Wand
		end
		if attackerId == player.UserId and model ~= player.Character then -- v200: your own trap/blast hitting you is no hit
			showHitmarker((power or 0) >= 55)
			sound("HitMarker", nil, 0.7)
		end
	elseif kind == "block" then
		local pos, model = a[1], a[2]
		burst(pos, Color3.fromRGB(120, 210, 255), 12, 14, 0.4)
		sound("ShieldBlock", pos)
	elseif kind == "swing" then
		local itemId, model = a[1], a[2]
		if model ~= player.Character then
			local def = Defs.Items[itemId]
			if def then sound(def.sounds.swing, headOf(model), 0.9) end
			local tool = model and model:FindFirstChildOfClass("Tool")
			if tool then swordTrail(tool, true) task.delay(0.28, function() swordTrail(tool, false) end) end
		end
	elseif kind == "charge" then
		local itemId, model = a[1], a[2]
		if model ~= player.Character then
			local def = Defs.Items[itemId]
			if def then sound(def.sounds.charge, headOf(model), 0.8) end
		end
	elseif kind == "use" then
		local itemId, model = a[1], a[2]
		local def = Defs.Items[itemId]
		if def and def.sounds.use then sound(def.sounds.use, headOf(model)) end
	elseif kind == "energy" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			ringFx(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(170, 255, 90), 2, 10, 0.4)
			burst(r.Position, Color3.fromRGB(190, 255, 110), 16, 16, 0.4)
			sound("PowerUp", r)
		end
		if model == player.Character then flashNote("ENERGY! faster + higher jumps") end
	elseif kind == "shield" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then ringFx(r.Position, Color3.fromRGB(110, 200, 255), 2, 9, 0.35) end
	elseif kind == "swap" then
		local pa, pb, ma, mb = a[1], a[2], a[3], a[4]
		local col = Color3.fromRGB(175, 120, 255)
		burst(pa + Vector3.new(0, 2, 0), col, 18, 16, 0.5)
		burst(pb + Vector3.new(0, 2, 0), col, 18, 16, 0.5)
		ringFx(pa, col, 2, 9, 0.35)
		ringFx(pb, col, 2, 9, 0.35)
		local p = Instance.new("Part")
		local dist = (pb - pa).Magnitude
		p.Size = Vector3.new(0.25, 0.25, dist)
		p.CFrame = CFrame.lookAt((pa + pb) / 2 + Vector3.new(0, 2, 0), pb + Vector3.new(0, 2, 0))
		p.Material = Enum.Material.Neon
		p.Color = col
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = PFX.folder()
		TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.05, dist) }):Play()
		Debris:AddItem(p, 0.4)
		sound("Swap", pa)
		sound("Swap", pb)
		if ma == player.Character or mb == player.Character then shake(1.2, 0.2) end
	elseif kind == "boom" then
		local itemId, pos, radius, ownerId, hits = a[1], a[2], a[3], a[4], a[5]
		local def = Defs.Items[itemId]
		local hot = def and def.proj and def.proj.glow or Color3.fromRGB(255, 140, 40)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(2, 2, 2)
		p.CFrame = CFrame.new(pos)
		p.Material = Enum.Material.Neon
		p.Color = hot
		p.Transparency = 0.15
		p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
		p.Parent = PFX.folder()
		local d = (radius or 10) * 1.6
		TweenService:Create(p, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d, d, d), Transparency = 1 }):Play()
		Debris:AddItem(p, 0.4)
		local light = Instance.new("PointLight")
		light.Color = hot light.Range = 18 light.Brightness = 4
		light.Parent = p
		ringFx(pos, Color3.fromRGB(255, 220, 150), 2, (radius or 10) * 2.2, 0.35)
		burst(pos, hot, 22, 26, 0.7)
		burst(pos, Color3.fromRGB(90, 85, 80), 10, 10, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		sound("Boom", pos)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local dist = (r.Position - pos).Magnitude
			if dist < 40 then shake(2.2 * (1 - dist / 40) + 0.3, 0.3) end
		end
		if ownerId == player.UserId and (hits or 0) > 0 then showHitmarker(true) sound("HitMarker", nil, 0.7) end
	elseif kind == "warp" then
		local from, to, model = a[1], a[2], a[3]
		local col = Color3.fromRGB(110, 255, 222)
		burst(from, col, 18, 14, 0.5)
		burst(to, col, 24, 16, 0.55)
		ringFx(to - Vector3.new(0, 2.5, 0), col, 2, 9, 0.35)
		sound("Warp", from, 0.8)
		sound("Warp", to)
		if model == player.Character then
			shake(0.8, 0.15)
		end
	elseif kind == "feather" then
		local model, dur, flaps = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, WHITE, 16, 10, 0.4) sound("Flap", r) end
		if model == player.Character then startFeather(model, flaps or 2, dur) end
	elseif kind == "hook" then -- v107 Fishing Rod: a taut line from the rod to whoever got hooked, for a moment
		local itemId, shooter, model = a[1], a[2], a[3]
		local tool = shooter and shooter:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if tip and tip:IsA("Attachment") and r then
			local a1 = Instance.new("Attachment")
			a1.Parent = r
			local b = Instance.new("Beam")
			b.Attachment0 = tip b.Attachment1 = a1
			b.Width0 = 0.06 b.Width1 = 0.06 b.FaceCamera = true b.Segments = 2
			b.Color = ColorSequence.new(WHITE)
			b.Parent = r
			Debris:AddItem(a1, 0.35) Debris:AddItem(b, 0.35)
		end
		if r then sound("Reel", r) end
		if model == player.Character then shake(1.2, 0.2) flashNote("HOOKED!") end
	elseif kind == "pad" then -- v107 Jump Pad launch
		local itemId, pos, model, padModel = a[1], a[2], a[3], a[4]
		sound("Boing", pos)
		ringFx(pos + Vector3.new(0, 0.9, 0), Color3.fromRGB(150, 255, 140), 1.5, 7, 0.35)
		burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(170, 255, 150), 14, 18, 0.4)
		if padModel and padModel.Parent then
			-- the disc springs: squash it down and pop it back
			for _, p in ipairs(padModel:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "JumpPad_Top" or p.Name == "JumpPad_Ring" or string.find(p.Name, "PadArrow")) then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 * CFrame.new(0, -0.3, 0)
					TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
		end
		if model == player.Character then flashNote("BOING!") end
	elseif kind == "slam" then -- v104 Hammer shockwave
		local itemId, pos, radius, model = a[1], a[2], a[3], a[4]
		ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(235, 225, 205), 2, (radius or 8) * 2.2, 0.35)
		burst(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(190, 180, 160), 22, 18, 0.8, "rbxasset://textures/particles/smoke_main.dds")
		sound("Boom", pos, 0.55)
		local char = player.Character
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local dist = (r.Position - pos).Magnitude
			if dist < 30 then shake(1.6 * (1 - dist / 30) + 0.3, 0.25) end
		end
	elseif kind == "smoke" then -- v104 Smoke Bomb cloud
		local pos, radius, dur = a[1], a[2] or 14, a[3] or 6
		local cloud = Instance.new("Part")
		cloud.Name = "SOPSmokeCloud"
		cloud.Shape = Enum.PartType.Ball
		cloud.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
		cloud.CFrame = CFrame.new(pos)
		cloud.Transparency = 1
		cloud.Anchored = true cloud.CanCollide = false cloud.CanQuery = false cloud.CanTouch = false cloud.CastShadow = false
		cloud.Parent = PFX.folder()
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Shape = Enum.ParticleEmitterShape.Sphere
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		pe.Rate = 70
		pe.Lifetime = NumberRange.new(2, 3)
		pe.Speed = NumberRange.new(0.5, 2)
		pe.RotSpeed = NumberRange.new(-20, 20)
		pe.Rotation = NumberRange.new(0, 360)
		pe.Color = ColorSequence.new(Color3.fromRGB(175, 175, 180))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 10) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.15), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = cloud
		pe:Emit(60)
		sound("Fuse", pos, 1.2)
		task.delay(math.max(0, dur - 1.5), function() pe.Enabled = false end)
		Debris:AddItem(cloud, dur + 3)
		-- inside the cloud your own screen goes grey (you can't see out)
		task.spawn(function()
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPSmokeBlind"
			cc.Parent = Workspace.CurrentCamera
			local t0 = os.clock()
			while os.clock() - t0 < dur do
				local char = player.Character
				local r = char and char:FindFirstChild("HumanoidRootPart")
				local inside = r and (r.Position - pos).Magnitude < radius * 0.9
				local want = inside and 1 or 0
				cc.Brightness = cc.Brightness + ((want * 0.35) - cc.Brightness) * 0.25
				cc.Saturation = cc.Saturation + ((want * -0.9) - cc.Saturation) * 0.25
				cc.Contrast = cc.Contrast + ((want * -0.6) - cc.Contrast) * 0.25
				task.wait(0.05)
			end
			cc:Destroy()
		end)
	elseif kind == "grapple" then -- v111 Grappling Hook: a rope from the gun to where the claw bit, while you're reeled in
		local model, dest, bite, dur = a[1], a[2], a[3], a[4] or 1
		local tool = model and model:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local anchor = Instance.new("Part")
		anchor.Name = "SOPGrappleBite"
		anchor.Size = Vector3.new(0.6, 0.6, 0.6)
		anchor.Transparency = 1
		anchor.Anchored = true anchor.CanCollide = false anchor.CanQuery = false anchor.CanTouch = false anchor.CastShadow = false
		anchor.CFrame = CFrame.new(bite)
		anchor.Parent = PFX.folder()
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local claw = assets and assets:FindFirstChild("GrappleClaw")
		if claw and tip then -- the claw stays stuck where it bit, pointing away from you
			local cm = claw:Clone()
			for _, p in ipairs(cm:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			local from = tip.WorldPosition
			if (bite - from).Magnitude > 0.5 then cm:PivotTo(CFrame.lookAt(bite, bite + (bite - from).Unit)) else cm:PivotTo(CFrame.new(bite)) end
			cm.Parent = anchor
		end
		local eye = Instance.new("Attachment") eye.Parent = anchor
		if tip and tip:IsA("Attachment") then
			local b = Instance.new("Beam")
			b.Attachment0 = tip b.Attachment1 = eye
			b.Width0 = 0.09 b.Width1 = 0.09 b.FaceCamera = true b.Segments = 2
			b.Color = ColorSequence.new(Color3.fromRGB(150, 120, 90))
			b.Transparency = NumberSequence.new(0.05)
			b.Parent = anchor
		end
		burst(bite, Color3.fromRGB(220, 220, 230), 10, 10, 0.35)
		sound("ArrowHit", bite, 0.9)
		sound("Chain", headOf(model), 0.9)
		Debris:AddItem(anchor, dur + 0.15)
	elseif kind == "gravity" then -- v111 Gravity Bomb: a little black hole that sucks in, then pops (the pop is the "boom")
		local itemId, pos, radius, dur = a[1], a[2], a[3] or 16, a[4] or 1.1
		local core = Instance.new("Part")
		core.Name = "SOPGravityCore"
		core.Shape = Enum.PartType.Ball
		core.Size = Vector3.new(1, 1, 1)
		core.Material = Enum.Material.Neon
		core.Color = Color3.fromRGB(25, 10, 45)
		core.Anchored = true core.CanCollide = false core.CanQuery = false core.CanTouch = false core.CastShadow = false
		core.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
		core.Parent = PFX.folder()
		TweenService:Create(core, TweenInfo.new(dur * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(4.2, 4.2, 4.2) }):Play()
		local halo = Instance.new("Part")
		halo.Shape = Enum.PartType.Cylinder
		halo.Size = Vector3.new(0.12, radius * 2, radius * 2)
		halo.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90))
		halo.Material = Enum.Material.Neon
		halo.Color = Color3.fromRGB(160, 90, 255)
		halo.Transparency = 0.55
		halo.Anchored = true halo.CanCollide = false halo.CanQuery = false halo.CanTouch = false halo.CastShadow = false
		halo.Parent = PFX.folder()
		TweenService:Create(halo, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.12, 2, 2), Transparency = 0.15 }):Play()
		local l = Instance.new("PointLight") l.Color = Color3.fromRGB(150, 80, 255) l.Range = 18 l.Brightness = 3 l.Parent = core
		-- streaks pulled in from the edge of the pull toward the middle
		local ring = Instance.new("Attachment")
		ring.WorldPosition = pos + Vector3.new(0, 1.5, 0)
		ring.Parent = Workspace.Terrain
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Shape = Enum.ParticleEmitterShape.Sphere
		pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		pe.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
		pe.ShapeRadius = radius * 0.8 -- (not all clients support ShapeRadius; harmless if ignored)
		pe.Rate = 90
		pe.Lifetime = NumberRange.new(0.45, 0.6)
		pe.Speed = NumberRange.new(radius * 1.4, radius * 1.8)
		pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(200, 150, 255), Color3.fromRGB(110, 40, 220))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = ring
		local hum = sound("GravHum", pos, 1)
		task.delay(dur, function()
			pe.Enabled = false
			if hum then hum:Stop() end
			TweenService:Create(core, TweenInfo.new(0.15), { Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }):Play()
			if halo.Parent then halo:Destroy() end
		end)
		Debris:AddItem(core, dur + 0.3)
		Debris:AddItem(halo, dur + 0.3)
		Debris:AddItem(ring, dur + 1)
	elseif kind == "bubble" then -- v111 Bubble Wand: someone got trapped (the bubble itself is the server's part)
		local model, dur = a[1], a[2] or 2.2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			burst(r.Position, Color3.fromRGB(200, 245, 255), 14, 8, 0.4)
			sound("Bubbles", r, 1)
		end
		if model == player.Character then flashNote("BUBBLED! floating away...") end
	elseif kind == "bubblePop" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos, Color3.fromRGB(220, 250, 255), 22, 18, 0.45)
			ringFx(pos, Color3.fromRGB(200, 240, 255), 3, 9, 0.3)
			sound("BubblePop", pos, 1)
		end
	elseif kind == "gust" then -- v111 Wind Fan: wind streams out of the fan; your own character faces the camera while it blows
		local itemId, model, dur, range = a[1], a[2], a[3] or 2, a[4] or 22
		local tool = model and model:FindFirstChildOfClass("Tool")
		local head = tool and (tool:FindFirstChild("WindFan_Cage") or tool:FindFirstChild("Handle"))
		if head and head:IsA("BasePart") then
			local att = Instance.new("Attachment")
			att.Name = "SOPWind"
			att.Parent = head
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
			pe.Rate = 45
			pe.Lifetime = NumberRange.new(range / 40, range / 30)
			pe.Speed = NumberRange.new(30, 40)
			pe.SpreadAngle = Vector2.new(16, 16)
			pe.EmissionDirection = Enum.NormalId.Front
			pe.LightEmission = 0.4
			pe.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 4) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = att
			local streak = pe:Clone()
			streak.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			streak.Rate = 30
			streak.Size = NumberSequence.new(0.18)
			streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			streak.Parent = att
			Debris:AddItem(att, dur + 0.1)
			gustFx[model] = att
		end
		local spinW = tool and tool:FindFirstChild("SpinWeld", true)
		if spinW and spinW:IsA("Weld") then -- the blades whirl while it blows
			local base = spinW.C0
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and spinW.Parent and gustFx[model] ~= nil do
					local t = os.clock() - t0
					spinW.C0 = base * CFrame.Angles(0, 0, -t * 40)
					RunService.RenderStepped:Wait()
				end
				if spinW.Parent then spinW.C0 = base end
			end)
		end
		sound("Wind", headOf(model), 1)
		if model == player.Character then
			-- you aim the gust with the camera: the character turns with it while it blows
			local hum = model:FindFirstChildOfClass("Humanoid")
			local root = model:FindFirstChild("HumanoidRootPart")
			if hum and root then
				local tok = {}
				gustFx.mine = tok
				hum.AutoRotate = false
				task.spawn(function()
					local t0 = os.clock()
					while os.clock() - t0 < dur and gustFx.mine == tok and root.Parent and hum.Health > 0 do
						local look = Workspace.CurrentCamera.CFrame.LookVector
						local f = Vector3.new(look.X, 0, look.Z)
						if f.Magnitude > 0.1 then root.CFrame = CFrame.lookAt(root.Position, root.Position + f.Unit) end
						RunService.RenderStepped:Wait()
					end
					if gustFx.mine == tok then gustFx.mine = nil hum.AutoRotate = true end
				end)
			end
		end
	elseif kind == "gustEnd" then
		local itemId, model = a[1], a[2]
		local att = model and gustFx[model]
		if att then gustFx[model] = nil if att.Parent then att:Destroy() end end
		if model == player.Character and gustFx.mine then
			gustFx.mine = nil
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then hum.AutoRotate = true end
		end
	elseif kind == "zap" then -- v112 Lightning Staff: a jagged bolt through every link of the chain
		local itemId, pts, model = a[1], a[2], a[3]
		if type(pts) == "table" and #pts >= 2 then
			for i = 1, #pts - 1 do
				local p0, p1 = pts[i], pts[i + 1] + Vector3.new(0, 0.5, 0)
				local segs = math.clamp(math.floor((p1 - p0).Magnitude / 4), 3, 10)
				local prev = p0
				for k = 1, segs do
					local q = p0:Lerp(p1, k / segs)
					if k < segs then q += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2.2 end
					for _, w in ipairs({ { 0.35, Color3.fromRGB(255, 250, 200), 0 }, { 0.9, Color3.fromRGB(255, 220, 60), 0.6 } }) do
						local s = Instance.new("Part")
						s.Size = Vector3.new(w[1], w[1], (q - prev).Magnitude)
						s.CFrame = CFrame.lookAt((prev + q) / 2, q)
						s.Material = Enum.Material.Neon
						s.Color = w[2]
						s.Transparency = w[3]
						s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false
						s.Parent = PFX.folder()
						TweenService:Create(s, TweenInfo.new(0.28), { Transparency = 1 }):Play()
						Debris:AddItem(s, 0.3)
					end
					prev = q
				end
				burst(p1, Color3.fromRGB(255, 235, 120), 14, 16, 0.4)
				local l = Instance.new("PointLight")
				local la = Instance.new("Attachment") la.WorldPosition = p1 la.Parent = Workspace.Terrain
				l.Color = Color3.fromRGB(255, 230, 120) l.Range = 16 l.Brightness = 5 l.Parent = la
				Debris:AddItem(la, 0.2)
			end
			sound("Thunder", pts[2], 0.9) -- (the cast crackle is the item's "use" sound)
		end
	elseif kind == "magnet" then -- v112 Magnet: sparks fly from them to you; the item zips over
		local itemId, model, victim, stolenId = a[1], a[2], a[3], a[4]
		local tool = model and model:FindFirstChildOfClass("Tool")
		local tipPart = tool and tool:FindFirstChild("Magnet_Tips")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if tipPart and vr then
			local a0 = Instance.new("Attachment") a0.Parent = tipPart
			local a1 = Instance.new("Attachment") a1.Parent = vr
			local bm = Instance.new("Beam")
			bm.Attachment0 = a0 bm.Attachment1 = a1
			bm.Width0 = 0.5 bm.Width1 = 0.9 bm.FaceCamera = true bm.LightEmission = 1 bm.Segments = 8
			bm.CurveSize0 = 2 bm.CurveSize1 = -2
			bm.Color = ColorSequence.new(Color3.fromRGB(255, 90, 80), Color3.fromRGB(150, 200, 255))
			bm.Transparency = NumberSequence.new(0.3, 0.8)
			bm.Parent = a0
			Debris:AddItem(a0, 0.35) Debris:AddItem(a1, 0.35)
			burst(vr.Position, Color3.fromRGB(255, 120, 110), 12, 10, 0.35)
			sound("Chain", vr, 1)
		end
		local sdef = stolenId and Defs.Items[stolenId]
		if sdef then
			if model == player.Character then flashNote("Stole a " .. sdef.tool .. "!") sound("Pickup", nil, 1) end
			if victim == player.Character then flashNote("Your " .. sdef.tool .. " got stolen!") end
		end
	elseif kind == "mirror" then -- v112 Mirror Shield raised: a cool shimmer while it reflects
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local hl = Instance.new("Highlight")
			hl.FillColor = Color3.fromRGB(210, 235, 255) hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.FillTransparency = 0.85 hl.OutlineTransparency = 0.2
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = model
			Debris:AddItem(hl, dur)
			ringFx(r.Position, Color3.fromRGB(220, 240, 255), 2, 8, 0.3)
		end
		if model == player.Character then flashNote("MIRROR UP: shots from the front bounce back") end
	elseif kind == "reflect" then
		local pos, model = a[1], a[2]
		burst(pos, Color3.fromRGB(230, 245, 255), 18, 18, 0.45)
		ringFx(pos, Color3.fromRGB(255, 255, 255), 1, 6, 0.25)
		sound("ShieldBlock", pos, 1.1)
	elseif kind == "portal" then -- v112 Portal Pads: a swirl on the ring (blue / orange)
		local itemId, pos, model, which = a[1], a[2], a[3], a[4]
		local col = which == "orange" and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(70, 160, 255)
		local base = model and (model:FindFirstChild("PortalPad_Ring") or model:FindFirstChildWhichIsA("BasePart"))
		if base then
			local at = Instance.new("Attachment")
			at.WorldPosition = pos + Vector3.new(0, 0.4, 0)
			at.Parent = base
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Rate = 30
			pe.Lifetime = NumberRange.new(0.6, 1)
			pe.Speed = NumberRange.new(1.5, 3)
			pe.SpreadAngle = Vector2.new(15, 15)
			pe.EmissionDirection = Enum.NormalId.Top
			pe.LightEmission = 1
			pe.Color = ColorSequence.new(col)
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
			pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			pe.Parent = at
			local l = Instance.new("PointLight") l.Color = col l.Range = 9 l.Brightness = 2 l.Parent = at
		end
		ringFx(pos + Vector3.new(0, 0.3, 0), col, 1, 6, 0.4)
		sound("Warp", pos, 0.8)
	elseif kind == "portalClose" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 200, 255), 10, 8, 0.3) end
	elseif kind == "lasso" then -- v113 Lasso: a rope from the thrower to whoever's roped, while the leash lasts
		local itemId, caster, victim, dur = a[1], a[2], a[3], a[4] or 2.2
		local tool = caster and caster:FindFirstChildOfClass("Tool")
		local tip = tool and tool:FindFirstChild("RodTip", true)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			local a1 = Instance.new("Attachment") a1.Name = "SOPLassoEnd" a1.Parent = vr
			local a0 = tip
			if not (a0 and a0:IsA("Attachment")) then
				local cr = caster and caster:FindFirstChild("HumanoidRootPart")
				if cr then a0 = Instance.new("Attachment") a0.Parent = cr Debris:AddItem(a0, dur + 0.2) end
			end
			if a0 then
				local bm = Instance.new("Beam")
				bm.Attachment0 = a0 bm.Attachment1 = a1
				bm.Width0 = 0.14 bm.Width1 = 0.14 bm.FaceCamera = true bm.Segments = 10 bm.CurveSize0 = -1.5 bm.CurveSize1 = 1.5
				bm.Color = ColorSequence.new(Color3.fromRGB(176, 130, 80))
				bm.Parent = a1
			end
			-- the loop around their middle
			local ring = Instance.new("Part")
			ring.Name = "SOPLassoRing"
			ring.Shape = Enum.PartType.Cylinder
			ring.Size = Vector3.new(0.25, 3.4, 3.4)
			ring.Material = Enum.Material.Fabric
			ring.Color = Color3.fromRGB(176, 130, 80)
			ring.Transparency = 0.15
			ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.Massless = true ring.CastShadow = false
			ring.CFrame = vr.CFrame * CFrame.Angles(0, 0, math.rad(90))
			local w = Instance.new("WeldConstraint") w.Part0 = ring w.Part1 = vr w.Parent = ring
			ring.Parent = victim
			Debris:AddItem(a1, dur + 0.2)
			Debris:AddItem(ring, dur + 0.2)
			lassoFx[victim] = { a1, ring }
		end
		if victim == player.Character then flashNote("LASSOED! you're on a leash") end
	elseif kind == "lassoEnd" then
		local caster, victim = a[1], a[2]
		local f = victim and lassoFx[victim]
		if f then lassoFx[victim] = nil for _, x in ipairs(f) do if x.Parent then x:Destroy() end end end
	elseif kind == "ray" then -- v113 Shrink Ray beam
		local itemId, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local beam = Instance.new("Part")
			beam.Size = Vector3.new(0.3, 0.3, (to - from).Magnitude)
			beam.CFrame = CFrame.lookAt((from + to) / 2, to)
			beam.Material = Enum.Material.Neon
			beam.Color = Color3.fromRGB(255, 90, 200)
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Parent = PFX.folder()
			TweenService:Create(beam, TweenInfo.new(0.25), { Transparency = 1, Size = Vector3.new(0.05, 0.05, beam.Size.Z) }):Play()
			Debris:AddItem(beam, 0.3)
			burst(to, Color3.fromRGB(255, 120, 210), 16, 12, 0.4)
		end
	elseif kind == "shrink" then
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then ringFx(r.Position, Color3.fromRGB(255, 120, 210), 7, 1, 0.35) sound("Shrink", r) end
		if model == player.Character then flashNote(("SHRUNK! hits knock you 1.5x farther for %d s"):format(dur)) end
	elseif kind == "unshrink" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 160, 220), 14, 10, 0.4) end
	elseif kind == "glue" then -- v113 Glue Bomb puddle
		local itemId, pos, radius, dur = a[1], a[2], a[3] or 6, a[4] or 6
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("GluePuddle")
		local m
		if tpl then
			m = tpl:Clone()
			for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			m:PivotTo(CFrame.new(pos + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
			pcall(function() m:ScaleTo(radius * 2 / 6) end)
		else
			m = Instance.new("Part")
			m.Shape = Enum.PartType.Cylinder m.Size = Vector3.new(0.12, radius * 2, radius * 2)
			m.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			m.Material = Enum.Material.Glass m.Color = Color3.fromRGB(140, 230, 60) m.Transparency = 0.25
			m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false
		end
		m.Parent = PFX.folder()
		burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(150, 230, 60), 20, 14, 0.55)
		sound("Splat", pos, 1)
		task.delay(math.max(0, dur - 0.6), function()
			for _, p in ipairs(m:IsA("BasePart") and { m } or m:GetDescendants()) do
				if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play() end
			end
		end)
		Debris:AddItem(m, dur + 0.2)
		task.spawn(function() -- stuck in it: a note once
			local t0 = os.clock()
			local said = false
			while os.clock() - t0 < dur and not said do
				local ch = player.Character
				local r = ch and ch:FindFirstChild("HumanoidRootPart")
				if r and (Vector3.new(r.Position.X - pos.X, 0, r.Position.Z - pos.Z)).Magnitude <= radius and math.abs(r.Position.Y - pos.Y) < 4.5 then
					said = true
					flashNote("GLUED! slow, no jumping")
				end
				task.wait(0.2)
			end
		end)
	elseif kind == "drum" then -- v113 Thunder Drum shockwave
		local itemId, model, pos, radius = a[1], a[2], a[3], a[4] or 13
		local base = pos - Vector3.new(0, 2.6, 0)
		ringFx(base, Color3.fromRGB(255, 220, 120), 2, radius * 2, 0.35)
		ringFx(base + Vector3.new(0, 1, 0), Color3.fromRGB(255, 255, 255), 2, radius * 1.6, 0.25)
		burst(pos, Color3.fromRGB(255, 210, 100), 20, 22, 0.5)
		burst(base, Color3.fromRGB(150, 140, 130), 12, 14, 1, "rbxasset://textures/particles/smoke_main.dds")
		sound("Drum", pos, 1)
		local ch = player.Character
		local r = ch and ch:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - pos).Magnitude < radius * 2 then shake(1.2, 0.25) end
	elseif kind == "apple" then -- v103 Golden Apple
		local model, dur = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			burst(r.Position, Color3.fromRGB(255, 215, 90), 18, 12, 0.45)
			ringFx(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 120), 2, 8, 0.35)
			sound("PowerUp", r)
		end
		if model == player.Character then flashNote(("Knockback halved for %d s"):format(dur or 6)) end
	elseif kind == "miss" then
		flashNote(a[2] or "No one to swap with")
		localCd[a[1]] = 0
	elseif kind == "refused" then
		-- v110: the server didn't take that shot: take the predicted projectile back and show the item in hand again
		local itemId, nonce = a[1], a[2]
		local key = PFX.keyForNonce(nonce)
		if key then PFX.finish(key, nil, "expire") end
		local c = cur
		if c and c.id == itemId and c.tool and c.tool.Parent and not c.tool:GetAttribute("UsedUp") then
			for _, p in ipairs(c.tool:GetDescendants()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end
			localCd[itemId] = math.min(localCd[itemId] or 0, now() + 0.15)
		end
	elseif kind == "balloons" then -- v114 Balloons
		local model, dur = a[1], a[2] or 7
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 0.8) burst(r.Position + Vector3.new(0, 4, 0), Color3.fromRGB(255, 220, 230), 12, 8, 0.5) end
		if model == player.Character then flashNote("UP UP AND AWAY! every hit pops a balloon") end
	elseif kind == "balloonPop" then
		local model, at, left = a[1], a[2], a[3] or 0
		if typeof(at) == "Vector3" then
			sound("BubblePop", at, 1.1)
			local col = ({ [2] = Color3.fromRGB(52, 128, 240), [1] = Color3.fromRGB(255, 206, 40), [0] = Color3.fromRGB(232, 52, 58) })[left] or Color3.new(1, 1, 1)
			burst(at, col, 16, 16, 0.4)
		end
		if model == player.Character then flashNote(left > 0 and ("POP! %d left"):format(left) or "POP! no balloons left") end
	elseif kind == "balloonEnd" then
		-- (the balloons are server parts: they go by themselves)
	elseif kind == "decoyPop" then -- v114 Decoy: confetti
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			for _, col in ipairs({ Color3.fromRGB(255, 80, 90), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(120, 230, 110) }) do
				burst(pos, col, 14, 26, 0.9)
			end
			sound("Squeak", pos, 1)
		end
	elseif kind == "cannon" then -- v114 Cannon: boom, smoke, recoil
		local model, muzzle, dir = a[1], a[2], a[3]
		if typeof(muzzle) == "Vector3" then
			sound("Boom", muzzle, 0.6)
			burst(muzzle, Color3.fromRGB(255, 190, 90), 10, 14, 0.25)
			burst(muzzle, Color3.fromRGB(200, 200, 200), 10, 6, 0.9, "rbxasset://textures/particles/smoke_main.dds")
			local ch = player.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - muzzle).Magnitude < 20 then shake(0.8, 0.15) end
		end
		if model and model.Parent and typeof(dir) == "Vector3" then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "Cannon_Barrel" or p.Name == "Cannon_Brass") then
					local cf0 = p.CFrame
					local back = Vector3.new(-dir.X, 0, -dir.Z)
					if back.Magnitude > 0.01 then
						p.CFrame = cf0 + back.Unit * 0.35
						TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
					end
				end
			end
		end
	elseif kind == "cannonDone" then
		local model = a[1]
		local pp = model and model:FindFirstChildWhichIsA("BasePart")
		if pp then burst(pp.Position, Color3.fromRGB(200, 190, 170), 10, 6, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "tramp" then -- v114 Trampoline bounce
		local itemId, pos, model, trampModel, n = a[1], a[2], a[3], a[4], a[5] or 1
		sound("Boing", pos, 0.9 + n * 0.12)
		ringFx(pos + Vector3.new(0, 1, 0), Color3.fromRGB(120, 170, 255), 2, 5 + n * 2, 0.3)
		if trampModel and trampModel.Parent then
			for _, p in ipairs(trampModel:GetChildren()) do
				if p:IsA("BasePart") and p.Name == "Trampoline_Mat" then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 * CFrame.new(0, -0.35, 0)
					TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
		end
		if model == player.Character and n >= 3 then flashNote("MAX BOUNCE!") end
	elseif kind == "freeze" then -- v115 Freeze Ray: an ice block around them
		local model, dur = a[1], a[2] or 1.5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local ice = Instance.new("Part")
			ice.Name = "SOPIceBlock"
			ice.Size = Vector3.new(4.2, 6.2, 3.2)
			ice.Material = Enum.Material.Ice
			ice.Color = Color3.fromRGB(170, 230, 255)
			ice.Transparency = 0.45
			ice.CanCollide = false ice.CanQuery = false ice.CanTouch = false ice.Massless = true ice.CastShadow = false
			ice.CFrame = r.CFrame * CFrame.new(0, -0.4, 0)
			local w = Instance.new("WeldConstraint") w.Part0 = ice w.Part1 = r w.Parent = ice
			ice.Parent = model
			Debris:AddItem(ice, dur + 0.1)
			sound("SnowHit", r, 1.1)
			burst(r.Position, Color3.fromRGB(200, 240, 255), 16, 10, 0.5)
		end
		if model == player.Character then flashNote("FROZEN! the next hit shatters you") itemLockUntil = os.clock() + dur itemLockWhy = "Frozen!" end
	elseif kind == "thaw" or kind == "shatter" then
		local model = a[1]
		local ice = model and model:FindFirstChild("SOPIceBlock")
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if model == player.Character and itemLockWhy == "Frozen!" then itemLockUntil = 0 end
		if ice then ice:Destroy() end
		if r then
			burst(r.Position, Color3.fromRGB(200, 240, 255), kind == "shatter" and 26 or 10, kind == "shatter" and 24 or 8, 0.6)
			if kind == "shatter" then sound("SnowHit", r, 1.3) end
		end
	elseif kind == "honey" then -- v115 Honey Pot: dripping, sticky hands
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local att = Instance.new("Attachment") att.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Rate = 18 pe.Lifetime = NumberRange.new(0.5, 0.8) pe.Speed = NumberRange.new(0, 1)
			pe.Acceleration = Vector3.new(0, -18, 0)
			pe.Size = NumberSequence.new(0.35, 0.1)
			pe.Color = ColorSequence.new(Color3.fromRGB(240, 170, 40))
			pe.Parent = att
			Debris:AddItem(att, dur)
			local hl = Instance.new("Highlight")
			hl.FillColor = Color3.fromRGB(240, 170, 40) hl.FillTransparency = 0.6 hl.OutlineTransparency = 1
			hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote(("STICKY HANDS! no items for %d s"):format(dur)) itemLockUntil = os.clock() + dur itemLockWhy = "Sticky hands!" end
	elseif kind == "rewind" then -- v115 Hourglass
		local model, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Warp", to, 1)
			burst(from, Color3.fromRGB(230, 200, 120), 18, 10, 0.5)
			burst(to, Color3.fromRGB(255, 230, 150), 22, 12, 0.6)
			ringFx(to - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 130), 1, 8, 0.4)
		end
		if model == player.Character then flashNote("REWIND!") end
	elseif kind == "cloud" then -- v115 Cloud Jar: puff in, bob gently
		local pos, model, life = a[1], a[2], a[3] or 7
		sound("Bubbles", pos, 0.8)
		burst(pos + Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 255, 255), 20, 8, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		if model then -- a gentle bob on this screen (the floor itself stays put)
			task.spawn(function()
				local parts = {}
				for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") and p.Name ~= "CloudFloor" then parts[p] = p.CFrame end end
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < life do
					local off = math.sin((os.clock() - t0) * 2.2) * 0.15
					for p, cf0 in pairs(parts) do if p.Parent then p.CFrame = cf0 + Vector3.new(0, off, 0) end end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "cloudGone" then
		local model = a[1]
		if model then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and p.Name ~= "CloudFloor" then TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play() end
			end
		end
	elseif kind == "shieldBreak" then -- v116 Wrecking Ball smashed a Shield
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("ShieldBlock", pos, 1.2) sound("BatHit", pos, 1)
			burst(pos, Color3.fromRGB(150, 210, 255), 24, 22, 0.5)
		end
		if model == player.Character then flashNote("SHIELD SMASHED!") end
	elseif kind == "pogo" then
		local model = a[1]
		if model == player.Character then flashNote("POGO! land on someone to stomp them") end
	elseif kind == "pogoBoing" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.55) end
	elseif kind == "stomp" then
		local model, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Pow", vr, 1)
			ringFx(vr.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 1, 7, 0.3)
			burst(vr.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 14, 14, 0.45)
		end
		if victim == player.Character then shake(1.2, 0.2) flashNote("STOMPED!") end
	elseif kind == "rocketUp" or kind == "rocketDive" then -- v116 Rocket Boots: flame jets under the feet
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound(kind == "rocketUp" and "Rocket" or "Whoosh", r, 0.8)
			local boots = model:FindFirstChild("SOPRocketBoots")
			for _, p in ipairs(boots and boots:GetChildren() or {}) do
				if p:IsA("BasePart") and string.find(p.Name, "Flame") and not p:FindFirstChild("Jet") then
					local att = Instance.new("Attachment") att.Name = "Jet" att.Parent = p
					local pe = Instance.new("ParticleEmitter")
					pe.Texture = "rbxasset://textures/particles/fire_main.dds"
					pe.Rate = 60 pe.Lifetime = NumberRange.new(0.15, 0.3) pe.Speed = NumberRange.new(10, 16)
					pe.EmissionDirection = Enum.NormalId.Bottom
					pe.Size = NumberSequence.new(0.7, 0.1)
					pe.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 30))
					pe.LightEmission = 0.8
					pe.Parent = att
				end
			end
			burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 170, 70), 12, 14, 0.5)
		end
		if model == player.Character and kind == "rocketUp" then flashNote("BLAST OFF! you'll slam down ahead") end
	elseif kind == "pinataBurst" then -- v116 confetti + candy
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			for _, col in ipairs({ Color3.fromRGB(255, 120, 200), Color3.fromRGB(255, 210, 60), Color3.fromRGB(80, 170, 255), Color3.fromRGB(120, 230, 110) }) do
				burst(pos, col, 16, 28, 0.8)
			end
			sound("Pow", pos, 1) sound("Squeak", pos, 0.8)
		end
	elseif kind == "anvilWarn" then -- v117 Anvil: a dark shadow that grows until it drops
		local pos, delay, radius = a[1], a[2] or 0.9, a[3] or 4
		if typeof(pos) == "Vector3" then
			local sh = Instance.new("Part")
			sh.Shape = Enum.PartType.Cylinder
			sh.Size = Vector3.new(0.08, 1, 1)
			sh.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			sh.Color = Color3.fromRGB(20, 20, 24) sh.Material = Enum.Material.SmoothPlastic sh.Transparency = 0.5
			sh.Anchored = true sh.CanCollide = false sh.CanQuery = false sh.CanTouch = false sh.CastShadow = false
			sh.Parent = PFX.folder()
			TweenService:Create(sh, TweenInfo.new(delay), { Size = Vector3.new(0.08, radius * 2, radius * 2), Transparency = 0.25 }):Play()
			Debris:AddItem(sh, delay + 0.05)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Anvil")
			if tpl then -- the anvil itself, falling from high up onto the spot
				local m = tpl:Clone()
				for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
				pcall(function() m:ScaleTo(2.2) end)
				m:PivotTo(CFrame.new(pos + Vector3.new(0, 60, 0)))
				m.Parent = PFX.folder()
				local t0 = os.clock()
				task.spawn(function()
					while m.Parent and os.clock() - t0 < delay do
						local k = (os.clock() - t0) / delay
						m:PivotTo(CFrame.new(pos + Vector3.new(0, 60 * (1 - k * k), 0)))
						RunService.RenderStepped:Wait()
					end
					m:PivotTo(CFrame.new(pos))
					task.delay(0.7, function() for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1 }):Play() end end end)
					Debris:AddItem(m, 1.2)
				end)
			end
		end
	elseif kind == "anvilDrop" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.2) sound("Boom", pos, 0.5)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(200, 200, 205), 2, 10, 0.35)
			burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(170, 160, 150), 16, 14, 1, "rbxasset://textures/particles/smoke_main.dds")
			local ch = player.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - pos).Magnitude < 14 then shake(1.3, 0.2) end
		end
	elseif kind == "jack" then -- v117 Jack-in-the-Box: the glove springs out
		local model, dir, victim = a[1], a[2], a[3]
		if model and model.Parent and typeof(dir) == "Vector3" then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "SpringBoxingGlove_Glove" or p.Name == "SpringBoxingGlove_Cuff") then
					local cf0 = p:GetAttribute("RestCF")
					if typeof(cf0) ~= "CFrame" then cf0 = p.CFrame p:SetAttribute("RestCF", cf0) end
					p.CFrame = cf0 + dir * 3.5
					TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { CFrame = cf0 }):Play()
				end
			end
			local pp = model:FindFirstChildWhichIsA("BasePart")
			if pp then sound("Boing", pp, 1.1) end
		end
		if victim == player.Character then flashNote("BOING! jack-in-the-box") end
	elseif kind == "ice" then -- v117 Slippery Potion
		local pos, radius = a[1], a[2] or 3.2
		sound("SnowHit", pos, 1)
		burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(190, 230, 255), 22, 14, 0.5)
		ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 240, 255), 1, radius * 2, 0.3)
	elseif kind == "iceGone" then
		local model = a[1]
		if model then for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then TweenService:Create(p, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end end
	elseif kind == "slip" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1.3) end
		if model == player.Character then flashNote("ICE! you're sliding") end
	elseif kind == "bees" then -- v117 Bee Hive
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 1.4) end
		if model == player.Character then flashNote("GO GET 'EM!") end
	elseif kind == "beeGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(250, 200, 40), 6, 6, 0.3) end
	elseif kind == "sting" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(250, 200, 40), 10, 10, 0.35) end
		if model == player.Character then flashNote("STUNG! slowed") end
	elseif kind == "shout" then -- v118 Megaphone: a sound-wave cone
		local model, pos, look, range = a[1], a[2], a[3], a[4] or 24
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pow", pos, 0.8) sound("Whoosh", pos, 0.6)
			for i = 1, 3 do
				task.delay((i - 1) * 0.08, function()
					local ring = Instance.new("Part")
					ring.Shape = Enum.PartType.Cylinder
					ring.Size = Vector3.new(0.15, 2, 2)
					ring.Material = Enum.Material.Neon
					ring.Color = Color3.fromRGB(255, 230, 120)
					ring.Transparency = 0.3
					ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
					local at = pos + Vector3.new(0, 1, 0) + look * 1.5
					ring.CFrame = CFrame.lookAt(at, at + look) * CFrame.Angles(0, math.rad(90), 0)
					ring.Parent = PFX.folder()
					local to = pos + Vector3.new(0, 1, 0) + look * (range * 0.7)
					TweenService:Create(ring, TweenInfo.new(0.4), { CFrame = CFrame.lookAt(to, to + look) * CFrame.Angles(0, math.rad(90), 0), Size = Vector3.new(0.15, range * 0.8, range * 0.8), Transparency = 1 }):Play()
					Debris:AddItem(ring, 0.45)
				end)
			end
		end
	elseif kind == "fear" then
		local model, dur = a[1], a[2] or 1.4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(180, 140, 255), 8, 6, 0.4) end
		if model == player.Character then shake(0.8, 0.2) flashNote("AAAH! (you panic and run)") end
	elseif kind == "carpet" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Wind", r, 0.6) burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(255, 220, 120), 14, 8, 0.4) end
		if model == player.Character then flashNote("MAGIC CARPET! turn to steer") end
	elseif kind == "carpetEnd" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 3, 0), Color3.fromRGB(200, 120, 220), 12, 8, 0.4) end
	elseif kind == "kite" then
		local model = a[1]
		if model == player.Character then flashNote("KITE! jump off and glide") end
	elseif kind == "kiteEnd" then
		-- nothing to clean up on screen
	elseif kind == "tornadoGone" then
		local model = a[1]
		local pp = model and model:FindFirstChildWhichIsA("BasePart")
		if pp then burst(pp.Position, Color3.fromRGB(200, 205, 215), 16, 10, 1, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "ink" then -- v120 Ink Bottle: splats over the victim's screen
		local model, dur = a[1], a[2] or 3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(30, 20, 50), 18, 12, 0.6) end
		if model == player.Character then
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPInk" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 50
			local rnd = Random.new()
			for i = 1, 9 do
				local f = Instance.new("Frame")
				local s = rnd:NextNumber(0.22, 0.45)
				f.Size = UDim2.fromScale(s, s * 1.6)
				f.Position = UDim2.fromScale(rnd:NextNumber(-0.05, 0.85), rnd:NextNumber(-0.05, 0.75))
				f.BackgroundColor3 = Color3.fromRGB(18, 12, 30)
				f.BorderSizePixel = 0
				f.BackgroundTransparency = 0.02
				local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
				local ar = Instance.new("UIAspectRatioConstraint") ar.AspectRatio = rnd:NextNumber(0.8, 1.3) ar.Parent = f
				f.Parent = gui
				task.delay(dur * rnd:NextNumber(0.55, 0.9), function()
					if f.Parent then TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1, Position = f.Position + UDim2.fromScale(0, 0.08) }):Play() end
				end)
			end
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, dur + 0.7)
			flashNote("INKED!")
		end
	elseif kind == "ghost" then -- v120 Ghost Potion
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 245, 255), 20, 8, 0.6) sound("Warp", r, 0.6) end
		if model == player.Character then
			flashNote("GHOST! bots can't see you")
			task.delay(0.1, function() -- you still see yourself faintly
				for _, p in ipairs(model:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency >= 0.9 and p.Transparency < 1 then p.Transparency = 0.6 end end
			end)
		end
	elseif kind == "ghostOff" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 245, 255), 12, 6, 0.5) end
	elseif kind == "potato" then -- v120 Hot Potato: whoever has it
		local holder, left = a[1], a[2] or 4
		local r = holder and holder:FindFirstChild("HumanoidRootPart")
		if r then sound("Fuse", r, 0.8) end
		if holder == player.Character then flashNote(("HOT POTATO! touch someone to pass it (%d s)"):format(math.ceil(left))) end
	elseif kind == "potatoBoom" then
		local pos, holder = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1)
			burst(pos, Color3.fromRGB(255, 160, 60), 24, 24, 0.8)
			burst(pos, Color3.fromRGB(200, 190, 170), 12, 12, 1.2, "rbxasset://textures/particles/smoke_main.dds")
		end
		if holder == player.Character then shake(1.6, 0.3) end
	elseif kind == "strike" then -- v120 Bowling Ball
		local model, at = a[1], a[2]
		if typeof(at) == "Vector3" then sound("BatHit", at, 1) burst(at + Vector3.new(0, 1, 0), Color3.fromRGB(255, 255, 255), 14, 16, 0.4) end
		if model == player.Character then flashNote("STRIKE!") end
	elseif kind == "jet" then -- v121 Jetpack: flame + smoke out of the pack, a whoosh
		local model, d, dur = a[1], a[2], a[3] or 0.35
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1.2)
			local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or r
			local at = Instance.new("Attachment")
			at.Position = Vector3.new(0, -torso.Size.Y / 2, torso.Size.Z / 2 + 0.4)
			at.Parent = torso
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 80, 30))
			fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0.2) })
			fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
			fire.LightEmission = 1
			fire.Lifetime = NumberRange.new(0.2, 0.35)
			fire.Speed = NumberRange.new(14, 20)
			fire.EmissionDirection = Enum.NormalId.Bottom
			fire.SpreadAngle = Vector2.new(12, 12)
			fire.Rate = 140
			fire.Parent = at
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Color = ColorSequence.new(Color3.fromRGB(200, 200, 205))
			smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.4) })
			smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
			smoke.Lifetime = NumberRange.new(0.5, 0.9)
			smoke.Speed = NumberRange.new(4, 7)
			smoke.EmissionDirection = Enum.NormalId.Bottom
			smoke.Rate = 50
			smoke.Parent = at
			task.delay(dur + 0.15, function() fire.Enabled = false smoke.Enabled = false end)
			Debris:AddItem(at, dur + 1.2)
		end
		if model == player.Character then shake(0.6, 0.15) end
	elseif kind == "umbrella" then -- v121 Umbrella: open, raised over you
		local model, dur = a[1], a[2] or 4
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.7) burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 120, 120), 10, 6, 0.4) end
		if model == player.Character then flashNote("UMBRELLA! walk into them to shove") end
	elseif kind == "umbrellaEnd" then
		-- the held umbrella goes away with the tool
	elseif kind == "gum" then -- v121 Bubblegum
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 0.9) end
		if r then burst(r.Position, Color3.fromRGB(255, 150, 210), 16, 10, 0.5) end -- (no client-side scaling: the bubble is welded to the character)
		if model == player.Character then flashNote("BUBBLE! they bounce right off") end
	elseif kind == "gumBounce" then
		local model, other = a[1], a[2]
		local r = (other or model) and (other or model):FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.15) burst(r.Position, Color3.fromRGB(255, 140, 200), 10, 10, 0.35) end
		if other == player.Character then flashNote("BOING! bubblegum") end
	elseif kind == "gumPop" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 0.8) burst(pos, Color3.fromRGB(255, 128, 196), 26, 18, 0.5) end
	elseif kind == "dome" then -- v121 Snow Globe: the glass rises out of the ground, snow falls inside
		local spot, R, H, dur, model = a[1], a[2] or 9, a[3] or 13, a[4] or 6, a[5]
		if typeof(spot) == "Vector3" then
			sound("SnowHit", spot, 0.7) sound("ShieldUp", spot, 0.9)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 30, 18, 0.7)
			if model then
				for _, w in ipairs(model:GetChildren()) do
					if w:IsA("BasePart") and w.Name == "DomeWall" then
						local cf = w.CFrame
						w.LocalTransparencyModifier = 0
						w.CFrame = cf * CFrame.new(0, -H, 0)
						TweenService:Create(w, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
					end
				end
			end
			local snow = Instance.new("Part")
			snow.Size = Vector3.new(R * 1.6, 0.2, R * 1.6)
			snow.Anchored = true snow.CanCollide = false snow.CanQuery = false snow.CanTouch = false snow.Transparency = 1
			snow.CFrame = CFrame.new(spot + Vector3.new(0, H - 2, 0))
			snow.Parent = PFX.folder()
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
			pe.Size = NumberSequence.new(0.35)
			pe.Lifetime = NumberRange.new(2.5, 3.5)
			pe.Speed = NumberRange.new(2, 4)
			pe.EmissionDirection = Enum.NormalId.Bottom
			pe.SpreadAngle = Vector2.new(25, 25)
			pe.Rate = 40
			pe.Parent = snow
			Debris:AddItem(snow, dur + 0.5)
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and typeof(spot) == "Vector3" and Vector3.new(me.Position.X - spot.X, 0, me.Position.Z - spot.Z).Magnitude < R then flashNote("SNOW GLOBE! nobody in, nobody out") end
	elseif kind == "domeGone" then
		local spot, model = a[1], a[2]
		if typeof(spot) == "Vector3" then sound("ShieldBlock", spot, 1.1) burst(spot + Vector3.new(0, 4, 0), Color3.fromRGB(210, 236, 255), 30, 22, 0.6) end
		if model then for _, w in ipairs(model:GetChildren()) do if w:IsA("BasePart") then TweenService:Create(w, TweenInfo.new(0.3), { Transparency = 1 }):Play() end end end
	elseif kind == "yoyo" then -- v122 Yo-Yo: the yo-yo spins out along the line and zips back on its string
		local model, from, d, reach, outT, backT = a[1], a[2], a[3], a[4] or 15, a[5] or 0.2, a[6] or 0.25
		if typeof(from) == "Vector3" and typeof(d) == "Vector3" then
			sound("Whip", from, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("YoYo")
			local yo
			if tpl then
				yo = tpl:Clone()
				for _, p in ipairs(yo:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false if p.Name == "YoYo_String" then p.Transparency = 1 end end end
				pcall(function() yo:ScaleTo(1.6) end)
				yo.Parent = PFX.folder()
			end
			local str = Instance.new("Part")
			str.Name = "YoYoString"
			str.Anchored = true str.CanCollide = false str.CanQuery = false str.CanTouch = false str.CastShadow = false
			str.Color = Color3.fromRGB(238, 232, 212) str.Material = Enum.Material.SmoothPlastic
			str.Parent = PFX.folder()
			-- hide the held yo-yo while it's out
			local hidden = {}
			for _, t in ipairs(model and model:GetChildren() or {}) do
				if t:IsA("Tool") then for _, p in ipairs(t:GetChildren()) do if p:IsA("BasePart") and (p.Name == "YoYo_Red" or p.Name == "YoYo_White" or p.Name == "YoYo_Axle") then p.LocalTransparencyModifier = 1 table.insert(hidden, p) end end end
			end
			task.spawn(function()
				local t0 = os.clock()
				local total = outT + backT
				local hand = model and (model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm"))
				while os.clock() - t0 < total do
					local t = os.clock() - t0
					local k = t < outT and (t / outT) or (1 - (t - outT) / backT)
					k = 1 - (1 - k) * (1 - k)
					local h = (hand and hand.Parent) and (hand.Position - Vector3.new(0, 0.6, 0)) or from
					local pos = h + d * (reach * k)
					if yo then pcall(function() yo:PivotTo(CFrame.lookAt(pos, pos + d) * CFrame.Angles(t * 40, 0, 0) * CFrame.new(0, 0.62 * 1.6, 0)) end) end
					local len = (pos - h).Magnitude
					if len > 0.05 then
						str.Size = Vector3.new(0.07, 0.07, len)
						str.CFrame = CFrame.lookAt(h, pos) * CFrame.new(0, 0, -len / 2)
					end
					RunService.RenderStepped:Wait()
				end
				if yo then yo:Destroy() end
				str:Destroy()
				for _, p in ipairs(hidden) do if p.Parent then p.LocalTransparencyModifier = 0 end end
			end)
		end
	elseif kind == "yoyoPull" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Reel", r, 1.2) end
		if model == player.Character then flashNote("YO-YO'D! reeled in") end
	elseif kind == "gravWave" then -- v122 Gravity Remote: a purple ring rolls out
		local model, pos, range = a[1], a[2], a[3] or 25
		if typeof(pos) == "Vector3" then
			sound("GravHum", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(170, 90, 255), 2, range * 2, 0.5)
			ringFx(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(210, 160, 255), 1, range * 1.6, 0.6)
		end
	elseif kind == "floaty" then
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "SOPFloatyFX"
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(190, 120, 255))
			pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
			pe.LightEmission = 0.8
			pe.Lifetime = NumberRange.new(0.6, 1.0)
			pe.Speed = NumberRange.new(0.5, 1.5)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Acceleration = Vector3.new(0, 3, 0)
			pe.Rate = 16
			pe.Parent = r
			Debris:AddItem(pe, dur + 0.2)
		end
		if model == player.Character then flashNote("FLOATY! low gravity, careful") end
	elseif kind == "floatyOff" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local pe = r and r:FindFirstChild("SOPFloatyFX")
		if pe then pe.Enabled = false Debris:AddItem(pe, 1) end
	elseif kind == "mystery" then -- v122 Mystery Box: the lid pops, a burst of "?" colours and what you got
		local model, what, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("PowerUp", pos, 1)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(240, 182, 52), 18, 14, 0.5)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 80, 230), 18, 14, 0.5)
		end
		local names = { boom = "BOOM! everyone blasted away", ghost = "GHOST! you're invisible", bubble = "BUBBLE! they bounce off you", speed = "SPEED RUSH!", rocket = "ROCKET RIDE! wheee" }
		if model == player.Character then flashNote("MYSTERY BOX: " .. (names[what] or "?")) end
	elseif kind == "beat" then -- v122 Boombox: the speakers thump, a ring of sound and music notes
		local pos, model, n, radius = a[1], a[2], a[3] or 1, a[4] or 13
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.1)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 120, 200), 2, radius * 2, 0.35)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromHSV((n * 0.17) % 1, 0.7, 1), 12, 10, 0.45)
		end
		if model then
			for _, p in ipairs(model:GetChildren()) do
				if p:IsA("BasePart") and (p.Name == "Boombox_Cones" or p.Name == "Boombox_Glow") then
					local s0 = p.Size
					TweenService:Create(p, TweenInfo.new(0.08), { Size = s0 * 1.18 }):Play()
					task.delay(0.1, function() if p.Parent then TweenService:Create(p, TweenInfo.new(0.2), { Size = s0 }):Play() end end)
				end
			end
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude < radius then shake(0.5, 0.12) end
	elseif kind == "boomboxGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(200, 190, 170), 10, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "caltrops" then -- v123 Caltrops: the bag bursts
		local spot, n = a[1], a[2] or 0
		if typeof(spot) == "Vector3" then sound("TrapSnap", spot, 0.7) burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(190, 170, 140), 14, 10, 0.4) end
	elseif kind == "trip" then
		local model, at = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("TrapSnap", r, 1.2) burst(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(160, 165, 175), 10, 10, 0.3) end
		if model == player.Character then shake(1, 0.2) flashNote("OUCH! caltrop") end
	elseif kind == "dizzy" then -- v123 Sticky Hand: spinning stars over their head; on your own screen the controls flip
		local model, dur = a[1], a[2] or 3
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head, 1.1)
			local holder = Instance.new("Part")
			holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.Transparency = 1
			holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false
			holder.Parent = PFX.folder()
			local stars = {}
			for i = 1, 3 do
				local st = Instance.new("Part")
				st.Shape = Enum.PartType.Ball
				st.Size = Vector3.new(0.45, 0.45, 0.45)
				st.Material = Enum.Material.Neon
				st.Color = ({ Color3.fromRGB(255, 230, 80), Color3.fromRGB(255, 140, 200), Color3.fromRGB(120, 230, 255) })[i]
				st.Anchored = true st.CanCollide = false st.CanQuery = false st.CanTouch = false st.CastShadow = false
				st.Parent = holder
				stars[i] = st
			end
			-- the pink hand stuck on their face for a beat
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("StickyHandTip")
			local face
			if tpl then
				face = tpl:Clone()
				for _, q in ipairs(face:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() face:ScaleTo(1.4) end)
				face.Parent = PFX.folder()
			end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and head.Parent do
					local t = os.clock() - t0
					for i, st in ipairs(stars) do
						local ang = t * 6 + i * (math.pi * 2 / 3)
						st.CFrame = CFrame.new(head.Position + Vector3.new(math.cos(ang) * 1.1, 1.1 + math.sin(t * 8 + i) * 0.12, math.sin(ang) * 1.1))
					end
					if face and t < 0.9 then pcall(function() face:PivotTo(head.CFrame * CFrame.new(0, -0.3, -0.75) * CFrame.Angles(math.rad(-90), 0, 0)) end)
					elseif face then face:Destroy() face = nil end
					RunService.RenderStepped:Wait()
				end
				holder:Destroy()
				if face then face:Destroy() end
			end)
		end
		if model == player.Character then
			flashNote("DIZZY! your controls are backwards")
			local hum = model:FindFirstChildOfClass("Humanoid")
			local ok, controls = pcall(function() return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2)):GetControls() end)
			local name = "SOPDizzy"
			pcall(function() RunService:UnbindFromRenderStep(name) end)
			if ok and controls and hum then
				RunService:BindToRenderStep(name, Enum.RenderPriority.Input.Value + 1, function()
					if not model.Parent or not model:GetAttribute("SOPDizzyUntil") then
						RunService:UnbindFromRenderStep(name)
						return
					end
					local v = controls:GetMoveVector()
					if v.Magnitude > 0.05 then hum:Move(-v, true) end
				end)
				task.delay(dur + 0.1, function() pcall(function() RunService:UnbindFromRenderStep(name) end) end)
			end
		end
	elseif kind == "beacon" then -- v123 Teleport Remote
		local model, pos, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Warp", pos, 0.6) ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(70, 236, 255), 1, 6, 0.4) end
		if m then
			for _, q in ipairs(m:GetChildren()) do
				if q:IsA("BasePart") and (q.Name == "BeaconPad_Glow" or q.Name == "BeaconPad_Lamp") then
					local tw = TweenService:Create(q, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.5 })
					tw:Play()
				end
			end
		end
		if model == player.Character then flashNote("BEACON DOWN! click again to beam someone onto it") end
	elseif kind == "beaconGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(70, 236, 255), 10, 6, 0.3) end
	elseif kind == "beamed" then
		local model, from, dest = a[1], a[2], a[3]
		if typeof(from) == "Vector3" and typeof(dest) == "Vector3" then
			local len = (dest - from).Magnitude
			if len > 0.5 then
				local beam = Instance.new("Part")
				beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
				beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(70, 236, 255)
				beam.Size = Vector3.new(0.4, 0.4, len)
				beam.CFrame = CFrame.lookAt(from, dest) * CFrame.new(0, 0, -len / 2)
				beam.Parent = PFX.folder()
				TweenService:Create(beam, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(0.05, 0.05, len) }):Play()
				Debris:AddItem(beam, 0.45)
			end
		end
		if model == player.Character then flashNote("BEAMED! teleport remote") end
	elseif kind == "grow" then -- v125 Super Mushroom
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 1) burst(r.Position, Color3.fromRGB(255, 80, 80), 20, 14, 0.6) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 255, 255), 14, 10, 0.4) end
		if model == player.Character then shake(0.8, 0.25) flashNote("SUPER SIZE! you're huge for 6 s") end
	elseif kind == "ungrow" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 200, 200), 12, 8, 0.4) end
	elseif kind == "whistle" then -- v125 Whistle: red light
		local model, pos, R, warnT, watch = a[1], a[2], a[3] or 30, a[4] or 0.6, a[5] or 1.8
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.2)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 60, 60), 2, R * 2, 0.5)
		end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and model ~= player.Character and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= R then
			flashNote("RED LIGHT! DON'T MOVE")
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPRedLight" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 40
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 0, 0) f.BackgroundTransparency = 0.82 f.BorderSizePixel = 0
			f.Parent = gui
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, warnT + watch)
		elseif model == player.Character then
			flashNote("RED LIGHT! anyone who moves gets blown away")
		end
	elseif kind == "caught" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Pow", r, 1) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 60, 60), 16, 14, 0.5) end
		if model == player.Character then flashNote("YOU MOVED! caught") end
	elseif kind == "greenLight" then
		local g = player:FindFirstChildOfClass("PlayerGui") and player.PlayerGui:FindFirstChild("SOPRedLight")
		if g then g:Destroy() end
	elseif kind == "lantern" then -- v125 Lantern: a warm flash that rolls out
		local model, pos, R = a[1], a[2], a[3] or 22
		if typeof(pos) == "Vector3" then
			sound("Fire", pos, 0.8) sound("PowerUp", pos, 0.6)
			ringFx(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 90), 2, R * 2, 0.45)
			local lp = Instance.new("Part")
			lp.Size = Vector3.new(0.2, 0.2, 0.2) lp.Transparency = 1 lp.Anchored = true lp.CanCollide = false lp.CanQuery = false lp.CanTouch = false
			lp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) lp.Parent = PFX.folder()
			local light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 190, 90) light.Range = R light.Brightness = 4 light.Parent = lp
			TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 }):Play()
			Debris:AddItem(lp, 0.9)
		end
		if model == player.Character then flashNote("LANTERN! their buffs are snuffed, your curses cleared") end
		if model == player.Character then -- your own ink / red light screens go too
			local pg = player:FindFirstChildOfClass("PlayerGui")
			for _, nm in ipairs({ "SOPInk" }) do local g = pg and pg:FindFirstChild(nm) if g then g:Destroy() end end
		end
	elseif kind == "snuffed" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(120, 110, 100), 14, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
		if model == player.Character then flashNote("SNUFFED! your buffs are gone") end
	elseif kind == "sawBounce" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then sound("SwordHit", pos, 0.6) burst(pos, Color3.fromRGB(255, 220, 120), 12, 18, 0.25) end
	elseif kind == "spring" then -- v126 Spring Shoes
		local model, dur, jumps = a[1], a[2] or 10, a[3] or 3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.9) end
		if model == player.Character then springLeft = jumps flashNote("SPRING SHOES! jump again in mid-air (" .. jumps .. ")") end
	elseif kind == "springEnd" then
		if a[1] == player.Character then springLeft = 0 end
	elseif kind == "springHop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.1) burst(r.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(120, 200, 255), 12, 10, 0.4) end
	elseif kind == "soak" then -- v128 Water Balloon: SPLOOSH
		local spot, R = a[1], a[2] or 7
		if typeof(spot) == "Vector3" then
			sound("Splat", spot, 1.2)
			burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(110, 190, 255), 34, 24, 0.5)
			burst(spot + Vector3.new(0, 0.3, 0), Color3.fromRGB(220, 240, 255), 14, 12, 0.35)
			ringFx(spot + Vector3.new(0, 0.25, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.45)
		end
	elseif kind == "wet" then -- v128: dripping blue for a while
		local model, dur = a[1], a[2] or 6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local old = r:FindFirstChild("SOPDrips") if old then old:Destroy() end
			local oldH = model:FindFirstChild("SOPWetTint") if oldH then oldH:Destroy() end
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "SOPDrips"
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255))
			pe.Rate = 16 pe.Lifetime = NumberRange.new(0.4, 0.7) pe.Speed = NumberRange.new(1, 3)
			pe.SpreadAngle = Vector2.new(40, 40) pe.Acceleration = Vector3.new(0, -35, 0)
			pe.Size = NumberSequence.new(0.2) pe.LightEmission = 0.3 pe.EmissionDirection = Enum.NormalId.Bottom
			pe.Parent = r
			Debris:AddItem(pe, dur)
			local hl = Instance.new("Highlight")
			hl.Name = "SOPWetTint" hl.FillColor = Color3.fromRGB(90, 170, 255) hl.FillTransparency = 0.72 hl.OutlineTransparency = 1
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote("SOAKED! slower, and ice + lightning hit you harder") end
	elseif kind == "dice" then -- v128 Lucky Dice: it tumbles, then the number comes up
		local spot, n, rt = a[1], a[2] or 1, a[3] or 0.7
		if typeof(spot) == "Vector3" then
			sound("Boing", spot, 0.9)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Dice")
			-- which way up shows each number (Roblox faces: +Y=1, +Z=2, -X=3, +X=4, -Z=5, -Y=6)
			local faces = { CFrame.new(), CFrame.Angles(math.rad(-90), 0, 0), CFrame.Angles(0, 0, math.rad(-90)), CFrame.Angles(0, 0, math.rad(90)), CFrame.Angles(math.rad(90), 0, 0), CFrame.Angles(math.pi, 0, 0) }
			if tpl then
				local die = tpl:Clone()
				for _, q in ipairs(die:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() die:ScaleTo(2.2) end)
				local base = spot + Vector3.new(0, 1.0, 0)
				die:PivotTo(CFrame.new(base))
				die.Parent = workspace
				task.spawn(function()
					local t0 = os.clock()
					local spin = Vector3.new(math.random() * 20 - 10, math.random() * 20 - 10, math.random() * 20 - 10)
					while die.Parent and os.clock() - t0 < rt * 0.8 do
						local t = os.clock() - t0
						local hop = math.abs(math.sin(t * 9)) * 1.2 * (1 - t / rt)
						die:PivotTo(CFrame.new(base + Vector3.new(0, hop, 0)) * CFrame.Angles(spin.X * t, spin.Y * t, spin.Z * t))
						task.wait()
					end
					if die.Parent then die:PivotTo(CFrame.new(base) * CFrame.Angles(0, math.random() * math.pi * 2, 0) * (faces[n] or CFrame.new())) end
				end)
				Debris:AddItem(die, rt + 1.6)
			end
			task.delay(rt * 0.8, function()
				local holder = Instance.new("Part")
				holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false holder.Transparency = 1
				holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.CFrame = CFrame.new(spot + Vector3.new(0, 3.6, 0)) holder.Parent = workspace
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 120) bb.AlwaysOnTop = true bb.MaxDistance = 150 bb.Parent = holder
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = tostring(n) .. (n == 6 and "!" or "")
				tl.TextColor3 = n == 1 and Color3.fromRGB(200, 200, 205) or n == 6 and Color3.fromRGB(255, 215, 60) or Color3.fromRGB(255, 255, 255)
				tl.TextStrokeTransparency = 0 tl.TextStrokeColor3 = Color3.fromRGB(40, 20, 50)
				tl.Parent = bb
				Debris:AddItem(holder, 1.4)
				if n == 6 then burst(spot + Vector3.new(0, 2, 0), Color3.fromRGB(255, 215, 60), 30, 26, 0.5) end
			end)
		end
	elseif kind == "diceDud" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then sound("Squeak", spot, 0.8) burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(170, 170, 175), 10, 5, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "fireworkRide" then -- v128 Firework: riding it up into the sky
		local model, dur = a[1], a[2] or 1
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Rocket", r, 1)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("FireworkRocket")
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPFireworkRide"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() m:ScaleTo(2.4) end)
				m:PivotTo(r.CFrame * CFrame.new(0, -4.6, 0))
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				m.Parent = model
				Debris:AddItem(m, dur)
			end
			local at = Instance.new("Attachment") at.Name = "SOPFireworkFlame" at.Position = Vector3.new(0, -4.8, 0) at.Parent = r
			local fe = Instance.new("ParticleEmitter")
			fe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			fe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 90, 40))
			fe.Rate = 90 fe.Lifetime = NumberRange.new(0.25, 0.45) fe.Speed = NumberRange.new(12, 18)
			fe.EmissionDirection = Enum.NormalId.Bottom fe.SpreadAngle = Vector2.new(14, 14) fe.LightEmission = 1
			fe.Size = NumberSequence.new(0.5, 0) fe.Parent = at
			Debris:AddItem(at, dur)
		end
		if model == player.Character then flashNote("WHEEE! you're riding a firework") end
	elseif kind == "fireworkBurst" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.1)
			for _, c in ipairs({ Color3.fromRGB(255, 70, 90), Color3.fromRGB(255, 210, 60), Color3.fromRGB(90, 230, 120), Color3.fromRGB(90, 160, 255), Color3.fromRGB(255, 120, 230) }) do
				burst(pos, c, 14, 34, 0.55)
			end
			ringFx(pos, Color3.fromRGB(255, 230, 140), 1, 18, 0.4)
		end
	elseif kind == "timeStop" then -- v128 Clock Bomb: TIME STOPS
		local pos, R, dur = a[2], a[3] or 13, a[4] or 2.5
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1.2)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(210, 220, 255), 1, R * 2, 0.5)
			local sph = Instance.new("Part")
			sph.Shape = Enum.PartType.Ball sph.Size = Vector3.new(R * 2, R * 2, R * 2)
			sph.Material = Enum.Material.ForceField sph.Color = Color3.fromRGB(170, 190, 255) sph.Transparency = 0.2
			sph.Anchored = true sph.CanCollide = false sph.CanQuery = false sph.CanTouch = false sph.CastShadow = false
			sph.CFrame = CFrame.new(pos) sph.Parent = workspace
			pcall(function() TweenService:Create(sph, TweenInfo.new(dur), { Transparency = 1 }):Play() end)
			Debris:AddItem(sph, dur + 0.2)
		end
	elseif kind == "timeFrozen" then
		local model, dur = a[1], a[2] or 2.5
		if model then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPTimeTint" hl.FillColor = Color3.fromRGB(150, 150, 170) hl.FillTransparency = 0.35 hl.OutlineColor = Color3.fromRGB(220, 225, 255)
			hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Parent = model
			Debris:AddItem(hl, dur)
		end
		if model == player.Character then flashNote("TIME STOPPED!") itemLockUntil = os.clock() + dur itemLockWhy = "Time stopped!" end
	elseif kind == "timeResume" then
		local model = a[1]
		local hl = model and model:FindFirstChild("SOPTimeTint")
		if hl then hl:Destroy() end
		if model == player.Character and itemLockWhy == "Time stopped!" then itemLockUntil = 0 end
	elseif kind == "grab" then -- v128 Plunger: SHLORP, hoisted up
		local char, model, dur = a[1], a[2], a[3] or 0.7
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Squeak", r, 1) burst(r.Position + Vector3.new(0, 1, 0), Color3.fromRGB(220, 60, 60), 10, 8, 0.4)
			-- polish: the plunger's handle stretches from your hand up to the cup stuck on their back
			local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
			if hand then
				local a0 = Instance.new("Attachment") a0.Name = "SOPGrabA" a0.Position = Vector3.new(0, -hand.Size.Y / 2, 0) a0.Parent = hand
				local a1 = Instance.new("Attachment") a1.Name = "SOPGrabB" a1.Position = Vector3.new(0, -0.4, 0.6) a1.Parent = r
				local b = Instance.new("Beam")
				b.Attachment0 = a0 b.Attachment1 = a1 b.Width0 = 0.22 b.Width1 = 0.22 b.FaceCamera = true b.Segments = 1
				b.Color = ColorSequence.new(Color3.fromRGB(170, 115, 60)) b.LightInfluence = 1 b.Parent = a0
				local cup = Instance.new("Part")
				cup.Name = "SOPGrabCup" cup.Shape = Enum.PartType.Cylinder cup.Size = Vector3.new(0.5, 1.3, 1.3)
				cup.Color = Color3.fromRGB(220, 40, 40) cup.Material = Enum.Material.SmoothPlastic
				cup.CanCollide = false cup.CanQuery = false cup.CanTouch = false cup.Massless = true cup.CastShadow = false
				cup.CFrame = r.CFrame * CFrame.new(0, -0.4, 0.75) * CFrame.Angles(0, math.rad(90), 0)
				local w = Instance.new("WeldConstraint") w.Part0 = cup w.Part1 = r w.Parent = cup
				cup.Parent = model
				Debris:AddItem(a0, dur) Debris:AddItem(a1, dur) Debris:AddItem(cup, dur)
			end
		end
		if model == player.Character then flashNote("PLUNGED! you're getting thrown") itemLockUntil = os.clock() + dur itemLockWhy = "Grabbed!" end
	elseif kind == "grabThrow" then
		local char, model = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1.1) end
	elseif kind == "combo" then -- v129 Squeaky Hammer: x2, x3 HOME RUN
		local model, n, max = a[1], a[2] or 1, a[3] or 3
		local hd = model and (model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart"))
		if hd then
			local snd = sound("Squeak", hd, 1)
			if snd then snd.PlaybackSpeed = 0.9 + 0.25 * n end
			if n > 1 then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(160, 50) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = n >= max and "HOME RUN!" or ("x" .. n)
				tl.TextColor3 = n >= max and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 120, 120)
				tl.TextStrokeTransparency = 0 tl.Parent = bb
				bb.Parent = hd
				Debris:AddItem(bb, 0.9)
				if n >= max then burst(hd.Position, Color3.fromRGB(255, 220, 60), 18, 20, 0.4) end
			end
		end
	elseif kind == "harpooned" then -- v129 Harpoon Gun: skewered
		local model, dur = a[1], a[2] or 1.6
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("ArrowHit", r, 1.1)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Harpoon")
			if tpl then
				local h = tpl:Clone()
				h.Name = "SOPHarpoonStuck"
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() h:ScaleTo(1.6) end)
				h:PivotTo(r.CFrame * CFrame.new(0.3, 0.6, 0.2) * CFrame.Angles(0, math.rad(200), math.rad(10)))
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				h.Parent = model
				Debris:AddItem(h, dur)
			end
		end
		if model == player.Character then flashNote("HARPOONED!") end
	elseif kind == "pinned" then
		local model, dur = a[1], a[2] or 1.2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(220, 225, 235), 12, 10, 0.4) sound("Chain", r, 0.9) end
		if model == player.Character then flashNote("PINNED! can't move") end
	elseif kind == "crystalWall" then -- v129 Crystal Shard: the wall bursts up out of the ground
		local spot, m, dur = a[1], a[2], a[3] or 6
		if typeof(spot) == "Vector3" then
			sound("Pow", spot, 1.1)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(180, 110, 255), 26, 22, 0.5)
			burst(spot + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 130, 120), 12, 10, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
		if m then
			task.spawn(function()
				local parts = {}
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Transparency < 1 then parts[q] = q.CFrame end end
				local t0 = os.clock()
				while os.clock() - t0 < 0.18 do
					local k = (os.clock() - t0) / 0.18
					for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 - Vector3.new(0, (1 - k) * 4.5, 0) end end
					task.wait()
				end
				for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 end end
			end)
		end
	elseif kind == "crystalGone" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then sound("SnowHit", spot, 1.2) burst(spot + Vector3.new(0, 2.5, 0), Color3.fromRGB(190, 130, 255), 30, 16, 0.45) end
	elseif kind == "spicy" then -- v131 Chili Pepper: on fire
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Fire", r, 1.1)
			local old = r:FindFirstChild("SOPSpicyFire") if old then old:Destroy() end
			local f = Instance.new("Fire")
			f.Name = "SOPSpicyFire" f.Size = 7 f.Heat = 12 f.Color = Color3.fromRGB(255, 120, 30) f.SecondaryColor = Color3.fromRGB(255, 40, 20)
			f.Parent = r
			Debris:AddItem(f, dur)
			local l = Instance.new("PointLight") l.Name = "SOPSpicyLight" l.Color = Color3.fromRGB(255, 120, 40) l.Range = 12 l.Brightness = 2 l.Parent = r
			Debris:AddItem(l, dur)
		end
		if model == player.Character then flashNote("ON FIRE! anyone close gets burned") end
	elseif kind == "spicyEnd" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			for _, n in ipairs({ "SOPSpicyFire", "SOPSpicyLight" }) do local o = r:FindFirstChild(n) if o then o:Destroy() end end
			burst(r.Position, Color3.fromRGB(120, 110, 100), 10, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
	elseif kind == "burn" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 0.8) burst(pos, Color3.fromRGB(255, 130, 40), 14, 14, 0.45) end
		if model == player.Character then flashNote("OUCH! burned") end
	elseif kind == "scoop" then -- v131 Ice Cream: the scoop tower on their head
		local model, n, dur = a[1], a[2] or 0, a[3] or 8
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local old = model:FindFirstChild("SOPScoopStack") if old then old:Destroy() end
			if n > 0 and n < 3 then
				local st = Instance.new("Model") st.Name = "SOPScoopStack"
				local cols = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(170, 240, 200) }
				for i = 1, n do
					local b = Instance.new("Part")
					b.Shape = Enum.PartType.Ball b.Size = Vector3.new(1.3, 1.3, 1.3) b.Color = cols[i] b.Material = Enum.Material.SmoothPlastic
					b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true
					b.CFrame = hd.CFrame * CFrame.new(0, hd.Size.Y / 2 + 0.45 + (i - 1) * 0.95, 0)
					local w = Instance.new("WeldConstraint") w.Part0 = b w.Part1 = hd w.Parent = b
					b.Parent = st
				end
				st.Parent = model
				Debris:AddItem(st, dur)
				sound("Splat", hd, 0.9 + n * 0.15)
			elseif n >= 3 then
				sound("Splat", hd, 0.7) burst(hd.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 190, 215), 24, 16, 0.5)
			end
		end
		if model == player.Character then
			if n == 1 then flashNote("a scoop on your head: slower") elseif n == 2 then flashNote("2 scoops: slower and no jumping!") elseif n >= 3 then flashNote("TOO MUCH ICE CREAM! you fell over") end
		end
	elseif kind == "bong" then -- v131 Gong
		local pos, R, model = a[1], a[2] or 15, a[3]
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.2)
			ringFx(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 210, 90), 1, R * 2, 0.6)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 230, 150), 1, R * 2, 0.8)
			local disc = model and model:FindFirstChild("Gong_Disc", true)
			if disc then
				local cf0 = disc.CFrame
				task.spawn(function()
					for i = 1, 8 do
						if not disc.Parent then break end
						disc.CFrame = cf0 * CFrame.Angles(math.rad(math.sin(i * 1.6) * 7 * (1 - i / 9)), 0, 0)
						task.wait(0.04)
					end
					if disc.Parent then disc.CFrame = cf0 end
				end)
			end
		end
	elseif kind == "silenced" then
		local model, dur = a[1], a[2] or 2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(70, 70) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 100
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "..." tl.TextColor3 = Color3.fromRGB(255, 220, 120) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SILENCED! no items for a moment") itemLockUntil = os.clock() + dur itemLockWhy = "Silenced!" end
	elseif kind == "sunbeam" then -- v131 Magnifying Glass: a hot beam from the lens to them
		local char, model, dur = a[1], a[2], a[3] or 1.3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local tool = char and char:FindFirstChildOfClass("Tool")
		local lens = tool and tool:FindFirstChild("MagnifyingGlass_Lens", true)
		local from = lens or (char and char:FindFirstChild("Head"))
		if r and from then
			local a0 = Instance.new("Attachment") a0.Name = "SOPSunA" a0.Parent = from
			local a1 = Instance.new("Attachment") a1.Name = "SOPSunB" a1.Parent = r
			local b = Instance.new("Beam")
			b.Name = "SOPSunBeam" b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 1
			b.Width0 = 0.5 b.Width1 = 0.12 b.LightEmission = 1 b.LightInfluence = 0
			b.Color = ColorSequence.new(Color3.fromRGB(255, 250, 210), Color3.fromRGB(255, 200, 80))
			b.Transparency = NumberSequence.new(0.35)
			b.Parent = a0
			local smoke = Instance.new("Smoke") smoke.Name = "SOPSunSmoke" smoke.Size = 1.2 smoke.RiseVelocity = 4 smoke.Opacity = 0.25 smoke.Parent = r
			Debris:AddItem(a0, dur + 0.05) Debris:AddItem(a1, dur + 0.05) Debris:AddItem(smoke, dur + 0.3)
			sound("Zap", r, 0.6)
		end
		if model == player.Character then flashNote("SUNBEAM! break line of sight!") end
	elseif kind == "sunbeamOff" then
		local char, model = a[1], a[2]
		for _, inst in ipairs({ model and model:FindFirstChild("HumanoidRootPart") }) do
			for _, n in ipairs({ "SOPSunB", "SOPSunSmoke" }) do local o = inst:FindFirstChild(n) if o then o:Destroy() end end
		end
		if char then for _, d in ipairs(char:GetDescendants()) do if d.Name == "SOPSunA" then d:Destroy() end end end
	elseif kind == "sunPop" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(255, 240, 160), 26, 24, 0.5) burst(pos, Color3.fromRGB(110, 100, 90), 10, 8, 0.7, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "shell" then -- v131 Spiked Shell: off it goes
		local char, m = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 1) end
		local main = m and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart"))
		if main then
			local at = Instance.new("Attachment") at.Parent = main
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120))
			pe.Rate = 40 pe.Lifetime = NumberRange.new(0.2, 0.4) pe.Speed = NumberRange.new(4, 8) pe.SpreadAngle = Vector2.new(180, 20)
			pe.LightEmission = 1 pe.Size = NumberSequence.new(0.25, 0) pe.Parent = at
		end
	elseif kind == "shroom" then -- v141 Bounce Shroom: BOING
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.2) burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 200, 200), 14, 10, 0.4) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					if not m.Parent then break end
					local k = math.sin(i / 8 * math.pi)
					m:PivotTo(cf0 * CFrame.new(0, -k * 0.35, 0))
					task.wait(0.025)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("BOING! incoming...") end
	elseif kind == "stomp" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 220, 200), 1, 10, 0.35) end
		if model == player.Character then flashNote("STOMPED!") shake(0.7, 0.2) end
	elseif kind == "boba" then -- v139 Bubble Tea: sugar rush
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(200, 160, 120), 14, 6, 0.4) end
		if char == player.Character then flashNote("SUGAR RUSH! auto boba for 8 s") end
	elseif kind == "spray" then -- v139 Spray Can: a red pepper mist cone
		local char, pos, look, R = a[1], a[2], a[3], a[4] or 13
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", pos, 1.3)
			for i = 1, 5 do
				burst(pos + Vector3.new(0, 1.2, 0) + look * (i * R / 5.5), Color3.fromRGB(255, 120 - i * 10, 90), 8, 3 + i, 0.6 + i * 0.12, "rbxasset://textures/particles/smoke_main.dds")
			end
		end
	elseif kind == "sprayed" then
		local model = a[1]
		if model == player.Character then flashNote("PEPPER SPRAY! ah... ah...") end
	elseif kind == "sneeze" then
		local model, k = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			sound("Pow", hd, 0.6)
			burst(hd.Position + hd.CFrame.LookVector * 0.8, Color3.fromRGB(230, 240, 255), 10, 10, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "ACHOO!" tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, 0.5)
		end
		if model == player.Character then shake(0.5, 0.12) end
	elseif kind == "wave" then -- v139 Trumpet: a ring of sound rolling out
		local char, center, R, T = a[1], a[2], a[3] or 30, a[4] or 1.5
		if typeof(center) == "Vector3" then
			sound("Drum", center, 1.3)
			local ring = Instance.new("Part")
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Neon ring.Color = Color3.fromRGB(255, 220, 90) ring.Transparency = 0.35
			ring.Size = Vector3.new(0.3, 1, 1)
			ring.CFrame = CFrame.new(center - Vector3.new(0, 2.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
			ring.Parent = PFX.folder()
			TweenService:Create(ring, TweenInfo.new(T, Enum.EasingStyle.Linear), { Size = Vector3.new(0.3, R * 2, R * 2), Transparency = 0.85 }):Play()
			Debris:AddItem(ring, T + 0.05)
			ringFx(center - Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 235, 140), 1, R * 2, T)
		end
	elseif kind == "waveDodge" then
		local model = a[1]
		if model == player.Character then flashNote("jumped the wave!") end
	elseif kind == "mineSet" then -- v139 Bomb Bag: a land mine, blinking
		local spot, m = a[1], a[2]
		local spark = m and m:FindFirstChild("BombBag_Spark")
		if spark then
			task.spawn(function()
				while spark.Parent do
					spark.Transparency = (spark.Transparency < 0.5) and 0.8 or 0
					task.wait(0.4)
				end
			end)
		end
	elseif kind == "mineBoom" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 150, 60), 24, 20, 0.5) end
	elseif kind == "flip" then -- v139 Pinball Flipper: FLICK
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.3) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 240, 120), 12, 14, 0.25) end
		local paddle = m and m:FindFirstChild("PinballFlipper_Paddle")
		if m and m.Parent then
			local parts = {}
			for _, n in ipairs({ "PinballFlipper_Paddle", "PinballFlipper_Rubber" }) do local q = m:FindFirstChild(n) if q then parts[q] = q.CFrame end end
			local pivot = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					local ang = math.rad(70) * math.sin(math.min(1, i / 4) * math.pi / 2) * (i <= 4 and 1 or (8 - i) / 4)
					for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = pivot * CFrame.Angles(0, ang, 0) * pivot:ToObjectSpace(cf0) end end
					task.wait(0.025)
				end
				for q, cf0 in pairs(parts) do if q.Parent then q.CFrame = cf0 end end
			end)
		end
		if model == player.Character then flashNote("FLIPPED!") end
	elseif kind == "bellRing" then -- v142 Karma Bell: DING, a golden ring; a ghost bell over the target
		local char, pos, foe, karma = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.2)
			ringFx(pos, Color3.fromRGB(255, 215, 90), 1, 16, 0.5)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 230, 120), 14, 10, 0.3)
		end
		local fr = foe and foe:FindFirstChild("HumanoidRootPart")
		if fr then
			local assets = ItemSystem and ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("Bell")
			local bell = tpl and tpl:Clone()
			if bell and bell:IsA("Model") then
				for _, q in ipairs(bell:GetDescendants()) do
					if q:IsA("BasePart") then
						q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false
						q.Transparency = math.max(q.Transparency, 0.35)
						if karma then q.Material = Enum.Material.Neon end
					end
				end
				pcall(function() bell:ScaleTo(4.5) end)
				local h, off = 3.5, Vector3.zero
				pcall(function() local bc, sz = bell:GetBoundingBox() h = sz.Y off = bell:GetPivot().Position - bc.Position end)
				-- the bell's mouth comes down over them (its bottom ends up at their hips)
				local land = fr.Position + Vector3.new(0, -1.4 + h / 2, 0) + off
				local top = land + Vector3.new(0, 14, 0)
				bell:PivotTo(CFrame.new(top))
				bell.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while bell.Parent and os.clock() - t0 < 0.4 do
						local k = (os.clock() - t0) / 0.4
						bell:PivotTo(CFrame.new(top:Lerp(land, k * k)))
						RunService.Heartbeat:Wait()
					end
					if bell.Parent then
						bell:PivotTo(CFrame.new(land))
						for i = 1, 8 do
							if not bell.Parent then break end
							bell:PivotTo(CFrame.new(land) * CFrame.Angles(0, 0, math.sin(i * 1.4) * 0.25 * (1 - i / 8)))
							task.wait(0.04)
						end
					end
				end)
				Debris:AddItem(bell, 0.85)
			end
			local hd = foe:FindFirstChild("Head")
			if hd and karma then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "KARMA!" tl.TextColor3 = Color3.fromRGB(255, 210, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				bb.Parent = hd
				Debris:AddItem(bb, 1.2)
			end
		end
		if char == player.Character then flashNote(karma and "DING! KARMA!" or (foe and "DING!" or "ding... nobody to ring for")) end
		if foe == player.Character then flashNote(karma and "KARMA! the bell tolls for you" or "the bell tolls for you!") end
	elseif kind == "karmaHit" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.4)
			ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 210, 90), 1, 12, 0.35)
			burst(pos, Color3.fromRGB(255, 220, 110), 20, 18, 0.35)
		end
		if model == player.Character then shake(0.8, 0.25) end
	elseif kind == "cheeseLink" then -- v142 Pizza Slice: a gooey cheese string between two people
		local m1, m2, dur = a[1], a[2], a[3] or 0.8
		local r1 = m1 and m1:FindFirstChild("HumanoidRootPart")
		local r2 = m2 and m2:FindFirstChild("HumanoidRootPart")
		if r1 and r2 then
			sound("Splat", r1, 1)
			local a0 = Instance.new("Attachment") a0.Parent = r1
			local a1 = Instance.new("Attachment") a1.Parent = r2
			local bm = Instance.new("Beam")
			bm.Attachment0 = a0 bm.Attachment1 = a1
			bm.Width0 = 0.6 bm.Width1 = 0.6 bm.CurveSize0 = -2 bm.CurveSize1 = 2 bm.Segments = 14
			bm.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90)) bm.LightEmission = 0.2 bm.FaceCamera = true
			bm.Transparency = NumberSequence.new(0.05)
			bm.Parent = r1
			Debris:AddItem(bm, dur + 0.15) Debris:AddItem(a0, dur + 0.15) Debris:AddItem(a1, dur + 0.15)
			burst(r1.Position, Color3.fromRGB(255, 200, 80), 10, 8, 0.35)
			burst(r2.Position, Color3.fromRGB(255, 200, 80), 10, 8, 0.35)
		end
		if m1 == player.Character or m2 == player.Character then flashNote("CHEESE PULL!") end
	elseif kind == "cheeseBonk" then
		local mid, m1, m2 = a[1], a[2], a[3]
		if typeof(mid) == "Vector3" then
			sound("Pow", mid, 1.3)
			burst(mid + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 110), 22, 18, 0.4)
			ringFx(mid, Color3.fromRGB(255, 230, 140), 1, 9, 0.3)
		end
		if m1 == player.Character or m2 == player.Character then flashNote("BONK!") shake(0.7, 0.2) end
	elseif kind == "cheeseSplat" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 200, 80), 14, 10, 0.4) end
	elseif kind == "hose" then -- v142 Water Gun: a blue water stream out of the gun for the whole squirt
		local char, dur, R = a[1], a[2] or 3, a[3] or 28
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Splat", r, 0.8)
			local jet = Instance.new("Part")
			jet.Anchored = true jet.CanCollide = false jet.CanQuery = false jet.CanTouch = false jet.CastShadow = false
			jet.Material = Enum.Material.Glass jet.Color = Color3.fromRGB(90, 170, 255) jet.Transparency = 0.35
			jet.Shape = Enum.PartType.Cylinder
			jet.Parent = PFX.folder()
			local core = jet:Clone() core.Material = Enum.Material.Neon core.Color = Color3.fromRGB(200, 235, 255) core.Transparency = 0.5 core.Parent = PFX.folder()
			local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude rp.FilterDescendantsInstances = { char, PFX.folder() }
			task.spawn(function()
				local t0 = os.clock()
				local lastSplash = 0
				while os.clock() - t0 < dur and r.Parent and jet.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local from = r.Position + Vector3.new(0, 0.9, 0) + dir * 1.8 + Vector3.new(-dir.Z, 0, dir.X) * 0.5
					local hit = Workspace:Raycast(from, dir * R + Vector3.new(0, -1.2, 0), rp)
					local to = hit and hit.Position or (from + dir * R + Vector3.new(0, -1.2, 0))
					local len = (to - from).Magnitude
					local wob = 1 + math.sin(os.clock() * 30) * 0.12
					local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.rad(90), 0)
					jet.Size = Vector3.new(len, 0.55 * wob, 0.55 * wob) jet.CFrame = cf
					core.Size = Vector3.new(len, 0.25, 0.25) core.CFrame = cf
					if os.clock() - lastSplash > 0.12 then
						lastSplash = os.clock()
						burst(to, Color3.fromRGB(150, 210, 255), 5, 9, 0.25)
					end
					RunService.Heartbeat:Wait()
				end
				jet:Destroy() core:Destroy()
			end)
		end
		if char == player.Character then flashNote("SQUIRT! keep it on them") end
	elseif kind == "sweep" then -- v142 Feather Duster: a big pink swish of feathers
		local char, pos, look, side = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Flap", pos, 1.2)
			local right = Vector3.new(-look.Z, 0, look.X)
			for i = -3, 3 do
				local ang = i / 3
				local p2 = pos + Vector3.new(0, 0.6, 0) + look * (4 * math.cos(ang)) + right * (4.5 * math.sin(ang))
				burst(p2, Color3.fromRGB(255, 150 + i * 12, 210), 4, 5 + math.abs(i), 0.35)
			end
		end
	elseif kind == "mimicSet" then -- v142 Treasure Chest: lid slightly open, breathing, gold sparkles
		local m = a[1]
		if m and m.Parent then
			local s = 2.2 pcall(function() s = m:GetScale() end)
			local lids = {}
			for _, n in ipairs({ "TreasureChest_Lid", "TreasureChest_LidTrim" }) do local q = m:FindFirstChild(n) if q then lids[q] = q.CFrame end end
			local hinge = m:GetPivot() * CFrame.new(0, 0.27 * s, 0.40 * s)
			m:SetAttribute("SOPLidOpen", 1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent do
					local open = m:GetAttribute("SOPLidOpen") or 1
					local ang = open > 0 and math.rad(18 + math.sin((os.clock() - t0) * 3) * 8) or 0
					for q, cf0 in pairs(lids) do if q.Parent then q.CFrame = hinge * CFrame.Angles(ang, 0, 0) * hinge:ToObjectSpace(cf0) end end
					if open > 0 and math.random() < 0.12 then
						burst(m:GetPivot().Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(255, 220, 80), 2, 3, 0.25)
					end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "chomp" then
		local pos, model, m, hold = a[1], a[2], a[3], a[4] or 1.4
		if typeof(pos) == "Vector3" then sound("TrapSnap", pos, 1.3) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 210, 80), 18, 14, 0.35) end
		if m and m.Parent then
			m:SetAttribute("SOPLidOpen", 0)
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < hold do
					m:PivotTo(cf0 * CFrame.Angles(0, math.sin((os.clock() - t0) * 40) * 0.08, math.sin((os.clock() - t0) * 33) * 0.06))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("CHOMP! it's a MIMIC!") shake(0.6, 0.3) end
	elseif kind == "spit" then
		local pos, model, m = a[1], a[2], a[3]
		if m and m.Parent then m:SetAttribute("SOPLidOpen", 1) end
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 90), 24, 20, 0.35) end
		if model == player.Character then flashNote("PTOO!") end
	elseif kind == "frostOn" then -- v143 Snowman: an icy ring on the ground + drifting snow for its life
		local m, pos, R, life = a[1], a[2], a[3] or 12, a[4] or 10
		if typeof(pos) == "Vector3" then
			local disc = Instance.new("Part")
			disc.Anchored = true disc.CanCollide = false disc.CanQuery = false disc.CanTouch = false disc.CastShadow = false
			disc.Shape = Enum.PartType.Cylinder disc.Material = Enum.Material.Ice disc.Color = Color3.fromRGB(190, 230, 255) disc.Transparency = 0.55
			disc.Size = Vector3.new(0.12, 1, 1)
			disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
			disc.Parent = PFX.folder()
			TweenService:Create(disc, TweenInfo.new(0.5), { Size = Vector3.new(0.12, R * 2, R * 2) }):Play()
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, 0, 0) att.Parent = disc
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
			pe.Size = NumberSequence.new(0.35, 0.1) pe.Lifetime = NumberRange.new(1.2, 2) pe.Rate = 40
			pe.Speed = NumberRange.new(1, 3) pe.SpreadAngle = Vector2.new(180, 180) pe.Shape = Enum.ParticleEmitterShape.Cylinder
			pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume pe.Parent = disc
			task.delay(life - 0.5, function() if disc.Parent then pe.Enabled = false TweenService:Create(disc, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end)
			Debris:AddItem(disc, life + 0.2)
			sound("Wind", pos, 0.7)
		end
	elseif kind == "frosty" then
		local model = a[1]
		local hd = model and model:FindFirstChild("Head")
		if hd then burst(hd.Position, Color3.fromRGB(200, 235, 255), 8, 4, 0.3) end
		if model == player.Character then flashNote("brrr... get away from the snowman!") end
	elseif kind == "frostFreeze" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 240, 255), 22, 12, 0.45) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(190, 230, 255), 1, 8, 0.35) end
		if model == player.Character then flashNote("FROZEN SOLID!") end
	elseif kind == "frisbeeBack" then -- v143 Frisbee: zips back to the thrower
		local pos, shooter = a[1], a[2]
		local sr = shooter and shooter:FindFirstChild("HumanoidRootPart")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Frisbee")
		if typeof(pos) == "Vector3" and sr and tpl then
			local d = tpl:Clone()
			for _, q in ipairs(d:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
			if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
			pcall(function() d:ScaleTo(1.6) end)
			d.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while d.Parent and sr.Parent and os.clock() - t0 < 0.45 do
					local k = (os.clock() - t0) / 0.45
					local p2 = pos:Lerp(sr.Position + Vector3.new(0, 1, 0), k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)
					d:PivotTo(CFrame.new(p2) * CFrame.Angles(0, os.clock() * 25, 0))
					RunService.Heartbeat:Wait()
				end
				d:Destroy()
			end)
		end
	elseif kind == "frisbeeCaught" then
		local shooter = a[1]
		local sr = shooter and shooter:FindFirstChild("HumanoidRootPart")
		if sr then sound("Pickup", sr, 1) burst(sr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 70), 10, 6, 0.3) end
		if shooter == player.Character then flashNote("CAUGHT IT! throw kept") end
	elseif kind == "slimed" then -- v143 Slime: a green blob rides their head
		local model, dur = a[1], a[2] or 4
		local hd = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("SlimeBlob")
		if hd then
			sound("Splat", hd, 1.1)
			burst(hd.Position, Color3.fromRGB(130, 240, 100), 14, 8, 0.4)
			local blob = tpl and tpl:Clone()
			if blob then
				local parts = {}
				for _, q in ipairs(blob:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if blob:IsA("BasePart") then table.insert(parts, blob) end
				pcall(function() blob:ScaleTo(1.7) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local main = parts[1]
				blob:PivotTo(hd.CFrame * CFrame.new(0, hd.Size.Y * 0.5 + 0.2, 0))
				for _, q in ipairs(parts) do
					local w = Instance.new("WeldConstraint") w.Part0 = hd w.Part1 = q w.Parent = q
				end
				blob.Name = "SOPSlimeHat"
				blob.Parent = model
				Debris:AddItem(blob, dur)
			end
		end
		if model == player.Character then flashNote("SLIMED! you can't stop hopping!") end
	elseif kind == "slimeHop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 0.9) burst(r.Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(130, 240, 100), 6, 5, 0.3) end
	elseif kind == "unslimed" then
		local model = a[1]
		local h = model and model:FindFirstChild("SOPSlimeHat")
		if h then h:Destroy() end
	elseif kind == "rainOn" then -- v143 Rain Cloud: drops fall from its belly the whole time
		local m, life = a[1], a[2] or 8
		local cloud = m and (m:FindFirstChild("RainCloud_Cloud") or m:FindFirstChildWhichIsA("BasePart", true))
		local drops = m and m:FindFirstChild("RainCloud_Drops")
		if drops then drops.Transparency = 1 end
		if cloud then
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, -cloud.Size.Y * 0.4, 0) att.Parent = cloud
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(110, 170, 255))
			pe.Size = NumberSequence.new(0.22) pe.Lifetime = NumberRange.new(0.6, 0.8) pe.Rate = 90
			pe.Speed = NumberRange.new(14, 18) pe.EmissionDirection = Enum.NormalId.Bottom pe.SpreadAngle = Vector2.new(12, 12)
			pe.Shape = Enum.ParticleEmitterShape.Box pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			pe.Acceleration = Vector3.new(0, -20, 0) pe.Parent = att
			Debris:AddItem(att, life)
			sound("Wind", cloud, 0.5)
		end
	elseif kind == "rained" then
		local model = a[1]
		if model == player.Character then flashNote("rain cloud! you can't jump, run!") end
	elseif kind == "rainZap" then
		local pos, R = a[1], a[2] or 3.6
		if typeof(pos) == "Vector3" then
			sound("Thunder", pos, 1.3)
			local bolt = Instance.new("Part")
			bolt.Anchored = true bolt.CanCollide = false bolt.CanQuery = false bolt.CanTouch = false bolt.CastShadow = false
			bolt.Material = Enum.Material.Neon bolt.Color = Color3.fromRGB(255, 250, 170)
			bolt.Size = Vector3.new(0.6, 12, 0.6)
			bolt.CFrame = CFrame.new(pos - Vector3.new(0, 6, 0))
			bolt.Parent = PFX.folder()
			TweenService:Create(bolt, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(1.4, 12, 1.4) }):Play()
			Debris:AddItem(bolt, 0.35)
			burst(pos - Vector3.new(0, 11, 0), Color3.fromRGB(255, 250, 170), 20, 18, 0.35)
			ringFx(pos - Vector3.new(0, 11.5, 0), Color3.fromRGB(255, 245, 160), 1, R * 3, 0.3)
		end
	elseif kind == "frosting" then -- v143 Cupcake: sticky pink frosting glow
		local char, dur = a[1], a[2] or 5
		local hl = Instance.new("Highlight")
		hl.Name = "SOPFrostingGlow" hl.FillColor = Color3.fromRGB(255, 150, 210) hl.FillTransparency = 0.6
		hl.OutlineColor = Color3.fromRGB(255, 255, 255) hl.OutlineTransparency = 0.2
		if char then hl.Parent = char Debris:AddItem(hl, dur) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position, Color3.fromRGB(255, 160, 210), 16, 8, 0.35) end
		if char == player.Character then flashNote("STICKY FROSTING! bump into them") end
	elseif kind == "unfrosting" then
		local char = a[1]
		local hl = char and char:FindFirstChild("SOPFrostingGlow")
		if hl then hl:Destroy() end
	elseif kind == "stuck" then
		local model, char = a[1], a[2]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Splat", r, 1) burst(r.Position, Color3.fromRGB(255, 170, 220), 12, 6, 0.35) end
		if model == player.Character then flashNote("STUCK in frosting!") end
	elseif kind == "dryer" then -- v144 Hair Dryer: a wavy warm-air stream
		local char, dur, R = a[1], a[2] or 2.5, a[3] or 18
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 1)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local from = r.Position + Vector3.new(0, 0.9, 0) + dir * 1.8
					for i = 1, 3 do
						local k = math.random()
						local p2 = from + dir * (k * R) + Vector3.new((math.random() - 0.5) * k * 2, (math.random() - 0.3) * k * 2, (math.random() - 0.5) * k * 2)
						burst(p2, Color3.fromRGB(255, 200 + math.random(0, 40), 220), 1, 3, 0.35 + k * 0.5, "rbxasset://textures/particles/smoke_main.dds")
					end
					task.wait(0.06)
				end
			end)
		end
		if char == player.Character then flashNote("WHOOSH! lift them up, float them away") end
	elseif kind == "dried" then
		local model = a[1]
		if model == player.Character then flashNote("blown off your feet!") end
	elseif kind == "chained" then -- v144 Kettlebell: a ball and chain dragging behind them
		local model, dur = a[1], a[2] or 5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("KettleBell")
		if r then
			sound("Pan", r, 0.8)
			local ball = tpl and tpl:Clone()
			if ball then
				for _, q in ipairs(ball:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pcall(function() ball:ScaleTo(1.6) end)
				ball.Name = "SOPBallChain"
				ball.Parent = PFX.folder()
				local link = Instance.new("Part")
				link.Anchored = true link.CanCollide = false link.CanQuery = false link.CanTouch = false link.CastShadow = false
				link.Material = Enum.Material.Metal link.Color = Color3.fromRGB(110, 110, 120) link.Size = Vector3.new(0.15, 0.15, 1)
				link.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					local bp = r.Position - r.CFrame.LookVector * 2.5 - Vector3.new(0, 2.4, 0)
					while os.clock() - t0 < dur and r.Parent and ball.Parent and model:GetAttribute("SOPChainUntil") do
						local foot = r.Position - Vector3.new(0, 2.6, 0)
						local want = foot + (bp - foot).Unit * 2.4
						if (bp - foot).Magnitude > 2.4 then bp = want end
						bp = Vector3.new(bp.X, foot.Y + 0.2, bp.Z)
						ball:PivotTo(CFrame.new(bp + Vector3.new(0, 1.1, 0)))
						local mid = (foot + bp) / 2
						link.Size = Vector3.new(0.15, 0.15, math.max(0.2, (bp - foot).Magnitude))
						link.CFrame = CFrame.lookAt(mid, bp)
						RunService.Heartbeat:Wait()
					end
					ball:Destroy() link:Destroy()
				end)
			end
		end
		if model == player.Character then flashNote("BALL AND CHAIN! too heavy to jump or fly") end
	elseif kind == "unchained" then
		local model = a[1]
		if model == player.Character then flashNote("free!") end
	elseif kind == "skate" then -- v144 Roller Skates: sparks at your heels while skating
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local att = Instance.new("Attachment") att.Position = Vector3.new(0, -2.8, 0.4) att.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90))
			pe.Size = NumberSequence.new(0.25, 0) pe.Lifetime = NumberRange.new(0.25, 0.4) pe.Rate = 30
			pe.Speed = NumberRange.new(4, 7) pe.SpreadAngle = Vector2.new(35, 35) pe.EmissionDirection = Enum.NormalId.Back pe.Parent = att
			local tr0 = Instance.new("Attachment") tr0.Position = Vector3.new(-0.6, -2.6, 0.5) tr0.Parent = r
			local tr1 = Instance.new("Attachment") tr1.Position = Vector3.new(0.6, -2.6, 0.5) tr1.Parent = r
			local tr = Instance.new("Trail") tr.Attachment0 = tr0 tr.Attachment1 = tr1 tr.Lifetime = 0.35
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 90, 100)) tr.Transparency = NumberSequence.new(0.4, 1) tr.Parent = r
			for _, x in ipairs({ att, tr0, tr1, tr }) do Debris:AddItem(x, dur) end
			-- the skates themselves, on both feet
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("RollerSkate")
			if tpl then
				for _, fn in ipairs({ { "RightFoot", "Right Leg" }, { "LeftFoot", "Left Leg" } }) do
					local foot = char:FindFirstChild(fn[1]) or char:FindFirstChild(fn[2])
					if foot then
						local sk = tpl:Clone()
						local parts = {}
						for _, q in ipairs(sk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
						if sk:IsA("BasePart") then table.insert(parts, sk) end
						pcall(function() sk:ScaleTo(1.5) end)
						for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
						local fr = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
						local bottom = foot.Position - Vector3.new(0, foot.Size.Y / 2 + 0.02, 0)
						sk:PivotTo(CFrame.lookAt(bottom, bottom + (fr.Magnitude > 0.1 and fr.Unit or Vector3.new(0, 0, -1))))
						for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = foot w.Part1 = q w.Parent = q end
						sk.Name = "SOPSkate"
						sk.Parent = char
						Debris:AddItem(sk, dur)
					end
				end
			end
		end
		if char == player.Character then flashNote("ROLLER SKATES! ram into them") end
	elseif kind == "unskate" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSkate" then c:Destroy() end end end
	elseif kind == "ram" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) burst(pos, Color3.fromRGB(255, 120, 120), 14, 14, 0.35) end
		if model == player.Character then flashNote("RAMMED!") shake(0.6, 0.2) end
	elseif kind == "spiked" then -- v144 Fly Swatter: spiked down like a fly
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.4)
			burst(pos, Color3.fromRGB(150, 255, 120), 16, 14, 0.35)
			ringFx(pos, Color3.fromRGB(180, 255, 150), 0.5, 6, 0.25)
		end
		if model == player.Character then flashNote("SWATTED!") shake(0.8, 0.25) end
	elseif kind == "squashed" then
		local model, dur = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			sound("Pan", hd, 1)
			burst(hd.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 240, 120), 10, 6, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "SPLAT!" tl.TextColor3 = Color3.fromRGB(140, 255, 120) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SQUASHED!") end
	elseif kind == "cake" then -- v144 Birthday Cake: candle flames circling you
		local char, dur, N, R, spin = a[1], a[2] or 7, a[3] or 5, a[4] or 4.2, a[5] or 3.2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Fire", r, 1)
			local flames = {}
			for k = 1, N do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Shape = Enum.PartType.Ball f.Material = Enum.Material.Neon f.Color = Color3.fromRGB(255, 190, 60) f.Size = Vector3.new(1.1, 1.1, 1.1)
				local pe = Instance.new("ParticleEmitter")
				pe.Texture = "rbxasset://textures/particles/fire_main.dds" pe.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 40))
				pe.Size = NumberSequence.new(0.9, 0.1) pe.Lifetime = NumberRange.new(0.3, 0.5) pe.Rate = 25 pe.Speed = NumberRange.new(1, 2)
				pe.LightEmission = 0.8 pe.Parent = f
				local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 180, 90) pl.Range = 6 pl.Brightness = 1.5 pl.Parent = f
				f.Parent = PFX.folder()
				flames[k] = f
			end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent and char:GetAttribute("SOPCakeUntil") do
					local a0 = (os.clock() - t0) * spin
					for k, f in ipairs(flames) do
						local ang = a0 + (k - 1) * (2 * math.pi / N)
						f.CFrame = CFrame.new(r.Position + Vector3.new(math.cos(ang) * R, -0.3 + math.sin(os.clock() * 6 + k) * 0.25, math.sin(ang) * R))
					end
					RunService.Heartbeat:Wait()
				end
				for _, f in ipairs(flames) do
					burst(f.Position, Color3.fromRGB(200, 200, 200), 4, 3, 0.4, "rbxasset://textures/particles/smoke_main.dds")
					f:Destroy()
				end
			end)
		end
		if char == player.Character then flashNote("MAKE A WISH! candles circle you") end
	elseif kind == "uncake" then
		-- (the flames puff out on their own when the attribute clears)
	elseif kind == "sunOn" then -- v145 Sunflower: a sunny ring; the flower's head turns to follow its owner
		local m, owner, pos, R, life = a[1], a[2], a[3], a[4] or 9, a[5] or 15
		if typeof(pos) == "Vector3" then
			local disc = Instance.new("Part")
			disc.Anchored = true disc.CanCollide = false disc.CanQuery = false disc.CanTouch = false disc.CastShadow = false
			disc.Shape = Enum.PartType.Cylinder disc.Material = Enum.Material.Neon disc.Color = Color3.fromRGB(255, 220, 90) disc.Transparency = 0.8
			disc.Size = Vector3.new(0.1, R * 2, R * 2)
			disc.CFrame = CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
			disc.Parent = PFX.folder()
			Debris:AddItem(disc, life)
		end
		if m and m.Parent then
			local s = 2.4 pcall(function() s = m:GetScale() end)
			local head = {}
			for _, n in ipairs({ "Sunflower_Seeds", "Sunflower_Back", "Sunflower_Petals", "Sunflower_Eyes", "Sunflower_Smile", "Sunflower_Cheeks" }) do
				local q = m:FindFirstChild(n) if q then head[q] = q.CFrame end
			end
			local pivot = m:GetPivot()
			local hc = pivot * CFrame.new(0, 1.06 * s, 0)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local orr = owner and owner:FindFirstChild("HumanoidRootPart")
					local yaw = math.sin((os.clock() - t0) * 1.5) * 0.12
					if orr then
						local lp = hc:PointToObjectSpace(orr.Position)
						yaw = math.atan2(-lp.X, -lp.Z) -- (front is -Z)
					end
					for q, cf0 in pairs(head) do if q.Parent then q.CFrame = hc * CFrame.Angles(0, yaw, 0) * hc:ToObjectSpace(cf0) end end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "sunIn" then
		local char, inside = a[1], a[2]
		local old = char and char:FindFirstChild("SOPSunGlow")
		if old then old:Destroy() end
		if char and inside then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPSunGlow" hl.FillColor = Color3.fromRGB(255, 220, 90) hl.FillTransparency = 0.75
			hl.OutlineColor = Color3.fromRGB(255, 240, 150) hl.OutlineTransparency = 0.3 hl.Parent = char
			Debris:AddItem(hl, 16)
			local r = char:FindFirstChild("HumanoidRootPart")
			if r then burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 225, 100), 10, 4, 0.3) end
		end
		if char == player.Character then flashNote(inside and "SUNSHINE! your hits are stronger" or "out of the sun") end
	elseif kind == "drowsy" then -- v145 Pillow: yawn...
		local model, d = a[1], a[2] or 1.2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			burst(hd.Position, Color3.fromRGB(255, 255, 255), 14, 6, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "*yawn*" tl.TextColor3 = Color3.fromRGB(200, 210, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
		end
		if model == player.Character then flashNote("so... sleepy...") end
	elseif kind == "asleep" then
		local model, d = a[1], a[2] or 2
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Name = "SOPZzz"
			bb.Size = UDim2.fromOffset(110, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "Zzz" tl.TextColor3 = Color3.fromRGB(170, 190, 255) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < d do
					local k = (os.clock() - t0) % 1
					bb.StudsOffsetWorldSpace = Vector3.new(math.sin(k * 6) * 0.3, 2.2 + k * 0.8, 0)
					task.wait(0.05)
				end
			end)
		end
		if model == player.Character then flashNote("ASLEEP! zzz") end
	elseif kind == "awake" then
		local model, rude = a[1], a[2]
		local hd = model and model:FindFirstChild("Head")
		local z = hd and hd:FindFirstChild("SOPZzz")
		if z then z:Destroy() end
		if rude and model == player.Character then flashNote("RUDE AWAKENING!") end
	elseif kind == "alarmOn" then -- v145 Alarm Clock: clinging to their back
		local model, d = a[1], a[2] or 6
		local tor = model and (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso"))
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("AlarmClock")
		if tor and tpl then
			local old = model:FindFirstChild("SOPAlarmClock") if old then old:Destroy() end
			local c = tpl:Clone()
			local parts = {}
			for _, q in ipairs(c:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if c:IsA("BasePart") then table.insert(parts, c) end
			pcall(function() c:ScaleTo(1.8) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			c:PivotTo(tor.CFrame * CFrame.new(0, -0.3, tor.Size.Z * 0.5 + 0.05) * CFrame.Angles(0, math.pi, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = tor w.Part1 = q w.Parent = q end
			c.Name = "SOPAlarmClock"
			c.Parent = model
			Debris:AddItem(c, d)
		end
		if model == player.Character then flashNote("ALARM CLOCK! every item you use sets it off") end
	elseif kind == "alarmRing" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.6)
			ringFx(pos, Color3.fromRGB(255, 90, 90), 0.5, 7, 0.3)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 120, 120), 12, 10, 0.3)
		end
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(130, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "RRRING!" tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, 0.6)
		end
		if model == player.Character then shake(0.6, 0.2) end
	elseif kind == "foresight" then -- v145 Crystal Ball: a purple aura while you see the future
		local char, d = a[1], a[2] or 10
		local hl = Instance.new("Highlight")
		hl.Name = "SOPForesight" hl.FillColor = Color3.fromRGB(170, 90, 255) hl.FillTransparency = 0.8
		hl.OutlineColor = Color3.fromRGB(210, 160, 255) hl.OutlineTransparency = 0.1
		if char then hl.Parent = char Debris:AddItem(hl, d) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Warp", r, 1) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(190, 120, 255), 16, 6, 0.3) end
		if char == player.Character then flashNote("FORESIGHT! the next hit will miss") end
	elseif kind == "foresee" then
		local model, from, to = a[1], a[2], a[3]
		local hl = model and model:FindFirstChild("SOPForesight")
		if hl then hl:Destroy() end
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Warp", to, 1.2)
			burst(from, Color3.fromRGB(190, 120, 255), 18, 8, 0.4)
			burst(to, Color3.fromRGB(220, 170, 255), 12, 5, 0.35)
			local ghost = Instance.new("Part")
			ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false ghost.CastShadow = false
			ghost.Material = Enum.Material.Neon ghost.Color = Color3.fromRGB(180, 110, 255) ghost.Transparency = 0.5
			ghost.Size = Vector3.new(2, 5, 1) ghost.CFrame = CFrame.new(from)
			ghost.Parent = PFX.folder()
			TweenService:Create(ghost, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(2.6, 5.6, 1.3) }):Play()
			Debris:AddItem(ghost, 0.45)
		end
		if model == player.Character then flashNote("DODGED! saw it coming") end
	elseif kind == "topSpin" then -- v145 Spinning Top: it spins, a dust whirl around it
		local m, pos, life, R = a[1], a[2], a[3] or 3.5, a[4] or 10
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life + 0.3 do
					local tt = os.clock() - t0
					m:PivotTo(cf0 * CFrame.Angles(math.sin(tt * 5) * 0.08, tt * 22, math.cos(tt * 5) * 0.08))
					RunService.Heartbeat:Wait()
				end
			end)
		end
		if typeof(pos) == "Vector3" then
			sound("Wind", pos, 1.2)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < life do
					local ang = (os.clock() - t0) * 7
					for k = 0, 2 do
						local a2 = ang + k * 2.1
						burst(pos + Vector3.new(math.cos(a2) * R * 0.5, 0.4, math.sin(a2) * R * 0.5), Color3.fromRGB(230, 220, 200), 1, 2, 0.7, "rbxasset://textures/particles/smoke_main.dds")
					end
					task.wait(0.08)
				end
			end)
		end
	elseif kind == "whirled" then
		local model = a[1]
		if model == player.Character then flashNote("WHIRLPOOL! get out!") end
	elseif kind == "topFling" then
		local pos, R = a[1], a[2] or 10
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.2) ringFx(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(255, 230, 200), 2, R * 2.4, 0.4) end
	elseif kind == "crash" then -- v147 Cymbals: CRASH, a golden shock ring
		local char, pos, R = a[1], a[2], a[3] or 10
		if typeof(pos) == "Vector3" then
			sound("Pan", pos, 1.5) sound("Pan", pos, 1.1)
			ringFx(pos, Color3.fromRGB(255, 220, 90), 1, R * 2, 0.35)
			ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 240, 160), 1, R * 1.6, 0.25)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 230, 120), 18, 16, 0.3)
		end
		if char == player.Character then shake(0.4, 0.15) end
	elseif kind == "rattled" then
		local model, d = a[1], a[2] or 6
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "~rattled~" tl.TextColor3 = Color3.fromRGB(255, 220, 100) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
		end
		if model == player.Character then flashNote("RATTLED! your items recharge slower") shake(0.7, 0.3) end
	elseif kind == "hexed" then -- v147 Magic Wand: purple sparkles, a bolt from the caster
		local model, d, caster = a[1], a[2] or 5, a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local cr = caster and caster:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Warp", r, 1.2)
			burst(r.Position, Color3.fromRGB(190, 110, 255), 18, 8, 0.35)
			if cr then
				local a0 = Instance.new("Attachment") a0.WorldPosition = cr.Position + Vector3.new(0, 1, 0) a0.Parent = Workspace.Terrain
				local a1 = Instance.new("Attachment") a1.Parent = r
				local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.4 bm.Width1 = 0.15
				bm.Color = ColorSequence.new(Color3.fromRGB(200, 130, 255)) bm.LightEmission = 1 bm.FaceCamera = true bm.Parent = r
				Debris:AddItem(bm, 0.25) Debris:AddItem(a0, 0.25) Debris:AddItem(a1, 0.25)
			end
			local hl = Instance.new("Highlight")
			hl.Name = "SOPHexGlow" hl.FillColor = Color3.fromRGB(150, 60, 220) hl.FillTransparency = 0.7
			hl.OutlineColor = Color3.fromRGB(200, 140, 255) hl.OutlineTransparency = 0.2 hl.Parent = model
			Debris:AddItem(hl, d)
		end
		if model == player.Character then flashNote("HEXED! your hits backfire for 5 s") end
	elseif kind == "backfire" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(190, 110, 255), 14, 12, 0.3) end
		if model == player.Character then flashNote("BACKFIRE!") end
	elseif kind == "hypno" then -- v147 Hypno Pop: a rainbow spiral
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 0.9)
			for i = 0, 5 do
				task.delay(i * 0.06, function()
					ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromHSV(i / 6, 0.6, 1), 0.5, 6 + i * 3, 0.4)
				end)
			end
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			local sw = {}
			for _, q in ipairs(tool:GetDescendants()) do if q:IsA("BasePart") and (string.find(q.Name, "Swirl") or string.find(q.Name, "Candy")) then table.insert(sw, q) end end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 1 do
					for _, q in ipairs(sw) do q.LocalTransparencyModifier = 0 end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "hypnotized" then
		local model, d = a[1], a[2] or 3
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(80, 80) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.8, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "@" tl.TextColor3 = Color3.fromRGB(255, 120, 220) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, d)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < d do tl.Rotation = (os.clock() - t0) * 360 task.wait(0.03) end
			end)
		end
		if model == player.Character then flashNote("HYPNOTIZED! you copy their every step") end
	elseif kind == "piggy" then -- v147 Piggy Bank: coins burst, more for a bigger savings
		local model, pos, mul = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("Pickup", pos, 1 + (mul - 1) * 0.3)
			burst(pos, Color3.fromRGB(255, 210, 60), math.floor(6 + mul * 8), 8 + mul * 4, 0.3)
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(110, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 1, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			bb.Adornee = nil
			local pp = Instance.new("Part") pp.Anchored = true pp.CanCollide = false pp.CanQuery = false pp.CanTouch = false pp.Transparency = 1 pp.Size = Vector3.new(0.2, 0.2, 0.2) pp.CFrame = CFrame.new(pos + Vector3.new(0, 2, 0)) pp.Parent = PFX.folder()
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = string.format("x%.1f", mul) tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = pp
			Debris:AddItem(pp, 0.8)
		end
	elseif kind == "knightHop" then -- v147 Chess Knight: an L-shaped hop with a sparkle trail
		local char, from, to, T = a[1], a[2], a[3], a[4] or 0.55
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Boing", r, 1)
			local a0 = Instance.new("Attachment") a0.Position = Vector3.new(0, 0.6, 0) a0.Parent = r
			local a1 = Instance.new("Attachment") a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = r
			local tr = Instance.new("Trail") tr.Attachment0 = a0 tr.Attachment1 = a1 tr.Lifetime = 0.4
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)) tr.Transparency = NumberSequence.new(0.3, 1) tr.Parent = r
			for _, x in ipairs({ a0, a1, tr }) do Debris:AddItem(x, T + 0.4) end
		end
	elseif kind == "knightLand" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(255, 255, 255), 1, 9, 0.3) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(230, 230, 230), 14, 10, 0.4) end
	elseif kind == "hatIn" then -- v148 Top Hat: a big hat at your feet, you vanish into it
		local char, pos, d = a[1], a[2], a[3] or 2.5
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("TopHat")
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1)
			burst(pos, Color3.fromRGB(220, 200, 255), 20, 8, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			local hat = tpl and tpl:Clone()
			if hat then
				for _, q in ipairs(hat:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() hat:ScaleTo(4) end)
				hat:PivotTo(CFrame.new(pos - Vector3.new(0, 2.9, 0)))
				hat.Name = "SOPHatProp"
				hat.Parent = PFX.folder()
				Debris:AddItem(hat, d + 0.4)
			end
		end
		if char then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < d and char.Parent and char:GetAttribute("SOPHatUntil") do
					for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 1 end end
					RunService.Heartbeat:Wait()
				end
				for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 0 end end
			end)
		end
		if char == player.Character then flashNote("hidden in the hat... TA-DA in 2.5 s") end
	elseif kind == "hatOut" then
		local char, pos, pop = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and pop then
			sound("Pow", pos, 1.2)
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(230, 200, 255), 1, 14, 0.35)
			burst(pos, Color3.fromRGB(255, 220, 120), 24, 18, 0.35)
			burst(pos, Color3.fromRGB(220, 160, 255), 16, 12, 0.4)
		end
		if char == player.Character and pop then flashNote("TA-DA!") end
	elseif kind == "tripped" then -- v148 Traffic Cones: tripped on the tape
		local model, pos, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(255, 200, 60), 10, 8, 0.3) end
		local tape = m and m:FindFirstChild("Tape")
		if tape then
			local cf0 = tape.CFrame
			task.spawn(function()
				for i = 1, 10 do if not tape.Parent then break end tape.CFrame = cf0 * CFrame.new(0, 0, math.sin(i * 1.3) * 0.4 * (1 - i / 10)) task.wait(0.03) end
				if tape.Parent then tape.CFrame = cf0 end
			end)
		end
		if model == player.Character then flashNote("TRIPPED on the tape!") end
	elseif kind == "lavaOn" then -- v148 Lava Lamp: an orange glow
		local m, life = a[1], a[2] or 4.5
		local glass = m and m:FindFirstChild("LavaLamp_Glass")
		if glass then
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 120, 40) pl.Range = 14 pl.Brightness = 2.5 pl.Parent = glass
			Debris:AddItem(pl, life + 0.5)
		end
	elseif kind == "lavaBlob" then
		local from, to, T = a[1], a[2], a[3] or 0.65
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local b = Instance.new("Part")
			b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
			b.Shape = Enum.PartType.Ball b.Material = Enum.Material.Neon b.Color = Color3.fromRGB(255, 110, 40) b.Size = Vector3.new(1.2, 1.2, 1.2)
			b.Parent = PFX.folder()
			local mark = Instance.new("Part")
			mark.Anchored = true mark.CanCollide = false mark.CanQuery = false mark.CanTouch = false mark.CastShadow = false
			mark.Shape = Enum.PartType.Cylinder mark.Material = Enum.Material.Neon mark.Color = Color3.fromRGB(255, 80, 30) mark.Transparency = 0.6
			mark.Size = Vector3.new(0.08, 6.4, 6.4) mark.CFrame = CFrame.new(to + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90))
			mark.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				local hgt = 6 + (to - from).Magnitude * 0.25
				while b.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					b.CFrame = CFrame.new(from:Lerp(to, k) + Vector3.new(0, math.sin(k * math.pi) * hgt, 0))
					RunService.Heartbeat:Wait()
				end
				b:Destroy() mark:Destroy()
			end)
		end
	elseif kind == "lavaSplat" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1) burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 120, 40), 18, 14, 0.4) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 140, 60), 1, 7, 0.3) end
	elseif kind == "pinStrike" then -- v148 Bowling Pin: the pin topples over
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.3) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(math.rad(i * 9), 0, 0)) task.wait(0.025) end
			end)
		end
	elseif kind == "toppled" then
		local model, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9 + n * 0.08) burst(pos, Color3.fromRGB(255, 255, 255), 10, 8, 0.3) end
		if n >= 3 then
			local hd = model and model:FindFirstChild("Head")
			if hd then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(130, 46) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "STRIKE!" tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				bb.Parent = hd
				Debris:AddItem(bb, 1)
			end
		end
		if model == player.Character then flashNote("TOPPLED!") end
	elseif kind == "marked" then -- v148 Spyglass: spotted, glowing red for everyone
		local model, d, by = a[1], a[2] or 8, a[3]
		if model then
			local hl = Instance.new("Highlight")
			hl.Name = "SOPMarked" hl.FillColor = Color3.fromRGB(255, 60, 60) hl.FillTransparency = 0.65
			hl.OutlineColor = Color3.fromRGB(255, 200, 80) hl.OutlineTransparency = 0 hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = model
			Debris:AddItem(hl, d)
			local hd = model:FindFirstChild("Head")
			if hd then
				sound("Zap", hd, 1)
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffsetWorldSpace = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 300
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
				tl.Text = "SPOTTED" tl.TextColor3 = Color3.fromRGB(255, 90, 80) tl.TextStrokeTransparency = 0 tl.Parent = bb
				bb.Parent = hd
				Debris:AddItem(bb, d)
			end
		end
		if model == player.Character then flashNote("SPOTTED! hits on you knock 1.4x for 8 s") end
	elseif kind == "vacuum" then -- v148 Vacuum: dust being pulled into the nozzle
		local char, d, R = a[1], a[2] or 2.2, a[3] or 20
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < d and r.Parent do
					local lk = r.CFrame.LookVector
					local dir = Vector3.new(lk.X, 0, lk.Z)
					dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, -1)
					local mouth = r.Position + dir * 1.8 - Vector3.new(0, 1.5, 0)
					for i = 1, 2 do
						local k = math.random() * 0.8 + 0.2
						local side = Vector3.new(-dir.Z, 0, dir.X) * (math.random() - 0.5) * R * 0.8 * k
						local from = mouth + dir * R * k + side + Vector3.new(0, math.random() * 2, 0)
						local dust = Instance.new("Part")
						dust.Anchored = true dust.CanCollide = false dust.CanQuery = false dust.CanTouch = false dust.CastShadow = false
						dust.Material = Enum.Material.SmoothPlastic dust.Color = Color3.fromRGB(200, 195, 185) dust.Transparency = 0.3
						dust.Size = Vector3.new(0.3, 0.3, 0.3) dust.CFrame = CFrame.new(from) dust.Parent = PFX.folder()
						TweenService:Create(dust, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(mouth), Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
						Debris:AddItem(dust, 0.36)
					end
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("VACUUM! hoovering up their traps") end
	elseif kind == "sucked" then
		local pos, char = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 0.8) burst(pos, Color3.fromRGB(210, 205, 195), 10, 6, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "vacSpit" then
		local char, pos, dir, n = a[1], a[2], a[3], a[4] or 0
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("Pow", pos, 1)
			for i = 1, 4 do burst(pos + dir * (i * 3), Color3.fromRGB(190, 180, 170), 4 + n * 2, 10, 0.4) end
		end
		if char == player.Character then flashNote(n > 0 and ("PTOOEY! " .. n .. " pieces of junk") or "PTOOEY!") end
	-- ===== v149 batch S1 (lead #12) =====
	elseif kind == "robotOn" then -- Toy Robot: winds up, eyes blink while it marches
		local m, life = a[1], a[2] or 8
		local body = m and (m:FindFirstChild("ToyRobot_Lights") or m:FindFirstChild("ToyRobot_Body"))
		if body then
			sound("Reel", body.Position, 1.0)
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(120, 220, 255) pl.Range = 8 pl.Brightness = 2 pl.Parent = body
			Debris:AddItem(pl, life + 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while pl.Parent and os.clock() - t0 < life do
					pl.Enabled = not pl.Enabled
					if body.Parent and math.random() < 0.5 then sound("Pan", body.Position, 0.25) end
					task.wait(0.25)
				end
			end)
		end
	elseif kind == "robotOff" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.6) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 120), 14, 10, 0.3) end
	elseif kind == "bulldozed" then -- Toy Robot: caught in front of it
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.8) burst(pos, Color3.fromRGB(180, 200, 220), 10, 8, 0.3) end
		if model == player.Character then flashNote("BULLDOZED by a toy robot! Jump or step aside!") end
	elseif kind == "burrowIn" then -- Shovel: dig down, a dirt mound races to the target
		local char, from, to, T = a[1], a[2], a[3], a[4] or 1
		if typeof(from) == "Vector3" then
			sound("Whoosh", from, 1)
			burst(from - Vector3.new(0, 2.5, 0), Color3.fromRGB(120, 85, 50), 26, 14, 0.5, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < T + 0.3 and char.Parent and char:GetAttribute("SOPBurrowUntil") do
					for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 1 end end
					RunService.Heartbeat:Wait()
				end
				for _, q in ipairs(char:GetDescendants()) do if q:IsA("BasePart") or q:IsA("Decal") then q.LocalTransparencyModifier = 0 end end
			end)
		end
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			local mound = Instance.new("Part")
			mound.Anchored = true mound.CanCollide = false mound.CanQuery = false mound.CanTouch = false mound.CastShadow = false
			mound.Shape = Enum.PartType.Ball mound.Material = Enum.Material.Ground mound.Color = Color3.fromRGB(125, 90, 55)
			mound.Size = Vector3.new(3, 1.6, 3)
			mound.Parent = PFX.folder()
			task.spawn(function()
				local t0, lastPuff = os.clock(), 0
				local a0, b0 = from - Vector3.new(0, 3, 0), to - Vector3.new(0, 3, 0)
				while mound.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					local p = a0:Lerp(b0, k)
					mound.CFrame = CFrame.new(p) * CFrame.Angles(0, k * 12, 0)
					if os.clock() - lastPuff > 0.12 then lastPuff = os.clock() burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(120, 85, 50), 5, 6, 0.35, "rbxasset://textures/particles/smoke_main.dds") end
					RunService.Heartbeat:Wait()
				end
				mound:Destroy()
			end)
		end
		if char == player.Character then flashNote("tunnelling underground...") end
	elseif kind == "burrowOut" then
		local char, pos, erupt = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and erupt then
			sound("Boom", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(140, 100, 60), 1, 12, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(120, 85, 50), 34, 26, 0.7, "rbxasset://textures/particles/smoke_main.dds")
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(90, 160, 70), 12, 18, 0.35)
		end
		if char == player.Character and erupt then flashNote("ERUPT!") end
	elseif kind == "saxRiff" then -- Saxophone: notes fly to the target
		local char, target = a[1], a[2]
		local hr = char and char:FindFirstChild("Head")
		local th = target and (target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart"))
		if hr then sound("Drum", hr.Position, 0.8) end
		if hr and th then
			for n = 1, 4 do
				task.delay(n * 0.07, function()
					local bb = Instance.new("Part")
					bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
					bb.Parent = PFX.folder()
					local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.AlwaysOnTop = true g.Parent = bb g.Adornee = bb
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = (n % 2 == 0) and "♫" or "♪"
					tl.TextColor3 = Color3.fromRGB(255, 210, 60) tl.TextStrokeTransparency = 0.3 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
					local p0 = hr.Position
					local t0 = os.clock()
					while bb.Parent and os.clock() - t0 < 0.4 and th.Parent do
						local k = (os.clock() - t0) / 0.4
						bb.CFrame = CFrame.new(p0:Lerp(th.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 2 + math.sin(k * 20) * 0.3, 0))
						RunService.Heartbeat:Wait()
					end
					bb:Destroy()
				end)
			end
		end
	elseif kind == "earworm" then -- Saxophone: notes bob over their head while it lasts
		local model, d, count = a[1], a[2] or 4, a[3] or 1
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPEarworm" g.Size = UDim2.fromOffset(90, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪ ♫ ♪"
			tl.TextColor3 = Color3.fromRGB(255, 210, 60) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < d do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 6) * 0.6, 2.6 + math.abs(math.sin((os.clock() - t0) * 4)) * 0.5, 0)
					RunService.Heartbeat:Wait()
				end
			end)
			sound("Drum", head.Position, 0.5)
		end
		if model == player.Character then flashNote("EARWORM! It spreads to anyone near you... then BWAMP") end
	elseif kind == "earwormJump" then -- the tune hops to the next person
		local m1, m2 = a[1], a[2]
		local h1, h2 = m1 and m1:FindFirstChild("Head"), m2 and m2:FindFirstChild("Head")
		if h1 and h2 then
			local beam = Instance.new("Part")
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(255, 210, 60) beam.Transparency = 0.3
			local d = (h2.Position - h1.Position)
			beam.Size = Vector3.new(0.15, 0.15, d.Magnitude)
			beam.CFrame = CFrame.lookAt(h1.Position + d / 2, h2.Position)
			beam.Parent = PFX.folder()
			Debris:AddItem(beam, 0.25)
		end
	elseif kind == "earwormDrop" then -- BWAMP
		local model, pos, count = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 210, 60), 1, 6 + count, 0.3)
			burst(pos, Color3.fromRGB(255, 220, 90), 12 + count * 3, 14, 0.35)
		end
		if model == player.Character then flashNote(("BWAMP! (%d caught it)"):format(count)) end
	elseif kind == "glowOn" then -- Glow Stick: a neon wall behind you
		local char, d, life = a[1], a[2] or 6, a[3] or 2.6
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Zap", root.Position, 0.7)
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 80, 210) pl.Range = 12 pl.Brightness = 3 pl.Parent = root
			Debris:AddItem(pl, d)
			task.spawn(function()
				local t0 = os.clock()
				local last = root.Position - Vector3.new(0, 2.6, 0)
				while root.Parent and os.clock() - t0 < d do
					task.wait(0.1)
					local now = root.Position - Vector3.new(0, 2.6, 0)
					local dv = now - last
					if dv.Magnitude > 0.3 and dv.Magnitude < 7 then
						local w = Instance.new("Part")
						w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
						w.Material = Enum.Material.Neon w.Color = Color3.fromRGB(255, 70, 200) w.Transparency = 0.15
						w.Size = Vector3.new(0.25, 1.4, dv.Magnitude + 0.1)
						w.CFrame = CFrame.lookAt(last + dv / 2 + Vector3.new(0, 0.7, 0), now + Vector3.new(0, 0.7, 0))
						w.Parent = PFX.folder()
						TweenService:Create(w, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, 0.5, dv.Magnitude + 0.1) }):Play()
						Debris:AddItem(w, life)
						last = now
					elseif dv.Magnitude >= 7 then
						last = now
					end
				end
			end)
		end
		if char == player.Character then flashNote("light trail ON: cut them off!") end
	elseif kind == "glowZap" then
		local pos, model = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.9) burst(pos, Color3.fromRGB(255, 90, 220), 16, 14, 0.35) end
		if model == player.Character then flashNote("ZAPPED by the light trail!") end
	elseif kind == "beltOn" then -- Hot Dog: chevrons scroll along the mustard
		local m, dir, life, spd = a[1], a[2], a[3] or 10, a[4] or 21
		if m and typeof(dir) == "Vector3" then
			local belts = {}
			for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") and q.Name:sub(1, 4) == "Belt" then table.insert(belts, q) end end
			local arrows = {}
			for _, b in ipairs(belts) do
				local ar = Instance.new("Part")
				ar.Anchored = true ar.CanCollide = false ar.CanQuery = false ar.CanTouch = false ar.CastShadow = false
				ar.Material = Enum.Material.Neon ar.Color = Color3.fromRGB(230, 60, 40) ar.Size = Vector3.new(1.6, 0.06, 0.35)
				ar.Parent = PFX.folder()
				table.insert(arrows, { p = ar, b = b })
			end
			if #belts > 0 then sound("Splat", belts[1].Position, 1) end
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < life and m.Parent do
					local k = ((os.clock() - t0) * spd / 3) % 1
					for _, x in ipairs(arrows) do
						if x.b.Parent then x.p.CFrame = x.b.CFrame * CFrame.new(0, 0.1, 1.5 - k * 3) end
					end
					RunService.Heartbeat:Wait()
				end
				for _, x in ipairs(arrows) do x.p:Destroy() end
			end)
		end
	elseif kind == "belted" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 200, 40), 8, 6, 0.3) end
		if model == player.Character then flashNote("on the mustard conveyor! step off sideways!") end
	-- ===== v150 batch S2 (lead #12) =====
	elseif kind == "bucketOn" then -- Bucket: stuck over their head; the wearer only sees through a peephole
		local model, d = a[1], a[2] or 5
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Bucket")
		if head and tpl then
			local old = model:FindFirstChild("SOPBucketHat") if old then old:Destroy() end
			local bk = tpl:Clone()
			local parts = {}
			for _, q in ipairs(bk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if bk:IsA("BasePart") then table.insert(parts, bk) end
			pcall(function() bk:ScaleTo(3.2) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			bk:PivotTo(head.CFrame * CFrame.new(0, -1.55, 0) * CFrame.Angles(math.pi, 0, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
			bk.Name = "SOPBucketHat"
			bk.Parent = model
			Debris:AddItem(bk, d)
			sound("Pan", head.Position, 1.2)
		end
		if model == player.Character then
			flashNote("BUCKET HEAD! you can't see, and your aim goes wild")
			local pg = player:FindFirstChildOfClass("PlayerGui")
			if pg then
				local old = pg:FindFirstChild("SOPBucketView") if old then old:Destroy() end
				local sg = Instance.new("ScreenGui") sg.Name = "SOPBucketView" sg.IgnoreGuiInset = true sg.ResetOnSpawn = true sg.DisplayOrder = 5
				local function blk(x, y, w, hh)
					local fr = Instance.new("Frame") fr.BorderSizePixel = 0 fr.BackgroundColor3 = Color3.fromRGB(20, 40, 70) fr.BackgroundTransparency = 0.04
					fr.Position = UDim2.fromScale(x, y) fr.Size = UDim2.fromScale(w, hh) fr.Parent = sg
				end
				blk(0, 0, 1, 0.42) blk(0, 0.58, 1, 0.42) blk(0, 0.42, 0.43, 0.16) blk(0.57, 0.42, 0.43, 0.16)
				sg.Parent = pg
				Debris:AddItem(sg, d)
			end
		end
	elseif kind == "bucketWild" then
		local model = a[1]
		local head = model and model:FindFirstChild("Head")
		if head then sound("Pan", head.Position, 0.5) end
	elseif kind == "teddySet" then -- Teddy Bear: hearts while it's on duty
		local m, owner, life = a[1], a[2], a[3] or 15
		local fur = m and m:FindFirstChild("TeddyBear_Fur")
		if fur then
			burst(fur.Position, Color3.fromRGB(255, 120, 160), 10, 6, 0.4)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.StudsOffset = Vector3.new(0, 2.4, 0) g.AlwaysOnTop = false g.MaxDistance = 90
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♥" tl.TextColor3 = Color3.fromRGB(255, 110, 150)
			tl.TextStrokeTransparency = 0.4 tl.TextScaled = true tl.Font = Enum.Font.GothamBold tl.Parent = g
			g.Adornee = fur g.Parent = fur
		end
		if owner == player.Character then flashNote("teddy on duty: the next hit on you lands on IT") end
	elseif kind == "teddySwap" then -- Teddy Bear: poof, swapped
		local model, from, to = a[1], a[2], a[3]
		if typeof(from) == "Vector3" then sound("Warp", from, 1) burst(from, Color3.fromRGB(255, 160, 190), 18, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if typeof(to) == "Vector3" then burst(to + Vector3.new(0, 2, 0), Color3.fromRGB(255, 160, 190), 18, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if model == player.Character then flashNote("SUBSTITUTE! the teddy took the hit") end
	elseif kind == "hypeOn" then -- Foam Finger: GO TEAM
		local char, d = a[1], a[2] or 10
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("PowerUp", head.Position, 1)
			burst(head.Position + Vector3.new(0, 1, 0), Color3.fromRGB(60, 130, 255), 16, 10, 0.35)
			local g = Instance.new("BillboardGui") g.Name = "SOPHypeTag" g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "#1"
			tl.TextColor3 = Color3.fromRGB(90, 160, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
		end
		if char == player.Character then flashNote("GO TEAM! every hit you land pumps up the crowd") end
	elseif kind == "hype" then
		local char, n = a[1], a[2] or 1
		local head = char and char:FindFirstChild("Head")
		local g = head and head:FindFirstChild("SOPHypeTag")
		if g and g:FindFirstChild("T") then g.T.Text = ("#1  x%.1f"):format(1 + 0.2 * n) end
		if head then sound("PowerUp", head.Position, 0.4) burst(head.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 80), 6 + n * 3, 10, 0.3) end
	elseif kind == "accordionClap" then -- Accordion: the bellows clap
		local char, pos, fwd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(fwd) == "Vector3" then
			sound("Squeak", pos, 1.2)
			local right = Vector3.new(-fwd.Z, 0, fwd.X)
			for _, sgn in ipairs({ -1, 1 }) do
				local w = Instance.new("Part")
				w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
				w.Material = Enum.Material.Neon w.Color = Color3.fromRGB(255, 90, 90) w.Transparency = 0.45
				w.Size = Vector3.new(0.3, 4, 6)
				w.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while w.Parent and os.clock() - t0 < 0.22 do
						local k = (os.clock() - t0) / 0.22
						w.CFrame = CFrame.lookAt(pos + right * sgn * (7 - 6 * k), pos + right * sgn * (7 - 6 * k) + fwd)
						w.Transparency = 0.45 + 0.5 * k
						RunService.Heartbeat:Wait()
					end
					w:Destroy()
				end)
			end
		end
	elseif kind == "squeezed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.9) burst(pos, Color3.fromRGB(255, 120, 120), 10, 10, 0.3) end
		if model == player.Character then flashNote("SQUEEZED by an accordion!") end
	elseif kind == "beanstalk" then -- Watering Can: leaves burst as it shoots up
		local char, base, H, life, m = a[1], a[2], a[3] or 14, a[4] or 8, a[5]
		if typeof(base) == "Vector3" then
			sound("Splat", base, 1)
			sound("Whoosh", base, 1)
			burst(base + Vector3.new(0, 0.5, 0), Color3.fromRGB(90, 190, 80), 24, 14, 0.5)
			task.delay(0.6, function() burst(base + Vector3.new(0, H, 0), Color3.fromRGB(110, 210, 90), 26, 12, 0.5) end)
		end
		if char == player.Character then flashNote("BEANSTALK! high ground for 8 s") end
	elseif kind == "beanstalkEnd" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(150, 130, 70), 20, 10, 0.5, "rbxasset://textures/particles/smoke_main.dds") end
	-- ===== v151 batch T1 (lead #12) =====
	elseif kind == "foamOn" then -- Fire Extinguisher: a white foam jet from the nozzle
		local char, d = a[1], a[2] or 2.5
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Wind", root.Position, 1.2)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < d do
					local lk = root.CFrame.LookVector
					burst(root.Position + lk * 2.2 + Vector3.new(0, -0.3, 0), Color3.fromRGB(245, 248, 255), 6, 22, 0.9, "rbxasset://textures/particles/smoke_main.dds")
					task.wait(0.07)
				end
			end)
		end
		if char == player.Character then flashNote("WHOOSH! the kick pushes you backward: turn around to ride it") end
	elseif kind == "foamed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 245, 255), 6, 8, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "chordSmash" then -- Guitar: a crack races along the ground
		local char, from, fwd, L, spd = a[1], a[2], a[3], a[4] or 16, a[5] or 40
		if typeof(from) == "Vector3" and typeof(fwd) == "Vector3" then
			sound("Boom", from, 1)
			ringFx(from + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 140, 60), 1, 8, 0.3)
			task.spawn(function()
				local n = math.floor(L / 2)
				for k = 1, n do
					local p = from + fwd * (k * 2)
					local cr = Instance.new("Part")
					cr.Anchored = true cr.CanCollide = false cr.CanQuery = false cr.CanTouch = false cr.CastShadow = false
					cr.Material = Enum.Material.Neon cr.Color = Color3.fromRGB(255, 120, 40)
					cr.Size = Vector3.new(0.5, 0.12, 2.1)
					cr.CFrame = CFrame.lookAt(p + Vector3.new(0, 0.1, 0), p + Vector3.new(0, 0.1, 0) + fwd) * CFrame.Angles(0, math.rad((k % 2 == 0) and 12 or -12), 0)
					cr.Parent = PFX.folder()
					TweenService:Create(cr, TweenInfo.new(0.8), { Transparency = 1 }):Play()
					Debris:AddItem(cr, 0.85)
					burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(150, 110, 70), 5, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds")
					if k % 3 == 0 then sound("Drum", p, 0.35) end
					task.wait(2 / spd)
				end
			end)
		end
		if char == player.Character then flashNote("POWER CHORD!") end
	elseif kind == "wrenchUse" then
		local char, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Pan", pos, 1) end
		if char == player.Character then flashNote(n > 0 and ("RE-WIRED %d gadget%s: they work for you now"):format(n, n == 1 and "" or "s") or "BONK! (no enemy gadgets nearby to re-wire)") end
	elseif kind == "rewired" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(90, 170, 255), 18, 10, 0.3)
			sound("Zap", pos, 0.6)
			local hl = Instance.new("Highlight") hl.FillTransparency = 0.6 hl.FillColor = Color3.fromRGB(90, 170, 255) hl.OutlineColor = Color3.fromRGB(160, 210, 255)
			if m then hl.Adornee = m hl.Parent = m Debris:AddItem(hl, 0.8) end
		end
	elseif kind == "donutOn" then -- Donut: a ring round their neck
		local model, d = a[1], a[2] or 6
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Donut")
		if head and tpl then
			local old = model:FindFirstChild("SOPDonutRing") if old then old:Destroy() end
			local dn = tpl:Clone()
			local parts = {}
			for _, q in ipairs(dn:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
			if dn:IsA("BasePart") then table.insert(parts, dn) end
			pcall(function() dn:ScaleTo(3.4) end)
			for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
			-- lying flat round the neck: ring centre is 0.25*scale above the origin
			dn:PivotTo(head.CFrame * CFrame.new(0, -0.75, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -0.25 * 3.4, 0))
			for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
			dn.Name = "SOPDonutRing"
			dn.Parent = model
			Debris:AddItem(dn, d)
		end
		if model == player.Character then flashNote("RING TOSS! the next item you use, the donut eats it") end
	elseif kind == "donutEat" then
		local char, id = a[1], a[2]
		local ring = char and char:FindFirstChild("SOPDonutRing")
		local head = char and char:FindFirstChild("Head")
		if head then sound("Splat", head.Position, 1) burst(head.Position, Color3.fromRGB(255, 160, 210), 16, 10, 0.35) end
		if ring then ring:Destroy() end
		if char == player.Character then flashNote("CHOMP! the donut ate that item") end
	elseif kind == "boardRide" then -- Skateboard: the runaway ride
		local model, m, d = a[1], a[2], a[3] or 1.8
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then sound("Whoosh", root.Position, 1.2) end
		if model == player.Character then flashNote("RUNAWAY SKATEBOARD!") end
	elseif kind == "boardOff" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(200, 200, 200), 10, 8, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
	-- ===== v152 batch T2 (lead #12) =====
	elseif kind == "preyOn" then -- Pumpkin: a glowing jack-o'-lantern over their head
		local model, d, hunter = a[1], a[2] or 6, a[3]
		local head = model and model:FindFirstChild("Head")
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pumpkin")
		if head then
			sound("Warp", head.Position, 1)
			burst(head.Position, Color3.fromRGB(255, 150, 40), 18, 10, 0.4)
			if tpl then
				local old = model:FindFirstChild("SOPPumpkinHead") if old then old:Destroy() end
				local pk = tpl:Clone()
				local parts = {}
				for _, q in ipairs(pk:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if pk:IsA("BasePart") then table.insert(parts, pk) end
				pcall(function() pk:ScaleTo(2.6) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				pk:PivotTo(head.CFrame * CFrame.new(0, -0.75, 0))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				pk.Name = "SOPPumpkinHead"
				pk.Parent = model
				local face = pk:FindFirstChild("Pumpkin_Face")
				if face then local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 150, 40) pl.Range = 10 pl.Brightness = 2 pl.Parent = face end
				Debris:AddItem(pk, d)
			end
		end
		if model == player.Character then flashNote("JACK-O'-HEAD! you're their prey: only they can hit you, but 1.6x as hard")
		elseif hunter == player.Character then flashNote("they're YOUR prey for 6 s: nobody else can touch them") end
	elseif kind == "forgot" then -- Fishbowl: splash + question marks
		local model, d, n = a[1], a[2] or 3, a[3] or 0
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head.Position, 1.2)
			burst(head.Position, Color3.fromRGB(140, 210, 255), 22, 14, 0.4)
			burst(head.Position, Color3.fromRGB(255, 150, 40), 4, 8, 0.3)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(80, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "? ? ?"
			tl.TextColor3 = Color3.fromRGB(140, 210, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
		end
		if model == player.Character then flashNote("GOLDFISH MEMORY! you forgot your items (and your hotbar got shuffled)") end
	elseif kind == "golfHit" then -- Golf Club: FORE!
		local model, pos, dist, ace = a[1], a[2], a[3] or 0, a[4]
		if typeof(pos) == "Vector3" then
			sound(ace and "Boom" or "Pow", pos, 1)
			burst(pos, ace and Color3.fromRGB(255, 220, 60) or Color3.fromRGB(255, 255, 255), ace and 30 or 12, ace and 20 or 10, 0.35)
			local bb = Instance.new("Part")
			bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
			bb.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) bb.Parent = PFX.folder()
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(200, 50) g.AlwaysOnTop = true g.Adornee = bb g.Parent = bb g.MaxDistance = 250
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack
			tl.Text = ace and "HOLE IN ONE!" or ("FORE! %d studs"):format(dist) tl.TextColor3 = ace and Color3.fromRGB(255, 220, 60) or Color3.new(1, 1, 1) tl.TextStrokeTransparency = 0.2 tl.Parent = g
			TweenService:Create(bb, TweenInfo.new(1.2), { CFrame = bb.CFrame + Vector3.new(0, 3, 0) }):Play()
			Debris:AddItem(bb, 1.2)
		end
	elseif kind == "flattened" then -- Paint Roller: painted flat
		local model, d = a[1], a[2] or 4
		if model then
			local hl = Instance.new("Highlight") hl.Name = "SOPFlatPaint" hl.FillColor = Color3.fromRGB(255, 120, 190) hl.FillTransparency = 0.35 hl.OutlineColor = Color3.fromRGB(255, 200, 230)
			hl.Adornee = model hl.Parent = model
			Debris:AddItem(hl, d)
			local root = model:FindFirstChild("HumanoidRootPart")
			if root then
				sound("Splat", root.Position, 1)
				burst(root.Position, Color3.fromRGB(255, 120, 190), 16, 10, 0.35)
				local sh = Instance.new("Part")
				sh.Anchored = true sh.CanCollide = false sh.CanQuery = false sh.CanTouch = false sh.CastShadow = false
				sh.Shape = Enum.PartType.Cylinder sh.Material = Enum.Material.SmoothPlastic sh.Color = Color3.fromRGB(255, 120, 190) sh.Transparency = 0.2
				sh.Size = Vector3.new(0.06, 4.2, 4.2)
				sh.Parent = PFX.folder()
				task.spawn(function()
					local t0 = os.clock()
					while sh.Parent and root.Parent and os.clock() - t0 < d do
						sh.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90))
						RunService.Heartbeat:Wait()
					end
					sh:Destroy()
				end)
			end
		end
		if model == player.Character then flashNote("FLATTENED! you're paper-light: hits send you 1.7x as far") end
	elseif kind == "mailed" then -- Mailbox: boxed up and shipped back
		local model, from, to, d = a[1], a[2], a[3], a[4] or 0.8
		for _, p in ipairs({ from, to }) do
			if typeof(p) == "Vector3" then
				burst(p, Color3.fromRGB(200, 160, 100), 16, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			end
		end
		if typeof(to) == "Vector3" then
			sound("Warp", to, 1)
			local box = Instance.new("Part")
			box.Anchored = true box.CanCollide = false box.CanQuery = false box.CanTouch = false
			box.Material = Enum.Material.Cardboard box.Color = Color3.fromRGB(200, 160, 100) box.Size = Vector3.new(3.4, 5.4, 3.4)
			box.CFrame = CFrame.new(to - Vector3.new(0, 0.2, 0)) box.Transparency = 0.15
			box.Parent = PFX.folder()
			local tape = Instance.new("Part") tape.Anchored = true tape.CanCollide = false tape.CanQuery = false tape.CanTouch = false
			tape.Material = Enum.Material.SmoothPlastic tape.Color = Color3.fromRGB(230, 200, 120) tape.Size = Vector3.new(3.5, 5.5, 0.6)
			tape.CFrame = box.CFrame tape.Parent = PFX.folder()
			Debris:AddItem(box, d) Debris:AddItem(tape, d)
		end
		if model == player.Character then flashNote("RETURN TO SENDER! shipped back to where you were 4 s ago") end
	-- ===== v154 batch U1 (lead #12) =====
	elseif kind == "coffeeOn" then -- Coffee Mug: jittery steam
		local char, d = a[1], a[2] or 8
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Drink", head.Position, 1)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 36) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "☕ x2"
			tl.TextColor3 = Color3.fromRGB(240, 200, 150) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, d)
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < d do
					g.StudsOffset = Vector3.new((math.random() - 0.5) * 0.25, 2.8 + (math.random() - 0.5) * 0.2, 0)
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("ESPRESSO! every item recharges twice as fast for 8 s") end
	elseif kind == "netSwipe" then
		local char, pos, fwd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(fwd) == "Vector3" then sound("Whoosh", pos, 1) burst(pos + fwd * 4, Color3.fromRGB(150, 230, 170), 10, 8, 0.3) end
	elseif kind == "netStole" then -- Butterfly Net: power-ups flutter over to the thief
		local victim, thief, pos, n, what = a[1], a[2], a[3], a[4] or 0, a[5] or ""
		local tr = thief and thief:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then
			sound(n > 0 and "Pickup" or "Whoosh", pos, 1)
			if n > 0 and tr then
				for k = 1, 6 do
					task.delay(k * 0.05, function()
						local b = Instance.new("Part")
						b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
						b.Material = Enum.Material.Neon b.Color = Color3.fromHSV(math.random(), 0.6, 1) b.Size = Vector3.new(0.5, 0.05, 0.4)
						b.Parent = PFX.folder()
						local t0 = os.clock()
						while b.Parent and os.clock() - t0 < 0.5 and tr.Parent do
							local kk = (os.clock() - t0) / 0.5
							b.CFrame = CFrame.new(pos:Lerp(tr.Position, kk) + Vector3.new(0, math.sin(kk * math.pi) * 2.5, 0)) * CFrame.Angles(0, kk * 8, math.sin(kk * 30) * 0.8)
							RunService.Heartbeat:Wait()
						end
						b:Destroy()
					end)
				end
			end
		end
		if thief == player.Character then flashNote(n > 0 and ("SNATCHED: " .. what) or "swish! nothing to steal")
		elseif victim == player.Character and n > 0 then flashNote("your power-up got SNATCHED!") end
	elseif kind == "tsunami" then -- Seashell: a rolling wave
		local char, from, look, L, W, spd = a[1], a[2], a[3], a[4] or 20, a[5] or 10, a[6] or 22
		if typeof(from) == "Vector3" and typeof(look) == "Vector3" then
			sound("Wind", from, 1.3)
			local w = Instance.new("Part")
			w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
			w.Material = Enum.Material.Glass w.Color = Color3.fromRGB(80, 170, 255) w.Transparency = 0.35
			w.Size = Vector3.new(W, 4.5, 2.2)
			w.Parent = PFX.folder()
			local foam = Instance.new("Part")
			foam.Anchored = true foam.CanCollide = false foam.CanQuery = false foam.CanTouch = false foam.CastShadow = false
			foam.Material = Enum.Material.SmoothPlastic foam.Color = Color3.fromRGB(240, 250, 255) foam.Transparency = 0.1
			foam.Size = Vector3.new(W + 0.2, 0.6, 1.2)
			foam.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				local T = L / spd
				while w.Parent and os.clock() - t0 < T do
					local k = (os.clock() - t0) / T
					local p = from + look * ((os.clock() - t0) * spd + 1.5)
					local hgt = 4.5 * (1 - 0.5 * k)
					w.Size = Vector3.new(W, hgt, 2.2)
					w.CFrame = CFrame.lookAt(p + Vector3.new(0, hgt / 2, 0), p + Vector3.new(0, hgt / 2, 0) + look)
					foam.CFrame = CFrame.lookAt(p + Vector3.new(0, hgt, 0.3), p + Vector3.new(0, hgt, 0.3) + look)
					if math.random() < 0.3 then burst(p + Vector3.new(0, hgt, 0), Color3.fromRGB(230, 245, 255), 6, 10, 0.4) end
					RunService.Heartbeat:Wait()
				end
				TweenService:Create(w, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				TweenService:Create(foam, TweenInfo.new(0.3), { Transparency = 1 }):Play()
				Debris:AddItem(w, 0.35) Debris:AddItem(foam, 0.35)
			end)
		end
	elseif kind == "surfed" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(120, 200, 255), 12, 10, 0.35) end
		if model == player.Character then flashNote("SWEPT UP BY A WAVE!") end
	elseif kind == "goldStrike" then -- Pickaxe: STRIKE GOLD
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pickup", pos, 1.3)
			burst(pos, Color3.fromRGB(255, 215, 60), 30, 18, 0.4)
			ringFx(pos, Color3.fromRGB(255, 220, 80), 1, 8, 0.3)
			local bb = Instance.new("Part")
			bb.Anchored = true bb.CanCollide = false bb.CanQuery = false bb.CanTouch = false bb.Transparency = 1 bb.Size = Vector3.new(0.2, 0.2, 0.2)
			bb.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) bb.Parent = PFX.folder()
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(180, 46) g.AlwaysOnTop = true g.Adornee = bb g.Parent = bb g.MaxDistance = 200
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack
			tl.Text = "STRUCK GOLD!" tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0.2 tl.Parent = g
			TweenService:Create(bb, TweenInfo.new(1), { CFrame = bb.CFrame + Vector3.new(0, 2.5, 0) }):Play()
			Debris:AddItem(bb, 1)
		end
	elseif kind == "tambSkip" then -- Tambourine: skims along the ground
		local char, from, pts, T = a[1], a[2], a[3], a[4] or 0.28
		local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Tambourine")
		if typeof(from) == "Vector3" and type(pts) == "table" then
			local tb = tpl and tpl:Clone()
			if tb then
				for _, q in ipairs(tb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() tb:ScaleTo(2.2) end)
				tb.Parent = PFX.folder()
			end
			task.spawn(function()
				local prev = from
				for k, q in ipairs(pts) do
					if typeof(q) ~= "Vector3" then break end
					local t0 = os.clock()
					local dst = q + Vector3.new(0, 0.4, 0)
					while os.clock() - t0 < T do
						local kk = (os.clock() - t0) / T
						local p = prev:Lerp(dst, kk) + Vector3.new(0, math.sin(kk * math.pi) * (k == 1 and 1.5 or 2.2), 0)
						if tb then tb:PivotTo(CFrame.new(p) * CFrame.Angles(math.pi / 2, os.clock() * 20, 0)) end
						RunService.Heartbeat:Wait()
					end
					sound("Pan", dst, 0.7)
					burst(dst, Color3.fromRGB(255, 220, 120), 10, 8, 0.3)
					ringFx(dst, Color3.fromRGB(255, 220, 120), 0.5, 5.6, 0.25)
					prev = dst
				end
				if tb then tb:Destroy() end
			end)
		end
	elseif kind == "crabOn" then -- v155 Crab: clack clack
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.8) burst(pv + Vector3.new(0, 0.5, 0), Color3.fromRGB(240, 220, 170), 10, 6, 0.3) end
	elseif kind == "crabOff" then
		local pos = a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.6, 0), Color3.fromRGB(240, 80, 70), 12, 8, 0.35) end
	elseif kind == "pinch" then -- Crab: SNIP
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("TrapSnap", pos, 1.1)
			burst(pos, Color3.fromRGB(255, 70, 60), 14, 12, 0.35)
			local at = Instance.new("Attachment") at.WorldPosition = pos + Vector3.new(0, 2.5, 0) at.Parent = Workspace.Terrain
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 40) g.AlwaysOnTop = true g.MaxDistance = 120 g.Adornee = at
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SNIP!"
			tl.TextColor3 = Color3.fromRGB(255, 90, 80) tl.TextStrokeTransparency = 0.1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Parent = at
			TweenService:Create(at, TweenInfo.new(0.7), { WorldPosition = pos + Vector3.new(0, 4.2, 0) }):Play()
			TweenService:Create(tl, TweenInfo.new(0.7), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			Debris:AddItem(at, 0.75)
		end
	elseif kind == "crabbed" then -- Crab: stuck crab-walking (only sideways)
		local model, dur = a[1], a[2] or 4
		local head = model and model:FindFirstChild("Head")
		if head then
			local old = head:FindFirstChild("SOPCrabTag") if old then old:Destroy() end
			local g = Instance.new("BillboardGui") g.Name = "SOPCrabTag" g.Size = UDim2.fromOffset(120, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "🦀 <-  ->"
			tl.TextColor3 = Color3.fromRGB(255, 110, 100) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 9) * 0.6, 2.6, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then
			flashNote("PINCHED! you can only walk SIDEWAYS")
			local hum = model:FindFirstChildOfClass("Humanoid")
			local ok, controls = pcall(function() return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 2)):GetControls() end)
			local name = "SOPCrabWalk"
			pcall(function() RunService:UnbindFromRenderStep(name) end)
			if ok and controls and hum then
				RunService:BindToRenderStep(name, Enum.RenderPriority.Input.Value + 2, function()
					if not model.Parent then
						RunService:UnbindFromRenderStep(name)
						return
					end
					local v = controls:GetMoveVector()
					if v.Magnitude > 0.05 then hum:Move(Vector3.new(v.X, 0, 0), true) end
				end)
				task.delay(dur + 0.05, function() pcall(function() RunService:UnbindFromRenderStep(name) end) end)
			end
		end
	elseif kind == "staticOn" then -- v155 Battery: sparks that grow as you run
		local char, dur, maxK = a[1], a[2] or 10, a[3] or 72
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		if root and head then
			sound("PowerUp", root.Position, 1)
			local g = Instance.new("BillboardGui") g.Name = "SOPStaticTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "⚡ 0%"
			tl.TextColor3 = Color3.fromRGB(255, 230, 60) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur + 0.3 and char:GetAttribute("SOPStaticUntil") do
					local k = math.clamp((char:GetAttribute("SOPStatic") or 0) / maxK, 0, 1)
					tl.Text = ("⚡ %d%%"):format(math.floor(k * 100 + 0.5))
					tl.TextColor3 = Color3.fromRGB(255, 255 - math.floor(k * 120), 60 + math.floor(k * 160))
					for s = 1, 1 + math.floor(k * 5) do
						local sp = Instance.new("Part")
						sp.Anchored = true sp.CanCollide = false sp.CanQuery = false sp.CanTouch = false sp.CastShadow = false
						sp.Material = Enum.Material.Neon sp.Color = Color3.fromRGB(255, 240, 120)
						local L = 0.4 + k * 1.2
						sp.Size = Vector3.new(0.08, 0.08, L)
						local off = Vector3.new(math.random() - 0.5, math.random() * 1.6 - 0.9, math.random() - 0.5) * (2.2 + k * 1.5)
						sp.CFrame = CFrame.lookAt(root.Position + off, root.Position + off + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5))
						sp.Parent = PFX.folder()
						Debris:AddItem(sp, 0.08)
					end
					task.wait(0.07)
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("STATIC! run to charge up, then TOUCH someone") end
	elseif kind == "staticZap" then -- Battery: one big discharge
		local char, from, victim, to, k = a[1], a[2], a[3], a[4], a[5] or 30
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			sound("Zap", to, 1.3)
			sound("Thunder", to, 0.5)
			local n = 6
			local prev = from
			for s = 1, n do
				local p = from:Lerp(to, s / n) + (s < n and Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6 or Vector3.zero)
				local seg = Instance.new("Part")
				seg.Anchored = true seg.CanCollide = false seg.CanQuery = false seg.CanTouch = false seg.CastShadow = false
				seg.Material = Enum.Material.Neon seg.Color = Color3.fromRGB(255, 245, 140)
				seg.Size = Vector3.new(0.25, 0.25, (p - prev).Magnitude)
				seg.CFrame = CFrame.lookAt((p + prev) / 2, p)
				seg.Parent = PFX.folder()
				TweenService:Create(seg, TweenInfo.new(0.35), { Transparency = 1 }):Play()
				Debris:AddItem(seg, 0.4)
				prev = p
			end
			burst(to, Color3.fromRGB(255, 235, 90), 18 + math.floor(k / 4), 20, 0.4)
			ringFx(to, Color3.fromRGB(255, 240, 120), 1, 7, 0.3)
		end
		if victim == player.Character then flashNote("ZAPPED! static shock") shake(1.4, 0.3) end
	elseif kind == "layersOn" then -- v155 Sandwich: layers stacked over your head
		local char, n0, dur = a[1], a[2] or 4, a[3] or 15
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Drink", head.Position, 1)
			local cols = { Color3.fromRGB(226, 168, 92), Color3.fromRGB(110, 200, 70), Color3.fromRGB(255, 206, 60), Color3.fromRGB(250, 150, 160) }
			local slabs = {}
			for k = 1, n0 do
				local sl = Instance.new("Part")
				sl.Anchored = true sl.CanCollide = false sl.CanQuery = false sl.CanTouch = false sl.CastShadow = false
				sl.Material = Enum.Material.SmoothPlastic sl.Color = cols[(k - 1) % #cols + 1]
				sl.Size = Vector3.new(1.7, k == 1 and 0.28 or 0.18, 1.7)
				sl.Parent = PFX.folder()
				slabs[k] = sl
			end
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent do
					local n = char:GetAttribute("SOPLayersUntil") and (char:GetAttribute("SOPLayers") or 0) or 0
					if os.clock() - t0 > dur + 0.5 then n = 0 end
					while #slabs > n do
						local sl = table.remove(slabs)
						local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
						dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.new(1, 0, 0)
						TweenService:Create(sl, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ CFrame = sl.CFrame * CFrame.new(dir * 6 + Vector3.new(0, 2, 0)) * CFrame.Angles(math.random() * 3, math.random() * 3, 0), Transparency = 1 }):Play()
						Debris:AddItem(sl, 0.65)
					end
					if #slabs == 0 then break end
					local bob = math.sin((os.clock() - t0) * 3) * 0.08
					local yaw = (os.clock() - t0) * 0.8
					for k, sl in ipairs(slabs) do
						sl.CFrame = CFrame.new(head.Position + Vector3.new(0, 1.35 + (k - 1) * 0.22 + bob, 0)) * CFrame.Angles(0, yaw + k * 0.25, 0)
					end
					RunService.RenderStepped:Wait()
				end
				for _, sl in ipairs(slabs) do sl:Destroy() end
			end)
		end
		if char == player.Character then flashNote("CLUB SANDWICH! 4 layers of armour") end
	elseif kind == "layerOff" then -- Sandwich: a layer took the hit
		local model, n = a[1], a[2] or 0
		local head = model and model:FindFirstChild("Head")
		if head then
			sound("Splat", head.Position, 0.9)
			burst(head.Position + Vector3.new(0, 1.4, 0), Color3.fromRGB(240, 200, 120), 10, 10, 0.3)
		end
		if model == player.Character then flashNote(n > 0 and ("A LAYER took the hit! %d left"):format(n) or "LAST LAYER gone!") end
	elseif kind == "dishOn" then -- v155 Satellite Dish: scanning, light blinking
		local m, owner, life = a[1], a[2], a[3] or 14
		if m and m.Parent then
			local pv = m:GetPivot()
			sound("Warp", pv.Position, 0.6)
			local movers, light = {}, nil
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					local nm = q.Name
					if nm:find("_Dish") or nm:find("_Rim") or nm:find("_Mount") or nm:find("_Struts") or nm:find("_Feed") or nm:find("_Light") then
						table.insert(movers, { q, pv:ToObjectSpace(q.CFrame) })
					end
					if nm:find("_Light") then light = q end
				end
			end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local t = os.clock() - t0
					local rot = pv * CFrame.Angles(0, math.sin(t * 1.3) * math.rad(30), 0)
					for _, mv in ipairs(movers) do mv[1].CFrame = rot * mv[2] end
					if light then light.Material = (math.floor(t * 3) % 2 == 0) and Enum.Material.Neon or Enum.Material.SmoothPlastic end
					RunService.RenderStepped:Wait()
				end
			end)
		end
		local head = owner and owner:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 30) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "📡 LOCK-ON"
			tl.TextColor3 = Color3.fromRGB(150, 220, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, life)
		end
		if owner == player.Character then flashNote("UPLINK! your shots curve onto the nearest enemy") end
	elseif kind == "dishOff" then
		local m = a[1]
		if m and m.Parent then burst(m:GetPivot().Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(200, 220, 255), 12, 8, 0.3) end
	elseif kind == "uplinkLock" then -- Satellite Dish: the shot locks on
		local m, pos, victim = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(pos) == "Vector3" then
			sound("Zap", pos, 0.5)
			ringFx(pos, Color3.fromRGB(120, 210, 255), 0.5, 3, 0.25)
			local src = m and m.Parent and (m:GetPivot().Position + Vector3.new(0, 2, 0)) or nil
			local function line(p0, p1, col)
				local ln = Instance.new("Part")
				ln.Anchored = true ln.CanCollide = false ln.CanQuery = false ln.CanTouch = false ln.CastShadow = false
				ln.Material = Enum.Material.Neon ln.Color = col ln.Transparency = 0.3
				ln.Size = Vector3.new(0.12, 0.12, (p1 - p0).Magnitude)
				ln.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
				ln.Parent = PFX.folder()
				TweenService:Create(ln, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				Debris:AddItem(ln, 0.45)
			end
			if src then line(src, pos, Color3.fromRGB(120, 210, 255)) end
			if vr then line(pos, vr.Position, Color3.fromRGB(255, 80, 80)) ringFx(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 70, 70), 4, 1, 0.4) end
		end
		if victim == player.Character then flashNote("LOCKED ON by a satellite!") end
	elseif kind == "cuckooOn" then -- v155 Cuckoo Clock: wound up, ticking
		local char, dur = a[1], a[2] or 6
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Squeak", head.Position, 0.7)
			local g = Instance.new("BillboardGui") g.Name = "SOPCuckooTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "🕰 6"
			tl.TextColor3 = Color3.fromRGB(240, 190, 110) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			task.spawn(function()
				local t0 = os.clock()
				local lastS = -1
				while g.Parent and os.clock() - t0 < dur do
					local left = math.ceil(dur - (os.clock() - t0))
					if left ~= lastS then lastS = left tl.Text = "🕰 " .. left sound("Pan", head.Position, 0.25) end
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 12) * 0.08, 2.8, 0)
					RunService.RenderStepped:Wait()
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("TICK TOCK: your hits are BOOKED until the cuckoo") end
	elseif kind == "cuckooBooked" then -- Cuckoo Clock: another hit on the books
		local model, n = a[1], a[2] or 1
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = head:FindFirstChild("SOPBookedTag")
			if not g then
				g = Instance.new("BillboardGui") g.Name = "SOPBookedTag" g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1
				tl.TextColor3 = Color3.fromRGB(255, 200, 90) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 8)
			end
			if g:FindFirstChild("T") then g.T.Text = "⏰ x" .. n end
			sound("Pan", head.Position, 0.5)
			burst(head.Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(255, 210, 120), 6, 6, 0.25)
		end
		if model == player.Character then flashNote(("BOOKED x%d... wait for the CUCKOO"):format(n)) end
	elseif kind == "cuckoo" then -- Cuckoo Clock: the bird pops out
		local char, pos = a[1], a[2]
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Squeak", head.Position, 1.3)
			task.delay(0.25, function() if head.Parent then sound("Squeak", head.Position, 1.3) end end)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(170, 50) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "CUCKOO!"
			tl.TextColor3 = Color3.fromRGB(255, 214, 40) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			TweenService:Create(g, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
			TweenService:Create(tl, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
			Debris:AddItem(g, 1)
			burst(head.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 80), 16, 10, 0.35)
		end
	elseif kind == "cuckooHit" then -- Cuckoo Clock: all the booked hits land at once
		local model, pos, n, power = a[1], a[2], a[3] or 1, a[4] or 30
		local head = model and model:FindFirstChild("Head")
		local g = head and head:FindFirstChild("SOPBookedTag")
		if g then g:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.7)
			burst(pos, Color3.fromRGB(255, 210, 110), 14 + n * 4, 18, 0.45)
			ringFx(pos, Color3.fromRGB(255, 230, 150), 1, 6 + n, 0.35)
		end
		if model == player.Character then shake(1.8, 0.3) end
	elseif kind == "forkToss" then -- v156 Pitchfork: up and over
		local victim, by = a[1], a[2]
		local hd = victim and victim:FindFirstChild("Head")
		if hd then
			sound("Whoosh", hd.Position, 1.2)
			burst(hd.Position, Color3.fromRGB(235, 205, 110), 14, 10, 0.35) -- (hay)
		end
		if victim == player.Character then flashNote("FORKED! over their head you go") end
	elseif kind == "penguinOn" then -- v156 Penguin: bodyguard on duty
		local m, owner, life = a[1], a[2], a[3] or 15
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 1) burst(pv + Vector3.new(0, 1, 0), Color3.fromRGB(220, 235, 255), 12, 8, 0.3) end
		if owner == player.Character then flashNote("PENGUIN BODYGUARD! it slams anyone who gets close") end
	elseif kind == "penguinSlide" then
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Whoosh", pv, 1.1) end
	elseif kind == "penguinSlam" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			burst(pos, Color3.fromRGB(200, 230, 255), 16, 14, 0.4, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(220, 240, 255), 1, 6, 0.3)
		end
		if victim == player.Character then flashNote("BELLY SLIDE!") end
	elseif kind == "penguinOff" then
		local pos = a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.8, 0), Color3.fromRGB(220, 235, 255), 10, 6, 0.3) end
	elseif kind == "windmillOn" then -- v156 Pinwheel: the wind arm sweeps round, the wheel spins
		local m, pos, R, period, life = a[1], a[2], a[3] or 12, a[4] or 2.2, a[5] or 10
		if m and m.Parent and typeof(pos) == "Vector3" then
			sound("Wind", pos, 1)
			local pv = m:GetPivot()
			local blades, hub = {}, nil
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					local nm = q.Name
					if nm:find("_Red") or nm:find("_Orange") or nm:find("_Yellow") or nm:find("_Green") or nm:find("_Blue") or nm:find("_Purple") or nm:find("_Pin") then table.insert(blades, q) end
				end
			end
			local cx, cy, cz = 0, 0, 0
			for _, b in ipairs(blades) do cx += b.Position.X cy += b.Position.Y cz += b.Position.Z end
			local hubPos = #blades > 0 and Vector3.new(cx, cy, cz) / #blades or pv.Position
			local axis = pv.LookVector
			local rel = {}
			local hubCF = CFrame.lookAt(hubPos, hubPos + axis)
			for _, b in ipairs(blades) do rel[b] = hubCF:ToObjectSpace(b.CFrame) end
			local arm = Instance.new("Part")
			arm.Anchored = true arm.CanCollide = false arm.CanQuery = false arm.CanTouch = false arm.CastShadow = false
			arm.Material = Enum.Material.Neon arm.Color = Color3.fromRGB(220, 245, 255) arm.Transparency = 0.55
			arm.Size = Vector3.new(R, 1.4, 0.5)
			arm.Parent = PFX.folder()
			local tip = Instance.new("Part")
			tip.Anchored = true tip.CanCollide = false tip.CanQuery = false tip.CanTouch = false tip.CastShadow = false
			tip.Material = Enum.Material.Neon tip.Color = Color3.fromRGB(255, 160, 220) tip.Transparency = 0.4 tip.Shape = Enum.PartType.Ball
			tip.Size = Vector3.new(1.6, 1.6, 1.6)
			tip.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local t = os.clock() - t0 - 0.5
					local a1 = math.max(t, 0) * 2 * math.pi / period
					local dir = Vector3.new(math.cos(a1), 0, math.sin(a1))
					local base = pos + Vector3.new(0, 1.0, 0)
					arm.CFrame = CFrame.lookAt(base + dir * (R / 2), base + dir * (R / 2) + Vector3.new(-dir.Z, 0, dir.X))
					arm.Transparency = t < 0 and 1 or 0.55 + math.sin(os.clock() * 20) * 0.1
					tip.CFrame = CFrame.new(base + dir * R)
					local spin = hubCF * CFrame.Angles(0, 0, -(os.clock() - t0) * 14)
					for _, b in ipairs(blades) do if b.Parent then b.CFrame = spin * rel[b] end end
					RunService.RenderStepped:Wait()
				end
				arm:Destroy() tip:Destroy()
			end)
		end
	elseif kind == "lightsOut" then -- v156 Candle: the world goes dark (not for the candle holder)
		local char, dur = a[1], a[2] or 6
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Whoosh", head.Position, 0.8)
			local pl = Instance.new("PointLight") pl.Name = "SOPCandleLight" pl.Color = Color3.fromRGB(255, 190, 110) pl.Range = 16 pl.Brightness = 3
			pl.Parent = head
			Debris:AddItem(pl, dur)
		end
		if char == player.Character then
			flashNote("LIGHTS OUT! only you can see for 6 s")
		elseif player.Character then
			local Lighting = game:GetService("Lighting")
			local cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "SOPLightsOut" cc.Brightness = 0 cc.Contrast = 0 cc.Saturation = 0
			cc.Parent = Lighting
			TweenService:Create(cc, TweenInfo.new(0.4), { Brightness = -0.62, Saturation = -0.7, Contrast = 0.15 }):Play()
			local gui = Instance.new("ScreenGui") gui.Name = "SOPDark" gui.IgnoreGuiInset = true gui.DisplayOrder = 40
			local f = Instance.new("Frame") f.Size = UDim2.fromScale(1, 1) f.BorderSizePixel = 0 f.BackgroundColor3 = Color3.fromRGB(5, 5, 15) f.BackgroundTransparency = 1
			f.Parent = gui
			local grad = Instance.new("UIGradient")
			grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) })
			grad.Parent = f
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 0.2 }):Play()
			flashNote("LIGHTS OUT! someone blew out the lights")
			task.delay(math.max(0.5, dur - 0.6), function()
				TweenService:Create(cc, TweenInfo.new(0.6), { Brightness = 0, Saturation = 0, Contrast = 0 }):Play()
				TweenService:Create(f, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
				Debris:AddItem(cc, 0.7) Debris:AddItem(gui, 0.7)
			end)
		end
	elseif kind == "fireflyBridge" then -- v156 Firefly Jar: the fireflies line up into a bridge
		local char, m, life = a[1], a[2], a[3] or 8
		if m and m.Parent then
			local tiles = {}
			for _, q in ipairs(m:GetChildren()) do if q:IsA("BasePart") then table.insert(tiles, q) end end
			table.sort(tiles, function(x, y) return (tonumber(x.Name:match("%d+")) or 0) < (tonumber(y.Name:match("%d+")) or 0) end)
			if tiles[1] then sound("PowerUp", tiles[1].Position, 1) end
			for k, tl in ipairs(tiles) do
				local tr0 = tl.Transparency
				tl.LocalTransparencyModifier = 1
				task.delay(k * 0.04, function()
					if tl.Parent then tl.LocalTransparencyModifier = 0 burst(tl.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 250, 140), 5, 5, 0.25) end
				end)
			end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < life do
					local left = life - (os.clock() - t0)
					for k, tl in ipairs(tiles) do
						if tl.Parent then tl.Transparency = 0.3 + math.sin(os.clock() * 6 + k) * 0.08 + (left < 1.5 and (math.floor(os.clock() * 8) % 2) * 0.4 or 0) end
					end
					task.wait(0.05)
				end
			end)
		end
		if char == player.Character then flashNote("FIREFLY BRIDGE! 8 s to cross") end
	elseif kind == "hotAirOn" then -- v157 Hot Air Balloon: up we go
		local char, dur = a[1], a[2] or 7
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Fire", root.Position, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur and char:GetAttribute("SOPHotAirUntil") do
					burst(root.Position + Vector3.new(0, 4.2, 0), Color3.fromRGB(255, 170, 60), 2, 4, 0.25)
					task.wait(0.15)
				end
			end)
		end
		if char == player.Character then flashNote("UP UP AND AWAY! steer over them: sandbags drop on anyone below") end
	elseif kind == "hotAirOff" then
		local char, popped = a[1], a[2]
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and popped then
			sound("BubblePop", root.Position, 1.3)
			burst(root.Position + Vector3.new(0, 4, 0), Color3.fromRGB(240, 90, 80), 18, 14, 0.4)
			if char == player.Character then flashNote("POP! the balloon burst") end
		end
	elseif kind == "sandbag" then -- Hot Air Balloon: THUD
		local char, from, victim, left = a[1], a[2], a[3], a[4] or 0
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local bag = Instance.new("Part")
			bag.Anchored = true bag.CanCollide = false bag.CanQuery = false bag.CanTouch = false
			bag.Material = Enum.Material.Fabric bag.Color = Color3.fromRGB(190, 150, 100) bag.Size = Vector3.new(1.1, 1.3, 1.1)
			bag.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.35 and vr.Parent do
					local k = (os.clock() - t0) / 0.35
					bag.CFrame = CFrame.new(from:Lerp(vr.Position + Vector3.new(0, 1.5, 0), k * k)) * CFrame.Angles(k * 3, 0, k * 2)
					RunService.RenderStepped:Wait()
				end
				bag:Destroy()
				if vr.Parent then sound("Pow", vr.Position, 1) burst(vr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(220, 190, 140), 14, 10, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
			end)
		end
		if victim == player.Character then flashNote("THUD! a sandbag from above") end
	elseif kind == "gumballOn" then
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.8) end
	elseif kind == "gumball" then -- v157 Gumball Machine: a flavour flies
		local m, from, victim, fl, flight = a[1], a[2], a[3], a[4], a[5] or 0.4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		local cols = { red = Color3.fromRGB(240, 60, 60), blue = Color3.fromRGB(70, 140, 255), green = Color3.fromRGB(90, 220, 90), yellow = Color3.fromRGB(255, 220, 50), pink = Color3.fromRGB(255, 120, 200) }
		if typeof(from) == "Vector3" and vr then
			sound("Sling", from, 0.7)
			local b = Instance.new("Part")
			b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Shape = Enum.PartType.Ball
			b.Material = Enum.Material.SmoothPlastic b.Color = cols[fl] or Color3.new(1, 1, 1) b.Size = Vector3.new(0.9, 0.9, 0.9)
			b.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < flight and vr.Parent do
					local k = (os.clock() - t0) / flight
					b.CFrame = CFrame.new(from:Lerp(vr.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0))
					RunService.RenderStepped:Wait()
				end
				b:Destroy()
			end)
		end
	elseif kind == "gumHit" then
		local victim, pos, fl = a[1], a[2], a[3]
		local cols = { red = Color3.fromRGB(240, 60, 60), blue = Color3.fromRGB(70, 140, 255), green = Color3.fromRGB(90, 220, 90), yellow = Color3.fromRGB(255, 220, 50), pink = Color3.fromRGB(255, 120, 200) }
		local notes = { red = "RED GUMBALL: BONK!", blue = "BLUE GUMBALL: slowed", green = "GREEN GUMBALL: sticky, can't jump", yellow = "YELLOW GUMBALL: POP!", pink = "PINK GUMBALL: you're light as air" }
		if typeof(pos) == "Vector3" then sound("BubblePop", pos, 1) burst(pos, cols[fl] or Color3.new(1, 1, 1), 14, 12, 0.35) end
		if victim == player.Character then flashNote(notes[fl] or "GUMBALL!") end
	elseif kind == "pirouette" then -- v157 Ice Skate: spin with sparkling ice
		local char, dur = a[1], a[2] or 2.5
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Whoosh", root.Position, 1.2)
			local ring = Instance.new("Part")
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.Shape = Enum.PartType.Cylinder ring.Material = Enum.Material.Ice ring.Color = Color3.fromRGB(200, 235, 255) ring.Transparency = 0.35
			ring.Size = Vector3.new(0.2, 7, 7)
			ring.Parent = PFX.folder()
			local flakes = {}
			for k = 1, 6 do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Material = Enum.Material.Neon f.Color = Color3.fromRGB(220, 245, 255) f.Size = Vector3.new(0.35, 0.35, 0.35)
				f.Parent = PFX.folder()
				flakes[k] = f
			end
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur do
					local t = os.clock() - t0
					ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					for k, f in ipairs(flakes) do
						local ang = t * 14 + k * math.pi / 3
						f.CFrame = CFrame.new(root.Position + Vector3.new(math.cos(ang) * 2.2, -1 + math.sin(t * 6 + k) * 1.2, math.sin(ang) * 2.2))
					end
					RunService.RenderStepped:Wait()
				end
				ring:Destroy()
				for _, f in ipairs(flakes) do f:Destroy() end
			end)
		end
		if char == player.Character then flashNote("PIROUETTE! hit me if you dare") end
	elseif kind == "spinCounter" then
		local model, attacker, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whip", pos, 1.1) burst(pos, Color3.fromRGB(200, 240, 255), 16, 16, 0.35) ringFx(pos, Color3.fromRGB(220, 245, 255), 1, 6, 0.3) end
		if attacker == player.Character then flashNote("SPUN AWAY by the pirouette!") end
	elseif kind == "catapultFire" then -- v157 Catapult: SPROING
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.3) burst(pos, Color3.fromRGB(200, 160, 110), 16, 14, 0.4, "rbxasset://textures/particles/smoke_main.dds") end
		if victim == player.Character then flashNote("CATAPULTED into the sky!") end
	elseif kind == "skyFloat" then
		local victim, dur = a[1], a[2] or 3
		local root = victim and victim:FindFirstChild("HumanoidRootPart")
		if root then
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur and root:FindFirstChild("SOPSkyFloat") do
					burst(root.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 255, 255), 2, 3, 0.3)
					task.wait(0.2)
				end
			end)
		end
		if victim == player.Character then flashNote("floating down... helpless!") end
	elseif kind == "teaPour" then -- v157 Teapot: tea party
		local char, pos, R = a[1], a[2], a[3] or 12
		if typeof(pos) == "Vector3" then
			sound("Drink", pos, 1.1)
			ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(190, 230, 240), 1, R, 0.5)
			burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(240, 240, 240), 14, 6, 0.5, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char == player.Character then flashNote("TEA PARTY! everybody sit") end
	elseif kind == "teaSit" then
		local model, dur = a[1], a[2] or 2
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 40) g.StudsOffset = Vector3.new(0, 2.4, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "☕"
			tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if model == player.Character then flashNote("TEA TIME: sit down and sip (2 s)") end
	elseif kind == "octoOn" then -- v159 Octopus
		local m = a[1]
		local pv = m and m.Parent and m:GetPivot().Position
		if pv then sound("Squeak", pv, 0.9) burst(pv + Vector3.new(0, 1, 0), Color3.fromRGB(220, 120, 220), 12, 8, 0.3) end
	elseif kind == "octoGrab" then -- a tentacle reaches out
		local m, victim, dur = a[1], a[2], a[3] or 1.1
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent and vr then
			sound("Whip", vr.Position, 1)
			local ten = Instance.new("Part")
			ten.Anchored = true ten.CanCollide = false ten.CanQuery = false ten.CanTouch = false ten.CastShadow = false
			ten.Material = Enum.Material.SmoothPlastic ten.Color = Color3.fromRGB(210, 100, 210) ten.Shape = Enum.PartType.Cylinder
			ten.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and m.Parent and vr.Parent do
					local a0 = m:GetPivot().Position + Vector3.new(0, 1, 0)
					local b0 = vr.Position
					local L = (b0 - a0).Magnitude
					ten.Size = Vector3.new(L, 0.45, 0.45)
					ten.CFrame = CFrame.lookAt((a0 + b0) / 2, b0) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				ten:Destroy()
			end)
		end
		if victim == player.Character then flashNote("GRABBED by the octopus!") end
	elseif kind == "octoThrow" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(230, 130, 230), 14, 14, 0.4) end
		if victim == player.Character then flashNote("HURLED toward the edge!") end
	elseif kind == "sugarRush" then -- v159 Cotton Candy
		local model, dur = a[1], a[2] or 2
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root then
			sound("PowerUp", root.Position, 1)
			task.spawn(function()
				local t0 = os.clock()
				while root.Parent and os.clock() - t0 < dur + 0.4 do
					burst(root.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 170, 225), 3, 4, 0.3)
					task.wait(0.08)
				end
			end)
		end
		if model == player.Character then flashNote("SUGAR RUSH! you can't stop!") end
	elseif kind == "sugarCrash" then
		local model, dur = a[1], a[2] or 1.5
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(80, 40) g.StudsOffset = Vector3.new(0, 2.5, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "Zzz"
			tl.TextColor3 = Color3.fromRGB(255, 190, 230) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if model == player.Character then flashNote("SUGAR CRASH... zzz") end
	elseif kind == "oom" then -- v159 Tuba: OOM (pull)
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then sound("Drum", pos, 1.2) ringFx(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(240, 200, 90), R, 1, 0.4) end
		if char == player.Character then flashNote("OOM...") end
	elseif kind == "pah" then -- PAH (blast)
		local char, pos, R = a[1], a[2], a[3] or 9
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.9) ringFx(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 110), 1, R + 3, 0.35) burst(pos, Color3.fromRGB(255, 220, 110), 16, 16, 0.4) end
		if char == player.Character then flashNote("...PAH!") end
	elseif kind == "cubeTwist" then -- v159 Rubik's Cube
		local char, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Warp", pos, 1) end
		if char == player.Character then flashNote(n > 1 and "SCRAMBLED! everyone swapped places" or "nobody close enough to scramble") end
	elseif kind == "cubeSwap" then
		local model, from, to = a[1], a[2], a[3]
		local cols = { Color3.fromRGB(240, 60, 60), Color3.fromRGB(70, 140, 255), Color3.fromRGB(90, 220, 90), Color3.fromRGB(255, 220, 50), Color3.fromRGB(255, 140, 40), Color3.fromRGB(250, 250, 250) }
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" then
			burst(from, cols[math.random(1, #cols)], 12, 10, 0.4)
			burst(to, cols[math.random(1, #cols)], 12, 10, 0.4)
		end
		if model == player.Character then flashNote("SCRAMBLED!") end
	elseif kind == "kazoo" then -- v159 Kazoo
		local char, pos, R = a[1], a[2], a[3] or 12
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.4)
			task.delay(0.15, function() sound("Squeak", pos, 1.2) end)
			ringFx(pos, Color3.fromRGB(255, 120, 170), 1, R, 0.4)
		end
	elseif kind == "giggles" then
		local model, dur = a[1], a[2] or 3
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 36) g.StudsOffset = Vector3.new(0, 2.5, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "HA HA HA"
			tl.TextColor3 = Color3.fromRGB(255, 130, 180) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do
					g.StudsOffset = Vector3.new(math.sin((os.clock() - t0) * 25) * 0.15, 2.5 + math.abs(math.sin((os.clock() - t0) * 12)) * 0.3, 0)
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then flashNote("THE GIGGLES! you can't stop laughing") end
	elseif kind == "hamsterOn" then -- v160 Hamster Ball: a clear ball rolls around you
		local char, dur = a[1], a[2] or 6
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			sound("Boing", root, 0.9)
			local ball = Instance.new("Part")
			ball.Name = "SOPHamsterBall" ball.Shape = Enum.PartType.Ball ball.Size = Vector3.new(7.2, 7.2, 7.2)
			ball.Anchored = true ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false ball.CastShadow = false
			ball.Material = Enum.Material.Glass ball.Transparency = 0.72 ball.Color = Color3.fromRGB(190, 230, 255)
			ball.Parent = PFX.folder()
			local band = Instance.new("Part")
			band.Shape = Enum.PartType.Cylinder band.Size = Vector3.new(0.35, 7.35, 7.35)
			band.Anchored = true band.CanCollide = false band.CanQuery = false band.CanTouch = false band.CastShadow = false
			band.Material = Enum.Material.SmoothPlastic band.Color = Color3.fromRGB(70, 150, 245) band.Transparency = 0.15
			band.Parent = ball
			task.spawn(function()
				local t0 = os.clock()
				local spin = 0
				local last = root.Position
				while ball.Parent and root.Parent and os.clock() - t0 < dur + 0.2 and (char:GetAttribute("SOPHamsterUntil") or 0) > 0 do
					local p = root.Position
					local d = p - last
					last = p
					spin += Vector3.new(d.X, 0, d.Z).Magnitude / 3.6
					local fl = Vector3.new(d.X, 0, d.Z)
					local axis = fl.Magnitude > 0.01 and Vector3.new(fl.Z, 0, -fl.X).Unit or Vector3.new(1, 0, 0)
					local c = p - Vector3.new(0, 0.4, 0)
					ball.CFrame = CFrame.new(c)
					band.CFrame = CFrame.new(c) * CFrame.fromAxisAngle(axis, -spin) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				ball:Destroy()
			end)
		end
		if char == player.Character then flashNote("HAMSTER BALL! the edge bounces you back (6 s)") end
	elseif kind == "hamsterBounce" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.3) ringFx(pos, Color3.fromRGB(150, 210, 255), 1, 7, 0.3) burst(pos, Color3.fromRGB(190, 230, 255), 10, 10, 0.3) end
		if char == player.Character then flashNote("BOING!") end
	elseif kind == "hamsterOff" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("BubblePop", r, 1) burst(r.Position, Color3.fromRGB(190, 230, 255), 16, 12, 0.4) end
	elseif kind == "trainOn" then -- v160 Toy Train: CHOO CHOO, a puffing funnel
		local m, dur = a[1], a[2] or 8
		if m and m.Parent then
			sound("Whoosh", m:GetPivot().Position, 1.1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur + 0.5 do
					local cf = m:GetPivot()
					burst(cf.Position + Vector3.new(0, 2.6, 0) + cf.LookVector * 0.6, Color3.fromRGB(235, 235, 240), 2, 3, 0.45)
					task.wait(0.18)
				end
			end)
		end
	elseif kind == "trainHitch" then
		local m, victim, n = a[1], a[2], a[3] or 1
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1) burst(r.Position, Color3.fromRGB(230, 60, 60), 12, 8, 0.35) end
		if victim == player.Character then flashNote("ALL ABOARD! you're a carriage now") end
	elseif kind == "trainDerail" then
		local m, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 60), 18, 16, 0.45) end
	elseif kind == "dartOn" then -- v160 Dartboard: a target ring over the board
		local m, owner, dur = a[1], a[2], a[3] or 12
		if m and m.Parent then
			sound("ArrowHit", m:GetPivot().Position, 1)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 36) g.StudsOffset = Vector3.new(0, 4.2, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BULLSEYE"
			tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			local pp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
			if pp then g.Adornee = pp g.Parent = pp Debris:AddItem(g, dur) end
		end
		if owner == player.Character then flashNote("DARTBOARD: everyone you hit flies AT the board (12 s)") end
	elseif kind == "dartAim" then
		local victim, m = a[1], a[2]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r and m and m.Parent then
			local a0, b0 = r.Position, m:GetPivot().Position + Vector3.new(0, 2.5, 0)
			local L = (b0 - a0).Magnitude
			local line = Instance.new("Part")
			line.Anchored = true line.CanCollide = false line.CanQuery = false line.CanTouch = false line.CastShadow = false
			line.Material = Enum.Material.Neon line.Color = Color3.fromRGB(255, 70, 70) line.Transparency = 0.5
			line.Size = Vector3.new(0.12, 0.12, L) line.CFrame = CFrame.lookAt((a0 + b0) / 2, b0)
			line.Parent = PFX.folder()
			Debris:AddItem(line, 0.35)
		end
	elseif kind == "bullseye" then
		local m, victim, spot, dur = a[1], a[2], a[3], a[4] or 1.5
		if typeof(spot) == "Vector3" then
			sound("ArrowHit", spot, 1.4) sound("Pow", spot, 0.9)
			ringFx(spot, Color3.fromRGB(255, 60, 60), 0.5, 5, 0.3)
			ringFx(spot, Color3.fromRGB(40, 170, 70), 0.5, 3, 0.25)
			burst(spot, Color3.fromRGB(255, 230, 120), 18, 14, 0.4)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BULLSEYE!"
			tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("BULLSEYE! stuck on the dartboard") end
	elseif kind == "lighthouseOn" then -- v160 Lighthouse: a sweeping searchlight beam
		local m, dur, rev, len = a[1], a[2] or 12, a[3] or 3.2, a[4] or 34
		if m and m.Parent then
			sound("PowerUp", m:GetPivot().Position, 0.8)
			local beam = Instance.new("Part")
			beam.Name = "SOPLighthouseBeam"
			beam.Anchored = true beam.CanCollide = false beam.CanQuery = false beam.CanTouch = false beam.CastShadow = false
			beam.Material = Enum.Material.Neon beam.Color = Color3.fromRGB(255, 236, 140) beam.Transparency = 0.62
			beam.Size = Vector3.new(4.5, 2.2, len)
			beam.Parent = PFX.folder()
			local light = Instance.new("SpotLight") light.Brightness = 6 light.Range = len light.Angle = 30 light.Color = Color3.fromRGB(255, 236, 160) light.Face = Enum.NormalId.Front light.Parent = beam
			task.spawn(function()
				local t0 = os.clock()
				while beam.Parent and m.Parent and os.clock() - t0 < dur do
					local a0 = (os.clock() - t0) / rev * math.pi * 2
					local d = Vector3.new(math.cos(a0), 0, math.sin(a0))
					local top = m:GetPivot().Position + Vector3.new(0, 3.2, 0)
					beam.CFrame = CFrame.lookAt(top + d * (len / 2), top + d * len)
					RunService.RenderStepped:Wait()
				end
				beam:Destroy()
			end)
		end
	elseif kind == "dazzled" then
		local victim, dur = a[1], a[2] or 0.9
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Zap", head, 0.8)
			burst(head.Position, Color3.fromRGB(255, 245, 170), 14, 8, 0.35)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(255, 240, 150) hl.FillTransparency = 0.45 hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, 3)
		end
		if victim == player.Character then
			flashNote("DAZZLED by the lighthouse!")
			local cc = Instance.new("ColorCorrectionEffect") cc.Brightness = 0.5 cc.Contrast = -0.3 cc.Parent = workspace.CurrentCamera
			Debris:AddItem(cc, dur)
		end
	elseif kind == "yarnTie" then -- v160 Yarn Ball: a pink yarn between two people
		local A, B, dur = a[1], a[2], a[3] or 5
		local ra, rb = A and A:FindFirstChild("HumanoidRootPart"), B and B:FindFirstChild("HumanoidRootPart")
		if ra and rb then
			sound("Whip", ra, 1)
			local line = Instance.new("Part")
			line.Name = "SOPYarnLine"
			line.Anchored = true line.CanCollide = false line.CanQuery = false line.CanTouch = false line.CastShadow = false
			line.Material = Enum.Material.Fabric line.Color = Color3.fromRGB(255, 130, 180) line.Shape = Enum.PartType.Cylinder
			line.Parent = PFX.folder()
			task.spawn(function()
				local t0 = os.clock()
				while line.Parent and ra.Parent and rb.Parent and os.clock() - t0 < dur and (A:GetAttribute("SOPYarnUntil") or 0) > 0 do
					local p0, p1 = ra.Position, rb.Position
					local L = (p1 - p0).Magnitude
					line.Size = Vector3.new(math.max(L, 0.1), 0.22, 0.22)
					line.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) * CFrame.Angles(0, math.pi / 2, 0)
					RunService.RenderStepped:Wait()
				end
				line:Destroy()
			end)
		end
		if A == player.Character or B == player.Character then flashNote("TANGLED! tied to someone with yarn (5 s)") end
	elseif kind == "yarnSnap" then
		local A = a[1]
		local r = A and A:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 140, 190), 8, 6, 0.3) end
	elseif kind == "yarnTangle" then
		local victim = a[1]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(255, 140, 190), 12, 6, 0.35) end
		if victim == player.Character then flashNote("tangled in yarn: slowed") end
	elseif kind == "hogOn" then -- v161 Hedgehog
		local m = a[1]
		if m and m.Parent then sound("Squeak", m:GetPivot().Position, 0.8) burst(m:GetPivot().Position + Vector3.new(0, 1, 0), Color3.fromRGB(150, 96, 58), 10, 6, 0.3) end
	elseif kind == "hogKick" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(200, 160, 110), 10, 10, 0.3) end
	elseif kind == "prick" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1.2) burst(pos, Color3.fromRGB(120, 70, 40), 14, 14, 0.3) end
		if victim == player.Character then flashNote("OUCH! pricked by the hedgehog") end
	elseif kind == "popcornOn" then -- v161 Popcorn
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Drink", r, 1) burst(r.Position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 245, 210), 12, 6, 0.3) end
		if char == player.Character then flashNote("POPPIN'! every landing goes POP (8 s): jump!") end
	elseif kind == "popcornPop" then
		local char, pos, R = a[1], a[2], a[3] or 7
		if typeof(pos) == "Vector3" then
			sound("BubblePop", pos, 1.3)
			ringFx(pos - Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 225, 120), 1, R, 0.3)
			burst(pos, Color3.fromRGB(255, 248, 225), 22, 18, 0.45)
			burst(pos, Color3.fromRGB(255, 214, 90), 10, 14, 0.35)
		end
	elseif kind == "popcornOff" then
		-- (nothing to tidy: the pops are one-shot)
	elseif kind == "xyloMusic" then -- v161 Xylophone: musical chairs
		local char, pos, dur, n = a[1], a[2], a[3] or 3, a[4] or 0
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 170, 255), Color3.fromRGB(150, 110, 255) }
			task.spawn(function()
				local t0 = os.clock()
				local k = 0
				while r.Parent and os.clock() - t0 < dur do
					k += 1
					sound("Squeak", r, 0.7 + (k % 6) * 0.12)
					burst(r.Position + Vector3.new(math.random() * 4 - 2, 3, math.random() * 4 - 2), cols[(k % #cols) + 1], 4, 5, 0.4)
					task.wait(0.25)
				end
			end)
		end
		if char == player.Character then flashNote(n > 0 and "MUSICAL CHAIRS! when the music stops..." or "nobody close enough to play musical chairs") end
	elseif kind == "xyloListen" then
		local victim, dur = a[1], a[2] or 3
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(70, 40) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪ ♫"
			tl.TextColor3 = Color3.fromRGB(120, 200, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("MUSICAL CHAIRS! when the music stops, get on a glowing spot!") end
	elseif kind == "xyloStop" then
		local char, spots, dur = a[1], a[2], a[3] or 1.6
		if type(spots) == "table" then
			local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 170, 255), Color3.fromRGB(150, 110, 255) }
			for k, sp in ipairs(spots) do
				if typeof(sp) == "Vector3" then
					local d = Instance.new("Part")
					d.Shape = Enum.PartType.Cylinder d.Size = Vector3.new(0.25, 5, 5)
					d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false
					d.Material = Enum.Material.Neon d.Color = cols[(k - 1) % #cols + 1] d.Transparency = 0.25
					d.CFrame = CFrame.new(sp + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					d.Parent = PFX.folder()
					local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(50, 50) bb.StudsOffset = Vector3.new(0, 2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 150
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "♪"
					tl.TextColor3 = d.Color tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
					bb.Adornee = d bb.Parent = d
					Debris:AddItem(d, dur + 0.3)
				end
			end
		end
		if char and char:FindFirstChild("HumanoidRootPart") then sound("Pow", char.HumanoidRootPart, 1) end
		flashNote("THE MUSIC STOPPED! get on a glowing spot!")
	elseif kind == "xyloSafe" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(120, 255, 140), 10, 6, 0.3) end
		if victim == player.Character then flashNote("SAFE! you got a spot") end
	elseif kind == "xyloOut" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boom", pos, 1) burst(pos, Color3.fromRGB(150, 110, 255), 18, 16, 0.45) end
		if victim == player.Character then flashNote("NO SPOT! you're OUT") end
	elseif kind == "mowerOn" then -- v161 Lawnmower: grass spray as it goes
		local m, dur = a[1], a[2] or 10
		if m and m.Parent then
			sound("Whoosh", m:GetPivot().Position, 0.9)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur + 0.3 do
					local cf = m:GetPivot()
					burst(cf.Position + Vector3.new(0, 0.4, 0) + cf.RightVector * 1.2, Color3.fromRGB(90, 200, 80), 3, 6, 0.25)
					task.wait(0.1)
				end
			end)
		end
	elseif kind == "mowed" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(90, 200, 80), 24, 18, 0.4) end
		if victim == player.Character then flashNote("MOWED!") end
	elseif kind == "volcanoOn" then -- v161 Volcano: rumble
		local m, dur = a[1], a[2] or 1.5
		if m and m.Parent then
			local cf0 = m:GetPivot()
			sound("Thunder", cf0.Position, 0.7)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					m:PivotTo(cf0 * CFrame.new((math.random() - 0.5) * 0.25, 0, (math.random() - 0.5) * 0.25))
					burst(cf0.Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(120, 110, 110), 2, 3, 0.5)
					task.wait(0.05)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
	elseif kind == "erupt" then
		local m, pos, dur, r0, r1 = a[1], a[2], a[3] or 6, a[4] or 3, a[5] or 13
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2) sound("Fire", pos, 1)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 120, 30), 30, 30, 0.6)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 220, 80), 16, 24, 0.5)
			local pool = Instance.new("Part")
			pool.Name = "SOPLavaPool" pool.Shape = Enum.PartType.Cylinder
			pool.Anchored = true pool.CanCollide = false pool.CanQuery = false pool.CanTouch = false pool.CastShadow = false
			pool.Material = Enum.Material.Neon pool.Color = Color3.fromRGB(255, 110, 30) pool.Transparency = 0.15
			pool.Parent = PFX.folder()
			local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 140, 60) pl.Brightness = 3 pl.Range = 16 pl.Parent = pool
			task.spawn(function()
				local t0 = os.clock()
				while pool.Parent and os.clock() - t0 < dur + 0.4 do
					local k = math.clamp((os.clock() - t0) / dur, 0, 1)
					local R = r0 + (r1 - r0) * k
					pool.Size = Vector3.new(0.2, R * 2, R * 2)
					pool.CFrame = CFrame.new(pos + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					pool.Color = Color3.fromRGB(255, 100 + math.floor(math.sin(os.clock() * 6) * 20), 30)
					if math.random() < 0.3 then burst(pos + Vector3.new((math.random() - 0.5) * R * 1.6, 0.4, (math.random() - 0.5) * R * 1.6), Color3.fromRGB(255, 160, 60), 2, 4, 0.3) end
					RunService.RenderStepped:Wait()
				end
				pool:Destroy()
			end)
		end
	elseif kind == "hotFeet" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 0.8) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 120, 30), 12, 10, 0.35) end
		if victim == player.Character then flashNote("HOT FEET! get out of the lava!") end
	elseif kind == "siestaOn" then -- v163 Sombrero: wear the big hat
		local char, dur, n = a[1], a[2] or 8, a[3] or 0
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("PowerUp", head, 0.9)
			burst(head.Position + Vector3.new(0, 1, 0), Color3.fromRGB(255, 210, 80), 14, 8, 0.35)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Sombrero")
			if tpl then
				local hat = tpl:Clone()
				local parts = {}
				for _, q in ipairs(hat:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if hat:IsA("BasePart") then table.insert(parts, hat) end
				pcall(function() hat:ScaleTo(2.8) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = head.CFrame.LookVector
				local top = head.Position + Vector3.new(0, head.Size.Y * 0.32, 0)
				hat:PivotTo(CFrame.lookAt(top, top + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				hat.Name = "SOPSombrero"
				hat.Parent = char
				Debris:AddItem(hat, dur)
			end
		end
		if char == player.Character then flashNote(n > 0 and "SIESTA! shook it off, nothing sticks to you (8 s)" or "SIESTA! nothing can slow or stun you (8 s)") end
	elseif kind == "siestaOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSombrero" then c:Destroy() end end end
	elseif kind == "shadeBlock" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("ShieldBlock", pos, 0.6) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 110), 8, 6, 0.3) end
		if char == player.Character then flashNote("too chill for that") end
	elseif kind == "scarecrowOn" then -- v163 Scarecrow
		local m = a[1]
		if m and m.Parent then sound("Flap", m:GetPivot().Position, 1) burst(m:GetPivot().Position + Vector3.new(0, 3, 0), Color3.fromRGB(30, 30, 35), 8, 8, 0.35) end
	elseif kind == "boo" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Flap", pos, 1.2) sound("Pow", pos, 0.8) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(30, 30, 35), 14, 14, 0.4) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 44) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BOO!"
			tl.TextColor3 = Color3.fromRGB(255, 160, 40) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1.2)
		end
		if victim == player.Character then flashNote("BOO! never turn your back on the scarecrow") shake(0.8, 0.25) end
	elseif kind == "hydrantOn" then -- v163 Fire Hydrant: three water jets
		local m, pos, dirs, dur, len = a[1], a[2], a[3], a[4] or 6.4, a[5] or 16
		if m and m.Parent and typeof(pos) == "Vector3" and type(dirs) == "table" then
			sound("Splat", pos, 1)
			for _, d in ipairs(dirs) do
				if typeof(d) == "Vector3" then
					local o = pos + Vector3.new(0, 1.2, 0) + d * 1.2
					local jet = Instance.new("Part")
					jet.Anchored = true jet.CanCollide = false jet.CanQuery = false jet.CanTouch = false jet.CastShadow = false
					jet.Material = Enum.Material.Glass jet.Color = Color3.fromRGB(140, 200, 255) jet.Transparency = 0.45
					jet.Size = Vector3.new(1.6, 1.0, len) jet.CFrame = CFrame.lookAt(o + d * (len / 2), o + d * len)
					jet.Parent = PFX.folder()
					Debris:AddItem(jet, dur)
					task.spawn(function()
						local t0 = os.clock()
						while jet.Parent and os.clock() - t0 < dur do
							burst(o + d * (len * (0.7 + math.random() * 0.3)), Color3.fromRGB(190, 225, 255), 2, 6, 0.3)
							jet.Transparency = 0.4 + math.sin(os.clock() * 20) * 0.08
							task.wait(0.08)
						end
					end)
				end
			end
		end
	elseif kind == "hosed" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.1) burst(pos, Color3.fromRGB(160, 210, 255), 14, 10, 0.35) end
		if victim == player.Character then flashNote("HOSED!") end
	elseif kind == "harmonica" then -- v163 Harmonica: the blues
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 0.6)
			task.delay(0.25, function() sound("Squeak", pos, 0.5) end)
			ringFx(pos, Color3.fromRGB(90, 140, 230), 1, R, 0.6)
		end
	elseif kind == "blues" then
		local victim, dur = a[1], a[2] or 6
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "the blues..."
			tl.TextColor3 = Color3.fromRGB(110, 160, 255) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(70, 110, 220) hl.FillTransparency = 0.6 hl.OutlineTransparency = 1 hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, dur)
		end
		if victim == player.Character then flashNote("THE BLUES: your hits only knock half as far (6 s)") end
	elseif kind == "rodeoOn" then -- v163 Rocking Horse: saddle up
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("RockingHorse")
			if tpl then
				local h = tpl:Clone()
				local parts = {}
				for _, q in ipairs(h:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if h:IsA("BasePart") then table.insert(parts, h) end
				pcall(function() h:ScaleTo(3.4) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.9, 0)
				h:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				h.Name = "SOPHorse"
				h.Parent = char
				Debris:AddItem(h, dur)
			end
		end
		if char == player.Character then flashNote("YEEHAW! the horse kicks anyone behind you (7 s)") end
	elseif kind == "rodeoOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPHorse" then c:Destroy() end end end
	elseif kind == "buck" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.9) burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(200, 160, 110), 10, 10, 0.3) end
	elseif kind == "cauldronOn" then -- v164 Cauldron: bubbling
		local m, dur = a[1], a[2] or 2
		if m and m.Parent then
			sound("Bubbles", m:GetPivot().Position, 1)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					burst(m:GetPivot().Position + Vector3.new(0, 2.2, 0), Color3.fromRGB(120, 230, 90), 3, 4, 0.4)
					task.wait(0.1)
				end
			end)
		end
	elseif kind == "cauldronPoof" then
		local m, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) ringFx(pos, Color3.fromRGB(120, 230, 90), 1, R, 0.5) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 90, 200), 30, 18, 0.6) end
	elseif kind == "frog" then
		local victim, dur = a[1], a[2] or 4
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Squeak", head, 0.5)
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(90, 200, 70) hl.FillTransparency = 0.25 hl.OutlineColor = Color3.fromRGB(30, 90, 30) hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, dur)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "RIBBIT"
			tl.TextColor3 = Color3.fromRGB(120, 230, 90) tl.TextStrokeTransparency = 0.2 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("YOU'RE A FROG! no items, and you can't stop hopping (4 s)") end
	elseif kind == "frogHop" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 0.4) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(120, 230, 90), 5, 5, 0.3) end
	elseif kind == "unfrog" then
		local victim = a[1]
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position, Color3.fromRGB(150, 90, 200), 12, 8, 0.35) end
	elseif kind == "floatieOn" then -- v164 Flamingo Float: wear the ring
		local char, dur = a[1], a[2] or 8
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Boing", r, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("FlamingoFloat")
			if tpl then
				local fl = tpl:Clone()
				local parts = {}
				for _, q in ipairs(fl:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if fl:IsA("BasePart") then table.insert(parts, fl) end
				pcall(function() fl:ScaleTo(3.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local waist = r.Position - Vector3.new(0, 0.6, 0)
				fl:PivotTo(CFrame.lookAt(waist, waist + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				fl.Name = "SOPFloatie"
				fl.Parent = char
				Debris:AddItem(fl, dur)
			end
		end
		if char == player.Character then flashNote("POOL FLOATIE! hits just bounce you up (8 s)") end
	elseif kind == "floatieBob" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.2) burst(pos, Color3.fromRGB(255, 150, 190), 10, 8, 0.3) end
	elseif kind == "volleyBoing" then -- v164 Beach Ball
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.1) burst(pos, Color3.fromRGB(255, 220, 80), 10, 10, 0.3) end
	elseif kind == "volleySpike" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.2) sound("Boing", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 90, 90), 0.5, 7, 0.3)
			burst(pos, Color3.fromRGB(255, 230, 120), 22, 22, 0.45)
		end
		if model == player.Character then flashNote("SPIKED!") shake(0.7, 0.2) end
	elseif kind == "shredOn" then -- v164 Snowboard: the board under your feet
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Snowboard")
			if tpl then
				local sb = tpl:Clone()
				local parts = {}
				for _, q in ipairs(sb:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				if sb:IsA("BasePart") then table.insert(parts, sb) end
				pcall(function() sb:ScaleTo(4.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.85, 0)
				sb:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				sb.Name = "SOPSnowboard"
				sb.Parent = char
				Debris:AddItem(sb, dur)
			end
		end
		if char == player.Character then flashNote("SHRED! carve hard turns to spray snow (7 s)") end
	elseif kind == "shredOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPSnowboard" then c:Destroy() end end end
	elseif kind == "carve" then
		local char, pos, dir = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("SnowHit", pos, 1)
			for k = 1, 3 do burst(pos - Vector3.new(0, 2.4, 0) + dir * (1 + k * 1.5), Color3.fromRGB(240, 248, 255), 8, 10, 0.4) end
		end
	elseif kind == "treasureX" then -- v164 Treasure Map: X marks the spot
		local char, spot, dur = a[1], a[2], a[3] or 10
		if typeof(spot) == "Vector3" then
			local fold = Instance.new("Model") fold.Name = "SOPTreasureX"
			for _, ang in ipairs({ math.pi / 4, -math.pi / 4 }) do
				local bar = Instance.new("Part")
				bar.Anchored = true bar.CanCollide = false bar.CanQuery = false bar.CanTouch = false bar.CastShadow = false
				bar.Material = Enum.Material.Neon bar.Color = Color3.fromRGB(230, 40, 40)
				bar.Size = Vector3.new(0.7, 0.15, 5) bar.CFrame = CFrame.new(spot + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, ang, 0)
				bar.Parent = fold
			end
			local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 250
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "TREASURE!"
			tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
			bb.Adornee = fold:FindFirstChildWhichIsA("BasePart") bb.Parent = fold
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, dur)
			sound("Pickup", spot, 1)
		end
		flashNote("X MARKS THE SPOT! first one there gets GOLD RUSH")
	elseif kind == "treasureClaim" then
		local model, spot = a[1], a[2]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTreasureX" then c:Destroy() end end
		if typeof(spot) == "Vector3" then sound("PowerUp", spot, 1.2) burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(255, 215, 60), 30, 16, 0.5) end
		if model == player.Character then flashNote("GOLD RUSH! your next 3 hits knock 1.6x") end
		local head = model and model:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "GOLD RUSH"
			tl.TextColor3 = Color3.fromRGB(255, 215, 60) tl.TextStrokeTransparency = 0.1 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 10)
		end
	elseif kind == "treasureGone" then
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTreasureX" then c:Destroy() end end
	elseif kind == "goldHit" then
		local model, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Pickup", pos, 1.3) burst(pos, Color3.fromRGB(255, 215, 60), 16, 14, 0.4) end
		if n <= 0 and model then local head = model:FindFirstChild("Head") if head then for _, g in ipairs(head:GetChildren()) do if g:IsA("BillboardGui") and g:FindFirstChildOfClass("TextLabel") and g:FindFirstChildOfClass("TextLabel").Text == "GOLD RUSH" then g:Destroy() end end end end
	elseif kind == "mouseOn" then -- v165 Wind-up Mouse: tick-tick-tick, then it zips off
		local m, dur = a[1], a[2] or 8
		if m and m.Parent then
			sound("Fuse", m:GetPivot().Position, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					local pv = m:GetPivot()
					burst(pv.Position + Vector3.new(0, 0.3, 0) - pv.LookVector * 0.8, Color3.fromRGB(210, 210, 220), 2, 3, 0.25)
					task.wait(0.12)
				end
			end)
		end
	elseif kind == "mouseFlip" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			burst(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(200, 200, 215), 14, 12, 0.35)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "EEK!"
			tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1.2)
		end
		if victim == player.Character then flashNote("EEK! a MOUSE!") end
	elseif kind == "tikiRing" then -- v165 Tiki Torch: a ring of fire closes in
		local m, c, r0, r1, T = a[1], a[2], a[3] or 7, a[4] or 1.5, a[5] or 4
		if typeof(c) == "Vector3" then
			sound("Fire", c, 1)
			local fold = Instance.new("Model") fold.Name = "SOPTikiRing"
			local N = 18
			local flames = {}
			for k = 1, N do
				local f = Instance.new("Part")
				f.Anchored = true f.CanCollide = false f.CanQuery = false f.CanTouch = false f.CastShadow = false
				f.Material = Enum.Material.Neon f.Color = (k % 2 == 0) and Color3.fromRGB(255, 120, 30) or Color3.fromRGB(255, 200, 50)
				f.Shape = Enum.PartType.Ball f.Size = Vector3.new(1.3, 1.3, 1.3)
				f.Parent = fold
				flames[k] = f
			end
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, T + 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while fold.Parent do
					local el = os.clock() - t0
					local k = math.clamp(el / T, 0, 1)
					local R = r0 + (r1 - r0) * k
					for i, f in ipairs(flames) do
						local ang = (i / N) * math.pi * 2 + el * 0.8
						local h = 0.9 + math.abs(math.sin(el * 9 + i)) * 1.1
						f.Size = Vector3.new(1.1, h, 1.1)
						f.CFrame = CFrame.new(c + Vector3.new(math.cos(ang) * R, h * 0.5 + 0.1, math.sin(ang) * R))
					end
					if math.random() < 0.5 then
						local ang = math.random() * math.pi * 2
						burst(c + Vector3.new(math.cos(ang) * R, 1.2, math.sin(ang) * R), Color3.fromRGB(255, 150, 40), 2, 4, 0.3)
					end
					if k >= 1 then break end
					task.wait(0.05)
				end
			end)
		end
	elseif kind == "tikiBurn" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fire", pos, 1.3) burst(pos, Color3.fromRGB(255, 120, 30), 10, 9, 0.35) end
		if victim == player.Character then flashNote("HOT! the flames bounce you back in") end
	elseif kind == "tikiBlast" then
		local m, c = a[1], a[2]
		if typeof(c) == "Vector3" then
			for _, x in ipairs(PFX.folder():GetChildren()) do if x.Name == "SOPTikiRing" then x:Destroy() end end
			sound("Boom", c, 1) sound("Fire", c, 0.8)
			ringFx(c + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 30), 1, 9, 0.45)
			for k = 0, 4 do burst(c + Vector3.new(0, k * 2, 0), k < 2 and Color3.fromRGB(255, 200, 60) or Color3.fromRGB(255, 90, 20), 14, 14, 0.6) end
		end
	elseif kind == "totemOn" then -- v165 Totem Pole: the spirits stir
		local m = a[1]
		if m and m.Parent then sound("Drum", m:GetPivot().Position, 1) burst(m:GetPivot().Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 220, 120), 16, 8, 0.4) end
	elseif kind == "totemFrog" then
		local m, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent then
			local mouth = m:GetPivot().Position + Vector3.new(0, 1.2, 0)
			sound("Whip", mouth, 1)
			if vr then
				local tg = Instance.new("Part")
				tg.Anchored = true tg.CanCollide = false tg.CanQuery = false tg.CanTouch = false tg.CastShadow = false
				tg.Material = Enum.Material.SmoothPlastic tg.Color = Color3.fromRGB(240, 110, 140)
				tg.Parent = PFX.folder()
				Debris:AddItem(tg, 0.6)
				task.spawn(function()
					local t0 = os.clock()
					while tg.Parent and vr.Parent and os.clock() - t0 < 0.55 do
						local p1 = vr.Position
						local d = (p1 - mouth).Magnitude
						tg.Size = Vector3.new(0.35, 0.2, math.max(0.2, d))
						tg.CFrame = CFrame.lookAt((mouth + p1) / 2, p1)
						task.wait()
					end
				end)
				if victim == player.Character then flashNote("FROG SPIRIT! the tongue reels you in") end
			else
				burst(mouth, Color3.fromRGB(120, 220, 90), 8, 6, 0.3)
			end
		end
	elseif kind == "totemBear" then
		local m, pos, R = a[1], a[2], a[3] or 10
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.9) sound("Thunder", pos, 0.5)
			ringFx(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(160, 100, 50), 1, R, 0.4)
			burst(pos + Vector3.new(0, 2.2, 0), Color3.fromRGB(190, 130, 70), 24, 18, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.3) end
		end
	elseif kind == "totemEagle" then
		local m, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if m and m.Parent then sound("Flap", m:GetPivot().Position, 1.2) end
		if vr then
			sound("Flap", vr, 1)
			burst(vr.Position + Vector3.new(0, 2, 0), Color3.fromRGB(245, 240, 230), 18, 14, 0.4)
			burst(vr.Position + Vector3.new(0, 3, 0), Color3.fromRGB(120, 80, 50), 10, 12, 0.35)
			if victim == player.Character then flashNote("EAGLE SPIRIT! snatched into the sky") end
		end
	elseif kind == "rhythmOn" then -- v165 Maracas: the beat plays
		local char, dur, beatT = a[1], a[2] or 8, a[3] or 0.6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local mine = char == player.Character
			if mine then flashNote("FEEL THE RHYTHM! hit ON the beat for 1.8x (8 s)") end
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while r.Parent and os.clock() - t0 < dur do
					n += 1
					sound(n % 2 == 1 and "Drum" or "Squeak", r, mine and 0.8 or 0.35)
					ringFx(r.Position - Vector3.new(0, 2.8, 0), (n % 2 == 1) and Color3.fromRGB(255, 90, 110) or Color3.fromRGB(255, 220, 80), 0.5, 3.2, 0.25)
					local nxt = t0 + n * beatT
					task.wait(math.max(0.02, nxt - os.clock()))
				end
			end)
		end
	elseif kind == "onBeat" then
		local kc, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.2)
			burst(pos, Color3.fromRGB(255, 220, 80), 18, 16, 0.4)
			burst(pos, Color3.fromRGB(255, 90, 110), 10, 12, 0.35)
		end
		if kc == player.Character then flashNote("ON THE BEAT! x1.8") end
	elseif kind == "flingGrab" then -- v165 Bagpipes: highland fling
		local char, victim, T = a[1], a[2], a[3] or 1.2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Wind", r, 1) sound("Whoosh", r, 0.8) end
		if victim then
			local hl = Instance.new("Highlight") hl.FillColor = Color3.fromRGB(40, 140, 80) hl.FillTransparency = 0.5 hl.OutlineColor = Color3.fromRGB(220, 40, 40) hl.Adornee = victim hl.Parent = victim
			Debris:AddItem(hl, T + 0.3)
			local vr = victim:FindFirstChild("HumanoidRootPart")
			if vr then
				task.spawn(function()
					local t0 = os.clock()
					while vr.Parent and os.clock() - t0 < T do
						burst(vr.Position, (math.floor((os.clock() - t0) * 10) % 2 == 0) and Color3.fromRGB(40, 140, 80) or Color3.fromRGB(220, 50, 50), 3, 4, 0.3)
						task.wait(0.06)
					end
				end)
			end
			if victim == player.Character then flashNote("HIGHLAND FLING! you're being spun round") end
		end
	elseif kind == "flingMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Wind", pos, 0.6) burst(pos, Color3.fromRGB(40, 140, 80), 8, 6, 0.3) end
	elseif kind == "flingThrow" then
		local char, victim, pos, aim = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" and typeof(aim) == "Vector3" then
			sound("Whoosh", pos, 1.3)
			for k = 0, 3 do burst(pos + aim * k * 1.6, Color3.fromRGB(230, 230, 240), 6, 8, 0.35) end
		end
	elseif kind == "iglooDrop" then -- v167 Igloo: snowed in
		local m, victim, c, dur = a[1], a[2], a[3], a[4] or 2.5
		if typeof(c) == "Vector3" then
			sound("SnowHit", c, 1.2) sound("Pan", c, 0.5)
			burst(c + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 26, 14, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - c).Magnitude < 14 then shake(0.4, 0.2) end
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(130, 36) g.StudsOffset = Vector3.new(0, 4.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SNOWED IN!"
			tl.TextColor3 = Color3.fromRGB(170, 220, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("SNOWED IN! it's about to burst...") end
	elseif kind == "iglooMiss" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(235, 245, 255), 10, 6, 0.35) end
	elseif kind == "iglooBurst" then
		local m, c, R = a[1], a[2], a[3] or 9
		if typeof(c) == "Vector3" then
			sound("Boom", c, 0.9) sound("SnowHit", c, 1)
			ringFx(c + Vector3.new(0, 0.4, 0), Color3.fromRGB(220, 240, 255), 1, R, 0.4)
			for k = 0, 2 do burst(c + Vector3.new(0, 1 + k * 1.5, 0), Color3.fromRGB(240, 248, 255), 20, 22, 0.7) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - c).Magnitude < R + 6 then shake(0.7, 0.25) end
		end
	elseif kind == "shipOn" then -- v167 Toy Ship: anchors aweigh
		local m = a[1]
		if m and m.Parent then sound("Splat", m:GetPivot().Position, 0.6) end
		task.spawn(function()
			while m and m.Parent do
				local pv = m:GetPivot()
				burst(pv.Position + Vector3.new(0, 0.2, 0) - pv.LookVector * 1.2, Color3.fromRGB(120, 190, 255), 3, 4, 0.3)
				task.wait(0.1)
			end
		end)
	elseif kind == "broadside" then
		local m, pos, right, R, L = a[1], a[2], a[3], a[4], a[5]
		if typeof(pos) == "Vector3" and typeof(right) == "Vector3" then
			sound("Boom", pos, 0.7)
			for _, s in ipairs({ 1, -1 }) do
				local muzzle = pos + Vector3.new(0, 1.2, 0) + right * s * 1.4
				burst(muzzle, Color3.fromRGB(90, 90, 95), 10, 8, 0.45)
				burst(muzzle, Color3.fromRGB(255, 190, 70), 6, 12, 0.3)
				if (s == 1 and R) or (s == -1 and L) then
					for k = 1, 4 do burst(muzzle + right * s * k * 3, Color3.fromRGB(60, 60, 65), 3, 3, 0.35) end
				end
			end
		end
	elseif kind == "windsock" then -- v167 Windsock: the wind changes
		local m, pos, w, T, R = a[1], a[2], a[3], a[4] or 2.5, a[5] or 40
		if typeof(pos) == "Vector3" and typeof(w) == "Vector3" then
			sound("Wind", pos, 1)
			task.spawn(function()
				local t0 = os.clock()
				while m and m.Parent and os.clock() - t0 < T do
					for k = 1, 3 do
						local off = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * R * 1.4
						burst(pos + off + Vector3.new(0, 1 + math.random() * 4, 0), Color3.fromRGB(235, 240, 250), 1, 3, 0.25)
					end
					task.wait(0.08)
				end
			end)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R then
				flashNote("THE WIND CHANGED! watch the windsock")
			end
		end
	elseif kind == "bonsaiGrow" then -- v167 Bonsai: it grows
		local m, pos, k = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1.5 + k * 1.5, 0), Color3.fromRGB(90, 190, 90), 4 + math.floor(k * 8), 4, 0.3) end
		if k >= 1 and typeof(pos) == "Vector3" then sound("PowerUp", pos, 0.6) end
	elseif kind == "bonsaiSnap" then
		local m, victim, pos, vpos, k = a[1], a[2], a[3], a[4], a[5] or 0
		if typeof(vpos) == "Vector3" then
			sound("Whip", vpos, 1.3) if k > 0.6 then sound("Pow", vpos, 1) end
			burst(vpos, Color3.fromRGB(90, 190, 90), 10 + math.floor(k * 20), 10 + k * 14, 0.4)
			burst(vpos, Color3.fromRGB(130, 90, 50), 6, 8, 0.3)
		end
		if victim == player.Character then flashNote(k > 0.9 and "WHIPLASH! a fully grown branch!" or "WHIPLASH!") end
	elseif kind == "pluckGrab" then -- v167 Chopsticks: plucked like a dumpling
		local char, victim, T = a[1], a[2], a[3] or 1
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Pan", r, 0.5) sound("Whoosh", r, 0.8) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 34) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "PLUCKED!"
			tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, T + 0.4)
		end
		if victim == player.Character then flashNote("PLUCKED! you're about to be DUNKED") end
	elseif kind == "pluckMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.6) burst(pos, Color3.fromRGB(200, 40, 40), 6, 5, 0.25) end
	elseif kind == "pluckDunk" then
		local char, victim, pos, R = a[1], a[2], a[3], a[4] or 7
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1) sound("Pow", pos, 0.9)
			local g = pos - Vector3.new(0, 2.6, 0)
			ringFx(g + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 220, 160), 1, R, 0.35)
			burst(g + Vector3.new(0, 0.6, 0), Color3.fromRGB(200, 170, 130), 24, 18, 0.5)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.25) end
		end
	elseif kind == "echoOn" then -- v168 Gramophone: the record plays
		local m, owner, dur = a[1], a[2], a[3] or 10
		if m and m.Parent then
			sound("Drum", m:GetPivot().Position, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < dur do
					local pv = m:GetPivot()
					burst(pv.Position + Vector3.new(0, 2.4, 0) - pv.LookVector * 1.2, Color3.fromRGB(255, 220, 120), 2, 4, 0.3)
					task.wait(0.25)
				end
			end)
		end
		if owner == player.Character then flashNote("ECHO! every hit you land hits again 1.2 s later (10 s)") end
	elseif kind == "echoHit" then
		local kc, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1.1) sound("Pow", pos, 0.7)
			ringFx(pos, Color3.fromRGB(255, 210, 90), 0.5, 4.5, 0.3)
			burst(pos, Color3.fromRGB(255, 230, 140), 12, 12, 0.35)
		end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 32) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "ECHO!"
			tl.TextColor3 = Color3.fromRGB(255, 215, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 0.9)
		end
	elseif kind == "phoneOn" then -- v168 Rotary Phone: call forwarding on
		local m, owner, dur = a[1], a[2], a[3] or 8
		if m and m.Parent then sound("Pickup", m:GetPivot().Position, 1) end
		if owner == player.Character then flashNote("CALL FORWARDING! the next 2 hits on you go to someone else (8 s)") end
		local head = owner and owner:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPForwardTag" g.Size = UDim2.fromOffset(120, 30) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "FORWARDING"
			tl.TextColor3 = Color3.fromRGB(255, 90, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
	elseif kind == "forwarded" then
		local owner, victim, p0, p1, m = a[1], a[2], a[3], a[4], a[5]
		if typeof(p0) == "Vector3" and typeof(p1) == "Vector3" then
			sound("Zap", p0, 0.8) sound("Pow", p1, 1)
			for k = 0, 6 do burst(p0:Lerp(p1, k / 6) + Vector3.new(0, 1, 0), Color3.fromRGB(255, 80, 80), 3, 3, 0.3) end
			burst(p1, Color3.fromRGB(255, 220, 120), 14, 14, 0.4)
		end
		if victim == player.Character then flashNote("RING RING! a hit was FORWARDED to you") end
		if owner == player.Character then flashNote("FORWARDED! someone else took that hit") end
	elseif kind == "seesawLink" then -- v168 Seesaw: you and them on a seesaw
		local m, owner, victim, dur = a[1], a[2], a[3], a[4] or 8
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 32) g.StudsOffset = Vector3.new(0, 2.8, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SEESAW"
			tl.TextColor3 = Color3.fromRGB(90, 180, 240) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if owner == player.Character then flashNote("SEESAW! every time you land a jump, they fly up (8 s)") end
		if victim == player.Character then flashNote("You're on a SEESAW: when they land, you fly!") end
	elseif kind == "seesawMiss" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(90, 180, 240), 8, 6, 0.3) end
	elseif kind == "seesawTip" then
		local m, owner, victim, pos, pw = a[1], a[2], a[3], a[4], a[5] or 30
		local r = owner and owner:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(90, 180, 240), 8, 8, 0.3) end
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.9 + pw / 150) burst(pos - Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 120), 12, 10 + pw / 5, 0.4) end
		if m and m.Parent then burst(m:GetPivot().Position + Vector3.new(0, 1, 0), Color3.fromRGB(90, 180, 240), 6, 6, 0.3) end
	elseif kind == "timberUp" then -- v168 Ladder: it stands up, then TIMBER!
		local char, base, look, L, T = a[1], a[2], a[3], a[4] or 11, a[5] or 0.8
		if typeof(base) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", base, 0.7)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Ladder")
			local fold
			if tpl then
				fold = tpl:Clone()
				for _, q in ipairs(fold:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() fold:ScaleTo(L * 0.92) end)
			else
				fold = Instance.new("Model")
				for _, x in ipairs({ -0.9, 0.9 }) do
					local rail = Instance.new("Part") rail.Anchored = true rail.CanCollide = false rail.CanQuery = false rail.CanTouch = false
					rail.Color = Color3.fromRGB(190, 140, 80) rail.Size = Vector3.new(0.35, L, 0.35) rail.CFrame = CFrame.new(x, L / 2, 0) rail.Parent = fold
				end
				fold.WorldPivot = CFrame.new()
			end
			fold.Name = "SOPTimber"
			local cf0 = CFrame.lookAt(base, base + look)
			fold:PivotTo(cf0)
			fold.Parent = PFX.folder()
			Debris:AddItem(fold, T + 2.6)
			task.spawn(function()
				task.wait(math.max(0, T - 0.3))
				local t0 = os.clock()
				while fold.Parent and os.clock() - t0 < 0.3 do
					local k = (os.clock() - t0) / 0.3
					fold:PivotTo(cf0 * CFrame.Angles(-k * k * math.pi / 2, 0, 0))
					task.wait()
				end
				if fold.Parent then fold:PivotTo(cf0 * CFrame.Angles(-math.pi / 2, 0, 0)) end
			end)
		end
	elseif kind == "timberDown" then
		local char, base, look, L = a[1], a[2], a[3], a[4] or 11
		if typeof(base) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pan", base + look * L * 0.6, 1.2) sound("Boom", base + look * L * 0.6, 0.6)
			for k = 1, 5 do burst(base + look * (k * L / 5) + Vector3.new(0, 0.4, 0), Color3.fromRGB(200, 170, 130), 6, 8, 0.4) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - (base + look * L * 0.5)).Magnitude < L then shake(0.6, 0.2) end
		end
	elseif kind == "pinned" then
		local victim, pos, dur = a[1], a[2], a[3] or 1.5
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 32) g.StudsOffset = Vector3.new(0, 2.6, 0) g.AlwaysOnTop = true g.MaxDistance = 120
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "PINNED!"
			tl.TextColor3 = Color3.fromRGB(255, 200, 90) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("PINNED under a ladder!") end
	elseif kind == "timberFlip" then
		local char, base, look = a[1], a[2], a[3]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPTimber" then c:Destroy() end end
		if typeof(base) == "Vector3" then sound("Boing", base, 0.8) end
	elseif kind == "sweepUp" then -- v168 Mop: swish
		local char, pos, look, pile, n = a[1], a[2], a[3], a[4], a[5] or 0
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Whoosh", pos, 1) sound("Wind", pos, 0.5)
			local right = Vector3.new(-look.Z, 0, look.X)
			for k = -3, 3 do
				local d = (look + right * k * 0.35).Unit
				burst(pos - Vector3.new(0, 2.4, 0) + d * 5, Color3.fromRGB(200, 190, 160), 4, 6, 0.35)
			end
		end
	elseif kind == "dustPile" then
		local char, pile, dur = a[1], a[2], a[3] or 1.6
		if typeof(pile) == "Vector3" then
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur do
					burst(pile + Vector3.new(0, -1.5 + math.random() * 2, 0), Color3.fromRGB(190, 175, 140), 4, 4, 0.5)
					task.wait(0.08)
				end
			end)
			sound("Splat", pile, 0.6)
		end
	elseif kind == "moshOn" then -- v169 Jukebox: mosh pit
		local m, pos, R, dur = a[1], a[2], a[3] or 14, a[4] or 8
		if typeof(pos) == "Vector3" then
			sound("Drum", pos, 1)
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while m and m.Parent and os.clock() - t0 < dur do
					n += 1
					local col = (n % 3 == 0) and Color3.fromRGB(255, 90, 200) or ((n % 3 == 1) and Color3.fromRGB(90, 200, 255) or Color3.fromRGB(255, 230, 90))
					ringFx(pos + Vector3.new(0, 0.3, 0), col, 1, R, 0.45)
					if n % 2 == 0 then sound("Drum", pos, 0.5) end
					task.wait(0.5)
				end
			end)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 4 then flashNote("MOSH PIT! stay away from each other") end
		end
	elseif kind == "moshBump" then
		local A, B, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 1.1)
			burst(pos, Color3.fromRGB(255, 120, 220), 14, 14, 0.4)
			burst(pos, Color3.fromRGB(120, 220, 255), 8, 10, 0.3)
		end
	elseif kind == "wellIn" then -- v169 Wishing Well: down the well
		local m, victim, pos, dur = a[1], a[2], a[3], a[4] or 1.5
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(110, 170, 255), 18, 10, 0.4) end
		if victim then
			for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 1 end end
			task.delay(dur, function() if victim.Parent then for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 0 end end end end)
		end
		if victim == player.Character then flashNote("DOWN THE WELL! make a wish...") end
	elseif kind == "wellOut" then
		local m, victim, pos = a[1], a[2], a[3]
		if victim then for _, q in ipairs(victim:GetDescendants()) do if q:IsA("BasePart") then q.LocalTransparencyModifier = 0 end end end
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1.2) sound("Whoosh", pos, 1)
			for k = 0, 5 do burst(pos + Vector3.new(0, 1 + k * 1.6, 0), Color3.fromRGB(120, 190, 255), 10, 12, 0.5) end
			burst(pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 215, 60), 10, 14, 0.3)
		end
	elseif kind == "lanternOn" then -- v169 Paper Lantern: lit up
		local char, victim, dur = a[1], a[2], a[3] or 8
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Fire", head, 0.7)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("PaperLantern")
			local lan
			if tpl then
				lan = tpl:Clone()
				for _, q in ipairs(lan:GetDescendants()) do
					if q:IsA("BasePart") then
						q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true
						if q.Name == "PaperLantern_Stick" or q.Name == "PaperLantern_Grip" then q.Transparency = 1 end
					end
				end
				pcall(function() lan:ScaleTo(3) end)
				local paper = lan:FindFirstChild("PaperLantern_Paper", true)
				local off = paper and (lan:GetPivot():ToObjectSpace(paper.CFrame).Position) or Vector3.zero
				lan:PivotTo(CFrame.new(head.Position + Vector3.new(0, 2.6, 0) - off))
				for _, q in ipairs(lan:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end end
				if paper then local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 140, 80) pl.Brightness = 2 pl.Range = 12 pl.Parent = paper end
				lan.Name = "SOPLantern"
				lan.Parent = victim
				Debris:AddItem(lan, dur)
			end
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(100, 30) g.StudsOffset = Vector3.new(0, 4.6, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "LIT UP"
			tl.TextColor3 = Color3.fromRGB(255, 120, 70) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
		end
		if victim == player.Character then flashNote("LIT UP! every hit on you bursts sparks on your friends") end
	elseif kind == "lanternMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 120, 70), 8, 5, 0.3) end
	elseif kind == "litBurst" then
		local victim, pos, R = a[1], a[2], a[3] or 7
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.7) sound("Fire", pos, 1)
			ringFx(pos, Color3.fromRGB(255, 140, 60), 1, R, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 200, 80), 26, 20, 0.4)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 80, 60), 14, 16, 0.35)
		end
	elseif kind == "banjoOn" then -- v169 Banjo: the string
		local char, victim, dur = a[1], a[2], a[3] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if r and vr then
			sound("Whip", r, 1)
			local str = Instance.new("Part")
			str.Name = "SOPBanjoString"
			str.Anchored = true str.CanCollide = false str.CanQuery = false str.CanTouch = false str.CastShadow = false
			str.Material = Enum.Material.Neon str.Color = Color3.fromRGB(255, 220, 140)
			str.Parent = PFX.folder()
			Debris:AddItem(str, dur + 0.2)
			task.spawn(function()
				local t0 = os.clock()
				while str.Parent and r.Parent and vr.Parent and os.clock() - t0 < dur do
					local p0, p1 = r.Position, vr.Position
					local L = (p1 - p0).Magnitude
					local wob = math.sin(os.clock() * 40) * 0.06
					str.Size = Vector3.new(0.18 + math.abs(wob), 0.18, math.max(0.2, L))
					str.CFrame = CFrame.lookAt((p0 + p1) / 2, p1)
					task.wait()
				end
				if str.Parent then str:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("TWANG! you're strung to them: don't let your friends touch the string") end
	elseif kind == "banjoMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whip", pos, 0.5) end
	elseif kind == "twang" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1.4) sound("Whip", pos, 1) burst(pos, Color3.fromRGB(255, 220, 140), 14, 14, 0.35) end
	elseif kind == "banjoOff" then
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPBanjoString" then c:Destroy() end end
	elseif kind == "kayakRoll" then -- v169 Kayak Paddle: eskimo roll
		local char, pos, dir, T = a[1], a[2], a[3], a[4] or 0.28
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 1.2) sound("Splat", r, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < T + 0.05 do
					burst(r.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(120, 190, 255), 5, 6, 0.35)
					task.wait(0.04)
				end
			end)
			if char == player.Character then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then local o = hum.CameraOffset task.delay(T, function() if hum.Parent then hum.CameraOffset = o end end) end
			end
		end
	elseif kind == "kayakSplash" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.2) burst(pos, Color3.fromRGB(120, 190, 255), 18, 14, 0.4) end
	elseif kind == "snowballStart" then -- v170 Snow Cone: snowball effect
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("SnowHit", pos, 0.8)
			for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPSnowball" and c:GetAttribute("Owner") == (char and char.Name) then c:Destroy() end end
			local b = Instance.new("Part")
			b.Name = "SOPSnowball" b:SetAttribute("Owner", char and char.Name or "")
			b.Shape = Enum.PartType.Ball b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
			b.Material = Enum.Material.Snow b.Color = Color3.fromRGB(245, 250, 255) b.Transparency = 0.15
			b.Size = Vector3.new(3, 3, 3) b.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0))
			b.Parent = PFX.folder()
			Debris:AddItem(b, 4)
		end
	elseif kind == "snowballAt" then
		local char, c, r = a[1], a[2], a[3] or 1.5
		if typeof(c) == "Vector3" then
			for _, b in ipairs(PFX.folder():GetChildren()) do
				if b.Name == "SOPSnowball" and b:GetAttribute("Owner") == (char and char.Name) then
					local tw = game:GetService("TweenService"):Create(b, TweenInfo.new(0.13, Enum.EasingStyle.Linear), { CFrame = CFrame.new(c) * CFrame.Angles(os.clock() * 5, 0, 0), Size = Vector3.new(r * 2, r * 2, r * 2) })
					tw:Play()
				end
			end
			burst(c - Vector3.new(0, r * 0.9, 0), Color3.fromRGB(240, 248, 255), 3, 5, 0.3)
		end
	elseif kind == "snowballGot" then
		local char, victim, c = a[1], a[2], a[3]
		if typeof(c) == "Vector3" then sound("SnowHit", c, 1.2) burst(c, Color3.fromRGB(240, 248, 255), 14, 10, 0.4) end
		if victim == player.Character then flashNote("SCOOPED UP in a snowball!") end
	elseif kind == "snowballBurst" then
		local char, c, r = a[1], a[2], a[3] or 2
		for _, b in ipairs(PFX.folder():GetChildren()) do if b.Name == "SOPSnowball" and b:GetAttribute("Owner") == (char and char.Name) then b:Destroy() end end
		if typeof(c) == "Vector3" then
			sound("Boom", c, 0.8) sound("SnowHit", c, 1)
			ringFx(c - Vector3.new(0, r * 0.8, 0), Color3.fromRGB(230, 245, 255), 1, r + 7, 0.4)
			for k = 0, 2 do burst(c + Vector3.new(0, k, 0), Color3.fromRGB(245, 250, 255), 22, 20, 0.6) end
		end
	elseif kind == "traffic" then -- v170 Traffic Light
		local m, pos, phase, R = a[1], a[2], a[3], a[4] or 18
		if typeof(pos) == "Vector3" then
			local col = phase == "green" and Color3.fromRGB(60, 230, 90) or (phase == "red" and Color3.fromRGB(255, 50, 40) or Color3.fromRGB(255, 210, 40))
			ringFx(pos + Vector3.new(0, 0.3, 0), col, R * 0.9, R, 0.5)
			sound(phase == "red" and "Pan" or "Zap", pos, phase == "red" and 0.6 or 0.4)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R and m and m:GetAttribute("OwnerName") ~= player.Name then
				flashNote(phase == "green" and "GREEN LIGHT: GO GO GO!" or (phase == "red" and "RED LIGHT: STOP!" or "YELLOW..."))
			end
		end
	elseif kind == "roquetSwing" then -- v170 Croquet Mallet
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.9) burst(pos, Color3.fromRGB(80, 140, 240), 5, 6, 0.3) end
	elseif kind == "roquetClack" then
		local A, B, pos, n = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then
			sound("BatHit", pos, 1 + n * 0.1)
			burst(pos, Color3.fromRGB(255, 255, 255), 12, 12, 0.35)
			local g = Instance.new("Part") g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.Transparency = 1 g.Size = Vector3.new(0.2, 0.2, 0.2) g.CFrame = CFrame.new(pos) g.Parent = PFX.folder()
			local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(110, 34) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = ("CLACK x%d"):format(n + 1)
			tl.TextColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
			bb.Adornee = g bb.Parent = g
			Debris:AddItem(g, 1)
		end
	elseif kind == "fortuneTold" then -- v170 Fortune Cookie
		local char, victim, dir, T = a[1], a[2], a[3], a[4] or 3
		local head = victim and victim:FindFirstChild("Head")
		if head and typeof(dir) == "Vector3" then
			sound("Pickup", head, 0.8)
			local arrow = Instance.new("Part")
			arrow.Name = "SOPFortuneArrow"
			arrow.Anchored = true arrow.CanCollide = false arrow.CanQuery = false arrow.CanTouch = false arrow.CastShadow = false
			arrow.Material = Enum.Material.Neon arrow.Color = Color3.fromRGB(255, 200, 60)
			arrow.Size = Vector3.new(0.5, 0.3, 3)
			arrow.Parent = PFX.folder()
			local tip = Instance.new("WedgePart")
			tip.Anchored = true tip.CanCollide = false tip.CanQuery = false tip.CanTouch = false tip.CastShadow = false
			tip.Material = Enum.Material.Neon tip.Color = Color3.fromRGB(255, 200, 60) tip.Size = Vector3.new(0.3, 1.4, 1.2)
			tip.Parent = arrow
			Debris:AddItem(arrow, T)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(150, 36) g.StudsOffset = Vector3.new(0, 4.4, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "YOUR FUTURE..."
			tl.TextColor3 = Color3.fromRGB(255, 220, 120) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, T)
			task.spawn(function()
				local t0 = os.clock()
				while arrow.Parent and head.Parent and os.clock() - t0 < T do
					local c = head.Position + Vector3.new(0, 3, 0) + Vector3.new(0, math.sin(os.clock() * 6) * 0.2, 0)
					arrow.CFrame = CFrame.lookAt(c, c + dir)
					tip.CFrame = CFrame.lookAt(c + dir * 2.1, c + dir * 3) * CFrame.Angles(0, 0, math.pi / 2) * CFrame.Angles(math.pi, 0, 0)
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("YOUR FUTURE: you'll fly the way the arrow points in 3 s!") end
	elseif kind == "fortuneCome" then
		local victim, pos, dir = a[1], a[2], a[3]
		for _, c in ipairs(PFX.folder():GetChildren()) do if c.Name == "SOPFortuneArrow" then c:Destroy() end end
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.1) burst(pos, Color3.fromRGB(255, 210, 90), 18, 16, 0.4) end
	elseif kind == "fortuneMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 180, 90), 8, 6, 0.3) end
	elseif kind == "metronomeOn" then -- v170 Metronome: the pendulum
		local m, pos, f, arcDeg, period, R, dur = a[1], a[2], a[3], a[4] or 70, a[5] or 1.6, a[6] or 11, a[7] or 8
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			local arm = Instance.new("Part")
			arm.Name = "SOPPendulum"
			arm.Anchored = true arm.CanCollide = false arm.CanQuery = false arm.CanTouch = false
			arm.Material = Enum.Material.Metal arm.Color = Color3.fromRGB(200, 200, 210)
			arm.Size = Vector3.new(0.4, 0.4, R)
			arm.Parent = PFX.folder()
			local bob = Instance.new("Part")
			bob.Anchored = true bob.CanCollide = false bob.CanQuery = false bob.CanTouch = false
			bob.Material = Enum.Material.Metal bob.Color = Color3.fromRGB(220, 170, 60)
			bob.Size = Vector3.new(1.8, 1.8, 1.4)
			bob.Parent = arm
			Debris:AddItem(arm, dur + 0.2)
			local right = Vector3.new(-f.Z, 0, f.X)
			local A = math.rad(arcDeg)
			local w = math.pi * 2 / period
			local base = pos + Vector3.new(0, 1.6, 0)
			task.spawn(function()
				local t0 = os.clock()
				while arm.Parent and os.clock() - t0 < dur do
					local ang = A * math.sin((os.clock() - t0) * w)
					local d = f * math.cos(ang) + right * math.sin(ang)
					arm.CFrame = CFrame.lookAt(base + d * R / 2, base + d * R)
					bob.CFrame = CFrame.lookAt(base + d * (R - 0.6), base + d * R)
					task.wait()
				end
				if arm.Parent then arm:Destroy() end
			end)
			sound("Pan", pos, 0.5)
		end
	elseif kind == "metronomeTick" then
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pan", pos, 0.35) end
	elseif kind == "simonOn" then -- v172 Microphone: Simon says
		local char, R = a[1], a[2] or 20
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Squeak", r, 0.8) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 255, 255), 1, R, 0.5) end
	elseif kind == "simonSays" then
		local char, pos, cmd, R = a[1], a[2], a[3] or "HOP", a[4] or 20
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Pow", head, 0.6)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(220, 46) g.StudsOffset = Vector3.new(0, 3.4, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SIMON SAYS: " .. tostring(cmd) .. "!"
			tl.TextColor3 = Color3.fromRGB(255, 240, 120) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 1)
		end
		if typeof(pos) == "Vector3" then ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 240, 120), 1, R, 0.35) end
		local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if me and char ~= player.Character and typeof(pos) == "Vector3" and (me.Position - pos).Magnitude <= R then flashNote("SIMON SAYS: " .. tostring(cmd) .. "!") end
	elseif kind == "simonObey" then
		local victim, pos, cmd = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 240, 120), 8, 8, 0.3) sound(cmd == "HOP" and "Boing" or "Whoosh", pos, 0.7) end
	elseif kind == "hoverOn" then -- v172 Hoverboard
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Zap", r, 0.8)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Hoverboard")
			if tpl then
				local hb = tpl:Clone()
				local parts = {}
				for _, q in ipairs(hb:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() hb:ScaleTo(4.4) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 3, 0)
				hb:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				hb.Name = "SOPHoverboard"
				hb.Parent = char
				Debris:AddItem(hb, dur)
			end
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and char:FindFirstChild("SOPHoverboard") and os.clock() - t0 < dur do
					burst(r.Position - Vector3.new(0, 3.4, 0), Color3.fromRGB(90, 230, 255), 2, 3, 0.3)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("HOVER! you keep your height for 6 s: glide across the gap") end
	elseif kind == "hoverOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPHoverboard" then c:Destroy() end end end
	elseif kind == "hoverZap" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 1.1) burst(pos, Color3.fromRGB(90, 230, 255), 14, 12, 0.35) end
	elseif kind == "sledGot" then -- v172 Sled
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 248, 255), 14, 10, 0.4) end
		if victim == player.Character then flashNote("ALL ABOARD the sled!") end
	elseif kind == "sledFling" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(240, 248, 255), 18, 16, 0.45) end
	elseif kind == "longShotOn" then -- v172 Telescope
		local m, owner, dur = a[1], a[2], a[3] or 10
		if m and m.Parent then sound("PowerUp", m:GetPivot().Position, 0.8) burst(m:GetPivot().Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 230, 140), 14, 8, 0.4) end
		if owner == player.Character then flashNote("LONG SHOT! the farther your hit lands, the harder it knocks (10 s)") end
	elseif kind == "fuseOn" then -- v172 Dynamite: fuse chase
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Fuse", pos, 1) end
		if victim == player.Character then flashNote("A LIT FUSE IS CHASING YOU! RUN!") end
	elseif kind == "fuseAt" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then
			burst(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 200, 60), 4, 6, 0.25)
			burst(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(70, 60, 55), 2, 2, 0.35)
		end
	elseif kind == "fuseBoom" then
		local char, pos, R = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.1)
			ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 140, 40), 1, R + 2, 0.4)
			for k = 0, 2 do burst(pos + Vector3.new(0, 1 + k * 1.4, 0), k == 0 and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 110, 40), 22, 22, 0.6) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 8 then shake(0.9, 0.3) end
		end
	elseif kind == "fuseFizzle" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Fuse", pos, 0.4) burst(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(120, 120, 120), 10, 5, 0.4) end
	elseif kind == "genieOn" then -- v173 Magic Lamp: genie's puppet
		local char, victim, dur = a[1], a[2], a[3] or 3
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Warp", r, 0.9) burst(r.Position + r.CFrame.LookVector * 1.5, Color3.fromRGB(170, 110, 255), 22, 10, 0.6) end
		if vr then
			task.spawn(function()
				-- v174 polish: a little genie (glowing head + smoky tail) floats over your shoulder with a magic beam to the puppet
				local genie = Instance.new("Model") genie.Name = "SOPGenieFx"
				local function ball(d, c, tr)
					local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(d, d, d) p.Material = Enum.Material.Neon p.Color = c
					p.Transparency = tr p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Parent = genie
					return p
				end
				local head = ball(1.3, Color3.fromRGB(110, 170, 255), 0)
				local tail = { ball(1.5, Color3.fromRGB(150, 100, 240), 0.25), ball(1.1, Color3.fromRGB(170, 110, 255), 0.4), ball(0.7, Color3.fromRGB(190, 130, 255), 0.55) }
				local a0 = Instance.new("Attachment") a0.Parent = head
				local a1 = Instance.new("Attachment") a1.Parent = vr
				local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.5 bm.Width1 = 1.2 bm.LightEmission = 1 bm.FaceCamera = true
				bm.Color = ColorSequence.new(Color3.fromRGB(120, 200, 255), Color3.fromRGB(190, 120, 255)) bm.Transparency = NumberSequence.new(0.2, 0.5) bm.Parent = head
				genie.Parent = workspace
				Debris:AddItem(genie, dur + 0.5) Debris:AddItem(a1, dur + 0.5)
				local t0 = os.clock()
				while vr.Parent and (victim:GetAttribute("SOPPuppetUntil") or 0) > os.clock() and os.clock() - t0 < dur + 0.2 do
					local t = os.clock() - t0
					local base = (r and r.Parent) and (r.CFrame * CFrame.new(1.8, 2.4 + math.sin(t * 4) * 0.25, 0.6)).Position or vr.Position + Vector3.new(0, 4, 0)
					head.CFrame = CFrame.new(base + Vector3.new(0, 1.3, 0))
					for k, q in ipairs(tail) do q.CFrame = CFrame.new(base + Vector3.new(math.sin(t * 6 + k) * 0.2 * k, 0.5 - k * 0.75, math.cos(t * 6 + k) * 0.2 * k)) end
					if math.random() < 0.35 then burst(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(170, 110, 255), 3, 3, 0.45) end
					task.wait()
				end
				genie:Destroy() a1:Destroy()
			end)
		end
		if victim == player.Character then flashNote("THE GENIE HAS YOU! you're a puppet for 3 s")
		elseif char == player.Character then flashNote("GENIE'S PUPPET! turn to carry them over the void") end
	elseif kind == "genieDrop" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.8) burst(pos, Color3.fromRGB(170, 110, 255), 16, 10, 0.5) end
	elseif kind == "genieMiss" or kind == "hulaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "streakOn" then -- v173 Horseshoe: lucky streak
		local char, dur = a[1], a[2] or 10
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("PowerUp", r, 1.1)
			ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 60), 1, 8, 0.4)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local n = char:GetAttribute("SOPStreak") or 0
					if n > 0 then burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 210, 60), math.min(6, n), 4, 0.35) end
					task.wait(0.2)
				end
			end)
		end
		if char == player.Character then flashNote("LUCKY STREAK! every hit in a row knocks harder (10 s)") end
	elseif kind == "streakHit" then
		local char, pos, n = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 1 + math.min(n, 5) * 0.12)
			burst(pos, Color3.fromRGB(255, 210, 60), 8 + n * 3, 10 + n * 2, 0.4)
			local head = char and char:FindFirstChild("Head")
			if head and n >= 2 then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(160, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 120
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "STREAK x" .. tostring(n)
				tl.TextColor3 = Color3.fromRGB(255, 215, 70) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 0.8)
			end
		end
	elseif kind == "streakLost" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 150, 150), 10, 6, 0.4) end
		if char == player.Character then flashNote("streak broken!") end
	elseif kind == "tridentOut" or kind == "tridentBack" then -- v173 Trident: throw & recall
		local char, p1, p2, T = a[1], a[2], a[3], a[4]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local from, to, dur
		if kind == "tridentOut" then from, to, dur = p1, p2, T or 0.45 else from, to, dur = p1, nil, p2 or 0.35 end
		if typeof(from) == "Vector3" then
			sound("Whoosh", from, kind == "tridentOut" and 1 or 1.3)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Trident")
			local tr = tpl and tpl:Clone()
			if tr then
				pcall(function() tr:ScaleTo(3.2) end)
				for _, q in ipairs(tr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				for _, c in ipairs(workspace:GetChildren()) do if c.Name == "SOPTridentFx" and c:GetAttribute("Owner") == (char and char.Name or "") then c:Destroy() end end
				tr.Name = "SOPTridentFx"
				tr:SetAttribute("Owner", char and char.Name or "")
				tr.Parent = workspace
				task.spawn(function()
					local t0 = os.clock()
					while tr.Parent do
						local goal = to or (r and r.Parent and r.Position) or from
						local k = math.clamp((os.clock() - t0) / dur, 0, 1)
						local pos = from:Lerp(goal, k)
						local dir = (kind == "tridentOut") and (goal - from) or (from - goal)
						dir = Vector3.new(dir.X, 0, dir.Z)
						if dir.Magnitude < 0.1 then dir = Vector3.new(0, 0, -1) end
						tr:PivotTo(CFrame.lookAt(pos, pos + dir.Unit) * CFrame.Angles(-math.pi / 2, 0, 0))
						if math.random() < 0.6 then burst(pos, Color3.fromRGB(80, 220, 200), 2, 3, 0.35) end
						if k >= 1 then
							if kind == "tridentOut" then
								burst(goal, Color3.fromRGB(140, 230, 255), 16, 10, 0.4)
								ringFx(goal - Vector3.new(0, 1.4, 0), Color3.fromRGB(80, 220, 200), 0.5, 4, 0.3)
								Debris:AddItem(tr, 2.6)
							else
								tr:Destroy()
							end
							break
						end
						task.wait()
					end
				end)
			end
		end
		if kind == "tridentBack" and char == player.Character then flashNote("RECALL!") end
	elseif kind == "tridentDrag" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Splat", pos, 1.1) burst(pos, Color3.fromRGB(80, 220, 200), 16, 14, 0.45) end
	elseif kind == "bankOn" then -- v173 Stopwatch: time bank
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Squeak", r, 1.4)
			ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(220, 225, 235), 1, 7, 0.4)
			task.spawn(function()
				local t0 = os.clock()
				local last = -1
				-- v174 polish: a countdown over your head so everyone can see when the bank pays out
				local hd = char:FindFirstChild("Head")
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 44) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(240, 245, 255)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				if hd then g.Adornee = hd g.Parent = hd end
				Debris:AddItem(g, dur + 0.3)
				while r.Parent and os.clock() - t0 < dur do
					local s = math.floor(os.clock() - t0)
					if s ~= last then
						last = s
						sound("HitMarker", r, 1.6)
						burst(r.Position + Vector3.new(0, 3, 0), Color3.fromRGB(230, 235, 245), 4, 3, 0.3)
						tl.Text = "DING IN " .. tostring(math.max(1, math.ceil(dur - s)))
					end
					task.wait(0.1)
				end
				g:Destroy()
			end)
		end
		if char == player.Character then flashNote("TIME BANK! your hits are saved up... until the DING (6 s)") end
	elseif kind == "bankTick" then
		local char, victim, pos, n = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 0.8)
			burst(pos, Color3.fromRGB(230, 235, 245), 6, 4, 0.3)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local g = head:FindFirstChild("SOPBankTag") or Instance.new("BillboardGui")
				g.Name = "SOPBankTag" g.Size = UDim2.fromOffset(150, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = g:FindFirstChild("T") or Instance.new("TextLabel")
				tl.Name = "T" tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BANKED x" .. tostring(n)
				tl.TextColor3 = Color3.fromRGB(235, 240, 250) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 7)
			end
		end
	elseif kind == "bankDing" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.4) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 255, 255), 1, 10, 0.35) end
		if char == player.Character then flashNote("DING! cash in") end
	elseif kind == "bankPay" then
		local victim, pos, n = a[1], a[2], a[3] or 1
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPBankTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2)
			for k = 1, math.min(n, 4) do burst(pos + Vector3.new(0, k * 0.6, 0), Color3.fromRGB(255, 240, 150), 12, 14 + k * 4, 0.5) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < 14 then shake(0.6, 0.25) end
		end
	elseif kind == "hulaOn" then -- v173 Hula Hoop: hula loop
		local char, victim, dur = a[1], a[2], a[3] or 4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Boing", vr, 1.2)
			for _, c in ipairs(victim:GetChildren()) do if c.Name == "SOPHulaFx" then c:Destroy() end end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Hula")
			local hp = tpl and tpl:Clone()
			if hp then
				local parts = {}
				for _, q in ipairs(hp:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() hp:ScaleTo(4.4) end)
				for _, q in ipairs(parts) do q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				hp.Name = "SOPHulaFx"
				hp.Parent = victim
				Debris:AddItem(hp, dur + 0.2)
				task.spawn(function()
					local t0 = os.clock()
					while hp.Parent and vr.Parent do
						local t = os.clock() - t0
						local off = Vector3.new(math.cos(t * 14) * 0.5, -0.6, math.sin(t * 14) * 0.5)
						hp:PivotTo(CFrame.new(vr.Position + off) * CFrame.Angles(math.sin(t * 14) * 0.18, t * 9, math.cos(t * 14) * 0.18))
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("HULA! you can't stop wobbling round (4 s)") end
	elseif kind == "hulaOff" then
		local victim = a[1]
		if victim then for _, c in ipairs(victim:GetChildren()) do if c.Name == "SOPHulaFx" then c:Destroy() end end end
	elseif kind == "rumbleOn" then -- v175 Didgeridoo: rumble
		local char, dur, R = a[1], a[2] or 4, a[3] or 14
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 0.45)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(200, 120, 60), 1, R, 0.45)
					sound("Drum", r, 0.4)
					local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					if me and (me.Position - r.Position).Magnitude <= R then shake(0.35, 0.3) end
					task.wait(0.6)
				end
			end)
		end
		if char == player.Character then flashNote("RUMBLE! the ground shakes everyone near you (4 s)") end
	elseif kind == "rumbleShake" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(150, 110, 80), 6, 6, 0.3) end
	elseif kind == "fetchOn" then -- v175 Trophy: fetch
		local char, from, spot, dur = a[1], a[2], a[3], a[4] or 2.5
		if typeof(from) == "Vector3" and typeof(spot) == "Vector3" then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Trophy")
			local tr = tpl and tpl:Clone()
			if tr then
				pcall(function() tr:ScaleTo(4) end)
				for _, q in ipairs(tr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				tr.Name = "SOPTrophyFx" tr.Parent = workspace
				Debris:AddItem(tr, dur + 0.8)
				task.spawn(function()
					local t0 = os.clock()
					while tr.Parent do
						local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
						local pos = from:Lerp(spot, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
						tr:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (os.clock() - t0) * 3, 0))
						if k >= 1 then
							if math.random() < 0.3 then burst(spot + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 80), 3, 4, 0.4) end
						end
						task.wait()
					end
				end)
			end
		end
		if char == player.Character then flashNote("FETCH! they can't resist the trophy") end
	elseif kind == "fetchRun" then
		local victim, spot = a[1], a[2]
		if victim == player.Character then flashNote("THE TROPHY! you HAVE to grab it!") end
	elseif kind == "scootOn" then -- v175 Scooter: momentum
		local char, dur = a[1], a[2] or 7
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.9)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Scooter")
			if tpl then
				local sc = tpl:Clone()
				local parts = {}
				for _, q in ipairs(sc:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() sc:ScaleTo(4.2) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				local lk = r.CFrame.LookVector
				local feet = r.Position - Vector3.new(0, 2.9, 0)
				sc:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(lk.X, 0, lk.Z + 1e-3)))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = q w.Parent = q end
				sc.Name = "SOPScooter" sc.Parent = char
				Debris:AddItem(sc, dur + 0.2)
			end
			task.spawn(function()
				while r.Parent and char:FindFirstChild("SOPScooter") do
					local m = char:GetAttribute("SOPScootMult") or 1
					if m > 1.3 then burst(r.Position - Vector3.new(0, 2.6, 0) - r.CFrame.LookVector * 1.5, Color3.fromRGB(230, 240, 255), math.floor(m * 2), 4, 0.25) end
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("MOMENTUM! you keep speeding up: ram them at top speed") end
	elseif kind == "scootOff" then
		local char = a[1]
		if char then for _, c in ipairs(char:GetChildren()) do if c.Name == "SOPScooter" then c:Destroy() end end end
	elseif kind == "scootRam" then
		local char, victim, pos, m = a[1], a[2], a[3], a[4] or 1
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.8 + m * 0.2) burst(pos, Color3.fromRGB(90, 210, 255), 10 + math.floor(m * 8), 12 + m * 6, 0.4) end
	elseif kind == "abacusOn" then -- v175 Abacus: line 'em up
		local char, pos, f, n = a[1], a[2], a[3], a[4] or 0
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("Chain", pos, 1.3)
			local cols = { Color3.fromRGB(230, 70, 60), Color3.fromRGB(255, 160, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 200, 90), Color3.fromRGB(70, 140, 255) }
			for k = 1, math.max(3, n) + 2 do
				burst(pos + f * (4.5 + (k - 1) * 2.8) - Vector3.new(0, 2, 0), cols[(k - 1) % #cols + 1], 6, 3, 0.6)
			end
			local wire = Instance.new("Part") wire.Anchored = true wire.CanCollide = false wire.CanQuery = false wire.CanTouch = false wire.Material = Enum.Material.Neon
			wire.Color = Color3.fromRGB(255, 220, 120) wire.Transparency = 0.3
			local L = 4.5 + math.max(3, n) * 2.8
			wire.Size = Vector3.new(0.15, 0.15, L)
			local mid = pos + f * (L / 2 + 1.5) - Vector3.new(0, 1, 0)
			wire.CFrame = CFrame.lookAt(mid, mid + f) wire.Parent = workspace
			Debris:AddItem(wire, 1.8)
		end
		if char == player.Character then flashNote("LINE 'EM UP! " .. tostring(n) .. " in a row") end
	elseif kind == "typeOn" then -- v175 Typewriter
		local m, pos, f, dur = a[1], a[2], a[3], a[4] or 6
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1.5) end
	elseif kind == "typeKey" then
		local m, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("HitMarker", pos, 1.5 + math.random() * 0.4)
			local letters = { "A", "S", "D", "F", "J", "K", "L", "Q", "W", "E", "R", "T", "Y", "!" }
			local p = Instance.new("Part") p.Size = Vector3.new(0.9, 0.9, 0.2) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Transparency = 1
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromScale(3, 3) g.AlwaysOnTop = false g.LightInfluence = 0
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = letters[math.random(1, #letters)]
			tl.TextColor3 = Color3.fromRGB(30, 30, 30) tl.TextStrokeColor3 = Color3.fromRGB(255, 255, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Arcade tl.Parent = g
			g.Parent = p p.Parent = workspace
			Debris:AddItem(p, 1)
			task.spawn(function()
				local t0 = os.clock()
				while p.Parent and os.clock() - t0 < 0.8 do
					p.CFrame = CFrame.new(pos + Vector3.new(0, 1.2, 0) + f * (os.clock() - t0) * 26)
					task.wait()
				end
				if p.Parent then p:Destroy() end
			end)
		end
	elseif kind == "typeHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 240, 240), 6, 6, 0.25) end
	elseif kind == "typeDing" then
		local m, pos, f, side, L = a[1], a[2], a[3], a[4], a[5] or 20
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" and typeof(side) == "Vector3" then
			sound("Pow", pos, 2) sound("Whoosh", pos, 1.3)
			for k = 1, 6 do burst(pos + f * (k * L / 6) - side * 2, Color3.fromRGB(255, 255, 255), 8, 14, 0.35) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < L + 6 then flashNote("DING!") end
		end
	elseif kind == "crownOn" then -- v176 Crown: crowned
		local char, king, dur = a[1], a[2], a[3] or 5
		local head = king and king:FindFirstChild("Head")
		if head then
			sound("PowerUp", head, 1.2)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Crown")
			local cr = tpl and tpl:Clone()
			if cr then
				local parts = {}
				for _, q in ipairs(cr:GetDescendants()) do if q:IsA("BasePart") then table.insert(parts, q) end end
				pcall(function() cr:ScaleTo(4.5) end)
				for _, q in ipairs(parts) do q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end
				cr:PivotTo(head.CFrame * CFrame.new(0, head.Size.Y * 0.5 - 0.05, 0))
				for _, q in ipairs(parts) do local w = Instance.new("WeldConstraint") w.Part0 = head w.Part1 = q w.Parent = q end
				cr.Name = "SOPCrownFx" cr.Parent = king
				Debris:AddItem(cr, dur + 0.3)
			end
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < dur do
					burst(head.Position + Vector3.new(0, 1.4, 0), Color3.fromRGB(255, 215, 70), 3, 3, 0.4)
					task.wait(0.15)
				end
			end)
		end
		if king == player.Character then flashNote("YOU'RE THE KING! ...everyone is coming to you")
		elseif char ~= player.Character then flashNote("ALL HAIL THE KING! you can't stay away") end
	elseif kind == "crownPop" then
		local king, pos, R = a[1], a[2], a[3] or 7
		if king then for _, c in ipairs(king:GetChildren()) do if c.Name == "SOPCrownFx" then c:Destroy() end end end
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.3)
			ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 215, 70), 1, R + 2, 0.4)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 225, 90), 30, 22, 0.6)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(220, 40, 60), 10, 18, 0.5)
		end
	elseif kind == "crownMiss" or kind == "pineMiss" or kind == "easelMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "dreamOn" then -- v176 Dreamcatcher
		local m, pos, R, dur = a[1], a[2], a[3] or 10, a[4] or 12
		if typeof(pos) == "Vector3" then
			sound("Warp", pos, 1.3)
			task.spawn(function()
				local t0 = os.clock()
				while m and m.Parent and os.clock() - t0 < dur do
					ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(170, 130, 255), R - 0.5, R, 0.6)
					burst(pos + Vector3.new(math.random() * 4 - 2, 2 + math.random() * 2, math.random() * 4 - 2), Color3.fromRGB(200, 170, 255), 2, 1, 0.8)
					task.wait(0.6)
				end
			end)
		end
	elseif kind == "dreamCatch" then
		local m, at, hub = a[1], a[2], a[3]
		if typeof(at) == "Vector3" then sound("Bubbles", at, 1.2) burst(at, Color3.fromRGB(200, 170, 255), 14, 8, 0.4) end
		if typeof(hub) == "Vector3" then ringFx(hub, Color3.fromRGB(220, 190, 255), 0.5, 3, 0.3) end
	elseif kind == "dreamFire" then
		local m, hub = a[1], a[2]
		if typeof(hub) == "Vector3" then sound("Whoosh", hub, 1.4) burst(hub, Color3.fromRGB(255, 220, 255), 12, 12, 0.35) end
	elseif kind == "pineToss" or kind == "starThrow" then -- v176 Pinecone / Shuriken in flight
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local star = kind == "starThrow"
			sound(star and "ArrowWhoosh" or "Throw", from, star and 1.3 or 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild(star and "Shuriken" or "Pinecone")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(star and 4 or 4.5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local to = vr.Parent and vr.Position or from
						local pos = from:Lerp(to, k) + Vector3.new(0, star and 0 or math.sin(k * math.pi) * 4, 0)
						pr:PivotTo(CFrame.new(pos) * CFrame.Angles(star and 0 or (os.clock() - t0) * 12, (os.clock() - t0) * (star and 30 or 6), 0))
						if star and math.random() < 0.5 then burst(pos, Color3.fromRGB(220, 225, 240), 1, 1, 0.2) end
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "pineBurst" then
		local victim, pos, n = a[1], a[2], a[3] or 0
		if typeof(pos) == "Vector3" then sound("Punch", pos, 0.9) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 100, 55), 18, 14, 0.45) end
	elseif kind == "pineSeed" then
		local from, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local s = Instance.new("Part") s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.6, 0.6, 0.6) s.Color = Color3.fromRGB(120, 75, 40) s.Material = Enum.Material.Wood
			s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.Parent = workspace
			Debris:AddItem(s, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent do
					local k = math.clamp((os.clock() - t0) / 0.2, 0, 1)
					s.CFrame = CFrame.new(from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 2.5 + 1, 0))
					if k >= 1 then burst(s.Position, Color3.fromRGB(150, 100, 55), 8, 8, 0.3) s:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "starMiss" then
		local char, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("ArrowWhoosh", pos, 1.2) end
		if char == player.Character then flashNote("nobody in front of you") end
	elseif kind == "ninjaPoof" then
		local char, from, to = a[1], a[2], a[3]
		for _, p in ipairs({ from, to }) do
			if typeof(p) == "Vector3" then burst(p, Color3.fromRGB(60, 60, 70), 26, 8, 0.6) burst(p, Color3.fromRGB(200, 200, 210), 10, 6, 0.5) end
		end
		if typeof(to) == "Vector3" then sound("Warp", to, 1.5) end
		if char == player.Character then flashNote("NINJA STEP! backstab them now (2.5 s)") end
	elseif kind == "backstab" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("SwordHit", pos, 0.8)
			burst(pos, Color3.fromRGB(255, 60, 60), 20, 18, 0.4)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(180, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BACKSTAB!"
				tl.TextColor3 = Color3.fromRGB(255, 80, 80) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, 0.9)
			end
		end
	elseif kind == "numbersOn" then -- v176 Easel: paint by numbers
		local m, owner, list, dur = a[1], a[2], a[3], a[4] or 10
		local cols = { Color3.fromRGB(255, 90, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 200, 255) }
		if typeof(list) == "table" then
			for k, v in ipairs(list) do
				local head = typeof(v) == "Instance" and v:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Name = "SOPNumberTag" g.Size = UDim2.fromOffset(70, 70) g.StudsOffset = Vector3.new(0, 3.4, 0) g.AlwaysOnTop = true g.MaxDistance = 200
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = tostring(k)
					tl.TextColor3 = cols[k] or Color3.new(1, 1, 1) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Cartoon tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, dur + 0.2)
					burst(head.Position + Vector3.new(0, 2.5, 0), cols[k] or Color3.new(1, 1, 1), 12, 6, 0.5)
				end
			end
		end
		if m and m.Parent then sound("PowerUp", m:GetPivot().Position, 1.3) end
		if owner == player.Character then flashNote("PAINT BY NUMBERS! hit 1, then 2, then 3 for bigger and bigger knocks") end
	elseif kind == "numbersHit" then
		local owner, victim, pos, n = a[1], a[2], a[3], a[4] or 1
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("HitMarker", pos, 1 + n * 0.2)
			local cols = { Color3.fromRGB(255, 90, 80), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 200, 255) }
			burst(pos, cols[n] or Color3.new(1, 1, 1), 18 + n * 6, 14 + n * 4, 0.5)
		end
	elseif kind == "numbersDone" then
		local owner, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("PowerUp", pos, 1.5) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 255, 255), 30, 18, 0.6) end
		if owner == player.Character then flashNote("MASTERPIECE!") end
	elseif kind == "numbersOff" then
		local owner = a[1]
		for _, pl in ipairs(game:GetService("Players"):GetPlayers()) do
			local h = pl.Character and pl.Character:FindFirstChild("Head")
			local tag = h and h:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end
		end
		local bots = workspace:FindFirstChild("Bots")
		if bots then for _, b in ipairs(bots:GetChildren()) do local h = b:FindFirstChild("Head") local tag = h and h:FindFirstChild("SOPNumberTag") if tag then tag:Destroy() end end end
	elseif kind == "polarityOn" then -- v178 Raygun: polarity
		local char, A, B = a[1], a[2], a[3]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 1.2) end
		for k, m in ipairs({ A, B }) do
			local hr = typeof(m) == "Instance" and m:FindFirstChild("Head")
			if hr then
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(60, 60) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = k == 1 and "+" or "-"
				tl.TextColor3 = k == 1 and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(80, 160, 255) tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = hr g.Parent = hr
				Debris:AddItem(g, 1.8)
				if r then
					local a0 = Instance.new("Attachment") a0.Parent = r
					local a1 = Instance.new("Attachment") a1.Parent = hr
					local bm = Instance.new("Beam") bm.Attachment0 = a0 bm.Attachment1 = a1 bm.Width0 = 0.3 bm.Width1 = 0.3 bm.LightEmission = 1 bm.FaceCamera = true
					bm.Color = ColorSequence.new(Color3.fromRGB(90, 255, 140)) bm.Parent = r
					Debris:AddItem(bm, 0.3) Debris:AddItem(a0, 0.3) Debris:AddItem(a1, 0.3)
				end
			end
		end
	elseif kind == "polarityClonk" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then
			sound("Pow", pos, 0.8) sound("Zap", pos, 0.7)
			burst(pos, Color3.fromRGB(255, 90, 90), 14, 16, 0.4) burst(pos, Color3.fromRGB(90, 160, 255), 14, 16, 0.4)
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(90, 255, 140), 0.5, 6, 0.3)
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < 12 then shake(0.6, 0.25) end
		end
	elseif kind == "rayMiss" or kind == "congaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "flurryOn" then -- v178 Nunchucks
		local char, dur = a[1], a[2] or 1.6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local ang = (os.clock() - t0) * 25
					burst(r.Position + Vector3.new(math.cos(ang) * 3, 0.5, math.sin(ang) * 3), Color3.fromRGB(240, 240, 240), 2, 3, 0.2)
					sound("Whip", r, 1.3 + math.random() * 0.3)
					task.wait(0.1)
				end
			end)
		end
		if char == player.Character then flashNote("FLURRY!") end
	elseif kind == "flurryHit" then
		local char, victim, pos, last = a[1], a[2], a[3], a[4]
		if typeof(pos) == "Vector3" then
			sound("Punch", pos, last and 0.8 or 1.4)
			burst(pos, last and Color3.fromRGB(255, 220, 90) or Color3.fromRGB(255, 255, 255), last and 22 or 5, last and 18 or 6, 0.3)
		end
	elseif kind == "crescOn" then -- v178 Violin: crescendo
		local char, dur, R = a[1], a[2] or 4, a[3] or 14
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					local k = (os.clock() - t0) / dur
					sound("Drum", r, 0.8 + k * 0.8)
					ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 120 + k * 100, 200 - k * 120), 1, R, 0.5)
					local notes = math.floor(2 + k * 8)
					for _ = 1, notes do burst(r.Position + Vector3.new(math.random() * 6 - 3, 2 + math.random() * 2, math.random() * 6 - 3), Color3.fromRGB(255, 200, 120), 1, 2, 0.6) end
					task.wait(0.4)
				end
			end)
		end
		if char == player.Character then flashNote("CRESCENDO! the longer they listen, the bigger the finish") end
	elseif kind == "crescFinale" then
		local char, pos, R = a[1], a[2], a[3] or 14
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.4) sound("Pow", pos, 1.2)
			ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 230, 120), 1, R + 4, 0.45)
			for k = 0, 2 do burst(pos + Vector3.new(0, 1 + k, 0), Color3.fromRGB(255, 210, 120), 20, 20, 0.6) end
			local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if me and (me.Position - pos).Magnitude < R + 6 then shake(0.8, 0.3) end
		end
	elseif kind == "compassOn" then -- v178 Compass: off course
		local char, pos, R, n = a[1], a[2], a[3] or 16, a[4] or 0
		if typeof(pos) == "Vector3" then sound("Warp", pos, 0.9) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(230, 190, 90), 1, R, 0.5) end
		if char == player.Character then flashNote("OFF COURSE! hits on them go sideways for 6 s") end
	elseif kind == "compassMark" then
		local victim, dur = a[1], a[2] or 6
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPCompassTag" g.Size = UDim2.fromOffset(56, 56) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "?" tl.TextColor3 = Color3.fromRGB(240, 200, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do tl.Rotation = (os.clock() - t0) * 360 task.wait() end
			end)
		end
		if victim == player.Character then flashNote("you're OFF COURSE: hits on you go sideways (6 s)") end
	elseif kind == "offCourse" then
		local victim, pos, f = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" then
			sound("Warp", pos, 1.6)
			for k = 1, 4 do burst(pos + f * k * 1.2, Color3.fromRGB(240, 200, 90), 3, 2, 0.3) end
		end
	elseif kind == "congaOn" then -- v178 Pineapple: conga
		local char, models, dur = a[1], a[2], a[3] or 4
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 1.1)
			task.spawn(function()
				local t0 = os.clock()
				local beat = 0
				while r.Parent and os.clock() - t0 < dur do
					beat += 1
					sound("Drum", r, beat % 3 == 0 and 1.4 or 1)
					burst(r.Position + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 210, 60), 3, 4, 0.4)
					if typeof(models) == "table" then
						for _, m in ipairs(models) do
							local mr = typeof(m) == "Instance" and m:FindFirstChild("HumanoidRootPart")
							if mr then burst(mr.Position + Vector3.new(0, 2.5, 0), beat % 2 == 0 and Color3.fromRGB(255, 120, 60) or Color3.fromRGB(80, 220, 120), 2, 3, 0.3) end
						end
					end
					task.wait(0.35)
				end
			end)
		end
		if typeof(models) == "table" then for _, m in ipairs(models) do if m == player.Character then flashNote("CONGA! you can't stop following them (4 s)") end end end
		if char == player.Character then flashNote("CONGA! lead them where you want") end
	elseif kind == "congaOff" then
		local char = a[1]
	elseif kind == "breathOn" then -- v179 Snorkel: hold your breath
		local char, models, dur = a[1], a[2], a[3] or 5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Bubbles", r, 0.8) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(60, 170, 255), 1, 14, 0.5) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				local head = typeof(m) == "Instance" and m:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Name = "SOPBreathTag" g.Size = UDim2.fromOffset(150, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "NO JUMPING!" tl.TextColor3 = Color3.fromRGB(120, 200, 255)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, dur)
					task.spawn(function()
						local t0 = os.clock()
						while g.Parent and os.clock() - t0 < dur do burst(head.Position + Vector3.new(0, 0.8, 0), Color3.fromRGB(180, 225, 255), 1, 2, 0.6) task.wait(0.3) end
					end)
				end
				if m == player.Character then flashNote("HOLD YOUR BREATH! don't jump for 5 s") end
			end
		end
	elseif kind == "breathDunk" then
		local victim, pos = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPBreathTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then sound("Splat", pos, 0.8) sound("Bubbles", pos, 1.2) burst(pos, Color3.fromRGB(80, 180, 255), 26, 16, 0.5) end
		if victim == player.Character then flashNote("DUNKED! you jumped") end
	elseif kind == "breathOff" then
		local char = a[1]
	elseif kind == "hammockIn" then -- v179 Hammock
		local m, victim, pos, rock = a[1], a[2], a[3], a[4] or 2
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.7) end
		local head = victim and victim:FindFirstChild("Head")
		if head then
			task.spawn(function()
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < rock do
					burst(head.Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(200, 220, 255), 1, 1, 0.8)
					task.wait(0.4)
				end
			end)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(90, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "zzz" tl.TextColor3 = Color3.fromRGB(220, 230, 255)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.Cartoon tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, rock)
		end
		if victim == player.Character then flashNote("rock-a-bye... (you're stuck in the hammock)") end
	elseif kind == "hammockFlip" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) sound("Boing", pos, 1.3) burst(pos, Color3.fromRGB(240, 220, 160), 18, 16, 0.45) end
	elseif kind == "mirrorOn" then -- v179 Joystick: mirror mode
		local char, c, R, moved = a[1], a[2], a[3] or 16, a[4]
		if typeof(c) == "Vector3" then
			sound("Warp", c, 1.2)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 80, 80), 1, R, 0.35)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(80, 160, 255), R, 1, 0.35)
		end
		if typeof(moved) == "table" then
			for _, mv in ipairs(moved) do
				if typeof(mv) == "table" and typeof(mv.a) == "Vector3" and typeof(mv.b) == "Vector3" then
					burst(mv.a, Color3.fromRGB(255, 80, 80), 14, 6, 0.4)
					burst(mv.b, Color3.fromRGB(80, 160, 255), 14, 6, 0.4)
					for k = 1, 5 do burst(mv.a:Lerp(mv.b, k / 6), Color3.fromRGB(255, 255, 255), 1, 1, 0.3) end
				end
				if typeof(mv) == "table" and mv.m == player.Character then flashNote("MIRROR MODE! you got flipped") end
			end
		end
	elseif kind == "nutsToss" then -- v179 Acorn
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 4
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1.1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Acorn")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local pos = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						pr:PivotTo(CFrame.new(pos) * CFrame.Angles((os.clock() - t0) * 10, 0, 0))
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			-- the squirrel: a little brown critter that scurries after them
			task.delay(T, function()
				if not vr.Parent then return end
				-- v180: a proper little squirrel (body, head, ears, eyes, nose, big curled tail), facing the one it chases
				local sq = Instance.new("Model") sq.Name = "SOPSquirrel"
				local BR, LB, DK = Color3.fromRGB(150, 90, 45), Color3.fromRGB(190, 125, 70), Color3.fromRGB(30, 22, 18)
				local bits = {} -- { part, offset CFrame in the squirrel's own frame (facing -Z) }
				local function bit(shape, size, color, off)
					local q = Instance.new("Part") q.Shape = shape q.Size = size q.Color = color
					q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false q.Material = Enum.Material.SmoothPlastic q.Parent = sq
					table.insert(bits, { q, off })
				end
				bit(Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), BR, CFrame.new(0, 0.55, 0))
				bit(Enum.PartType.Ball, Vector3.new(0.8, 0.8, 0.8), BR, CFrame.new(0, 1.1, -0.55))
				bit(Enum.PartType.Ball, Vector3.new(0.6, 0.6, 0.6), LB, CFrame.new(0, 0.45, -0.35))
				bit(Enum.PartType.Ball, Vector3.new(0.28, 0.28, 0.28), BR, CFrame.new(-0.25, 1.5, -0.5))
				bit(Enum.PartType.Ball, Vector3.new(0.28, 0.28, 0.28), BR, CFrame.new(0.25, 1.5, -0.5))
				bit(Enum.PartType.Ball, Vector3.new(0.16, 0.16, 0.16), DK, CFrame.new(-0.2, 1.2, -0.9))
				bit(Enum.PartType.Ball, Vector3.new(0.16, 0.16, 0.16), DK, CFrame.new(0.2, 1.2, -0.9))
				bit(Enum.PartType.Ball, Vector3.new(0.14, 0.14, 0.14), Color3.fromRGB(240, 120, 140), CFrame.new(0, 1.05, -0.95))
				bit(Enum.PartType.Ball, Vector3.new(0.9, 0.9, 0.9), LB, CFrame.new(0, 0.9, 0.75))
				bit(Enum.PartType.Ball, Vector3.new(0.95, 0.95, 0.95), LB, CFrame.new(0, 1.7, 0.85))
				bit(Enum.PartType.Ball, Vector3.new(0.7, 0.7, 0.7), BR, CFrame.new(0, 2.25, 0.55))
				sq.Parent = workspace
				Debris:AddItem(sq, dur + 0.3)
				local t0 = os.clock()
				while sq.Parent and vr.Parent and os.clock() - t0 < dur do
					local lk = vr.CFrame.LookVector
					local f = Vector3.new(lk.X, 0, lk.Z)
					f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
					local behind = vr.Position - f * 2.4 - Vector3.new(0, 3, 0)
					local hop = math.abs(math.sin((os.clock() - t0) * 12)) * 0.6
					local base = CFrame.lookAt(behind + Vector3.new(0, hop, 0), behind + Vector3.new(0, hop, 0) + f)
					for _, b in ipairs(bits) do b[1].CFrame = base * b[2] end
					task.wait()
				end
				if sq.Parent then sq:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("NUTS! a squirrel is after you") end
	elseif kind == "nutsNip" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 1.4) burst(pos - Vector3.new(0, 2.4, 0), Color3.fromRGB(150, 90, 45), 6, 6, 0.3) end
	elseif kind == "nutsMiss" or kind == "burgerMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "burgerLayer" then -- v179 Burger: stack attack
		local char, from, victim, k = a[1], a[2], a[3], a[4] or 1
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local cols = { Color3.fromRGB(215, 150, 70), Color3.fromRGB(110, 60, 35), Color3.fromRGB(255, 200, 50), Color3.fromRGB(220, 60, 50), Color3.fromRGB(90, 190, 70), Color3.fromRGB(225, 160, 80) }
			sound("Throw", from, 1 + k * 0.08)
			-- v180: the real burger layer flies (bun, patty, cheese, tomato, lettuce, top bun), spinning flat like a frisbee
			local names = { { "Burger_BunBottom" }, { "Burger_Patty" }, { "Burger_Cheese" }, { "Burger_Tomato" }, { "Burger_Lettuce" }, { "Burger_BunTop", "Burger_Seeds" } }
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Burger")
			local p = tpl and tpl:Clone()
			if p then
				local keep = {}
				for _, nm in ipairs(names[k] or names[1]) do keep[nm] = true end
				for _, q in ipairs(p:GetDescendants()) do if q:IsA("BasePart") and not keep[q.Name] then q:Destroy() end end
				pcall(function() p:ScaleTo(7) end)
				for _, q in ipairs(p:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
			else
				p = Instance.new("Model")
				local c = Instance.new("Part") c.Shape = Enum.PartType.Cylinder c.Size = Vector3.new(0.5, 2.2, 2.2) c.Color = cols[k] or cols[1]
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Material = Enum.Material.SmoothPlastic c.CFrame = CFrame.Angles(0, 0, math.pi / 2) c.Parent = p
			end
			p.Parent = workspace
			Debris:AddItem(p, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				local start = from + Vector3.new(0, 1, 0)
				while p.Parent do
					local kk = math.clamp((os.clock() - t0) / 0.15, 0, 1)
					local pos = start:Lerp(vr.Parent and vr.Position or start, kk) + Vector3.new(0, math.sin(kk * math.pi) * 1.5, 0)
					pcall(function() p:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (os.clock() - t0) * 25, 0)) end)
					if kk >= 1 then p:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "burgerHit" then
		local victim, pos, k, slam = a[1], a[2], a[3] or 1, a[4]
		if typeof(pos) == "Vector3" then
			sound(slam and "Pow" or "Splat", pos, slam and 0.9 or 1 + k * 0.1)
			burst(pos, slam and Color3.fromRGB(255, 220, 120) or Color3.fromRGB(230, 160, 80), slam and 26 or 6, slam and 18 or 6, 0.4)
		end
	elseif kind == "pianoOn" then -- v181 Piano: glissando keys on the floor
		local m, pos, dir, L, W, n = a[1], a[2], a[3], a[4] or 22, a[5] or 4, a[6] or 8
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			local f = Instance.new("Folder") f.Name = "SOPKeys"
			local kl = L / n
			local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude
			local ex = { } if typeof(m) == "Instance" then table.insert(ex, m) end
			for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
			rp.FilterDescendantsInstances = ex
			for k = 1, n do
				local c = pos + dir * ((k - 0.5) * kl)
				local hit = Workspace:Raycast(c + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), rp)
				local y = hit and hit.Position.Y or (pos.Y - 2.5)
				local key = Instance.new("Part") key.Name = "Key" .. k
				key.Size = Vector3.new(W * 2, 0.2, kl - 0.25)
				key.CFrame = CFrame.lookAt(Vector3.new(c.X, y + 0.12, c.Z), Vector3.new(c.X, y + 0.12, c.Z) + dir)
				key.Color = Color3.fromRGB(250, 248, 240) key.Material = Enum.Material.SmoothPlastic
				key.Anchored = true key.CanCollide = false key.CanQuery = false key.CanTouch = false key.CastShadow = false key.Transparency = 0.15
				key.Parent = f
				local bk = Instance.new("Part") bk.Name = "Seam"
				bk.Size = Vector3.new(W * 2, 0.24, 0.22)
				bk.CFrame = key.CFrame * CFrame.new(0, 0.02, kl / 2 - 0.1)
				bk.Color = Color3.fromRGB(30, 30, 36) bk.Material = Enum.Material.SmoothPlastic
				bk.Anchored = true bk.CanCollide = false bk.CanQuery = false bk.CanTouch = false bk.CastShadow = false
				bk.Parent = f
			end
			f.Parent = Workspace
			if typeof(m) == "Instance" then f:SetAttribute("PianoOf", m:GetFullName()) local o = Instance.new("ObjectValue") o.Name = "SOPKeysRef" o.Value = f o.Parent = m end
			Debris:AddItem(f, 9.5)
			sound("Drum", pos, 0.6)
		end
	elseif kind == "pianoKey" then
		local m, pos, dir, k = a[1], a[2], a[3], a[4] or 1
		local ref = typeof(m) == "Instance" and m:FindFirstChild("SOPKeysRef")
		local f = ref and ref.Value
		local key = f and f:FindFirstChild("Key" .. k)
		local cols = { Color3.fromRGB(240, 70, 70), Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 220, 60), Color3.fromRGB(90, 210, 90), Color3.fromRGB(70, 200, 230), Color3.fromRGB(70, 140, 255), Color3.fromRGB(150, 110, 255), Color3.fromRGB(255, 100, 200) }
		if key then
			key.Color = cols[k] or cols[1] key.Material = Enum.Material.Neon
			key.CFrame = key.CFrame * CFrame.new(0, -0.08, 0)
			burst(key.Position + Vector3.new(0, 0.4, 0), cols[k] or cols[1], 6, 6, 0.4)
			local s = Defs.Sounds["Squeak"]
			if s then
				local snd = Instance.new("Sound") snd.SoundId = s.id snd.Volume = (s.vol or 0.5) * 0.7 snd.PlaybackSpeed = 0.6 + k * 0.12
				snd.RollOffMaxDistance = 140 snd.Parent = key snd:Play() Debris:AddItem(snd, 2)
			end
			task.delay(0.22, function()
				if key.Parent then key.Color = Color3.fromRGB(250, 248, 240) key.Material = Enum.Material.SmoothPlastic key.CFrame = key.CFrame * CFrame.new(0, 0.08, 0) end
			end)
		end
	elseif kind == "pianoRide" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.6) end
		if victim == player.Character then flashNote("GLISSANDO! you're surfing the keys") end
	elseif kind == "tacoBite" then -- v181 Taco: too spicy
		local char, from, victim, T, fuse = a[1], a[2], a[3], a[4] or 0.35, a[5] or 1.5
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Taco")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						pcall(function() pr:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 12, 0)) end)
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			local head = victim:FindFirstChild("Head")
			task.delay(T, function()
				if not head or not head.Parent then return end
				sound("Squeak", head, 0.8)
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(130, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SPICY..." tl.TextColor3 = Color3.fromRGB(255, 120, 40)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = head g.Parent = head
				Debris:AddItem(g, fuse + 0.2)
				local t0 = os.clock()
				while head.Parent and os.clock() - t0 < fuse do
					local k = (os.clock() - t0) / fuse
					tl.Text = k < 0.5 and "SPICY..." or (k < 0.8 and "HOT! HOT!" or "AAAAH!")
					tl.TextColor3 = Color3.fromRGB(255, math.floor(160 - 120 * k), 40)
					burst(head.Position + Vector3.new(0, 0.9, 0), Color3.fromRGB(230, 230, 230), 2, 3, 0.5)
					task.wait(0.15)
				end
			end)
		end
		if victim == player.Character then flashNote("TOO SPICY! you're about to breathe fire") end
	elseif kind == "tacoFire" then
		local victim, c, f, R = a[1], a[2], a[3], a[4] or 12
		if typeof(c) == "Vector3" and typeof(f) == "Vector3" then
			sound("Fire", c, 1.2) sound("Boom", c, 0.6)
			local head = victim and victim:FindFirstChild("Head")
			local mouth = head and head.Position or (c + Vector3.new(0, 1.5, 0))
			for k = 1, 10 do
				local p = mouth + f * (k * R / 10) + Vector3.new(0, -k * 0.12, 0)
				local col = k < 4 and Color3.fromRGB(255, 230, 90) or (k < 7 and Color3.fromRGB(255, 140, 40) or Color3.fromRGB(230, 60, 30))
				task.delay(k * 0.02, function() burst(p, col, 6 + k, 6 + k, 0.5 + k * 0.08) end)
			end
			burst(c, Color3.fromRGB(120, 120, 120), 14, 10, 0.6)
		end
		if victim == player.Character then flashNote("FIRE BREATH! the recoil got you") end
	elseif kind == "tacoMiss" or kind == "knotMiss" or kind == "bellowsMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "filletDash" then -- v181 Sushi: fillet
		local char, A, B, hits = a[1], a[2], a[3], a[4] or 0
		if typeof(A) == "Vector3" and typeof(B) == "Vector3" then
			sound("Whoosh", A, 1.2)
			if hits > 0 then sound("SwordHit", B, 1) end
			local d = B - A
			if d.Magnitude > 0.5 then
				local slash = Instance.new("Part") slash.Size = Vector3.new(0.15, 2.6, d.Magnitude)
				slash.CFrame = CFrame.lookAt((A + B) / 2, B) slash.Color = Color3.fromRGB(235, 245, 255) slash.Material = Enum.Material.Neon
				slash.Anchored = true slash.CanCollide = false slash.CanQuery = false slash.CanTouch = false slash.CastShadow = false slash.Parent = Workspace
				TweenService:Create(slash, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.4, d.Magnitude) }):Play()
				Debris:AddItem(slash, 0.4)
				for k = 0, 4 do burst(A:Lerp(B, k / 4), Color3.fromRGB(255, 150, 110), 3, 6, 0.35) end
			end
		end
		if char == player.Character and hits > 0 then flashNote(("FILLET! %d sliced"):format(hits)) end
	elseif kind == "knotOn" then -- v181 Pretzel: tied in a knot
		local char, A, B, post, dur = a[1], a[2], a[3], a[4], a[5] or 6
		local ra = A and A:FindFirstChild("HumanoidRootPart")
		local rb = B and B:FindFirstChild("HumanoidRootPart")
		if ra then
			sound("Chain", ra, 1)
			local a0 = Instance.new("Attachment") a0.Parent = ra
			local a1 = Instance.new("Attachment")
			local anchor
			if rb then a1.Parent = rb else
				anchor = Instance.new("Part") anchor.Size = Vector3.new(0.6, 3, 0.6) anchor.Anchored = true anchor.CanCollide = false anchor.CanQuery = false anchor.CanTouch = false
				anchor.Color = Color3.fromRGB(150, 95, 45) anchor.Material = Enum.Material.Wood
				anchor.CFrame = CFrame.new(typeof(post) == "Vector3" and post + Vector3.new(0, 1.5, 0) or ra.Position) anchor.Parent = Workspace
				a1.Parent = anchor
				Debris:AddItem(anchor, dur + 0.2)
			end
			local beam = Instance.new("Beam") beam.Attachment0 = a0 beam.Attachment1 = a1
			beam.Width0 = 0.45 beam.Width1 = 0.45 beam.FaceCamera = true beam.Segments = 12 beam.CurveSize0 = 1.5 beam.CurveSize1 = -1.5
			beam.Color = ColorSequence.new(Color3.fromRGB(190, 120, 50)) beam.LightEmission = 0.1 beam.Parent = ra
			Debris:AddItem(beam, dur) Debris:AddItem(a0, dur) Debris:AddItem(a1, dur)
			beam.Name = "SOPKnotBeam"
			-- v183: a big salty pretzel sits at the knot in the middle of the rope
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pretzel")
			local pz = tpl and tpl:Clone()
			if pz then
				pcall(function() pz:ScaleTo(7) end)
				for _, q in ipairs(pz:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pz.Parent = Workspace
				Debris:AddItem(pz, dur)
			end
			task.spawn(function()
				local t0 = os.clock()
				local nextSalt = 0
				while beam.Parent and os.clock() - t0 < dur do
					local mid = a0.WorldPosition:Lerp(a1.WorldPosition, 0.5)
					if pz and pz.Parent then pcall(function() pz:PivotTo(CFrame.new(mid + Vector3.new(0, 0.6 + math.sin(os.clock() * 4) * 0.25, 0)) * CFrame.Angles(0, os.clock() * 1.5, 0)) end) end
					if os.clock() >= nextSalt then nextSalt = os.clock() + 0.2 burst(a0.WorldPosition:Lerp(a1.WorldPosition, math.random()), Color3.fromRGB(255, 255, 255), 1, 1, 0.25) end -- salt crystals
					task.wait()
				end
				if pz and pz.Parent then pz:Destroy() end
			end)
		end
		if A == player.Character or B == player.Character then flashNote("TIED IN A KNOT! you can't get away from each other") end
	elseif kind == "knotTug" then
		local m = a[1]
		local r = m and m:FindFirstChild("HumanoidRootPart")
		if r then sound("Whip", r, 0.8) burst(r.Position, Color3.fromRGB(190, 120, 50), 5, 6, 0.4) end
	elseif kind == "knotOff" then
		local char, A = a[1], a[2]
		local ra = A and A:FindFirstChild("HumanoidRootPart")
		local b = ra and ra:FindFirstChild("SOPKnotBeam") if b then b:Destroy() end
	elseif kind == "bellowsPump" then -- v181 Bellows: raspberry
		local char, victim, pump, zip = a[1], a[2], a[3] or 1.6, a[4] or 1.6
		local cr = char and char:FindFirstChild("HumanoidRootPart")
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			-- a puffy see-through balloon round them that grows while they're pumped up
			local b = Instance.new("Part") b.Shape = Enum.PartType.Ball b.Name = "SOPPuffBall"
			b.Size = Vector3.new(3, 3, 3) b.Color = Color3.fromRGB(255, 120, 160) b.Material = Enum.Material.SmoothPlastic b.Transparency = 0.6
			b.Anchored = false b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true b.CastShadow = false
			b.CFrame = vr.CFrame b.Parent = victim
			local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = b w.Parent = b
			TweenService:Create(b, TweenInfo.new(pump, Enum.EasingStyle.Quad), { Size = Vector3.new(7.5, 7.5, 7.5) }):Play()
			Debris:AddItem(b, pump + zip + 0.3)
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < pump do
					sound("Wind", vr, 0.5)
					if cr then burst(cr.Position:Lerp(vr.Position, 0.5), Color3.fromRGB(230, 240, 255), 4, 8, 0.4) end
					task.wait(0.4)
				end
			end)
		end
		if victim == player.Character then flashNote("RASPBERRY! you're being pumped full of air") end
	elseif kind == "bellowsZip" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) sound("Squeak", pos, 1) end
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		local b = victim and victim:FindFirstChild("SOPPuffBall")
		if b then TweenService:Create(b, TweenInfo.new(1.6), { Size = Vector3.new(2, 2, 2) }):Play() end
		if vr then
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < 1.6 do burst(vr.Position, Color3.fromRGB(240, 240, 255), 3, 4, 0.5) task.wait(0.08) end
			end)
		end
		if victim == player.Character then flashNote("PFFFRRRT! zipping around like a balloon") end
	elseif kind == "bellowsDone" then
		local victim = a[1]
		local b = victim and victim:FindFirstChild("SOPPuffBall") if b then b:Destroy() end
	elseif kind == "melodyOn" then -- v182 Flute: melody line
		local char, dur, linger = a[1], a[2] or 6, a[3] or 2
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Wind", r, 0.8)
			local f = Instance.new("Folder") f.Name = "SOPMelodyLine" f.Parent = Workspace
			local o = char:FindFirstChild("SOPMelodyRef") or Instance.new("ObjectValue") o.Name = "SOPMelodyRef" o.Value = f o.Parent = char
			f:SetAttribute("Last", r.Position - Vector3.new(0, 2.5, 0))
			Debris:AddItem(f, dur + linger + 1)
			task.spawn(function()
				local t0 = os.clock()
				while r.Parent and os.clock() - t0 < dur do
					burst(r.Position + Vector3.new(0, 1.2, -0.5), Color3.fromRGB(200, 220, 255), 1, 3, 0.4)
					task.wait(0.25)
				end
			end)
		end
	elseif kind == "melodyPt" then
		local char, p, n = a[1], a[2], a[3] or 1
		local o = char and char:FindFirstChild("SOPMelodyRef")
		local f = o and o.Value
		if f and f.Parent and typeof(p) == "Vector3" then
			local last = f:GetAttribute("Last") or p
			local cols = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 230, 70), Color3.fromRGB(90, 220, 110), Color3.fromRGB(80, 190, 255), Color3.fromRGB(170, 120, 255) }
			local d = p - last
			if d.Magnitude > 0.2 then
				local seg = Instance.new("Part") seg.Size = Vector3.new(1.4, 0.15, d.Magnitude + 0.3)
				seg.CFrame = CFrame.lookAt((p + last) / 2 + Vector3.new(0, 0.1, 0), p + Vector3.new(0, 0.1, 0))
				seg.Color = cols[(n % #cols) + 1] seg.Material = Enum.Material.Neon seg.Transparency = 0.25
				seg.Anchored = true seg.CanCollide = false seg.CanQuery = false seg.CanTouch = false seg.CastShadow = false seg.Parent = f
			end
			if n % 2 == 0 then
				local nb = Instance.new("Part") nb.Size = Vector3.new(0.2, 0.2, 0.2) nb.Transparency = 1 nb.Anchored = true nb.CanCollide = false nb.CanQuery = false nb.CanTouch = false
				nb.CFrame = CFrame.new(p + Vector3.new(0, 1.2, 0)) nb.Parent = f
				local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(40, 40) g.AlwaysOnTop = false g.MaxDistance = 120 g.Adornee = nb g.Parent = nb
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = (n % 4 == 0) and "♫" or "♪" tl.TextScaled = true
				tl.TextColor3 = cols[(n % #cols) + 1] tl.TextStrokeTransparency = 0 tl.Font = Enum.Font.GothamBlack tl.Parent = g
			end
			f:SetAttribute("Last", p)
		end
	elseif kind == "melodyRide" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 0.7) end
		if victim == player.Character then flashNote("MELODY LINE! you're being swept back along it") end
	elseif kind == "melodyFling" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) burst(pos, Color3.fromRGB(200, 220, 255), 18, 14, 0.5) end
	elseif kind == "melodyOff" then
		local char = a[1]
		local o = char and char:FindFirstChild("SOPMelodyRef")
		local f = o and o.Value
		if f then
			for _, q in ipairs(f:GetDescendants()) do if q:IsA("BasePart") and q.Transparency < 1 then TweenService:Create(q, TweenInfo.new(0.5), { Transparency = 1 }):Play() end end
			Debris:AddItem(f, 0.6)
		end
		if o then o:Destroy() end
	elseif kind == "germOn" then -- v182 Microscope: outbreak
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.6) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(120, 230, 120), 1, 16, 0.5) end
		-- v183: the lamp glows germ-green and pulses, with little green spores floating up off the slide
		if typeof(m) == "Instance" then
			local light, slide
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then if q.Name == "Microscope_Light" then light = q elseif q.Name == "Microscope_Slide" then slide = q end end
			end
			if light then light.Color = Color3.fromRGB(120, 255, 120) local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(120, 255, 120) pl.Range = 10 pl.Brightness = 2 pl.Parent = light end
			task.spawn(function()
				local t0 = os.clock()
				while m.Parent and os.clock() - t0 < (a[3] or 14) do
					if light and light.Parent then light.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 5)) end
					local sp = slide and slide.Parent and slide.Position or (typeof(pos) == "Vector3" and pos + Vector3.new(0, 2, 0))
					if sp then burst(sp + Vector3.new(0, 0.4, 0), Color3.fromRGB(130, 235, 100), 1, 2, 0.35) end
					task.wait(0.15)
				end
			end)
		end
	elseif kind == "germInfect" then
		local victim, from, dur = a[1], a[2], a[3] or 5
		local head = victim and victim:FindFirstChild("Head")
		if head then
			sound("Squeak", head, 0.6)
			if typeof(from) == "Vector3" then for k = 1, 5 do burst(from:Lerp(head.Position, k / 6), Color3.fromRGB(110, 220, 90), 2, 2, 0.4) end end
			local g = Instance.new("BillboardGui") g.Name = "SOPGermTag" g.Size = UDim2.fromOffset(110, 40) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "SICK!" tl.TextColor3 = Color3.fromRGB(130, 230, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, dur)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent and os.clock() - t0 < dur do burst(head.Position + Vector3.new(math.random() - 0.5, 0.6, math.random() - 0.5), Color3.fromRGB(120, 220, 80), 2, 2, 0.5) task.wait(0.3) end
			end)
		end
		if victim == player.Character then flashNote("you caught a GERM! keep away from the others") end
	elseif kind == "germCough" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 0.5) burst(pos + Vector3.new(0, 1.4, 0), Color3.fromRGB(150, 230, 110), 12, 9, 0.5) end
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGermTag")
		local tl = tag and tag:FindFirstChildOfClass("TextLabel")
		if tl then tl.Text = "ACHOO!" task.delay(0.4, function() if tl.Parent then tl.Text = "SICK!" end end) end
	elseif kind == "germCured" then
		local victim = a[1]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGermTag") if tag then tag:Destroy() end
	elseif kind == "palmOn" then -- v182 Coconut: palm tree
		local char, base, life = a[1], a[2], a[3] or 8
		if typeof(base) == "Vector3" then
			sound("Whoosh", base, 0.8)
			local tree = Instance.new("Model") tree.Name = "SOPPalm"
			local parts = {}
			local function pp(size, color, cf, mat, shape)
				local q = Instance.new("Part") q.Size = size q.Color = color q.Material = mat or Enum.Material.SmoothPlastic
				if shape then q.Shape = shape end
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = tree
				table.insert(parts, { q, cf })
			end
			for k = 0, 5 do pp(Vector3.new(1.1 - k * 0.08, 1.75, 1.1 - k * 0.08), (k % 2 == 0) and Color3.fromRGB(150, 100, 55) or Color3.fromRGB(125, 82, 45), CFrame.new(k * 0.18, 0.9 + k * 1.7, 0) * CFrame.Angles(0, 0, -0.06 * k), Enum.Material.Wood) end
			local top = Vector3.new(1.0, 11, 0)
			for k = 1, 7 do
				local ang = k / 7 * math.pi * 2
				pp(Vector3.new(0.3, 5.2, 1.5), Color3.fromRGB(60 + k * 6, 170, 60), CFrame.new(top) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -2.2) * CFrame.Angles(math.rad(-65), 0, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Grass)
			end
			for k = 1, 3 do pp(Vector3.new(1, 1, 1), Color3.fromRGB(110, 70, 40), CFrame.new(top + Vector3.new(math.cos(k * 2.1) * 0.7, -0.8, math.sin(k * 2.1) * 0.7)), nil, Enum.PartType.Ball) end
			tree.Parent = Workspace
			Debris:AddItem(tree, life + 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while tree.Parent do
					local k = math.clamp((os.clock() - t0) / 0.6, 0.05, 1)
					local sway = math.sin(os.clock() * 2) * 0.03
					local cf0 = CFrame.new(base) * CFrame.Angles(sway, 0, sway)
					for _, q in ipairs(parts) do q[1].CFrame = cf0 * CFrame.new(q[2].Position * k) * (q[2] - q[2].Position) end
					if os.clock() - t0 > life then break end
					task.wait()
				end
			end)
		end
	elseif kind == "palmDrop" then
		local base, victim, T = a[1], a[2], a[3] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(base) == "Vector3" and vr then
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Coconut")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				local from = base + Vector3.new(1, 10, 0)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local goal = vr.Parent and (vr.Position + Vector3.new(0, 2, 0)) or from
						pcall(function() pr:PivotTo(CFrame.new(from:Lerp(goal, k * k)) * CFrame.Angles(os.clock() * 8, 0, 0)) end)
						if k >= 1 then pr:Destroy() sound("Pan", goal, 1) burst(goal, Color3.fromRGB(255, 240, 120), 10, 8, 0.4) break end
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("BONK! coconut") end
	elseif kind == "palmOff" then
		-- (the tree times out on its own)
	elseif kind == "stackGrow" then -- v182 Waffle: short stack
		local victim, foot, k, each = a[1], a[2], a[3] or 1, a[4] or 1.6
		if typeof(foot) == "Vector3" and typeof(victim) == "Instance" then
			local ref = victim:FindFirstChild("SOPStackRef")
			local f = ref and ref.Value
			if not f then
				f = Instance.new("Folder") f.Name = "SOPStack" f.Parent = Workspace
				ref = Instance.new("ObjectValue") ref.Name = "SOPStackRef" ref.Value = f ref.Parent = victim
				Debris:AddItem(f, 5) Debris:AddItem(ref, 5)
			end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Waffle")
			local w = tpl and tpl:Clone()
			if w then
				pcall(function() w:ScaleTo(14) end)
				for _, q in ipairs(w:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() w:PivotTo(CFrame.new(foot + Vector3.new(0, (k - 0.5) * each, 0)) * CFrame.Angles(math.pi / 2, k * 0.4, 0)) end)
				w.Parent = f
			end
			sound("Boing", foot, 0.5 + k * 0.1)
			burst(foot + Vector3.new(0, k * each, 0), Color3.fromRGB(240, 190, 90), 8, 6, 0.4)
		end
		if victim == player.Character and k == 1 then flashNote("SHORT STACK! you're going up...") end
	elseif kind == "stackTopple" then
		local victim, foot = a[1], a[2]
		local ref = typeof(victim) == "Instance" and victim:FindFirstChild("SOPStackRef")
		local f = ref and ref.Value
		if typeof(foot) == "Vector3" then sound("Whoosh", foot, 1) end
		if f then
			local dir = math.random() * math.pi * 2
			for _, w in ipairs(f:GetChildren()) do
				if w:IsA("Model") then
					local cf = w:GetPivot()
					local off = Vector3.new(math.cos(dir), 0, math.sin(dir)) * (cf.Position.Y - (typeof(foot) == "Vector3" and foot.Y or cf.Position.Y)) * 0.8
					task.spawn(function()
						local t0 = os.clock()
						while w.Parent and os.clock() - t0 < 0.6 do
							local k = (os.clock() - t0) / 0.6
							pcall(function() w:PivotTo(cf + off * k - Vector3.new(0, 4 * k * k, 0)) end)
							task.wait()
						end
						if w.Parent then w:Destroy() end
					end)
				end
			end
			Debris:AddItem(f, 0.8)
		end
		if ref then ref:Destroy() end
	elseif kind == "stackMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "tetherOn" then -- v182 Tetherball: wind up
		local m, pos, spin, r0, r1, v0, v1, h = a[1], a[2], a[3] or 6.5, a[4] or 9, a[5] or 2.5, a[6] or 18, a[7] or 34, a[8] or 3
		if typeof(m) == "Instance" and typeof(pos) == "Vector3" then
			local ball, rope, cap
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") then
					if q.Name == "Tetherball_Ball" then ball = q elseif q.Name == "Tetherball_Rope" then rope = q elseif q.Name == "Tetherball_Cap" then cap = q end
				end
			end
			if ball then
				if rope then rope.LocalTransparencyModifier = 1 rope.Transparency = 1 end
				local a0 = Instance.new("Attachment") a0.Parent = cap or ball
				if not cap then a0.WorldPosition = pos + Vector3.new(0, 6, 0) end
				local a1 = Instance.new("Attachment") a1.Parent = ball
				local beam = Instance.new("Beam") beam.Attachment0 = a0 beam.Attachment1 = a1 beam.Width0 = 0.18 beam.Width1 = 0.18 beam.FaceCamera = true
				beam.Color = ColorSequence.new(Color3.fromRGB(245, 245, 245)) beam.Parent = ball
				local top = cap and cap.Position or (pos + Vector3.new(0, 6, 0))
				ball.Anchored = true
				sound("BatHit", ball, 1)
				task.spawn(function()
					local t0 = os.clock()
					local ang, last = 0, os.clock()
					while ball.Parent and os.clock() - t0 < spin do
						local now = os.clock()
						local dt = math.min(now - last, 0.1) last = now
						local k = (now - t0) / spin
						local r = r0 + (r1 - r0) * k
						local v = v0 + (v1 - v0) * k
						ang += v / r * dt
						local bp = Vector3.new(pos.X + math.cos(ang) * r, pos.Y + h, pos.Z + math.sin(ang) * r)
						ball.CFrame = CFrame.new(bp) * CFrame.Angles(0, -ang, 0)
						if math.floor(ang / (math.pi * 2)) ~= math.floor((ang - v / r * dt) / (math.pi * 2)) then sound("Whoosh", bp, 0.5 + k * 0.6) end
						if k > 0.5 and math.random() < 0.3 then burst(bp, Color3.fromRGB(255, 230, 80), 1, 1, 0.3) end
						task.wait()
					end
					if ball.Parent then ball.CFrame = CFrame.new(top + Vector3.new(0.8, -0.8, 0)) end
				end)
			end
		end
	elseif kind == "tetherHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BatHit", pos, 1) burst(pos, Color3.fromRGB(255, 230, 80), 14, 12, 0.45) end
		if victim == player.Character then flashNote("TETHERBALL! watch the swing") end
	elseif kind == "plowOn" then -- v184 Snow Shovel: plow
		local char, dur = a[1], a[2] or 4
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.8)
			-- v186: a pile of snow builds up on the blade in front of you (bigger with every enemy plowed)
			local pile = Instance.new("Part") pile.Name = "SOPPlowSnow" pile.Shape = Enum.PartType.Ball pile.Size = Vector3.new(2.2, 2.2, 2.2)
			pile.Color = Color3.fromRGB(245, 250, 255) pile.Material = Enum.Material.Snow
			pile.Anchored = true pile.CanCollide = false pile.CanQuery = false pile.CanTouch = false pile.Parent = Workspace
			local ref = char:FindFirstChild("SOPPlowRef") or Instance.new("ObjectValue") ref.Name = "SOPPlowRef" ref.Value = pile ref.Parent = char
			Debris:AddItem(pile, dur + 0.6) Debris:AddItem(ref, dur + 0.6)
			task.spawn(function()
				local t0 = os.clock()
				local nextPuff = 0
				while r.Parent and pile.Parent and os.clock() - t0 < dur do
					local lk = r.CFrame.LookVector
					local f = Vector3.new(lk.X, 0, lk.Z)
					f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
					local sz = pile.Size.X
					pile.CFrame = CFrame.new(r.Position + f * (2.2 + sz * 0.35) - Vector3.new(0, 3 - sz * 0.3, 0))
					if os.clock() >= nextPuff then nextPuff = os.clock() + 0.12 burst(pile.Position + Vector3.new(0, sz * 0.3, 0), Color3.fromRGB(245, 250, 255), 3, 5, 0.5) end
					task.wait()
				end
				if pile.Parent then
					burst(pile.Position, Color3.fromRGB(245, 250, 255), 24, 14, 0.7)
					TweenService:Create(pile, TweenInfo.new(0.4), { Size = Vector3.new(0.4, 0.4, 0.4), Transparency = 1 }):Play()
					Debris:AddItem(pile, 0.45)
				end
			end)
		end
		if char == player.Character then flashNote("PLOW! push them to the edge") end
	elseif kind == "plowGrab" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("SnowHit", pos, 1) burst(pos, Color3.fromRGB(245, 250, 255), 14, 8, 0.6) end
		for _, pl in ipairs(Players:GetPlayers()) do
			local ref = pl.Character and pl.Character:FindFirstChild("SOPPlowRef")
			local pile = ref and ref.Value
			if pile and pile.Parent and typeof(pos) == "Vector3" and (pile.Position - pos).Magnitude < 9 then
				local s = math.min(pile.Size.X + 1.2, 6)
				TweenService:Create(pile, TweenInfo.new(0.2), { Size = Vector3.new(s, s, s) }):Play()
			end
		end
		if victim == player.Character then flashNote("PLOWED! you're stuck on the shovel") end
	elseif kind == "plowOff" then
		-- (the snow spray stops with the loop)
	elseif kind == "skateOn" then -- v184 Rollerblade: hip check
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Whoosh", r, 0.7)
			local cols = { Color3.fromRGB(255, 80, 160), Color3.fromRGB(80, 200, 255), Color3.fromRGB(255, 230, 60) }
			task.spawn(function()
				local t0 = os.clock()
				local k = 0
				while r.Parent and os.clock() - t0 < dur do
					k += 1
					local lk = r.CFrame.LookVector
					local sd = Vector3.new(-lk.Z, 0, lk.X)
					burst(r.Position - Vector3.new(0, 2.8, 0) + sd * 0.6, cols[(k % 3) + 1], 1, 2, 0.35)
					burst(r.Position - Vector3.new(0, 2.8, 0) - sd * 0.6, cols[((k + 1) % 3) + 1], 1, 2, 0.35)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("ROLLER DERBY! skate right past them") end
	elseif kind == "hipHit" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Punch", pos, 1) burst(pos, Color3.fromRGB(255, 80, 160), 14, 12, 0.45) end
		if victim == player.Character then flashNote("HIP CHECK!") end
	elseif kind == "skateOff" then
		-- (nothing to tidy)
	elseif kind == "sweetOn" then -- v184 Gumdrop: sweet spot
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 6
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Gumdrop")
			local pr = tpl and tpl:Clone()
			if pr then
				pcall(function() pr:ScaleTo(5) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + dur + 0.5)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent and vr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local lk = vr.CFrame.LookVector
						local back = vr.CFrame * CFrame.new(0, 0.6, 0.85) -- stuck on their back
						if k < 1 then
							pcall(function() pr:PivotTo(CFrame.new(from:Lerp(back.Position, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0))) end)
						else
							if not pr:GetAttribute("Stuck") then pr:SetAttribute("Stuck", true) sound("Splat", vr, 0.8) burst(back.Position, Color3.fromRGB(90, 220, 110), 10, 6, 0.4) end
							pcall(function() pr:PivotTo(back * CFrame.Angles(0, math.pi, 0)) end)
							if os.clock() - t0 > T + dur then break end
						end
						task.wait()
					end
					if pr.Parent then pr:Destroy() end
				end)
			end
			-- a target ring on their back so everyone knows where to hit
			task.delay(T, function()
				if not vr.Parent then return end
				local g = Instance.new("BillboardGui") g.Name = "SOPSweetTag" g.Size = UDim2.fromOffset(150, 34) g.StudsOffset = Vector3.new(0, 3.2, 0) g.AlwaysOnTop = true g.MaxDistance = 140
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "HIT MY BACK!" tl.TextColor3 = Color3.fromRGB(110, 235, 120)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
				g.Adornee = victim:FindFirstChild("Head") or vr g.Parent = victim
				Debris:AddItem(g, dur)
			end)
		end
		if victim == player.Character then flashNote("SWEET SPOT! don't let them get behind you") end
	elseif kind == "sweetHit" then
		local victim, pos, behind = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			if behind then sound("Pow", pos, 1) burst(pos, Color3.fromRGB(110, 235, 120), 20, 14, 0.5) else burst(pos, Color3.fromRGB(200, 200, 210), 6, 4, 0.3) end
		end
	elseif kind == "sweetOff" then
		local victim = a[1]
		local g = victim and victim:FindFirstChild("SOPSweetTag") if g then g:Destroy() end
	elseif kind == "sweetMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "harpOn" then -- v184 Harp: strings
		local m, pos, f, L, n, fan, life = a[1], a[2], a[3], a[4] or 16, a[5] or 5, a[6] or 40, a[7] or 10
		if typeof(pos) == "Vector3" and typeof(f) == "Vector3" and typeof(m) == "Instance" then
			sound("Whip", pos, 0.6)
			local folder = Instance.new("Folder") folder.Name = "SOPHarpStrings"
			local cols = { Color3.fromRGB(255, 120, 120), Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 245, 140), Color3.fromRGB(140, 230, 255), Color3.fromRGB(200, 150, 255) }
			for k = 1, n do
				local ang = math.rad(-fan + (k - 1) * 2 * fan / math.max(n - 1, 1))
				local d = CFrame.Angles(0, ang, 0):VectorToWorldSpace(f)
				local p0 = pos + Vector3.new(0, 1.2, 0)
				local s = Instance.new("Part") s.Name = "String" .. k s.Size = Vector3.new(0.12, 0.12, L)
				s.CFrame = CFrame.lookAt(p0 + d * (L / 2), p0 + d * L)
				s.Color = cols[(k - 1) % #cols + 1] s.Material = Enum.Material.Neon s.Transparency = 0.15
				s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Parent = folder
			end
			folder.Parent = Workspace
			local o = Instance.new("ObjectValue") o.Name = "SOPHarpRef" o.Value = folder o.Parent = m
			Debris:AddItem(folder, life + 0.3)
		end
	elseif kind == "harpPluck" then
		local m, k, victim, pos = a[1], a[2] or 1, a[3], a[4]
		local ref = typeof(m) == "Instance" and m:FindFirstChild("SOPHarpRef")
		local s = ref and ref.Value and ref.Value:FindFirstChild("String" .. k)
		if typeof(pos) == "Vector3" then
			local snd = Defs.Sounds["Whip"]
			if snd then local x = Instance.new("Sound") x.SoundId = snd.id x.Volume = (snd.vol or 0.5) x.PlaybackSpeed = 0.8 + k * 0.15 x.Parent = s or Workspace.Terrain x:Play() Debris:AddItem(x, 2) end
			burst(pos, Color3.fromRGB(255, 240, 150), 14, 10, 0.45)
		end
		if s then
			local cf0 = s.CFrame
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent and os.clock() - t0 < 0.5 do
					s.CFrame = cf0 * CFrame.new(math.sin((os.clock() - t0) * 60) * 0.25 * (1 - (os.clock() - t0) / 0.5), 0, 0)
					task.wait()
				end
				if s.Parent then s.CFrame = cf0 end
			end)
		end
		if victim == player.Character then flashNote("PLUCKED!") end
	elseif kind == "ropeOn" then -- v184 Unicycle: tightrope
		local char, A, B, T = a[1], a[2], a[3], a[4] or 1
		if typeof(A) == "Vector3" and typeof(B) == "Vector3" then
			local d = B - A
			local y = Vector3.new(0, -2.9, 0)
			local rope = Instance.new("Part") rope.Size = Vector3.new(0.18, 0.18, d.Magnitude)
			rope.CFrame = CFrame.lookAt((A + B) / 2 + y, B + y) rope.Color = Color3.fromRGB(240, 230, 210) rope.Material = Enum.Material.Fabric
			rope.Anchored = true rope.CanCollide = false rope.CanQuery = false rope.CanTouch = false rope.Parent = Workspace
			for _, e in ipairs({ A, B }) do
				local post = Instance.new("Part") post.Size = Vector3.new(0.4, 2.2, 0.4) post.CFrame = CFrame.new(e + y + Vector3.new(0, 1.0, 0))
				post.Color = Color3.fromRGB(230, 60, 60) post.Material = Enum.Material.SmoothPlastic post.Anchored = true post.CanCollide = false post.CanQuery = false post.CanTouch = false post.Parent = rope
			end
			Debris:AddItem(rope, T + 1.2)
			sound("Whoosh", A, 1)
			local r = char and char:FindFirstChild("HumanoidRootPart")
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Unicycle")
			local uni = tpl and r and tpl:Clone()
			if uni then
				pcall(function() uni:ScaleTo(3.4) end)
				for _, q in ipairs(uni:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				uni.Parent = Workspace
				Debris:AddItem(uni, T + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					local fwd = Vector3.new(d.X, 0, d.Z).Unit
					while uni.Parent and r.Parent and os.clock() - t0 < T + 0.2 do
						pcall(function() uni:PivotTo(CFrame.lookAt(r.Position + y, r.Position + y - fwd) * CFrame.Angles(0, 0, math.sin(os.clock() * 9) * 0.08)) end)
						task.wait()
					end
					if uni.Parent then uni:Destroy() end
				end)
			end
		end
		if char == player.Character then flashNote("TIGHTROPE! don't look down") end
	elseif kind == "ropeOff" then
		-- (the rope fades on its own)
	elseif kind == "flockOn" then -- v185 Origami Crane: flock
		local char, from, victim, n, a0, circle, gap = a[1], a[2], a[3], a[4] or 5, a[5] or 0, a[6] or 1, a[7] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Flap", vr, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("OrigamiCrane")
			local cols = { Color3.fromRGB(255, 120, 150), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 220, 90), Color3.fromRGB(140, 230, 140), Color3.fromRGB(200, 150, 255) }
			local flock = Instance.new("Folder") flock.Name = "SOPFlock" flock.Parent = Workspace
			local ref = Instance.new("ObjectValue") ref.Name = "SOPFlockRef" ref.Value = flock ref.Parent = victim
			Debris:AddItem(flock, circle + gap * n + 1) Debris:AddItem(ref, circle + gap * n + 1)
			for k = 1, n do
				local c = tpl and tpl:Clone()
				if not c then
					c = Instance.new("Model")
					local q = Instance.new("WedgePart") q.Size = Vector3.new(1.4, 0.4, 1.4) q.Parent = c
				end
				c.Name = "Crane" .. k
				pcall(function() c:ScaleTo(5) end)
				for _, q in ipairs(c:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false if k > 1 then q.Color = cols[k] end end end
				c.Parent = flock
				task.spawn(function()
					local t0 = os.clock()
					local myAng = a0 + (k - 1) * math.pi * 2 / n
					while c.Parent and vr.Parent and not c:GetAttribute("Diving") do
						local ang = myAng + (os.clock() - t0) * 2.4
						local p = vr.Position + Vector3.new(math.cos(ang) * 6, 6 + math.sin(os.clock() * 5 + k) * 0.5, math.sin(ang) * 6)
						local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang))
						pcall(function() c:PivotTo(CFrame.lookAt(p, p - tang)) end)
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("FLOCK! paper cranes are circling you") end
	elseif kind == "flockDive" then
		local victim, k, ang = a[1], a[2] or 1, a[3] or 0
		local ref = victim and victim:FindFirstChild("SOPFlockRef")
		local c = ref and ref.Value and ref.Value:FindFirstChild("Crane" .. k)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if c and vr then
			c:SetAttribute("Diving", true)
			local start = c:GetPivot().Position
			local from = vr.Position + Vector3.new(math.cos(ang) * 7, 5, math.sin(ang) * 7)
			sound("Whoosh", vr, 0.7)
			task.spawn(function()
				local t0 = os.clock()
				while c.Parent and vr.Parent do
					local kk = math.clamp((os.clock() - t0) / 0.35, 0, 1)
					local p = (kk < 0.4) and start:Lerp(from, kk / 0.4) or from:Lerp(vr.Position, (kk - 0.4) / 0.6)
					pcall(function() c:PivotTo(CFrame.lookAt(p, vr.Position)) end)
					if kk >= 1 then c:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "flockHit" then
		local victim, pos, k = a[1], a[2], a[3] or 1
		if typeof(pos) == "Vector3" then sound("Whip", pos, 0.8) burst(pos, Color3.fromRGB(255, 250, 240), 8 + k * 2, 8, 0.4) end
	elseif kind == "flockMiss" or kind == "gavelMiss" or kind == "paperMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "gavelOn" then -- v185 Gavel: verdict
		local char, victim, windup, revenge = a[1], a[2], a[3] or 0.8, a[4]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Gavel")
			local gv = tpl and tpl:Clone()
			local shadow = Instance.new("Part") shadow.Shape = Enum.PartType.Cylinder shadow.Size = Vector3.new(0.2, 6, 6)
			shadow.Color = Color3.fromRGB(20, 20, 20) shadow.Transparency = 0.5 shadow.Anchored = true shadow.CanCollide = false shadow.CanQuery = false shadow.CanTouch = false shadow.Parent = Workspace
			Debris:AddItem(shadow, windup + 0.2)
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(170, 44) g.StudsOffset = Vector3.new(0, 4, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = revenge and "GUILTY!" or "ORDER!" tl.TextColor3 = Color3.fromRGB(255, 210, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = victim:FindFirstChild("Head") or vr g.Parent = victim
			Debris:AddItem(g, windup + 1.2)
			if gv then
				pcall(function() gv:ScaleTo(14) end)
				for _, q in ipairs(gv:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false if q.Name:find("Block") then q:Destroy() end end end
				gv.Parent = Workspace
				Debris:AddItem(gv, windup + 0.8)
			end
			task.spawn(function()
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < windup + 0.5 do
					local k = math.clamp((os.clock() - t0) / windup, 0, 1)
					shadow.CFrame = CFrame.new(vr.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.pi / 2)
					if gv and gv.Parent then
						local swing = k < 0.75 and (-math.pi / 2 * (k / 0.75)) or (-math.pi / 2 + math.pi * 0.75 * ((k - 0.75) / 0.25))
						local pivot = vr.Position + Vector3.new(0, 1, 9)
						pcall(function() gv:PivotTo(CFrame.new(pivot) * CFrame.Angles(swing - math.pi / 4, 0, 0) * CFrame.new(0, 0, -1)) end)
					end
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote(revenge and "GUILTY! the gavel is coming for you" or "ORDER IN THE COURT!") end
	elseif kind == "gavelSlam" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boom", pos, 0.8) sound("Pan", pos, 1) ringFx(pos - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 90), 1, 12, 0.4) burst(pos, Color3.fromRGB(255, 230, 150), 22, 14, 0.5) end
	elseif kind == "forkOn" then -- v185 Tuning Fork: resonance
		local char, models = a[1], a[2]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 0.7) ringFx(r.Position - Vector3.new(0, 2.8, 0), Color3.fromRGB(200, 220, 255), 1, 14, 0.4) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				if m == player.Character then flashNote("RESONANCE! hold on, it gets stronger") end
				local head = typeof(m) == "Instance" and m:FindFirstChild("Head")
				if head then
					local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(110, 36) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "~ ~ ~" tl.TextColor3 = Color3.fromRGB(190, 210, 255)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
					g.Adornee = head g.Parent = head
					Debris:AddItem(g, 4.3)
				end
			end
		end
	elseif kind == "forkPulse" then
		local char, pos, k, out = a[1], a[2], a[3] or 1, a[4]
		if typeof(pos) == "Vector3" then
			local s = Defs.Sounds["Zap"]
			if s then local x = Instance.new("Sound") x.SoundId = s.id x.Volume = (s.vol or 0.5) * (0.5 + k * 0.15) x.PlaybackSpeed = 0.7 + k * 0.15 x.Parent = Workspace.Terrain x:Play() Debris:AddItem(x, 2) end
			local col = out and Color3.fromRGB(150, 200, 255) or Color3.fromRGB(255, 170, 120)
			if out then ringFx(pos - Vector3.new(0, 2.8, 0), col, 1, 10 + k * 3, 0.35) else ringFx(pos - Vector3.new(0, 2.8, 0), col, 10 + k * 3, 1, 0.35) end
		end
	elseif kind == "oleOn" then -- v185 Castanets: ole
		local char, dur = a[1], a[2] or 5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Drum", r, 0.8)
			local cape = Instance.new("Part") cape.Name = "SOPCape" cape.Size = Vector3.new(3.2, 3.6, 0.1) cape.Color = Color3.fromRGB(210, 30, 40) cape.Material = Enum.Material.Fabric
			cape.Anchored = true cape.CanCollide = false cape.CanQuery = false cape.CanTouch = false cape.Parent = Workspace
			Debris:AddItem(cape, dur + 0.1)
			task.spawn(function()
				local t0 = os.clock()
				while cape.Parent and r.Parent and os.clock() - t0 < dur do
					local sw = math.sin((os.clock() - t0) * 4) * 0.5
					cape.CFrame = r.CFrame * CFrame.new(1.6, -0.3, -1.2) * CFrame.Angles(0, sw, 0)
					if math.floor((os.clock() - t0) * 3) ~= math.floor((os.clock() - t0 - 0.03) * 3) then sound("Drum", r, 0.3) end
					task.wait()
				end
				if cape.Parent then cape:Destroy() end
			end)
		end
		if char == player.Character then flashNote("OLE! let them charge at you") end
	elseif kind == "oleDodge" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1.2) burst(pos, Color3.fromRGB(230, 40, 50), 16, 12, 0.45) end
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(120, 44) g.StudsOffset = Vector3.new(0, 3.5, 0) g.AlwaysOnTop = true g.MaxDistance = 140
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "OLE!" tl.TextColor3 = Color3.fromRGB(255, 220, 80)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = r g.Parent = r
			Debris:AddItem(g, 0.9)
		end
	elseif kind == "oleOff" then
		local char = a[1]
	elseif kind == "paperOn" then -- v185 Paper Fan: paper-light
		local char, from, models, dur = a[1], a[2], a[3], a[4] or 5
		if typeof(from) == "Vector3" then sound("Whoosh", from, 0.9) end
		if typeof(models) == "table" then
			for _, m in ipairs(models) do
				if typeof(m) == "Instance" then
					local hl = Instance.new("Highlight") hl.Name = "SOPPaperHL" hl.FillColor = Color3.fromRGB(250, 248, 235) hl.FillTransparency = 0.35
					hl.OutlineColor = Color3.fromRGB(240, 90, 110) hl.OutlineTransparency = 0 hl.DepthMode = Enum.HighlightDepthMode.Occluded hl.Adornee = m hl.Parent = m
					Debris:AddItem(hl, dur)
					local r = m:FindFirstChild("HumanoidRootPart")
					if r then
						task.spawn(function()
							local t0 = os.clock()
							while hl.Parent and r.Parent and os.clock() - t0 < dur do burst(r.Position + Vector3.new(math.random() * 2 - 1, 0, math.random() * 2 - 1), Color3.fromRGB(255, 255, 250), 1, 2, 0.4) task.wait(0.25) end
						end)
					end
					if m == player.Character then flashNote("PAPER-LIGHT! you're as light as paper") end
				end
			end
		end
	elseif kind == "paperHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Whoosh", pos, 1) burst(pos, Color3.fromRGB(255, 255, 250), 14, 12, 0.4) end
	elseif kind == "paperOff" then
		local models = a[1]
		if typeof(models) == "table" then for _, m in ipairs(models) do local hl = typeof(m) == "Instance" and m:FindFirstChild("SOPPaperHL") if hl then hl:Destroy() end end end
	elseif kind == "quillOn" then -- v197 Quill: forgery
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.35
		if typeof(from) == "Vector3" then sound("Whoosh", from, 0.8) end
		V197.fly("Quill", 4, typeof(from) == "Vector3" and from + Vector3.new(0, 1.5, 0) or from, victim, T, 2.5, 14, function(p)
			burst(p + Vector3.new(0, 1, 0), Color3.fromRGB(30, 36, 96), 12, 8, 0.3)
		end)
	elseif kind == "quillForged" then
		local char, victim, pos, got = a[1], a[2], a[3], a[4] or ""
		if typeof(pos) == "Vector3" then sound("Splat", pos, 0.7) burst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(40, 50, 130), 10, 6, 0.35) end
		V197.pop(victim, got ~= "" and "FORGED!" or "INKED!", Color3.fromRGB(130, 206, 236), 1)
		if char == player.Character then flashNote(got ~= "" and ("you forged a " .. got .. " (1 use)") or "empty-handed: ink flick!") end
		if victim == player.Character and got ~= "" then flashNote("your " .. got .. " got FORGED") end
	elseif kind == "quillMiss" or kind == "thumbMiss" or kind == "frogMiss" or kind == "lunchMiss" or kind == "brushMiss" or kind == "pandaMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 220, 200), 8, 5, 0.3) end
		if char == player.Character then flashNote(kind == "thumbMiss" and "thumb war's off!" or "nobody close enough") end
	elseif kind == "thumbOn" then -- v197 Mitten: thumb war
		local char, victim, T = a[1], a[2], a[3] or 1.5
		local r1, r2 = char and char:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		if r1 and r2 then
			V197.tether(r1, r2, Color3.fromRGB(220, 60, 70), T, 0.35)
			local words = { "1", "2", "3", "4", "THUMB WAR!" }
			for k, w in ipairs(words) do task.delay((k - 1) * T / #words, function() V197.pop(victim, w, Color3.fromRGB(255, 120, 120), 0.4) sound("Punch", r2, 0.5) end) end
		end
		if victim == player.Character then flashNote("THUMB WAR! you're locked in") end
		if char == player.Character then flashNote("1, 2, 3, 4, I declare a THUMB WAR") end
	elseif kind == "thumbWin" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 90, 90), 16, 14, 0.4) ringFx(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(255, 90, 90), 1, 8, 0.35) end
		V197.pop(victim, "PINNED!", Color3.fromRGB(255, 90, 90), 1)
	elseif kind == "frogLeap" then -- v197 Frog: leapfrog
		local char, from, f, dist, T = a[1], a[2], a[3], a[4] or 12, a[5] or 0.6
		if typeof(from) == "Vector3" then
			sound("Boing", from, 1)
			ringFx(from - Vector3.new(0, 2.7, 0), Color3.fromRGB(110, 210, 90), 1, 6, 0.3)
		end
		if char == player.Character then flashNote("LEAPFROG!") end
	elseif kind == "frogSquash" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 1) burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(110, 210, 90), 12, 10, 0.35) end
		V197.pop(victim, "SQUASHED!", Color3.fromRGB(120, 220, 90), 0.9)
	elseif kind == "sharkOn" then -- v197 Shark: fin circles, then chomp
		local char, victim, T = a[1], a[2], a[3] or 2
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Bubbles", vr, 0.8)
			local fin = V197.model("Shark", 6)
			if fin then
				Debris:AddItem(fin, T)
				task.spawn(function()
					local t0 = os.clock()
					while fin.Parent and vr.Parent do
						local u = os.clock() - t0
						local r = 5 - 3 * math.min(1, u / T)
						local ang = u * (5 + u * 2)
						local c = vr.Position - Vector3.new(0, 3.2, 0)
						local p = c + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
						local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang))
						pcall(function() fin:PivotTo(CFrame.lookAt(p, p + tang)) end)
						if math.random() < 0.3 then burst(p + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 235, 255), 2, 3, 0.25) end
						task.wait()
					end
				end)
			end
			for k = 0, 3 do task.delay(k * T / 4, function() if vr.Parent then sound("Drum", vr, 0.4 + k * 0.15) end end) end
		end
		if victim == player.Character then flashNote("dun-dun... JUMP at the last second!") end
	elseif kind == "sharkChomp" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("TrapSnap", pos, 1) sound("Splat", pos, 0.7)
			burst(pos - Vector3.new(0, 1.5, 0), Color3.fromRGB(140, 210, 255), 20, 16, 0.5)
			ringFx(pos - Vector3.new(0, 2.7, 0), Color3.fromRGB(140, 210, 255), 1, 9, 0.4)
		end
		V197.pop(victim, "CHOMP!", Color3.fromRGB(150, 200, 255), 1)
	elseif kind == "sharkMiss" then
		local char, pos, victim = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2, 0), Color3.fromRGB(200, 235, 255), 10, 8, 0.35) end
		if victim then V197.pop(victim, "DODGED!", Color3.fromRGB(200, 255, 200), 0.9) end
		if char == player.Character then flashNote(victim and "they jumped it!" or "nobody close enough") end
	elseif kind == "islandOn" then -- v197 Ukulele: island time
		local char, c, R, dur = a[1], a[2], a[3] or 16, a[4] or 4
		if typeof(c) == "Vector3" then
			sound("Drum", c, 0.6)
			ringFx(c - Vector3.new(0, 2.7, 0), Color3.fromRGB(255, 200, 110), 1, R * 2, 0.6)
			for k = 1, 6 do local ang = k * math.pi / 3 burst(c + Vector3.new(math.cos(ang) * R * 0.5, 1, math.sin(ang) * R * 0.5), Color3.fromRGB(255, 120, 170), 4, 3, 0.4) end
		end
		if char == player.Character then flashNote("ISLAND TIME: they're on vacation") end
	elseif kind == "islandIn" then
		local char, victim, dur = a[1], a[2], a[3] or 4
		V197.pop(victim, "~ island time ~", Color3.fromRGB(255, 200, 110), 1.4)
		if victim == player.Character then flashNote("island time... so... slow...") end
	elseif kind == "tumbleOn" then -- v197 Tumbleweed: tumble
		local char, start, f, L, sp = a[1], a[2], a[3], a[4] or 30, a[5] or 18
		if typeof(start) == "Vector3" and typeof(f) == "Vector3" then
			sound("Wind", start, 1)
			local tw = V197.model("Tumbleweed", 11)
			if tw then
				Debris:AddItem(tw, L / sp + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					local axis = Vector3.new(-f.Z, 0, f.X)
					while tw.Parent do
						local u = os.clock() - t0
						local d = math.min(u * sp, L)
						local p = start + f * d + Vector3.new(0, -0.9 + math.abs(math.sin(u * 7)) * 0.9, 0)
						pcall(function() tw:PivotTo(CFrame.new(p) * CFrame.fromAxisAngle(axis, -d / 2)) end)
						if math.random() < 0.25 then burst(p - Vector3.new(0, 1.6, 0), Color3.fromRGB(200, 170, 120), 3, 3, 0.4) end
						if d >= L then break end
						task.wait()
					end
				end)
			end
		end
		if char == player.Character then flashNote("TUMBLE!") end
	elseif kind == "tumbleCatch" then
		local char, victim = a[1], a[2]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then sound("Whoosh", vr, 0.7) burst(vr.Position, Color3.fromRGB(190, 150, 90), 10, 6, 0.35) end
		V197.pop(victim, "TANGLED!", Color3.fromRGB(220, 180, 110), 0.9)
		if victim == player.Character then flashNote("caught in a tumbleweed!") end
	elseif kind == "tumbleEnd" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 170, 120), 16, 10, 0.4) end
	elseif kind == "lunchOpen" then -- v197 Lunchbox: snack attack
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("CanOpen", pos, 1) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 220, 80), 8, 6, 0.3) end
		if char == player.Character then flashNote("SNACK ATTACK!") end
	elseif kind == "lunchSnack" then
		local char, from, victim, which, T = a[1], a[2], a[3], a[4], a[5] or 0.4
		local col = ({ apple = Color3.fromRGB(220, 40, 40), sandwich = Color3.fromRGB(240, 200, 120), juice = Color3.fromRGB(255, 160, 40) })[which] or Color3.new(1, 1, 1)
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			local s = Instance.new("Part")
			if which == "apple" then s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.9, 0.9, 0.9)
			elseif which == "sandwich" then s.Size = Vector3.new(1.1, 0.45, 1.1)
			else s.Size = Vector3.new(0.6, 0.95, 0.4) end
			s.Color = col s.Material = Enum.Material.SmoothPlastic s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Position = from s.Parent = Workspace
			Debris:AddItem(s, T + 0.2)
			sound("Throw", from, 0.8)
			task.spawn(function()
				local t0 = os.clock()
				while s.Parent do
					local k = math.clamp((os.clock() - t0) / T, 0, 1)
					s.CFrame = CFrame.new(from:Lerp(vr.Parent and vr.Position + Vector3.new(0, 1, 0) or from, k) + Vector3.new(0, math.sin(k * math.pi) * 3, 0)) * CFrame.Angles(k * 9, k * 6, 0)
					if k >= 1 then s:Destroy() break end
					task.wait()
				end
			end)
		end
	elseif kind == "lunchHit" then
		local victim, pos, which = a[1], a[2], a[3]
		local col = ({ apple = Color3.fromRGB(220, 40, 40), sandwich = Color3.fromRGB(240, 200, 120), juice = Color3.fromRGB(255, 160, 40) })[which] or Color3.new(1, 1, 1)
		if typeof(pos) == "Vector3" then sound(which == "apple" and "Pow" or "Splat", pos, 0.9) burst(pos + Vector3.new(0, 1, 0), col, 12, 9, 0.3) end
		V197.pop(victim, ({ apple = "BONK!", sandwich = "TOO FULL", juice = "SQUIRT!" })[which] or "SNACK!", col, 1)
		if victim == player.Character then flashNote(({ apple = "an apple to the face!", sandwich = "too full to run...", juice = "juice in your eyes!" })[which] or "snack attack!") end
	elseif kind == "brushOn" then -- v197 Hairbrush: tangled
		local char, victim, dur = a[1], a[2], a[3] or 4
		local r1, r2 = char and char:FindFirstChild("HumanoidRootPart"), victim and victim:FindFirstChild("HumanoidRootPart")
		local h2 = victim and victim:FindFirstChild("Head")
		if r1 and (h2 or r2) then
			sound("Whip", r1, 0.9)
			V197.tether(r1, h2 or r2, Color3.fromRGB(240, 140, 190), dur, 0.18)
		end
		V197.pop(victim, "TANGLED!", Color3.fromRGB(240, 140, 190), 1)
		if victim == player.Character then flashNote("the brush is stuck in your hair!") end
		if char == player.Character then flashNote("TANGLED: walk them to the edge!") end
	elseif kind == "brushOff" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pow", pos, 1) burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(240, 140, 190), 14, 10, 0.3) end
		V197.pop(victim, "YANK!", Color3.fromRGB(255, 160, 210), 0.9)
	elseif kind == "pandaRoll" then -- v197 Panda: panda-monium
		local char, start, victim, idx, sp, chase = a[1], a[2], a[3], a[4] or 1, a[5] or 24, a[6] or 1.8
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(start) == "Vector3" and vr then
			if idx == 1 then sound("Squeak", start, 1) end
			local pm = V197.model("Panda", 4)
			if pm then
				Debris:AddItem(pm, chase + 0.2)
				task.spawn(function()
					local pos, last, t0 = start + Vector3.new(0, 0.6, 0), os.clock(), os.clock()
					while pm.Parent and vr.Parent do
						local now = os.clock()
						local to = vr.Position - Vector3.new(0, 2.2, 0) - pos
						local fl = Vector3.new(to.X, 0, to.Z)
						if fl.Magnitude < 1.5 then break end
						pos = pos + fl.Unit * math.min(fl.Magnitude, sp * (now - last)) + Vector3.new(0, to.Y, 0) * math.min(1, (now - last) * 8)
						last = now
						local axis = Vector3.new(-fl.Unit.Z, 0, fl.Unit.X)
						pcall(function() pm:PivotTo(CFrame.new(pos) * CFrame.fromAxisAngle(axis, -(now - t0) * 12)) end)
						task.wait()
					end
					if pm.Parent then pm:Destroy() end
				end)
			end
		end
	elseif kind == "pandaBonk" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) burst(pos, Color3.fromRGB(245, 245, 245), 10, 8, 0.35) burst(pos, Color3.fromRGB(30, 30, 30), 6, 8, 0.3) end
		V197.pop(victim, "BOWLED!", Color3.fromRGB(240, 240, 240), 0.9)
	elseif kind == "pandaTired" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(240, 240, 240), 6, 4, 0.3) end
	elseif kind == "owlOn" then -- v197 Owl: night watch
		local char, dur = a[1], a[2] or 10
		local head = char and char:FindFirstChild("Head")
		if head then
			sound("Flap", head, 0.8)
			local ow = V197.model("Owl", 3.6)
			if ow then
				Debris:AddItem(ow, dur)
				task.spawn(function()
					while ow.Parent and head.Parent and (char:GetAttribute("SOPOwlUntil") or 0) > 0 do
						pcall(function() ow:PivotTo(head.CFrame * CFrame.new(1.4, 0.2, 0) * CFrame.Angles(0, math.pi, 0)) end)
						task.wait()
					end
					if ow.Parent then ow:Destroy() end
				end)
			end
		end
		if char == player.Character then flashNote("NIGHT WATCH: the owl's got your back") end
	elseif kind == "owlSwoop" then
		local char, victim, out, CT = a[1], a[2], a[3], a[4] or 0.8
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Flap", vr, 1.2)
			local ow = V197.model("Owl", 5)
			if ow then
				Debris:AddItem(ow, CT + 0.6)
				task.spawn(function()
					local t0 = os.clock()
					while ow.Parent and vr.Parent do
						local u = os.clock() - t0
						local look = typeof(out) == "Vector3" and out or Vector3.new(0, 0, -1)
						pcall(function() ow:PivotTo(CFrame.lookAt(vr.Position + Vector3.new(0, 3.2, 0), vr.Position + Vector3.new(0, 3.2, 0) + look) * CFrame.Angles(math.sin(u * 20) * 0.15, 0, 0)) end)
						if u > CT then break end
						task.wait()
					end
					if ow.Parent then
						local p = ow:GetPivot()
						for k = 1, 10 do pcall(function() ow:PivotTo(p + Vector3.new(0, k * 1.2, 0)) end) task.wait(0.03) end
						ow:Destroy()
					end
				end)
			end
		end
		V197.pop(victim, "SWOOPED!", Color3.fromRGB(230, 200, 150), 1)
		if victim == player.Character then flashNote("an OWL got you!") end
	elseif kind == "owlDrop" then
		local char, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 100, 58), 8, 6, 0.3) end
	elseif kind == "owlOff" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position + Vector3.new(1.4, 2, 0), Color3.fromRGB(150, 100, 58), 8, 6, 0.3) end
	elseif kind == "cornLand" then -- v197 Corn: kernel pop
		local spot, popT, delayT = a[1], a[2] or 2.4, a[3] or 0.5
		if typeof(spot) == "Vector3" then
			sound("Fuse", spot, 0.6)
			local cob = V197.model("Corn", 6)
			if cob then
				pcall(function() cob:PivotTo(CFrame.new(spot + Vector3.new(0, 0.6, 0)) * CFrame.Angles(math.pi / 2, math.random() * 6.28, 0)) end)
				Debris:AddItem(cob, delayT + popT + 0.3)
				task.delay(delayT, function()
					local t0 = os.clock()
					while cob.Parent and os.clock() - t0 < popT do
						pcall(function() cob:PivotTo(cob:GetPivot() * CFrame.new(math.random() * 0.1 - 0.05, 0, 0)) end)
						task.wait(0.05)
					end
				end)
			end
			ringFx(spot + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 220, 80), 1, 18, 0.5)
		end
	elseif kind == "cornPop" then
		local spot, victim = a[1], a[2]
		if typeof(spot) == "Vector3" then
			local vr = victim and victim:FindFirstChild("HumanoidRootPart")
			local tgt = vr and vr.Position or (spot + Vector3.new(math.random() * 10 - 5, 0, math.random() * 10 - 5))
			local k = Instance.new("Part") k.Shape = Enum.PartType.Ball k.Size = Vector3.new(0.7, 0.7, 0.7) k.Color = Color3.fromRGB(255, 252, 235) k.Material = Enum.Material.SmoothPlastic
			k.Anchored = true k.CanCollide = false k.CanQuery = false k.CanTouch = false k.CastShadow = false k.Position = spot + Vector3.new(0, 1, 0) k.Parent = Workspace
			Debris:AddItem(k, 0.5)
			local from = k.Position
			task.spawn(function()
				local t0 = os.clock()
				while k.Parent do
					local u = math.clamp((os.clock() - t0) / 0.3, 0, 1)
					k.Position = from:Lerp(tgt, u) + Vector3.new(0, math.sin(u * math.pi) * 4, 0)
					if u >= 1 then k:Destroy() break end
					task.wait()
				end
			end)
			sound("BubblePop", spot, 0.5)
			if vr then V197.pop(victim, "POP!", Color3.fromRGB(255, 230, 120), 0.5) end
		end
	elseif kind == "cornDone" then
		local spot = a[1]
		if typeof(spot) == "Vector3" then burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(255, 250, 220), 12, 8, 0.35) end
	elseif kind == "stapled" then -- v197 Stapler
		local victim, pos, pin = a[1], a[2], a[3] or 1.2
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("TrapSnap", vr, 0.8)
			for _, off in ipairs({ Vector3.new(-0.6, -2.9, 0), Vector3.new(0.6, -2.9, 0) }) do
				local st = Instance.new("Part") st.Size = Vector3.new(0.9, 0.12, 0.25) st.Color = Color3.fromRGB(200, 205, 215) st.Material = Enum.Material.Metal
				st.Anchored = true st.CanCollide = false st.CanQuery = false st.CanTouch = false st.CastShadow = false st.Position = vr.Position + off st.Parent = Workspace
				Debris:AddItem(st, pin)
			end
		end
		V197.pop(victim, "STAPLED!", Color3.fromRGB(220, 225, 235), 0.9)
		if victim == player.Character then flashNote("stapled to the floor!") end
	elseif kind == "sprinklerOn" then -- v197 Sprinkler: tick-tick-tick (drawn from the server's clock: no per-tick remotes)
		local m, pos, face, R, life, arc, per, slow, arm = a[1], a[2], a[3], a[4] or 16, a[5] or 8.6, a[6] or 140, a[7] or 2.4, a[8] or 2.0, a[9] or 0.4
		if typeof(pos) == "Vector3" and typeof(face) == "Vector3" then
			sound("Splat", pos, 0.6)
			task.spawn(function()
				local t0 = os.clock()
				local half = math.rad(arc / 2)
				local lastTick = 0
				while os.clock() - t0 < life and (not m or m.Parent) do
					local u = os.clock() - t0
					local kk = u % per
					local fast = kk >= slow
					local ang = fast and (half - 2 * half * ((kk - slow) / (per - slow))) or (-half + 2 * half * (kk / slow))
					local jet = Vector3.new(face.X * math.cos(ang) - face.Z * math.sin(ang), 0, face.X * math.sin(ang) + face.Z * math.cos(ang))
					if fast or os.clock() - lastTick > 0.18 then
						lastTick = os.clock()
						for d = 3, R, fast and 2.5 or 3.5 do
							local w = Instance.new("Part") w.Shape = Enum.PartType.Ball w.Size = Vector3.new(0.6, 0.6, 0.6) w.Color = Color3.fromRGB(150, 210, 255) w.Material = Enum.Material.Glass w.Transparency = 0.3
							w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false
							w.Position = pos + jet * d + Vector3.new(0, 1 + math.sin(d / R * math.pi) * 2.5, 0) w.Parent = Workspace
							TweenService:Create(w, TweenInfo.new(0.35), { Transparency = 1, Position = w.Position - Vector3.new(0, 1, 0) }):Play()
							Debris:AddItem(w, 0.35)
						end
						if not fast then sound("Squeak", pos, 0.15) end
					end
					task.wait(fast and 0.05 or 0.06)
				end
			end)
		end
	elseif kind == "sprinkled" then
		local victim, pos, fast = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 210, 255), fast and 14 or 6, fast and 10 or 5, 0.3) end
		if fast then V197.pop(victim, "WHOOSH!", Color3.fromRGB(150, 210, 255), 0.8) end
	elseif kind == "tentSet" then -- v197 Tent: pop-up
		local m, pos, arm = a[1], a[2], a[3] or 0.35
		if typeof(pos) == "Vector3" then ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 160, 60), 1, 12, arm) end
		if m and m.Parent then
			pcall(function()
				local pv = m:GetPivot()
				local sc = m:GetScale()
				m:ScaleTo(sc * 0.2)
				m:PivotTo(pv)
				task.delay(arm, function() if m.Parent then m:ScaleTo(sc) m:PivotTo(pv) end end)
			end)
		end
	elseif kind == "tentPop" then
		local m, pos, R = a[1], a[2], a[3] or 6
		if typeof(pos) == "Vector3" then
			sound("Boing", pos, 1) sound("Whoosh", pos, 0.8)
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 160, 60), 1, R * 2.4, 0.4)
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 180, 90), 18, 16, 0.5)
		end
	elseif kind == "tentBounce" then
		local m, victim, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.7) burst(pos, Color3.fromRGB(255, 160, 60), 8, 8, 0.3) end
	elseif kind == "radioBuild" then -- v197 Radio: bass drop
		local m, pos, build, R = a[1], a[2], a[3] or 2.6, a[4] or 15
		if typeof(pos) == "Vector3" then
			ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(255, 80, 80), R * 2, R * 2, build)
			task.spawn(function()
				local t0 = os.clock()
				local n = 0
				while os.clock() - t0 < build do
					local u = (os.clock() - t0) / build
					n += 1
					sound("Drum", pos, 0.3 + u * 0.6)
					ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(150, 225, 200), 1, R * 2 * (0.4 + u * 0.6), 0.3)
					task.wait(0.45 - u * 0.33)
				end
			end)
		end
	elseif kind == "radioDrop" then
		local m, pos, R = a[1], a[2], a[3] or 15
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 1.2) sound("Thunder", pos, 0.6)
			for k = 0, 2 do task.delay(k * 0.08, function() ringFx(pos + Vector3.new(0, 0.3 + k, 0), Color3.fromRGB(150, 225, 200), 2, R * 2.2, 0.45) end) end
			burst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(150, 225, 200), 24, 20, 0.6)
			local cam = Workspace.CurrentCamera
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if cam and r and (r.Position - pos).Magnitude < R * 1.6 then
				task.spawn(function() for k = 1, 8 do cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * 0.4, (math.random() - 0.5) * 0.4, 0) task.wait() end end)
			end
		end
	elseif kind == "bagelHop" then -- v190 Bagel: everything bagel
		local char, from, victim, b, T = a[1], a[2], a[3], a[4] or 1, a[5] or 0.22
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			if b == 1 then sound("Throw", from, 1) end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Bagel")
			local bg = tpl and tpl:Clone()
			if bg then
				pcall(function() bg:ScaleTo(7) end)
				for _, q in ipairs(bg:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				bg.Parent = Workspace
				Debris:AddItem(bg, T + 0.2)
				task.spawn(function()
					local t0 = os.clock()
					while bg.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * (3 + b * 0.4), 0)
						pcall(function() bg:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 18, 0) * CFrame.Angles(math.pi / 2, 0, 0)) end)
						if k >= 1 then bg:Destroy() break end
						task.wait()
					end
				end)
			end
			task.delay(T, function()
				if not vr.Parent then return end
				sound("Boing", vr, 0.8 + b * 0.12)
				burst(vr.Position + Vector3.new(0, 1, 0), Color3.fromRGB(250, 240, 210), 6 + b * 2, 8, 0.25)
				local head = victim:FindFirstChild("Head")
				if head then
					local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(90, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 140
					local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "x" .. b tl.TextColor3 = Color3.fromRGB(255, 200, 90)
					tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
					bb.Adornee = head bb.Parent = head
					TweenService:Create(bb, TweenInfo.new(0.7), { StudsOffset = Vector3.new(0, 5, 0) }):Play()
					Debris:AddItem(bb, 0.7)
				end
			end)
		end
		if victim == player.Character then flashNote("BAGELED!") end
	elseif kind == "bagelEnd" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(240, 230, 200), 10, 6, 0.3) end
	elseif kind == "bagelMiss" or kind == "snipMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 220, 200), 8, 5, 0.3) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "torpedoOn" then -- v190 Periscope: torpedo under the floor
		local char, start, f, L, sp = a[1], a[2], a[3], a[4] or 36, a[5] or 30
		if typeof(start) == "Vector3" and typeof(f) == "Vector3" then
			sound("Bubbles", start, 1) sound("Whoosh", start, 0.6)
			local floorY = start.Y - 2.9
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < L / sp + 0.05 do
					local d = math.min((os.clock() - t0) * sp, L)
					local p = Vector3.new(start.X, floorY + 0.3, start.Z) + f * d
					burst(p, Color3.fromRGB(200, 235, 255), 3, 4, 0.3)
					local w = Instance.new("Part") w.Shape = Enum.PartType.Cylinder w.Size = Vector3.new(0.1, 1.6, 1.6) w.Color = Color3.fromRGB(120, 200, 255) w.Material = Enum.Material.Neon w.Transparency = 0.5
					w.Anchored = true w.CanCollide = false w.CanQuery = false w.CanTouch = false w.CastShadow = false w.CFrame = CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2) w.Parent = Workspace
					TweenService:Create(w, TweenInfo.new(0.5), { Transparency = 1, Size = Vector3.new(0.1, 3, 3) }):Play()
					Debris:AddItem(w, 0.5)
					task.wait(0.06)
				end
			end)
		end
		if char == player.Character then flashNote("TORPEDO away!") end
	elseif kind == "torpedoBoom" then
		local char, pos, victim = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Boom", pos, 0.9) sound("Bubbles", pos, 1.3)
			local base = pos - Vector3.new(0, 2.8, 0)
			for k = 0, 5 do task.delay(k * 0.04, function() burst(base + Vector3.new(0, k * 1.6, 0), Color3.fromRGB(140, 210, 255), 12, 12, 0.5) end) end
			ringFx(base, Color3.fromRGB(140, 210, 255), 1, 9, 0.4)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Periscope")
			local pm = tpl and tpl:Clone()
			if pm then
				pcall(function() pm:ScaleTo(6) end)
				for _, q in ipairs(pm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pm:PivotTo(CFrame.new(base - Vector3.new(0, 3, 0)))
				pm.Parent = Workspace
				Debris:AddItem(pm, 1.2)
				task.spawn(function()
					local t0 = os.clock()
					while pm.Parent do
						local u = os.clock() - t0
						local h = u < 0.25 and (u / 0.25) * 4 or (u < 0.8 and 4 or 4 - (u - 0.8) * 10)
						pcall(function() pm:PivotTo(CFrame.new(base + Vector3.new(0, h - 3, 0)) * CFrame.Angles(0, u * 6, 0)) end)
						task.wait()
					end
				end)
			end
		end
		if victim == player.Character then flashNote("TORPEDOED from below!") end
	elseif kind == "torpedoFizzle" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos - Vector3.new(0, 2.6, 0), Color3.fromRGB(200, 235, 255), 10, 6, 0.4) end
	elseif kind == "thermalOn" then -- v190 Thermos: thermal column
		local char, c, R, dur = a[1], a[2], a[3] or 7, a[4] or 5
		if typeof(c) == "Vector3" then
			sound("Whoosh", c, 0.8) sound("Bubbles", c, 0.6)
			local col = Instance.new("Part") col.Shape = Enum.PartType.Cylinder col.Size = Vector3.new(16, R * 2, R * 2) col.Color = Color3.fromRGB(255, 170, 110)
			col.Material = Enum.Material.ForceField col.Transparency = 0.3 col.Anchored = true col.CanCollide = false col.CanQuery = false col.CanTouch = false col.CastShadow = false
			col.CFrame = CFrame.new(c + Vector3.new(0, 5, 0)) * CFrame.Angles(0, 0, math.pi / 2) col.Parent = Workspace
			Debris:AddItem(col, dur + 0.3)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 160, 100), 1, R * 2, 0.5)
			task.spawn(function()
				local t0 = os.clock()
				while col.Parent and os.clock() - t0 < dur do
					local ang, rr = math.random() * math.pi * 2, math.random() * R
					local p = c + Vector3.new(math.cos(ang) * rr, -2.5, math.sin(ang) * rr)
					local s = Instance.new("Part") s.Shape = Enum.PartType.Ball s.Size = Vector3.new(0.8, 0.8, 0.8) s.Color = Color3.fromRGB(255, 245, 235) s.Material = Enum.Material.SmoothPlastic s.Transparency = 0.4
					s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false s.CastShadow = false s.Position = p s.Parent = Workspace
					TweenService:Create(s, TweenInfo.new(1.2), { Position = p + Vector3.new(0, 12, 0), Transparency = 1, Size = Vector3.new(2, 2, 2) }):Play()
					Debris:AddItem(s, 1.2)
					task.wait(0.08)
				end
			end)
		end
		if char == player.Character then flashNote("THERMAL! knock the floaters") end
	elseif kind == "thermalIn" then
		local char, victim = a[1], a[2]
		if victim == player.Character then flashNote("floating in hot air...") end
		local r = victim and victim:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.5) end
	elseif kind == "thermalHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(255, 180, 120), 10, 10, 0.4) end
	elseif kind == "thermalOff" then
		local char, c = a[1], a[2]
		if typeof(c) == "Vector3" then burst(c + Vector3.new(0, 4, 0), Color3.fromRGB(255, 240, 230), 12, 6, 0.6) end
	elseif kind == "snipOn" then -- v190 Lobster: snip snip
		local char, from, victim, T = a[1], a[2], a[3], a[4] or 0.35
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Lobster")
			local lb = tpl and tpl:Clone()
			if lb then
				pcall(function() lb:ScaleTo(6) end)
				for _, q in ipairs(lb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				lb.Parent = Workspace
				Debris:AddItem(lb, T + 0.9)
				task.spawn(function()
					local t0 = os.clock()
					while lb.Parent do
						local u = os.clock() - t0
						local k = math.clamp(u / T, 0, 1)
						local tgt = vr.Parent and vr.Position or from
						local p = from:Lerp(tgt, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
						local look = Vector3.new(tgt.X - from.X, 0, tgt.Z - from.Z)
						if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
						local snap = (k >= 1) and math.sin(u * 30) * 0.25 or 0
						pcall(function() lb:PivotTo(CFrame.lookAt(p, p + look.Unit) * CFrame.Angles(snap, 0, 0)) end)
						if u > T + 0.8 then lb:Destroy() break end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "snipped" then
		local char, victim, pos, toolName, cut, left = a[1], a[2], a[3], a[4] or "", a[5] or 0, a[6] or -1
		if typeof(pos) == "Vector3" then
			sound("Chain", pos, 1.4) sound("Splat", pos, 0.6)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 70, 60), 12, 10, 0.3)
			local head = victim and victim:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(170, 44) bb.StudsOffset = Vector3.new(0, 3.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(255, 110, 90)
				tl.Text = (cut > 0 and toolName ~= "") and ("SNIP! " .. toolName .. (left == 0 and " gone" or (" -" .. cut))) or "PINCH!"
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				TweenService:Create(bb, TweenInfo.new(1.1), { StudsOffset = Vector3.new(0, 5.5, 0) }):Play()
				Debris:AddItem(bb, 1.1)
			end
		end
		if victim == player.Character and cut > 0 then flashNote(left == 0 and "your item got SNIPPED!" or "SNIP! half your uses are gone") end
	elseif kind == "llamaOn" then -- v190 Llama: spit + buck kick
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Squeak", pos, 0.6) burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(240, 230, 215), 10, 6, 0.4) end
	elseif kind == "llamaSpit" then
		local m, from, victim = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Splat", from, 0.7)
			local g = Instance.new("Part") g.Shape = Enum.PartType.Ball g.Size = Vector3.new(0.9, 0.9, 0.9) g.Color = Color3.fromRGB(170, 220, 120) g.Material = Enum.Material.Glass g.Transparency = 0.2
			g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Position = from g.Parent = Workspace
			Debris:AddItem(g, 0.3)
			task.spawn(function()
				local t0 = os.clock()
				while g.Parent do
					local k = math.clamp((os.clock() - t0) / 0.25, 0, 1)
					g.Position = from:Lerp(vr.Parent and vr.Position + Vector3.new(0, 1.2, 0) or from, k) + Vector3.new(0, math.sin(k * math.pi) * 1.5, 0)
					if k >= 1 then
						burst(g.Position, Color3.fromRGB(170, 220, 120), 12, 8, 0.35)
						sound("Splat", g.Position, 1)
						g:Destroy() break
					end
					task.wait()
				end
			end)
			if typeof(m) == "Instance" and m.Parent then
				local cf0 = m:GetPivot()
				task.spawn(function()
					for i = 1, 6 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(math.sin(i * 1.3) * 0.12 * (1 - i / 7), 0, 0)) task.wait(0.03) end
					if m.Parent then m:PivotTo(cf0) end
				end)
			end
		end
		if victim == player.Character then flashNote("PTOO! the llama spat on you") end
	elseif kind == "llamaKick" then
		local m, victim, pos = a[1], a[2], a[3]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then sound("BatHit", vr, 1.1) burst(vr.Position, Color3.fromRGB(240, 230, 215), 14, 14, 0.4) end
		if typeof(m) == "Instance" and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				-- rear up: tip forward onto the front legs, back legs kick out
				for i = 1, 8 do if not m.Parent then break end m:PivotTo(cf0 * CFrame.Angles(-math.sin(i / 8 * math.pi) * 0.45, 0, 0)) task.wait(0.03) end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if victim == player.Character then flashNote("never stand behind a llama!") end
	elseif kind == "jinxOn" then -- v188 Salt Shaker: spilled salt, jinxed
		local char, from, victim, dur = a[1], a[2], a[3], a[4] or 8
		local head = victim and victim:FindFirstChild("Head")
		if typeof(from) == "Vector3" and head then
			sound("Throw", from, 0.8)
			for k = 1, 6 do
				local g = Instance.new("Part") g.Shape = Enum.PartType.Ball g.Size = Vector3.new(0.35, 0.35, 0.35) g.Color = Color3.fromRGB(250, 250, 255) g.Material = Enum.Material.SmoothPlastic
				g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Parent = Workspace
				local to = head.Position + Vector3.new(math.random() * 2 - 1, 1.5 + math.random(), math.random() * 2 - 1)
				g.Position = from + Vector3.new(0, 2, 0)
				TweenService:Create(g, TweenInfo.new(0.3 + k * 0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = to }):Play()
				Debris:AddItem(g, 0.45 + k * 0.04)
			end
			task.delay(0.35, function()
				if not head.Parent then return end
				sound("Shrink", head, 0.7)
				burst(head.Position + Vector3.new(0, 1.2, 0), Color3.fromRGB(245, 245, 255), 14, 6, 0.3)
				local bb = Instance.new("BillboardGui") bb.Name = "SOPJinxTag" bb.Size = UDim2.fromOffset(130, 40) bb.StudsOffset = Vector3.new(0, 3.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "JINXED" tl.TextColor3 = Color3.fromRGB(190, 120, 255)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				Debris:AddItem(bb, dur)
				-- a little cloud of salt keeps drizzling on them
				local att = Instance.new("Attachment") att.Name = "SOPJinxSalt" att.Position = Vector3.new(0, 2.2, 0) att.Parent = head
				local pe = Instance.new("ParticleEmitter") pe.Color = ColorSequence.new(Color3.fromRGB(250, 250, 255)) pe.Size = NumberSequence.new(0.12)
				pe.Rate = 18 pe.Lifetime = NumberRange.new(0.6, 0.9) pe.Speed = NumberRange.new(1, 2) pe.SpreadAngle = Vector2.new(40, 40) pe.Acceleration = Vector3.new(0, -14, 0)
				pe.LightEmission = 0.3 pe.Parent = att
				Debris:AddItem(att, dur)
			end)
		end
		if victim == player.Character then flashNote("JINXED! your items might BACKFIRE") end
		if char == player.Character and victim then flashNote("salt spilled... bad luck for them") end
	elseif kind == "jinxBackfire" then
		local char, id, pos = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1) sound("Zap", pos, 0.6)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(245, 245, 255), 20, 14, 0.35)
			burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(80, 70, 90), 10, 8, 0.6)
			local head = char and char:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Size = UDim2.fromOffset(150, 44) bb.StudsOffset = Vector3.new(0, 4.6, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "BACKFIRE!" tl.TextColor3 = Color3.fromRGB(255, 120, 90)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				TweenService:Create(bb, TweenInfo.new(0.9), { StudsOffset = Vector3.new(0, 6.5, 0) }):Play()
				Debris:AddItem(bb, 0.9)
			end
		end
		if char == player.Character then flashNote("BACKFIRE! bad luck...") end
	elseif kind == "jinxMiss" or kind == "barrowMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(230, 230, 240), 8, 5, 0.3) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "blubberOn" then -- v188 Walrus: blubber
		local char, dur = a[1], a[2] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		if r then
			sound("Boing", r, 1)
			local old = char:FindFirstChild("SOPBlubber") if old then old:Destroy() end
			local f = Instance.new("Folder") f.Name = "SOPBlubber" f.Parent = char
			local b = Instance.new("Part") b.Name = "Blob" b.Shape = Enum.PartType.Ball b.Size = Vector3.new(6.4, 6.4, 6.4) b.Color = Color3.fromRGB(150, 110, 85)
			b.Material = Enum.Material.SmoothPlastic b.Transparency = 0.6 b.CanCollide = false b.CanQuery = false b.CanTouch = false b.Massless = true b.CastShadow = false
			b.CFrame = r.CFrame b.Parent = f
			local w = Instance.new("WeldConstraint") w.Part0 = r w.Part1 = b w.Parent = b
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Walrus")
			local wm = tpl and head and tpl:Clone()
			if wm then
				pcall(function() wm:ScaleTo(5) end)
				for _, q in ipairs(wm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				wm:PivotTo(head.CFrame * CFrame.new(0, 1.5, 0))
				wm.Parent = f
				for _, q in ipairs(wm:GetDescendants()) do if q:IsA("BasePart") then local ww = Instance.new("WeldConstraint") ww.Part0 = head ww.Part1 = q ww.Parent = q end end
			end
			TweenService:Create(b, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(7, 7, 7) }):Play()
			Debris:AddItem(f, dur + 0.2)
		end
		if char == player.Character then flashNote("BLUBBER! bump into them") end
	elseif kind == "blubberBounce" or kind == "blubberWobble" then
		local char, victim, pos = a[1], a[2], a[3]
		if kind == "blubberWobble" then pos = a[2] end
		local f = char and char:FindFirstChild("SOPBlubber")
		local b = f and f:FindFirstChild("Blob")
		if b then
			b.Size = Vector3.new(8, 6, 8)
			TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = Vector3.new(7, 7, 7) }):Play()
		end
		if typeof(pos) == "Vector3" then sound("Boing", pos, kind == "blubberBounce" and 1.1 or 0.6) burst(pos, Color3.fromRGB(170, 130, 100), 8, 8, 0.4) end
	elseif kind == "blubberOff" then
		local char = a[1]
		local f = char and char:FindFirstChild("SOPBlubber") if f then f:Destroy() end
	elseif kind == "barrowOn" then -- v188 Wheelbarrow: runaway barrow
		local char, from, victim, dur = a[1], a[2], a[3], a[4] or 5
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr then
			sound("Throw", from, 0.8) sound("Whoosh", vr, 0.8)
			local old = victim:FindFirstChild("SOPBarrow") if old then old:Destroy() end
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Wheelbarrow")
			local wb = tpl and tpl:Clone()
			if wb then
				wb.Name = "SOPBarrow"
				pcall(function() wb:ScaleTo(7) end)
				local wheel = {}
				for _, q in ipairs(wb:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true if q.Name == "Wheelbarrow_Wheel" or q.Name == "Wheelbarrow_Hub" then table.insert(wheel, q) end end end
				-- the tray sits under their seat, the wheel out in front
				wb:PivotTo(vr.CFrame * CFrame.new(0, -2.2, 2.6))
				wb.Parent = victim
				for _, q in ipairs(wb:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = q w.Parent = q end end
				Debris:AddItem(wb, dur + 0.2)
				task.spawn(function()
					while wb.Parent and vr.Parent do
						if math.random() < 0.25 then burst(vr.Position - Vector3.new(0, 2.6, 0), Color3.fromRGB(150, 120, 90), 2, 4, 0.35) end
						task.wait(0.1)
					end
				end)
			end
			local head = victim:FindFirstChild("Head")
			if head then
				local bb = Instance.new("BillboardGui") bb.Name = "SOPBarrowTag" bb.Size = UDim2.fromOffset(150, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
				local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "NO BRAKES!" tl.TextColor3 = Color3.fromRGB(255, 90, 70)
				tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = bb
				bb.Adornee = head bb.Parent = head
				Debris:AddItem(bb, dur)
			end
		end
		if victim == player.Character then flashNote("RUNAWAY BARROW! it won't stop, steer hard") end
	elseif kind == "barrowOff" then
		local victim = a[1]
		local wb = victim and victim:FindFirstChild("SOPBarrow") if wb then wb:Destroy() end
		local head = victim and victim:FindFirstChild("Head")
		local tg = head and head:FindFirstChild("SOPBarrowTag") if tg then tg:Destroy() end
	elseif kind == "clawOn" then -- v188 Robot Arm: claw machine
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Zap", pos, 0.5) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(250, 200, 40), 1, 10, 0.5) end
	elseif kind == "clawGrab" then
		local m, victim, apos, goal = a[1], a[2], a[3], a[4]
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if vr and typeof(m) == "Instance" then
			sound("Chain", vr, 1) sound("Zap", vr, 0.7)
			local tip
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "RobotArm_Claw" then tip = q end end
			local f = Instance.new("Folder") f.Name = "SOPClawFx" f.Parent = victim
			-- 3 steel prongs round their shoulders
			for k = 0, 2 do
				local ang = k * math.pi * 2 / 3
				local pr = Instance.new("Part") pr.Size = Vector3.new(0.35, 2.4, 0.35) pr.Color = Color3.fromRGB(190, 195, 205) pr.Material = Enum.Material.Metal
				pr.CanCollide = false pr.CanQuery = false pr.CanTouch = false pr.Massless = true
				pr.CFrame = vr.CFrame * CFrame.new(math.cos(ang) * 1.5, 1.6, math.sin(ang) * 1.5) * CFrame.Angles(math.sin(ang) * 0.5, 0, -math.cos(ang) * 0.5)
				pr.Parent = f
				local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = pr w.Parent = pr
			end
			local hub = Instance.new("Part") hub.Size = Vector3.new(1.4, 0.5, 1.4) hub.Color = Color3.fromRGB(250, 200, 40) hub.Material = Enum.Material.Metal
			hub.CanCollide = false hub.CanQuery = false hub.CanTouch = false hub.Massless = true hub.CFrame = vr.CFrame * CFrame.new(0, 2.9, 0) hub.Parent = f
			local wh = Instance.new("WeldConstraint") wh.Part0 = vr wh.Part1 = hub wh.Parent = hub
			local cable = Instance.new("Part") cable.Name = "Cable" cable.Size = Vector3.new(0.25, 0.25, 1) cable.Color = Color3.fromRGB(60, 60, 70) cable.Material = Enum.Material.Metal
			cable.Anchored = true cable.CanCollide = false cable.CanQuery = false cable.CanTouch = false cable.CastShadow = false cable.Parent = Workspace
			Debris:AddItem(f, 5) Debris:AddItem(cable, 5)
			-- where they're going: a red target ring over the drop
			if typeof(goal) == "Vector3" then
				local mk = Instance.new("Part") mk.Shape = Enum.PartType.Cylinder mk.Size = Vector3.new(0.2, 5, 5) mk.Color = Color3.fromRGB(255, 70, 60) mk.Material = Enum.Material.Neon mk.Transparency = 0.4
				mk.Anchored = true mk.CanCollide = false mk.CanQuery = false mk.CanTouch = false mk.CFrame = CFrame.new(goal - Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.pi / 2) mk.Parent = Workspace
				Debris:AddItem(mk, 2.6)
			end
			task.spawn(function()
				local base = typeof(apos) == "Vector3" and apos or vr.Position
				while f.Parent and cable.Parent and vr.Parent do
					local top = tip and tip.Parent and tip.Position or (base + Vector3.new(0, 8, 0))
					local hp = hub.Position
					local L = (top - hp).Magnitude
					if L > 0.1 then cable.Size = Vector3.new(0.25, 0.25, L) cable.CFrame = CFrame.lookAt(hp:Lerp(top, 0.5), top) end
					task.wait()
				end
				if cable.Parent then cable:Destroy() end
			end)
		end
		if victim == player.Character then flashNote("CLAW MACHINE! you're the prize") end
	elseif kind == "clawDrop" then
		local m, victim, pos, why = a[1], a[2], a[3], a[4]
		local f = victim and victim:FindFirstChild("SOPClawFx")
		if f then f:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Chain", pos, 0.8)
			if why == "drop" then sound("Squeak", pos, 1) burst(pos, Color3.fromRGB(250, 200, 40), 14, 10, 0.4) end
		end
		if victim == player.Character and why == "drop" then flashNote("dropped!") end
	elseif kind == "topsyOn" then -- v188 Mushroom Lamp: topsy-turvy
		local m, pos, R, dur = a[1], a[2], a[3] or 12, a[4] or 8
		if typeof(pos) == "Vector3" then
			sound("GravHum", pos, 0.8)
			local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.15, R * 2, R * 2) ring.Color = Color3.fromRGB(255, 120, 200)
			ring.Material = Enum.Material.Neon ring.Transparency = 0.82 ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false
			ring.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2) ring.Parent = Workspace
			Debris:AddItem(ring, dur + 0.6)
			local light
			if typeof(m) == "Instance" then
				for _, q in ipairs(m:GetDescendants()) do
					if q:IsA("BasePart") and q.Name == "MushroomLamp_Glow" then
						light = Instance.new("PointLight") light.Color = Color3.fromRGB(255, 140, 210) light.Range = R light.Brightness = 2 light.Parent = q
					end
				end
			end
			task.spawn(function()
				local t0 = os.clock()
				while ring.Parent and os.clock() - t0 < dur + 0.5 do
					local s = (os.clock() - t0) * 3
					ring.Transparency = 0.78 + math.sin(s) * 0.06
					ring.Color = Color3.fromHSV((0.85 + math.sin(s * 0.5) * 0.08) % 1, 0.55, 1)
					if math.random() < 0.3 then
						local ang, rr = math.random() * math.pi * 2, math.random() * R
						burst(pos + Vector3.new(math.cos(ang) * rr, 0.6 + math.random() * 2, math.sin(ang) * rr), Color3.fromHSV(math.random() * 0.2 + 0.8, 0.5, 1), 1, 2, 0.3)
					end
					task.wait(0.05)
				end
				if light then light:Destroy() end
			end)
		end
	elseif kind == "topsyIn" then
		local m, victim, linger = a[1], a[2], a[3] or 1.5
		local head = victim and victim:FindFirstChild("Head")
		if head and not head:FindFirstChild("SOPTopsyTag") then
			sound("GravHum", head, 0.5)
			local bb = Instance.new("BillboardGui") bb.Name = "SOPTopsyTag" bb.Size = UDim2.fromOffset(170, 40) bb.StudsOffset = Vector3.new(0, 3, 0) bb.AlwaysOnTop = true bb.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "TOPSY-TURVY" tl.TextColor3 = Color3.fromRGB(255, 140, 220)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Rotation = 180 tl.Parent = bb
			bb.Adornee = head bb.Parent = head
			Debris:AddItem(bb, 10)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent do
					tl.Rotation = 180 + math.sin((os.clock() - t0) * 4) * 12
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("TOPSY-TURVY! everything is BACKWARDS") end
	elseif kind == "crepeOn" then -- v187 Pancake: roll-up
		local char, from, victim, T, dur = a[1], a[2], a[3], a[4] or 0.35, a[5] or 3
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Pancake")
			local pr = tpl and tpl:Clone()
			if pr then
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Pancake_Plate" then q:Destroy() end end
				pcall(function() pr:ScaleTo(6) end)
				for _, q in ipairs(pr:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pr.Parent = Workspace
				Debris:AddItem(pr, T + 0.3)
				task.spawn(function()
					local t0 = os.clock()
					while pr.Parent do
						local k = math.clamp((os.clock() - t0) / T, 0, 1)
						local p = from:Lerp(vr.Parent and vr.Position or from, k) + Vector3.new(0, math.sin(k * math.pi) * 5, 0)
						pcall(function() pr:PivotTo(CFrame.new(p) * CFrame.Angles(k * math.pi * 2, 0, 0)) end)
						if k >= 1 then pr:Destroy() break end
						task.wait()
					end
				end)
			end
			task.delay(T, function()
				if not vr.Parent then return end
				sound("Splat", vr, 1)
				-- the crepe: a golden cylinder wrapped round them
				local wrap = Instance.new("Part") wrap.Name = "SOPCrepeWrap" wrap.Shape = Enum.PartType.Cylinder wrap.Size = Vector3.new(4.6, 3.4, 3.4)
				wrap.Color = Color3.fromRGB(235, 180, 90) wrap.Material = Enum.Material.SmoothPlastic wrap.Transparency = 0.1
				wrap.Anchored = false wrap.CanCollide = false wrap.CanQuery = false wrap.CanTouch = false wrap.Massless = true
				wrap.CFrame = vr.CFrame * CFrame.Angles(0, 0, math.pi / 2) wrap.Parent = victim
				local w = Instance.new("WeldConstraint") w.Part0 = vr w.Part1 = wrap w.Parent = wrap
				local syrup = Instance.new("Part") syrup.Shape = Enum.PartType.Cylinder syrup.Size = Vector3.new(0.3, 2.6, 2.6)
				syrup.Color = Color3.fromRGB(150, 80, 20) syrup.Material = Enum.Material.Glass syrup.Transparency = 0.2
				syrup.Anchored = false syrup.CanCollide = false syrup.CanQuery = false syrup.CanTouch = false syrup.Massless = true
				syrup.CFrame = wrap.CFrame * CFrame.new(2.35, 0, 0) syrup.Parent = wrap
				local w2 = Instance.new("WeldConstraint") w2.Part0 = wrap w2.Part1 = syrup w2.Parent = syrup
				Debris:AddItem(wrap, dur)
			end)
		end
		if victim == player.Character then flashNote("ROLLED UP! you're a crepe") end
	elseif kind == "crepeHit" then
		local victim, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Boing", pos, 0.8) burst(pos, Color3.fromRGB(235, 180, 90), 12, 10, 0.45) end
	elseif kind == "crepeOff" then
		local victim = a[1]
		local w = victim and victim:FindFirstChild("SOPCrepeWrap") if w then w:Destroy() end
	elseif kind == "crepeMiss" or kind == "starMiss" then
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(200, 200, 210), 8, 5, 0.4) end
		if char == player.Character then flashNote("nobody close enough") end
	elseif kind == "flakeOn" then -- v187 Snowflake: kaleidoscope
		local char, from, victim, hover, a0, L = a[1], a[2], a[3], a[4] or 1, a[5] or 0, a[6] or 18
		local vr = victim and victim:FindFirstChild("HumanoidRootPart")
		if typeof(from) == "Vector3" and vr then
			sound("Throw", from, 1)
			local tpl = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("Snowflake")
			local fl = tpl and tpl:Clone()
			if fl then
				pcall(function() fl:ScaleTo(14) end)
				for _, q in ipairs(fl:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.CastShadow = false end end
				fl.Parent = Workspace
				Debris:AddItem(fl, hover + 0.4)
				task.spawn(function()
					local t0 = os.clock()
					while fl.Parent and vr.Parent do
						local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
						local p = from:Lerp(vr.Position + Vector3.new(0, 6, 0), k)
						pcall(function() fl:PivotTo(CFrame.new(p) * CFrame.Angles(0, (os.clock() - t0) * 6, 0)) end)
						if os.clock() - t0 > hover then break end
						task.wait()
					end
					if fl.Parent then fl:Destroy() end
				end)
			end
			-- faint guide lines on the floor so people see where the beams will go
			task.spawn(function()
				local guides = {}
				for k = 0, 5 do
					local ang = a0 + k * math.pi / 3
					local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
					local g = Instance.new("Part") g.Size = Vector3.new(0.6, 0.1, L) g.Color = Color3.fromRGB(180, 230, 255) g.Material = Enum.Material.Neon g.Transparency = 0.7
					g.Anchored = true g.CanCollide = false g.CanQuery = false g.CanTouch = false g.CastShadow = false g.Parent = Workspace
					table.insert(guides, { g, u })
					Debris:AddItem(g, hover + 0.1)
				end
				local t0 = os.clock()
				while vr.Parent and os.clock() - t0 < hover do
					local c = vr.Position - Vector3.new(0, 2.9, 0)
					for _, gg in ipairs(guides) do gg[1].CFrame = CFrame.lookAt(c + gg[2] * (L / 2), c + gg[2] * L) end
					task.wait()
				end
			end)
		end
		if victim == player.Character then flashNote("KALEIDOSCOPE! get your friends off the lines") end
	elseif kind == "flakeBurst" then
		local victim, c, a0, L = a[1], a[2], a[3] or 0, a[4] or 18
		if typeof(c) == "Vector3" then
			sound("SnowHit", c, 1.2) sound("Zap", c, 0.8)
			for k = 0, 5 do
				local ang = a0 + k * math.pi / 3
				local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
				local b = Instance.new("Part") b.Size = Vector3.new(0.7, 0.7, L) b.CFrame = CFrame.lookAt(c + u * (L / 2), c + u * L)
				b.Color = Color3.fromRGB(190, 235, 255) b.Material = Enum.Material.Neon b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false b.Parent = Workspace
				TweenService:Create(b, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(0.1, 0.1, L) }):Play()
				Debris:AddItem(b, 0.45)
				burst(c + u * L, Color3.fromRGB(220, 245, 255), 8, 8, 0.4)
			end
		end
	elseif kind == "toiletOn" then -- v187 Toilet: gotta go
		local m, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("Bubbles", pos, 0.6) end
	elseif kind == "toiletCall" then
		local m, victim = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		if head then
			local g = Instance.new("BillboardGui") g.Name = "SOPGottaGoTag" g.Size = UDim2.fromOffset(150, 44) g.StudsOffset = Vector3.new(0, 3, 0) g.AlwaysOnTop = true g.MaxDistance = 160
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Text = "GOTTA GO!!" tl.TextColor3 = Color3.fromRGB(255, 230, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			g.Adornee = head g.Parent = head
			Debris:AddItem(g, 6)
			sound("Squeak", head, 0.8)
		end
		if victim == player.Character then flashNote("you REALLY have to go... to the toilet") end
	elseif kind == "toiletSit" then
		local m, victim = a[1], a[2]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGottaGoTag")
		local tl = tag and tag:FindFirstChildOfClass("TextLabel")
		if tl then tl.Text = "ahhh..." end
		if typeof(m) == "Instance" then
			for _, q in ipairs(m:GetDescendants()) do
				if q:IsA("BasePart") and q.Name == "Toilet_Handle" then
					local cf = q.CFrame
					task.delay(0.9, function() if q.Parent then q.CFrame = cf * CFrame.Angles(0, 0, -0.6) task.delay(0.3, function() if q.Parent then q.CFrame = cf end end) end end)
				end
			end
		end
	elseif kind == "toiletFlush" then
		local m, victim, pos = a[1], a[2], a[3]
		local head = victim and victim:FindFirstChild("Head")
		local tag = head and head:FindFirstChild("SOPGottaGoTag") if tag then tag:Destroy() end
		if typeof(pos) == "Vector3" then
			sound("Bubbles", pos, 1.4) sound("Whoosh", pos, 1.2)
			for k = 1, 4 do task.delay(k * 0.05, function() burst(pos + Vector3.new(0, k * 1.5, 0), Color3.fromRGB(120, 200, 255), 10, 10, 0.5) end) end
			ringFx(pos - Vector3.new(0, 2, 0), Color3.fromRGB(120, 200, 255), 1, 8, 0.4)
		end
		if victim == player.Character then flashNote("FLUSHED!") end
		-- v189 polish: the lid SLAMS shut behind them, then pops open again for the next one
		if typeof(m) == "Instance" and m.Parent then
			local lid
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Toilet_Lid" then lid = q end end
			if lid and not lid:GetAttribute("SOPLidBusy") then
				lid:SetAttribute("SOPLidBusy", true)
				local k = lid.Size.X / 0.31
				local hinge = m:GetPivot() * CFrame.new(0, 0.445 * k, 0.15 * k)
				local rel = hinge:ToObjectSpace(lid.CFrame)
				local open = lid.CFrame
				task.spawn(function()
					local function swing(a0, a1, T)
						local t0 = os.clock()
						while lid.Parent do
							local u = math.clamp((os.clock() - t0) / T, 0, 1)
							lid.CFrame = hinge * CFrame.Angles(a0 + (a1 - a0) * u, 0, 0) * rel
							if u >= 1 then break end
							task.wait()
						end
					end
					task.wait(0.15)
					swing(0, -math.pi / 2, 0.12)
					if lid.Parent then sound("BatHit", lid.Position, 0.5) burst(lid.Position, Color3.fromRGB(150, 210, 255), 6, 6, 0.3) end
					task.wait(1.0)
					swing(-math.pi / 2, 0, 0.35)
					if lid.Parent then lid.CFrame = open lid:SetAttribute("SOPLidBusy", nil) end
				end)
			end
		end
	elseif kind == "bathOn" then -- v187 Bathtub: slosh
		local m, pos, axis, dur, every, R = a[1], a[2], a[3], a[4] or 8, a[5] or 1, a[6] or 12
		if typeof(pos) == "Vector3" then sound("Bubbles", pos, 1) ringFx(pos + Vector3.new(0, 0.2, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.5) end
		if typeof(m) == "Instance" then
			local bub
			for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") and q.Name == "Bathtub_Bubbles" then bub = q end end
			if bub then
				local cf0 = bub.CFrame
				task.spawn(function()
					local t0 = os.clock()
					while bub.Parent and os.clock() - t0 < dur + 0.5 do
						local s = math.sin((os.clock() - t0) * math.pi / every)
						bub.CFrame = cf0 + (typeof(axis) == "Vector3" and axis or Vector3.new(1, 0, 0)) * s * 0.8 + Vector3.new(0, math.abs(s) * 0.3, 0)
						if math.random() < 0.2 then burst(bub.Position + Vector3.new(0, 0.6, 0), Color3.fromRGB(240, 250, 255), 1, 3, 0.6) end
						task.wait()
					end
				end)
			end
		end
	elseif kind == "bathWave" then
		local m, pos, dir = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(dir) == "Vector3" then
			sound("Whoosh", pos, 0.6)
			for k = -2, 2 do burst(pos + dir * 3 + Vector3.new(-dir.Z, 0, dir.X) * k * 2, Color3.fromRGB(120, 200, 255), 6, 10, 0.5) end
		end
	elseif kind == "bellOn" then -- v187 Service Bell: last call
		local char, c, R, fuse = a[1], a[2], a[3] or 16, a[4] or 3
		if typeof(c) == "Vector3" then
			sound("PowerUp", c, 1)
			local ring = Instance.new("Part") ring.Shape = Enum.PartType.Cylinder ring.Size = Vector3.new(0.2, R * 2, R * 2)
			ring.CFrame = CFrame.new(c - Vector3.new(0, 2.85, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			ring.Color = Color3.fromRGB(255, 210, 80) ring.Material = Enum.Material.Neon ring.Transparency = 0.75
			ring.Anchored = true ring.CanCollide = false ring.CanQuery = false ring.CanTouch = false ring.CastShadow = false ring.Parent = Workspace
			Debris:AddItem(ring, fuse + 0.3)
			local holder = Instance.new("Part") holder.Size = Vector3.new(0.2, 0.2, 0.2) holder.Transparency = 1 holder.Anchored = true holder.CanCollide = false holder.CanQuery = false holder.CanTouch = false
			holder.CFrame = CFrame.new(c + Vector3.new(0, 3, 0)) holder.Parent = ring
			-- v189 polish: a GIANT service bell sits in the middle of the ring; its button goes DING, then DING DING
			local tplB = ItemSystem:FindFirstChild("Assets") and ItemSystem.Assets:FindFirstChild("ServiceBell")
			local bm = tplB and tplB:Clone()
			local btn, btn0
			if bm then
				bm.Name = "SOPBigBell"
				pcall(function() bm:ScaleTo(10) end)
				for _, q in ipairs(bm:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false if q.Name == "ServiceBell_Button" then btn = q end end end
				local fl = Vector3.new(0, 0, -1)
				local cr = char and char:FindFirstChild("HumanoidRootPart")
				if cr then local lv = cr.CFrame.LookVector fl = Vector3.new(lv.X, 0, lv.Z) if fl.Magnitude < 0.1 then fl = Vector3.new(0, 0, -1) end end
				local base = c - Vector3.new(0, 2.9, 0)
				bm:PivotTo(CFrame.lookAt(base, base - fl.Unit))
				bm.Parent = Workspace
				Debris:AddItem(bm, fuse + 0.8)
				if btn then btn0 = btn.CFrame end
			end
			local function press()
				if btn and btn.Parent then
					btn.CFrame = btn0 - Vector3.new(0, 0.22, 0)
					task.delay(0.08, function() if btn.Parent then btn.CFrame = btn0 end end)
				end
			end
			press()
			if btn then
				task.delay(fuse, function() press() task.delay(0.16, press) end)
			end
			local g = Instance.new("BillboardGui") g.Size = UDim2.fromOffset(160, 50) g.AlwaysOnTop = true g.MaxDistance = 200 g.Adornee = holder g.Parent = holder
			local tl = Instance.new("TextLabel") tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.TextColor3 = Color3.fromRGB(255, 220, 90)
			tl.TextStrokeTransparency = 0 tl.TextScaled = true tl.Font = Enum.Font.GothamBlack tl.Parent = g
			task.spawn(function()
				local t0 = os.clock()
				while ring.Parent and os.clock() - t0 < fuse do
					local left = fuse - (os.clock() - t0)
					tl.Text = ("LAST CALL %d"):format(math.ceil(left))
					ring.Transparency = 0.75 - 0.4 * (1 - left / fuse) * (0.5 + 0.5 * math.sin(os.clock() * 12))
					task.wait()
				end
			end)
		end
	elseif kind == "bellLast" then
		local char, c, R = a[1], a[2], a[3] or 16
		if typeof(c) == "Vector3" then
			sound("PowerUp", c, 1.2) sound("Boom", c, 0.6)
			ringFx(c - Vector3.new(0, 2.8, 0), Color3.fromRGB(255, 210, 80), 1, R * 2, 0.4)
		end
	elseif kind == "parry" then -- v138 Tennis Racket: THWOCK, batted back
		local char, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then sound("BatHit", pos, 1.3) burst(pos, Color3.fromRGB(220, 255, 120), 16, 16, 0.3) ringFx(pos, Color3.fromRGB(230, 255, 140), 0.5, 5, 0.25) end
		if char == player.Character then flashNote("PARRY!") end
	elseif kind == "snailBoom" then -- v138 Snail: it got them
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 210), 24, 18, 0.5) end
	elseif kind == "jellyCatch" then -- v138 Jelly: SPLORP, caught
		local pos, model, m = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Boing", r, 1.1) burst(r.Position, Color3.fromRGB(255, 110, 140), 16, 10, 0.4) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do
					if not m.Parent then break end
					local k = math.sin(i * 1.4) * (1 - i / 11)
					m:PivotTo(cf0 * CFrame.Angles(k * 0.18, 0, k * 0.14))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("CAUGHT by the jelly!") end
	elseif kind == "refill" then -- v138 Popsicle
		local char, n = a[1], a[2] or 0
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("PowerUp", r, 1) burst(r.Position, Color3.fromRGB(255, 190, 90), 20, 8, 0.4) burst(r.Position + Vector3.new(0, 1.5, 0), Color3.fromRGB(220, 245, 255), 12, 4, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
		if char == player.Character then flashNote(n > 0 and ("REFILL! +1 use on " .. n .. " items") or "brr! (nothing to refill)") end
	elseif kind == "flash" then -- v138 Lightbulb: IDEA!
		local char, pos, R = a[1], a[2], a[3] or 32
		if typeof(pos) == "Vector3" then
			sound("Zap", pos, 1.2)
			local p = Instance.new("Part")
			p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false
			p.Shape = Enum.PartType.Ball p.Material = Enum.Material.Neon p.Color = Color3.fromRGB(255, 250, 210) p.Transparency = 0.2
			p.Size = Vector3.new(2, 2, 2) p.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) p.Parent = PFX.folder()
			local l = Instance.new("PointLight") l.Range = 40 l.Brightness = 8 l.Color = Color3.fromRGB(255, 250, 220) l.Parent = p
			TweenService:Create(p, TweenInfo.new(0.35), { Size = Vector3.new(14, 14, 14), Transparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.5), { Brightness = 0 }):Play()
			Debris:AddItem(p, 0.6)
		end
	elseif kind == "blinded" then
		local model, dur = a[1], a[2] or 2.2
		if model == player.Character then
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPFlash" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 50
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1) f.BackgroundColor3 = Color3.fromRGB(255, 253, 240) f.BackgroundTransparency = 0 f.BorderSizePixel = 0
			f.Parent = gui
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			TweenService:Create(f, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
			Debris:AddItem(gui, dur + 0.1)
			flashNote("BLINDED!")
		end
	elseif kind == "chuteArm" then -- v137 Parachute
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Equip", r, 1) end
		if char == player.Character then flashNote("PARACHUTE ON: fall off and it opens by itself") end
	elseif kind == "chute" then -- the canopy pops open above them
		local char, dur = a[1], a[2] or 3
		local hd = char and char:FindFirstChild("Head")
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("ParachuteCanopy")
		if hd then
			sound("Whoosh", hd, 1.2)
			burst(hd.Position + Vector3.new(0, 3, 0), Color3.fromRGB(255, 200, 140), 12, 8, 0.4)
			local old = char:FindFirstChild("SOPChuteCanopy") if old then old:Destroy() end
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPChuteCanopy"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true q.CastShadow = false end end
				pcall(function() m:ScaleTo(1.25) end)
				m:PivotTo(hd.CFrame * CFrame.new(0, 0.6, 0))
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = hd w.Parent = q end end
				m.Parent = char
				Debris:AddItem(m, dur + 0.3)
			end
		end
		if char == player.Character then flashNote("CHUTE! back you go") end
	elseif kind == "chuteEnd" then
		local char = a[1]
		local m = char and char:FindFirstChild("SOPChuteCanopy")
		if m then Debris:AddItem(m, 0.25) end
	elseif kind == "dough" then -- v135 Rolling Pin: rolled flat along the ground
		local model, dur, dir = a[1], a[2] or 1.1, a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			sound("Pan", r, 1.1)
			burst(r.Position - Vector3.new(0, 2, 0), Color3.fromRGB(250, 245, 230), 16, 8, 0.5, "rbxasset://textures/particles/smoke_main.dds")
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < dur and r.Parent do
					if math.floor((os.clock() - t0) * 10) % 3 == 0 then burst(r.Position - Vector3.new(0, 1.6, 0), Color3.fromRGB(245, 240, 225), 2, 4, 0.4) end
					task.wait(0.1)
				end
			end)
		end
		if model == player.Character then flashNote("ROLLED like dough!") end
	elseif kind == "spongeUp" then -- v135 Sponge
		local char, dur = a[1], a[2] or 6
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then
			local h = Instance.new("Highlight")
			h.Name = "SOPSpongeGlow" h.FillTransparency = 0.8 h.FillColor = Color3.fromRGB(150, 220, 255) h.OutlineColor = Color3.fromRGB(160, 230, 255)
			h.Adornee = tool h.Parent = tool
			Debris:AddItem(h, dur)
		end
		if char == player.Character then flashNote("SPONGE UP! soak their hits") end
	elseif kind == "spongeSoak" then
		local model, n = a[1], a[2] or 1
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Splat", r, 0.7 + n * 0.1) burst(r.Position, Color3.fromRGB(130, 200, 255), 8 + n * 4, 6, 0.3) end
		if model == player.Character then flashNote(("soaked %d/3"):format(n)) end
	elseif kind == "spongeSqueeze" then
		local char, pos, R, n = a[1], a[2], a[3] or 10, a[4] or 0
		if typeof(pos) == "Vector3" then
			sound("Splat", pos, 1.3)
			ringFx(pos + Vector3.new(0, -1.5, 0), Color3.fromRGB(120, 200, 255), 1, R * 2, 0.45)
			burst(pos, Color3.fromRGB(140, 210, 255), 20 + n * 10, 16 + n * 3, 0.4)
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local g = tool and tool:FindFirstChild("SOPSpongeGlow") if g then g:Destroy() end
		if char == player.Character then flashNote(n > 0 and ("SQUEEZE! x" .. n) or "squeeze!") end
	elseif kind == "puffUp" then -- v135 Pufferfish: a big spiky ball round them
		local model, dur = a[1], a[2] or 2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
		local tpl = assets and assets:FindFirstChild("Pufferfish")
		if r then
			sound("Boing", r, 1.2)
			burst(r.Position, Color3.fromRGB(255, 190, 80), 18, 12, 0.4)
			if tpl then
				local m = tpl:Clone()
				m.Name = "SOPPuffBall"
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true q.CastShadow = false end end
				pcall(function() m:ScaleTo(4.5) end)
				m:PivotTo(r.CFrame)
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = r w.Parent = q end end
				m.Parent = model
				Debris:AddItem(m, dur + 0.1)
			end
		end
		if model == player.Character then flashNote("PUFFED UP! you're floating away") end
	elseif kind == "puffDown" then
		local model = a[1]
		local o = model and model:FindFirstChild("SOPPuffBall")
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("BubblePop", r, 1) burst(r.Position, Color3.fromRGB(255, 200, 110), 14, 10, 0.3) end
		if o then o:Destroy() end
	elseif kind == "ricochet" then -- v135 Hockey puck: TING to the next one
		local from, to = a[1], a[2]
		if typeof(from) == "Vector3" then sound("Pan", from, 1.3) burst(from, Color3.fromRGB(220, 235, 255), 10, 12, 0.25) end
	elseif kind == "ufo" then -- v135 UFO: a green tractor beam from the saucer down to them
		local model, m, dur = a[1], a[2], a[3] or 2.3
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Zap", r, 0.8) end
		local src = m and (m:FindFirstChild("UFOToy_Hull") or m:FindFirstChildWhichIsA("BasePart"))
		if r and src then
			local a0 = Instance.new("Attachment") a0.Name = "SOPUfoA" a0.Position = Vector3.new(0, -0.4, 0) a0.Parent = src
			local a1 = Instance.new("Attachment") a1.Name = "SOPUfoB" a1.Position = Vector3.new(0, -2.6, 0) a1.Parent = r
			local b = Instance.new("Beam")
			b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 1
			b.Width0 = 2.2 b.Width1 = 5.5 b.LightEmission = 1 b.LightInfluence = 0
			b.Color = ColorSequence.new(Color3.fromRGB(150, 255, 170))
			b.Transparency = NumberSequence.new(0.55)
			b.Parent = a0
			Debris:AddItem(a1, dur + 0.1)
			local l = Instance.new("PointLight") l.Color = Color3.fromRGB(140, 255, 160) l.Range = 12 l.Brightness = 2 l.Parent = src
		end
		if model == player.Character then flashNote("ABDUCTED!") end
	elseif kind == "ufoDrop" then
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then local o = r:FindFirstChild("SOPUfoB") if o then o:Destroy() end sound("Warp", r, 0.9) end
	elseif kind == "prick" then -- v134 Cactus: OUCH, spikes
		local pos, model, m = a[1], a[2], a[3]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Pow", r, 0.9) burst(r.Position, Color3.fromRGB(120, 200, 90), 14, 14, 0.25) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 8 do
					if not m.Parent then break end
					m:PivotTo(cf0 * CFrame.Angles(math.sin(i * 1.9) * 0.12 * (1 - i / 9), 0, math.cos(i * 1.7) * 0.1 * (1 - i / 9)))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		if model == player.Character then flashNote("OUCH! prickly") end
	elseif kind == "rake" then -- v134 Garden Rake: the handle whips up and WHACKS
		local pos, model, m = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pan", pos, 1.2) end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 6 do
					if not m.Parent then break end
					m:PivotTo(cf0 * CFrame.Angles(math.rad(i * 13), 0, 0))
					task.wait(0.02)
				end
				task.wait(0.15)
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
		local hd = model and model:FindFirstChild("Head")
		if hd then burst(hd.Position, Color3.fromRGB(255, 240, 120), 12, 10, 0.3) end
	elseif kind == "dizzy" then
		local model, dur = a[1], a[2] or 2.5
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(80, 50) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "* @ *" tl.TextColor3 = Color3.fromRGB(255, 230, 90) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
			task.spawn(function()
				local t0 = os.clock()
				while bb.Parent and os.clock() - t0 < dur do
					tl.Rotation = math.sin((os.clock() - t0) * 9) * 25
					RunService.RenderStepped:Wait()
				end
			end)
		end
		if model == player.Character then flashNote("WHACK! you're DIZZY") shake(0.8, 0.3) end
	elseif kind == "disco" then -- v134 Disco Ball: it spins and throws coloured lights around
		local pos, R, m, dur = a[1], a[2] or 14, a[3], a[4] or 5
		if typeof(pos) == "Vector3" then sound("Boing", pos, 1) ringFx(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 120, 220), 1, R * 2, 0.6) end
		if m and m.Parent then
			local ball = m:FindFirstChild("DiscoBall_Light") or m:FindFirstChildWhichIsA("BasePart")
			local lights = {}
			if ball then
				local cols = { Color3.fromRGB(255, 80, 200), Color3.fromRGB(80, 220, 255), Color3.fromRGB(255, 230, 60), Color3.fromRGB(120, 255, 120) }
				for i, col in ipairs(cols) do
					local sl = Instance.new("SpotLight")
					sl.Color = col sl.Brightness = 6 sl.Range = 22 sl.Angle = 35 sl.Face = Enum.NormalId.Bottom
					sl.Parent = ball
					table.insert(lights, sl)
				end
				local pl = Instance.new("PointLight") pl.Color = Color3.fromRGB(255, 200, 255) pl.Range = 14 pl.Brightness = 2 pl.Parent = ball
				table.insert(lights, pl)
			end
			local cf0 = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				local glow = m:FindFirstChild("DiscoBall_Glow")
				while m.Parent and os.clock() - t0 < dur do
					local k = os.clock() - t0
					m:PivotTo(cf0 * CFrame.Angles(0, k * 2.5, 0))
					if glow then glow.Color = Color3.fromHSV((k * 0.8) % 1, 0.7, 1) end
					RunService.RenderStepped:Wait()
				end
				for _, l in ipairs(lights) do l:Destroy() end
			end)
		end
	elseif kind == "dancing" then
		local model, dur = a[1], a[2] or 4
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(60, 60) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "~ d(^_^)b ~" tl.TextColor3 = Color3.fromRGB(255, 140, 230) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("DANCE PARTY! you can't stop dancing") end
	elseif kind == "melonSmash" then -- v132 Watermelon: SMASH, juice everywhere, 4 slices skid out in a cross
		local spot, dirs, range = a[1], a[2], a[3] or 15
		if typeof(spot) == "Vector3" then
			sound("Splat", spot, 1.3)
			burst(spot + Vector3.new(0, 1, 0), Color3.fromRGB(240, 70, 90), 30, 22, 0.5)
			burst(spot + Vector3.new(0, 0.8, 0), Color3.fromRGB(110, 190, 80), 14, 16, 0.45)
			burst(spot + Vector3.new(0, 0.6, 0), Color3.fromRGB(40, 30, 30), 10, 12, 0.18)
			ringFx(spot + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 110, 120), 1, 11, 0.4)
			local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
			local tpl = assets and assets:FindFirstChild("WatermelonSlice")
			for i, dv in ipairs(typeof(dirs) == "table" and dirs or {}) do
				if typeof(dv) == "Vector3" and tpl then
					local m = tpl:Clone()
					for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false end end
					pcall(function() m:ScaleTo(2.2) end)
					m.Parent = PFX.folder()
					local from = spot + Vector3.new(0, 0.7, 0)
					task.spawn(function()
						local t0, T = os.clock(), 0.5
						while m.Parent and os.clock() - t0 < T do
							local k = (os.clock() - t0) / T
							local pos = from + dv * range * (1 - (1 - k) * (1 - k)) + Vector3.new(0, math.sin(k * math.pi) * 1.2, 0)
							m:PivotTo(CFrame.lookAt(pos, pos + dv) * CFrame.Angles(0, k * 9 + i, 0))
							if math.floor(k * 10) % 3 == 0 then burst(pos, Color3.fromRGB(240, 80, 100), 1, 3, 0.25) end
							RunService.RenderStepped:Wait()
						end
						Debris:AddItem(m, 0.6)
					end)
				end
			end
		end
	elseif kind == "netUp" then -- v132 Fishing Net: held up, ready to catch
		local char, dur = a[1], a[2] or 3.5
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Whoosh", r, 0.9) end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local hoop = tool and tool:FindFirstChild("FishingNet_Hoop")
		if hoop then
			local h = Instance.new("Highlight")
			h.Name = "SOPNetGlow" h.FillTransparency = 1 h.OutlineColor = Color3.fromRGB(150, 220, 255) h.OutlineTransparency = 0.1
			h.Adornee = tool h.Parent = tool
			Debris:AddItem(h, dur)
		end
		if char == player.Character then flashNote("NET UP! catch shots from the front") end
	elseif kind == "netCatch" then
		local model, pos, got = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" then sound("Pickup", pos, 1.2) burst(pos, Color3.fromRGB(235, 220, 175), 16, 10, 0.35) ringFx(pos, Color3.fromRGB(150, 220, 255), 1, 6, 0.3) end
		if model == player.Character then flashNote(got and ("CAUGHT! you got a " .. tostring(got)) or "CAUGHT!") end
	elseif kind == "confetti" then -- v132 Confetti Cannon: POP, a cone of party
		local char, pos, look = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(look) == "Vector3" then
			sound("Pow", pos, 1.2)
			local cols = { Color3.fromRGB(255, 90, 170), Color3.fromRGB(255, 214, 40), Color3.fromRGB(40, 200, 220), Color3.fromRGB(140, 230, 90), Color3.fromRGB(170, 110, 255) }
			for i = 1, 5 do
				local at = pos + Vector3.new(0, 1, 0) + look * (1.5 + i * 1.8)
				burst(at, cols[i], 10, 8 + i, 0.3)
			end
			ringFx(pos + Vector3.new(0, 1, 0) + look * 3, Color3.fromRGB(255, 240, 250), 1, 8, 0.25)
			burst(pos - look * 0.5, Color3.fromRGB(220, 220, 220), 8, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds")
		end
		if char == player.Character then shake(0.5, 0.15) end
	elseif kind == "anchorOn" then -- v132 Anchor: THUD, and a chain from the anchor to you
		local char, m, spot, dur = a[1], a[2], a[3], a[4] or 6
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if typeof(spot) == "Vector3" then
			sound("Pow", spot, 0.8)
			burst(spot + Vector3.new(0, 0.4, 0), Color3.fromRGB(150, 130, 110), 18, 12, 0.6, "rbxasset://textures/particles/smoke_main.dds")
			ringFx(spot + Vector3.new(0, 0.2, 0), Color3.fromRGB(200, 190, 170), 1, 9, 0.4)
		end
		local iron = m and (m:FindFirstChild("Anchor_Handle") or m:FindFirstChildWhichIsA("BasePart"))
		if r and iron then
			local a0 = Instance.new("Attachment") a0.Name = "SOPAnchorA" a0.Parent = iron
			local a1 = Instance.new("Attachment") a1.Name = "SOPAnchorB" a1.Position = Vector3.new(0, -0.6, 0) a1.Parent = r
			local b = Instance.new("Beam")
			b.Name = "SOPAnchorChain" b.Attachment0 = a0 b.Attachment1 = a1 b.FaceCamera = true b.Segments = 12
			b.Width0 = 0.32 b.Width1 = 0.32 b.CurveSize0 = -1.5 b.CurveSize1 = 1.5 b.LightInfluence = 1
			b.Color = ColorSequence.new(Color3.fromRGB(150, 156, 168)) b.Transparency = NumberSequence.new(0)
			b.Parent = a0
			Debris:AddItem(a0, dur + 0.2) Debris:AddItem(a1, dur + 0.2)
		end
		if char == player.Character then flashNote("ANCHORED! hits can't throw you far") end
	elseif kind == "anchorTug" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1.1) burst(r.Position, Color3.fromRGB(190, 195, 205), 10, 10, 0.25) end
		if char == player.Character then shake(0.6, 0.15) flashNote("the chain holds!") end
	elseif kind == "anchorEnd" then
		local char = a[1]
		local r = char and char:FindFirstChild("HumanoidRootPart")
		if r then local o = r:FindFirstChild("SOPAnchorB") if o then o:Destroy() end end
	elseif kind == "squeak" then -- v132 Rubber Duck: SQUEAK! (it hops and squashes)
		local pos, R, m = a[1], a[2] or 18, a[3]
		if typeof(pos) == "Vector3" then
			sound("Squeak", pos, 1.3)
			ringFx(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 220, 60), 1, R * 2, 0.5)
			burst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(255, 240, 150), 10, 8, 0.35)
		end
		if m and m.Parent then
			local cf0 = m:GetPivot()
			task.spawn(function()
				for i = 1, 10 do
					if not m.Parent then break end
					local k = i / 10
					m:PivotTo(cf0 * CFrame.new(0, math.sin(k * math.pi) * 1.1, 0) * CFrame.Angles(0, 0, math.sin(k * math.pi * 2) * 0.25))
					task.wait(0.03)
				end
				if m.Parent then m:PivotTo(cf0) end
			end)
		end
	elseif kind == "lured" then
		local model, dur = a[1], a[2] or 1
		local hd = model and model:FindFirstChild("Head")
		if hd then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(60, 60) bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0) bb.AlwaysOnTop = true bb.MaxDistance = 120
			local tl = Instance.new("TextLabel")
			tl.Size = UDim2.fromScale(1, 1) tl.BackgroundTransparency = 1 tl.Font = Enum.Font.FredokaOne tl.TextScaled = true
			tl.Text = "<3" tl.TextColor3 = Color3.fromRGB(255, 120, 170) tl.TextStrokeTransparency = 0 tl.Parent = bb
			bb.Parent = hd
			Debris:AddItem(bb, dur)
		end
		if model == player.Character then flashNote("SQUEAK! you can't resist the duck") end
	elseif kind == "tangled" then -- v126 Bolas
		local model = a[1]
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then sound("Chain", r, 1) burst(r.Position - Vector3.new(0, 1.5, 0), Color3.fromRGB(190, 160, 120), 12, 8, 0.4) end
		if model == player.Character then flashNote("TANGLED! you fell over") end
	elseif kind == "drill" then -- v126 Drill: whirr + sparks while it runs
		local model, dur = a[1], a[2] or 1.5
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then local snd = sound("Zap", r, 0.6) if snd then snd.Looped = true Debris:AddItem(snd, dur) end end
		-- spin the bit on the held drill
		for _, t in ipairs(model and model:GetChildren() or {}) do
			if t:IsA("Tool") then
				local bit = t:FindFirstChild("Drill_Bit")
				if bit then
					task.spawn(function()
						local t0 = os.clock()
						while os.clock() - t0 < dur and bit.Parent do
							bit.LocalTransparencyModifier = (math.floor((os.clock() - t0) * 30) % 2 == 0) and 0 or 0.35
							RunService.RenderStepped:Wait()
						end
						if bit.Parent then bit.LocalTransparencyModifier = 0 end
					end)
				end
			end
		end
	elseif kind == "drillHit" then
		local model, pos = a[1], a[2]
		if typeof(pos) == "Vector3" then burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 210, 90), 6, 14, 0.2) end
		if model == player.Character then shake(0.4, 0.1) end
	elseif kind == "drillEnd" then
		-- the looped whirr ends by itself
	elseif kind == "pied" then -- v126 Pie
		local model, dur, lost = a[1], a[2] or 3, a[3]
		local h = model and model:FindFirstChild("Head")
		if h then sound("Splat", h, 1.2) burst(h.Position, Color3.fromRGB(255, 250, 240), 20, 12, 0.5) end
		if model == player.Character then
			flashNote(lost and ("PIE'D! your " .. lost .. " went flying") or "PIE'D!")
			local gui = Instance.new("ScreenGui")
			gui.Name = "SOPPie" gui.IgnoreGuiInset = true gui.ResetOnSpawn = true gui.DisplayOrder = 49
			local rnd = Random.new()
			for i = 1, 6 do
				local f = Instance.new("Frame")
				local sz = rnd:NextNumber(0.18, 0.32)
				f.Size = UDim2.fromScale(sz, sz * 1.5)
				f.Position = UDim2.fromScale(rnd:NextNumber(0.1, 0.75), rnd:NextNumber(0.05, 0.6))
				f.BackgroundColor3 = Color3.fromRGB(255, 250, 238) f.BackgroundTransparency = 0.08 f.BorderSizePixel = 0
				local cr = Instance.new("UICorner") cr.CornerRadius = UDim.new(0.5, 0) cr.Parent = f
				f.Parent = gui
				task.delay(dur * rnd:NextNumber(0.4, 0.8), function()
					if f.Parent then TweenService:Create(f, TweenInfo.new(0.8), { BackgroundTransparency = 1, Position = f.Position + UDim2.fromScale(0, 0.15) }):Play() end
				end)
			end
			gui.Parent = player:FindFirstChildOfClass("PlayerGui")
			Debris:AddItem(gui, dur + 0.9)
		end
	elseif kind == "pieDisarm" then
		local model, name, at = a[1], a[2], a[3]
		if typeof(at) == "Vector3" then
			local p = Instance.new("Part")
			p.Size = Vector3.new(0.8, 0.8, 0.8) p.Shape = Enum.PartType.Ball p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 220, 120) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Anchored = true
			p.CFrame = CFrame.new(at) p.Parent = PFX.folder()
			local away = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
			away = away.Magnitude > 0.05 and away.Unit or Vector3.new(1, 0, 0)
			TweenService:Create(p, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(at + away * 12 + Vector3.new(0, 6, 0)), Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) }):Play()
			Debris:AddItem(p, 0.75)
		end
	elseif kind == "vacuum" then -- v126 Leaf Blower: whoosh + leaves swirling in toward the nozzle
		local model, dur = a[1], a[2] or 2
		local r = model and model:FindFirstChild("HumanoidRootPart")
		if r then
			local snd = sound("Wind", r, 1) if snd then snd.Looped = true Debris:AddItem(snd, dur + 0.3) end
			local at = Instance.new("Attachment") at.Position = Vector3.new(0, 0.5, -16) at.Parent = r
			local pe = Instance.new("ParticleEmitter")
			pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			pe.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 40)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(110, 196, 64)), ColorSequenceKeypoint.new(1, Color3.fromRGB(250, 200, 50)) })
			pe.Size = NumberSequence.new(0.5)
			pe.Lifetime = NumberRange.new(0.6, 0.8)
			pe.Speed = NumberRange.new(20, 26)
			pe.EmissionDirection = Enum.NormalId.Back
			pe.SpreadAngle = Vector2.new(25, 25)
			pe.Rotation = NumberRange.new(0, 360) pe.RotSpeed = NumberRange.new(-200, 200)
			pe.Rate = 40
			pe.Parent = at
			task.delay(dur, function() pe.Enabled = false end)
			Debris:AddItem(at, dur + 1)
		end
		if model == player.Character then flashNote("SUCK... then BLOW") end
	elseif kind == "blowBlast" then
		local model, pos, lk = a[1], a[2], a[3]
		if typeof(pos) == "Vector3" and typeof(lk) == "Vector3" then
			sound("Pow", pos, 1) sound("Wind", pos, 1.3)
			burst(pos + lk * 4 + Vector3.new(0, 1, 0), Color3.fromRGB(255, 170, 60), 26, 30, 0.5)
		end
	elseif kind == "ballGone" then
		local pos = a[1]
		if typeof(pos) == "Vector3" then burst(pos, Color3.fromRGB(180, 180, 190), 8, 6, 0.6, "rbxasset://textures/particles/smoke_main.dds") end
	elseif kind == "placed" then
		local itemId, pos, model, fuse = a[1], a[2], a[3], a[4]
		burst(pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(200, 190, 170), 8, 6, 0.4, "rbxasset://textures/particles/smoke_main.dds")
		if itemId == "Pinata" and model then -- v116: it wobbles harder and harder until it bursts
			task.spawn(function()
				local parts = {}
				for _, p in ipairs(model:GetChildren()) do if p:IsA("BasePart") then parts[p] = p.CFrame end end
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < (fuse or 1.6) do
					local k = (os.clock() - t0) / (fuse or 1.6)
					local ang = math.sin((os.clock() - t0) * (10 + 20 * k)) * math.rad(6 + 14 * k)
					local pivot = CFrame.new(pos)
					for p, cf0 in pairs(parts) do if p.Parent then p.CFrame = pivot * CFrame.Angles(0, 0, ang) * pivot:ToObjectSpace(cf0) end end
					task.wait(0.03)
				end
			end)
			fuse = 0
		end
		if itemId == "ClockBomb" and model then -- v128: the clock hand sweeps one full turn over the fuse
			task.spawn(function()
				local hand = model:FindFirstChild("ClockBomb_Hand", true)
				local body = model:FindFirstChild("ClockBomb_Body", true)
				if not (hand and body) then return end
				local cf0, c, ax = hand.CFrame, body.Position, model:GetPivot().LookVector
				local t0 = os.clock()
				local f = fuse or 3
				while model.Parent and hand.Parent and os.clock() - t0 < f do
					local ang = (os.clock() - t0) / f * math.pi * 2
					hand.CFrame = CFrame.new(c) * CFrame.fromAxisAngle(ax, -ang) * CFrame.new(-c) * cf0
					task.wait(0.03)
				end
			end)
		end
		if itemId == "TNT" and model then -- v201: the server's 5-4-3-2-1 billboard gets a local scale-pop (bigger on the red 3-2-1) + a beep
			task.spawn(function()
				local bb = model:FindFirstChild("SOPFuseCountdown", true) or model:WaitForChild("SOPFuseCountdown", 1)
				if not bb then
					for _, d in ipairs(model:GetDescendants()) do if d.Name == "SOPFuseCountdown" then bb = d break end end
				end
				local lbl = bb and bb:FindFirstChild("Num")
				local pop = lbl and lbl:FindFirstChild("Pop")
				if not (lbl and pop) then return end
				local host = bb.Parent
				local function beat()
					local n = tonumber(lbl.Text) or 5
					local big = n <= 3
					pop.Scale = big and 1.45 or 1.2
					TweenService:Create(pop, TweenInfo.new(big and 0.35 or 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					if host and host:IsA("BasePart") then
						local s = Instance.new("Sound")
						s.SoundId = TNT_BEEP
						s.Volume = big and 0.55 or 0.35
						s.PlaybackSpeed = big and 1.25 or 1
						s.RollOffMaxDistance = 90
						s.Parent = host
						s:Play()
						Debris:AddItem(s, 1.5)
					end
				end
				beat()
				local conn
				conn = lbl:GetPropertyChangedSignal("Text"):Connect(beat)
				bb.AncestryChanged:Connect(function() if not bb:IsDescendantOf(game) and conn then conn:Disconnect() conn = nil end end)
			end)
		end
		if (fuse or 0) > 0 and model then
			-- lit TNT: hissing fuse + a white blink that speeds up until the blast
			local snd = sound("Fuse", model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart"))
			if snd then snd.Looped = true Debris:AddItem(snd, fuse) end
			task.spawn(function()
				local t0 = os.clock()
				while model.Parent and os.clock() - t0 < fuse do
					flashModel(model, WHITE)
					local left = fuse - (os.clock() - t0)
					task.wait(math.clamp(left / 5, 0.08, 0.45))
				end
			end)
		end
	elseif kind == "trap" then
		local itemId, pos, model, ownerId, dur = a[1], a[2], a[3], a[4], a[5]
		if itemId == "BananaPeel" then -- v103: a slip, not a snap
			sound("Whoosh", pos, 1.2)
			burst(pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(250, 225, 90), 12, 12, 0.35)
			if model == player.Character then shake(1.0, 0.2) flashNote("SLIPPED!") end
		else
			sound("TrapSnap", pos)
			burst(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(200, 205, 215), 14, 14, 0.4)
			flashModel(model, Color3.fromRGB(255, 120, 100))
			if model == player.Character then shake(1.4, 0.2) flashNote("TRAPPED!") end
		end
		if ownerId == player.UserId and model ~= player.Character then showHitmarker(true) sound("HitMarker", nil, 0.7) end -- v200: not for your own trap
	end
end)
