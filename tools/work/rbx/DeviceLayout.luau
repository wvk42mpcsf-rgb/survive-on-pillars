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
	local g = pg:FindFirstChild(guiName)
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
	local g = pg:FindFirstChild("RoundUI")
	if not g then return end
	setInsets(g)
	local s = DP.HudScale

	local status = g:FindFirstChild("MatchStatusContainer")
	if status then DP.hud(status) end
	local shadow = g:FindFirstChild("BannerShadow")
	if shadow then DP.hud(shadow) end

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
		DP.hud(water)
		-- keep it above the thumbstick on touch screens
		local dy = 0
		if DP.IsPhone then dy = -45 elseif DP.IsTablet then dy = -60 end
		water.Position = UDim2.new(0, DP.IsConsole and 48 or 24, 0.5, dy)
	end
end

-- ======================================================================
-- 3) HOTBAR (BackpackHUD) + meters (KitAbilityUI) + hint bars (ControlSystem)
-- ======================================================================
local function layoutBottom()
	local s = DP.HudScale
	local bp = pg:FindFirstChild("BackpackHUD")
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

	local ka = pg:FindFirstChild("KitAbilityUI")
	if ka then
		setInsets(ka)
		for _, n in ipairs({"WaterMeter", "AirMeter"}) do
			local m = ka:FindFirstChild(n)
			if m then
				DP.hud(m)
				m.Position = UDim2.new(0.5, 0, 1, -math.floor(98 * s))
			end
		end
	end

	local cs = pg:FindFirstChild("ControlSystem")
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

	local sp = pg:FindFirstChild("SpectateGUI")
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
	local hud = pg:FindFirstChild("HUD")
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
		local top = DP.TopInset + 8
		local bottom = DP.Viewport.Y - DP.Safe.Bottom - 130 -- thumbstick zone
		s = math.min(s, (bottom - top) / 220)
		icons.AnchorPoint = Vector2.new(0, 0.5)
		icons.Position = UDim2.new(0, x0, 0, screenYToLocal(hud, (top + bottom) / 2))
		DP.hud(icons, s / DP.HudScale)
		if cur then
			-- currency moves to the top-right of the top bar row
			DP.hud(cur, 0.62 / DP.HudScale)
			cur.AnchorPoint = Vector2.new(1, 0)
			cur.Position = UDim2.new(1, -64, 0, 8)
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
-- 5) STATIC PANELS that are not code-built
-- ======================================================================
local function layoutStaticPanels()
	local holder = find("SettingsGUI", "Holder")
	if holder then
		local sc = holder:FindFirstChild("DeviceScale") or Instance.new("UIScale")
		sc.Name = "DeviceScale"
		sc.Scale = DP.panelFactor(583, 583)
		sc.Parent = holder
		holder.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(583, sc.Scale))
	end
	local like = find("BrainrotUI", "LikeFrame")
	if like then setInsets(like.Parent) end
end

-- ======================================================================
local function applyAll()
	for _, f in ipairs({layoutTouch, layoutRound, layoutBottom, layoutLobby, layoutStaticPanels}) do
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
local menuNames = {"ShopGui", "BlessingsGUI", "BattlePassUI", "IndexGUI", "InventoryGUI", "SettingsGUI", "RollUI", "BrainrotUI"}
local function hookMenu(g)
	if not g:IsA("ScreenGui") or g:GetAttribute("DP_MenuHooked") then return end
	g:SetAttribute("DP_MenuHooked", true)
	g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if g.Enabled then DP.selectFirst(g) else DP.clearSelectionIn(g) end
	end)
end
for _, n in ipairs(menuNames) do
	local g = pg:FindFirstChild(n)
	if g then hookMenu(g) end
end
pg.ChildAdded:Connect(function(c)
	if table.find(menuNames, c.Name) then hookMenu(c) end
end)

applyAll()
task.delay(1, applyAll)
task.delay(3, applyAll)
