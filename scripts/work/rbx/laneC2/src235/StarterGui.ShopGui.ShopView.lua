-- ShopView v15 (Tab, Oct 10 2026): one stable layout centred below Roblox's top bar (no per-frame re-fit = no vibration),
-- every other game GUI off while open (ReplicatedStorage.PanelHud), a bottom "more below" fade.
-- ShopView v13 (Tab, Oct 10 2026): v12 + dead-centre layout with the lobby HUD hidden while open (ShopHud), lobby-only,
-- Global 2x Luck as a repeatable 1-hour product (live "ACTIVE! mm:ss" tag, clover burst + "+1 HOUR!"),
-- ShopConfig.PreviewIgnoreOwnership for testing.
-- ShopView v12 (Tab, Oct 10 2026): the APPROVED v4m look (design v4j + the v4l/v4m animations) as a swappable
-- view module. Design source: work/shopmock/v4/v4m_anim.html; effect spec: EFFECTS-NOTES.md + CLOVER-ANIM-NOTES.md.
-- Contract (see ShopGui.ShopController): mount(gui, Shop) builds under gui, shows on gui.Enabled, ends its close with
-- gui.Enabled = false, honours DP_CloseHook / DP_Close (console B), fits with ReplicatedStorage.DeviceProfile, and
-- buys / redeems / reads balances ONLY through Shop (ReplicatedStorage.ShopService).
-- All coordinates are the mockup's CSS px ("design units"); one UIScale (Fit) sizes the whole panel per device.
-- Art comes from ShopConfig.Art (swap an icon there; nothing here needs to change).
-- Effects: ShopGui.ShopFX (idle + hover/press) and ShopGui.ShopRewardFX (purchase fly-to-counter).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local M = {}

function M.mount(gui, Shop)
local FX = require(script.Parent:WaitForChild("ShopFX"))
local RewardFX = require(script.Parent:WaitForChild("ShopRewardFX"))
local ShopHud = require(script.Parent:WaitForChild("ShopHud"))
local okSM, SoundManager = pcall(require, ReplicatedStorage:WaitForChild("SoundManager", 5))
local DP = require(ReplicatedStorage:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local ART = Shop.Art
local CFG = Shop.Config
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
local INK = rgb(21, 19, 31)       -- #15131f outlines
local NAVY = rgb(27, 31, 59)      -- #1B1F3B balance numbers
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local tween = FX.tween
local function sfx(n, v) if okSM then pcall(function() SoundManager:playSFX(n, v) end) end end
local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function lowGfx()
	local ok, q = pcall(function() return UserSettings().GameSettings.SavedQualityLevel.Value end)
	return ok and q ~= nil and q > 0 and q <= 3
end
local LITE = DP.IsPhone or lowGfx()
local fx = FX.new({ lite = LITE, reduced = reduced })
RewardFX.init({ lite = LITE, art = ART, font = FONT })

-- ===== tiny UI kit =====
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function frame(parent, props)
	props.BackgroundTransparency = props.BackgroundTransparency or (props.BackgroundColor3 and 0 or 1)
	props.BorderSizePixel = 0
	return new("Frame", props, parent)
end
local function corner(p, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
local function stroke(p, t, col, mode)
	return new("UIStroke", { Thickness = t, Color = col or INK, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border }, p)
end
local function seq(cols, stops)
	local kp = {}
	for i, c in ipairs(cols) do table.insert(kp, ColorSequenceKeypoint.new(stops[i], c)) end
	return ColorSequence.new(kp)
end
local function img(parent, asset, props)
	props.BackgroundTransparency = 1
	props.Image = asset or ""
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	return new("ImageLabel", props, parent)
end
local function textW(s, size) return TextService:GetTextSize(s, size, FONT, Vector2.new(4000, 400)).X end
-- white text, thick black outline + a hard drop shadow copy (the mockup's .o class). sw = CSS stroke width (the
-- visible outline is half of it), sh = CSS shadow drop. Returns a setter so both copies change together.
-- NB: no "coin/roll/cash/count/currency" in names (UIPolishVide would turn the label into an animated counter).
local function otext(parent, p)
	local z = p.z or 6
	local base = { BackgroundTransparency = 1, Font = FONT, Text = p.text or "", TextSize = p.size,
		Size = UDim2.fromOffset(p.w, p.h), Position = UDim2.fromOffset(p.x, p.y), AnchorPoint = p.anchor or Vector2.zero,
		TextXAlignment = p.alignX or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
		LineHeight = p.lineH or 1, Name = p.name or "Label", TextWrapped = false }
	local sh
	if (p.sh or 3) > 0 then
		sh = new("TextLabel", base, parent)
		sh.Name = base.Name .. "Drop"
		sh.TextColor3 = INK
		sh.Position = base.Position + UDim2.fromOffset(0, p.sh or 3)
		sh.ZIndex = z
		stroke(sh, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	end
	local l = new("TextLabel", base, parent)
	l.TextColor3 = p.color or WHITE
	l.ZIndex = z + 1
	stroke(l, (p.sw or 8) / 2, INK, Enum.ApplyStrokeMode.Contextual)
	local function set(txt, col)
		l.Text = txt
		if sh then sh.Text = txt end
		if col then l.TextColor3 = col end
	end
	return l, set, sh
end
-- white overlay that draws the card's top lip (3 px, .45) + top-45% gloss (.22 -> 0), clipped by its own corner
local function gloss(parent, h, r, z, lip)
	local f = frame(parent, { Name = "Gloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	corner(f, r)
	local a = math.clamp((lip or 3) / h, 0.005, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(a, 0.55), NumberSequenceKeypoint.new(a + 0.004, 0.78),
		NumberSequenceKeypoint.new(0.45, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
-- dark inner band along the bottom (inset 0 -5px 0 rgba(0,0,0,.12))
local function shade(parent, h, r, z, px, alpha)
	local f = frame(parent, { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	corner(f, r)
	local a = 1 - math.clamp((px or 5) / h, 0.005, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.004, 1), NumberSequenceKeypoint.new(a, 1 - (alpha or 0.12)),
		NumberSequenceKeypoint.new(1, 1 - (alpha or 0.12)) }) }, f)
	return f
end
local function hit(parent, name, z)
	return new("TextButton", { Name = name or "Hit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = z or 30, Selectable = true }, parent)
end
-- image with the mockup's hard drop shadow (drop-shadow(0 Npx 0 rgba(10,10,25,a)))
local function shadowedImg(parent, asset, x, y, w, h, z, drop, alpha, name)
	local wrap = frame(parent, { Name = name or "IconWrap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2),
		Size = UDim2.fromOffset(w, h), ZIndex = z })
	local s = img(wrap, asset, { Name = "Drop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, drop or 5),
		ImageColor3 = rgb(10, 10, 25), ImageTransparency = alpha or 0.72, ZIndex = z })
	local i = img(wrap, asset, { Name = "Art", Size = UDim2.fromScale(1, 1), ZIndex = z + 1 })
	return wrap, i, s
end
-- ImageRect flip for the mirrored section-header icon (needs the art's pixel size; nil = draw unmirrored)
local ART_PX = { luck2x = Vector2.new(438, 477), cash1 = Vector2.new(477, 355), roll1 = Vector2.new(441, 450), codes = Vector2.new(966, 704) }
local ART_DEFAULT = { luck2x = "rbxassetid://121521400614244", cash1 = "rbxassetid://137231125533467",
	roll1 = "rbxassetid://80161755444471", codes = "rbxassetid://115613909963626" }
local function mirror(imgLabel, artKey)
	local px = ART_PX[artKey]
	if px and ART[artKey] == ART_DEFAULT[artKey] then
		imgLabel.ImageRectOffset = Vector2.new(px.X, 0)
		imgLabel.ImageRectSize = Vector2.new(-px.X, px.Y)
	end
end

-- ===== layout constants (design units = the mockup's CSS px) =====
local W, H = 1004, 660            -- panel incl. its 5 px border (iPad / PC / console)
local PH = 370                    -- phone: same width, shorter panel (the list scrolls; text stays as big as the height allows)
local OV = { L = 36, R = 24, T = 76, B = 10 } -- basket / title / X / balance boxes hang outside the panel
local CONTENT_X, TOP_PAD = 22, 14
local GOLD = hex("FFE23A")

-- ===== root =====
local backdrop = new("TextButton", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40),
	BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Selectable = false, ZIndex = 1 }, gui)
local main = frame(gui, { Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), ZIndex = 2 })
local fitScale = new("UIScale", { Name = "Fit", Scale = 1 }, main)
local pop = frame(main, { Name = "Pop", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
local popScale = new("UIScale", { Name = "PopScale", Scale = 1 }, pop)

local drop = frame(pop, { Name = "PanelDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 7), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.45, ZIndex = 2 })
corner(drop, 34)
local panel = frame(pop, { Name = "Panel", Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
corner(panel, 29) stroke(panel, 5)
img(panel, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 3 })
local scroll = new("ScrollingFrame", { Name = "List", Size = UDim2.new(1, -9, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 9, ScrollBarImageColor3 = hex("C9CCD6"), ScrollBarImageTransparency = 0, CanvasSize = UDim2.new(),
	ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ZIndex = 4, Selectable = false }, panel)
fx.clip = scroll

-- screen-space overlay for tap ripples / bursts (no UIScale; IgnoreGuiInset gui = true screen px)
local overlay = frame(gui, { Name = "TapFX", Size = UDim2.fromScale(1, 1), ZIndex = 50 })

-- ===== header cluster: basket + "Shop!" + balance boxes + X (positions = mockup px from the panel's inner edge, +5) =====
local basketWrap, _, _ = shadowedImg(pop, ART.basket, -30 + 5, -70 + 5, 150, 150, 20, 4, 0.5, "Basket")
basketWrap.Rotation = -10
local basketScale = new("UIScale", { Scale = 1 }, basketWrap)
otext(pop, { name = "Title", text = "Shop!", x = 128 + 5, y = -58 + 5, w = 300, h = 90, size = 90, sw = 15, sh = 6, z = 21,
	alignX = Enum.TextXAlignment.Left })

-- balance boxes (white, navy numbers), right-aligned so their right edge sits at 916 + 5
local balRight = 916 + 5
local function balBox(minW, artKey, name)
	local holder = frame(pop, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(minW, 58), ZIndex = 22 })
	local boxScale = new("UIScale", { Scale = 1 }, holder)
	local d = frame(holder, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.55, ZIndex = 22 })
	corner(d, 14)
	local box = frame(holder, { Name = "Box", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 23 })
	corner(box, 10) stroke(box, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ WHITE, hex("F3F5FA") }, { 0, 1 }) }, box)
	shade(box, 50, 10, 24, 4, 0.08)
	local lbl = new("TextLabel", { Name = "BalNum", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = NAVY, Text = "0",
		TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -54 - 14, 1, 0), ZIndex = 26 }, box)
	local iw, art, _ = shadowedImg(box, ART[artKey], -14 - 64 / 2 + 32, -9 - 0 + 0, 64, 64, 27, 3, 0.45, "BalIcon")
	iw.Position = UDim2.fromOffset(-18 + 32, -13 + 32) -- icon box (-14,-9) from the padding edge, box inner origin is 4 px in
	local iconScale = new("UIScale", { Scale = 1 }, iw)
	return { holder = holder, box = box, label = lbl, icon = iw, art = art, iconScale = iconScale, boxScale = boxScale, minW = minW, w = minW }
end
local balA = balBox(176, "bal_cash", "BalanceA") -- cash
local balB = balBox(130, "bal_roll", "BalanceB") -- rolls
local function layoutBalances()
	balB.holder.Position = UDim2.fromOffset(balRight - balB.w / 2, -30 + 5 + 29)
	balA.holder.Position = UDim2.fromOffset(balRight - balB.w - 14 - balA.w / 2, -30 + 5 + 29)
end
local function setBal(b, value)
	local s = Shop.format(value)
	b.label.Text = s
	local w = math.max(b.minW, 58 + textW(s, 32) + 18 + 8)
	if w ~= b.w then
		b.w = w
		b.holder.Size = UDim2.fromOffset(w, 58)
		layoutBalances()
	end
end
layoutBalances()
-- glints on the two balance icons
fx:sparkles(balA.box, nil, { -16, -8, 44, 36 }, 1, 2.5, 22, 50, ART.fx_sparkle, 30)
fx:sparkles(balB.box, nil, { -16, -8, 44, 36 }, 1, 2.5, 22, 51, ART.fx_sparkle, 30)
fx:bob(balA.icon, nil, { ay = 0, ar = 4, pr = 2.8, ph2 = 0 })
fx:bob(balB.icon, nil, { ay = 0, ar = 4, pr = 2.8, ph2 = 2 })
fx:bob(basketWrap, nil, { ay = 2.5, py = 2.6, ar = 3, pr = 3.4, rot0 = -10 })

-- close X (image + drop) ; hover rotates 14 deg + grows, press shrinks then closes
local closeWrap, _, _ = shadowedImg(pop, ART.close_x, 934 + 5, -30 + 5, 86, 86, 28, 5, 0.5, "CloseX")
local closeScale = new("UIScale", { Scale = 1 }, closeWrap)
local closeBtn = hit(closeWrap, "Close", 31)

-- toast (codes + pass messages)
local toast = frame(pop, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = UDim2.fromOffset(460, 60),
	BackgroundColor3 = WHITE, Visible = false, ZIndex = 60 })
corner(toast, 18) stroke(toast, 4)
local toastT = new("TextLabel", { Name = "Msg", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY, Text = "",
	Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(12, 0), TextScaled = false, TextWrapped = true, ZIndex = 61 }, toast)
local toastScale = new("UIScale", { Scale = 1 }, toast)
local toastToken = 0
local function showToast(msg, col)
	toastToken += 1
	local my = toastToken
	toastT.Text = msg
	toastT.TextColor3 = col or NAVY
	toast.Visible = true
	toastScale.Scale = 0.6
	tween(toastScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function() if my == toastToken then toast.Visible = false end end)
end

-- ===== cards =====
local cascade = {}   -- {pop=Frame, popScale=UIScale, slot=Frame} in screen order
local productCards = {} -- productKey -> slot (origin of the reward burst)
local ownedHooks = {}
local isTouchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local cardIndex = 0

-- one card slot: holder (cascade) > hov (hover scale) > drop + gold ring + the card frame (clips, gradient, outline)
local function makeCard(x, y, w, h, colors, stops, rot, opts)
	opts = opts or {}
	cardIndex += 1
	local idx = cardIndex
	local slot = frame(scroll, { Name = opts.name or "Card", Position = UDim2.fromOffset(x, y + TOP_PAD), Size = UDim2.fromOffset(w, h), ZIndex = 5 })
	local popF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local inScale = new("UIScale", { Scale = 1 }, popF)
	local hov = frame(popF, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local hovScale = new("UIScale", { Scale = 1 }, hov)
	local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = 5 })
	corner(d, 22)
	local ring = frame(hov, { Name = "Ring", Size = UDim2.fromScale(1, 1), ZIndex = 6 })
	corner(ring, 22)
	local ringStroke = stroke(ring, 0, GOLD)
	ringStroke.Transparency = 1
	local card = frame(hov, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE,
		ClipsDescendants = true, ZIndex = 7 })
	corner(card, 18)
	local cardStroke = stroke(card, 4)
	new("UIGradient", { Rotation = rot, Color = seq(colors, stops) }, card)
	local ih = h - 8
	gloss(card, ih, 18, 1)
	shade(card, ih, 18, 20, 5, 0.12)
	local hovOverlay = frame(card, { Name = "Brighten", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 21 })
	corner(hovOverlay, 18)
	local shineF = frame(card, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 22 })
	corner(shineF, 18)
	local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.9), NumberSequenceKeypoint.new(0.50, 0.45),
		NumberSequenceKeypoint.new(0.60, 0.9), NumberSequenceKeypoint.new(1, 1) }) }, shineF)
	local g = fx:group(slot)
	local hero = opts.hero
	fx:shine(shineG, g, hero and 2.4 or 3.6, hero and 0.85 or 0.75, hero and 0.3 or ((0.6 + (idx - 1) * 0.29) % 3.6))
	local c = { slot = slot, pop = popF, inScale = inScale, hovScale = hovScale, ring = ringStroke, stroke = cardStroke,
		bright = hovOverlay, face = card, g = g, idx = idx }
	table.insert(cascade, c)
	return c
end

-- sunburst rays + soft glow + bobbing icon in a "slot" (cx, cy = rays centre)
local function art(c, cx, cy, raySize, rayAsset, rayAlpha, glowRect, icRect, artAsset, opts)
	opts = opts or {}
	local rays = img(c.face, rayAsset, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy),
		Size = UDim2.fromOffset(raySize, raySize), ImageTransparency = 1 - rayAlpha, ScaleType = Enum.ScaleType.Stretch,
		Rotation = (c.idx - 1) * 13, ZIndex = 2 })
	fx:spin(rays, c.g, opts.raySpeed or 9, (c.idx - 1) * 13)
	local gl = img(c.face, ART.fx_softglow, { Name = "Glow", Position = UDim2.fromOffset(glowRect[1], glowRect[2]),
		Size = UDim2.fromOffset(glowRect[3], glowRect[3]), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 0.1, ZIndex = 4 })
	fx:breathe(gl, c.g, c.idx)
	local wrap, artImg = shadowedImg(c.face, artAsset, icRect[1], icRect[2], icRect[3], icRect[4], 5, 5, 0.72)
	return wrap, artImg, rays
end

-- price row: robux glyph + number, centred on cx
local function priceRow(parent, cx, cy, iconSize, textSize, sw, value, z, glyph)
	local holder = frame(parent, { Name = "Price", Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), ZIndex = z })
	local ico = img(holder, glyph or ART.robux_dark, { Name = "Robux", Size = UDim2.fromOffset(iconSize, iconSize), ZIndex = z })
	local lbl, set, drop2 = otext(holder, { name = "PriceNum", text = "", x = 0, y = 0, w = 10, h = textSize + 12, size = textSize, sw = sw, sh = 3, z = z,
		alignX = Enum.TextXAlignment.Left })
	local function setText(s, iconOn)
		set(s)
		local tw = textW(s, textSize)
		local gap = 6
		local total = (iconOn and (iconSize + gap) or 0) + tw
		local x0 = cx - total / 2
		ico.Visible = iconOn
		ico.Position = UDim2.fromOffset(x0, cy - iconSize / 2)
		local tx = x0 + (iconOn and (iconSize + gap) or 0)
		lbl.Size = UDim2.fromOffset(tw + 4, textSize + 12)
		lbl.Position = UDim2.fromOffset(tx, cy - (textSize + 12) / 2)
		if drop2 then drop2.Size = lbl.Size drop2.Position = lbl.Position + UDim2.fromOffset(0, 3) end
	end
	setText(value, true)
	return setText, holder
end

-- hover / press wiring for a card (UIScales live on frames, never on the button: UIPolishVide owns button scales)
local function wireCard(c, btn, onClick)
	local over, down = false, false
	local function setHover(on)
		over = on
		local s = on and 1.04 or 1
		tween(c.hovScale, 0.16, { Scale = down and s * 0.95 or s })
		tween(c.ring, 0.16, { Thickness = on and 5 or 0, Transparency = on and 0 or 1 })
		tween(c.stroke, 0.16, { Color = on and hex("33304A") or INK })
		tween(c.bright, 0.16, { BackgroundTransparency = on and 0.9 or 1 })
		c.slot.ZIndex = on and 6 or 5
	end
	if not isTouchOnly then
		btn.MouseEnter:Connect(function() setHover(true) end)
		btn.MouseLeave:Connect(function() down = false setHover(false) end)
	end
	btn.SelectionGained:Connect(function() setHover(true) end)
	btn.SelectionLost:Connect(function() setHover(false) end)
	btn.MouseButton1Down:Connect(function()
		down = true
		tween(c.hovScale, 0.08, { Scale = (over and 1.04 or 1) * 0.95 })
	end)
	btn.MouseButton1Up:Connect(function()
		if down then down = false tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back) end
	end)
	btn.Activated:Connect(function(input)
		down = false
		tween(c.hovScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
		sfx("Click", 0.5)
		-- tap ripple + sparkle burst at the touch point (falls back to the card centre)
		local ap, as = c.slot.AbsolutePosition, c.slot.AbsoluteSize
		local p = ap + as / 2
		if input and input.Position and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			local q = Vector2.new(input.Position.X, input.Position.Y) + GuiService:GetGuiInset()
			if q.X >= ap.X - 20 and q.X <= ap.X + as.X + 20 and q.Y >= ap.Y - 20 and q.Y <= ap.Y + as.Y + 20 then p = q end
		end
		if not reduced() then
			local s = fitScale.Scale
			fx:ripple(overlay, ART.fx_ripple, p, s)
			fx:burst(overlay, ART.fx_sparkle, p, s)
		end
		if onClick then onClick() end
	end)
end

local function buyItem(item)
	local ok, why = Shop.buy(item)
	if not ok then
		if why == "owned" then showToast("You already own this!", rgb(31, 170, 80))
		elseif why == "unavailable" then showToast("Not available yet!", rgb(255, 59, 92))
		else showToast("Try again in a sec!", rgb(255, 59, 92)) end
	end
end

-- ===== sections (built from ShopConfig.Catalog, drawn the v4j way) =====
local HEADER = { boost = "Passes!", passes = "Passes!", cash = "Cash!", rolls = "Rolls!", codes = "Codes!" }
local HEADER_ART = { boost = "luck2x", passes = "luck2x", cash = "cash1", rolls = "roll1", codes = "codes" }
local PASS_TEXT = {
	Global2xLuck = { "Global 2x Luck!", "2x luck for EVERYONE\nin the World!" },
	Global2xLuck1h = { "Global 2x Luck!", "2x luck for EVERYONE in\nthe World for 1 hour!" },
	VIPPass = { "VIP!", "Exclusive perks\n+50% more cash!" },
	Luck2x = { "2x Luck!", "Double your\nblessing luck!" },
	AutoRoll = { "Auto Roll!", "Rolls for you\nautomatically!" },
	FastRollPass = { "Fast Roll!", "Roll way\nfaster!" },
}
-- per pass card: gradient (top, 55%, bottom), icon rect, glow rect {x, y, size} (mockup px inside the card)
local PASS_LOOK = {
	VIPPass = { { "FFD43B", "FFAE1F", "FF8A0A" }, { 24, 25, 169, 143 }, { 5, -7, 206 } },
	Luck2x = { { "A8F04A", "5FD23A", "2FB53A" }, { 32, 13, 152, 166 }, { 7, -5, 203 } },
	AutoRoll = { { "FF8A78", "F2423C", "C8172E" }, { 24, 13, 168, 166 }, { 6, -6, 204 } },
	FastRollPass = { { "D98CFF", "A95CF5", "8240E8" }, { 32, 13, 153, 166 }, { 7, -5, 203 } },
}
local PASS_FALLBACK = { { "8FD3FF", "4FAAF8", "3386D3" }, { 28, 13, 160, 160 }, { 6, -6, 204 } }
-- tiles: dark -> light in 4 steps (cash green, rolls blue), icon + glow rects per tier
local TILE_LOOK = {
	cash = {
		{ { "65D07B", "3FC45A", "37AC4F" }, { 24, 54, 185, 138 }, { 3, 10, 226 } },
		{ { "75DE88", "52D66A", "48BC5D" }, { 33, 54, 166, 138 }, { 15, 22, 203 } },
		{ { "86EA95", "68E57B", "5CCA6C" }, { 41, 54, 150, 138 }, { 24, 31, 183 } },
		{ { "99F5A6", "80F290", "71D57F" }, { 43, 54, 147, 138 }, { 26, 33, 179 } },
	},
	rolls = {
		{ { "61ADF3", "3A98F0", "3386D3" }, { 49, 54, 135, 138 }, { 32, 39, 168 } },
		{ { "72BBF9", "4FAAF8", "4696DA" }, { 39, 54, 155, 138 }, { 21, 28, 189 } },
		{ { "85C9FF", "67BBFF", "5BA5E0" }, { 45, 54, 142, 138 }, { 29, 36, 173 } },
		{ { "9BD5FF", "82CAFF", "72B2E0" }, { 41, 54, 150, 138 }, { 24, 31, 183 } },
	},
}
local function cols3(t) return { hex(t[1]), hex(t[2]), hex(t[3]) } end
local function grow(r, p) return { r[1] - p, r[2] - p, r[3] + 2 * p, r[4] + 2 * p } end

local y = 0
local headerIdx = 0
local lastHeader = nil
local heroTag, heroTagSet, heroPillSet
local heroTick = nil
local function header(key, title)
	if HEADER[key] and HEADER[key] == lastHeader then return end
	lastHeader = HEADER[key] or title
	headerIdx += 1
	local text = HEADER[key] or ((title or key) .. "!")
	local slot = frame(scroll, { Name = "Header", Position = UDim2.fromOffset(CONTENT_X, y + TOP_PAD), Size = UDim2.fromOffset(942, 62), ZIndex = 5 })
	local inF = frame(slot, { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	local inScale = new("UIScale", { Scale = 1 }, inF)
	local tw = textW(text, 32)
	local lbl = new("TextLabel", { Name = "HeaderText", BackgroundTransparency = 1, Font = FONT, TextSize = 32, TextColor3 = WHITE, Text = text,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(471, 31), Size = UDim2.fromOffset(tw + 8, 40), ZIndex = 6 }, inF)
	local gr = new("UIGradient", { Offset = Vector2.new(-1, 0), Color = seq({ hex("24233A"), hex("24233A"), hex("8F8CC4"), hex("24233A"), hex("24233A") },
		{ 0, 0.42, 0.5, 0.58, 1 }) }, lbl)
	local g = fx:group(slot)
	fx:shimmer(gr, g, (headerIdx - 1) * 0.5)
	local artKey = HEADER_ART[key] or "luck2x"
	for side = -1, 1, 2 do
		local ix = 471 + side * (tw / 2 + 12 + 20)
		local w = frame(inF, { Name = "HeaderIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ix, 31), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
		local im = img(w, ART[artKey], { Size = UDim2.fromScale(1, 1), ZIndex = 6 })
		if side == 1 then mirror(im, artKey) end
		local i = headerIdx * 2 + (side == 1 and 1 or 0)
		fx:bob(w, g, { ay = 2.5, py = 2.2, ar = 5, pr = 2.9, ph1 = i * 1.3, ph2 = i })
	end
	table.insert(cascade, { slot = slot, pop = inF, inScale = inScale })
	y += 62
end

local function heroCard(item)
	local c = makeCard(CONTENT_X, y, 956, 236, { hex("1B6FF0"), hex("2196F3"), hex("1FB8E0"), hex("1CCAA6"), hex("34D46A") },
		{ 0, 0.28, 0.52, 0.74, 1 }, 10, { hero = true, name = "Hero_" .. item.key })
	local face = c.face
	-- full-card sunburst (1900 px, centred on the earth) + falling clovers above it, behind the earth and text
	local wrap, _, rays = art(c, 135, 114, 1900, ART.rays_hero, 0.27, { 10, -11, 250 }, { 28, 12, 214, 204 }, ART[item.art] or ART.hero_earth, { raySpeed = 6 })
	local layer = frame(face, { Name = "CloverLayer", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 3 })
	fx:clovers(layer, c.g, ART.clover_fx)
	local earthScale = new("UIScale", { Scale = 1 }, wrap)
	fx:bob(wrap, c.g, { ay = 3, py = 3.0, ar = 7, pr = 5.0, scale = earthScale, as = 0.02, ps = 2.5 })
	local t = PASS_TEXT[item.key] or { item.title or "", item.desc or "" }
	otext(face, { name = "Title", text = t[1], x = 252, y = 46, w = 441, h = 63, size = 60, sw = 12, sh = 4, z = 10 })
	otext(face, { name = "Desc", text = t[2], x = 252, y = 119, w = 441, h = 63, size = 27, sw = 6, sh = 2, z = 10, lineH = 1.0 })
	-- lime price pill (pulses) + glow ring behind it
	local ringF = img(face, ART.fx_pillglow, { Name = "PillGlow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(816, 163),
		Size = UDim2.fromOffset(360, 162), ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 1, ZIndex = 11 })
	local ringScale = new("UIScale", { Scale = 1 }, ringF)
	local pillW = frame(face, { Name = "Pill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(816, 163), Size = UDim2.fromOffset(232, 74), ZIndex = 12 })
	local pillScale = new("UIScale", { Scale = 1 }, pillW)
	local pd = frame(pillW, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 12 })
	corner(pd, 20)
	local pill = frame(pillW, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 13 })
	corner(pill, 16) stroke(pill, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ hex("9CF04A"), hex("62D424"), hex("3FB514") }, { 0, 0.55, 1 }) }, pill)
	gloss(pill, 66, 16, 14, 4)
	shade(pill, 66, 16, 14, 5, 0.18)
	heroPillSet = priceRow(pill, 112, 33, 46, 46, 9, Shop.format(Shop.price(item)), 15, ART.robux_hero)
	fx:pillPulse(pillScale, ringF, ringScale, c.g)
	-- NEW! tag (wiggles)
	local tagW = frame(face, { Name = "Tag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(847 + 40, 14 + 18), Size = UDim2.fromOffset(100, 40), Rotation = 8, ZIndex = 16 })
	local tagScale = new("UIScale", { Scale = 1 }, tagW)
	local heroTagDrop
	heroTag, heroTagSet, heroTagDrop = otext(tagW, { name = "TagText", text = "NEW!", x = 0, y = 0, w = 100, h = 40, size = 30, sw = 8, sh = 3, z = 16, color = GOLD })
	fx:wiggle(tagW, tagScale, c.g)
	-- sparkles: across the card, around the pill, around the earth (kept off the title / subtitle letters)
	local avoid = { grow({ 252 + 20, 46, 401, 63 }, 6), grow({ 327, 119, 291, 63 }, 6), grow({ 776, 133, 128, 60 }, 2) }
	fx:sparkles(face, c.g, { 40, 20, 880, 190 }, 7, 2.2, 30, 1, ART.fx_sparkle, 23, avoid)
	fx:sparkles(face, c.g, { 690, 110, 250, 105 }, 3, 1.8, 24, 2, ART.fx_sparkle, 23, { avoid[3] })
	fx:sparkles(face, c.g, { 60, 20, 240, 200 }, 3, 2.0, 28, 3, ART.fx_sparkle, 23)
	local b = hit(c.slot, "Buy", 30)
	wireCard(c, b, function() buyItem(item) end)
	if item.kind == "product" then productCards[item.key] = c.slot end
	-- tag: "NEW!" while off; "ACTIVE! 42:10" (or 1:05:09) while the world-wide timer runs, ticking every second.
	-- It grows leftwards from its right edge (x 937 of the 956 card) so the countdown never clips.
	local TAG_RIGHT = 937
	local tagText = nil
	local function setTag(s, col)
		if s == tagText then return end
		tagText = s
		heroTagSet(s, col)
		local w = math.max(100, math.ceil(textW(s, 30)) + 18)
		tagW.Size = UDim2.fromOffset(w, 40)
		tagW.Position = UDim2.fromOffset(TAG_RIGHT - w / 2, 14 + 18)
		heroTag.Size = UDim2.fromOffset(w, 40)
		if heroTagDrop then heroTagDrop.Size = UDim2.fromOffset(w, 40) end
	end
	local function refresh()
		-- Global 2x Luck is a repeatable product: never "Owned!", always the lime price pill
		local owned = item.kind == "pass" and Shop.showOwned(item.key)
		if owned then heroPillSet("Owned!", false) else heroPillSet(Shop.format(Shop.price(item)), true) end
		local on, _, left = Shop.globalLuck()
		if on and left and left > 0 then setTag("ACTIVE! " .. Shop.formatTime(left), hex("B6FF6A"))
		elseif on then setTag("ACTIVE!", hex("B6FF6A"))
		else setTag("NEW!", GOLD) end
	end
	heroTick = refresh
	table.insert(ownedHooks, refresh)
	refresh()
	y += 236 + 16
end

local function passCard(item, x, i)
	local look = PASS_LOOK[item.key] or PASS_FALLBACK
	local c = makeCard(x, y, 463, 200, cols3(look[1]), { 0, 0.55, 1 }, 90, { name = "Pass_" .. item.key })
	local face = c.face
	local wrap = art(c, 108, 96, 820, ART.rays_card, 0.26, look[3], look[2], ART[item.art] or "")
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	local t = PASS_TEXT[item.key] or { (item.title or item.key) .. "!", item.desc or "" }
	otext(face, { name = "Title", text = t[1], x = 194, y = 10, w = 247, h = 44, size = 42, sw = 10, sh = 3, z = 10 })
	otext(face, { name = "Desc", text = t[2], x = 194, y = 63, w = 247, h = 51, size = 22, sw = 5, sh = 2, z = 10, lineH = 1.0 })
	local setPrice = priceRow(face, 317.5, 154, 44, 46, 10, Shop.format(Shop.price(item)), 10)
	local avoid = { { 194, 8, 247, 112 }, { 250, 128, 136, 52 } }
	if item.key == "VIPPass" then
		fx:sparkles(face, c.g, { 40, 20, 150, 130 }, 3, 1.9, 26, 4, ART.fx_sparkle, 23, avoid)
		fx:sparkles(face, c.g, { 230, 140, 200, 50 }, 2, 2.3, 22, 5, ART.fx_sparkle, 23, avoid)
	else
		fx:sparkles(face, c.g, { 250, 145, 160, 40 }, 1, 2.8, 20, 10 + i, ART.fx_sparkle, 23, avoid)
	end
	local b = hit(c.slot, "Buy", 30)
	wireCard(c, b, function() buyItem(item) end)
	local function refresh()
		if Shop.showOwned(item.key) then setPrice("Owned!", false) else setPrice(Shop.format(Shop.price(item)), true) end
	end
	table.insert(ownedHooks, refresh)
	refresh()
end

local function tileCard(item, x, tier, kind)
	local looks = TILE_LOOK[kind] or TILE_LOOK.cash
	local look = looks[math.clamp(tier, 1, #looks)]
	local c = makeCard(x, y, 224, 256, cols3(look[1]), { 0, 0.55, 1 }, 90, { name = "Tile_" .. item.key })
	local face = c.face
	local wrap = art(c, 116, 123, 820, ART.rays_card, 0.26, look[3], look[2], ART[item.art] or "")
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	local amount, typ = Shop.amount(item)
	local word = typ == "rolls" and "Rolls!" or "Cash!"
	otext(face, { name = "Title", text = "+" .. Shop.format(amount) .. " " .. word, x = 8, y = 14, w = 200, h = 29, size = 28, sw = 7, sh = 3, z = 10 })
	priceRow(face, 108, 224, 38, 40, 8, Shop.format(Shop.price(item)), 10)
	fx:sparkles(face, c.g, { 55, 60, 120, 70 }, 1, 2.6, 24, 20 + c.idx, ART.fx_sparkle, 23)
	local b = hit(c.slot, "Buy", 30)
	productCards[item.key] = c.slot
	wireCard(c, b, function() buyItem(item) end)
end

-- reward animation (defined below; the codes card calls it after a successful redeem)
local playReward

local function codesCard()
	local c = makeCard(CONTENT_X, y, 956, 150, cols3({ "A8A0FF", "7F6BFF", "6248F0" }), { 0, 0.55, 1 }, 90, { name = "Codes" })
	local face = c.face
	local wrap = art(c, 106, 71, 820, ART.rays_card, 0.26, { 10, -25, 193 }, { 26, 13, 160, 117 }, ART.codes)
	fx:bob(wrap, c.g, { ay = 3, py = 2.4, ar = 4, pr = 3.2, ph1 = FX.fr(c.idx + 1) * 6.28, ph2 = FX.fr(c.idx + 9) * 6.28 })
	otext(face, { name = "Title", text = "Got a code?", x = 200, y = 22, w = 230, h = 40, size = 38, sw = 9, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
	otext(face, { name = "Desc", text = "Enter it for\nfree rewards!", x = 200, y = 68, w = 200, h = 51, size = 22, sw = 5, sh = 2, z = 10,
		alignX = Enum.TextXAlignment.Left, lineH = 1.0 })
	fx:sparkles(face, c.g, { 40, 15, 140, 100 }, 2, 2.4, 22, 40, ART.fx_sparkle, 23)
	-- input box
	local boxF = frame(face, { Name = "CodeBox", Position = UDim2.fromOffset(434, 46), Size = UDim2.fromOffset(292, 58), BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(boxF, 14) stroke(boxF, 4)
	frame(boxF, { Name = "Inset", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.92, ZIndex = 13 })
	local input = new("TextBox", { Name = "CodeInput", BackgroundTransparency = 1, Font = FONT, TextSize = 26, TextColor3 = NAVY,
		PlaceholderText = "Enter code...", PlaceholderColor3 = hex("A7A9B8"), Text = "", ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -24, 1, 0), ZIndex = 14, Selectable = true }, boxF)
	-- Redeem! pill
	local pw = frame(face, { Name = "Redeem", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(748 + 88, 42 + 33), Size = UDim2.fromOffset(176, 66), ZIndex = 12 })
	local pwScale = new("UIScale", { Scale = 1 }, pw)
	local pd = frame(pw, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 12 })
	corner(pd, 20)
	local pf = frame(pw, { Name = "Face", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), BackgroundColor3 = WHITE, ZIndex = 13 })
	corner(pf, 16) stroke(pf, 4)
	new("UIGradient", { Rotation = 90, Color = seq({ hex("9CF04A"), hex("62D424"), hex("3FB514") }, { 0, 0.55, 1 }) }, pf)
	gloss(pf, 58, 16, 14, 4)
	shade(pf, 58, 16, 14, 5, 0.18)
	otext(pf, { name = "Label", text = "Redeem!", x = 0, y = 0, w = 168, h = 58, size = 34, sw = 8, sh = 3, z = 15 })
	local rb = hit(pw, "RedeemBtn", 31)
	local busy = false
	local over = false
	if not isTouchOnly then
		rb.MouseEnter:Connect(function() over = true tween(pwScale, 0.16, { Scale = 1.04 }) end)
		rb.MouseLeave:Connect(function() over = false tween(pwScale, 0.16, { Scale = 1 }) end)
	end
	rb.SelectionGained:Connect(function() over = true tween(pwScale, 0.16, { Scale = 1.04 }) end)
	rb.SelectionLost:Connect(function() over = false tween(pwScale, 0.16, { Scale = 1 }) end)
	rb.MouseButton1Down:Connect(function() tween(pwScale, 0.08, { Scale = (over and 1.04 or 1) * 0.92 }) end)
	local function redeem()
		if busy then return end
		busy = true
		local ok, msg = Shop.redeem(input.Text)
		busy = false
		showToast(msg ~= "" and msg or (ok and "Redeemed!" or "Try again!"), ok and rgb(31, 170, 80) or rgb(255, 59, 92))
		if ok then
			input.Text = ""
			local origin = pw
			local cashN = tonumber((msg:match("%+(%d+) Cash") or ""))
			local rollN = tonumber((msg:match("%+(%d+) Rolls") or ""))
			if cashN and cashN > 0 and playReward then playReward("cash", cashN, nil, origin) end
			if rollN and rollN > 0 and playReward then task.delay(cashN and 0.35 or 0, function() playReward("rolls", rollN, nil, origin) end) end
		end
	end
	rb.Activated:Connect(function()
		tween(pwScale, 0.14, { Scale = over and 1.04 or 1 }, Enum.EasingStyle.Back)
		sfx("Click", 0.5)
		if not reduced() then
			local p = pw.AbsolutePosition + pw.AbsoluteSize / 2
			fx:ripple(overlay, ART.fx_ripple, p, fitScale.Scale)
			fx:burst(overlay, ART.fx_sparkle, p, fitScale.Scale)
		end
		task.spawn(redeem)
	end)
	input.FocusLost:Connect(function(enter) if enter then task.spawn(redeem) end end)
	y += 150 + 30
end

local sectionTop, sectionEnd = {}, {} -- v39: canvas y of each section (header top / last row bottom), for OpenSection
for _, sec in ipairs(Shop.Catalog or {}) do
	sectionTop[sec.key] = y
	if sec.layout == "hero" then
		header(sec.key, sec.title)
		for _, item in ipairs(sec.items) do heroCard(item) end
	elseif sec.layout == "pair" then
		header(sec.key, sec.title)
		local col = 0
		for i, item in ipairs(sec.items) do
			passCard(item, CONTENT_X + col * 479, i)
			col += 1
			if col == 2 then col = 0 y += 200 + 16 end
		end
		if col ~= 0 then y += 200 + 16 end
	elseif sec.layout == "tiles" then
		header(sec.key, sec.title)
		local kind = sec.key == "rolls" and "rolls" or "cash"
		local col = 0
		for i, item in ipairs(sec.items) do
			tileCard(item, CONTENT_X + math.floor(col * 239.67 + 0.5), i, kind)
			col += 1
			if col == 4 then col = 0 y += 256 + 16 end
		end
		if col ~= 0 then y += 256 + 16 end
	elseif sec.layout == "codes" then
		header(sec.key, sec.title)
		codesCard()
	end
	sectionEnd[sec.key] = y
end
scroll.CanvasSize = UDim2.fromOffset(0, y + TOP_PAD)

-- ===== device fit (v15: ONE layout on open + on a viewport change, centred below Roblox's top bar) =====
-- Nguyen, Oct 10 12:29 AM (v14 on his iPad): "it's way too downwards rn ... remove all the gui except the shop one when
-- the shop is open ... it's vibrating which I don't like because of the round starting thing". v14 re-measured the
-- ROUND STARTING banner every frame and glided towards it, so the banner's own animation shook the shop. v15: every
-- other game GUI (RoundUI included) is switched off while the shop is open (ReplicatedStorage.PanelHud), and the panel
-- (with the basket / Shop! / balance boxes / X overhang) is centred ONCE in the screen below Roblox's top bar, with
-- equal 16 pt margins top and bottom. It is laid out again only when the viewport / device profile changes; nothing
-- moves or rescales it per frame.
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end) -- = IgnoreGuiInset (ShopController); explicit for new engines
local pg = player:WaitForChild("PlayerGui")
local GAP = 16     -- pt clear of the top bar and the screen edges (tablet + PC); phones use DP.Margin / 6
local function topbarBottom()
	local y = DP.TopInset or 0
	pcall(function() local tl = GuiService:GetGuiInset() if tl then y = math.max(y, tl.Y) end end)
	pcall(function() local r = GuiService.TopbarInset if r and r.Height > 0 then y = math.max(y, r.Max.Y) end end)
	return y
end
local lastArea = { top = 0, bottom = 0, left = 0, right = 0, topbar = 0 }
local function computeFit()
	local phone = DP.IsPhone
	local h = phone and PH or H
	local vp = DP.Viewport
	local s = DP.Safe
	local m = phone and math.max(6, DP.Margin or 6) or (DP.IsConsole and (DP.Margin or 54) or GAP)
	local EH = h + OV.T + OV.B
	local WX = W + 2 * math.max(OV.L, OV.R) -- the panel is centred on its own middle; the wider overhang sets the room
	local left = s.Left + m
	local right = vp.X - s.Right - m
	local tb = math.max(s.Top, topbarBottom())
	local top = tb + m
	local bottom = vp.Y - s.Bottom - m
	local cap = DP.IsConsole and 1.15 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
	local f = math.max(0.3, math.min(cap, (right - left) / WX, (bottom - top) / EH))
	local cx = (left + right) / 2
	local cy = (top + bottom) / 2
	lastArea = { top = top, bottom = bottom, left = left, right = right, topbar = tb }
	-- centre of the extended box (panel + overhangs) vertically; the panel's own centre horizontally
	return f, cx, cy - EH * f / 2 + (OV.T + h / 2) * f, h
end
local DIM_MAIN = 0.58
local dimMain = frame(backdrop, { Name = "DimMain", Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(15, 20, 40), BackgroundTransparency = 1, ZIndex = 1 })
dimMain.Active = false
local function dim(on, t)
	local a = on and DIM_MAIN or 1
	if t and t > 0 then tween(dimMain, t, { BackgroundTransparency = a }) else dimMain.BackgroundTransparency = a end
end
local fitNow = { f = 1, x = 0, y = 0, h = H }
local function fit()
	local f, x, y, h = computeFit()
	fitNow.f, fitNow.x, fitNow.y, fitNow.h = f, x, y, h
	if main.Size.Y.Offset ~= h then main.Size = UDim2.fromOffset(W, h) end
	if fitScale.Scale ~= f then fitScale.Scale = f end
	local p = UDim2.fromOffset(x, y)
	if main.Position ~= p then main.Position = p end
end
M._area = function() return lastArea end -- (harness)
M._computeFit = computeFit -- (harness)
DP.onChange(function() fit() end)
pcall(function()
	local cam = workspace.CurrentCamera
	if cam then cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if gui.Enabled then task.defer(fit) end end) end
end)
fit()

-- polish (v15): a soft white fade at the bottom of the list says "more below"; it hides at the end of the list
local moreFade = frame(panel, { Name = "MoreFade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, -9, 0, 46), BackgroundColor3 = WHITE, ZIndex = 40 })
moreFade.Active = false
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.55, 0.45), NumberSequenceKeypoint.new(1, 0.1) }) }, moreFade)
local function updateMoreFade()
	local okA, maxY = pcall(function() return scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y end)
	if not okA then return end
	local want = maxY > 4 and scroll.CanvasPosition.Y < maxY - 4
	if moreFade.Visible ~= want then moreFade.Visible = want end
end
scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(updateMoreFade)
scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(updateMoreFade)

-- ===== balances (+ hold while a reward animation counts them up) =====
local hold = { cash = 0, rolls = 0 }
local bal = { cash = { cur = Shop.cash(), prev = Shop.cash(), at = 0 }, rolls = { cur = Shop.rolls(), prev = Shop.rolls(), at = 0 } }
local function updateBalance()
	if hold.cash == 0 then setBal(balA, Shop.cash()) end
	if hold.rolls == 0 then setBal(balB, Shop.rolls()) end
end
Shop.BalanceChanged:Connect(function(cash, rolls)
	for k, v in pairs({ cash = cash, rolls = rolls }) do
		local b = bal[k]
		if v ~= b.cur then b.prev = b.cur b.cur = v b.at = os.clock() end
	end
	updateBalance()
end)
updateBalance()

-- ===== purchase reward: icons burst from the card, stream into the balance box, number counts up =====
local hud = nil
local function hudCashIcon()
	hud = hud or DP.gui(pg, "HUD")
	local cc = hud and hud.Enabled and hud:FindFirstChild("CurrencyContainer")
	local bar = cc and cc.Visible and cc:FindFirstChild("CashBar")
	return bar and bar:FindFirstChild("CashIcon")
end
playReward = function(kind, amount, productKey, originObj)
	if not amount or amount <= 0 then return end
	if kind == "globalluck" then
		-- Global 2x Luck bought: no counter to fly to -> clovers burst out of the hero card + "+1 HOUR!"
		for _, r in ipairs(ownedHooks) do r() end
		local src = originObj or (productKey and productCards[productKey])
		local vp = DP.Viewport
		local origin, osize = vp / 2, Vector2.new(420, 160)
		if src and gui.Enabled and src.AbsoluteSize.X > 0 then
			origin = src.AbsolutePosition + src.AbsoluteSize / 2
			osize = src.AbsoluteSize
		end
		local hours = math.max(1, math.floor(amount / 3600 + 0.5))
		RewardFX.celebrate({ origin = origin, originSize = osize, ui = gui.Enabled and fitScale.Scale or (DP.HudScale or 1),
			text = hours == 1 and "+1 HOUR!" or ("+" .. hours .. " HOURS!"), sfx = function(n) sfx(n, 0.5) end })
		return
	end
	kind = kind == "rolls" and "rolls" or "cash"
	local vp = DP.Viewport
	local origin, osize
	local src = originObj or (productKey and productCards[productKey])
	if src and gui.Enabled then
		origin = src.AbsolutePosition + src.AbsoluteSize / 2
		osize = src.AbsoluteSize
	else
		origin = vp / 2
		osize = Vector2.new(200, 200)
	end
	local spec = { kind = kind, amount = amount, amountText = Shop.format(amount), origin = origin, originSize = osize,
		sfx = function(n) sfx(n, 0.5) end }
	if gui.Enabled then
		local b = kind == "cash" and balA or balB
		local st = bal[kind]
		local from, to
		if st.cur - st.prev == amount and os.clock() - st.at < 3 then from, to = st.prev, st.cur
		else from, to = st.cur, st.cur + amount end
		hold[kind] += 1
		setBal(b, from)
		spec.from, spec.to = from, to
		spec.ui = fitScale.Scale
		spec.target = { icon = b.icon, iconScale = b.iconScale, box = b.holder, boxScale = b.boxScale,
			setValue = function(v) setBal(b, v) end,
			onDone = function() hold[kind] = math.max(0, hold[kind] - 1) updateBalance() end }
	else
		spec.ui = DP.HudScale or 1
		local ic = kind == "cash" and hudCashIcon() or nil
		spec.target = { icon = ic }
		spec.fallbackTarget = Vector2.new(vp.X - 120, 90)
	end
	RewardFX.play(spec)
end
if Shop.RewardGranted then
	Shop.RewardGranted:Connect(function(kind, amount, key) playReward(kind, amount, key, nil) end)
end

-- ===== open / close =====
local closing = false
local cascadeToken = 0
-- v13: the lobby HUD steps aside while the shop is open (ShopGui.ShopHud, lists in ShopConfig)
-- v15: ReplicatedStorage.PanelHud (every other game GUI off while the shop is open; RoundUI included). Rollback to the
-- v13/v14 hider (lobby HUD only, RoundUI kept): ShopConfig.UsePanelHud = false.
local hudHider
if CFG.UsePanelHud ~= false and ReplicatedStorage:FindFirstChild("PanelHud") then
	hudHider = require(ReplicatedStorage.PanelHud).new(gui, { reduced = reduced })
else
	hudHider = ShopHud.new({ hide = CFG.HideHudWhenOpen or {}, keep = CFG.KeepHudWhenOpen or {}, reduced = reduced })
end
M._hud = hudHider -- (harness)
local function hide()
	if closing or not gui.Enabled then return end
	closing = true
	sfx("Click", 0.4)
	cascadeToken += 1
	hudHider:show() -- the HUD slides back in while the panel pops out
	if reduced() then gui.Enabled = false closing = false return end
	tween(popScale, 0.12, { Scale = 0.85 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	dim(false, 0.12)
	task.delay(0.13, function() gui.Enabled = false closing = false end)
end
-- v39: scroll the list to a canvas y given in design units. Works whichever units CanvasPosition uses under the Fit/Pop UIScales:
-- the clamped maximum (read back after asking for a huge value) over the design maximum is the unit ratio.
local function scrollToDesign(yDesign, winH)
	local maxD = math.max(0, scroll.CanvasSize.Y.Offset - winH)
	if maxD <= 0 then scroll.CanvasPosition = Vector2.zero return scroll.CanvasPosition end
	yDesign = math.clamp(yDesign, 0, maxD)
	scroll.CanvasPosition = Vector2.new(0, 1e7)
	local M = scroll.CanvasPosition.Y
	local r
	if M > 0 and M < 1e6 then
		r = M / maxD
	else
		local ok, a = pcall(function() return scroll.AbsoluteCanvasSize.Y end)
		r = (ok and a and a > 0) and (a / math.max(1, scroll.CanvasSize.Y.Offset)) or 1
	end
	scroll.CanvasPosition = Vector2.new(0, math.floor(yDesign * r + 0.5))
	return scroll.CanvasPosition
end
local function onOpen()
	updateBalance()
	for _, r in ipairs(ownedHooks) do r() end
	fit()
	scroll.CanvasPosition = Vector2.zero
	-- v39: OpenSection ("rolls" from Roll's Buy Rolls, "cash" from the HUD's cash +) opens on the Cash & Rolls section instead of
	-- the Global 2x Luck hero at the top. Read once, then cleared, so the normal Shop button still opens at the top.
	local want = gui:GetAttribute("OpenSection")
	if want ~= nil then gui:SetAttribute("OpenSection", nil) end
	if want == "rolls" or want == "cash" then
		local top = sectionTop.cash or sectionTop.rolls
		if top then
			local winH = math.max(1, main.Size.Y.Offset - 10) -- the list's window in canvas (design) units
			local target = top
			-- Buy Rolls: if Cash + Rolls don't both fit, slide down just enough to show the whole Rolls row (Cash stays partly in view)
			local rollsBottom = sectionEnd.rolls and (sectionEnd.rolls + TOP_PAD - 16 + 2) -- the Rolls row's bottom edge (+2 px)
			if want == "rolls" and rollsBottom and rollsBottom - target > winH then
				target = math.min(sectionTop.rolls or target, rollsBottom - winH)
			end
			local placed = scrollToDesign(target, winH)
			-- the panel pops in from 0.6 scale: re-apply once it has settled (no-op if nothing drifted; skipped if they already scrolled)
			task.delay(0.5, function()
				if gui.Enabled and placed and scroll.CanvasPosition == placed then scrollToDesign(target, winH) end
			end)
		end
	end
	task.defer(updateMoreFade)
	cascadeToken += 1
	local my = cascadeToken
	if reduced() then
		popScale.Scale = 1
		dim(true)
		for _, c in ipairs(cascade) do c.pop.Visible = true c.inScale.Scale = 1 c.pop.Position = UDim2.fromScale(0.5, 0.5) end
		fx:Stop()
		return
	end
	popScale.Scale = 0.8
	dim(false)
	tween(popScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	dim(true, 0.12)
	basketScale.Scale = 0.5
	tween(basketScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.08)
	-- cascade: on-screen headers + cards pop in 40 ms apart (the rest are simply there)
	task.defer(function()
		local top = scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y / math.max(popScale.Scale, 0.1) + 40
		local above = scroll.AbsolutePosition.Y - 40 -- v39: the list can open scrolled (OpenSection); cards above the window don't cascade
		local n = 0
		for _, c in ipairs(cascade) do
			local onScreen = c.slot.AbsolutePosition.Y < top and c.slot.AbsolutePosition.Y + c.slot.AbsoluteSize.Y > above
			if onScreen and n < 14 then
				local d = 0.06 + n * 0.025
				n += 1
				c.pop.Visible = false
				c.inScale.Scale = 0.85
				c.pop.Position = UDim2.new(0.5, 0, 0.5, 26)
				task.delay(d, function()
					if my ~= cascadeToken then c.pop.Visible = true return end
					c.pop.Visible = true
					tween(c.inScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
					tween(c.pop, 0.15, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
				end)
			else
				c.pop.Visible = true
				c.inScale.Scale = 1
				c.pop.Position = UDim2.fromScale(0.5, 0.5)
			end
		end
	end)
	fx:Start()
end
backdrop.MouseButton1Click:Connect(hide)
-- close X: hover rotate + grow, press shrink, then close
local function xHover(on)
	tween(closeWrap, on and 0.12 or 0.1, { Rotation = on and 14 or 0 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
	tween(closeScale, on and 0.12 or 0.1, { Scale = on and 1.08 or 1 }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad)
end
if not isTouchOnly then
	closeBtn.MouseEnter:Connect(function() xHover(true) end)
	closeBtn.MouseLeave:Connect(function() xHover(false) end)
end
closeBtn.SelectionGained:Connect(function() xHover(true) end)
closeBtn.SelectionLost:Connect(function() xHover(false) end)
closeBtn.MouseButton1Down:Connect(function() tween(closeScale, 0.08, { Scale = 0.9 }) end)
closeBtn.Activated:Connect(function() xHover(false) hide() end)
gui:SetAttribute("DP_CloseHook", true) -- console B (DeviceLayout) fires DP_Close -> same animated close as the X
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)
-- lobby only (ShopConfig.LobbyOnly): RoundSystem sets the player attribute InRound while they are in a round
local function blockedByRound() return CFG.LobbyOnly == true and Shop.inRound() end
local tickToken = 0
local function startTicker()
	tickToken += 1
	local my = tickToken
	task.spawn(function()
		while my == tickToken and gui.Enabled do
			if heroTick then heroTick() end
			task.wait(1 - (Shop.serverNow() % 1) + 0.02) -- tick on the second
		end
	end)
end
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		if blockedByRound() then
			gui.Enabled = false
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", { Title = "Shop", Text = "The shop opens in the lobby!", Duration = 3 })
			end)
			return
		end
		hudHider:hide()
		onOpen()
		startTicker()
	else
		tickToken += 1
		hudHider:show()
		closing = false
		fx:Stop() cascadeToken += 1
	end
end)
-- a round pulls the player in -> close (and the HUD comes back the way LobbyHUDVisibility wants it)
player:GetAttributeChangedSignal("InRound"):Connect(function()
	if gui.Enabled and blockedByRound() then hide() end
end)
-- death / reset -> close, so the HUD is restored with the respawn
local function bindChar(char)
	local hum = char and char:WaitForChild("Humanoid", 10)
	if hum then hum.Died:Connect(function() if gui.Enabled then hide() end end) end
end
if player.Character then task.spawn(bindChar, player.Character) end
player.CharacterAdded:Connect(function(char)
	if gui.Enabled then gui.Enabled = false end
	task.spawn(bindChar, char)
end)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function()
	if gui.Enabled then if reduced() then fx:Stop() else fx:Start() end end
end)
Shop.OwnershipChanged:Connect(function() for _, r in ipairs(ownedHooks) do r() end end)
Shop.GlobalLuckChanged:Connect(function() for _, r in ipairs(ownedHooks) do r() end end)
Shop.CashPurchaseResult:Connect(function(status, id, nm)
	if status == "PurchaseSuccess" then showToast("Purchased " .. tostring(nm or id) .. "!", rgb(31, 170, 80))
	elseif status == "InsufficientFunds" then showToast("Not enough cash!", rgb(255, 59, 92)) end
end)
Shop.PurchaseFinished:Connect(function(kind, _, bought)
	if bought and kind == "pass" then showToast("Thanks! Pass unlocked!", rgb(31, 170, 80)) end
	-- products: the reward fly-to-counter (RewardGranted) is the thank-you
end)
if gui.Enabled then
	if blockedByRound() then gui.Enabled = false else hudHider:hide() onOpen() startTicker() end
end
end

return M
