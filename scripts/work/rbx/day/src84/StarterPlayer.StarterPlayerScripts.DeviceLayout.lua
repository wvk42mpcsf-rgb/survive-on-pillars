--!nocheck
-- DeviceLayout (StarterPlayerScripts) — applies ReplicatedStorage.DeviceProfile to the HUD.
-- Added by Tab, Oct 9 2026. Only layout/scale is touched here: no gameplay, no remotes, no colours.
-- Everything is idempotent and re-applied whenever a GUI (re)appears or the screen changes.

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")

local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local function find(guiName, ...)
	local g = DP.gui(pg, guiName)
	if not g then return nil end
	local cur = g
	for _, n in ipairs({...}) do
		cur = cur and cur:FindFirstChild(n)
	end
	return cur, g
end

-- screen-space Y (0 = very top of the screen) -> offset inside a ScreenGui
local function screenYToLocal(g, y)
	return y - DP.TopInset - g.AbsolutePosition.Y
end

local function setInsets(g)
	if g and g:IsA("ScreenGui") then
		-- keep HUDs out of the notch / home bar (top bar area stays usable)
		pcall(function() g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
	end
end

-- remember a property's design value the first time we see it
local function base(obj, prop)
	local key = "DP_Base_" .. prop
	local v = obj:GetAttribute(key)
	if v == nil then
		v = obj[prop]
		obj:SetAttribute(key, v)
	end
	return v
end

-- ======================================================================
-- 1) TOUCH CLUSTER: item + ability buttons arranged around Roblox's jump
-- ======================================================================
local function layoutTouch()
	local itemBtn, csGui = find("ControlSystem", "TouchItemButton")
	local itemHint = find("ControlSystem", "MobileItemHint")
	local abil, kaGui = find("KitAbilityUI", "AbilityBtn")
	local tip = find("KitAbilityUI", "Tooltip")

	-- keyboard shortcut hints (v11): the "Q" key cap on the ability button and an "F1" cap beside the "?" help
	-- button only show for keyboard players (they mean nothing on touch or a controller)
	do
		local U = game:GetService("UserInputService")
		local showKeys = U.KeyboardEnabled and not DP.IsTouch and not DP.IsConsole
		if abil then
			for _, c in ipairs(abil:GetChildren()) do
				if c:IsA("TextLabel") and c.Text == "Q" then c.Visible = showKeys end
			end
		end
		local helpBtn = find("ControlSystem", "HelpButton")
		if helpBtn then
			local cap = helpBtn:FindFirstChild("DP_KeyHint")
			if not cap then
				cap = Instance.new("TextLabel")
				cap.Name = "DP_KeyHint"
				cap.AnchorPoint = Vector2.new(1, 0.5)
				cap.Position = UDim2.new(0, -5, 0.5, 0)
				cap.Size = UDim2.fromOffset(24, 16)
				cap.BackgroundColor3 = Color3.fromRGB(30, 35, 50)
				cap.BackgroundTransparency = 0.25
				cap.Font = Enum.Font.FredokaOne
				cap.Text = "F1"
				cap.TextSize = 12
				cap.TextColor3 = Color3.new(1, 1, 1)
				local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 5); cr.Parent = cap
				cap.Parent = helpBtn
			end
			cap.Visible = showKeys
		end
	end

	if not DP.IsTouch then
		-- restore PC/console design positions (and enlarge for console)
		if abil then
			local bs = base(abil, "Size")
			local k = DP.IsConsole and DP.HudScale or 1
			abil.Size = UDim2.fromOffset(bs.X.Offset * k, bs.Y.Offset * k)
			abil.Position = base(abil, "Position")
			abil.AnchorPoint = base(abil, "AnchorPoint")
			local ic = abil:FindFirstChild("Icon") or abil:FindFirstChildWhichIsA("TextLabel")
			if ic then ic.TextSize = math.floor(base(ic, "TextSize") * k) end
		end
		if tip then
			tip.Position = base(tip, "Position")
			tip.AnchorPoint = base(tip, "AnchorPoint")
		end
		return
	end

	local jp, js = DP.jumpRect()
	local t = DP.TouchSize
	local gap = DP.IsPhone and 8 or 12

	if itemBtn and csGui then
		local p = DP.toLocal(csGui, Vector2.new(jp.X - gap - t, jp.Y + js.Y - t))
		itemBtn.AnchorPoint = Vector2.new(0.5, 0.5)
		itemBtn.Position = UDim2.fromOffset(p.X + t / 2, p.Y + t / 2)
		itemBtn.Size = UDim2.fromOffset(t, t)
		itemBtn:SetAttribute("DP_Size", UDim2.fromOffset(t, t))
		if itemHint then
			itemHint.AnchorPoint = Vector2.new(0.5, 1)
			itemHint.Position = UDim2.fromOffset(p.X + t / 2, p.Y - 2)
			itemHint.Size = UDim2.fromOffset(math.max(t, 70), 16)
		end
	end
	if abil and kaGui then
		base(abil, "Size"); base(abil, "Position"); base(abil, "AnchorPoint")
		local p = DP.toLocal(kaGui, Vector2.new(jp.X + js.X / 2 - t / 2, jp.Y - gap - t))
		abil.AnchorPoint = Vector2.new(0.5, 0.5)
		abil.Position = UDim2.fromOffset(p.X + t / 2, p.Y + t / 2)
		abil.Size = UDim2.fromOffset(t, t)
		local ic = abil:FindFirstChild("Icon") or abil:FindFirstChildWhichIsA("TextLabel")
		if ic then ic.TextSize = math.floor(base(ic, "TextSize") * t / 68) end
		if tip then
			base(tip, "Position"); base(tip, "AnchorPoint")
			tip.AnchorPoint = Vector2.new(1, 1)
			tip.Position = UDim2.fromOffset(p.X + t, p.Y - 6)
		end
	end
end

-- ======================================================================
-- 2) IN-ROUND HUD (RoundUI)
-- ======================================================================
local function layoutRound()
	local g = DP.gui(pg, "RoundUI")
	if not g then return end
	setInsets(g)
	local s = DP.HudScale

	local status = g:FindFirstChild("MatchStatusContainer")
	if status then DP.hud(status) end
	local shadow = g:FindFirstChild("BannerShadow")
	if shadow then DP.hud(shadow, DP.IsPhone and 0.85 or 1) end

	local feed = g:FindFirstChild("KillFeedContainer")
	if feed then
		DP.hud(feed)
		-- start below the "?" help button (it lives at the same top-right corner)
		feed.Position = UDim2.new(1, -20, 0, 62)
		local h = 300
		if DP.IsTouch then
			-- stop above the ability button
			local jp, js = DP.jumpRect()
			local abilityTopAbs = jp.Y - (DP.IsPhone and 8 or 12) - DP.TouchSize
			local feedTopAbs = g.AbsolutePosition.Y + 62
			h = math.clamp((abilityTopAbs - 10 - feedTopAbs) / s, 100, 300)
		end
		feed.Size = UDim2.new(0, 320, 0, h)
	end

	local water = g:FindFirstChild("WaterLevelBar")
	if water then
		local x = DP.IsConsole and 48 or 24
		if DP.IsTouch then
			-- between Roblox's top bar and the thumbstick (its label hangs ~26pt below the bar)
			local top = DP.TopInset + 8
			local bottom = DP.Viewport.Y - DP.Safe.Bottom - (DP.IsPhone and 140 or 240) - 26
			local sw = math.min(DP.HudScale, math.max(0.4, (bottom - top) / 240))
			DP.hud(water, sw / DP.HudScale)
			-- its label is 70pt wider than the bar (centred), keep that on screen too
			x = math.max(x, math.ceil(36 * sw) + 4 - DP.Safe.Left)
			water.AnchorPoint = Vector2.new(0, 0.5)
			water.Position = UDim2.new(0, x, 0, screenYToLocal(g, (top + bottom) / 2))
		else
			DP.hud(water)
			water.AnchorPoint = Vector2.new(0, 0.5)
			water.Position = UDim2.new(0, x, 0.5, 0)
		end
	end
end

-- ======================================================================
-- 3) HOTBAR (BackpackHUD) + meters (KitAbilityUI) + hint bars (ControlSystem)
-- ======================================================================
local function layoutBottom()
	local s = DP.HudScale
	local bp = DP.gui(pg, "BackpackHUD")
	if bp then
		setInsets(bp)
		local hot = bp:FindFirstChild("Hotbar")
		if hot then DP.hud(hot) end
		local tog = bp:FindFirstChild("Toggle")
		if tog then tog.Position = UDim2.new(0.5, 0, 1, -math.floor(80 * s)) end
		local ov = bp:FindFirstChild("Overflow")
		if ov then
			ov.Position = UDim2.new(0.5, 0, 1, -math.floor(96 * s))
			ov:SetAttribute("DP_Scale", math.min(s, DP.panelFactor(460, 300 + 96)))
		end
	end

	local ka = DP.gui(pg, "KitAbilityUI")
	if ka then
		setInsets(ka)
		for _, n in ipairs({"WaterMeter", "AirMeter"}) do
			local m = ka:FindFirstChild(n)
			if m then
				DP.hud(m)
				m.Position = UDim2.new(0.5, 0, 1, -(math.floor(80 * s) + 18)) -- sits right on top of the hotbar toggle
			end
		end
	end

	local cs = DP.gui(pg, "ControlSystem")
	if cs then
		setInsets(cs)
		local gh = cs:FindFirstChild("GamepadHints")
		if gh then
			DP.hud(gh)
			-- bottom-left corner so it never sits on the hotbar
			gh.AnchorPoint = Vector2.new(0, 1)
			gh.Position = UDim2.new(0, DP.IsConsole and 48 or 20, 1, DP.IsConsole and -40 or -20)
		end
		local dh = cs:FindFirstChild("DesktopHints")
		if dh then
			DP.hud(dh)
			dh.AnchorPoint = Vector2.new(0, 1)
			dh.Position = UDim2.new(0, 20, 1, -20)
		end
		local help = cs:FindFirstChild("HelpPanel")
		if help then
			local sc = help:FindFirstChild("DeviceScale") or Instance.new("UIScale")
			sc.Name = "DeviceScale"
			sc.Scale = math.min(DP.IsConsole and 1.3 or 1, DP.panelFactor(340, 230))
			sc.Parent = help
		end
	end

	local sp = DP.gui(pg, "SpectateGUI")
	if sp then
		setInsets(sp)
		local main = sp:FindFirstChild("Main")
		if main then DP.hud(main) end
	end
end

-- ======================================================================
-- 4) LOBBY HUD (HUD ScreenGui: icon grid + currency)
-- ======================================================================
local function layoutLobby()
	local hud = DP.gui(pg, "HUD")
	if not hud then return end
	local icons = hud:FindFirstChild("Icons")
	local cur = hud:FindFirstChild("CurrencyContainer")
	if not icons then return end

	local panels = {}
	local spect = icons:FindFirstChild("SpectateIconPanel")
	for _, c in ipairs(icons:GetChildren()) do
		if c:IsA("GuiObject") and c ~= spect then
			base(c, "Position")
			table.insert(panels, c)
		end
	end
	-- stable order: design rows then columns
	table.sort(panels, function(a, b)
		local pa, pb = base(a, "Position"), base(b, "Position")
		if pa.Y.Offset ~= pb.Y.Offset then return pa.Y.Offset < pb.Y.Offset end
		return pa.X.Offset < pb.X.Offset
	end)
	if spect then base(spect, "Position") end
	base(icons, "Size"); base(icons, "Position")

	local x0 = DP.IsConsole and 48 or 20
	local s = DP.HudScale
	if DP.IsPhone then
		-- phone: 3 x 2 grid (+ spectate row) so the column fits between the top bar and the thumbstick
		for i, p in ipairs(panels) do
			local k = i - 1
			p.Position = UDim2.fromOffset((k % 3) * 80, math.floor(k / 3) * 80)
		end
		if spect then spect.Position = UDim2.fromOffset(0, 170) end
		icons.Size = UDim2.fromOffset(240, 220)
		-- v52: start below Roblox's own top-bar buttons. The HUD uses DeviceSafeInsets (its y 0 is the top of the safe area,
		-- the top-bar row included), so the screen -> local conversion must not subtract the top-bar inset a second time
		-- (before v52 the grid sat ~58 px too high and its top row ran into Roblox's menu/chat pill in landscape).
		local tbBottom = DP.TopInset
		pcall(function()
			local r = GuiService.TopbarInset
			if r and r.Height > 0 then tbBottom = math.max(tbBottom, r.Max.Y) end
		end)
		local top = tbBottom + 8
		local bottom = DP.Viewport.Y - DP.Safe.Bottom - 130 -- thumbstick zone
		s = math.min(s, (bottom - top) / 220)
		icons.AnchorPoint = Vector2.new(0, 0.5)
		local safeTop = math.max(0, hud.AbsolutePosition.Y)
		icons.Position = UDim2.new(0, x0, 0, (top + bottom) / 2 - safeTop)
		DP.hud(icons, s / DP.HudScale)
		if cur then
			-- currency moves to the top-right of the top bar row
			DP.hud(cur, 0.55 / DP.HudScale)
			cur.AnchorPoint = Vector2.new(1, 0)
			cur.Position = UDim2.new(1, -60, 0, 8)
		end
	else
		for _, p in ipairs(panels) do p.Position = base(p, "Position") end
		if spect then spect.Position = base(spect, "Position") end
		icons.Size = base(icons, "Size")
		icons.AnchorPoint = Vector2.new(0, 0.5)
		local bottomReserve = DP.IsTablet and 240 or 0
		local top = DP.TopInset + 8
		local availH = DP.Viewport.Y - top - DP.Safe.Bottom - bottomReserve
		local stackH = 70 + 10 + 320
		s = math.min(s, availH / stackH)
		DP.hud(icons, s / DP.HudScale)
		-- centre the whole stack (currency + icons) in the free space
		local centerY = screenYToLocal(hud, top + availH / 2 + (80 * s) / 2)
		if not DP.IsTablet and availH >= stackH * s + 120 then
			icons.Position = base(icons, "Position") -- PC / console: original spot
			centerY = nil
		else
			icons.Position = UDim2.new(0, x0, 0, centerY)
		end
		icons.Position = UDim2.new(icons.Position.X.Scale, x0, icons.Position.Y.Scale, icons.Position.Y.Offset)
		if cur then
			DP.hud(cur, s / DP.HudScale)
			cur.AnchorPoint = Vector2.new(0, 1)
			if centerY then
				cur.Position = UDim2.new(0, x0, 0, centerY - 160 * s - 10)
			else
				cur.Position = UDim2.new(0, x0, 0.5, -160 * s - 10)
			end
		end
	end
end

-- ======================================================================
-- 4b) TOP BAR (v50, Tab Oct 10 2026): the 3 top-left buttons (Daily / Index / Free Rolls), the cash box and the "?"
-- help button never overlap. Same area as before: the strip starts where Roblox's own top-bar buttons end
-- (GuiService.TopbarInset when the engine reports it, else the design x 214), one even row, 8 px gaps.
-- On a narrow screen (portrait phone) the cash box drops to a second row under the "?" instead of sliding
-- under the icons, and if the strip itself would reach the "?" it moves to a second row too.
-- ======================================================================
local function layoutTopBar()
	local hud = DP.gui(pg, "HUD")
	if not hud then return end
	local btns = {}
	for _, n in ipairs({ "DailyRewardsButton", "IndexButton", "Icon" }) do
		local b = hud:FindFirstChild(n)
		if b and b:IsA("GuiObject") then table.insert(btns, b) end
	end
	local hudX, hudW = hud.AbsolutePosition.X, hud.AbsoluteSize.X
	if hudW < 50 then hudW = DP.Viewport.X end
	local T = DP.IsPhone and 44 or 48
	local GAP = 8
	local stripW = #btns * T + math.max(0, #btns - 1) * GAP
	local startX = 214
	pcall(function()
		local r = GuiService.TopbarInset
		if r and r.Width > 0 and r.Max.X > r.Min.X then startX = math.max(8, math.floor(r.Min.X - hudX + 6)) end
	end)
	-- the "?" help button's left edge (same insets as the HUD), else the design spot
	local helpL = hudW - 20 - 34
	local help = find("ControlSystem", "HelpButton")
	if help and help.AbsoluteSize.X > 0 then
		-- same insets as the HUD: its left edge from its own anchor/offset
		helpL = math.min(helpL, help.Position.X.Scale * hudW + help.Position.X.Offset - help.AnchorPoint.X * help.AbsoluteSize.X)
	end
	local rowY = 8
	local row2 = DP.TopInset + 8 -- first free line under Roblox's top bar
	-- never on top of the button grid (on a landscape phone the grid reaches up into the top bar row)
	local icons = hud:FindFirstChild("Icons")
	if icons and icons.AbsoluteSize.X > 0 then
		-- local coords from the grid's own Position (a DeviceSafeInsets gui can report its AbsolutePosition one-sided)
		local hudH = hud.AbsoluteSize.Y > 50 and hud.AbsoluteSize.Y or DP.Viewport.Y
		local gs = icons.AbsoluteSize
		local gx = icons.Position.X.Scale * hudW + icons.Position.X.Offset - icons.AnchorPoint.X * gs.X
		local gy = icons.Position.Y.Scale * hudH + icons.Position.Y.Offset - icons.AnchorPoint.Y * gs.Y
		local gR, gB = gx + gs.X, gy + gs.Y
		if gy < rowY + T and gB > rowY and startX < gR + GAP then startX = math.ceil(gR + GAP) end
	end
	local x, y = startX, rowY
	if startX + stripW + GAP > helpL then
		x, y = 8, row2 -- strip doesn't fit beside the "?": second row, left
	end
	for i, b in ipairs(btns) do
		b.AnchorPoint = Vector2.new(0, 0)
		b.Size = UDim2.fromOffset(T, T)
		b.Position = UDim2.fromOffset(x + (i - 1) * (T + GAP), y)
	end
	-- v53: the "?" sits on the same line as the strip (centred on it), never on top of Free Rolls
	if help and help.AbsoluteSize.X > 0 and y == rowY then
		local hs = help.AbsoluteSize.Y
		help.Position = UDim2.new(help.Position.X.Scale, help.Position.X.Offset, 0, math.floor(rowY + (T - hs) / 2 + 0.5) + math.floor(help.AnchorPoint.Y * hs))
	end
	-- phone: the cash box lives in the top bar; put it where it can't sit under the strip or the "?"
	local cur = hud:FindFirstChild("CurrencyContainer")
	if cur and DP.IsPhone then
		local k = 0.55
		local cw = 220 * k
		local stripR = (y == rowY) and (x + stripW) or startX -- never left of Roblox's own top-bar buttons
		cur.AnchorPoint = Vector2.new(1, 0)
		if stripR + 12 + cw <= helpL - 6 then
			cur.Position = UDim2.new(1, -(hudW - helpL) - 6, 0, 8) -- same row, just left of the "?"
		else
			local belowY = math.max(row2, y + T + 10) -- under the "?" (and under the strip if it moved down)
			if y ~= rowY then belowY = y end -- strip on row 2 at the left; cash on row 2 at the right
			cur.Position = UDim2.new(1, -20, 0, belowY)
		end
	end
end

-- ======================================================================
-- 5) STATIC PANELS that are not code-built
-- ======================================================================
local function layoutStaticPanels()
	local holder = find("SettingsGUI", "Holder")
	if holder then
		local sc = holder:FindFirstChild("DeviceScale") or Instance.new("UIScale")
		sc.Name = "DeviceScale"
		-- v9: on phones the settings list (it scrolls) gets a shorter window at ~0.9 scale instead of
		-- shrinking the whole 583x583 window to ~0.5. Shadow/glow frames follow the height.
		local fit, H = DP.panelFit(583, 583, 330)
		holder.Size = UDim2.fromOffset(583, H)
		local shadow = holder:FindFirstChild("Frame_ShadowPng")
		if shadow then shadow.Size = UDim2.fromOffset(583, H - 28) end
		local glow = holder:FindFirstChild("Glow")
		if glow then glow.Size = UDim2.fromOffset(583, H) end
		-- bigger close hit target on touch and console (was 30x30)
		local close = holder:FindFirstChild("CloseButton")
		if close and close:IsA("GuiButton") then
			local cs = (DP.IsTouch or DP.IsConsole) and 42 or 30
			close.Size = UDim2.fromOffset(cs, cs)
		end
		sc.Scale = fit
		sc.Parent = holder
		holder.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(H, sc.Scale, holder.Parent))
	end
	local like = find("BrainrotUI", "LikeFrame")
	if like then setInsets(like.Parent) end
end

-- ======================================================================
local function applyAll()
	for _, f in ipairs({layoutTouch, layoutRound, layoutBottom, layoutLobby, layoutTopBar, layoutStaticPanels}) do
		local ok, err = pcall(f)
		if not ok then warn("[DeviceLayout] " .. tostring(err)) end
	end
end

local queued = false
local function queue()
	if queued then return end
	queued = true
	task.delay(0.15, function()
		queued = false
		applyAll()
	end)
end

DP.Changed:Connect(queue)
pg.ChildAdded:Connect(function(c)
	queue()
	-- Roblox's touch controls: follow the real jump button
	if c.Name == "TouchGui" then
		task.delay(0.5, queue)
		c.DescendantAdded:Connect(function(d)
			if d.Name == "JumpButton" and d:IsA("GuiObject") then
				d:GetPropertyChangedSignal("AbsolutePosition"):Connect(queue)
				d:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue)
				d:GetPropertyChangedSignal("Visible"):Connect(queue)
				queue()
			end
		end)
	end
end)
local tg = pg:FindFirstChild("TouchGui")
if tg then
	local jb = tg:FindFirstChild("JumpButton", true)
	if jb and jb:IsA("GuiObject") then
		jb:GetPropertyChangedSignal("AbsolutePosition"):Connect(queue)
		jb:GetPropertyChangedSignal("AbsoluteSize"):Connect(queue)
		jb:GetPropertyChangedSignal("Visible"):Connect(queue)
	end
end
player.CharacterAdded:Connect(function() task.delay(1, queue) end)

-- console: gamepad selection lands inside a menu when it opens
local menuNames = {"DailyRewardsGUI", "ShopGui", "BlessingsGUI", "BattlePassUI", "IndexGUI", "InventoryGUI", "SettingsGUI", "RollUI", "BrainrotUI"}
-- ===== CONSOLE / GAMEPAD (v11) =====
-- B closes the top open menu (the builder's own animated close when it listens for the DP_Close attribute,
-- otherwise Enabled = false, which is what every one of these menus' X buttons ends with), LB/RB page the menu's
-- main scrolling list and move the selection into the new page, a bold selection outline, a button-prompt
-- strip at the bottom while a menu is open, and selection goes back to the HUD icon that opened the menu.
local UIS = game:GetService("UserInputService")
local closable = {"DailyRewardsGUI", "RollUI", "ShopGui", "BlessingsGUI", "BattlePassUI", "IndexGUI", "InventoryGUI", "SettingsGUI", "BrainrotUI"}
local function padActive()
	if DP.IsConsole then return true end
	if not UIS.GamepadEnabled then return false end
	local last = UIS:GetLastInputType()
	return last ~= nil and tostring(last):find("Gamepad") ~= nil
end
local function topMenu()
	local best
	for _, n in ipairs(closable) do
		local g = DP.gui(pg, n)
		if g and g.Enabled then
			if not best or g.DisplayOrder > best.DisplayOrder then best = g end
		end
	end
	return best
end

-- selection outline: white 4pt rounded ring with a thin dark inner ring so it reads on light and dark panels
local selRing = Instance.new("Frame")
selRing.Name = "DP_SelectionRing"
selRing.BackgroundTransparency = 1
selRing.Size = UDim2.new(1, 10, 1, 10)
selRing.Position = UDim2.fromOffset(-5, -5)
do
	local st = Instance.new("UIStroke"); st.Thickness = 4; st.Color = Color3.new(1, 1, 1); st.Parent = selRing
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 14); cr.Parent = selRing
	local inner = Instance.new("Frame")
	inner.BackgroundTransparency = 1; inner.Size = UDim2.new(1, -8, 1, -8); inner.Position = UDim2.fromOffset(4, 4)
	local st2 = Instance.new("UIStroke"); st2.Thickness = 2; st2.Color = Color3.new(0, 0, 0); st2.Transparency = 0.35; st2.Parent = inner
	local cr2 = Instance.new("UICorner"); cr2.CornerRadius = UDim.new(0, 10); cr2.Parent = inner
	inner.Parent = selRing
end
pcall(function() pg.SelectionImageObject = selRing end)

-- button-prompt strip (platform glyphs from UserInputService:GetImageForKeyCode, text fallback)
local hintGui = Instance.new("ScreenGui")
hintGui.Name = "DP_GamepadMenuHints"
hintGui.ResetOnSpawn = false
hintGui.IgnoreGuiInset = true
hintGui.DisplayOrder = 400
pcall(function() hintGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
hintGui.Enabled = false
hintGui.Parent = pg
local hintBar = Instance.new("Frame")
hintBar.Name = "Bar"
hintBar.AnchorPoint = Vector2.new(0.5, 1)
hintBar.Position = UDim2.new(0.5, 0, 1, -12)
hintBar.Size = UDim2.fromOffset(0, 44)
hintBar.AutomaticSize = Enum.AutomaticSize.X
hintBar.BackgroundColor3 = Color3.fromRGB(15, 17, 26)
hintBar.BackgroundTransparency = 0.2
hintBar.Parent = hintGui
do
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 14); cr.Parent = hintBar
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.new(0, 0, 0); st.Parent = hintBar
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 14); pad.PaddingRight = UDim.new(0, 14); pad.Parent = hintBar
	local ll = Instance.new("UIListLayout"); ll.FillDirection = Enum.FillDirection.Horizontal
	ll.VerticalAlignment = Enum.VerticalAlignment.Center; ll.Padding = UDim.new(0, 18); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = hintBar
end
local function hintItem(order, keys, text)
	local item = Instance.new("Frame")
	item.Name = "Hint" .. order
	item.LayoutOrder = order
	item.BackgroundTransparency = 1
	item.Size = UDim2.fromOffset(0, 32)
	item.AutomaticSize = Enum.AutomaticSize.X
	local ll = Instance.new("UIListLayout"); ll.FillDirection = Enum.FillDirection.Horizontal
	ll.VerticalAlignment = Enum.VerticalAlignment.Center; ll.Padding = UDim.new(0, 6); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = item
	for i, kc in ipairs(keys) do
		local img = ""
		pcall(function() img = UIS:GetImageForKeyCode(kc) end)
		if img ~= nil and img ~= "" then
			local il = Instance.new("ImageLabel")
			il.BackgroundTransparency = 1; il.Size = UDim2.fromOffset(30, 30); il.Image = img; il.LayoutOrder = i; il.Parent = item
		else
			local tl = Instance.new("TextLabel")
			tl.BackgroundColor3 = Color3.new(1, 1, 1); tl.BackgroundTransparency = 0.85; tl.Size = UDim2.fromOffset(0, 28)
			tl.AutomaticSize = Enum.AutomaticSize.X; tl.Font = Enum.Font.FredokaOne; tl.TextSize = 18
			tl.TextColor3 = Color3.new(1, 1, 1); tl.Text = " " .. kc.Name:gsub("^Button", "") .. " "; tl.LayoutOrder = i; tl.Parent = item
			local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 8); cr.Parent = tl
		end
	end
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Size = UDim2.fromOffset(0, 30); t.AutomaticSize = Enum.AutomaticSize.X
	t.Font = Enum.Font.FredokaOne; t.TextSize = 20; t.TextColor3 = Color3.new(1, 1, 1); t.Text = text; t.LayoutOrder = 10
	t.Parent = item
	item.Parent = hintBar
	return item
end
hintItem(1, {Enum.KeyCode.ButtonA}, "Select")
hintItem(2, {Enum.KeyCode.ButtonB}, "Close")
local pageHint = hintItem(3, {Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1}, "Scroll")
DP.hud(hintBar)

-- the biggest scrolling list in a menu that actually has more to show
local function mainScroll(g)
	local best, bestArea = nil, 0
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("ScrollingFrame") and d.Visible and d.AbsoluteSize.X > 40 and d.AbsoluteSize.Y > 40 then
			local more = d.AbsoluteCanvasSize.X > d.AbsoluteWindowSize.X + 4 or d.AbsoluteCanvasSize.Y > d.AbsoluteWindowSize.Y + 4
			local area = d.AbsoluteSize.X * d.AbsoluteSize.Y
			if more and area > bestArea then best, bestArea = d, area end
		end
	end
	return best
end

local function refreshHints()
	local g = topMenu()
	hintGui.Enabled = (g ~= nil) and padActive()
	hintBar.Position = UDim2.new(0.5, 0, 1, -(DP.IsConsole and 40 or 12))
	if hintGui.Enabled then pageHint.Visible = mainScroll(g) ~= nil end
end

local function pageMenu(dir)
	local g = topMenu()
	if not g then return end
	local sf = mainScroll(g)
	if not sf then return end
	local horiz = sf.AbsoluteCanvasSize.X > sf.AbsoluteWindowSize.X + 4
	local cp = sf.CanvasPosition
	if horiz then
		local maxX = math.max(0, sf.AbsoluteCanvasSize.X - sf.AbsoluteWindowSize.X)
		sf.CanvasPosition = Vector2.new(math.clamp(cp.X + dir * sf.AbsoluteWindowSize.X * 0.8, 0, maxX), cp.Y)
	else
		local maxY = math.max(0, sf.AbsoluteCanvasSize.Y - sf.AbsoluteWindowSize.Y)
		sf.CanvasPosition = Vector2.new(cp.X, math.clamp(cp.Y + dir * sf.AbsoluteWindowSize.Y * 0.8, 0, maxY))
	end
	task.spawn(function()
		task.wait() -- let AbsolutePositions update
		local p0, s0 = sf.AbsolutePosition, sf.AbsoluteSize
		local cur = GuiService.SelectedObject
		local ref = cur and (cur.AbsolutePosition + cur.AbsoluteSize / 2) or (p0 + s0 / 2)
		local best, bestD = nil, math.huge
		for _, d in ipairs(sf:GetDescendants()) do
			if d:IsA("GuiButton") and d.Visible and d.Selectable and d.AbsoluteSize.X > 8 then
				local c = d.AbsolutePosition + d.AbsoluteSize / 2
				if c.X >= p0.X and c.X <= p0.X + s0.X and c.Y >= p0.Y and c.Y <= p0.Y + s0.Y then
					local dd = horiz and math.abs(c.Y - ref.Y) * 4 + (dir > 0 and c.X or -c.X) or math.abs(c.X - ref.X) * 4 + (dir > 0 and c.Y or -c.Y)
					if dd < bestD then best, bestD = d, dd end
				end
			end
		end
		if best then pcall(function() GuiService.SelectedObject = best end) end
	end)
end

UIS.InputBegan:Connect(function(input)
	local g = topMenu()
	if not g then return end
	if input.KeyCode == Enum.KeyCode.ButtonB then
		if g:GetAttribute("DP_CloseHook") then
			g:SetAttribute("DP_Close", (g:GetAttribute("DP_Close") or 0) + 1)
		else
			g.Enabled = false
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
		pageMenu(1)
	elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
		pageMenu(-1)
	end
end)
UIS.LastInputTypeChanged:Connect(refreshHints)

local function prepButtons(g)
	-- the full-screen dim backdrop must never take gamepad selection (A on it would close the menu)
	for _, d in ipairs(g:GetDescendants()) do
		if d:IsA("GuiButton") and d.Name == "Backdrop" then d.Selectable = false end
	end
end

local function hookMenu(g)
	if not g:IsA("ScreenGui") or g:GetAttribute("DP_MenuHooked") then return end
	g:SetAttribute("DP_MenuHooked", true)
	local opener = nil
	prepButtons(g)
	g.DescendantAdded:Connect(function(d)
		if d:IsA("GuiButton") and d.Name == "Backdrop" then d.Selectable = false end
	end)
	g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if g.Enabled then
			local cur = GuiService.SelectedObject
			opener = (cur and not cur:IsDescendantOf(g)) and cur or nil
			DP.selectFirst(g)
		else
			DP.clearSelectionIn(g)
			-- console: hand selection back to the HUD icon that opened this menu
			if opener and padActive() and GuiService.SelectedObject == nil then
				local o = opener
				task.defer(function()
					if o.Parent and o.Visible and o:IsDescendantOf(pg) then pcall(function() GuiService.SelectedObject = o end) end
				end)
			end
			opener = nil
		end
		refreshHints()
	end)
end
for _, n in ipairs(menuNames) do
	local g = DP.gui(pg, n)
	if g then hookMenu(g) end
end
pg.ChildAdded:Connect(function(c)
	if table.find(menuNames, c.Name) then hookMenu(c) end
end)

applyAll()
task.delay(1, applyAll)
task.delay(3, applyAll)
