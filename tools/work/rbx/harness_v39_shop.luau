-- harness_v14_view.luau (v14: real DeviceProfile numbers, real RoundUI geometry incl. the invisible KillFeedContainer, TopbarInset)
-- was harness_v13_view.luau <ipad|phone|pc> [out.json]: runs the REAL v13 ShopService + ShopView + ShopHud + ShopFX +
-- ShopRewardFX in Lune with real Instances (every property validated), a mocked lobby HUD / QuestsGUI / RoundUI laid
-- out like his iPad screenshot, emulated property / attribute signals, absolute layout, and a virtual clock.
local roblox = require("@lune/roblox"); local fs = require("@lune/fs"); local luau = require("@lune/luau")
local process = require("@lune/process"); local serde = require("@lune/serde")
local DEV = process.args[1] or "ipad"
local OUT = process.args[2] or ("/tmp/v39shop_" .. DEV .. ".json")
local DIR = "/home/user/tab/work/rbx/patch_gui/v15/"
local DIR14 = "/home/user/tab/work/rbx/patch_shop/v14/"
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
	Activated = 1, MouseButton1Click = 1, FocusLost = 1, Changed = 1, Destroying = 1, InputBegan = 1, InputEnded = 1, Died = 1, ChildAdded = 1, DescendantAdded = 1 }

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
	if p:IsA("ScrollingFrame") then pos -= p.CanvasPosition * pk end -- v39: children move with the canvas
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
-- real DeviceProfile numbers for this screen (compute() in ReplicatedStorage.DeviceProfile)
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
local SHORT = math.min(VP.X, VP.Y)
local HUDS = PHONE and clamp(SHORT / 520, 0.62, 0.8) or (PC and clamp(math.min(VP.Y / 1000, VP.X / 1500), 0.72, 1) or clamp(SHORT / 850, 0.8, 1))
local SAFE_L = PHONE and 47 or 0
-- RoundUILocalScript: HB() = HudScale * (phone 0.85); BY() drops the banner below the top bar on narrow screens
local HB = HUDS * (PHONE and 0.85 or 1)
local BYV = ((VP.X / 2 - 480 * HB / 2) < 390 + SAFE_L) and math.max(0, 58 + 6 - 16) or 0
local bannerY = 16 + BYV
local shadow = I("Frame", { Name = "BannerShadow", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, 20 + BYV), Size = U2.fromOffset(360, 84), Visible = true }, roundUI)
I("UIScale", { Scale = HB }, shadow)
local banner = I("Frame", { Name = "IntermissionBar", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, bannerY), Size = U2.fromOffset(480, 140), Visible = true }, roundUI)
I("UIScale", { Name = "BannerScale", Scale = HB }, banner)
I("Frame", { Name = "MatchStatusContainer", AnchorPoint = V2.new(0.5, 0), Position = U2.new(0.5, 0, 0, 16), Size = U2.fromOffset(360, 56), Visible = false }, roundUI)
-- the culprit in v13: always Visible, fully transparent, top-right, 320x300
I("Frame", { Name = "KillFeedContainer", AnchorPoint = V2.new(1, 0), Position = U2.new(1, -20, 0, 16), Size = U2.fromOffset(320, 300), BackgroundTransparency = 1, Visible = true }, roundUI)
I("Frame", { Name = "CenterPopup", AnchorPoint = V2.new(0.5, 0.5), Position = U2.fromScale(0.5, 0.38), Size = U2.fromOffset(520, 120), Visible = false }, roundUI)
I("Frame", { Name = "WinnerBackdrop", Size = U2.fromScale(1, 1), Visible = false }, roundUI)

-- v15: the rest of the game's ScreenGuis (all must go while the shop is open) + Roblox's own TouchGui (stays)
local crosshair = I("ScreenGui", { Name = "CrosshairUI", IgnoreGuiInset = true, DisplayOrder = 999 }, playerGui)
I("Frame", { Name = "Cross", Size = U2.fromOffset(10, 10), Position = U2.fromScale(0.5, 0.5) }, crosshair)
local playerCard = I("ScreenGui", { Name = "PlayerCard", Enabled = true }, playerGui)
local backpack = I("ScreenGui", { Name = "BackpackGui", Enabled = true }, playerGui)
local touch = I("ScreenGui", { Name = "TouchGui", Enabled = true }, playerGui)
local blessingsGui = I("ScreenGui", { Name = "BlessingsGUI", Enabled = false }, playerGui)
local OTHERS = { hud, quests, roundUI, crosshair, playerCard, backpack }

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
	PanelHud = { __module = "PanelHud" },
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
		if n == "PanelHud" then return { __module = "PanelHud" } end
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
	GuiService = { GetGuiInset = function() return V2.new(0, 58), V2.new(0, 0) end, TopbarInset = roblox.Rect.new(V2.new(PHONE and 150 or 250, 0), V2.new(VP.X - 60, 58)) },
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
	Safe = { Left = SAFE_L, Right = SAFE_L, Top = 0, Bottom = PHONE and 21 or 0 }, Margin = PHONE and 6 or (PC and 16 or 14),
	TopInset = 58, PanelBoost = (not PHONE and not PC) and 1.1 or 1, HudScale = HUDS, gui = function(_, n) return wrap(playerGui:FindFirstChild(n)) end, onChange = function() end }

local env
local loaded = {}
local function loadModule(name)
	if loaded[name] then return loaded[name] end
	local path = (name == "ShopView") and "/home/user/tab/work/rbx/patch_gui/v39/ShopView.lua" or (fs.isFile(DIR .. name .. ".lua") and (DIR .. name .. ".lua") or (DIR14 .. name .. ".lua"))
	loaded[name] = luau.load(fs.readFile(path), { debugName = name, environment = env, injectGlobals = true })()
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

local function guisOn() local t = {} for _, g in OTHERS do t[g.Name] = g.Enabled end t.TouchGui = touch.Enabled t.BlessingsGUI = blessingsGui.Enabled return t end
local baseGuis = guisOn()
local function guisSame() local b = guisOn() for k, v in baseGuis do if b[k] ~= v then return false, k end end return true end
-- 1) open: lobby HUD slides away, then EVERY other game GUI goes off (RoundUI included); TouchGui stays
open()
local ok, who = allHidden()
check(ok, "open: left grid + Spectate, cash box, 31 / book / face, purple side tab all hidden" .. (ok and "" or (" (" .. tostring(who) .. " visible)")))
local allOff = true
for _, g in OTHERS do if g.Enabled then allOff = false print("  still on:", g.Name) end end
check(allOff, "open: every other ScreenGui off (HUD, QuestsGUI, RoundUI banner/timer/kill feed, CrosshairUI, PlayerCard, hotbar)")
check(not roundUI.Enabled, "open: RoundUI (ROUND STARTING banner, timer, players-left, kill feed) hidden")
check(touch.Enabled, "open: Roblox's TouchGui (joystick) left alone")
check(coreOn.PlayerList == false, "open: Roblox player list off" .. (PC and " (was on)" or " (was already off)"))
local parked = true
for _, o in HIDE do if o.Position ~= base[o].pos then parked = false end end
check(parked, "hidden items parked at their real positions (DeviceLayout can still move them)")
-- 2) layout: centred below Roblox's top bar only, 16 pt margins
local main = gui.Main
local f = main.Fit.Scale
local GAP = 16
local TOPBAR = 58
local mm = PHONE and math.max(6, DP.Margin) or GAP
local freeL, freeR = DP.Safe.Left + mm, VP.X - DP.Safe.Right - mm
local freeT = TOPBAR + mm
local freeB = VP.Y - DP.Safe.Bottom - mm
local pop = main.Pop
local function union()
	local uL, uT, uR, uB = math.huge, math.huge, -math.huge, -math.huge
	for _, c in pop:GetChildren() do
		if c:IsA("GuiObject") and c.Visible and c.Name ~= "Toast" then
			local p, sz = absRect(c)
			uL, uT, uR, uB = math.min(uL, p.X), math.min(uT, p.Y), math.max(uR, p.X + sz.X), math.max(uB, p.Y + sz.Y)
		end
	end
	return uL, uT, uR, uB
end
local uL, uT, uR, uB = union()
local pp, ps = absRect(pop.Panel)
local xp, xs = absRect(pop.CloseX)
print(string.format("RECTS %s fit=%.3f union=%.1f,%.1f..%.1f,%.1f panel=%.1f,%.1f..%.1f,%.1f X=%.1f,%.1f free=%.1f..%.1f", DEV, f, uL, uT, uR, uB, pp.X, pp.Y, pp.X + ps.X, pp.Y + ps.Y, xp.X, xp.Y, freeT, freeB))
local inScreen = uL >= freeL - 0.5 and uR <= freeR + 0.5 and uT >= freeT - 0.5 and uB <= freeB + 0.5
check(inScreen, string.format("whole shop incl. basket / Shop! / balances / X inside the free area (%d pt clear of the top bar and the edges)", mm))
check(xp.Y >= TOPBAR + mm - 0.5, "X button below Roblox's top bar")
check(math.abs((pp.X + ps.X / 2) - (freeL + freeR) / 2) <= 4, string.format("panel centred horizontally: %.1f vs %.1f", pp.X + ps.X / 2, (freeL + freeR) / 2))
check(math.abs((uT + uB) / 2 - (freeT + freeB) / 2) <= 4, string.format("shop (incl. overhang) centred vertically below the top bar: %.1f vs %.1f", (uT + uB) / 2, (freeT + freeB) / 2))
check(math.abs((uT - freeT) - (freeB - uB)) <= 8 or math.abs(uR - uL - (freeR - freeL)) <= 2, string.format("equal margins top %.1f / bottom %.1f (or width-bound)", uT - freeT, freeB - uB))
local layout = { vp = { VP.X, VP.Y }, fit = f, union = { uL, uT, uR, uB }, free = { freeL, freeT, freeR, freeB }, panel = { pp.X, pp.Y, ps.X, ps.Y } }
-- 3) stability: 120 frames while RoundUI's banner tweens its scale / size and the kill feed changes -> no move, no rescale
local p0, s0, h0 = main.Position, main.Fit.Scale, main.Size
local moved = 0
local bs = banner:FindFirstChild("BannerScale")
for i = 1, 120 do
	wrap(bs).Scale = HB * (1 + 0.08 * math.sin(i / 6))
	wrap(banner).Size = U2.fromOffset(480 + (i % 7), 140 + (i % 5))
	fire("Heartbeat", 1 / 60) fire("RenderStepped", 1 / 60) advance(1 / 60)
	if main.Position ~= p0 or main.Fit.Scale ~= s0 or main.Size ~= h0 then moved += 1 end
end
wrap(bs).Scale = HB wrap(banner).Size = U2.fromOffset(480, 140)
check(moved == 0, string.format("stable: 0 position / scale changes over 120 frames while the banner animates (got %d)", moved))
-- RoundUI's own script turns its gui back on while the shop is open -> held off, comes back on close
wrap(roundUI).Enabled = true
advance(0.05)
check(not roundUI.Enabled, "RoundUI re-enabled by its script while open: held off")
-- a new ScreenGui appears while open (a popup) -> off too
local popupGui = I("ScreenGui", { Name = "SomePopup", Enabled = true }, playerGui)
fire(key(playerGui, "ev.ChildAdded"), wrap(popupGui))
advance(0.05)
check(not popupGui.Enabled, "a ScreenGui added while the shop is open is switched off too")
-- 4) LobbyHUDVisibility re-shows the HUD on an Intermission tick while the shop is open
wrap(icons).Visible = true wrap(daily).Visible = true
advance(0.05)
check(not icons.Visible and not daily.Visible, "Intermission tick re-show while open is held back")
-- 5) close with X restores exactly
closeX()
local same1, w1 = same(base, snap())
check(same1, "close (X): every HUD item back exactly (visibility, position, transparencies, player list)" .. (same1 and "" or (" diff " .. tostring(w1))))
local sg1, wg1 = guisSame()
check(sg1, "close (X): every ScreenGui back on exactly as before (RoundUI, CrosshairUI, ...)" .. (sg1 and "" or (" diff " .. tostring(wg1))))
check(popupGui.Enabled, "the popup that appeared while open is back on")
popupGui.Parent = nil
-- open / close again: layout identical (computed once per open, same answer)
open()
check(main.Position == p0 and main.Fit.Scale == s0, "re-open: identical layout")
closeX()
-- 6) console B
open()
G:SetAttribute("DP_Close", (gui:GetAttribute("DP_Close") or 0) + 1)
advance(0.6)
check(not gui.Enabled and same(base, snap()) and guisSame(), "close (console B / DP_Close): restored exactly")
-- 7) death / respawn
open()
fire("Died")
advance(0.6)
check(not gui.Enabled and same(base, snap()) and guisSame(), "character died: shop closes, everything restored exactly")
open()
fire("CharacterAdded", playerProxy.char)
advance(0.6)
check(not gui.Enabled and same(base, snap()) and guisSame(), "respawn / reset: shop closes, everything restored exactly")
-- 8) quick open/close (mid slide-out)
G.Enabled = true advance(0.05) closeX()
check(same(base, snap()) and guisSame(), "close mid slide-out: restored exactly")
-- 9) lobby only
open()
player:SetAttribute("InRound", true)
advance(0.6)
check(not gui.Enabled and same(base, snap()) and guisSame(), "round pulls the player in (InRound=true): shop closes, everything restored")
G.Enabled = true advance(0.3)
check(not gui.Enabled and same(base, snap()) and notes[#notes] == "The shop opens in the lobby!", "in a round: the shop won't open (notice shown, HUD untouched)")
player:SetAttribute("InRound", false)
-- 10) a lobby player at RoundStart: LobbyHUDVisibility hides the HUD + disables ShopGui -> HUD stays hidden, RoundUI back
open()
fire("round", "RoundStart")
for _, c in hud:GetChildren() do if c:IsA("GuiObject") then c.Visible = false end end
G.Enabled = false
advance(0.6)
local stillHidden = true
for _, o in { icons, cur, daily } do if o.Visible then stillHidden = false end end
check(stillHidden, "RoundStart while open (lobby player): HUD stays hidden for the round, as LobbyHUDVisibility wants")
check(roundUI.Enabled, "RoundStart while open: RoundUI comes back (round banner / timer visible in the round)")
fire("round", "ResetToLobby")
for _, o in HIDE do o.Visible = base[o].vis end
-- 11) preview ownership + product prompt (unchanged from v14)
for _, a in { "Pass_VIPPass", "Pass_Luck2x", "Pass_AutoRoll", "Pass_FastRollPass", "Pass_Global2xLuck" } do pattrs[a] = true end
open()
local function priceText(card) local t = {} for _, d in card:GetDescendants() do if d.Name == "PriceNum" then table.insert(t, d.Text) end end return t[1] end
check(priceText(find(gui, "Pass_VIPPass")) == "399" and priceText(find(gui, "Pass_FastRollPass")) == "49", "PreviewIgnoreOwnership=true: owned passes show prices (VIP 399, Fast Roll 49)")
fire(key(find(hero(), "Buy"), "ev.Activated"))
check(prompts[#prompts] and prompts[#prompts][1] == "product" and prompts[#prompts][2] == 3717583297, "hero tap prompts the developer product 3717583297")
closeX()
local function tag() return find(hero(), "TagText").Text end
open()
check(tag() == "NEW!", "tag NEW! while global luck is off")
setEnds(math.floor(1760000000 + NOW) + 2531)
advance(1.0)
check(tag():match("^ACTIVE! 42:%d%d$") ~= nil, "countdown: " .. tag())
setEnds(0)
advance(1.1)
closeX()
check(same(base, snap()) and guisSame(), "final close: restored exactly")
-- dump the open state for rendering
open()
advance(1.1)
local mf = find(gui, "MoreFade")
check(mf ~= nil, "bottom 'more below' fade present")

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
	"ScrollBarImageColor3", "Enabled", "DisplayOrder", "CanvasPosition" }
local function dump(i)
	local o = { c = i.ClassName, n = i.Name, p = {}, k = {} }
	for _, pn in PROPS do local ok, v = pcall(function() return i[pn] end) if ok and v ~= nil then o.p[pn] = enc(v) end end
	for _, ch in i:GetChildren() do table.insert(o.k, dump(ch)) end
	return o
end
-- ===== v39: OpenSection (Buy Rolls -> Cash & Rolls; HUD cash + -> Cash) =====
do
	if gui.Enabled then closeX() end
	local function headerY(word)
		for _, h in find(gui, "List"):GetChildren() do
			if h.Name == "Header" then
				for _, d in h:GetDescendants() do if d:IsA("TextLabel") and d.Text == word then return h.Position.Y.Offset end end
			end
		end
	end
	local yb, yc, yr, yk = headerY("Passes!"), headerY("Cash!"), headerY("Rolls!"), headerY("Codes!")
	local list = find(gui, "List")
	G:SetAttribute("OpenSection", "rolls") open()
	local winH = gui.Main.Size.Y.Offset - 10
	local cy = list.CanvasPosition.Y
	print(string.format("SECTION %s rolls: canvas y %.0f, window %d; headers cash %s rolls %s codes %s", DEV, cy, winH, tostring(yc), tostring(yr), tostring(yk)))
	check(yc and yr and yk and cy > 0, "Buy Rolls: the list is scrolled past Global 2x Luck")
	check(yr >= cy and (yk - 14 - 16) <= cy + winH, "Buy Rolls: the Rolls header and the whole Rolls row are in view")
	check(cy >= yc - 1, "Buy Rolls: Global 2x Luck / Passes are out of view (starts at Cash or below)")
	if not PHONE then check(yc >= cy - 6, string.format("Buy Rolls (iPad/PC): Cash header in view too (%.0f px clipped)", math.max(0, cy - yc))) end
	check(gui:GetAttribute("OpenSection") == nil, "OpenSection cleared after use")
	closeX()
	G:SetAttribute("OpenSection", "cash") open()
	local cy2 = list.CanvasPosition.Y
	check(math.abs(cy2 - (yc - 14)) < 1, string.format("cash +: opens on the Cash header, 14 px below the top (%.0f vs %.0f)", cy2, yc))
	closeX()
	open()
	check(list.CanvasPosition.Y == 0, "plain Shop button still opens at the top")
	closeX()
	G:SetAttribute("OpenSection", "rolls") open()
	advance(1.5)
	check(math.abs(list.CanvasPosition.Y - cy) < 1, "the re-apply after the pop keeps the same spot")
end
layout.hidden = {}
for _, o in HIDE do local p, sz = absRect(o) table.insert(layout.hidden, { o.Name, o.Visible, p.X, p.Y, sz.X, sz.Y }) end
fs.writeFile(OUT, serde.encode("json", { shop = dump(gui), layout = layout }))
print(fails == 0 and ("ALL VIEW CHECKS PASSED " .. DEV) or ("FAILURES " .. DEV .. ": " .. fails))
