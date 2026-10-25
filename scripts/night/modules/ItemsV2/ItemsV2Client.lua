-- ItemsV2Client (StarterPlayer.StarterPlayerScripts LocalScript) — Tab, lane C2, Oct 14 2026.
-- The feedback layer of the 14-item rebuild (night/ITEMS-REBUILD.md, rule 2 "the feedback contract"). ItemClient keeps
-- input, aiming, projectiles and its effects; MeterItemClient keeps the % pill. This adds what makes every item READ:
--   * RECEIVE CARD: slides up above the hotbar for 2.5 s: the item's own icon + NAME + one verb line; "+REFILL" chip
--   * CHARGE PIPS: gold dots above the hotbar for items with uses (Longbow 5, Fireball 2 ...)
--   * USED-UP: the item breaks in the hand (shards + poof + pop) and a toast "LONGBOW used up". Nothing just vanishes.
--   * SHIELD: light-blue rim glow while raised, "BLOCK!" pop + sparks + clang per blocked hit, shards on BROKEN, shine at full
--   * PHOENIX FEATHER: ember trail while gliding, a wing burst on every flap · GUST FAN: the cone outline while blowing
--   * SLAM HAMMER: a floor ring at the real 8-stud reach during the wind-up (everyone sees it: dodge it)
--   * SWAP BLASTER / FREEZE RAY: whoever you'd hit is outlined (purple / ice blue) before you fire
--   * LAUNCH PAD / BANANA PEEL: a ghost where it will land · TURBO SODA: a buff chip with the seconds left
-- Look: the Shop family (GUI-SYSTEM.md): white, INK (#15131F) strokes, hard drops, FredokaOne, custom icons only.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local Icons = nil
pcall(function() Icons = require(RS:WaitForChild("SOPIcons", 5)) end)
local ev = RS:WaitForChild("ItemsV2Event", 30)
local remotes = RS:WaitForChild("ItemRemotes", 30)
local fx = remotes and remotes:WaitForChild("ItemFX", 30)

local INK = Color3.fromRGB(21, 19, 31)
local NAVY = Color3.fromRGB(27, 31, 59)
local GOLD = Color3.fromRGB(255, 190, 30)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local C = {} -- what the tests read

local function icon(name) return Icons and Icons.get(name) or "" end
local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r) c.Parent = p return c end
local function stroke(p, t, col) local s = Instance.new("UIStroke") s.Thickness = t s.Color = col or INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = p return s end
local function label(parent, text, size, color)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1 l.Font = FONT l.Text = text l.TextSize = size l.TextColor3 = color or INK
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function drop(parent, r, off)
	local d = Instance.new("Frame") d.Name = "Drop" d.BackgroundColor3 = INK d.BackgroundTransparency = 0.45
	d.Size = UDim2.fromScale(1, 1) d.Position = UDim2.fromOffset(0, off or 4) d.ZIndex = 0 d.Parent = parent corner(d, r)
end
local function sound(name, parent, vol)
	local s = Defs.Sounds and Defs.Sounds[name]
	if not s then return end
	local snd = Instance.new("Sound")
	snd.SoundId = s.id snd.Volume = (vol or 1) * (s.vol or 0.5) snd.PlaybackSpeed = s.speed or 1
	snd.Parent = parent or Workspace
	pcall(function() snd:Play() end)
	Debris:AddItem(snd, 3)
end
local function nameOf(id) local d = Defs.Items[id] return d and string.upper(d.tool) or string.upper(tostring(id)) end

-- ===================== screen GUI =====================
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPItemsV2" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPItemsV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 214
gui.Parent = pg
C.gui = gui

-- receive card
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.new(0.5, 0, 1, -164)
card.Size = UDim2.fromOffset(320, 66)
card.BackgroundColor3 = WHITE
card.Visible = false
card.Parent = gui
corner(card, 16) stroke(card, 4) drop(card, 16, 5)
Instance.new("UIScale").Parent = card
local stripe = Instance.new("Frame") stripe.Name = "Rarity" stripe.Size = UDim2.new(0, 10, 1, -14) stripe.Position = UDim2.fromOffset(7, 7)
stripe.BorderSizePixel = 0 stripe.ZIndex = 2 stripe.Parent = card corner(stripe, 5)
local cIcon = Instance.new("ImageLabel") cIcon.Name = "Icon" cIcon.BackgroundTransparency = 1 cIcon.Size = UDim2.fromOffset(48, 48)
cIcon.Position = UDim2.fromOffset(24, 9) cIcon.ZIndex = 2 cIcon.Parent = card
local cName = label(card, "", 22) cName.Name = "ItemName" cName.Position = UDim2.fromOffset(80, 8) cName.Size = UDim2.new(1, -90, 0, 26) cName.ZIndex = 2
local cVerb = label(card, "", 15, NAVY) cVerb.Name = "Verb" cVerb.Position = UDim2.fromOffset(80, 35) cVerb.Size = UDim2.new(1, -90, 0, 20) cVerb.ZIndex = 2
cVerb.TextTruncate = Enum.TextTruncate.AtEnd
local chip = Instance.new("TextLabel") chip.Name = "Refill" chip.Font = FONT chip.Text = "+REFILL" chip.TextSize = 14 chip.TextColor3 = INK
chip.BackgroundColor3 = GOLD chip.AnchorPoint = Vector2.new(1, 0.5) chip.Position = UDim2.new(1, -6, 0, 0) chip.Size = UDim2.fromOffset(78, 24)
chip.ZIndex = 3 chip.Visible = false chip.Parent = card corner(chip, 12) stroke(chip, 2)
C.card = card
local cardTok = 0
function C.showCard(id, refill)
	local d = Defs.Items[id]
	if not d then return end
	cardTok += 1
	local tok = cardTok
	cIcon.Image = icon(d.action)
	cName.Text = nameOf(id)
	cVerb.Text = (d.ui and d.ui.verb) or ""
	stripe.BackgroundColor3 = (Defs.RarityColor and d.ui and Defs.RarityColor[d.ui.rarity]) or d.color or WHITE
	chip.Visible = refill == true
	card.Visible = true
	card.Position = UDim2.new(0.5, 0, 1, -130)
	pcall(function() TweenService:Create(card, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -164) }):Play() end)
	sound(refill and "PowerUp" or "Equip", nil, 0.8)
	task.delay(2.5, function() if cardTok == tok then card.Visible = false end end)
end

-- toast ("SHIELD used up")
local toast = Instance.new("Frame")
toast.Name = "Toast" toast.AnchorPoint = Vector2.new(0.5, 0.5) toast.Position = UDim2.fromScale(0.5, 0.3)
toast.Size = UDim2.fromOffset(250, 40) toast.BackgroundColor3 = WHITE toast.Visible = false toast.Parent = gui
corner(toast, 20) stroke(toast, 3) drop(toast, 20, 3)
local tIcon = Instance.new("ImageLabel") tIcon.Name = "Icon" tIcon.BackgroundTransparency = 1 tIcon.Size = UDim2.fromOffset(28, 28) tIcon.Position = UDim2.fromOffset(10, 6) tIcon.ZIndex = 2 tIcon.Parent = toast
local tText = label(toast, "", 18) tText.Name = "Text" tText.Position = UDim2.fromOffset(44, 0) tText.Size = UDim2.new(1, -52, 1, 0) tText.ZIndex = 2
C.toast = toast
local toastTok = 0
function C.showToast(text, ic)
	toastTok += 1
	local tok = toastTok
	tText.Text = text
	tIcon.Image = icon(ic or "fx_burst")
	toast.Visible = true
	task.delay(1.6, function() if toastTok == tok then toast.Visible = false end end)
end

-- charge pips (above the hotbar centre; the meter pill uses the same spot for meter items, never both)
local pips = Instance.new("Frame")
pips.Name = "Pips" pips.AnchorPoint = Vector2.new(0.5, 1) pips.Position = UDim2.new(0.5, 0, 1, -122)
pips.Size = UDim2.fromOffset(10, 22) pips.BackgroundTransparency = 1 pips.Visible = false pips.Parent = gui
local pipLayout = Instance.new("UIListLayout") pipLayout.FillDirection = Enum.FillDirection.Horizontal pipLayout.Padding = UDim.new(0, 6)
pipLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center pipLayout.Parent = pips
C.pips = pips
function C.setPips(left, max)
	for _, c in ipairs(pips:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
	if not max or max <= 0 then pips.Visible = false return end
	pips.Size = UDim2.fromOffset(max * 22, 22)
	for i = 1, max do
		local d = Instance.new("Frame") d.Name = "Pip" .. i d.Size = UDim2.fromOffset(16, 16)
		d.BackgroundColor3 = (i <= left) and GOLD or WHITE
		d:SetAttribute("Filled", i <= left)
		d.Parent = pips corner(d, 8) stroke(d, 2.5)
	end
	pips.Visible = true
end

-- buff chip (Turbo Soda)
local buff = Instance.new("Frame")
buff.Name = "Buff" buff.AnchorPoint = Vector2.new(0.5, 0) buff.Position = UDim2.new(0.5, 0, 0, 74)
buff.Size = UDim2.fromOffset(132, 40) buff.BackgroundColor3 = WHITE buff.Visible = false buff.Parent = gui
corner(buff, 20) stroke(buff, 3) drop(buff, 20, 3)
local bIcon = Instance.new("ImageLabel") bIcon.Name = "Icon" bIcon.BackgroundTransparency = 1 bIcon.Size = UDim2.fromOffset(28, 28) bIcon.Position = UDim2.fromOffset(8, 6) bIcon.ZIndex = 2 bIcon.Parent = buff
bIcon.Image = icon("act_drink")
local bText = label(buff, "", 18) bText.Name = "Text" bText.Position = UDim2.fromOffset(42, 0) bText.Size = UDim2.new(1, -48, 1, -8) bText.ZIndex = 2
local bBar = Instance.new("Frame") bBar.Name = "Bar" bBar.BackgroundColor3 = Color3.fromRGB(140, 235, 70) bBar.BorderSizePixel = 0
bBar.Position = UDim2.new(0, 42, 1, -10) bBar.Size = UDim2.new(1, -52, 0, 5) bBar.ZIndex = 2 bBar.Parent = buff corner(bBar, 3)
C.buff = buff
local buffUntil, buffDur = 0, 8

-- ===================== world effects =====================
local function burst(pos, color, n, speed)
	for i = 1, n do
		local p = Instance.new("Part")
		p.Name = "SOPShard" p.Size = Vector3.new(0.28, 0.28, 0.28) p.Color = color p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Anchored = false
		p.CFrame = CFrame.new(pos)
		local a = (i / n) * math.pi * 2
		p.AssemblyLinearVelocity = Vector3.new(math.cos(a) * speed, speed * 0.9, math.sin(a) * speed)
		p.Parent = Workspace
		Debris:AddItem(p, 0.8)
	end
end
local function poof(pos, color, size)
	local s = Instance.new("Part")
	s.Name = "SOPPoof" s.Shape = Enum.PartType.Ball s.Anchored = true s.CanCollide = false s.CanQuery = false s.CanTouch = false
	s.Material = Enum.Material.Neon s.Color = color or WHITE s.Size = Vector3.new(0.6, 0.6, 0.6) s.CFrame = CFrame.new(pos) s.Transparency = 0.2
	s.Parent = Workspace
	pcall(function() TweenService:Create(s, TweenInfo.new(0.35), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play() end)
	Debris:AddItem(s, 0.4)
	return s
end
local function ring(pos, radius, color, dur)
	local r = Instance.new("Part")
	r.Name = "SOPRing" r.Shape = Enum.PartType.Cylinder r.Anchored = true r.CanCollide = false r.CanQuery = false r.CanTouch = false
	r.Material = Enum.Material.Neon r.Color = color or WHITE r.Transparency = 0.45
	r.Size = Vector3.new(0.12, radius * 2, radius * 2)
	r.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	r.Parent = Workspace
	Debris:AddItem(r, dur or 0.5)
	return r
end
local function pop(adornee, text, color)
	if not adornee then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPPop" bb.Size = UDim2.fromOffset(120, 40) bb.StudsOffset = Vector3.new(0, 2.5, 0) bb.AlwaysOnTop = true bb.Adornee = adornee
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Font = FONT l.TextScaled = true
	l.Text = text l.TextColor3 = color or WHITE l.TextStrokeColor3 = INK l.TextStrokeTransparency = 0 l.Parent = bb
	bb.Parent = adornee
	Debris:AddItem(bb, 0.6)
	return bb
end
C.burst, C.poof, C.ring, C.pop = burst, poof, ring, pop

local function handleOf(tool) local h = tool and tool:FindFirstChild("Handle") return (h and h:IsA("BasePart")) and h or nil end

-- the used-up moment: the model breaks in the hand, then a toast for its owner
function C.usedUp(id, model, pos, why)
	local d = Defs.Items[id]
	local color = d and d.color or WHITE
	local tool = nil
	if model then for _, t in ipairs(model:GetChildren()) do if t:IsA("Tool") and t:GetAttribute("ItemId") == id then tool = t end end end
	local h = handleOf(tool)
	local at = (h and h.Position) or (typeof(pos) == "Vector3" and pos) or Vector3.zero
	if tool then
		for _, p in ipairs(tool:GetDescendants()) do
			if p:IsA("BasePart") and p.Name ~= "Handle" then
				pcall(function() TweenService:Create(p, TweenInfo.new(0.35), { LocalTransparencyModifier = 1 }):Play() end)
			end
		end
	end
	burst(at, color, 8, 14)
	poof(at, (id == "PhoenixFeather" or id == "Fireball") and Color3.fromRGB(255, 154, 46) or WHITE, 3.2)
	sound("Pow", h, 0.5)
	if model and model == player.Character then
		C.showToast(nameOf(id) .. " used up", d and d.action)
	end
end

-- ===================== events =====================
if ev then ev.OnClientEvent:Connect(function(kind, a, b, c, dd)
	if kind == "card" then C.showCard(a, b)
	elseif kind == "usedUp" then C.usedUp(a, b, c, dd)
	elseif kind == "flap" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then burst(r.Position - Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 154, 46), 10, 10) poof(r.Position, Color3.fromRGB(255, 200, 90), 4) sound("Flap", r, 0.9) end
	elseif kind == "glide" then
		local r = a and a:FindFirstChild("HumanoidRootPart")
		if r then
			local e = r:FindFirstChild("SOPEmbers")
			if b and not e then
				e = Instance.new("ParticleEmitter") e.Name = "SOPEmbers" e.Rate = 40
				e.Color = ColorSequence.new(Color3.fromRGB(255, 154, 46), Color3.fromRGB(255, 220, 120))
				e.Lifetime = NumberRange.new(0.4, 0.8) e.Speed = NumberRange.new(1, 3) e.LightEmission = 0.8
				e.Size = NumberSequence.new(0.35, 0) e.Parent = r
			elseif not b and e then e:Destroy() end
		end
	end
end) end

local mySlamRing = nil
if fx then fx.OnClientEvent:Connect(function(kind, a, b, c, d)
	if kind == "swing" then -- a = id, b = char: the Slam Hammer's reach shows during its wind-up
		local def = Defs.Items[a]
		local r = b and b:FindFirstChild("HumanoidRootPart")
		if def and def.slam and r then
			ring(r.Position - Vector3.new(0, 2.8, 0), def.range, WHITE, def.windup or 0.45)
			sound("Whoosh", r, 0.6)
		end
	elseif kind == "energy" then -- a = char, b = duration (Turbo Soda)
		if a == player.Character then buffDur = b or 8 buffUntil = os.clock() + buffDur buff.Visible = true end
	elseif kind == "gust" then
		if b == player.Character then C.coneOn = true end
	elseif kind == "gustEnd" then
		if b == player.Character then C.coneOn = false end
	elseif kind == "miss" then -- a = id (the engine only sends its owner a text note): a miss still SHOWS and SOUNDS
		C.missFx(a)
	end
end) end

-- a miss: target items fire a short fizzling beam along the aim; anything else puffs grey at the hand
function C.missFx(id)
	local d = Defs.Items[id]
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (d and root) then return end
	local head = ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
	local from = head.Position + dir * 1.5
	if d.kind == "target" then
		local len = math.min(d.range or 30, 30)
		local b = Instance.new("Part")
		b.Name = "SOPMissBeam" b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
		b.Material = Enum.Material.Neon b.Transparency = 0.25
		b.Color = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
		b.Size = Vector3.new(0.18, 0.18, len)
		b.CFrame = CFrame.lookAt(from + dir * (len / 2), from + dir * len)
		b.Parent = Workspace
		pcall(function() TweenService:Create(b, TweenInfo.new(0.3), { Transparency = 1, Size = Vector3.new(0.02, 0.02, len) }):Play() end)
		Debris:AddItem(b, 0.35)
		poof(from + dir * len, Color3.fromRGB(200, 205, 215), 1.6)
		sound("Zap", root, 0.5)
	else
		poof(root.Position + Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) * 2.5, Color3.fromRGB(200, 205, 215), 1.8)
		sound("Squeak", root, 0.5)
	end
	C.lastMiss = id
end

-- ===================== the shield / meter watcher (every fighter, 10 Hz) =====================
local seen = setmetatable({}, { __mode = "k" }) -- [tool] = { seq, state }
local function fighters()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(out, p.Character) end end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then for _, m in ipairs(bots:GetChildren()) do table.insert(out, m) end end
	return out
end
function C.scanMeters()
	for _, ch in ipairs(fighters()) do
		for _, t in ipairs(ch:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ItemId") == "Shield" then
				local s = seen[t]
				local seq, st = t:GetAttribute("MeterBlockSeq") or 0, t:GetAttribute("MeterState")
				if not s then s = { seq = seq, st = st } seen[t] = s end
				local h = handleOf(t)
				if seq ~= s.seq then
					s.seq = seq
					if h then burst(h.Position, WHITE, 12, 12) pop(h, "BLOCK!", WHITE) sound("ShieldBlock", h, 1) end
				end
				if st ~= s.st then
					local was = s.st
					s.st = st
					local glow = h and h:FindFirstChild("SOPRimGlow")
					if st == "active" then
						if h and not glow then glow = Instance.new("PointLight") glow.Name = "SOPRimGlow" glow.Color = Color3.fromRGB(140, 210, 255) glow.Range = 8 glow.Brightness = 2 glow.Parent = h end
						sound("ShieldUp", h, 0.8)
					elseif glow then glow:Destroy() end
					if st == "broken" and h then burst(h.Position, Color3.fromRGB(200, 205, 215), 8, 16) pop(h, "BROKEN", Color3.fromRGB(242, 66, 60)) sound("Pow", h, 0.8) end
					if st == "ready" and (was == "recharging" or was == "broken") and h then poof(h.Position, Color3.fromRGB(190, 230, 255), 2.4) end
				end
			end
		end
	end
end

-- ===================== my equipped item: pips, target outline, place ghost, fan cone =====================
local outline = nil
local ghost = nil
local cone = nil
local function myTool()
	local ch = player.Character
	return ch and ch:FindFirstChildOfClass("Tool"), ch
end
local function clearOutline() if outline then outline:Destroy() outline = nil end C.outlined = nil end
local function clearGhost() if ghost then ghost:Destroy() ghost = nil end end
-- the same cone the server's pickTarget uses: nearest fighter within range whose direction is inside coneDeg of the aim
function C.pickTarget(origin, dir, range, coneDeg)
	local best, bestD = nil, math.huge
	local cosMax = math.cos(math.rad(coneDeg))
	for _, ch in ipairs(fighters()) do
		if ch ~= player.Character then
			local r = ch:FindFirstChild("HumanoidRootPart")
			local hum = ch:FindFirstChildOfClass("Humanoid")
			if r and hum and hum.Health > 0 then
				local to = r.Position - origin
				local dist = to.Magnitude
				if dist <= range and dist > 0.1 and to.Unit:Dot(dir) >= cosMax and dist < bestD then best, bestD = ch, dist end
			end
		end
	end
	return best
end
local lastPipKey = nil
function C.update()
	local tool, ch = myTool()
	local id = tool and tool:GetAttribute("ItemId")
	local d = id and Defs.Items[id]
	-- pips
	local key = d and (d.uses or 0) > 0 and (id .. ":" .. tostring(tool:GetAttribute("Uses")) .. ":" .. tostring(tool:GetAttribute("MaxUses"))) or nil
	if key ~= lastPipKey then
		lastPipKey = key
		if key then C.setPips(tool:GetAttribute("Uses") or d.uses, tool:GetAttribute("MaxUses") or d.uses) else C.setPips(0, 0) end
	end
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local head = ch and ch:FindFirstChild("Head") or root
	local cam = Workspace.CurrentCamera
	-- target outline (Swap Blaster / Freeze Ray)
	if d and d.kind == "target" and head and not tool:GetAttribute("UsedUp") then
		local dir = (cam and cam.CFrame.LookVector) or root.CFrame.LookVector
		local tgt = C.pickTarget(head.Position, dir, d.range or 45, d.coneDeg or 10)
		if tgt ~= C.outlined then
			clearOutline()
			if tgt then
				outline = Instance.new("Highlight")
				outline.Name = "SOPTargetOutline"
				outline.FillTransparency = 0.85
				outline.OutlineColor = (d.effect == "freeze") and Color3.fromRGB(150, 225, 255) or Color3.fromRGB(175, 120, 255)
				outline.FillColor = outline.OutlineColor
				outline.Adornee = tgt
				outline.Parent = gui
				C.outlined = tgt
			end
		end
	else
		clearOutline()
	end
	-- place ghost (Launch Pad / Banana Peel)
	if d and d.kind == "place" and root and not tool:GetAttribute("UsedUp") then
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		local from = root.Position + look * ((d.place and d.place.ahead) or 3)
		local hit = Workspace:Raycast(from, Vector3.new(0, -12, 0))
		if hit then
			if not ghost then
				ghost = Instance.new("Part")
				ghost.Name = "SOPPlaceGhost" ghost.Anchored = true ghost.CanCollide = false ghost.CanQuery = false ghost.CanTouch = false
				ghost.Material = Enum.Material.ForceField ghost.Color = d.color or WHITE ghost.Transparency = 0.4
				ghost.Shape = Enum.PartType.Cylinder
				local w = (d.place and d.place.kind == "pad") and 4 or 1.8
				ghost.Size = Vector3.new(0.2, w, w)
				ghost.Parent = Workspace
			end
			ghost.CFrame = CFrame.new(hit.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		else
			clearGhost()
		end
	else
		clearGhost()
	end
	-- fan cone outline on the floor while I'm blowing
	if C.coneOn and d and d.coneDot and root then
		if not cone then
			cone = Instance.new("Model") cone.Name = "SOPFanCone"
			for i = 1, 2 do
				local b = Instance.new("Part") b.Name = "Edge" .. i b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false
				b.Material = Enum.Material.Neon b.Color = Color3.fromRGB(143, 211, 255) b.Transparency = 0.5 b.Size = Vector3.new(0.15, 0.08, d.range)
				b.Parent = cone
			end
			cone.Parent = Workspace
		end
		local half = math.acos(math.clamp(d.coneDot, -1, 1))
		local base = CFrame.new(root.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z), 0)
		for i, b in ipairs({ cone:FindFirstChild("Edge1"), cone:FindFirstChild("Edge2") }) do
			if b then b.CFrame = base * CFrame.Angles(0, (i == 1 and 1 or -1) * half, 0) * CFrame.new(0, 0, -d.range / 2) end
		end
	elseif cone then
		cone:Destroy() cone = nil
	end
	-- buff chip
	if buff.Visible then
		local left = buffUntil - os.clock()
		if left <= 0 then buff.Visible = false
		else
			bText.Text = string.format("TURBO %ds", math.ceil(left))
			bBar.Size = UDim2.new((1 - 52 / 132) * left / buffDur, 0, 0, 5)
		end
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	C.update()
	acc += dt or 0
	if acc >= 0.1 then acc = 0 C.scanMeters() end
end)

_G.SOPItemsV2Client = C
