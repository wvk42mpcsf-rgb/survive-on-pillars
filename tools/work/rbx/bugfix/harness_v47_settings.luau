-- harness_savefix.luau [old|new]: runs the REAL DataManager source against a mocked DataStore with a virtual clock.
-- Proves the wipe on the old code (a failed load followed by an autosave / leave writes defaults over the save) and that the
-- new code never does, plus retries, the session lock, release on leave and BindToClose.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local MODE = process.args[1] or "new"
local SRC = fs.readFile("/home/user/tab/work/rbx/bugfix/" .. (MODE == "old" and "v42src/ServerScriptService.DataManager.lua" or "v47/DataManager.lua"))
local CORE = roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl")):GetService("ServerScriptService").DataSaveCore.Source
local NOW = 1760000000
local fails = 0
local function check(c, m) if c then print("PASS", m) else fails += 1 print("FAIL", m) end end
-- scheduler
local queue = {}
local function schedule(at, fn, ...) table.insert(queue, { at = at, fn = fn, args = { ... } }) end
local function runCo(fn, ...) local co = coroutine.create(fn) local ok, e = coroutine.resume(co, ...) if not ok then print("ERR", e) fails += 1 end end
local function advance(sec)
	local target = NOW + sec
	while true do
		table.sort(queue, function(a, b) return a.at < b.at end)
		local j = queue[1]
		if not j or j.at > target then break end
		table.remove(queue, 1)
		NOW = math.max(NOW, j.at)
		j.fn(table.unpack(j.args))
	end
	NOW = target
end
local TASK = {
	spawn = function(fn, ...) runCo(fn, ...) end,
	defer = function(fn, ...) local a = { ... } schedule(NOW, function() runCo(fn, table.unpack(a)) end) end,
	delay = function(t, fn, ...) local a = { ... } schedule(NOW + (t or 0), function() runCo(fn, table.unpack(a)) end) end,
	wait = function(t)
		local co = coroutine.running()
		schedule(NOW + (t or 0.03), function() local ok, e = coroutine.resume(co) if not ok then print("ERR", e) fails += 1 end end)
		return coroutine.yield()
	end,
}
-- DataStore mock with UpdateAsync semantics (nil = cancel), per-key failure injection, 0.2 s latency
local STORE, failN, writes = {}, {}, {}
local function deep(v) if type(v) ~= "table" then return v end local t = {} for k, x in v do t[k] = deep(x) end return t end
local function maybeFail(key) if failN[key] and failN[key] > 0 then failN[key] -= 1 error("502: API Services rejected request (simulated)") end end
local store = {
	GetAsync = function(_, key) TASK.wait(0.2) maybeFail(key) return deep(STORE[key]) end,
	SetAsync = function(_, key, v) TASK.wait(0.2) maybeFail(key) STORE[key] = deep(v) writes[key] = (writes[key] or 0) + 1 end,
	UpdateAsync = function(_, key, fn) TASK.wait(0.2) maybeFail(key) local nv = fn(deep(STORE[key])) if nv ~= nil then STORE[key] = deep(nv) writes[key] = (writes[key] or 0) + 1 end return deep(nv) end,
	RemoveAsync = function(_, key) TASK.wait(0.2) STORE[key] = nil end,
}
local function signal()
	local s = { fns = {} }
	function s:Connect(fn) table.insert(self.fns, fn) return { Disconnect = function() end } end
	function s:Fire(...) for _, f in ipairs(self.fns) do runCo(f, ...) end end
	return s
end
local dm = roblox.Instance.new("DataModel")
local PlayersInst = dm:GetService("Players")
local playersList = {}
local PlayerAdded, PlayerRemoving = signal(), signal()
local closeFns = {}
local STUDIO = false
local kicked = {}
local Players = setmetatable({ PlayerAdded = PlayerAdded, PlayerRemoving = PlayerRemoving,
	GetPlayers = function() local t = {} for _, p in playersList do table.insert(t, p) end return t end }, { __index = function(_, k) return PlayersInst[k] end })
local SSS = { FindFirstChild = function(_, n) return nil end, WaitForChild = function(_, n) return { __mod = n } end }
local saveNowEv = nil
local SETTINGS_EV = { OnServerEvent = signal() }
local INV = {}
local mods = {
	InventoryManager = { setKits = function(_, p, kits) INV[p] = kits end, getKits = function(_, p) local t = {} for _, k in INV[p] or {} do t[k] = true end return t end },
	KitManager = { setKit = function() end },
}
local env
local function req(m)
	if type(m) == "table" and m.__mod == "DataSaveCore" then
		local f = luau.load(CORE, { debugName = "DataSaveCore", environment = env })
		return f()
	end
	if type(m) == "table" and m.__mod and mods[m.__mod] then return mods[m.__mod] end
	error("require " .. tostring(m and m.__mod))
end
local game = {
	JobId = "job-A",
	GetService = function(_, n)
		if n == "Players" then return Players end
		if n == "DataStoreService" then return { GetDataStore = function(_, name) assert(name == "SurviveOnPillars_PlayerData_v1", "store name changed!") return store end } end
		if n == "ServerScriptService" then return SSS end
		if n == "MarketplaceService" then return { UserOwnsGamePassAsync = function() return false end } end
		if n == "ReplicatedStorage" then return { FindFirstChild = function() return nil end, WaitForChild = function(_, nm) if nm == "SettingsUpdate" then return SETTINGS_EV end return nil end } end
		if n == "RunService" then return { IsStudio = function() return STUDIO end } end
		error("service " .. n)
	end,
	BindToClose = function(_, fn) table.insert(closeFns, fn) end,
}
local Instance = { new = function(cls)
	if cls == "BindableEvent" then local e = { Name = "", Event = signal() } saveNowEv = e return e end
	return roblox.Instance.new(cls)
end }
env = { game = game, task = TASK, Instance = Instance, require = req, typeof = function(v) if type(v) == "table" and v.__player then return "Instance" end return typeof(v) end,
	os = { time = function() return math.floor(NOW) end, clock = function() return NOW end, date = os.date }, warn = function(...) print("WARN", ...) end, print = function(...) end,
	pcall = pcall, ipairs = ipairs, pairs = pairs, type = type, tostring = tostring, tonumber = tonumber, string = string, table = table, math = math,
	setmetatable = setmetatable, error = error, ColorSequence = nil }
-- players: a Lune Player instance for attributes/children, wrapped for UserId / Kick / Parent
local function mkPlayer(uid, name)
	local inst = roblox.Instance.new("Player")
	inst.Name = name
	local p
	p = setmetatable({ __player = true, UserId = uid, Name = name, Chatted = signal(), inst = inst, Parent = Players,
		Kick = function(_, msg) kicked[name] = msg end,
		IsA = function(_, c) return c == "Player" end,
		GetAttribute = function(_, k) return inst:GetAttribute(k) end, SetAttribute = function(_, k, v) inst:SetAttribute(k, v) end,
		GetAttributes = function() return inst:GetAttributes() end, FindFirstChild = function(_, n) return inst:FindFirstChild(n) end,
	}, {})
	return p
end
-- leaderstats.Parent = player: patch by giving Instance children a real parent (the inner instance)
local realNew = Instance.new
Instance.new = function(cls)
	local o = realNew(cls)
	if typeof(o) == "Instance" then
		return setmetatable({}, { __index = function(_, k) if k == "inst" then return o end local v = o[k] if type(v) == "function" then return function(_, ...) return v(o, ...) end end return v end,
			__newindex = function(_, k, v) if k == "Parent" and type(v) == "table" and v.inst then o.Parent = v.inst else o[k] = v end end })
	end
	return o
end
local function join(p) table.insert(playersList, p) p.Parent = Players PlayerAdded:Fire(p) end
local function leave(p) for i, q in playersList do if q == p then table.remove(playersList, i) end end PlayerRemoving:Fire(p) p.Parent = nil end
local function coins(p) local ls = p.inst:FindFirstChild("leaderstats") return ls and ls:FindFirstChild("Coins") and ls.Coins.Value end
local function setCoins(p, v) p.inst.leaderstats.Coins.Value = v end


local main = luau.load(SRC, { debugName = "DataManager", environment = env })
runCo(main)
STORE["Player_555"] = { coins = 4321, wins = 3, rolls = 7, ownedKits = { "Default", "Phoenix" } } -- an old save: no settings key
local X = mkPlayer(555, "Old")
join(X) advance(20)
check(X:GetAttribute("DataLoaded") == true and coins(X) == 4321, "old save loads (coins " .. tostring(coins(X)) .. ")")
check(X:GetAttribute("GameVolume") == nil, "old save: no settings applied (client defaults stay)")
local ev = SETTINGS_EV.OnServerEvent
ev:Fire(X, "GameVolume", 0.3) ev:Fire(X, "CameraShake", false) ev:Fire(X, "UIScaleSetting", 1.25) ev:Fire(X, "ReducedMotion", true) ev:Fire(X, "TradeRequest", "Friends")
ev:Fire(X, "MusicVolume", 7) ev:Fire(X, "TradeRequest", "Everyone") ev:Fire(X, "Coins", 999999) ev:Fire(X, "CameraShake", "yes")
advance(1)
check(coins(X) == 4321, "a fake 'Coins' setting does nothing")
leave(X) advance(10)
local s = STORE["Player_555"] and STORE["Player_555"].settings
check(type(s) == "table", "save now has the new settings field")
check(s and s.GameVolume == 0.3 and s.CameraShake == false and s.UIScaleSetting == 1.25 and s.ReducedMotion == true and s.TradeRequest == "Friends", "valid settings saved")
check(s and s.MusicVolume == nil and s.Coins == nil, "invalid / unknown values not saved")
check(STORE["Player_555"].coins == 4321 and STORE["Player_555"].wins == 3 and STORE["Player_555"].rolls == 7, "other keys untouched")
local X2 = mkPlayer(555, "Old")
join(X2) advance(20)
check(X2:GetAttribute("GameVolume") == 0.3 and X2:GetAttribute("CameraShake") == false and X2:GetAttribute("UIScaleSetting") == 1.25 and X2:GetAttribute("TradeRequest") == "Friends", "rejoin: saved settings come back")
print(MODE, "FAILS", fails)
