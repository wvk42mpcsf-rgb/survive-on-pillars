-- ShopView_v2 DRAFT (Tab, Oct 2026): the 'mockup v2' Pet Sim style look as a view module. NOT in the place file
-- (Nguyen rejected the v2 art on Oct 9 8:45 PM). Kept because the scaffolding is reusable for the next look:
-- section/tab scroll, device fit beside the lobby buttons, phone layout, open/close + stagger + loops, owned state.
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService')
local M = {}
function M.mount(gui, Shop)
local okSM, SoundManager = pcall(require, ReplicatedStorage:WaitForChild('SoundManager', 5))
local DP = require(ReplicatedStorage:WaitForChild('DeviceProfile'))
local player = Players.LocalPlayer
local ART = Shop.Art
local GP, DEV = Shop.Config.GamePasses, Shop.Config.Products
local rgb = Color3.fromRGB
local NAVY = rgb(28, 33, 71)
local WHITE = Color3.new(1, 1, 1)
local FONT = Enum.Font.FredokaOne
local function sfx(n, v) if okSM then pcall(function() SoundManager:playSFX(n, v) end) end end
local function reduced() return player:GetAttribute('ReducedMotion') == true end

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
	return new('Frame', props, parent)
end
local function corner(p, r) return new('UICorner', {CornerRadius = r and UDim.new(0, r) or UDim.new(1, 0)}, p) end
local function stroke(p, t, col, mode)
	return new('UIStroke', {Thickness = t, Color = col or NAVY, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border}, p)
end
local function grad(p, c0, c1, rot)
	return new('UIGradient', {Color = ColorSequence.new(c0, c1), Rotation = rot or 90}, p)
end
local function img(parent, asset, props)
	props.BackgroundTransparency = 1
	props.Image = asset or ''
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	return new('ImageLabel', props, parent)
end
-- text with a navy outline (and optional drop shadow copy). NB: names avoid coin/roll/cash/count so UIPolishVide's
-- counter animator leaves them alone.
local function text(parent, props, strokeT, shadow)
	local base = {BackgroundTransparency = 1, Font = FONT, TextColor3 = props.TextColor3 or NAVY, TextScaled = false,
		TextSize = props.TextSize or 20, Text = props.Text or '', Size = props.Size or UDim2.fromScale(1, 1),
		Position = props.Position or UDim2.new(), AnchorPoint = props.AnchorPoint or Vector2.zero,
		TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center, TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center,
		TextWrapped = props.TextWrapped or false, RichText = props.RichText or false, ZIndex = props.ZIndex or 10,
		Rotation = props.Rotation or 0, Name = props.Name or 'T', AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.None}
	if shadow then
		local s = new('TextLabel', base, parent)
		s.Name = 'Shadow' s.TextColor3 = NAVY s.Position = base.Position + UDim2.fromOffset(0, shadow) s.ZIndex = base.ZIndex - 1
		if s.RichText then s.Text = (props.Text or ''):gsub('<font[^>]*>', ''):gsub('</font>', '') end
		if strokeT then stroke(s, strokeT, NAVY, Enum.ApplyStrokeMode.Contextual) end
	end
	local l = new('TextLabel', base, parent)
	if strokeT then stroke(l, strokeT, NAVY, Enum.ApplyStrokeMode.Contextual) end
	return l
end
local function hit(parent, z, name)
	return new('TextButton', {Name = name or 'Hit', BackgroundTransparency = 1, Text = '', AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = z or 40, Selectable = true}, parent)
end
local function tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end
-- hover / press bounce on a visual frame (UIScale lives on the FRAME, never on the button: UIPolishVide owns button UIScales)
local function bounce(visual, btn, onClick)
	local sc = visual:FindFirstChild('Bounce') or new('UIScale', {Name = 'Bounce', Scale = 1}, visual)
	local over = false
	local function to(s, t, style) tween(sc, t or 0.14, {Scale = s}, style or Enum.EasingStyle.Quad) end
	btn.MouseEnter:Connect(function() over = true to(1.035) end)
	btn.MouseLeave:Connect(function() over = false to(1) end)
	btn.SelectionGained:Connect(function() over = true to(1.035) end)
	btn.SelectionLost:Connect(function() over = false to(1) end)
	btn.MouseButton1Down:Connect(function() to(0.93, 0.08) end)
	btn.MouseButton1Up:Connect(function() to(over and 1.035 or 1, 0.35, Enum.EasingStyle.Back) end)
	btn.Activated:Connect(function()
		if reduced() then sc.Scale = 1 else
			sc.Scale = 0.93 to(over and 1.035 or 1, 0.4, Enum.EasingStyle.Back)
		end
		if onClick then onClick() end
	end)
	return sc
end

-- ===== layout constants (design units; DeviceFit scales the whole thing) =====
local W, H = 780, 700           -- tablet / desktop / console panel
local PW, PH = 930, 344          -- phone panel (wide + short: the list scrolls, text stays big)
local OV = {L = 70, R = 30, T = 70, B = 32} -- title / X / tabs / balance pills hang outside the panel

-- ===== root =====
local backdrop = new('TextButton', {Name = 'Backdrop', Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(10, 14, 38),
	BackgroundTransparency = 1, BorderSizePixel = 0, Text = '', AutoButtonColor = false, Selectable = false, ZIndex = 1}, gui)
local main = frame(gui, {Name = 'Main', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H), ZIndex = 2})
local fitScale = new('UIScale', {Name = 'Fit', Scale = 1}, main)
local pop = frame(main, {Name = 'Pop', Size = UDim2.fromScale(1, 1), ZIndex = 2})
local popScale = new('UIScale', {Name = 'PopScale', Scale = 1}, pop)

-- panel: cyan frame + white patterned body
local shadow = frame(pop, {Name = 'Drop', Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 10), BackgroundColor3 = NAVY, BackgroundTransparency = 0.55, ZIndex = 2})
corner(shadow, 36)
local panel = frame(pop, {Name = 'Panel', Size = UDim2.fromScale(1, 1), BackgroundColor3 = rgb(63, 180, 255), ZIndex = 3})
corner(panel, 36) stroke(panel, 5)
grad(panel, rgb(110, 205, 255), rgb(40, 150, 245), 90)
local body = frame(panel, {Name = 'Body', Position = UDim2.fromOffset(9, 9), Size = UDim2.new(1, -18, 1, -18), BackgroundColor3 = rgb(247, 251, 255), ClipsDescendants = true, ZIndex = 4})
corner(body, 28) stroke(body, 4)
img(body, ART.pattern, {Name = 'Pattern', Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(120, 120), ImageTransparency = 0.86, ZIndex = 4})

local scroll = new('ScrollingFrame', {Name = 'Products', Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 8, ScrollBarImageColor3 = rgb(143, 185, 234), ScrollBarImageTransparency = 0, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Always,
	VerticalScrollBarInset = Enum.ScrollBarInset.None, ZIndex = 5, Selectable = false}, body)
new('UIListLayout', {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center}, scroll)
local pad = new('UIPadding', {PaddingTop = UDim.new(0, 30), PaddingBottom = UDim.new(0, 44), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 22)}, scroll)

-- ===== title cluster (top-left, tilted like Pet Sim) =====
local titleC = frame(pop, {Name = 'TitleCluster', Size = UDim2.fromOffset(330, 130), Position = UDim2.fromOffset(-66, -72), Rotation = -13, ZIndex = 20})
img(titleC, ART.star_gold, {Name = 'Star1', Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(8, 64), Rotation = -15, ZIndex = 20})
img(titleC, ART.star_gold, {Name = 'Star2', Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(40, 104), Rotation = 12, ZIndex = 20})
img(titleC, ART.star_gold, {Name = 'Star3', Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(2, 30), Rotation = 20, ZIndex = 20})
local basket = img(titleC, ART.basket, {Name = 'Basket', Size = UDim2.fromOffset(86, 86), Position = UDim2.fromOffset(24, 4), Rotation = -8, ZIndex = 22})
local titleT = text(titleC, {Name = 'Title', Text = 'Shop!', TextSize = 86, TextColor3 = WHITE, Size = UDim2.fromOffset(230, 100),
	Position = UDim2.fromOffset(100, 10), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 23}, 8, 7)
local tsp = img(titleC, ART.sparkle_flat, {Name = 'Twinkle', Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(300, 6), ZIndex = 24})

-- ===== category tabs (blue silhouettes, top right) + big red X =====
local tabsF = frame(pop, {Name = 'Tabs', AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -80, 0, -36), Size = UDim2.fromOffset(5 * 64 + 4 * 6, 70), ZIndex = 20})
new('UIListLayout', {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center}, tabsF)
local closeF = frame(pop, {Name = 'CloseX', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 14, 0, 8), Size = UDim2.fromOffset(80, 80), BackgroundColor3 = rgb(255, 59, 92), ZIndex = 25})
corner(closeF) stroke(closeF, 5)
new('UIGradient', {Color = ColorSequence.new({ColorSequenceKeypoint.new(0, rgb(255, 139, 155)), ColorSequenceKeypoint.new(0.5, rgb(255, 59, 92)), ColorSequenceKeypoint.new(1, rgb(214, 30, 72))}), Rotation = 70}, closeF)
local xShadow = frame(pop, {Name = 'CloseDrop', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 14, 0, 14), Size = UDim2.fromOffset(80, 80), BackgroundColor3 = NAVY, ZIndex = 24})
corner(xShadow)
local hl = frame(closeF, {Size = UDim2.fromOffset(24, 13), Position = UDim2.fromOffset(15, 10), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, Rotation = -30, ZIndex = 27})
corner(hl)
text(closeF, {Text = 'X', TextSize = 46, TextColor3 = WHITE, ZIndex = 28, Position = UDim2.fromOffset(0, -1)}, 4)
local closeBtn = hit(closeF, 30, 'Close')

-- ===== balance pills (hang off the bottom edge) =====
local balF = frame(pop, {Name = 'Balance', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(330, 46), ZIndex = 20})
new('UIListLayout', {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, balF)
local function balPill(order, icon)
	local p = frame(balF, {Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = WHITE, LayoutOrder = order, ZIndex = 21})
	corner(p) stroke(p, 4)
	new('UIPadding', {PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 16)}, p)
	new('UIListLayout', {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder}, p)
	img(p, icon, {Size = UDim2.fromOffset(38, 38), ZIndex = 22, LayoutOrder = 1})
	return text(p, {Name = 'BalA', Text = '0', TextSize = 22, Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 22, TextXAlignment = Enum.TextXAlignment.Left}, nil)
end
local balMoney = balPill(1, ART.cash1)
local balDice = balPill(2, ART.roll1)
balMoney.LayoutOrder = 2 balDice.LayoutOrder = 2

-- ===== toast =====
local toast = frame(pop, {Name = 'Toast', AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = UDim2.fromOffset(420, 56), BackgroundColor3 = WHITE, Visible = false, ZIndex = 60})
corner(toast, 18) stroke(toast, 4)
local toastT = text(toast, {Text = '', TextSize = 22, ZIndex = 61})
local toastScale = new('UIScale', {Scale = 1}, toast)
local toastToken = 0
local function showToast(msg, col)
	toastToken += 1 local my = toastToken
	toastT.Text = msg toastT.TextColor3 = col or NAVY
	toast.Visible = true toastScale.Scale = 0.6 tween(toastScale, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
	task.delay(2.4, function() if my == toastToken then toast.Visible = false end end)
end

-- ===== animation registry (loops only run while the shop is open) =====
local loops = {}     -- functions that start a looping tween and return it
local running = {}
local function addLoop(fn) table.insert(loops, fn) end
local function startLoops()
	if reduced() then return end
	for _, fn in ipairs(loops) do local t = fn() if t then table.insert(running, t) end end
end
local function stopLoops() for _, t in ipairs(running) do t:Cancel() end table.clear(running) end
local staggered = {} -- {scale=UIScale}

-- ===== building blocks =====
local function sectionHeader(title, order)
	local row = frame(scroll, {Name = 'Sec_' .. title, Size = UDim2.new(1, 0, 0, 40), LayoutOrder = order, ZIndex = 6})
	local l = frame(row, {Size = UDim2.new(0.5, -110, 0, 5), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -96, 0.5, 2), BackgroundColor3 = NAVY, BackgroundTransparency = 0.82, ZIndex = 6})
	corner(l)
	local r = frame(row, {Size = UDim2.new(0.5, -110, 0, 5), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0.5, 96, 0.5, 2), BackgroundColor3 = NAVY, BackgroundTransparency = 0.82, ZIndex = 6})
	corner(r)
	text(row, {Text = title, TextSize = 31, ZIndex = 7})
	return row
end
-- a card: gradient frame + navy outline + drop + light inner. Returns outer, inner.
local function cardShell(parent, theme, size, order)
	local holder = frame(parent, {Name = 'Card', Size = size, LayoutOrder = order or 0, ZIndex = 6})
	local vis = frame(holder, {Name = 'Vis', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 6})
	table.insert(staggered, vis)
	local drop = frame(vis, {Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 6), BackgroundColor3 = NAVY, ZIndex = 6})
	corner(drop, 24)
	local outer = frame(vis, {Name = 'Frame', Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 7})
	corner(outer, 24) stroke(outer, 4) grad(outer, theme.b0, theme.b1, 35)
	local inner = frame(outer, {Name = 'Inner', Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 8})
	corner(inner, 18) grad(inner, rgb(255, 255, 255), theme.tint, 60)
	return holder, vis, inner
end
local function pricePill(parent, price, size, pos, anchor, z)
	local p = frame(parent, {Name = 'Price', Size = size, Position = pos, AnchorPoint = anchor or Vector2.new(1, 1), BackgroundColor3 = rgb(70, 160, 250), ZIndex = z or 20})
	corner(p, 14) stroke(p, 4) grad(p, rgb(102, 192, 255), rgb(40, 128, 238), 90)
	local lip = frame(p, {Size = UDim2.new(1, -8, 0, 4), Position = UDim2.new(0, 4, 1, -6), BackgroundColor3 = rgb(29, 99, 201), BackgroundTransparency = 0.2, ZIndex = (z or 20) + 1})
	corner(lip)
	local ic = img(p, ART.robux, {Size = UDim2.fromOffset(size.Y.Offset * 0.62, size.Y.Offset * 0.62), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -1), ZIndex = (z or 20) + 2})
	local t = text(p, {Name = 'Amt', Text = price, TextSize = math.floor(size.Y.Offset * 0.56), TextColor3 = WHITE, Position = UDim2.fromOffset(size.Y.Offset * 0.62 + 14, -1),
		Size = UDim2.new(1, -(size.Y.Offset * 0.62 + 22), 1, 0), ZIndex = (z or 20) + 2}, 3)
	local ps = new('UIScale', {Name = 'Pulse', Scale = 1}, p)
	return p, t, ic, ps
end
local function fmt(n)
	local s = tostring(n)
	while true do local k s, k = s:gsub('^(%d+)(%d%d%d)', '%1,%2') if k == 0 then break end end
	return s
end
local function sparkles(parent, n, seed, area)
	local rnd = Random.new(seed)
	for i = 1, n do
		local sz = rnd:NextInteger(12, 26)
		local s = img(parent, ART.sparkle, {Name = 'Sparkle', Size = UDim2.fromOffset(sz, sz), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rnd:NextNumber(area[1], area[2]), rnd:NextNumber(area[3], area[4])), ZIndex = 9, ImageTransparency = 0.05})
		local d = rnd:NextNumber(0, 2)
		addLoop(function() s.Rotation = 0 return tween(s, rnd:NextNumber(4, 7), {Rotation = 360}, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1) end)
		addLoop(function() s.Size = UDim2.fromOffset(sz, sz) s.ImageTransparency = 0.05 return tween(s, rnd:NextNumber(0.9, 1.6), {ImageTransparency = 0.7, Size = UDim2.fromOffset(sz * 0.6, sz * 0.6)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, d) end)
	end
end
local function pulse(ps, delay)
	addLoop(function() return tween(ps, 1.1, {Scale = 1.06}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, delay or 0) end)
end

local THEMES = {
	green = {b0 = rgb(124, 240, 107), b1 = rgb(31, 191, 106), tint = rgb(220, 251, 229), acc = rgb(73, 221, 98), glow = rgb(140, 255, 120)},
	gold = {b0 = rgb(255, 225, 107), b1 = rgb(255, 159, 28), tint = rgb(255, 243, 207), acc = rgb(255, 210, 60), glow = rgb(255, 214, 90)},
	blue = {b0 = rgb(127, 214, 255), b1 = rgb(59, 107, 255), tint = rgb(220, 239, 255), acc = rgb(69, 176, 255), glow = rgb(120, 200, 255)},
	orange = {b0 = rgb(255, 179, 92), b1 = rgb(255, 77, 106), tint = rgb(255, 230, 220), acc = rgb(255, 138, 58), glow = rgb(255, 160, 90)},
	purple = {b0 = rgb(199, 155, 255), b1 = rgb(107, 92, 255), tint = rgb(236, 226, 255), acc = rgb(185, 140, 255), glow = rgb(190, 150, 255)},
	pink = {b0 = rgb(255, 155, 210), b1 = rgb(200, 107, 255), tint = rgb(251, 226, 244), acc = rgb(255, 122, 192), glow = rgb(255, 160, 220)},
	hero = {b0 = rgb(124, 240, 107), b1 = rgb(34, 199, 214), tint = rgb(201, 247, 214), acc = rgb(59, 224, 106), glow = rgb(150, 255, 130)},
}

-- ownership: each card knows which attributes mean "owned"
local ownedHooks = {}
local function ownsAny(attrs)
	for _, a in ipairs(attrs) do if player:GetAttribute(a) == true then return true end end
	return false
end
local function buyPass(key)
	local ok, why = Shop.buyPass(key)
	if not ok and why == 'unavailable' then showToast('Coming soon!', rgb(255, 59, 92)) end
end
local function buyProduct(key)
	local ok, why = Shop.buyProduct(key)
	if not ok and why == 'unavailable' then showToast('Coming soon!', rgb(255, 59, 92)) end
end
local function ownedState(pill, label, ic, attrs, priceText, btn)
	local function refresh()
		local o = ownsAny(attrs)
		if o then
			label.Text = 'OWNED' ic.Visible = false
			label.Position = UDim2.fromOffset(8, -1) label.Size = UDim2.new(1, -16, 1, 0)
			pill:FindFirstChildOfClass('UIGradient').Color = ColorSequence.new(rgb(124, 240, 107), rgb(34, 184, 90))
		else
			label.Text = priceText ic.Visible = true
		end
		btn:SetAttribute('Owned', o)
	end
	for _, a in ipairs(attrs) do player:GetAttributeChangedSignal(a):Connect(refresh) end
	table.insert(ownedHooks, refresh)
	refresh()
end

-- ===== sections =====
local sections = {} -- {key=, frame=}
local order = 0
local function nextOrder() order += 1 return order end

-- 1) GLOBAL BOOST hero
local function buildHero()
	local sec = sectionHeader('Global Boost', nextOrder())
	table.insert(sections, {key = 'boost', frame = sec})
	local th = THEMES.hero
	local holder, vis, inner = cardShell(scroll, th, UDim2.new(1, 0, 0, 204), nextOrder())
	local glow = img(inner, ART.glow, {Name = 'Glow', Size = UDim2.fromOffset(360, 360), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(104, 96), ImageColor3 = th.glow, ImageTransparency = 0.25, ZIndex = 8})
	local burst = img(inner, ART.burst, {Name = 'Burst', Size = UDim2.fromOffset(420, 420), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(104, 96), ImageColor3 = WHITE, ImageTransparency = 0.25, ZIndex = 8})
	addLoop(function() burst.Rotation = 0 return tween(burst, 24, {Rotation = 360}, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1) end)
	-- shimmer sweep
	local sweep = frame(inner, {Name = 'Sweep', Size = UDim2.new(0, 80, 1.6, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.2, 0, 0.5, 0), Rotation = 20, BackgroundColor3 = WHITE, ZIndex = 9})
	new('UIGradient', {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1)}), Rotation = 0}, sweep)
	addLoop(function()
		sweep.Position = UDim2.new(-0.2, 0, 0.5, 0)
		return tween(sweep, 3.2, {Position = UDim2.new(1.25, 0, 0.5, 0)}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 0.6)
	end)
	sparkles(inner, 7, 7, {0.03, 0.97, 0.08, 0.9})
	local art = img(inner, ART.hero_clover, {Name = 'Art', Size = UDim2.fromOffset(184, 184), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(104, 96), ZIndex = 10})
	addLoop(function() art.Position = UDim2.fromOffset(104, 96) return tween(art, 1.6, {Position = UDim2.fromOffset(104, 86)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end)
	addLoop(function() art.Rotation = -4 return tween(art, 2.3, {Rotation = 4}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end)
	text(inner, {Text = 'GLOBAL <font color="#FFD23C">2x</font> LUCK', RichText = true, TextSize = 50, TextColor3 = th.acc, Position = UDim2.fromOffset(212, 12),
		Size = UDim2.new(1, -224, 0, 58), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12}, 6, 5)
	text(inner, {Text = '2x luck for EVERYONE in the server!', TextSize = 21, Position = UDim2.fromOffset(214, 70), Size = UDim2.new(1, -226, 0, 26), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12})
	local chip = frame(inner, {Name = 'Chip', Position = UDim2.fromOffset(212, 106), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = NAVY, ZIndex = 12})
	corner(chip) new('UIPadding', {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12)}, chip)
	local chipT = text(chip, {Text = "WHOLE SERVER · WHILE YOU'RE IN IT", TextSize = 15, TextColor3 = WHITE, Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 13})
	local function globalState()
		if workspace:GetAttribute('GlobalLuck2x') == true then
			local who = workspace:GetAttribute('GlobalLuckOwner') or ''
			if #who > 12 then who = who:sub(1, 11) .. '…' end
			chipT.Text = 'ACTIVE NOW' .. (who ~= '' and (' · thanks ' .. who .. '!') or '!')
			chip.BackgroundColor3 = rgb(31, 170, 80)
		else
			chipT.Text = "WHOLE SERVER · WHILE YOU'RE IN IT"
			chip.BackgroundColor3 = NAVY
		end
	end
	workspace:GetAttributeChangedSignal('GlobalLuck2x'):Connect(globalState)
	workspace:GetAttributeChangedSignal('GlobalLuckOwner'):Connect(globalState)
	globalState()
	local pill, pt, ic, ps = pricePill(inner, fmt(GP.Global2xLuck.price), UDim2.fromOffset(176, 56), UDim2.new(1, -14, 1, -12), nil, 20)
	pulse(ps, 0)
	local btn = hit(holder, 40, 'Buy_Global2xLuck')
	bounce(vis, btn, function() sfx('Click', 0.5) if not btn:GetAttribute('Owned') then buyPass('Global2xLuck') end end)
	ownedState(pill, pt, ic, {'Pass_Global2xLuck'}, fmt(GP.Global2xLuck.price), btn)
end

-- 2) PASSES, two per row (add more rows here later)
local PASS_ROWS = {
	{ {key = 'VIPPass', title = 'VIP', desc = '+50% cash from every win & elimination!', art = 'vip', theme = 'gold', owned = {'Pass_VIPPass'}},
	  {key = 'Luck2x', title = '2x LUCK', desc = 'Double your luck on every roll, forever!', art = 'luck2x', theme = 'green', owned = {'Pass_Luck2x'}} },
	{ {key = 'AutoRoll', title = 'AUTO ROLL', desc = 'Rolls for you automatically!', art = 'autoroll', theme = 'blue', owned = {'Pass_AutoRoll', 'Pass_FastRoll'}},
	  {key = 'FastRollPass', title = 'FAST ROLL', desc = 'Skip the spin and roll way faster!', art = 'fastroll', theme = 'orange', owned = {'Pass_FastRollPass', 'Pass_FastRoll'}} },
}
local passTitles, passDescs = {}, {}
local function passCard(row, d, i)
	local th = THEMES[d.theme]
	local holder, vis, inner = cardShell(row, th, UDim2.new(0.5, -7, 1, 0), i)
	img(inner, ART.glow, {Size = UDim2.fromOffset(260, 260), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(70, 80), ImageColor3 = th.glow, ImageTransparency = 0.35, ZIndex = 8})
	sparkles(inner, 3, i * 13 + #d.title, {0.45, 0.95, 0.1, 0.55})
	local art = img(inner, ART[d.art], {Name = 'Art', Size = UDim2.fromOffset(128, 128), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(70, 80), ZIndex = 10})
	local ph = (i % 2) * 0.5
	addLoop(function() art.Rotation = -5 return tween(art, 1.9, {Rotation = 5}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, ph) end)
	local t = text(inner, {Text = d.title, TextSize = 30, TextColor3 = th.acc, Position = UDim2.fromOffset(136, 12), Size = UDim2.new(1, -144, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12}, 5, 4)
	local ds = text(inner, {Text = d.desc, TextSize = 16, Position = UDim2.fromOffset(138, 52), Size = UDim2.new(1, -148, 0, 44), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 12})
	table.insert(passTitles, t) table.insert(passDescs, ds)
	local price = GP[d.key] and GP[d.key].price or 0
	local pill, pt, ic, ps = pricePill(inner, fmt(price), UDim2.fromOffset(128, 46), UDim2.new(1, -10, 1, -10), nil, 20)
	pulse(ps, i * 0.3)
	local btn = hit(holder, 40, 'Buy_' .. d.key)
	bounce(vis, btn, function() sfx('Click', 0.5) if not btn:GetAttribute('Owned') then buyPass(d.key) end end)
	ownedState(pill, pt, ic, d.owned, fmt(price), btn)
end
local passRowsF = {}
local function buildPasses()
	local sec = sectionHeader('Passes', nextOrder())
	table.insert(sections, {key = 'passes', frame = sec})
	for r, rowDefs in ipairs(PASS_ROWS) do
		local row = frame(scroll, {Name = 'PassRow' .. r, Size = UDim2.new(1, 0, 0, 178), LayoutOrder = nextOrder(), ZIndex = 6})
		new('UIListLayout', {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}, row)
		table.insert(passRowsF, row)
		for i, d in ipairs(rowDefs) do passCard(row, d, (r - 1) * 2 + i) end
	end
end

-- 3) CASH + ROLLS packs (quantity goes up with the price)
local tileRows = {}
local function packRow(title, key, theme, packs)
	local sec = sectionHeader(title, nextOrder())
	table.insert(sections, {key = key, frame = sec})
	local row = frame(scroll, {Name = title .. 'Row', Size = UDim2.new(1, 0, 0, 184), LayoutOrder = nextOrder(), ZIndex = 6})
	new('UIListLayout', {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder}, row)
	table.insert(tileRows, row)
	local th = THEMES[theme]
	for i, p in ipairs(packs) do
		local def = DEV[p.key]
		local holder, vis, inner = cardShell(row, th, UDim2.new(0.25, -9, 1, 0), i)
		img(inner, ART.glow, {Size = UDim2.fromOffset(200, 200), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 52), ImageColor3 = th.glow, ImageTransparency = 0.35, ZIndex = 8})
		local art = img(inner, ART[p.art], {Name = 'Art', Size = UDim2.fromOffset(96, 96), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 54), ZIndex = 10})
		addLoop(function() art.Position = UDim2.new(0.5, 0, 0, 54) return tween(art, 1.4 + i * 0.1, {Position = UDim2.new(0.5, 0, 0, 48)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true, i * 0.2) end)
		text(inner, {Name = 'Amt', Text = '+' .. fmt(def and def.amount or 0), TextSize = 27, TextColor3 = th.acc, Position = UDim2.new(0, 0, 0, 100), Size = UDim2.new(1, 0, 0, 30), ZIndex = 12}, 4, 3)
		local pill, pt, ic, ps = pricePill(inner, fmt(def and def.price or 0), UDim2.fromOffset(112, 40), UDim2.new(0.5, 0, 1, -8), Vector2.new(0.5, 1), 20)
		pulse(ps, i * 0.25)
		if p.badge then
			local rib = frame(inner, {Name = 'Ribbon', AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, 20), Size = UDim2.fromOffset(120, 22), Rotation = 38, BackgroundColor3 = rgb(255, 59, 92), ZIndex = 14})
			stroke(rib, 3)
			text(rib, {Text = p.badge, TextSize = 13, TextColor3 = WHITE, ZIndex = 15})
		end
		local btn = hit(holder, 40, 'Buy_' .. p.key)
		bounce(vis, btn, function() sfx('Click', 0.5) buyProduct(p.key) end)
	end
end

-- 4) CODES
local codeBox
local function buildCodes()
	local sec = sectionHeader('Codes', nextOrder())
	table.insert(sections, {key = 'codes', frame = sec})
	local th = THEMES.pink
	local holder, vis, inner = cardShell(scroll, th, UDim2.new(1, 0, 0, 104), nextOrder())
	local tk = img(inner, ART.codes, {Size = UDim2.fromOffset(80, 80), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), ZIndex = 10})
	addLoop(function() tk.Rotation = -6 return tween(tk, 1.7, {Rotation = 6}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end)
	local boxF = frame(inner, {Name = 'Box', AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 100, 0.5, 0), Size = UDim2.new(1, -270, 0, 56), BackgroundColor3 = WHITE, ZIndex = 10})
	corner(boxF, 14) stroke(boxF, 4)
	codeBox = new('TextBox', {Name = 'CodeBox', BackgroundTransparency = 1, Size = UDim2.new(1, -24, 1, 0), Position = UDim2.fromOffset(14, 0), Font = FONT, TextSize = 24,
		Text = '', PlaceholderText = 'Enter code...', PlaceholderColor3 = rgb(163, 169, 196), TextColor3 = NAVY, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, ZIndex = 11}, boxF)
	local rd = frame(inner, {Name = 'Redeem', AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(150, 58), ZIndex = 10})
	local rdv = frame(rd, {Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = rgb(80, 210, 100), ZIndex = 10})
	corner(rdv, 14) stroke(rdv, 4) grad(rdv, rgb(124, 240, 107), rgb(34, 184, 90), 90)
	text(rdv, {Text = 'REDEEM', TextSize = 25, TextColor3 = WHITE, ZIndex = 12}, 3)
	local rbtn = hit(rd, 40, 'RedeemBtn')
	local function redeem()
		local ok, msg = Shop.redeem(codeBox.Text)
		showToast(msg, ok and rgb(31, 170, 80) or rgb(255, 59, 92))
		if ok then codeBox.Text = '' sfx('Purchase', 0.6) end
	end
	bounce(rdv, rbtn, function() sfx('Click', 0.5) redeem() end)
	codeBox.FocusLost:Connect(function(enter) if enter then redeem() end end)
end

buildHero()
buildPasses()
packRow('Cash', 'cash', 'green', {
	{key = 'Cash500', art = 'cash1'}, {key = 'Cash2000', art = 'cash2'}, {key = 'Cash5000', art = 'cash3', badge = 'POPULAR'}, {key = 'Cash15000', art = 'cash4', badge = 'BEST'}})
packRow('Rolls', 'rolls', 'purple', {
	{key = 'Rolls25', art = 'roll1'}, {key = 'Rolls100', art = 'roll2'}, {key = 'Rolls250', art = 'roll3', badge = 'POPULAR'}, {key = 'Rolls600', art = 'roll4', badge = 'BEST'}})
buildCodes()

-- ===== category tabs: jump to section =====
local TAB_DEFS = {{key = 'boost', art = 'tab_clover'}, {key = 'passes', art = 'tab_star'}, {key = 'cash', art = 'tab_cash'}, {key = 'rolls', art = 'tab_dice'}, {key = 'codes', art = 'tab_codes'}}
local tabVis = {}
local canvasK = nil -- CanvasPosition units per absolute pixel (measured once; UIScale makes this device dependent)
local scrollTween
local function sectionFrame(key) for _, s in ipairs(sections) do if s.key == key then return s.frame end end end
local function measureK()
	if canvasK then return canvasK end
	local f = sections[1].frame
	local y0, c0 = f.AbsolutePosition.Y, scroll.CanvasPosition.Y
	local step = c0 > 150 and -100 or 100 -- measure in the direction that has room
	scroll.CanvasPosition = Vector2.new(0, c0 + step)
	RunService.RenderStepped:Wait()
	local moved = (y0 - f.AbsolutePosition.Y) * (step > 0 and 1 or -1)
	scroll.CanvasPosition = Vector2.new(0, c0)
	if moved > 1 then canvasK = 100 / moved else return 1 end
	return canvasK
end
local function jumpTo(key)
	local f = sectionFrame(key)
	if not f then return end
	local k = measureK()
	local d = (f.AbsolutePosition.Y - scroll.AbsolutePosition.Y) * k - 6
	local maxY = math.max(0, (scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y) * k)
	local target = math.clamp(scroll.CanvasPosition.Y + d, 0, maxY)
	if scrollTween then scrollTween:Cancel() end
	if reduced() then scroll.CanvasPosition = Vector2.new(0, target) return end
	scrollTween = tween(scroll, 0.45, {CanvasPosition = Vector2.new(0, target)}, Enum.EasingStyle.Quart)
end
local activeKey = nil
local function setActive(key)
	if key == activeKey then return end
	activeKey = key
	for k, v in pairs(tabVis) do
		local on = (k == key)
		tween(v.scale, 0.2, {Scale = on and 1.18 or 1}, Enum.EasingStyle.Back)
		v.glow.Visible = on
	end
end
for i, t in ipairs(TAB_DEFS) do
	local holder = frame(tabsF, {Name = 'Tab_' .. t.key, Size = UDim2.fromOffset(64, 64), LayoutOrder = i, ZIndex = 21})
	local vis = frame(holder, {Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 21})
	local sc = new('UIScale', {Scale = 1}, vis)
	local bvis = frame(vis, {Name = 'B', Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 21})
	local gl = img(bvis, ART.glow, {Size = UDim2.fromScale(1.6, 1.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = WHITE, Visible = false, ZIndex = 21})
	img(bvis, ART[t.art], {Size = UDim2.fromScale(1, 1), ZIndex = 22})
	tabVis[t.key] = {scale = sc, glow = gl}
	local b = hit(holder, 30, 'TabBtn')
	bounce(bvis, b, function() sfx('Click', 0.45) setActive(t.key) jumpTo(t.key) end)
end
scroll:GetPropertyChangedSignal('CanvasPosition'):Connect(function()
	local top = scroll.AbsolutePosition.Y + 60
	local cur = sections[1].key
	for _, s in ipairs(sections) do if s.frame.AbsolutePosition.Y <= top then cur = s.key end end
	-- at the very bottom the last section (codes) counts as active
	if scroll.CanvasPosition.Y >= (scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteWindowSize.Y) * (canvasK or 1) - 4 then cur = sections[#sections].key end
	setActive(cur)
end)
setActive('boost')

-- ===== title idle motion =====
addLoop(function() titleC.Rotation = -13 return tween(titleC, 2.4, {Rotation = -10}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end)
addLoop(function() basket.Rotation = -8 return tween(basket, 1.2, {Rotation = 4}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true) end)
addLoop(function() tsp.Rotation = 0 return tween(tsp, 3, {Rotation = 360}, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1) end)

-- ===== device fit =====
-- Tablet / desktop / console: the panel sits in the free area right of the lobby buttons + cash bar (HUD.Icons /
-- HUD.CurrencyContainer), between Roblox's top bar and the bottom safe edge, including what hangs outside it.
-- Phone: a wide + short panel (930x344) at ~0.72 so text stays readable; the list scrolls.
local pg = player:WaitForChild('PlayerGui')
local function leftReserve()
	if DP.IsPhone then return 0 end
	local hud = DP.gui(pg, 'HUD')
	if not hud or not hud.Enabled then return 0 end
	local r = 0
	for _, n in ipairs({'Icons', 'CurrencyContainer'}) do
		local f = hud:FindFirstChild(n)
		if f and f:IsA('GuiObject') and f.Visible then
			local right = f.AbsolutePosition.X + f.AbsoluteSize.X
			if right < DP.Viewport.X * 0.32 then r = math.max(r, right) end
		end
	end
	return r > 0 and (r + 12) or 0
end
local layoutMode = nil
local function applyMode()
	local mode = DP.IsPhone and 'phone' or 'full'
	if mode == layoutMode then return end
	layoutMode = mode
	local phone = mode == 'phone'
	main.Size = phone and UDim2.fromOffset(PW, PH) or UDim2.fromOffset(W, H)
	-- phone: a bit more text, slightly smaller title so it doesn't run off a notched screen
	for _, d in ipairs(passDescs) do d.TextSize = phone and 18 or 16 end
	titleC.Size = UDim2.fromOffset(330, 130)
	pad.PaddingTop = UDim.new(0, phone and 34 or 30)
end
local lastFit = 1
local function fit()
	applyMode()
	local vp = DP.Viewport
	local s = DP.Safe
	local m = DP.Margin or 16
	local w = main.Size.X.Offset
	local h = main.Size.Y.Offset
	local EW, EH = w + OV.L + OV.R, h + OV.T + OV.B
	local left = math.max(s.Left + m, leftReserve())
	local right = vp.X - s.Right - m
	local top = math.max(s.Top, DP.TopInset or 0) + (DP.IsPhone and 4 or 8)
	local bottom = vp.Y - s.Bottom - (DP.IsPhone and 4 or m)
	local cap = DP.IsConsole and 1.15 or (DP.IsTablet and (DP.PanelBoost or 1) or 1)
	local f = math.min(cap, (right - left) / EW, (bottom - top) / EH)
	if left > s.Left + m and f < 0.8 and not DP.IsPhone then
		-- not enough room beside the lobby buttons: use the whole width instead (it then covers them, like other menus)
		left = s.Left + m
		f = math.min(cap, (right - left) / EW, (bottom - top) / EH)
	end
	f = math.max(0.3, f)
	lastFit = f
	fitScale.Scale = f
	local bx = left + ((right - left) - EW * f) / 2
	local by = top + ((bottom - top) - EH * f) / 2
	-- GUI is IgnoreGuiInset, so these are true screen coordinates
	main.Position = UDim2.fromOffset(bx + (OV.L + w / 2) * f, by + (OV.T + h / 2) * f)
end
DP.onChange(function() canvasK = nil fit() end)
RunService.Heartbeat:Connect(function() if gui.Enabled then fit() end end)
fit()

-- ===== balances =====
local function updateBalance()
	balMoney.Text = Shop.format(Shop.cash())
	balDice.Text = Shop.format(Shop.rolls())
end
Shop.BalanceChanged:Connect(updateBalance)
updateBalance()

-- ===== open / close =====
local closing = false
local function hide()
	if closing or not gui.Enabled then return end
	closing = true
	sfx('Click', 0.4)
	if reduced() then gui.Enabled = false closing = false return end
	tween(popScale, 0.16, {Scale = 0.85}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(backdrop, 0.16, {BackgroundTransparency = 1})
	task.delay(0.17, function() gui.Enabled = false closing = false end)
end
local function onOpen()
	updateBalance()
	for _, r in ipairs(ownedHooks) do r() end
	fit()
	stopLoops()
	if reduced() then
		popScale.Scale = 1 backdrop.BackgroundTransparency = 0.45
		for _, v in ipairs(staggered) do local sc = v:FindFirstChild('Bounce') if sc then sc.Scale = 1 end end
	else
		popScale.Scale = 0.85 backdrop.BackgroundTransparency = 1
		tween(popScale, 0.38, {Scale = 1}, Enum.EasingStyle.Back)
		tween(backdrop, 0.25, {BackgroundTransparency = 0.45})
		-- cards stagger in
		for i, v in ipairs(staggered) do
			local sc = v:FindFirstChild('Bounce') or new('UIScale', {Name = 'Bounce', Scale = 1}, v)
			sc.Scale = 0.6
			tween(sc, 0.42, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.06 + math.min(i, 14) * 0.035)
		end
		titleC.Size = UDim2.fromOffset(330, 130)
		startLoops()
	end
end
backdrop.MouseButton1Click:Connect(hide)
bounce(closeF, closeBtn, hide)
gui:SetAttribute('DP_CloseHook', true) -- console B (DeviceLayout) fires DP_Close -> same animated close as the X
gui:GetAttributeChangedSignal('DP_Close'):Connect(hide)
gui:GetPropertyChangedSignal('Enabled'):Connect(function()
	if gui.Enabled then onOpen() else stopLoops() if scrollTween then scrollTween:Cancel() end end
end)
player:GetAttributeChangedSignal('ReducedMotion'):Connect(function() if gui.Enabled then stopLoops() if not reduced() then startLoops() end end end)

Shop.CashPurchaseResult:Connect(function(status, id, nm)
	if status == 'PurchaseSuccess' then showToast('Purchased ' .. tostring(nm or id) .. '!', rgb(31, 170, 80))
	elseif status == 'InsufficientFunds' then showToast('Not enough cash!', rgb(255, 59, 92)) end
end)
Shop.PurchaseFinished:Connect(function(kind, _, bought)
	if not bought then return end
	showToast(kind == 'pass' and 'Thanks! Pass unlocked 🎉' or 'Thanks for the purchase! 🎉', rgb(31, 170, 80))
end)
end
return M
