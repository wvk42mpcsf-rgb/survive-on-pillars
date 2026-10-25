-- harness_v13_view.luau <ipad|phone|pc> [out.json]: runs the REAL v13 ShopService + ShopView + ShopHud + ShopFX +
-- ShopRewardFX in Lune with real Instances (every property validated), a mocked lobby HUD / QuestsGUI / RoundUI laid
-- out like his iPad screenshot, emulated property / attribute signals, absolute layout, and a virtual clock.
local roblox = require("@lune/roblox"); local fs = require("@lune/fs"); local luau = require("@lune/luau")
local process = require("@lune/process"); local serde = require("@lune/serde")
local DEV = process.args[1] or "ipad"
local OUT = process.args[2] or ("/tmp/v13on14_" .. DEV .. ".json")
local DIR = "/home/user/tab/work/rbx/patch_shop/v14/"
local V2, C3, U2 = roblox.Vector2, roblox.Color3, roblox.UDim2
local E = roblox.Enum
local PHONE, PC, SHOT = DEV == "phone", DEV == "pc", DEV == "shot"
-- "shot" = his iPad screenshot (1500x1125 px = 1080x810 pt, ROUND STARTING banner measured at y 61..198 pt, scale 0.975)
local VP = PHONE and V2.new(844, 390) or (PC and V2.new(1920, 1080) or (SHOT and V2.new(1080, 810) or V2.new(1180, 820)))
local fails = 0
local function check(c, m) if c then print("PASS", DEV, m) else fails += 1 print("FAIL", DEV, m) end end
local ADV = {}
for b = 32, 126 do ADV[b] = 0.56 end
for _, ch in { "i", "l", "j", "!", ".", ",", ":", "'", "|", " " } do ADV[string.byte(ch)] = 0.26 end
for _, ch in { "M", "W", "m", "w" } do ADV[string.byte(ch)] = 0.85 end

-- ===== virtual clock / task =====
local NOW = 0
local Q = {}
local function sched(at, fn, ...) table.insert(Q, { at = at, fn = fn, a = table.pack(...), seq = #Q + math.random() }) end
local function runCo(fn, ...)
	local co = coroutine.create(fn)
	local ok, e = coroutine.resume(co, ...)
	if not ok then error(debug.traceback(co, tostring(e))) end
end
local function advance(sec)
	local target = NOW + sec
	while true do
		table.sort(Q, function(a, b) if a.at == b.at then return a.seq < b.seq end return a.at < b.at end)
		local j = Q[1]
		if not j or j.at > target then break end
		table.remove(Q, 1)
		NOW = math.max(NOW, j.at)
		runCo(j.fn, table.unpack(j.a, 1, j.a.n))
	end
	NOW = target
end
local task = {
	spawn = function(fn, ...) if type(fn) == "thread" then coroutine.resume(fn, ...) else runCo(fn, ...) end end,
	defer = function(fn, ...) sched(NOW, fn, ...) end,
	delay = function(t, fn, ...) sched(NOW + (t or 0), fn, ...) end,
	wait = function(t) local co = coroutine.running() sched(NOW + (t or 0.03), function() coroutine.resume(co) end) coroutine.yield() return t end,
}

-- ===== signals =====
local CONNS = {}
local function rec(key)
	return { Connect = function(_, fn) CONNS[key] = CONNS[key] or {} table.insert(CONNS[key], fn)
		return { Connected = true, Disconnect = function() for i, f in CONNS[key] do if f == fn then table.remove(CONNS[key], i) break end end end } end,
		Wait = function() end, Fire = function(_, ...) for _, f in table.clone(CONNS[key] or {}) do runCo(f, ...) end end }
end
local function fire(key, ...) for _, f in table.clone(CONNS[key] or {}) do runCo(f, ...) end end
local EVENTS = { MouseEnter = 1, MouseLeave = 1, SelectionGained = 1, SelectionLost = 1, MouseButton1Down = 1, MouseButton1Up = 1,
	Activated = 1, MouseButton1Click = 1, FocusLost = 1, Changed = 1, Destroying = 1, InputBegan = 1, InputEnded = 1, Died = 1 }

-- ===== absolute layout (Position / Size / AnchorPoint / UIScale) =====
local function uiscale(r)
	local s = 1
	for _, c in r:GetChildren() do if c.ClassName == "UIScale" then s *= c.Scale end end
	return s
end
local function absRect(r)
	local p = r.Parent
	if not p or not p:IsA("GuiObject") then
		local s = r:IsA("GuiObject") and r.Size or U2.fromScale(1, 1)
		local size = V2.new(s.X.Scale * VP.X + s.X.Offset, s.Y.Scale * VP.Y + s.Y.Offset)
		local k = r:IsA("GuiObject") and uiscale(r) or 1
		size *= k
		local pos = r:IsA("GuiObject") and V2.new(r.Position.X.Scale * VP.X + r.Position.X.Offset, r.Position.Y.Scale * VP.Y + r.Position.Y.Offset) - r.AnchorPoint * size or V2.zero
		return pos, size, k
	end
	local pp, ps, pk = absRect(p)
	local s = r.Size
	local size = V2.new(s.X.Scale * ps.X + s.X.Offset * pk, s.Y.Scale * ps.Y + s.Y.Offset * pk)
	local k = uiscale(r)
	size *= k
	local pos = pp + V2.new(r.Position.X.Scale * ps.X + r.Position.X.Offset * pk, r.Position.Y.Scale * ps.Y + r.Position.Y.Offset * pk) - r.AnchorPoint * size
	return pos, size, pk * k
end

-- ===== instance wrapper with property / attribute signals =====
local PM = {}
local cache = setmetatable({}, { __mode = "k" })
local function wrap(r)
	if typeof(r) ~= "Instance" then return r end
	if cache[r] then return cache[r] end
	local w = setmetatable({ __real = r }, PM)
	cache[r] = w
	return w
end
local function unwrap(v) if type(v) == "table" and rawget(v, "__real") then return rawget(v, "__real") end return v end
local function key(r, k) return r:GetDebugId() .. ":" .. k end
PM.__index = function(p, k)
	local r = rawget(p, "__real")
	if EVENTS[k] then return rec(key(r, "ev." .. k)) end
	if k == "AbsolutePosition" or k == "AbsoluteSize" then
		if not r:IsA("GuiObject") then return k == "AbsoluteSize" and VP or V2.zero end
		local pos, size = absRect(r)
		return k == "AbsolutePosition" and pos or size
	end
	if k == "GetPropertyChangedSignal" then return function(_, pn) return rec(key(r, "p." .. pn)) end end
	if k == "GetAttributeChangedSignal" then return function(_, an) return rec(key(r, "a." .. an)) end end
	if k == "SetAttribute" then return function(_, an, v) r:SetAttribute(an, v) fire(key(r, "a." .. an)) end end
	if k == "WaitForChild" then return function(_, name) return wrap(r:FindFirstChild(name)) end end
	local ok, v = pcall(function() return r[k] end)
	if not ok then error("GET " .. r.ClassName .. "." .. tostring(k) .. ": " .. tostring(v)) end
	if type(v) == "function" then
		return function(_, ...)
			local args = table.pack(...)
			for i = 1, args.n do args[i] = unwrap(args[i]) end
			local res = table.pack(v(r, table.unpack(args, 1, args.n)))
			for i = 1, res.n do
				if type(res[i]) == "table" and rawget(res[i], "__real") == nil then
					local arr = {}
					for j, x in res[i] do arr[j] = wrap(x) end
					res[i] = arr
				else
					res[i] = wrap(res[i])
				end
			end
			return table.unpack(res, 1, res.n)
		end
	end
	return wrap(v)
end
PM.__newindex = function(p, k, v)
	local r = rawget(p, "__real")
	local old
	pcall(function() old = r[k] end)
	local ok, err = pcall(function() r[k] = unwrap(v) end)
	if not ok then error("SET " .. r.ClassName .. "." .. tostring(k) .. " = " .. tostring(v) .. ": " .. tostring(err)) end
	if old ~= r[k] then fire(key(r, "p." .. k)) end
end

-- ===== the lobby around the shop (names = the real StarterGui tree; layout like his iPad screenshot) =====
local function I(cls, props, parent)
	local o = roblox.Instance.new(cls)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local playerGui = roblox.Instance.new("Folder") playerGui.Name = "PlayerGui"
local s = PHONE and 0.75 or 1
local hud = I("ScreenGui", { Name = "HUD", IgnoreGuiInset = true }, playerGui)
local icons = I("Frame", { Name = "Icons", Size = U2.fromOffset(160 * s, 320 * s), Position = U2.new(0, 20, 0.5, 0), AnchorPoint = V2.new(0, 0.5), BackgroundTransparency = 1 }, hud)
for k = 0, 5 do
	local pnl = I("Frame", { Name = "IconPanel", Size = U2.fromOffset(70 * s, 70 * s), Position = U2.fromOffset((k % 2) * 80 * s, math.floor(k / 2) * 80 * s), BackgroundColor3 = C3.fromRGB(255, 200, 40), BackgroundTransparency = 0 }, icons)
	I("UIStroke", { Thickness = 3, Transparency = 0 }, pnl)
	local b = I("ImageButton", { Name = "Icon", Size = U2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0 }, pnl)
	I("TextLabel", { Name = "Label", Size = U2.new(1, 0, 0, 20), Position = U2.new(0, 0, 1, -18), BackgroundTransparency = 1, Text = ({ "Pass", "Blessings", "Shop", "Roll", "Settings", "Items" })[k + 1], TextTransparency = 0, TextStrokeTransparency = 0.2 }, b)
end
I("Frame", { Name = "SpectateIconPanel", Size = U2.fromOffset(150 * s, 50 * s), Position = U2.fromOffset(0, 250 * s), BackgroundColor3 = C3.fromRGB(70, 70, 90), BackgroundTransparency = 0.1 }, icons)
local cur = I("Frame", { Name = "CurrencyContainer", Size = U2.fromOffset(220 * s, 70 * s), Position = U2.new(0, 20, 0.5, -170 * s), AnchorPoint = V2.new(0, 1), BackgroundTransparency = 1 }, hud)
I("ImageLabel", { Name = "CashBar", Size = U2.new(1, 0, 0, 60 * s), BackgroundTransparency = 1, ImageTransparency = 0 }, cur)
local daily = I("ImageButton", { Name = "DailyRewardsButton", Size = U2.fromOffset(48, 48), Position = U2.fromOffset(PHONE and 110 or 214, 8), BackgroundTransparency = 1, ImageTransparency = 0 }, hud)
I("ImageButton", { Name = "IndexButton", Size = U2.fromOffset(48, 48), Position = U2.fromOffset(PHONE and 162 or 266, 8), BackgroundTransparency = 1, ImageTransparency = 0 }, hud)
I("ImageButton", { Name = "Icon", Size = U2.fromOffset(48, 48), Position = U2.fromOffset(PHONE and 214 or 318, 8), BackgroundTransparency = 1, ImageTransparency = 0 }, hud)
I("Frame", { Name = "DailyRewards", Size = U2.fromScale(0.5, 0.6), Position = U2.fromScale(0.5, 0.5), AnchorPoint = V2.new(0.5, 0.5), Visible = false }, hud)
local quests = I("ScreenGui", { Name = "QuestsGUI", IgnoreGuiInset = true, DisplayOrder = 20 }, playerGui)
local qc = I("Frame", { Name = "Container", AnchorPoint = V2.new(1, 0.5), Position = U2.new(1, 0, 0.5, 0), Size = U2.fromOffset(40, 120), BackgroundColor3 = C3.fromRGB(140, 80, 255), BackgroundTransparency = 0 }, quests)
local roundUI = I("ScreenGui", { Name = "RoundUI", IgnoreGuiInset = true, DisplayOrder = 50 }, playerGui)
local HB = (PHONE and 0.75 * 0.85 or (SHOT and 0.975 or (PC and 1 or 0.92)))
local bannerY = PC and 16 or (SHOT and 61 or 64) -- phone: RoundUI drops it to 16 + (TopInset + 6 - 16) on narrow screens
local shadow = I("Frame", { Name = "BannerShadow", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, bannerY + 4), Size = U2.fromOffset(360, 84), Visible = true }, roundUI)
I("UIScale", { Scale = HB }, shadow)
local banner = I("Frame", { Name = "IntermissionBar", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, bannerY), Size = U2.fromOffset(480, 140), Visible = true }, roundUI)
I("UIScale", { Name = "BannerScale", Scale = HB }, banner)
I("Frame", { Name = "MatchStatusContainer", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, 16), Size = U2.fromOffset(360, 56), Visible = false }, roundUI)
I("Frame", { Name = "WinnerBackdrop", Size = U2.fromScale(1, 1), Visible = false }, roundUI)

-- ===== player / world =====
local pattrs = { Rolls = 38 }
local playerProxy = {}
local player = setmetatable({ Name = "Nguyen", UserId = 681077373, DisplayName = "Nguyen" }, { __index = function(_, k)
	if k == "GetAttribute" then return function(_, a) return pattrs[a] end end
	if k == "SetAttribute" then return function(_, a, v) pattrs[a] = v fire("player:" .. a) end end
	if k == "GetAttributeChangedSignal" then return function(_, a) return rec("player:" .. a) end end
	if k == "WaitForChild" then return function(_, n) if n == "PlayerGui" then return wrap(playerGui) end if n == "leaderstats" then return { FindFirstChild = function(_, c) if c == "Coins" then return { Value = 12450, Changed = rec("coins") } end end, WaitForChild = function() return nil end } end return nil end end
	if k == "FindFirstChildOfClass" then return function() return wrap(playerGui) end end
	if k == "CharacterAdded" then return rec("CharacterAdded") end
	if k == "Character" then return playerProxy.char end
	return nil
end })
local humanoid = { Died = rec("Died") }
playerProxy.char = { WaitForChild = function(_, n) if n == "Humanoid" then return humanoid end end }
local wattrs = {}
local workspaceM = { GetAttribute = function(_, a) return wattrs[a] end, SetAttribute = function(_, a, v) wattrs[a] = v fire("ws:" .. a) end,
	GetAttributeChangedSignal = function(_, a) return rec("ws:" .. a) end, GetServerTimeNow = function() return 1760000000 + NOW end,
	CurrentCamera = { ViewportSize = VP } }
local endsValue = { Value = 0, Name = "GlobalLuckEndsAt", Changed = rec("endsValue") }
local function setEnds(v) endsValue.Value = v fire("endsValue", v) end
local rewardEvent = { OnClientEvent = rec("reward"), IsA = function(_, c) return c == "RemoteEvent" end }
local roundEvent = { OnClientEvent = rec("round") }
local prompts = {}
local cfgEnv = {}
local cfg = luau.load(fs.readFile(DIR .. "ShopConfig.lua"), { environment = cfgEnv, injectGlobals = true })()
local RS = {
	WaitForChild = function(_, n)
		if n == "ShopRewardGranted" then return rewardEvent end
		if n == "GlobalLuckEndsAt" then return endsValue end
		if n == "RoundUIEvent" then return roundEvent end
		if n == "ShopConfig" or n == "DeviceProfile" or n == "SoundManager" then return { __module = n } end
		return nil
	end,
	FindFirstChild = function(_, n)
		if n == "GlobalLuckEndsAt" then return endsValue end
		if n == "RoundUIEvent" then return roundEvent end
		return nil
	end,
}
local coreOn = { PlayerList = PC }
local notes = {}
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = RS,
	RunService = { Heartbeat = rec("Heartbeat"), RenderStepped = rec("RenderStepped") },
	TextService = { GetTextSize = function(_, text, size) local w = 0 for i = 1, #text do w += (ADV[string.byte(text, i)] or 0.56) * size end return V2.new(w, size) end },
	UserInputService = { TouchEnabled = not PC, MouseEnabled = PC },
	GuiService = { GetGuiInset = function() return V2.new(0, 58), V2.new(0, 0) end },
	TweenService = { Create = function(_, obj, info, props)
		local kk = "tw" .. tostring(math.random())
		local cancelled = false
		return { Play = function()
				local t = (type(info) == "table" and info[1]) or 0.2
				sched(NOW + t, function() if cancelled then return end for k2, v in props do obj[k2] = v end fire(kk, E.PlaybackState.Completed) end)
			end,
			Cancel = function() cancelled = true end, Completed = rec(kk) }
	end },
	MarketplaceService = { PromptGamePassPurchase = function(_, _, id) table.insert(prompts, { "pass", id }) end,
		PromptProductPurchase = function(_, _, id) table.insert(prompts, { "product", id }) end,
		PromptGamePassPurchaseFinished = rec("gpf"), PromptProductPurchaseFinished = rec("ppf") },
	StarterGui = { GetCoreGuiEnabled = function(_, t) return coreOn[t.Name] == true end, SetCoreGuiEnabled = function(_, t, on) coreOn[t.Name] = on end,
		SetCore = function(_, n, d) table.insert(notes, d and d.Text or n) end },
}
local game = { GetService = function(_, n) return services[n] or error("no mock service " .. n) end }
local DP = { IsPhone = PHONE, IsTablet = not PHONE and not PC, IsConsole = false, IsTouch = not PC, Viewport = VP,
	Safe = { Left = PHONE and 47 or 0, Right = PHONE and 47 or 0, Top = 0, Bottom = PHONE and 21 or 0 }, Margin = PHONE and 10 or 16,
	TopInset = 58, PanelBoost = 1, HudScale = PHONE and 0.75 or 1, gui = function(_, n) return wrap(playerGui:FindFirstChild(n)) end, onChange = function() end }

local env
local loaded = {}
local function loadModule(name)
	if loaded[name] then return loaded[name] end
	loaded[name] = luau.load(fs.readFile(DIR .. name .. ".lua"), { debugName = name, environment = env, injectGlobals = true })()
	return loaded[name]
end
env = {
	game = game, workspace = workspaceM, script = { Parent = { WaitForChild = function(_, n) return { __module = n } end } },
	require = function(m)
		if type(m) == "table" and m.__module then
			if m.__module == "DeviceProfile" then return DP end
			if m.__module == "ShopConfig" then return cfg end
			if m.__module == "SoundManager" then return { playSFX = function() end } end
			return loadModule(m.__module)
		end
		error("require?")
	end,
	Instance = { new = function(c) return wrap(roblox.Instance.new(c)) end },
	UDim2 = U2, UDim = roblox.UDim, Vector2 = V2, Color3 = C3, Enum = E, ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	TweenInfo = { new = function(...) return { ... } end },
	Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + (b - a) * math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end },
	task = task, UserSettings = function() error("no settings") end, typeof = function(x) if type(x) == "table" and rawget(x, "__real") then return "Instance" end return typeof(x) end,
	warn = function(...) print("[warn]", ...) end, os = { clock = function() return NOW end, time = function() return math.floor(1760000000 + NOW) end, date = os.date },
}

local Shop = loadModule("ShopService")
local gui = roblox.Instance.new("ScreenGui")
gui.Name = "ShopGui" gui.Parent = playerGui gui.IgnoreGuiInset = true gui.Enabled = false gui.DisplayOrder = 191
gui.ZIndexBehavior = E.ZIndexBehavior.Sibling
local G = wrap(gui)
local view = loadModule("ShopView")
view.mount(G, Shop)
advance(0.1)

-- ===== helpers =====
local HIDE = { icons, cur, daily, hud:FindFirstChild("IndexButton"), hud:FindFirstChild("Icon"), qc }
local function snap()
	local t = {}
	for _, o in HIDE do
		local f = {}
		for _, d in { o, table.unpack(o:GetDescendants()) } do
			for _, pn in { "BackgroundTransparency", "ImageTransparency", "TextTransparency", "TextStrokeTransparency", "Transparency" } do
				local ok, v = pcall(function() return d[pn] end)
				if ok and type(v) == "number" then table.insert(f, v) end
			end
		end
		t[o] = { vis = o.Visible, pos = o.Position, fade = f }
	end
	t.core = coreOn.PlayerList
	t.banner = banner.Visible
	return t
end
local function same(a, b)
	for _, o in HIDE do
		local x, y = a[o], b[o]
		if x.vis ~= y.vis or x.pos ~= y.pos or #x.fade ~= #y.fade then return false, o.Name end
		for i = 1, #x.fade do if math.abs(x.fade[i] - y.fade[i]) > 1e-6 then return false, o.Name .. " fade" end end
	end
	if a.core ~= b.core then return false, "PlayerList" end
	return true
end
local function allHidden() for _, o in HIDE do if o.Visible then return false, o.Name end end return true end
local function open() G.Enabled = true advance(0.6) end
local function closeX() local x = gui.Main.Pop.CloseX:FindFirstChild("Close") fire(key(x, "ev.Activated")) advance(0.6) end
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function hero() return find(gui, "Hero_Global2xLuck1h") end

local base = snap()
-- 1) open hides the HUD, keeps RoundUI, centres the panel
open()
local ok, who = allHidden()
check(ok, "open: left grid + Spectate, cash box, 31 / book / face, purple side tab all hidden" .. (ok and "" or (" (" .. tostring(who) .. " visible)")))
check(banner.Visible == true and roundUI.Enabled, "open: ROUND STARTING banner (RoundUI) untouched")
check(coreOn.PlayerList == false, "open: Roblox player list off" .. (PC and " (was on)" or " (was already off)"))
local parked = true
for _, o in HIDE do if o.Position ~= base[o].pos then parked = false end end
check(parked, "hidden items parked at their real positions (DeviceLayout can still move them)")
-- centring
local main = gui.Main
local f = main.Fit.Scale
local h = main.Size.Y.Offset
local cx, cy = main.Position.X.Offset, main.Position.Y.Offset
local EW, EH = (1004 + 60) * f, (h + 86) * f
local boxL = cx - (36 + 502) * f
local boxT = cy - (76 + h / 2) * f
local safeL, safeR = DP.Safe.Left + DP.Margin, VP.X - DP.Safe.Right - DP.Margin
local midX = (safeL + safeR) / 2
local bp, bs = absRect(banner)
local bannerBottom = bp.Y + bs.Y
local panelCX = cx + (0) * f
check(math.abs((boxL + EW / 2) - midX) < 1, string.format("centred horizontally: box centre %.1f vs safe-area centre %.1f", boxL + EW / 2, midX))
local panelL, panelR = cx - 502 * f, cx + 502 * f
check(math.abs((panelL + panelR) / 2 - VP.X / 2) < 30 * f + 1, string.format("panel itself centred on screen: %.0f..%.0f of %d", panelL, panelR, VP.X))
if boxT >= bannerBottom - 0.5 then
	check(true, string.format("shop (incl. Shop! title) starts below the banner: top %.1f >= banner bottom %.1f", boxT, bannerBottom))
else
	print(string.format("NOTE %s: too little room below the banner (bottom %.1f) -> fallback: full-screen centre, drawn above it", DEV, bannerBottom))
	check(gui.DisplayOrder > roundUI.DisplayOrder, "fallback: the shop (DisplayOrder 191) draws above RoundUI (50)")
end
check(boxT + EH <= VP.Y - DP.Safe.Bottom + 0.5 and boxL >= DP.Safe.Left - 0.5 and boxL + EW <= VP.X - DP.Safe.Right + 0.5, "fits inside the safe area")
print(string.format("LAYOUT %s vp=%dx%d fit=%.3f panel=%.0f,%.0f %.0fx%.0f box=%.0f,%.0f %.0fx%.0f banner=%.0f..%.0f",
	DEV, VP.X, VP.Y, f, cx - 502 * f, cy - h / 2 * f, 1004 * f, h * f, boxL, boxT, EW, EH, bp.Y, bannerBottom))
local layout = { vp = { VP.X, VP.Y }, fit = f, cx = cx, cy = cy, h = h, banner = { bp.X, bp.Y, bs.X, bs.Y } }
-- banner leaves while open -> shop glides to full centre
banner.Visible = false shadow.Visible = false
for _ = 1, 60 do fire("Heartbeat", 1 / 60) advance(1 / 60) end
local f2 = main.Fit.Scale
check(f2 >= f - 1e-6, string.format("banner gone -> shop re-centres in the full height (fit %.3f -> %.3f)", f, f2))
layout.fitNoBanner = f2
layout.cyNoBanner = main.Position.Y.Offset
banner.Visible = true shadow.Visible = true
for _ = 1, 90 do fire("Heartbeat", 1 / 60) advance(1 / 60) end
-- 2) LobbyHUDVisibility re-shows the HUD on an Intermission tick while the shop is open
wrap(icons).Visible = true wrap(daily).Visible = true
advance(0.05)
check(not icons.Visible and not daily.Visible, "Intermission tick re-show while open is held back")
-- 3) close with X restores exactly
closeX()
local same1, w1 = same(base, snap())
check(same1, "close (X): every item back exactly (visibility, position, transparencies, player list)" .. (same1 and "" or (" diff " .. tostring(w1))))
-- 4) console B
open()
G:SetAttribute("DP_Close", (gui:GetAttribute("DP_Close") or 0) + 1)
advance(0.6)
check(not gui.Enabled and same(base, snap()), "close (console B / DP_Close): restored exactly")
-- 5) death
open()
fire("Died")
advance(0.6)
check(not gui.Enabled and same(base, snap()), "character died: shop closes, HUD restored exactly")
open()
fire("CharacterAdded", playerProxy.char)
advance(0.6)
check(not gui.Enabled and same(base, snap()), "respawn / reset: shop closes, HUD restored exactly")
-- 6) quick open/close (mid slide-out)
G.Enabled = true advance(0.05) closeX()
check(same(base, snap()), "close mid slide-out: restored exactly")
-- 7) lobby only
open()
player:SetAttribute("InRound", true)
advance(0.6)
check(not gui.Enabled and same(base, snap()), "round pulls the player in (InRound=true): shop closes, HUD restored")
G.Enabled = true advance(0.3)
check(not gui.Enabled and same(base, snap()) and notes[#notes] == "The shop opens in the lobby!", "in a round: the shop won't open (notice shown, HUD untouched)")
player:SetAttribute("InRound", false)
-- 8) a non-participant in the lobby at RoundStart: LobbyHUDVisibility hides the HUD + disables ShopGui -> stays hidden
open()
fire("round", "RoundStart")
for _, c in hud:GetChildren() do if c:IsA("GuiObject") then c.Visible = false end end
G.Enabled = false
advance(0.6)
local stillHidden = true
for _, o in { icons, cur, daily } do if o.Visible then stillHidden = false end end
check(stillHidden, "RoundStart while open (lobby player): HUD stays hidden for the round, as LobbyHUDVisibility wants")
fire("round", "ResetToLobby")
for _, o in HIDE do o.Visible = base[o].vis end
-- 9) preview ownership
for _, a in { "Pass_VIPPass", "Pass_Luck2x", "Pass_AutoRoll", "Pass_FastRollPass", "Pass_Global2xLuck" } do pattrs[a] = true end
open()
local function priceText(card) local t = {} for _, d in card:GetDescendants() do if d.Name == "PriceNum" then table.insert(t, d.Text) end end return t[1] end
check(priceText(find(gui, "Pass_VIPPass")) == "399" and priceText(find(gui, "Pass_FastRollPass")) == "49", "PreviewIgnoreOwnership=true: owned passes show prices (VIP 399, Fast Roll 49)")
local hb = find(hero(), "Buy")
fire(key(hb, "ev.Activated"))
check(prompts[#prompts] and prompts[#prompts][1] == "product" and prompts[#prompts][2] == 3717583297, "hero tap prompts the developer product 3717583297")
fire(key(find(find(gui, "Pass_VIPPass"), "Buy"), "ev.Activated"))
check(prompts[#prompts][1] == "pass" and prompts[#prompts][2] == 2026082316, "owned pass still prompts in preview (Roblox will say already owned)")
closeX()
cfg.PreviewIgnoreOwnership = false
open()
check(priceText(find(gui, "Pass_VIPPass")) == "Owned!" and priceText(hero()) == "2,499", "PreviewIgnoreOwnership=false: passes say Owned!, Global 2x Luck still shows 2,499")
closeX()
cfg.PreviewIgnoreOwnership = true
-- 10) countdown tag
local function tag() return find(hero(), "TagText").Text end
open()
check(tag() == "NEW!", "tag NEW! while global luck is off")
setEnds(math.floor(1760000000 + NOW) + 2531)
advance(0.01)
check(tag() == "ACTIVE! 42:11" or tag() == "ACTIVE! 42:10", "active: " .. tag())
local t1 = tag()
advance(1.0)
check(tag() ~= t1 and tag():match("^ACTIVE! 42:%d%d$") ~= nil, "ticks every second: " .. t1 .. " -> " .. tag())
setEnds(math.floor(1760000000 + NOW) + 3910)
advance(1.0)
check(tag():match("^ACTIVE! 1:05:0%d$") ~= nil, "over an hour: " .. tag())
local tw = find(hero(), "Tag")
local right = tw.Position.X.Offset + tw.Size.X.Offset / 2
check(math.abs(right - 937) < 0.01 and tw.Size.X.Offset > 100, string.format("tag grows left from x=937 (w=%d) so it never clips", tw.Size.X.Offset))
layout.tag = tag()
setEnds(1760000000 + NOW + 2)
advance(3.2)
check(tag() == "NEW!", "back to NEW! when it runs out")
-- 11) purchase celebration
setEnds(1760000000 + NOW + 3600)
fire("reward", { type = "globalluck", amount = 3600, key = "Global2xLuck1h", endsAt = 1760000000 + NOW + 3600 })
advance(0.3)
local rfx = playerGui:FindFirstChild("RewardFX")
local clov, plus = 0, nil
if rfx then for _, d in rfx:GetChildren() do if d.Name == "Clover" and d.Visible then clov += 1 end if d.Name == "PlusText" and d.Visible then plus = d.Text end end end
-- clovers are driven by RenderStepped
for _ = 1, 10 do fire("RenderStepped", 1 / 60) advance(1 / 60) end
clov = 0
for _, d in rfx:GetChildren() do if d.Name == "Clover" and d.Visible then clov += 1 end end
check(clov >= 10 and plus == "+1 HOUR!", string.format("purchase: %d clovers burst + \"%s\"", clov, tostring(plus)))
check(tag():match("^ACTIVE! 59:5%d$") ~= nil or tag():match("^ACTIVE! 1:00:00$") ~= nil, "after the buy the tag counts down from 1 h: " .. tag())
for _ = 1, 140 do fire("RenderStepped", 1 / 60) advance(1 / 60) end
clov = 0
for _, d in rfx:GetChildren() do if d.Name == "Clover" and d.Visible then clov += 1 end end
check(clov == 0, "clovers all gone after ~2.5 s (pool returned)")
closeX()
check(same(base, snap()), "final close: restored exactly")
-- desc text
local desc = find(hero(), "Desc")
layout.desc = desc.Text
check(desc.Text == "2x luck for EVERYONE in\nthe World for 1 hour!", "hero description (2 lines): " .. desc.Text:gsub("\n", " / "))
-- dump the open state for rendering: shop open, active tag
open()
setEnds(1760000000 + NOW + 2530)
advance(1.1)
for _ = 1, 30 do fire("Heartbeat", 1 / 60) advance(1 / 60) end
local function enc(v)
	local t = typeof(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if t == "UDim" then return { v.Scale, v.Offset } end
	if t == "Vector2" then return { v.X, v.Y } end
	if t == "Color3" then return { v.R, v.G, v.B } end
	if t == "ColorSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end return o end
	if t == "NumberSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value }) end return o end
	if t == "EnumItem" then return v.Name end
	return v
end
local PROPS = { "Size", "Position", "AnchorPoint", "Rotation", "Visible", "ZIndex", "BackgroundColor3", "BackgroundTransparency",
	"ClipsDescendants", "Image", "ImageColor3", "ImageTransparency", "ScaleType", "TileSize", "ImageRectOffset", "ImageRectSize",
	"Text", "TextSize", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "LineHeight", "Font", "PlaceholderText",
	"CornerRadius", "Thickness", "Color", "Transparency", "ApplyStrokeMode", "Offset", "Scale", "CanvasSize", "ScrollBarThickness",
	"ScrollBarImageColor3", "Enabled", "DisplayOrder" }
local function dump(i)
	local o = { c = i.ClassName, n = i.Name, p = {}, k = {} }
	for _, pn in PROPS do local ok, v = pcall(function() return i[pn] end) if ok and v ~= nil then o.p[pn] = enc(v) end end
	for _, ch in i:GetChildren() do table.insert(o.k, dump(ch)) end
	return o
end
layout.hidden = {}
for _, o in HIDE do local p, sz = absRect(o) table.insert(layout.hidden, { o.Name, o.Visible, p.X, p.Y, sz.X, sz.Y }) end
fs.writeFile(OUT, serde.encode("json", { shop = dump(gui), layout = layout }))
print(fails == 0 and ("ALL VIEW CHECKS PASSED " .. DEV) or ("FAILURES " .. DEV .. ": " .. fails))
