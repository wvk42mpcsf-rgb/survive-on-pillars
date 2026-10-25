--!nocheck
-- DeviceProfile (ReplicatedStorage) — ONE place that decides how the UI adapts to the device.
-- Added by Tab, Oct 9 2026. See the notes at the bottom of this file for the pattern.
--
--   local DP = require(game.ReplicatedStorage:WaitForChild("DeviceProfile"))
--   DP.Device            "Phone" | "Tablet" | "Desktop" | "Console"
--   DP.IsTouch, DP.IsGamepad, DP.IsConsole, DP.IsPhone, DP.IsTablet
--   DP.Viewport          Vector2 (points)
--   DP.HudScale          scale for HUD widgets designed at PC size (phone ~0.7, iPad ~0.95, PC 1, console 1.2)
--   DP.TouchSize         side of a touch button in points (phone 60, tablet 78)
--   DP.Safe              {Left, Top, Right, Bottom} device safe-area insets (notch / home bar)
--   DP.TopInset          height of Roblox's top bar
--   DP.Changed           :Connect(fn) — fires (debounced) when the viewport / input mode changes
--   DP.onChange(fn)      calls fn now and on every change; returns the connection
--   DP.hud(obj, mul)     puts a "DeviceScale" UIScale on a NON-button Frame and keeps it = HudScale*mul
--   DP.panelFactor(w,h)  factor to multiply a centred panel's UIScale by so a w x h panel fits on screen
--   DP.panelOffsetY(h,s) vertical offset that keeps a centred panel of height h*s below the top bar
--   DP.jumpRect()        absolute pos,size of Roblox's touch jump button (or a good estimate)
--   DP.toLocal(gui, v)   converts an AbsolutePosition into a ScreenGui-local offset
--   DP.selectFirst(root) console: put gamepad selection on the first visible button under root

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local DP = {}

local changedEvent = Instance.new("BindableEvent")
DP.Changed = changedEvent.Event

DP.Device = "Desktop"
DP.IsTouch = false
DP.IsGamepad = false
DP.IsConsole = false
DP.IsPhone = false
DP.IsTablet = false
DP.Viewport = Vector2.new(1920, 1080)
DP.HudScale = 1
DP.PanelBoost = 1
DP.TouchSize = 72
DP.Margin = 16
DP.TopInset = 58
DP.Safe = {Left = 0, Top = 0, Right = 0, Bottom = 0}

local function clamp(x, a, b) if x < a then return a elseif x > b then return b end return x end
DP.clamp = clamp

-- probes: two invisible ScreenGuis tell us where the notch / home bar / top bar are
local probeNone, probeSafe
local function makeProbes()
	if not RunService:IsClient() then return end
	local lp = Players.LocalPlayer
	if not lp then return end
	local pg = lp:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	if probeNone and probeNone.Parent then return end
	local function mk(name, insets)
		local g = Instance.new("ScreenGui")
		g.Name = name
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		pcall(function() g.ScreenInsets = insets end)
		g.Enabled = true
		g.DisplayOrder = -100
		g.Parent = pg
		return g
	end
	probeNone = mk("DP_ProbeFull", Enum.ScreenInsets.None)
	probeSafe = mk("DP_ProbeSafe", Enum.ScreenInsets.DeviceSafeInsets)
	probeNone:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() DP._schedule() end)
	probeSafe:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() DP._schedule() end)
end

local function readSafe()
	local s = {Left = 0, Top = 0, Right = 0, Bottom = 0}
	if probeNone and probeSafe then
		local ok = pcall(function()
			local p0, s0 = probeNone.AbsolutePosition, probeNone.AbsoluteSize
			local p1, s1 = probeSafe.AbsolutePosition, probeSafe.AbsoluteSize
			if s0.X > 2 and s1.X > 2 then
				s.Left = math.max(0, p1.X - p0.X)
				s.Top = math.max(0, p1.Y - p0.Y)
				s.Right = math.max(0, (p0.X + s0.X) - (p1.X + s1.X))
				s.Bottom = math.max(0, (p0.Y + s0.Y) - (p1.Y + s1.Y))
			end
		end)
		if not ok then s = {Left = 0, Top = 0, Right = 0, Bottom = 0} end
	end
	return s
end

local function compute()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
	if vp.X < 2 or vp.Y < 2 then vp = Vector2.new(1920, 1080) end
	local short = math.min(vp.X, vp.Y)
	local tenFoot = false
	pcall(function() tenFoot = GuiService:IsTenFootInterface() end)
	local touch = UIS.TouchEnabled
	local mouse = UIS.MouseEnabled
	local gamepad = UIS.GamepadEnabled

	local device
	if tenFoot then
		device = "Console"
	elseif touch and (not mouse or short < 900) then
		device = (short < 500) and "Phone" or "Tablet"
	else
		device = "Desktop"
	end

	local hud, boost, touchSize, margin
	if device == "Phone" then
		hud = clamp(short / 520, 0.62, 0.8)
		boost = 1; touchSize = 60; margin = 6
	elseif device == "Tablet" then
		hud = clamp(short / 850, 0.8, 1.0)
		boost = 1.1; touchSize = 78; margin = 14 -- iPad: menus may grow 10% past design size to use the big screen
	elseif device == "Console" then
		hud = clamp(vp.Y / 900, 1.0, 1.3)
		boost = 1.15; touchSize = 72; margin = 54 -- TV overscan-safe margin (~5% of 1080)
	else
		hud = clamp(math.min(vp.Y / 1000, vp.X / 1500), 0.72, 1.0)
		boost = 1; touchSize = 72; margin = 16
	end

	local inset = 58
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	if inset <= 0 then inset = 36 end

	DP.Device = device
	DP.IsTouch = touch
	DP.IsGamepad = gamepad
	DP.IsConsole = device == "Console"
	DP.IsPhone = device == "Phone"
	DP.IsTablet = device == "Tablet"
	DP.Viewport = vp
	DP.HudScale = hud
	DP.PanelBoost = boost
	DP.TouchSize = touchSize
	DP.Margin = margin
	DP.TopInset = inset
	DP.Safe = readSafe()
end

-- factor to multiply a centred panel's own scale by, so a (w x h) panel stays fully on screen
function DP.panelFactor(w, h)
	local vp, s = DP.Viewport, DP.Safe
	local m = DP.Margin
	local availW = vp.X - s.Left - s.Right - 2 * m
	local availH = vp.Y - math.max(s.Top, DP.TopInset) - s.Bottom - 2 * m
	if w <= 0 or h <= 0 then return 1 end
	return math.max(0.3, math.min(DP.PanelBoost, availW / w, availH / h))
end

-- Phone layouts for big panels: instead of only shrinking a w x h panel until its height fits (tiny
-- text), keep the width-limited scale and make the panel SHORTER (its scroll area shows fewer rows).
-- Returns fit, H, W: the UIScale factor, the panel height and width to use. minH = the shortest the
-- panel's fixed content allows; phoneW = an optional different design width on phones.
-- Non-phones get exactly panelFactor(w, h), h, w (unchanged behaviour).
function DP.panelFit(w, h, minH, phoneW)
	if not DP.IsPhone then return DP.panelFactor(w, h), h, w end
	local vp, s = DP.Viewport, DP.Safe
	local m = DP.Margin
	local W = phoneW or w
	local availW = vp.X - s.Left - s.Right - 2 * m
	local availH = vp.Y - math.max(s.Top, DP.TopInset) - s.Bottom - 2 * m
	local f = math.min(DP.PanelBoost, availW / W)
	local H = math.floor(clamp(availH / f, math.min(minH or h, h), h))
	return math.max(0.3, math.min(f, availH / H)), H, W
end

-- The ScreenGui called `name` under PlayerGui. A LocalScript in StarterGui is copied into PlayerGui
-- under its own name, so pg:FindFirstChild("ControlSystem") can return the SCRIPT, not its ScreenGui.
function DP.gui(pg, name)
	if not pg then return nil end
	for _, c in ipairs(pg:GetChildren()) do
		if c.Name == name and c:IsA("LayerCollector") then return c end
	end
	return nil
end

-- offset (points) to add to a centred panel's Position.Y so it sits between Roblox's top bar and the
-- bottom safe edge. Pass the panel's ScreenGui so its real on-screen area is used.
function DP.panelOffsetY(h, scale, gui)
	local vp = DP.Viewport
	local H = h * scale
	local top, bottom = 0, vp.Y
	if gui then
		pcall(function()
			local ap, as = gui.AbsolutePosition, gui.AbsoluteSize
			if as.Y > 2 then
				local inset = 0
				pcall(function() inset = GuiService:GetGuiInset().Y end)
				top = ap.Y + inset
				bottom = top + as.Y
			end
		end)
	end
	local center = (top + bottom) / 2
	local minTop = math.max(DP.Safe.Top, DP.TopInset) + DP.Margin
	local maxBottom = vp.Y - DP.Safe.Bottom - DP.Margin
	local lo = minTop - (center - H / 2)    -- push down at least this much
	local hi = maxBottom - (center + H / 2) -- push down at most this much
	if lo > 0 then return math.min(lo, math.max(hi, 0)) end
	if hi < 0 then return hi end
	return 0
end

-- UIScale on a container Frame (never on a button: the game's hover animators own button UIScales)
function DP.hud(obj, mul)
	if not obj then return nil end
	local sc = obj:FindFirstChild("DeviceScale")
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "DeviceScale"
		sc.Parent = obj
	end
	sc:SetAttribute("Mul", mul or sc:GetAttribute("Mul") or 1)
	sc.Scale = DP.HudScale * (sc:GetAttribute("Mul") or 1)
	if not sc:GetAttribute("Bound") then
		sc:SetAttribute("Bound", true)
		DP.Changed:Connect(function()
			if sc.Parent then sc.Scale = DP.HudScale * (sc:GetAttribute("Mul") or 1) end
		end)
	end
	return sc
end

function DP.toLocal(gui, absPos)
	local o = Vector2.new(0, 0)
	pcall(function() o = gui.AbsolutePosition end)
	return absPos - o
end

-- Roblox's own touch jump button, in absolute coordinates (falls back to Roblox's layout formula)
function DP.jumpRect()
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChildOfClass("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	if jb and jb:IsA("GuiObject") and jb.Visible and jb.AbsoluteSize.X > 4 then
		return jb.AbsolutePosition, jb.AbsoluteSize, true
	end
	-- estimate (PlayerModule TouchJump): small screens 70px at (1,-95,1,-90), else 120px at (1,-170,1,-210)
	local vp = DP.Viewport
	local small = math.min(vp.X, vp.Y) <= 500
	local size = small and 70 or 120
	local x = vp.X - (small and 95 or 170) - DP.Safe.Right
	local y = vp.Y - (small and 90 or 210) - DP.Safe.Bottom
	local inset = 0
	pcall(function() inset = GuiService:GetGuiInset().Y end)
	return Vector2.new(x, y - inset), Vector2.new(size, size), false
end

function DP.selectFirst(root)
	if UIS.GamepadEnabled ~= true then return end
	local last = UIS:GetLastInputType()
	local padLast = last and tostring(last):find("Gamepad") ~= nil
	if not (DP.IsConsole or padLast) then return end
	task.defer(function()
		-- topmost-left content button; never the full-screen backdrop, and the close X only as a last resort
		local vp = DP.Viewport
		local best, bestY, closeB = nil, math.huge, nil
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("GuiButton") and d.Visible and d.Selectable and d.AbsoluteSize.X > 8 and d.Name ~= "Backdrop"
				and not (d.AbsoluteSize.X >= vp.X * 0.9 and d.AbsoluteSize.Y >= vp.Y * 0.9) then
				local n = string.lower(d.Name)
				if n == "close" or n == "closebutton" or n == "closebtn" or n == "x" then
					closeB = closeB or d
				else
					local y = d.AbsolutePosition.Y * 10000 + d.AbsolutePosition.X
					if y < bestY then best, bestY = d, y end
				end
			end
		end
		best = best or closeB
		if best then pcall(function() GuiService.SelectedObject = best end) end
	end)
end

function DP.clearSelectionIn(root)
	local sel = GuiService.SelectedObject
	if sel and sel:IsDescendantOf(root) then pcall(function() GuiService.SelectedObject = nil end) end
end

function DP.onChange(fn)
	task.spawn(fn, DP)
	return DP.Changed:Connect(fn)
end

-- debounced recompute
local pending = false
local lastKey = ""
function DP._schedule()
	if pending then return end
	pending = true
	task.delay(0.05, function()
		pending = false
		compute()
		local s = DP.Safe
		local key = table.concat({DP.Device, math.floor(DP.Viewport.X), math.floor(DP.Viewport.Y),
			tostring(DP.IsTouch), tostring(DP.IsGamepad), s.Left, s.Top, s.Right, s.Bottom, DP.TopInset}, "|")
		if key ~= lastKey then
			lastKey = key
			changedEvent:Fire(DP)
		end
	end)
end

compute()
if RunService:IsClient() then
	pcall(makeProbes)
	local camConn
	local function hookCam()
		if camConn then camConn:Disconnect() end
		local cam = workspace.CurrentCamera
		if cam then camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(DP._schedule) end
		DP._schedule()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam)
	hookCam()
	UIS:GetPropertyChangedSignal("TouchEnabled"):Connect(DP._schedule)
	UIS:GetPropertyChangedSignal("GamepadEnabled"):Connect(DP._schedule)
	UIS:GetPropertyChangedSignal("MouseEnabled"):Connect(DP._schedule)
	task.delay(1, function() pcall(makeProbes); DP._schedule() end)
	task.delay(4, DP._schedule)
end

return DP

--[[ PATTERN
 * HUD widgets: keep the PC design in offsets; call DP.hud(frame) on the top-level Frame. Never put a
   UIScale on a TextButton/ImageButton (UIPolishVide / HUDIconAnimator drive button UIScales).
 * Animated UIScales (pop-ins): multiply the tween targets by DP.HudScale.
 * Panels: their Heartbeat line becomes  scale = spring() * DP.panelFactor(W, H)  where W,H is the
   panel's offset size; Position.Y offset = DP.panelOffsetY(H, scale).
 * Touch buttons: size = DP.TouchSize, placed around DP.jumpRect() (see StarterPlayerScripts.DeviceLayout).
]]
