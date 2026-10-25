-- SOPActionHUD (StarterPlayer.StarterPlayerScripts LocalScript) - Tab, lane C, Oct 14 2026.
-- v235 (Tab, lane A): layout avoids the BackpackUI hotbar (full 6-slot width) via SOPActionHUDCore.layout(..., avoid).
-- The BedWars-mobile style action buttons for touch screens, replacing ControlSystem's orange "ITEM" button and the
-- KitAbilityUI square on phones/tablets:
--   ITEM      big white disc left of the jump button; its 2D icon follows what you hold (sword / aim / shield / throw /
--             place / drink / ... from ItemDefs `action`, then name, then kind). Press/hold/release goes to the item system
--             exactly like the old button did (_G.SOPItemInput for new items, tool:Activate() for old tools).
--   BLESSING  above the jump button, rarity-coloured ring, radial cooldown wipe + seconds, soft "ready" ping.
--   SPRINT    small toggle further left; white runner when off, mint disc + speed lines when on, stamina arc around it,
--             shakes when the bar is empty. Calls _G.SOPSprint.toggle() (night/modules/Sprint).
-- Placed around Roblox's own jump button (DeviceProfile.jumpRect) inside the device safe area; re-laid out on rotate,
-- resize and when Roblox rebuilds its touch controls. Hidden unless the device has touch.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local Core = require(RS:WaitForChild("SOPActionHUDCore"))
local Icons = require(RS:WaitForChild("SOPIcons"))
local C = Core.Config
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 10)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:FindFirstChild("ItemDefs")
	if m then ItemDefs = require(m) end
end)
local KitAbilities = {}
pcall(function() KitAbilities = require(RS:WaitForChild("KitAbilities", 10)) or {} end)
local rarityOf, rarityColor = {}, {}
pcall(function()
	local BC = require(RS:WaitForChild("BlessingCatalog", 5))
	for _, b in ipairs(BC.Blessings or BC.List or BC) do
		if type(b) == "table" and b.name then rarityOf[b.name] = b.rarity end
	end
	rarityColor = BC.RarityColors or {}
end)

-- one instance only (the script lives in PlayerScripts and runs once, but be safe on hot reloads)
for _, old in ipairs(pg:GetChildren()) do
	if old.Name == "SOPActionHUD" and old:IsA("ScreenGui") then old:Destroy() end
end
local screen = Instance.new("ScreenGui")
screen.Name = "SOPActionHUD"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true -- same space as Roblox's TouchGui, so jumpRect lines up
screen.DisplayOrder = 221 -- above ControlSystem (220)
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Enabled = UIS.TouchEnabled
screen.Parent = pg

-- ===== building blocks (Shop family: white disc, INK stroke 4, hard INK drop, FredokaOne) =====
local function circle(parent, name, color, z)
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z or 1
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	f.Parent = parent
	return f, c
end

-- two-half radial wipe (cooldown / stamina arc); returns a setter f(0..1)
local function radial(parent, name, color, transparency, z)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromScale(1, 1)
	holder.ZIndex = z
	holder.Parent = parent
	local seq = {}
	for _, kp in ipairs(Core.RADIAL_TRANSPARENCY) do table.insert(seq, NumberSequenceKeypoint.new(kp[1], kp[2])) end
	local halves = {}
	for i, side in ipairs({ "R", "L" }) do
		local clip = Instance.new("Frame")
		clip.Name = "Half" .. side
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Size = UDim2.fromScale(0.5, 1)
		clip.Position = UDim2.fromScale(side == "R" and 0.5 or 0, 0)
		clip.ZIndex = z
		clip.Parent = holder
		local disc = circle(clip, "Disc", color, z)
		disc.BackgroundTransparency = transparency
		disc.Size = UDim2.fromScale(2, 1)
		disc.Position = UDim2.fromScale(side == "R" and -1 or 0, 0)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new(seq)
		g.Parent = disc
		halves[i] = { clip = clip, grad = g }
	end
	local last = -1
	local function set(f)
		f = math.clamp(f or 0, 0, 1)
		if math.abs(f - last) < 0.002 then return end
		last = f
		local rr, lr, rOn, lOn = Core.radial(f)
		halves[1].grad.Rotation = rr
		halves[2].grad.Rotation = lr
		halves[1].clip.Visible = rOn
		halves[2].clip.Visible = lOn
		holder.Visible = f > 0
	end
	set(0)
	return set, holder
end

local function makeButton(name)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(70, 70)
	b.Visible = false
	b.ZIndex = 2
	b.Parent = screen
	local scale = Instance.new("UIScale") scale.Parent = b
	local drop = circle(b, "Drop", C.INK, 2)
	drop.BackgroundTransparency = 0.45
	drop.Size = UDim2.fromScale(1, 1)
	drop.Position = UDim2.fromOffset(0, C.Drop)
	local disc = circle(b, "Disc", C.DISC, 4)
	disc.Size = UDim2.fromScale(1, 1)
	local st = Instance.new("UIStroke") st.Thickness = C.Stroke st.Color = C.INK st.Parent = disc
	local glyph = Instance.new("ImageLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(C.GlyphScale, C.GlyphScale)
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.ZIndex = 6
	glyph.Parent = disc
	-- text fallback while an icon id is still 0 (never an emoji, never a default Roblox icon)
	local fb = Instance.new("TextLabel")
	fb.Name = "Fallback"
	fb.BackgroundTransparency = 1
	fb.AnchorPoint = Vector2.new(0.5, 0.5)
	fb.Position = UDim2.fromScale(0.5, 0.5)
	fb.Size = UDim2.fromScale(0.82, 0.4)
	fb.Font = Enum.Font.FredokaOne
	fb.TextScaled = true
	fb.TextColor3 = C.INK
	fb.ZIndex = 6
	fb.Parent = disc
	local o = { btn = b, scale = scale, disc = disc, stroke = st, glyph = glyph, fallback = fb, icon = nil, base = C.DISC }
	function o.setIcon(nameIcon)
		if o.icon == nameIcon then return end
		o.icon = nameIcon
		local img = Icons.get(nameIcon)
		glyph.Image = img
		glyph.Visible = img ~= ""
		fb.Text = Core.label(nameIcon)
		fb.Visible = img == ""
	end
	function o.setBase(col)
		o.base = col
		if not o.pressed then disc.BackgroundColor3 = col end
	end
	function o.press(down)
		o.pressed = down
		disc.BackgroundColor3 = down and C.PRESS or o.base
		TweenService:Create(scale, TweenInfo.new(down and 0.06 or 0.1, down and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = down and 0.9 or 1 }):Play()
	end
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(true) end
	end)
	b.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then o.press(false) end
	end)
	b.MouseLeave:Connect(function() if o.pressed then o.press(false) end end)
	return o
end

local function badge(parent, color)
	local f = Instance.new("TextLabel")
	f.Name = "Badge"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.86, 0.14)
	f.Size = UDim2.fromScale(0.36, 0.36)
	f.BackgroundColor3 = color
	f.Font = Enum.Font.FredokaOne
	f.TextScaled = true
	f.TextColor3 = C.INK
	f.ZIndex = 9
	f.Visible = false
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = f
	local s = Instance.new("UIStroke") s.Thickness = 2.5 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = f
	f.Parent = parent
	return f
end

-- ===== the three buttons =====
local item = makeButton("ItemButton")
local usesBadge = badge(item.btn, C.GOLD)

local bless = makeButton("BlessingButton")
bless.setIcon("act_blessing")
local ring = Instance.new("UIStroke") -- rarity ring just outside the ink stroke
ring.Name = "RarityRing"
ring.Thickness = 3
ring.Color = Color3.fromRGB(185, 192, 208)
local ringHolder = circle(bless.btn, "RingHolder", C.DISC, 3)
ringHolder.BackgroundTransparency = 1
ringHolder.AnchorPoint = Vector2.new(0.5, 0.5)
ringHolder.Position = UDim2.fromScale(0.5, 0.5)
ringHolder.Size = UDim2.new(1, 7, 1, 7)
ring.Parent = ringHolder
local setCooldown = radial(bless.disc, "Cooldown", C.INK, 0.4, 7)
local cdText = Instance.new("TextLabel")
cdText.Name = "CooldownText"
cdText.BackgroundTransparency = 1
cdText.AnchorPoint = Vector2.new(0.5, 0.5)
cdText.Position = UDim2.fromScale(0.5, 0.5)
cdText.Size = UDim2.fromScale(0.6, 0.45)
cdText.Font = Enum.Font.FredokaOne
cdText.TextScaled = true
cdText.TextColor3 = Color3.new(1, 1, 1)
cdText.Text = ""
cdText.ZIndex = 8
local cdStroke = Instance.new("UIStroke") cdStroke.Thickness = 2.5 cdStroke.Color = C.INK cdStroke.Parent = cdText
cdText.Parent = bless.disc
local ping = circle(bless.btn, "ReadyPing", C.DISC, 1)
ping.BackgroundTransparency = 1
ping.AnchorPoint = Vector2.new(0.5, 0.5)
ping.Position = UDim2.fromScale(0.5, 0.5)
ping.Size = UDim2.fromScale(1, 1)
local pingStroke = Instance.new("UIStroke") pingStroke.Thickness = 3 pingStroke.Color = C.DISC pingStroke.Transparency = 1 pingStroke.Parent = ping
local toast = Instance.new("TextLabel")
toast.Name = "FailToast"
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 0, -10)
toast.Size = UDim2.fromOffset(170, 26)
toast.BackgroundColor3 = C.INK
toast.BackgroundTransparency = 0.25
toast.Font = Enum.Font.FredokaOne
toast.TextColor3 = Color3.new(1, 1, 1)
toast.TextSize = 15
toast.Visible = false
toast.ZIndex = 10
do local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = toast
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = C.INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = toast end
toast.Parent = bless.btn

local sprint = makeButton("SprintButton")
sprint.setIcon("act_sprint_off")
local arcHolder = Instance.new("Frame") -- stamina arc: a radial disc 8 px larger than the button, behind it
arcHolder.Name = "StaminaArc"
arcHolder.BackgroundTransparency = 1
arcHolder.AnchorPoint = Vector2.new(0.5, 0.5)
arcHolder.Position = UDim2.fromScale(0.5, 0.5)
arcHolder.Size = UDim2.new(1, 10, 1, 10)
arcHolder.ZIndex = 1
arcHolder.Parent = sprint.btn
local setArc, arcDisc = radial(arcHolder, "Arc", C.SPRINT_ON, 0, 1)

-- meter items (Shield...): a thin arc around the ITEM button that follows the tool's MeterValue (MeterItem module)
local meterHolder = Instance.new("Frame")
meterHolder.Name = "MeterArc"
meterHolder.BackgroundTransparency = 1
meterHolder.AnchorPoint = Vector2.new(0.5, 0.5)
meterHolder.Position = UDim2.fromScale(0.5, 0.5)
meterHolder.Size = UDim2.new(1, 10, 1, 10)
meterHolder.ZIndex = 1
meterHolder.Visible = false
meterHolder.Parent = item.btn
local setMeterArc, meterDisc = radial(meterHolder, "Arc", Color3.fromRGB(59, 163, 255), 0, 1)
local function refreshMeterArc(tool)
	local v = tool and tool:GetAttribute("MeterValue")
	meterHolder.Visible = type(v) == "number"
	if type(v) ~= "number" then return end
	setMeterArc(math.clamp(v / 100, 0, 1))
	local st = tool:GetAttribute("MeterState")
	local col = (st == "broken" or v < 20) and Color3.fromRGB(242, 66, 60) or Color3.fromRGB(59, 163, 255)
	for _, half in ipairs(meterDisc:GetChildren()) do
		local d = half:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = col end
	end
end

-- ===== layout =====
local function localJump()
	local vp = (screen.AbsoluteSize and screen.AbsoluteSize.X > 0) and screen.AbsoluteSize
		or (DP and DP.Viewport) or (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local jp, js
	if DP and DP.jumpRect then
		jp, js = DP.jumpRect()
		jp = DP.toLocal(screen, jp)
	else
		local small = math.min(vp.X, vp.Y) <= 500
		js = Vector2.new(small and 70 or 120, small and 70 or 120)
		jp = Vector2.new(vp.X - (small and 95 or 170), vp.Y - (small and 90 or 210))
	end
	return vp, jp, js
end

-- v235: the BackpackUI hotbar (bottom centre) is avoided at its FULL 6-slot width, so the buttons never sit on a hotbar
-- slot and never jump around as items come and go (reviewer: SPRINT covered slots 4-6 on phones)
local HOTBAR_SLOTS, HOTBAR_SLOT, HOTBAR_PAD = 6, 76, 12
local function hotbarAvoid()
	local bh = pg:FindFirstChild("BackpackHUD")
	local hb = bh and bh:FindFirstChild("Hotbar")
	if not (hb and hb:IsA("GuiObject")) then return nil end
	local ap, as = hb.AbsolutePosition, hb.AbsoluteSize
	if as.Y <= 4 then return nil end
	local s = as.Y / HOTBAR_SLOT -- the hotbar's own on-screen scale
	local w = math.max(as.X, (HOTBAR_SLOTS * HOTBAR_SLOT + (HOTBAR_SLOTS - 1) * HOTBAR_PAD) * s)
	local p = (DP and DP.toLocal) and DP.toLocal(screen, ap) or (ap - screen.AbsolutePosition)
	local cx = p.X + as.X / 2
	return { { cx - w / 2, p.Y, cx + w / 2, p.Y + as.Y } }
end

local lastLayout = nil
local function layout()
	local vp, jp, js = localJump()
	local safe = (DP and DP.Safe) or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local okA, avoid = pcall(hotbarAvoid)
	local L = Core.layout(vp, safe, jp, js, okA and avoid or nil)
	lastLayout = L
	for name, o in pairs({ item = item, blessing = bless, sprint = sprint }) do
		local r = L[name]
		o.btn.Position = UDim2.fromOffset(math.floor(r.x + 0.5), math.floor(r.y + 0.5))
		o.btn.Size = UDim2.fromOffset(math.floor(r.s + 0.5), math.floor(r.s + 0.5))
	end
	return L
end

-- ===== ITEM =====
local function getTool(includeBackpack)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if not tool and includeBackpack then
		local bp = player:FindFirstChild("Backpack")
		tool = bp and bp:FindFirstChildOfClass("Tool")
	end
	return tool
end
local function heldItem()
	local t = getTool(false)
	return (t and t:GetAttribute("ItemId")) and t or nil
end
local function alive()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and (hum.Health or 0) > 0
end

local shownTool = nil
local usesConn = nil
local meterConn = nil
local function refreshItem()
	local tool = getTool(true)
	local show = tool ~= nil and alive()
	item.btn.Visible = show
	if not show then shownTool = nil meterHolder.Visible = false return end
	item.setIcon(Core.actionFor(tool, ItemDefs))
	refreshMeterArc(tool)
	local u = Core.usesFor(tool, ItemDefs)
	usesBadge.Visible = u ~= nil
	if u then usesBadge.Text = tostring(u) end
	if shownTool ~= tool then
		shownTool = tool
		if usesConn then usesConn:Disconnect() end
		if meterConn then meterConn:Disconnect() end
		meterConn = tool:GetAttributeChangedSignal("MeterValue"):Connect(function() if shownTool == tool then refreshMeterArc(tool) end end)
		usesConn = tool:GetAttributeChangedSignal("Uses"):Connect(function()
			if shownTool == tool then
				local n = Core.usesFor(tool, ItemDefs)
				usesBadge.Visible = n ~= nil
				if n then usesBadge.Text = tostring(n) end
			end
		end)
		-- small pop so a new item is noticed (Nguyen: "I click it and I don't even know what happens")
		item.scale.Scale = 0.8
		TweenService:Create(item.scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local itemDebounce = false
local function useItem()
	if itemDebounce then return end
	itemDebounce = true
	task.delay(0.35, function() itemDebounce = false end)
	local char = player.Character
	local tool = getTool(false)
	if not tool then
		tool = getTool(true)
		if tool and char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then hum:EquipTool(tool) end
		end
	end
	if tool then
		if tool:GetAttribute("ItemId") and _G.SOPItemInput then return end -- press/hold/release path below
		pcall(function() tool:Activate() end)
	end
end
local heldInput = nil
item.btn.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if heldItem() and _G.SOPItemInput then
		heldInput = input
		_G.SOPItemInput(true)
	end
end)
UIS.InputEnded:Connect(function(input)
	if heldInput and input == heldInput then
		heldInput = nil
		if _G.SOPItemInput then _G.SOPItemInput(false) end
	end
end)
item.btn.Activated:Connect(useItem)

local refreshAll -- defined below
local bound = setmetatable({}, { __mode = "k" })
local function bindContainers()
	for _, c in ipairs({ player.Character, player:FindFirstChild("Backpack") }) do
		if c and not bound[c] then
			bound[c] = true
			c.ChildAdded:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
			c.ChildRemoved:Connect(function(ch) if ch:IsA("Tool") then task.defer(refreshItem) end end)
		end
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not bound[hum] then
		bound[hum] = true
		hum.Died:Connect(function()
			if heldInput then heldInput = nil if _G.SOPItemInput then _G.SOPItemInput(false) end end
			task.defer(refreshAll)
		end)
	end
end

-- ===== BLESSING =====
local abilityRemote = RS:WaitForChild("UseKitAbility", 10)
local cooldownUntil, cooldownDur = 0, 1
local currentKit = nil
local function refreshBless()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	currentKit = kit
	local def = KitAbilities[kit]
	bless.btn.Visible = def ~= nil and player:GetAttribute("InRound") == true and alive()
	local col = rarityColor[rarityOf[kit] or ""]
	ring.Color = typeof(col) == "Color3" and col or Color3.fromRGB(185, 192, 208)
end
local function useBlessing()
	if not currentKit or not KitAbilities[currentKit] then return end
	if os.clock() < cooldownUntil then return end
	local api = _G.SOPKitAbility
	if api and api.use then api.use() -- KitAbilityUI's own path (grapple aim, Judas target...)
	elseif abilityRemote then abilityRemote:FireServer() end
end
bless.btn.Activated:Connect(useBlessing)
local toastSeq = 0
local function showFail(msg)
	toastSeq += 1
	local my = toastSeq
	toast.Text = msg
	toast.Visible = true
	task.delay(1.6, function() if my == toastSeq then toast.Visible = false end end)
end
if abilityRemote then
	abilityRemote.OnClientEvent:Connect(function(kitName, duration, failMsg)
		cooldownUntil = os.clock() + (duration or 1)
		cooldownDur = math.max(duration or 1, 0.05)
		if type(failMsg) == "string" and failMsg ~= "" then showFail(failMsg) end
	end)
end

-- ===== SPRINT =====
local SprintCfg = nil
pcall(function() SprintCfg = require(RS:WaitForChild("SOPSprint", 10)).Config end)
local function sprintAPI() return _G.SOPSprint end
local function refreshSprint()
	local api = sprintAPI()
	local allowed = SprintCfg == nil or SprintCfg.AllowInLobby or player:GetAttribute("InRound") == true
	sprint.btn.Visible = api ~= nil and allowed and alive()
	if not api then return end
	local on = api.isOn()
	sprint.setIcon(on and "act_sprint_on" or "act_sprint_off")
	sprint.setBase((player:GetAttribute("RoundFrozen") or api.winded()) and C.DISABLED or (on and C.SPRINT_ON or C.DISC))
	local s = api.stamina()
	setArc(s < 0.999 and s or 0) -- full bar = no arc (clean), draining = arc
	arcDisc.Visible = s < 0.999
	for _, h in ipairs(arcDisc:GetChildren()) do
		local d = h:FindFirstChild("Disc")
		if d then d.BackgroundColor3 = api.winded() and Color3.fromRGB(255, 77, 109) or (s < 0.25 and Color3.fromRGB(255, 176, 32) or C.SPRINT_ON) end
	end
end
local function shake()
	local b = sprint.btn
	local p0 = b.Position
	task.spawn(function()
		for _, dx in ipairs({ -6, 6, -4, 4, -2, 0 }) do
			b.Position = UDim2.new(p0.X.Scale, p0.X.Offset + dx, p0.Y.Scale, p0.Y.Offset)
			task.wait(0.03)
		end
		b.Position = p0
	end)
end
sprint.btn.Activated:Connect(function()
	local api = sprintAPI()
	if api then api.toggle() end
	task.defer(refreshSprint)
end)
local sprintHooked = false
local function hookSprint()
	local api = sprintAPI()
	if sprintHooked or not api then return end
	sprintHooked = true
	if api.Changed then api.Changed:Connect(function() refreshSprint() end) end
	if api.Exhausted then api.Exhausted:Connect(function() shake() refreshSprint() end) end
end

-- ===== refresh / visibility =====
function refreshAll()
	screen.Enabled = UIS.TouchEnabled
	hookSprint()
	bindContainers()
	refreshItem()
	refreshBless()
	refreshSprint()
end
for _, a in ipairs({ "CurrentKit", "InRound", "RoundFrozen" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshAll)
end
for _, a in ipairs({ "SprintOn", "SprintStamina", "SprintWinded", "Sprinting" }) do
	player:GetAttributeChangedSignal(a):Connect(refreshSprint)
end
player.CharacterAdded:Connect(function()
	heldInput = nil
	task.defer(refreshAll)
end)
player.ChildAdded:Connect(function(c) if c:IsA("Backpack") then task.defer(refreshAll) end end)
UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(function() refreshAll() layout() end)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
if DP and DP.Changed then DP.Changed:Connect(layout) end
local hookedHotbar = nil
local function hookHotbar(d)
	if hookedHotbar == d or not d:IsA("GuiObject") then return end
	hookedHotbar = d
	task.defer(layout)
	d:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
end
do local bh = pg:FindFirstChild("BackpackHUD") local hb = bh and bh:FindFirstChild("Hotbar") if hb then hookHotbar(hb) end end
pg.DescendantAdded:Connect(function(d)
	if d.Name == "Hotbar" and d.Parent and d.Parent.Name == "BackpackHUD" then hookHotbar(d) end
	if d.Name == "JumpButton" then
		task.defer(layout)
		if d:IsA("GuiObject") then
			d:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
			d:GetPropertyChangedSignal("Visible"):Connect(layout)
		end
	end
end)

-- per frame: only the cooldown wipe and the ready ping (cheap: early-outs when idle or hidden)
local wasCooling, nextPing = false, 0
RunService.RenderStepped:Connect(function()
	if not screen.Enabled or not bless.btn.Visible then return end
	local now = os.clock()
	local remain = cooldownUntil - now
	if remain > 0 then
		wasCooling = true
		setCooldown(remain / cooldownDur)
		cdText.Text = Core.cooldownText(remain)
		bless.glyph.ImageTransparency = 0.45
		bless.fallback.TextTransparency = 0.45
	elseif wasCooling then
		wasCooling = false
		setCooldown(0)
		cdText.Text = ""
		bless.glyph.ImageTransparency = 0
		bless.fallback.TextTransparency = 0
		nextPing = 0
	end
	if remain <= 0 and now >= nextPing then
		nextPing = now + 4
		ping.Size = UDim2.fromScale(1, 1)
		pingStroke.Transparency = 0.1
		TweenService:Create(ping, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1.35, 1.35) }):Play()
		TweenService:Create(pingStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
end)

-- slow safety net (tools can arrive in odd orders; _G.SOPSprint may load after us)
task.spawn(function()
	while screen.Parent do
		task.wait(0.5)
		if screen.Enabled then
			hookSprint()
			local tool = getTool(true)
			if (tool ~= nil and alive()) ~= item.btn.Visible or (tool and tool ~= shownTool) then refreshItem() end
			if sprintAPI() and not sprint.btn.Visible then refreshSprint() end
		end
	end
end)

-- public: other GUIs / tests can read the layout and the current icon
_G.SOPActionHUD = {
	layout = layout,
	lastLayout = function() return lastLayout end,
	icon = function() return item.icon end,
	refresh = refreshAll,
}

layout()
refreshAll()
task.delay(2, layout) -- Roblox builds TouchGui a moment after spawn
