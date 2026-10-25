-- HudSkin (Tab, Oct 10 2026, SOP Test v16): the lobby HUD in the shop's look (Pet Simulator style, as approved for the shop).
-- LOOK ONLY, applied at runtime on top of the existing HUD instances: every button, script, name and position stays as it
-- is (OpenShop / OpenRoll / ... still sit on the same ImageButtons; DeviceLayout still lays the grid out; HUDIconAnimator and
-- UIPolishVide still do the hover / press springs on the icons). What it adds:
--   * each grid tile (HUD.Icons.IconPanel x6 + SpectateIconPanel): a saturated 3-stop gradient face with a thick ink outline,
--     a white gloss lip + top gloss, a dark inner bottom band, a hard drop shadow, a slow shine sweep, a gold ring + brighten
--     on hover / gamepad selection;
--   * the labels: FredokaOne, thick ink outline + a hard drop copy (like the shop's titles);
--   * the cash box (HUD.CurrencyContainer.CashBar): the shop's white balance box (ink outline, drop, navy number) and a lime
--     "+" pill, which now opens the shop (it had no click handler before);
--   * the 3 top-left icons (31 / book / face): a soft drop under each.
-- v50 (Tab, Oct 10 2026, Nguyen 11:28 AM "make the outer GUIs look like one artist made them"): ONE custom icon set (12 new
-- images, same outline / light / chunkiness as the shop art) on every grid tile, Spectate and the top bar; Roll = a single die;
-- tiles get a solid 3D bottom lip, a corner glint and a press squish; the 3 top-bar buttons become small tiles in the same
-- language (DeviceLayout v50 spaces them so nothing overlaps). Positions and wiring unchanged.
-- ROLLBACK: republish TEST-v49backup.rbxl (or disable this script: the old look comes back minus v16's skin).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local hud = script.Parent
local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local function hex(s) return Color3.fromHex(s) end
local INK = rgb(21, 19, 31)
local NAVY = rgb(27, 31, 59)
local WHITE = Color3.new(1, 1, 1)
local GOLD = hex("FFE23A")
local FONT = Enum.Font.FredokaOne
local function reduced() return player:GetAttribute("ReducedMotion") == true end

-- palette by the tile's label (top, middle, bottom of the gradient)
local LOOK = {
	pass = { "E3A6FF", "B26BF7", "7F3BE0" },
	blessings = { "9BDCFF", "4FAAF8", "2F7FD0" },
	shop = { "FFDA4A", "FFAA1F", "FF7F0A" },
	roll = { "FF9A88", "F2483F", "C21A31" },
	settings = { "FFFFFF", "E7EAF2", "B8BECD" },
	items = { "B6F55C", "62D43C", "2DAE38" },
	spectate = { "FFE76A", "FFC423", "F29A0B" },
}
local FALLBACK = { "9FD8FF", "5AAEF5", "3384D0" }
-- v50: top-bar tiles
LOOK.daily = { "FF9AA8", "F24F6A", "C8264A" }
LOOK.index = { "8FF0C8", "3CCB8F", "1E9A6A" }
LOOK.freerolls = { "FFB3E6", "F25FC0", "C2309A" }
local ICON = {
	pass = "rbxassetid://107299369731494",
	blessings = "rbxassetid://119907424076746",
	shop = "rbxassetid://104182113856581",
	roll = "rbxassetid://79221936159454",
	settings = "rbxassetid://88992821571891",
	items = "rbxassetid://129789350674529",
	spectate = "rbxassetid://78019206923837",
	daily = "rbxassetid://138668772275500",
	index = "rbxassetid://100096897863610",
	freerolls = "rbxassetid://92923148239778",
}
local function darker(h, f) local c = hex(h) return Color3.new(c.R * f, c.G * f, c.B * f) end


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
local function seq3(c)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, hex(c[1])), ColorSequenceKeypoint.new(0.55, hex(c[2])), ColorSequenceKeypoint.new(1, hex(c[3])) })
end
local function tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end
local function padOf(o)
	local p = o:FindFirstChildOfClass("UIPadding")
	if not p then return 0, 0, 0, 0 end
	return p.PaddingLeft.Offset, p.PaddingTop.Offset, p.PaddingRight.Offset, p.PaddingBottom.Offset
end
-- gloss: 3 px white lip + soft white top 45%
local function gloss(parent, h, r, z)
	local f = frame(parent, { Name = "SkinGloss", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = z })
	new("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	local a = math.clamp(3 / h, 0.01, 0.2)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(a, 0.5), NumberSequenceKeypoint.new(a + 0.01, 0.76),
		NumberSequenceKeypoint.new(0.46, 1), NumberSequenceKeypoint.new(1, 1) }) }, f)
	return f
end
local function shade(parent, h, r, z)
	local f = frame(parent, { Name = "SkinShade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = z })
	new("UICorner", { CornerRadius = UDim.new(0, r) }, f)
	local a = 1 - math.clamp(6 / h, 0.02, 0.3)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(a - 0.01, 1), NumberSequenceKeypoint.new(a, 0.86), NumberSequenceKeypoint.new(1, 0.86) }) }, f)
	return f
end
-- a label in the shop's title style: Fredoka, thick ink outline, hard drop copy behind it
local function styleLabel(l, sw)
	if not l or l:GetAttribute("HudSkinned") then return end
	l:SetAttribute("HudSkinned", true)
	l.Font = FONT
	l.TextColor3 = WHITE
	local st = l:FindFirstChildOfClass("UIStroke") or new("UIStroke", {}, l)
	st.Color = INK
	st.Thickness = sw
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Transparency = 0
	local d = l:Clone()
	for _, c in ipairs(d:GetChildren()) do if not c:IsA("UIStroke") and not c:IsA("UITextSizeConstraint") then c:Destroy() end end
	d.Name = l.Name .. "Drop"
	d.TextColor3 = INK
	d.Position = l.Position + UDim2.fromOffset(0, 2)
	d.ZIndex = math.max(1, l.ZIndex - 1)
	d:SetAttribute("HudSkinned", true)
	d.Parent = l.Parent
	-- keep the drop in sync if a script changes the label
	l:GetPropertyChangedSignal("Text"):Connect(function() d.Text = l.Text end)
	l:GetPropertyChangedSignal("Visible"):Connect(function() d.Visible = l.Visible end)
end

local tiles = 0
local function skinTile(panel, labelText, buttons)
	if panel:GetAttribute("HudSkinned") then return end
	panel:SetAttribute("HudSkinned", true)
	tiles += 1
	local idx = tiles
	local key = string.lower(labelText or "")
	local cols = LOOK[key] or FALLBACK
	local pl, pt, pr, pb = padOf(panel)
	local R = 16
	-- the original panel keeps its size / position / padding; its own fill, outline and gradient step aside
	panel.BackgroundTransparency = 1
	for _, c in ipairs(panel:GetChildren()) do
		if c:IsA("UIStroke") or c:IsA("UIGradient") then c.Enabled = false end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, R) end
	end
	local full = { Position = UDim2.fromOffset(-pl, -pt), Size = UDim2.new(1, pl + pr, 1, pt + pb) }
	local drop = frame(panel, { Name = "SkinDrop", Position = full.Position + UDim2.fromOffset(0, 9), Size = full.Size,
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.55, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	-- v50: a solid 3D bottom lip in the tile's own darkest colour (the button "stands" on it)
	local lip = frame(panel, { Name = "SkinLip", Position = full.Position + UDim2.fromOffset(0, 5), Size = full.Size,
		BackgroundColor3 = darker(cols[3], 0.62), ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, lip)
	new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, lip)
	local ring = frame(panel, { Name = "SkinRing", Position = full.Position, Size = full.Size, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, ring)
	local ringStroke = new("UIStroke", { Thickness = 0, Color = GOLD, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, ring)
	local face = frame(panel, { Name = "SkinFace", Position = full.Position, Size = full.Size, BackgroundColor3 = WHITE,
		ClipsDescendants = true, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, face)
	local faceStroke = new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round }, face)
	new("UIGradient", { Rotation = 90, Color = seq3(cols) }, face)
	local h = 70
	gloss(face, h, R, 2)
	shade(face, h, R, 2)
	local bright = frame(face, { Name = "SkinBright", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, bright)
	local shine = frame(face, { Name = "SkinShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 2 })
	local shineG = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 0.92), NumberSequenceKeypoint.new(0.5, 0.5),
		NumberSequenceKeypoint.new(0.58, 0.92), NumberSequenceKeypoint.new(1, 1) }) }, shine)
	if not reduced() then
		tween(shineG, 0.9, { Offset = Vector2.new(1.4, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 3.2 + (idx % 4) * 0.45)
	else
		shine.Visible = false
	end
	-- the existing icon buttons / labels sit above the face
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("GuiObject") and d ~= face and not d:IsDescendantOf(face) and d ~= drop and d ~= ring and d ~= lip then
			if d.ZIndex < 3 then d.ZIndex = 3 end
		end
	end
	for _, d in ipairs(panel:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == "IconLabel" then styleLabel(d, 2.6) end
	end
	-- v50: a small white glint on the top-left corner (the same light as the icons)
	local glint = frame(face, { Name = "SkinGlint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.24, 0.16),
		Size = UDim2.new(0.26, 0, 0, 7), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, Rotation = -28, ZIndex = 2 })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, glint)
	-- v50: the new icon for this tile (one artist for the whole HUD)
	local img = ICON[key]
	if img then
		for _, b in ipairs(buttons) do
			if b:IsA("ImageButton") then b.Image = img b.ImageColor3 = WHITE b.ScaleType = Enum.ScaleType.Fit end
		end
	end
	-- v50: press squish on the whole tile (the icon still springs via HUDIconAnimator)
	local press = panel:FindFirstChild("SkinPress") or new("UIScale", { Name = "SkinPress", Scale = 1 }, panel)
	local function squish(on) tween(press, on and 0.06 or 0.22, { Scale = on and 0.92 or 1 }, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back) end
	-- hover / gamepad selection: gold ring + brighten (the icon itself still springs via HUDIconAnimator)
	local function hover(on)
		tween(ringStroke, 0.16, { Thickness = on and 4 or 0, Transparency = on and 0 or 1 })
		tween(bright, 0.16, { BackgroundTransparency = on and 0.86 or 1 })
		tween(faceStroke, 0.16, { Color = on and hex("33304A") or INK })
	end
	local touchOnly = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	for _, b in ipairs(buttons) do
		if not touchOnly then
			b.MouseEnter:Connect(function() hover(true) end)
			b.MouseLeave:Connect(function() hover(false) end)
		end
		b.SelectionGained:Connect(function() hover(true) end)
		b.SelectionLost:Connect(function() hover(false) end)
		b.MouseButton1Down:Connect(function() tween(bright, 0.06, { BackgroundTransparency = 0.8 }) squish(true) end)
		b.MouseButton1Up:Connect(function() tween(bright, 0.2, { BackgroundTransparency = 1 }) squish(false) end)
		b.MouseLeave:Connect(function() squish(false) end)
	end
end

local function skinGrid()
	local icons = hud:FindFirstChild("Icons")
	if not icons then return end
	for _, p in ipairs(icons:GetChildren()) do
		if p:IsA("Frame") and (p.Name == "IconPanel" or p.Name == "SpectateIconPanel") then
			local lbl = p:FindFirstChild("IconLabel", true)
			local buttons = {}
			for _, d in ipairs(p:GetDescendants()) do if d:IsA("GuiButton") then table.insert(buttons, d) end end
			local text = lbl and lbl.Text or ""
			if p.Name == "SpectateIconPanel" then text = "spectate" end
			skinTile(p, text, buttons)
		end
	end
end

-- ===== cash box: the shop's white balance box + a lime "+" pill =====
local function skinCash()
	local cc = hud:FindFirstChild("CurrencyContainer")
	local bar = cc and cc:FindFirstChild("CashBar")
	if not bar or bar:GetAttribute("HudSkinned") then return end
	bar:SetAttribute("HudSkinned", true)
	local R = 14
	bar.BackgroundTransparency = 1
	for _, c in ipairs(bar:GetChildren()) do
		if c:IsA("UIStroke") then c.Enabled = false end
		if c:IsA("UICorner") then c.CornerRadius = UDim.new(0, R) end
	end
	local drop = frame(bar, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
	local box = frame(bar, { Name = "SkinBox", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 1 })
	new("UICorner", { CornerRadius = UDim.new(0, R) }, box)
	new("UIStroke", { Thickness = 3.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, box)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("EEF1F8")) }, box)
	shade(box, 60, R, 1)
	for _, d in ipairs(bar:GetChildren()) do
		if d:IsA("GuiObject") and d ~= box and d ~= drop and d.ZIndex < 3 then d.ZIndex = 3 end
	end
	local amount = bar:FindFirstChild("Amount")
	if amount then
		amount.Font = FONT
		amount.TextColor3 = NAVY
		local st = amount:FindFirstChildOfClass("UIStroke")
		if st then st.Enabled = false end
	end
	local icon = bar:FindFirstChild("CashIcon")
	if icon and icon:IsA("ImageLabel") then
		local d = icon:Clone()
		for _, c in ipairs(d:GetChildren()) do if not c:IsA("UIAspectRatioConstraint") then c:Destroy() end end
		d.Name = "CashIconDrop"
		d.ImageColor3 = rgb(10, 10, 25)
		d.ImageTransparency = 0.55
		d.Position = icon.Position + UDim2.fromOffset(0, 3)
		d.ZIndex = 2
		d.Parent = bar
	end
	local add = bar:FindFirstChild("AddCurrency")
	if add and add:IsA("ImageButton") then
		add.ImageTransparency = 1
		local pill = frame(add, { Name = "SkinPlus", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = math.max(3, add.ZIndex) })
		new("UICorner", { CornerRadius = UDim.new(0, 12) }, pill)
		new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, pill)
		new("UIGradient", { Rotation = 90, Color = seq3({ "D8FF6A", "8EE83A", "4DC22B" }) }, pill)
		gloss(pill, 40, 12, pill.ZIndex)
		local plus = new("TextLabel", { Name = "Plus", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1),
			Font = FONT, Text = "+", TextScaled = true, TextColor3 = WHITE, ZIndex = pill.ZIndex + 1 }, pill)
		new("UIStroke", { Thickness = 2.5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, plus)
		new("UIPadding", { PaddingTop = UDim.new(0.08, 0), PaddingBottom = UDim.new(0.08, 0) }, plus)
		-- the + had no click handler: it opens the shop (same toggle as the Shop button)
		add.Activated:Connect(function()
			local pg = player:FindFirstChildOfClass("PlayerGui")
			local shop = pg and pg:FindFirstChild("ShopGui")
			if shop and shop:IsA("ScreenGui") and not shop.Enabled then shop:SetAttribute("OpenSection", "cash") shop.Enabled = true end -- v39: straight to Cash & Rolls
		end)
	end
end

-- ===== v50: the 3 top-bar buttons = small tiles in the grid's language (Daily / Index / Free Rolls) =====
local TOPKEY = { DailyRewardsButton = "daily", IndexButton = "index", Icon = "freerolls" }
local function skinTopIcons()
	for name, key in pairs(TOPKEY) do
		local b = hud:FindFirstChild(name)
		if b and b:IsA("ImageButton") and not b:GetAttribute("HudSkinned") then
			b:SetAttribute("HudSkinned", true)
			local cols = LOOK[key]
			local R = 12
			b.BackgroundTransparency = 1
			b.AutoButtonColor = false
			for _, c in ipairs(b:GetChildren()) do
				if c:IsA("UIStroke") or c:IsA("UIGradient") then c.Enabled = false end
			end
			local drop = frame(b, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 7), Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = rgb(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 1 })
			new("UICorner", { CornerRadius = UDim.new(0, R) }, drop)
			local lip = frame(b, { Name = "SkinLip", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = darker(cols[3], 0.62), ZIndex = 1 })
			new("UICorner", { CornerRadius = UDim.new(0, R) }, lip)
			new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, lip)
			local face = frame(b, { Name = "SkinFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 })
			new("UICorner", { CornerRadius = UDim.new(0, R) }, face)
			local faceStroke = new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, face)
			new("UIGradient", { Rotation = 90, Color = seq3(cols) }, face)
			gloss(face, 48, R, 2)
			shade(face, 48, R, 2)
			local glint = frame(face, { Name = "SkinGlint", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.26, 0.17),
				Size = UDim2.new(0.28, 0, 0, 5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.25, Rotation = -28, ZIndex = 2 })
			new("UICorner", { CornerRadius = UDim.new(1, 0) }, glint)
			-- the icon pops a little out of the top of its tile, like the grid's
			local front = new("ImageLabel", { Name = "SkinFront", BackgroundTransparency = 1, Image = ICON[key] or b.Image,
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.44), Size = UDim2.fromScale(1.02, 1.02),
				ScaleType = Enum.ScaleType.Fit, ZIndex = 4 }, b)
			b.ImageTransparency = 1
			b:GetPropertyChangedSignal("ImageTransparency"):Connect(function()
				if b.ImageTransparency < 1 then b.ImageTransparency = 1 end
			end)
			-- press squish + hover ring, same as the grid
			local press = b:FindFirstChild("SkinPress") or new("UIScale", { Name = "SkinPress", Scale = 1 }, b)
			local function squish(on) tween(press, on and 0.06 or 0.22, { Scale = on and 0.9 or 1 }, on and Enum.EasingStyle.Quad or Enum.EasingStyle.Back) end
			b.MouseButton1Down:Connect(function() squish(true) end)
			b.MouseButton1Up:Connect(function() squish(false) end)
			b.MouseLeave:Connect(function() squish(false) end)
			local function hover(on) tween(faceStroke, 0.16, { Color = on and GOLD or INK, Thickness = on and 3.5 or 3 }) end
			b.SelectionGained:Connect(function() hover(true) end)
			b.SelectionLost:Connect(function() hover(false) end)
			if not (UserInputService.TouchEnabled and not UserInputService.MouseEnabled) then
				b.MouseEnter:Connect(function() hover(true) end)
				b.MouseLeave:Connect(function() hover(false) end)
			end
			-- notification badge (the v48 Free Rolls "!" dot is made elsewhere): keep it on the tile's top-right corner, on top
			local function fixDot(d)
				if d.Name == "RewardsDot" and d:IsA("GuiObject") then
					d.Position = UDim2.fromScale(0.92, 0.06)
					d.Size = UDim2.fromScale(0.42, 0.42)
					d.ZIndex = 8
					for _, c in ipairs(d:GetDescendants()) do if c:IsA("GuiObject") then c.ZIndex = 9 end end
				end
			end
			for _, c in ipairs(b:GetChildren()) do fixDot(c) end
			b.ChildAdded:Connect(function(c) task.defer(fixDot, c) end)
		end
	end
end

local function run()
	pcall(skinGrid)
	pcall(skinCash)
	pcall(skinTopIcons)
end
run()
hud.DescendantAdded:Connect(function(d)
	if d:IsA("Frame") and (d.Name == "IconPanel" or d.Name == "SpectateIconPanel") then task.defer(run) end
end)
