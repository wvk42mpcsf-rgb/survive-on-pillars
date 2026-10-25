-- ShopRewardFX (Tab, Oct 10 2026): the purchase reward "fly-to-counter" (EFFECTS-NOTES.md section 14, preview
-- shop-v4m-purchase.mp4). After a cash / rolls pack is GRANTED (ShopService.RewardGranted, fired by the server's
-- ProcessReceipt) a cloud of currency icons bursts out of the pressed card, huddles, streams along curved arcs
-- into the balance box (punching it on every hit) while the number counts up, then a "+2,000" pops.
-- Lives in its own ScreenGui "RewardFX" (IgnoreGuiInset, above the shop). Everything is pooled; one RenderStepped
-- connection runs only while an effect is playing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local R = {}
local TAU = math.pi * 2
local sin, cos, min, max, floor = math.sin, math.cos, math.min, math.max, math.floor
local rnd = Random.new()

local gui, pool, sparkPool, plusPool, cloverPool
local active = {}
local conn
local cfg = { lite = false, art = {}, font = Enum.Font.FredokaOne }

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local function backOut(x, s)
	s = s or 1.70158
	x -= 1
	return 1 + (s + 1) * x * x * x + s * x * x
end
local function quadIn(x) return x * x end
local function quadOut(x) return 1 - (1 - x) * (1 - x) end
local function quadInOut(x) return x < 0.5 and 2 * x * x or 1 - (-2 * x + 2) ^ 2 / 2 end
local function clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end

-- on-screen centre of any GuiObject in true screen pixels (the RewardFX gui ignores the top-bar inset)
function R.screenCenter(obj)
	local p = obj.AbsolutePosition + obj.AbsoluteSize / 2
	local sg = obj:FindFirstAncestorWhichIsA("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		local inset = GuiService:GetGuiInset()
		p += inset
	end
	return p
end

local function img(name, z)
	local e = Instance.new("ImageLabel")
	e.Name = name
	e.BackgroundTransparency = 1
	e.AnchorPoint = Vector2.new(0.5, 0.5)
	e.ScaleType = Enum.ScaleType.Fit
	e.Visible = false
	e.ZIndex = z
	e.Parent = gui
	return e
end

function R.init(opts)
	cfg.lite = opts.lite or false
	cfg.art = opts.art or {}
	cfg.font = opts.font or cfg.font
	if gui then return end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = Instance.new("ScreenGui")
	gui.Name = "RewardFX"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 300 -- above the shop (191) and the HUD, below the gamepad hints (400)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = pg
	pool, sparkPool, plusPool = {}, {}, {}
	for i = 1, 40 do -- 2 purchases of 20 can overlap
		local halo = img("Halo", 20)
		halo.Image = cfg.art.fx_softglow or ""
		halo.ImageTransparency = 0.2
		local ico = img("Ico", 22)
		local g1 = img("Ghost", 21)
		local g2 = img("Ghost", 21)
		table.insert(pool, { ico = ico, halo = halo, ghosts = { g1, g2 }, busy = false })
	end
	for i = 1, 40 do
		local s = img("Spark", 30)
		s.Image = cfg.art.fx_sparkle or ""
		table.insert(sparkPool, s)
	end
	for i = 1, 3 do
		local l = Instance.new("TextLabel")
		l.Name = "PlusText" -- (no "cash"/"roll"/"count" in the name: UIPolishVide would hijack it)
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Font = cfg.font
		l.TextSize = 50
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Size = UDim2.fromOffset(300, 60)
		l.Rotation = -4
		l.Visible = false
		l.ZIndex = 40
		local st = Instance.new("UIStroke")
		st.Thickness = 4.5
		st.Color = Color3.fromRGB(21, 19, 31)
		st.LineJoinMode = Enum.LineJoinMode.Round
		st.Parent = l
		local sc = Instance.new("UIScale")
		sc.Parent = l
		l.Parent = gui
		table.insert(plusPool, { l = l, st = st, sc = sc, busy = false })
	end
	-- v13: clovers for the Global 2x Luck celebration
	cloverPool = {}
	for i = 1, (cfg.lite and 16 or 28) do
		local c = img("Clover", 32)
		c.Image = cfg.art.clover_fx or ""
		local sc = Instance.new("UIScale")
		sc.Parent = c
		table.insert(cloverPool, { e = c, sc = sc, busy = false })
	end
	local glow = img("BoxGlow", 10)
	glow.Image = cfg.art.fx_softglow or ""
	local gs = Instance.new("UIScale")
	gs.Parent = glow
	R._glow, R._glowScale = glow, gs
end

local function freeSpark()
	for _, s in ipairs(sparkPool) do if not s.Visible then return s end end
end
local function spark(pos, size, dur, flyTo)
	local s = freeSpark()
	if not s then return end
	s.Position = UDim2.fromOffset(pos.X, pos.Y)
	s.Size = UDim2.fromOffset(size * 0.4, size * 0.4)
	s.Rotation = 0
	s.ImageTransparency = 0
	s.Visible = true
	if flyTo then
		local tw = tween(s, dur, { Position = UDim2.fromOffset(flyTo.X, flyTo.Y), Size = UDim2.fromOffset(size * 0.5, size * 0.5),
			Rotation = 120, ImageTransparency = 1 })
		tw.Completed:Connect(function() s.Visible = false end)
	else
		tween(s, dur * 0.4, { Size = UDim2.fromOffset(size * 1.3, size * 1.3) })
		local tw = tween(s, dur, { Rotation = 90, ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw.Completed:Connect(function() s.Visible = false end)
	end
end

local function punch(sc, to)
	if not sc then return end
	sc.Scale = 1
	local a = tween(sc, 0.1, { Scale = to or 1.15 })
	a.Completed:Connect(function(st)
		if st == Enum.PlaybackState.Completed then tween(sc, 0.1, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	end)
end

local function finish(fx)
	local tp = fx.target
	local tc = tp.icon and R.screenCenter(tp.icon) or fx.p2
	local s = fx.ui
	-- "+2,000" under the balance box, pops, holds, floats up + fades
	for _, p in ipairs(plusPool) do
		if not p.busy then
			p.busy = true
			local below = tp.box and (R.screenCenter(tp.box).Y + tp.box.AbsoluteSize.Y / 2 + 14 * s) or (tc.Y + 30 * s)
			local cx = tp.box and R.screenCenter(tp.box).X or tc.X
			p.l.Text = "+" .. fx.amountText
			p.l.TextSize = math.clamp(floor(50 * s + 0.5), 22, 64)
			p.l.Size = UDim2.fromOffset(400 * s, 64 * s)
			p.l.Position = UDim2.fromOffset(cx, below)
			p.l.TextTransparency = 0
			p.st.Transparency = 0
			p.st.Thickness = math.max(2.5, 4.5 * s)
			p.sc.Scale = 0.4
			p.l.Visible = true
			tween(p.sc, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.73, function()
				tween(p.l, 1.0, { Position = UDim2.fromOffset(cx, below - 34 * s), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				local tw = tween(p.st, 1.0, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				tw.Completed:Connect(function() p.l.Visible = false p.busy = false end)
			end)
			break
		end
	end
	-- box glow pulse + box punch + 8 sparkles flying out
	if tp.box then
		local g, gs = R._glow, R._glowScale
		local bc = R.screenCenter(tp.box)
		g.Position = UDim2.fromOffset(bc.X, bc.Y)
		g.Size = UDim2.fromOffset(tp.box.AbsoluteSize.X + 90 * s, tp.box.AbsoluteSize.Y + 90 * s)
		g.ImageTransparency = 1
		g.Visible = true
		gs.Scale = 0.85
		tween(gs, 0.7, { Scale = 1.15 })
		local a = tween(g, 0.2, { ImageTransparency = 0.05 })
		a.Completed:Connect(function()
			local b = tween(g, 0.5, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			b.Completed:Connect(function(st) if st == Enum.PlaybackState.Completed then g.Visible = false end end)
		end)
		if tp.boxScale then
			tp.boxScale.Scale = 1
			local p1 = tween(tp.boxScale, 0.15, { Scale = 1.07 })
			p1.Completed:Connect(function() tween(tp.boxScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end)
		end
		local n = cfg.lite and 5 or 8
		for k = 0, n - 1 do
			local ang = k / n * TAU + 0.2
			local from = bc + Vector2.new(cos(ang) * 30 * 1.6, sin(ang) * 30) * s
			local to = bc + Vector2.new(cos(ang) * 100 * 1.6, sin(ang) * 100) * s
			spark(from, 34 * s, 0.7, to)
		end
	end
end

local function stepAll()
	local now = os.clock()
	for i = #active, 1, -1 do
		local fx = active[i]
		local t = now - fx.t0
		local tp = fx.target
		local p2 = tp.icon and R.screenCenter(tp.icon) or fx.p2
		fx.p2 = p2
		local alive = false
		for _, it in ipairs(fx.icons) do
			local e = it.slot
			if it.done then continue end
			alive = true
			local pos, scale, rot
			if t < 0.25 then
				local u = backOut(clamp01(t / 0.25), 2)
				pos = fx.origin + it.burst * u
				scale = it.s * u
				rot = it.rot0 + it.spin * t
			elseif t < it.sweepAt then
				local u = quadInOut(clamp01((t - 0.25) / 0.22))
				local k = 1 - 0.28 * u
				pos = fx.origin + it.burst * k + Vector2.new(sin(t * 22 + it.ph) * 3.5, cos(t * 19 + it.ph) * 3.5 - 6 * u) * fx.ui
				scale = it.s
				rot = it.rot0 + it.spin * t
			else
				if not it.p0 then
					local u = quadInOut(clamp01((it.sweepAt - 0.25) / 0.22))
					it.p0 = fx.origin + it.burst * (1 - 0.28 * u) + Vector2.new(0, -6 * u) * fx.ui
					it.rotStart = it.rot0 + it.spin * it.sweepAt
				end
				local u = clamp01((t - it.sweepAt) / it.dur)
				local a = quadIn(u)
				local mid = (it.p0 + p2) / 2
				local d = p2 - it.p0
				local dist = d.Magnitude
				local perp = dist > 0 and Vector2.new(-d.Y, d.X) / dist or Vector2.zero
				local p1 = it.p1 or (mid + perp * dist * it.bend * it.side + Vector2.new(0, -dist * 0.12))
				it.p1 = p1
				local function bez(aa)
					aa = clamp01(aa)
					return (1 - aa) ^ 2 * it.p0 + 2 * (1 - aa) * aa * p1 + aa * aa * p2
				end
				pos = bez(a)
				scale = it.s * (1 - 0.35 * a)
				rot = it.rotStart * (1 - a)
				for gi, gh in ipairs(e.ghosts) do
					if gi <= fx.ghosts and a > 0.02 then
						local ga = a - 0.07 * gi
						local gp = bez(ga)
						gh.Visible = ga > 0
						gh.Position = UDim2.fromOffset(gp.X, gp.Y)
						local gsz = fx.base * it.s * (gi == 1 and 0.8 or 0.65)
						gh.Size = UDim2.fromOffset(gsz, gsz)
						gh.Rotation = rot
					else
						gh.Visible = false
					end
				end
				if u >= 1 then
					it.done = true
					e.ico.Visible = false
					e.halo.Visible = false
					for _, gh in ipairs(e.ghosts) do gh.Visible = false end
					e.busy = false
					punch(tp.iconScale)
					spark(p2 + Vector2.new(rnd:NextNumber(-25, 25), rnd:NextNumber(-20, 20)) * fx.ui, 34 * fx.ui, 0.32)
					continue
				end
			end
			local sz = fx.base * scale
			e.ico.Position = UDim2.fromOffset(pos.X, pos.Y)
			e.ico.Size = UDim2.fromOffset(sz, sz)
			e.ico.Rotation = rot
			e.halo.Position = e.ico.Position
			e.halo.Size = UDim2.fromOffset(sz * 1.55, sz * 1.55)
		end
		-- count-up from the first arrival to the last
		if tp.setValue and t >= fx.first then
			local u = fx.last > fx.first and clamp01((t - fx.first) / (fx.last - fx.first)) or 1
			local v = fx.from + (fx.to - fx.from) * quadOut(u)
			tp.setValue(floor(v + 0.0001))
		end
		if fx.sfx and not fx.whooshed and t >= 0.47 then fx.whooshed = true pcall(fx.sfx, "Whoosh") end
		if not fx.finished and t >= fx.last then
			fx.finished = true
			if fx.sfx then pcall(fx.sfx, "Success") end
			if tp.setValue then tp.setValue(fx.to) end
			finish(fx)
		end
		if not alive and fx.finished and t >= fx.last + 0.1 then
			table.remove(active, i)
			if tp.onDone then task.delay(1.6, tp.onDone) end
		end
	end
	if #active == 0 and conn then conn:Disconnect() conn = nil end
end

-- spec = { kind = "cash"|"rolls", amount = n, amountText = "2,000", origin = Vector2 (screen px), originSize = Vector2,
--   target = { icon = GuiObject, iconScale = UIScale?, box = GuiObject?, boxScale = UIScale?, setValue = fn(v)?,
--              onDone = fn()? }, from = n, to = n, ui = scale factor (the shop's fit scale; 1 if closed),
--   fallbackTarget = Vector2 (where to fly when target.icon is nil), sfx = fn(name)? }
function R.play(spec)
	if not gui then return end
	local ui = spec.ui or 1
	local n = cfg.lite and 10 or 20
	local fx = { t0 = os.clock(), origin = spec.origin, target = spec.target or {}, icons = {}, from = spec.from or 0,
		to = spec.to or 0, amountText = spec.amountText or tostring(spec.amount or 0), ui = ui,
		base = (cfg.lite and 56 or 72) * max(0.55, ui), ghosts = cfg.lite and 1 or 2, p2 = spec.fallbackTarget or spec.origin,
		sfx = spec.sfx }
	local image = spec.kind == "rolls" and (cfg.art.bal_roll or "") or (cfg.art.bal_cash or "")
	local ow = (spec.originSize and spec.originSize.X or 200) / 2
	local oh = (spec.originSize and spec.originSize.Y or 200) / 2
	local first, last = math.huge, 0
	for k = 0, n - 1 do
		local slot
		for _, e in ipairs(pool) do if not e.busy then slot = e break end end
		if not slot then break end -- pool empty: fewer icons, the count-up still runs
		slot.busy = true
		slot.ico.Image = image
		slot.ico.ImageTransparency = 0
		slot.ico.Visible = true
		slot.halo.Visible = true
		for _, gh in ipairs(slot.ghosts) do gh.Image = image gh.ImageTransparency = 0.62 gh.Visible = false end
		slot.ghosts[2].ImageTransparency = 0.78
		local ang = k / n * TAU + rnd:NextNumber(-0.3, 0.3)
		local rx = ow * rnd:NextNumber(0.55, 1.8)
		local ry = oh * rnd:NextNumber(0.45, 1.35)
		local it = { slot = slot, burst = Vector2.new(cos(ang) * rx, sin(ang) * ry), s = rnd:NextNumber(0.6, 1.0),
			rot0 = rnd:NextNumber(-30, 30), spin = rnd:NextNumber(220, 480) * (rnd:NextNumber() < 0.5 and -1 or 1),
			ph = rnd:NextNumber(0, TAU), sweepAt = 0.47 + k * 0.035, dur = rnd:NextNumber(0.52, 0.64),
			bend = rnd:NextNumber(0.25, 0.55), side = (k % 2 == 0) and 1 or -1 }
		local arr = it.sweepAt + it.dur
		first = min(first, arr)
		last = max(last, arr)
		table.insert(fx.icons, it)
	end
	if #fx.icons == 0 then first, last = 0.5, 0.9 end
	fx.first, fx.last = first, last
	table.insert(active, fx)
	if not conn then conn = RunService.RenderStepped:Connect(stepAll) end
end

-- v13: Global 2x Luck bought. There is no counter to fly to, so clovers burst out of the hero card (spinning,
-- flipping, falling with gravity, fading) with a glow pulse, sparkles and a big "+1 HOUR!" that pops and floats up.
-- spec = { origin = Vector2 (screen px), originSize = Vector2, ui = scale, text = "+1 HOUR!", sfx = fn(name)? }
local cel = {}
local celConn
local function stepCel(dt)
	local now = os.clock()
	for i = #cel, 1, -1 do
		local b = cel[i]
		local t = now - b.t0
		local alive = false
		for _, p in ipairs(b.parts) do
			if not p.done then
				local lt = t - p.delay
				if lt >= 0 then
					local e = p.slot.e
					if lt >= p.life then
						p.done = true
						e.Visible = false
						p.slot.busy = false
					else
						alive = true
						e.Visible = true
						local pos = p.p0 + p.v * lt + Vector2.new(0, 0.5 * b.g * lt * lt)
						e.Position = UDim2.fromOffset(pos.X, pos.Y)
						e.Rotation = p.rot0 + p.spin * lt
						local pop = lt < 0.18 and backOut(lt / 0.18, 2.2) or 1
						p.slot.sc.Scale = pop
						local flip = 0.35 + 0.65 * math.abs(cos(lt * p.flip + p.ph))
						e.Size = UDim2.fromOffset(p.size * flip, p.size)
						local fadeAt = p.life * 0.62
						e.ImageTransparency = lt > fadeAt and clamp01((lt - fadeAt) / (p.life - fadeAt)) or 0
					end
				else
					alive = true
				end
			end
		end
		if not alive then table.remove(cel, i) end
	end
	if #cel == 0 and celConn then celConn:Disconnect() celConn = nil end
end

function R.celebrate(spec)
	if not gui then return end
	local ui = spec.ui or 1
	local o = spec.origin or Vector2.new(400, 300)
	local osz = spec.originSize or Vector2.new(420, 160)
	local b = { t0 = os.clock(), parts = {}, g = 1500 * ui }
	local n = #cloverPool
	for k = 1, n do
		local slot = cloverPool[k]
		if not slot.busy then
			slot.busy = true
			local ang = k / n * TAU + rnd:NextNumber(-0.25, 0.25)
			local sp = rnd:NextNumber(380, 820) * ui
			local p0 = o + Vector2.new(cos(ang) * osz.X * 0.18, sin(ang) * osz.Y * 0.18)
			local p = { slot = slot, p0 = p0,
				v = Vector2.new(cos(ang) * sp * 1.35, sin(ang) * sp - rnd:NextNumber(220, 480) * ui),
				rot0 = rnd:NextNumber(0, 360), spin = rnd:NextNumber(360, 760) * (rnd:NextNumber() < 0.5 and -1 or 1),
				flip = rnd:NextNumber(5, 10), ph = rnd:NextNumber(0, TAU), size = rnd:NextNumber(34, 66) * max(0.55, ui),
				life = rnd:NextNumber(1.25, 1.75), delay = (k % 4) * 0.035 }
			slot.e.Position = UDim2.fromOffset(p0.X, p0.Y)
			slot.e.ImageTransparency = 0
			slot.e.Visible = false
			slot.sc.Scale = 0
			table.insert(b.parts, p)
		end
	end
	table.insert(cel, b)
	if not celConn then celConn = RunService.RenderStepped:Connect(stepCel) end
	-- card glow pulse
	local g, gs = R._glow, R._glowScale
	if g then
		g.Position = UDim2.fromOffset(o.X, o.Y)
		g.Size = UDim2.fromOffset(osz.X + 120 * ui, osz.Y + 120 * ui)
		g.ImageTransparency = 1
		g.Visible = true
		gs.Scale = 0.9
		tween(gs, 0.8, { Scale = 1.12 })
		local a = tween(g, 0.2, { ImageTransparency = 0.1 })
		a.Completed:Connect(function()
			local c = tween(g, 0.7, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			c.Completed:Connect(function(st) if st == Enum.PlaybackState.Completed then g.Visible = false end end)
		end)
	end
	-- sparkles flying out
	local ns = cfg.lite and 6 or 10
	for k = 0, ns - 1 do
		local ang = k / ns * TAU + 0.3
		spark(o + Vector2.new(cos(ang) * 40, sin(ang) * 26) * ui, 40 * ui, 0.8, o + Vector2.new(cos(ang) * osz.X * 0.55, sin(ang) * osz.Y * 0.75))
	end
	-- "+1 HOUR!" pops at the card, holds, floats up + fades
	for _, p in ipairs(plusPool) do
		if not p.busy then
			p.busy = true
			local y0 = o.Y - 40 * ui
			p.l.Text = spec.text or "+1 HOUR!"
			p.l.TextSize = math.clamp(floor(64 * ui + 0.5), 26, 80)
			p.l.Size = UDim2.fromOffset(520 * ui, 84 * ui)
			p.l.Position = UDim2.fromOffset(o.X, y0)
			p.l.TextColor3 = Color3.fromRGB(182, 255, 106)
			p.l.TextTransparency = 0
			p.st.Transparency = 0
			p.st.Thickness = math.max(3, 6 * ui)
			p.sc.Scale = 0.3
			p.l.Visible = true
			tween(p.sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.95, function()
				tween(p.l, 1.0, { Position = UDim2.fromOffset(o.X, y0 - 60 * ui), TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				local tw = tween(p.st, 1.0, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				tw.Completed:Connect(function()
					p.l.Visible = false
					p.l.TextColor3 = Color3.new(1, 1, 1)
					p.busy = false
				end)
			end)
			break
		end
	end
	if spec.sfx then pcall(spec.sfx, "Success") end
end

function R.busy() return #active > 0 or #cel > 0 end

return R
