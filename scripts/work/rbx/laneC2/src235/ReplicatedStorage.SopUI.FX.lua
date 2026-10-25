-- SopUI.FX = ShopGui.ShopFX (Tab, Oct 10 2026) copied for every panel; pillPulse ring optional.
-- ShopFX (Tab, Oct 10 2026): the idle + interaction effects of the v4m shop look (ShopGui.ShopView builds the
-- frames, this module moves them). Spec: work/shopmock/v4/EFFECTS-NOTES.md sections 0-11 and CLOVER-ANIM-NOTES.md.
-- Rules: nothing runs while the shop is closed (Start on open, Stop on close); every looping effect is driven
-- from ONE RenderStepped connection with t = os.clock() - openedAt (cheaper than hundreds of looping tweens);
-- cards outside the scroll window are skipped; "lite" (phones / low graphics) = fewer clovers + sparkles, no ray
-- spin; ReducedMotion (player attribute) = no loops at all, only open/hover/press feedback.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local FX = {}
FX.__index = FX

local TAU = math.pi * 2
local sin, cos, floor, abs, min, max = math.sin, math.cos, math.floor, math.abs, math.min, math.max

-- same hash as the mockup (fr), so sparkle spots follow the preview's pattern
local function fr(n)
	local x = sin(n * 127.1 + 311.7) * 43758.5453
	return x - floor(x)
end
FX.fr = fr

local function easeInOut(u) return (1 - cos(math.pi * u)) / 2 end

local function placeClovers(list, t)
	for _, cl in ipairs(list) do
		local c, e = cl.c, cl.e
		local fall = c[3]
		local tt = (t - c[4]) % fall
		local p = tt / fall
		local y = -70 + 376 * p
		local su = ((t - c[7]) % (2 * c[6])) / c[6]
		if su > 1 then su = 2 - su end
		local sway = -c[5] + 2 * c[5] * easeInOut(su)
		local fu = ((t - c[10]) % (2 * c[9])) / c[9]
		if fu > 1 then fu = 2 - fu end
		local sx = abs(1 + (c[11] - 1) * easeInOut(fu))
		e.Position = UDim2.fromOffset(c[1] + sway, y + c[2] * 0.5445)
		e.Size = UDim2.fromOffset(c[2] * sx, c[2] * 1.089)
		e.Rotation = c[8] * p
	end
end


function FX.tween(o, t, props, style, dir, rep, rev, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out,
		rep or 0, rev or false, delay or 0), props)
	tw:Play()
	return tw
end

-- Hero clovers (v4l_clover_params.json, 38 clovers, stratified in 12 columns, weighted to the occluded left).
-- {centre x, size, fall s, delay s, sway amp, sway half-period, sway delay, spin deg, flip s, flip delay, flipMin,
--  opacity, keepOnLite}. Units are px of the 948 x 228 hero inner box.
FX.CLOVERS = {
	{199.7, 36.5, 8.57, -4.97, 16.5, 1.77, -0.56, 703, 1.20, -0.52, 0.30, 0.94, 1},
	{109.3, 42.0, 8.53, -7.42, 27.8, 2.14, -0.33, 406, 1.02, -0.43, -1.00, 0.81, 1},
	{574.8, 36.2, 6.25, -3.45, 20.7, 2.54, -1.49, -365, 1.27, -0.61, 0.35, 0.89, 1},
	{180.9, 34.8, 6.69, -2.12, 28.4, 2.30, -1.18, -650, 1.31, -0.81, 0.35, 0.83, 0},
	{22.8, 18.7, 6.76, -1.31, 23.8, 2.20, -0.86, -397, 1.19, -0.21, 0.30, 0.89, 1},
	{227.1, 19.6, 6.34, -5.17, 16.8, 1.63, -0.51, 532, 1.25, -0.57, 0.35, 0.96, 1},
	{644.2, 24.4, 5.05, -1.45, 15.1, 1.97, -0.49, 448, 1.38, -0.34, 0.45, 0.83, 1},
	{457.5, 44.5, 8.65, -1.21, 35.0, 2.02, -0.73, -418, 1.12, -0.57, 0.45, 0.87, 1},
	{919.0, 44.9, 5.54, -0.66, 24.8, 2.11, -0.18, -472, 0.94, -0.52, 0.45, 0.88, 1},
	{803.4, 34.5, 7.59, -6.43, 16.6, 1.85, -1.09, -443, 1.22, -0.51, -1.00, 0.81, 1},
	{691.7, 44.0, 4.27, -4.25, 33.5, 2.06, -0.08, 673, 1.24, -0.31, 0.35, 0.92, 0},
	{35.5, 35.8, 4.52, -4.47, 23.9, 2.57, -0.19, -587, 1.19, -0.07, -1.00, 0.81, 0},
	{115.4, 25.0, 6.73, -1.23, 32.2, 2.62, -0.42, 715, 1.24, -0.42, 0.35, 0.83, 0},
	{412.7, 27.4, 4.76, -3.96, 16.5, 1.81, -0.11, 642, 1.35, -0.17, 0.45, 0.82, 0},
	{300.5, 39.9, 8.07, -7.58, 28.7, 2.54, -0.13, -687, 1.29, -0.83, -1.00, 0.95, 1},
	{272.5, 42.8, 7.12, -1.02, 34.9, 2.44, -0.69, -620, 0.99, -0.14, 0.35, 0.90, 0},
	{99.1, 34.7, 5.27, -1.87, 25.2, 2.27, -0.39, -412, 1.17, -0.67, 0.45, 0.96, 1},
	{826.6, 24.4, 4.43, -1.41, 26.2, 1.82, -0.40, 647, 1.27, -0.55, 0.30, 0.91, 0},
	{27.5, 37.9, 6.48, -4.01, 24.4, 2.29, -0.11, 419, 1.07, -1.03, -1.00, 0.81, 1},
	{488.9, 20.3, 4.46, -2.80, 23.9, 1.59, -1.41, -648, 0.94, -0.94, 0.30, 0.84, 1},
	{490.8, 45.0, 4.25, -4.24, 23.8, 2.69, -0.93, -549, 1.02, -0.12, 0.35, 0.84, 0},
	{371.1, 39.2, 8.40, -8.03, 27.9, 2.16, -0.77, 522, 1.17, -0.53, 0.35, 0.92, 1},
	{345.1, 45.2, 6.58, -4.74, 31.5, 1.64, -0.84, -428, 0.92, -0.11, -1.00, 0.90, 0},
	{917.1, 20.9, 4.56, -2.62, 20.3, 2.47, -0.46, -364, 0.93, -0.30, 0.30, 0.92, 0},
	{199.2, 21.4, 4.87, -0.35, 15.6, 2.19, -1.47, -610, 1.03, -0.40, 0.35, 0.86, 0},
	{129.9, 24.5, 6.57, -4.28, 29.2, 1.57, -1.35, 503, 1.10, -0.53, -1.00, 0.81, 0},
	{274.4, 25.9, 7.22, -3.29, 27.5, 2.12, -1.41, -557, 0.97, -0.02, 0.30, 0.89, 1},
	{425.9, 20.6, 4.62, -2.27, 22.1, 2.10, -1.05, 479, 1.21, -0.56, 0.30, 0.82, 1},
	{661.6, 25.1, 4.59, -2.85, 28.8, 1.82, -1.16, -455, 0.94, -0.44, 0.30, 0.87, 1},
	{13.2, 23.4, 4.47, -1.80, 29.3, 2.06, -0.47, 490, 1.02, -0.20, 0.35, 0.81, 0},
	{378.2, 26.3, 4.80, -2.02, 25.7, 2.63, -1.16, -639, 0.97, -0.16, 0.30, 0.89, 1},
	{49.6, 24.5, 7.72, -6.53, 33.4, 1.91, -1.04, 568, 1.13, -0.92, 0.45, 0.88, 1},
	{770.6, 37.6, 8.30, -0.84, 30.4, 2.56, -0.21, -657, 1.19, -0.98, 0.35, 0.81, 1},
	{303.9, 27.9, 6.26, -4.66, 35.7, 2.74, -0.55, -396, 1.14, -0.37, -1.00, 0.91, 0},
	{537.9, 26.8, 5.04, -1.52, 32.2, 2.60, -1.01, 506, 1.17, -0.57, -1.00, 0.92, 1},
	{355.6, 26.7, 7.71, -1.48, 26.4, 2.58, -0.09, 683, 1.23, -0.90, -1.00, 0.94, 0},
	{577.2, 27.3, 6.26, -0.31, 28.7, 2.35, -0.82, 709, 1.05, -0.24, 0.35, 0.86, 0},
	{752.3, 24.3, 7.65, -4.63, 30.0, 2.64, -0.58, 619, 1.15, -0.31, 0.35, 0.81, 0},
}
FX.CLOVER_BOX = Vector2.new(948, 228)

function FX.new(opts)
	local self = setmetatable({}, FX)
	self.lite = opts and opts.lite or false
	self.reduced = opts and opts.reduced or function() return false end
	self.clip = opts and opts.clip -- GuiObject whose on-screen rect decides which groups are visible (the scroll)
	self.groups = {}
	self.items = {}
	self.conn = nil
	self.t0 = 0
	self.ripplePool, self.burstPool = {}, {}
	return self
end

-- A group is one card (or the header strip): its items only update while it is on screen.
function FX:group(frame)
	local g = { frame = frame, on = true }
	table.insert(self.groups, g)
	return g
end

local function add(self, item)
	table.insert(self.items, item)
	return item
end

-- icon bob + tilt (+ optional breathing scale). obj's Position/Rotation are written directly, so pass a wrapper
-- frame that nothing else positions.
function FX:bob(obj, g, p)
	return add(self, { k = "bob", obj = obj, g = g, base = obj.Position, rot0 = p.rot0 or obj.Rotation,
		ay = p.ay or 3, py = p.py or 2.4, ar = p.ar or 4, pr = p.pr or 3.2, ph1 = p.ph1 or 0, ph2 = p.ph2 or 0,
		scale = p.scale, as = p.as or 0, ps = p.ps or 2.5 })
end
function FX:spin(obj, g, speed, offset)
	return add(self, { k = "spin", obj = obj, g = g, speed = speed, off = offset or 0, heavy = true })
end
function FX:breathe(obj, g, phase)
	return add(self, { k = "breathe", obj = obj, g = g, ph = phase or 0 })
end
-- shine band: UIGradient on a white frame, Offset.X -1.4 -> 1.4 over dur, every per seconds, starting at off
function FX:shine(grad, g, per, dur, off)
	return add(self, { k = "shine", obj = grad, g = g, per = per, dur = dur, off = off })
end
function FX:shimmer(grad, g, off)
	return add(self, { k = "shimmer", obj = grad, g = g, off = off })
end
function FX:pillPulse(scale, ring, ringScale, g)
	return add(self, { k = "pill", obj = scale, ring = ring, ringScale = ringScale, g = g })
end
function FX:wiggle(obj, scale, g)
	return add(self, { k = "wiggle", obj = obj, scale = scale, g = g })
end
-- n twinkles inside area {x,y,w,h} (container px); avoid = list of {x,y,w,h} the sparkle may not land in
function FX:sparkles(container, g, area, n, per, size, seed, image, z, avoid)
	if self.lite then n = math.max(1, math.floor(n / 2 + 0.5)) end
	size = math.floor(size * 1.3 + 0.5)
	for k = 0, n - 1 do
		local e = Instance.new("ImageLabel")
		e.Name = "Twinkle"
		e.BackgroundTransparency = 1
		e.Image = image
		e.AnchorPoint = Vector2.new(0.5, 0.5)
		e.Size = UDim2.fromOffset(size, size)
		e.ImageTransparency = 1
		e.Visible = false
		e.ZIndex = z or 9
		e.Parent = container
		add(self, { k = "spark", obj = e, g = g, area = area, per = per * (0.85 + 0.3 * fr(seed + k)),
			ph = fr(seed * 7 + k * 3.3), seed = seed * 100 + k, size = size, avoid = avoid })
	end
end
function FX:clovers(layer, g, image)
	local list = {}
	for _, c in ipairs(FX.CLOVERS) do
		if not self.lite or c[13] == 1 then
			local e = Instance.new("ImageLabel")
			e.Name = "Clover"
			e.BackgroundTransparency = 1
			e.Image = image
			e.ScaleType = Enum.ScaleType.Stretch
			e.AnchorPoint = Vector2.new(0.5, 0.5)
			e.ImageTransparency = 1 - c[12]
			e.Size = UDim2.fromOffset(c[2], c[2] * 1.089)
			e.ZIndex = 1
			e.Parent = layer
			table.insert(list, { e = e, c = c })
		end
	end
	placeClovers(list, 2.0) -- a natural scattered frame (also what reduced-motion players see)
	return add(self, { k = "clovers", g = g, list = list, heavy = true })
end

local function inside(x, y, r) return x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] end

local function step(self)
	local t = os.clock() - self.t0
	-- which groups are on screen (scroll window + 100 px margin)
	local clip = self.clip
	if clip then
		local cy0 = clip.AbsolutePosition.Y - 100
		local cy1 = clip.AbsolutePosition.Y + clip.AbsoluteSize.Y + 100
		for _, g in ipairs(self.groups) do
			local f = g.frame
			local y0 = f.AbsolutePosition.Y
			g.on = (y0 + f.AbsoluteSize.Y >= cy0) and (y0 <= cy1)
		end
	end
	local lite = self.lite
	for _, it in ipairs(self.items) do
		if it.g and not it.g.on then continue end
		local k = it.k
		if k == "bob" then
			local y = it.ay * sin(t * TAU / it.py + it.ph1)
			local r = it.ar * sin(t * TAU / it.pr + it.ph2)
			it.obj.Position = it.base + UDim2.fromOffset(0, y)
			it.obj.Rotation = it.rot0 + r
			if it.scale then it.scale.Scale = 1 + it.as * sin(t * TAU / it.ps) end
		elseif k == "spin" then
			if not lite then it.obj.Rotation = (t * it.speed + it.off) % 360 end
		elseif k == "breathe" then
			it.obj.ImageTransparency = 1 - (0.82 + 0.18 * sin(t * TAU / 2.0 + it.ph))
		elseif k == "shine" then
			local ph = (t - it.off) % it.per
			local x = ph < it.dur and (-1.4 + 2.8 * (ph / it.dur)) or -1.4
			it.obj.Offset = Vector2.new(x, 0)
		elseif k == "shimmer" then
			local ph = (t - it.off) % 3.2
			local v = ph < 1.1 and ph / 1.1 or 1
			it.obj.Offset = Vector2.new(-1 + 2 * v, 0)
		elseif k == "pill" then
			local kk = (1 - cos(t * TAU / 1.4)) / 2
			it.obj.Scale = 1 + 0.05 * kk
			local gg = (t % 1.4) / 1.4
			if it.ring then it.ring.ImageTransparency = 1 - 0.9 * (1 - gg) * min(1, gg * 6) end
			if it.ringScale then it.ringScale.Scale = 0.92 + 0.22 * gg end
		elseif k == "wiggle" then
			local ph = (t - 1.0) % 3
			local r, s = 8, 1
			if ph < 0.7 then
				local w = ph / 0.7
				r = 8 + 14 * sin(w * 4 * math.pi) * (1 - w)
				s = 1 + 0.12 * sin(w * math.pi)
			end
			it.obj.Rotation = r
			it.scale.Scale = s
		elseif k == "spark" then
			local v = t / it.per + it.ph
			local c = floor(v)
			local ph = v - c
			local e = it.obj
			if ph > 0.5 then
				if e.Visible then e.Visible = false end
			else
				if it.cyc ~= c then
					it.cyc = c
					local a = it.area
					local px, py
					for j = 0, 4 do
						px = a[1] + fr(it.seed + c * 1.7 + j * 0.37) * a[3]
						py = a[2] + fr(it.seed * 3 + c * 2.3 + j * 0.53) * a[4]
						local bad = false
						if it.avoid then for _, r in ipairs(it.avoid) do if inside(px, py, r) then bad = true break end end end
						if not bad then break end
						if j == 4 then px = nil end
					end
					it.skip = px == nil
					if px then e.Position = UDim2.fromOffset(px, py) end
				end
				if it.skip then
					if e.Visible then e.Visible = false end
				else
					local w = ph / 0.5
					local sc = sin(w * math.pi)
					local sz = it.size * (0.2 + 0.9 * sc)
					e.Visible = true
					e.Size = UDim2.fromOffset(sz, sz)
					e.ImageTransparency = 1 - min(1, sc * 1.4)
					e.Rotation = w * 90
				end
			end
		elseif k == "clovers" then
			placeClovers(it.list, t)
		end
	end
end

function FX:Start()
	self:Stop()
	if self.reduced() then return end
	self.t0 = os.clock()
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.cyc = nil end
	end
	step(self)
	self.conn = RunService.RenderStepped:Connect(function() step(self) end)
end

function FX:Stop()
	if self.conn then self.conn:Disconnect() self.conn = nil end
	-- park everything at rest so a reduced-motion open looks static and clean
	for _, it in ipairs(self.items) do
		if it.k == "spark" then it.obj.Visible = false
		elseif it.k == "bob" then it.obj.Position = it.base it.obj.Rotation = it.rot0 if it.scale then it.scale.Scale = 1 end
		elseif it.k == "shine" then it.obj.Offset = Vector2.new(-1.4, 0)
		elseif it.k == "shimmer" then it.obj.Offset = Vector2.new(-1, 0)
		elseif it.k == "pill" then it.obj.Scale = 1 if it.ring then it.ring.ImageTransparency = 1 end
		elseif it.k == "wiggle" then it.obj.Rotation = 8 it.scale.Scale = 1
		elseif it.k == "breathe" then it.obj.ImageTransparency = 0.1
		elseif it.k == "clovers" then placeClovers(it.list, 2.0)
		end
	end
end

function FX:running() return self.conn ~= nil end

-- ===== one-shots (screen space; overlay is a full-screen Frame in an IgnoreGuiInset ScreenGui) =====
local function pooled(pool, overlay, image, z)
	for _, e in ipairs(pool) do if not e.Visible then return e end end
	if #pool >= 16 then return nil end
	local e = Instance.new("ImageLabel")
	e.BackgroundTransparency = 1
	e.Image = image
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.Visible = false
	e.ZIndex = z
	e.Parent = overlay
	table.insert(pool, e)
	return e
end

-- white tap ring: 40 -> 144 px (x scale), transparency 0.1 -> 1, 0.5 s Quad Out
function FX:ripple(overlay, image, pos, scale)
	local e = pooled(self.ripplePool, overlay, image, 50)
	if not e then return end
	local s = scale or 1
	e.Position = UDim2.fromOffset(pos.X, pos.Y)
	e.Size = UDim2.fromOffset(20 * s, 20 * s)
	e.ImageTransparency = 0.1
	e.Visible = true
	local tw = FX.tween(e, 0.5, { Size = UDim2.fromOffset(124 * s, 124 * s), ImageTransparency = 1 })
	tw.Completed:Connect(function() e.Visible = false end)
end

-- 10 sparkles flying 20 -> 90 px outward on evenly spread angles, shrinking, rotating 120 deg, fading over 0.55 s
function FX:burst(overlay, image, pos, scale, n)
	local s = scale or 1
	n = n or (self.lite and 6 or 10)
	task.delay(0.1, function()
		for k = 0, n - 1 do
			local e = pooled(self.burstPool, overlay, image, 51)
			if not e then return end
			local ang = k / n * TAU + 0.3
			local sz = 34 * s
			e.Position = UDim2.fromOffset(pos.X + cos(ang) * 20 * s, pos.Y + sin(ang) * 20 * s)
			e.Size = UDim2.fromOffset(sz, sz)
			e.Rotation = 0
			e.ImageTransparency = 0
			e.Visible = true
			local tw = FX.tween(e, 0.55, { Position = UDim2.fromOffset(pos.X + cos(ang) * 90 * s, pos.Y + sin(ang) * 90 * s),
				Size = UDim2.fromOffset(sz * 0.5, sz * 0.5), Rotation = 120, ImageTransparency = 1 })
			tw.Completed:Connect(function() e.Visible = false end)
		end
	end)
end

return FX
