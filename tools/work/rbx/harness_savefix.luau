-- harness_savefix.luau [old|new]: runs the REAL DataManager source against a mocked DataStore with a virtual clock.
-- Proves the wipe on the old code (a failed load followed by an autosave / leave writes defaults over the save) and that the
-- new code never does, plus retries, the session lock, release on leave and BindToClose.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local MODE = process.args[1] or "new"
local SRC = MODE == "old" and fs.readFile("/tmp/roll/ds_DataManager.lua") or fs.readFile("/home/user/tab/work/rbx/patch_save/DataManager.lua")
local CORE = fs.readFile("/home/user/tab/work/rbx/patch_save/DataSaveCore.lua")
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
		if n == "ReplicatedStorage" then return { FindFirstChild = function() return nil end, WaitForChild = function() return nil end } end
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

local function legacy(c) return { coins = c, wins = 3, rolls = 7, ownedKits = { "Default", "Phoenix" }, potions = { LuckPotion = 2 }, passes = { VIPPass = true } } end

-- 1) THE WIPE: a returning player whose first read fails
STORE["Player_1"] = legacy(9999)
failN["Player_1"] = 1
local A = mkPlayer(1, "Alice")
join(A) advance(20)
print(MODE, "Alice after a failed read: DataLoaded", A:GetAttribute("DataLoaded"), "SaveBlocked", A:GetAttribute("SaveBlocked"), "coins", coins(A))
advance(61) leave(A) advance(5)
print(MODE, "Alice's SAVED coins after autosave + leave:", STORE["Player_1"] and STORE["Player_1"].coins)
if MODE == "old" then
	check(STORE["Player_1"].coins == 100, "OLD CODE WIPES: one failed read -> defaults (100 coins) saved over 9999")
else
	check(A:GetAttribute("DataLoaded") and coins(A) == 9999, "NEW: one failed read is retried -> real data loaded (9999)")
	check(STORE["Player_1"].coins == 9999 and STORE["Player_1"]._lock == nil, "NEW: save kept 9999, lock released on leave")
	check(STORE["Player_1"].ownedKits[2] == "Phoenix" and STORE["Player_1"].passes.VIPPass == true, "NEW: kits + passes preserved")
end
if MODE == "new" then
	-- 2) a total outage on load: never write, kick
	STORE["Player_2"] = legacy(5555)
	failN["Player_2"] = 99
	local B = mkPlayer(2, "Bob")
	local w0 = writes["Player_2"] or 0
	join(B) advance(40)
	check(B:GetAttribute("SaveBlocked") == true and not B:GetAttribute("DataLoaded"), "outage: SaveBlocked, not DataLoaded")
	check(kicked["Bob"] ~= nil, "outage: player asked to rejoin (kick msg)")
	advance(61) leave(B) advance(5)
	check((writes["Player_2"] or 0) == w0 and STORE["Player_2"].coins == 5555, "outage: nothing written, 5555 intact")
	failN["Player_2"] = 0
	-- 3) Studio + outage: defaults to play with, never saved, no kick
	STUDIO = true
	STORE["Player_3"] = legacy(777)
	failN["Player_3"] = 99
	local C = mkPlayer(3, "Cara")
	join(C) advance(40)
	check(kicked["Cara"] == nil and C:GetAttribute("DataLoaded") and C:GetAttribute("SaveBlocked"), "studio outage: playable defaults, no kick, saving blocked")
	failN["Player_3"] = 0
	advance(61) leave(C) advance(5)
	check(STORE["Player_3"].coins == 777, "studio outage: 777 intact")
	STUDIO = false
	-- 4) new player
	local D = mkPlayer(4, "Dan")
	join(D) advance(3)
	check(coins(D) == 100 and D:GetAttribute("DataLoaded"), "new player: defaults")
	setCoins(D, 450) advance(61)
	check(STORE["Player_4"] and STORE["Player_4"].coins == 450 and STORE["Player_4"]._lock and STORE["Player_4"]._lock.job == "job-A", "autosave writes + holds the lock")
	leave(D) advance(3)
	check(STORE["Player_4"]._lock == nil, "leave releases the lock")
	-- 5) server hop: another server's FRESH lock -> wait, then take over after 20 s; the other server's late save is refused
	STORE["Player_5"] = legacy(1200) STORE["Player_5"]._lock = { job = "job-B", t = math.floor(NOW) }
	local E = mkPlayer(5, "Eve")
	join(E) advance(10)
	check(not E:GetAttribute("DataLoaded"), "fresh foreign lock: waits")
	advance(20)
	check(E:GetAttribute("DataLoaded") and coins(E) == 1200 and STORE["Player_5"]._lock.job == "job-A", "takes the lock over after 20 s")
	-- the other server (job-B) tries to save stale data now: refused
	local Core = luau.load(CORE, { debugName = "C2", environment = env })()
	local other = Core.new(store, { job = "job-B", now = function() return math.floor(NOW) end, wait = TASK.wait })
	local res
	runCo(function() res = { other:save("Player_5", legacy(1), false) } end) advance(2)
	check(res and res[1] == false and STORE["Player_5"].coins == 1200, "the old server's late save is refused (no overwrite)")
	-- 6) a released / stale lock loads immediately
	STORE["Player_6"] = legacy(60) STORE["Player_6"]._lock = { job = "job-B", t = math.floor(NOW) - 600 }
	local F = mkPlayer(6, "Fay")
	join(F) advance(3)
	check(F:GetAttribute("DataLoaded") and coins(F) == 60, "stale lock (crashed server): loads at once")
	-- 7) BindToClose saves everyone, releasing locks
	setCoins(E, 1300) setCoins(F, 61)
	local done = false
	runCo(function() for _, fn in closeFns do fn() end done = true end)
	advance(5)
	check(done and STORE["Player_5"].coins == 1300 and STORE["Player_6"].coins == 61 and STORE["Player_5"]._lock == nil and STORE["Player_6"]._lock == nil, "BindToClose: both saved, locks released")
	-- 7b) leave and rejoin the SAME server instantly: the rejoin waits for the leave-save, so it loads the newest copy
	local R = mkPlayer(8, "Rex") join(R) advance(3)
	setCoins(R, 321) leave(R)
	local R2 = mkPlayer(8, "Rex") join(R2) advance(5)
	check(coins(R2) == 321, "instant rejoin loads the just-saved copy (" .. tostring(coins(R2)) .. ")")
	-- 8) DataSaveNow still saves
	local G = mkPlayer(7, "Gus") join(G) advance(3)
	setCoins(G, 999) saveNowEv.Event:Fire(G) advance(2)
	check(STORE["Player_7"] and STORE["Player_7"].coins == 999, "DataSaveNow still saves")
end
print(fails == 0 and "ALL PASS" or ("FAILURES " .. fails))
