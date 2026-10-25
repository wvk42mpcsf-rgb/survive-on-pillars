
-- harness_v12.luau: run ShopView.mount (v12) outside Roblox with mocked services, using REAL Lune Instances
-- (so every property name / type the view sets is validated), then dump the built GUI tree to JSON.
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local PHONE = process.args[1] == "phone"
local OUT = process.args[2] or "/tmp/v12_tree.json"
local DIR = "/home/user/tab/work/rbx/patch_shop/v14/"
local V2, C3, U2 = roblox.Vector2, roblox.Color3, roblox.UDim2
QUEUE = {}
ENUMS = roblox.Enum
local CLOCK = 0
local ADV = {[32]=0.2530,[33]=0.2670,[34]=0.4291,[35]=0.7491,[36]=0.4750,[37]=0.8380,[38]=0.7480,[39]=0.2080,[40]=0.3841,[41]=0.3841,[42]=0.5030,[43]=0.5270,[44]=0.2380,[45]=0.4330,[46]=0.2370,[47]=0.5259,[48]=0.6080,[49]=0.4070,[50]=0.6091,[51]=0.6080,[52]=0.5920,[53]=0.5300,[54]=0.5600,[55]=0.5609,[56]=0.5820,[57]=0.5600,[58]=0.2380,[59]=0.2370,[60]=0.6270,[61]=0.4780,[62]=0.6270,[63]=0.5120,[64]=0.9080,[65]=0.7650,[66]=0.6459,[67]=0.6791,[68]=0.7041,[69]=0.6380,[70]=0.6370,[71]=0.7141,[72]=0.6991,[73]=0.2570,[74]=0.5491,[75]=0.6391,[76]=0.5870,[77]=0.8700,[78]=0.7200,[79]=0.7750,[80]=0.6320,[81]=0.8300,[82]=0.6309,[83]=0.5830,[84]=0.7309,[85]=0.7259,[86]=0.7830,[87]=0.9991,[88]=0.7409,[89]=0.6859,[90]=0.6430,[91]=0.3480,[92]=0.5280,[93]=0.3480,[94]=0.5259,[95]=0.8259,[96]=0.4820,[97]=0.5959,[98]=0.5920,[99]=0.5170,[100]=0.5980,[101]=0.5730,[102]=0.4500,[103]=0.5850,[104]=0.6050,[105]=0.2550,[106]=0.2520,[107]=0.5359,[108]=0.3270,[109]=0.8509,[110]=0.6059,[111]=0.6000,[112]=0.5820,[113]=0.5820,[114]=0.4570,[115]=0.4891,[116]=0.4491,[117]=0.6059,[118]=0.6380,[119]=0.7930,[120]=0.5670,[121]=0.6041,[122]=0.5859,[123]=0.3809,[124]=0.2170,[125]=0.3809,[126]=0.6509}

local CONNS = {}
local function rec(key)
	return { Connect = function(_, fn) CONNS[key] = CONNS[key] or {} table.insert(CONNS[key], fn) return { Disconnect = function() for i, f in CONNS[key] do if f == fn then table.remove(CONNS[key], i) break end end end, Connected = true } end,
		Wait = function() end, Fire = function(_, ...) for _, f in table.clone(CONNS[key] or {}) do f(...) end end }
end
local function fire(key, ...) for _, f in table.clone(CONNS[key] or {}) do f(...) end end
local mockSignal = rec("misc")
local EVENTS = { MouseEnter = 1, MouseLeave = 1, SelectionGained = 1, SelectionLost = 1, MouseButton1Down = 1, MouseButton1Up = 1,
	Activated = 1, MouseButton1Click = 1, FocusLost = 1, Changed = 1, Destroying = 1, InputBegan = 1, InputEnded = 1 }
local PM = {}
local function wrap(r)
	if typeof(r) ~= "Instance" then return r end
	return setmetatable({ __real = r }, PM)
end
local function unwrap(v)
	if type(v) == "table" and rawget(v, "__real") then return rawget(v, "__real") end
	return v
end
PM.__index = function(p, k)
	local r = rawget(p, "__real")
	if EVENTS[k] then return rec(r:GetFullName() .. "." .. k) end
	if k == "AbsolutePosition" or k == "AbsoluteSize" or k == "AbsoluteCanvasSize" or k == "AbsoluteWindowSize" then return V2.new(0, 0) end
	if k == "GetPropertyChangedSignal" or k == "GetAttributeChangedSignal" then return function(_, pn) return rec(r:GetFullName() .. ":" .. pn) end end
	if k == "WaitForChild" then return function(_, name) return wrap(r:FindFirstChild(name)) end end
	if k == "IgnoreGuiInset" then return true end
	local ok, v = pcall(function() return r[k] end)
	if not ok then error("GET " .. r.ClassName .. "." .. tostring(k) .. ": " .. tostring(v)) end
	if type(v) == "function" then
		return function(_, ...)
			local args = { ... }
			for i, a in args do args[i] = unwrap(a) end
			local res = { v(r, table.unpack(args)) }
			for i, x in res do res[i] = wrap(x) end
			return table.unpack(res)
		end
	end
	return wrap(v)
end
PM.__newindex = function(p, k, v)
	local r = rawget(p, "__real")
	local ok, err = pcall(function() r[k] = unwrap(v) end)
	if not ok then error("SET " .. r.ClassName .. "." .. tostring(k) .. " = " .. tostring(v) .. ": " .. tostring(err)) end
end

local playerGui = roblox.Instance.new("Folder")
playerGui.Name = "PlayerGui"
local player = { Name = "Tester", UserId = 1,
	GetAttribute = function() return nil end, GetAttributeChangedSignal = function() return mockSignal end,
	WaitForChild = function(_, n) if n == "PlayerGui" then return wrap(playerGui) end end }
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = { WaitForChild = function(_, n) return { __module = n } end, FindFirstChild = function() return nil end },
	RunService = { Heartbeat = rec("Heartbeat"), RenderStepped = rec("RenderStepped") },
	TextService = { GetTextSize = function(_, text, size)
		local w = 0
		for i = 1, #text do w += (ADV[string.byte(text, i)] or 0.55) * size end
		return V2.new(w, size)
	end },
	UserInputService = { TouchEnabled = PHONE, MouseEnabled = not PHONE },
	GuiService = { GetGuiInset = function() return V2.new(0, 58), V2.new(0, 0) end },
	TweenService = { Create = function(_, obj, info, props)
		local key = "tween" .. tostring(math.random())
		return { Play = function() for k2, v in props do obj[k2] = v end table.insert(QUEUE, function() fire(key, ENUMS.PlaybackState.Completed) end) end,
			Cancel = function() end, Completed = rec(key) }
	end },
}
QUEUE = QUEUE or {}
local game = { GetService = function(_, n) return services[n] or error("no mock service " .. n) end }

local DP = { IsPhone = PHONE, IsTablet = not PHONE, IsConsole = false, IsTouch = true, Viewport = PHONE and V2.new(844, 390) or V2.new(1180, 820),
	Safe = { Left = PHONE and 47 or 0, Right = PHONE and 47 or 0, Top = 0, Bottom = PHONE and 21 or 0 }, Margin = PHONE and 10 or 16,
	TopInset = 58, PanelBoost = 1, HudScale = PHONE and 0.75 or 1,
	gui = function() return nil end, onChange = function(fn) fn() end }

local env
local loaded = {}
local function loadModule(name)
	if loaded[name] then return loaded[name] end
	local src = fs.readFile(DIR .. name .. ".lua")
	local fn = luau.load(src, { debugName = name, environment = env, injectGlobals = true })
	loaded[name] = fn()
	return loaded[name]
end
local function req(m)
	if type(m) == "table" and m.__module then
		if m.__module == "DeviceProfile" then return DP end
		if m.__module == "ShopFX" or m.__module == "ShopRewardFX" then return loadModule(m.__module) end
		error("module not mocked: " .. m.__module)
	end
	error("require of unknown thing")
end
env = {
	game = game, workspace = { GetAttribute = function() return nil end }, script = { Parent = { WaitForChild = function(_, n) return { __module = n } end } },
	require = req, Instance = { new = function(c) return wrap(roblox.Instance.new(c)) end },
	UDim2 = U2, UDim = roblox.UDim, Vector2 = V2, Color3 = C3, Enum = roblox.Enum, ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	TweenInfo = { new = function(...) return { ... } end },
	Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + (b - a) * math.random() end } end },
	task = { spawn = function(f, ...) local a = { ... } table.insert(QUEUE, function() f(table.unpack(a)) end) end,
		delay = function(_, f, ...) local a = { ... } table.insert(QUEUE, function() f(table.unpack(a)) end) end,
		defer = function(f, ...) local a = { ... } table.insert(QUEUE, function() f(table.unpack(a)) end) end, wait = function() end },
	os = { clock = function() return CLOCK end, time = os.time },
	UserSettings = function() error("no settings") end, typeof = typeof, warn = print,
}

-- Shop mock with the REAL v12 ShopConfig
local cfg = luau.load(fs.readFile(DIR .. "ShopConfig.lua"), { environment = {}, injectGlobals = true })()
local function signal() return { Connect = function() return { Disconnect = function() end } end, Fire = function() end } end
local Shop = { Config = cfg, Catalog = cfg.Catalog, Art = cfg.Art }
function Shop.format(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	while true do local k s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") if k == 0 then break end end
	return s
end
function Shop.price(item)
	if item.kind == "pass" then local g = cfg.GamePasses[item.key] return g and g.price or 0 end
	if item.kind == "product" then local p = cfg.Products[item.key] return p and p.price or 0 end
	return 0
end
function Shop.amount(item) local p = item.kind == "product" and cfg.Products[item.key] return p and p.amount or 0, p and p.type or nil end
function Shop.owns() return false end
function Shop.cash() return 12450 end
function Shop.rolls() return 38 end
function Shop.globalLuck() return false, "" end
function Shop.buy() return true end
function Shop.redeem() return true, "Redeemed! +500 Cash" end
for _, n in { "BalanceChanged", "OwnershipChanged", "GlobalLuckChanged", "PurchaseFinished", "CashPurchaseResult", "RewardGranted" } do Shop[n] = rec("Shop." .. n) end
local CASH = 12450
function Shop.cash() return CASH end

local gui = roblox.Instance.new("ScreenGui")
gui.Name = "ShopGui"
gui.Parent = playerGui
gui.IgnoreGuiInset = true
gui.Enabled = false -- ShopController does this before mount
gui.ZIndexBehavior = roblox.Enum.ZIndexBehavior.Sibling
local view = luau.load(fs.readFile(DIR .. "ShopView.lua"), { debugName = "ShopView", environment = env, injectGlobals = true })()
view.mount(wrap(gui), Shop)


local function drain() local n = 0 while #QUEUE > 0 and n < 5000 do local f = table.remove(QUEUE, 1) f() n += 1 end end
local function frames(sec) for i = 1, math.floor(sec * 60) do CLOCK += 1 / 60 fire("RenderStepped", 1 / 60) fire("Heartbeat", 1 / 60) if i % 6 == 0 then drain() end end drain() end
-- open the shop
gui.Enabled = true
fire(gui:GetFullName() .. ":Enabled")
drain()
frames(3)
print("open + 3 s of idle FX: ok")
local function findPath(root, path) local cur = root for part in string.gmatch(path, "[^%.]+") do cur = cur and cur:FindFirstChild(part) end return cur end
local lbl = gui:FindFirstChild("BalanceA", true):FindFirstChild("BalNum", true)
print("cash label before", lbl.Text)
-- tap the +2,000 Cash tile (hover, press, release)
local tile = gui:FindFirstChild("Tile_Cash2000", true)
local btn = tile:FindFirstChild("Buy")
fire(btn:GetFullName() .. ".MouseEnter") fire(btn:GetFullName() .. ".MouseButton1Down")
fire(btn:GetFullName() .. ".Activated", nil) drain()
print("press handled; hover scale", tile:FindFirstChild("Hov", true):FindFirstChildOfClass("UIScale").Scale)
-- server grants: balance changes then the reward event arrives
CASH = 14450
fire("Shop.BalanceChanged", 14450, 38)
fire("Shop.RewardGranted", "cash", 2000, "Cash2000")
local seen = {}
for i = 1, 4 * 60 do
	CLOCK += 1 / 60
	fire("RenderStepped", 1 / 60)
	if i % 6 == 0 then seen[#seen + 1] = lbl.Text drain() end
end
drain()
print("count-up samples:", table.concat(seen, " | "))
print("cash label after", lbl.Text)
-- rolls via the codes path: redeem returns "+500 Cash"
local rb = gui:FindFirstChild("RedeemBtn", true)
CASH = 14950
fire("Shop.BalanceChanged", 14950, 38)
fire(rb:GetFullName() .. ".Activated") drain()
for i = 1, 4 * 60 do CLOCK += 1 / 60 fire("RenderStepped", 1 / 60) if i % 6 == 0 then drain() end end
drain()
print("after redeem +500:", lbl.Text)
-- rolls reward with the shop CLOSED
gui.Enabled = false fire(gui:GetFullName() .. ":Enabled") drain()
fire("Shop.RewardGranted", "rolls", 100, "Rolls100")
for i = 1, 4 * 60 do CLOCK += 1 / 60 fire("RenderStepped", 1 / 60) if i % 6 == 0 then drain() end end
drain()
print("closed-shop rolls reward: ok")
-- close via the X and via console B
gui.Enabled = true fire(gui:GetFullName() .. ":Enabled") drain() frames(1)
fire(gui:FindFirstChild("Close", true):GetFullName() .. ".Activated") drain()
print("after X: Enabled =", gui.Enabled)
gui.Enabled = true fire(gui:GetFullName() .. ":Enabled") drain() frames(0.5)
gui:SetAttribute("DP_Close", 1) fire(gui:GetFullName() .. ":DP_Close") drain()
print("after B: Enabled =", gui.Enabled)
local rfx = playerGui:FindFirstChild("RewardFX")
local vis = 0 for _, d in rfx:GetDescendants() do if d:IsA("GuiObject") and d.Visible then vis += 1 end end
print("RewardFX pool objects still visible after everything:", vis)

-- ===== dump =====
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
local count = 0
local function dump(i)
	count += 1
	local o = { c = i.ClassName, n = i.Name, p = {}, k = {} }
	for _, pn in PROPS do
		local ok, v = pcall(function() return i[pn] end)
		if ok and v ~= nil then o.p[pn] = enc(v) end
	end
	for _, ch in i:GetChildren() do table.insert(o.k, dump(ch)) end
	return o
end
local tree = { shop = dump(gui) }
local rf = playerGui:FindFirstChild("RewardFX")
tree.reward = rf and dump(rf) or false
fs.writeFile(OUT, serde.encode("json", tree))
pcall(function() fs.writeFile(OUT:gsub("%.json$", ".rbxm"), roblox.serializeModel({ gui })) end)
print("built ok; instances:", count, "phone:", PHONE)
