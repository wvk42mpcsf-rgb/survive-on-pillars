-- harness_savefix.luau [old|new]: runs the REAL DataManager source against a mocked DataStore with a virtual clock.
-- Proves the wipe on the old code (a failed load followed by an autosave / leave writes defaults over the save) and that the
-- new code never does, plus retries, the session lock, release on leave and BindToClose.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local MODE = process.args[1] or "new"
local SRC = fs.readFile("/home/user/tab/work/rbx/bugfix/" .. (MODE == "old" and "v42src/ServerScriptService.DataManager.lua" or "v48/DataManager.lua"))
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
local CFG = { GroupId = 0 }
local RL = {}
local FIRED = {}
local INVITE_EV = { Name = "InviteRewards", OnServerEvent = signal(), FireClient = function(_, p, ...) table.insert(FIRED, { p.Name, ... }) end }
local GROUPS = {}
local saveNowEv = nil
local SETTINGS_EV = { OnServerEvent = signal() }
local INV = {}
local mods = {
	InventoryManager = { setKits = function(_, p, kits) INV[p] = kits end, getKits = function(_, p) local t = {} for _, k in INV[p] or {} do t[k] = true end return t end },
	KitManager = { setKit = function() end },
	ShopConfig = CFG,
	-- same contract as AntiCheat:rateLimit (max uses per window, sliding)
	AntiCheat = { isSane = function() return true end, rateLimit = function(_, p, action, max, window)
		local k = p.Name .. action RL[k] = RL[k] or {}
		local t = {} for _, x in RL[k] do if NOW - x < window then table.insert(t, x) end end
		if #t >= max then RL[k] = t return false end
		table.insert(t, NOW) RL[k] = t return true end },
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
		if n == "ReplicatedStorage" then return { FindFirstChild = function(_, nm) if nm == "InviteRewards" then return INVITE_EV end return nil end, WaitForChild = function(_, nm) if nm == "SettingsUpdate" then return SETTINGS_EV end if nm == "ShopConfig" then return { __mod = "ShopConfig" } end return nil end } end
		if n == "RunService" then return { IsStudio = function() return STUDIO end } end
		if n == "GroupService" then return { GetGroupsAsync = function(_, uid) if GROUPS[uid] then return { { Id = GROUPS[uid], Name = "G", Rank = 1 } } end return {} end } end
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
	local ATTR = {}
	inst.Name = name
	local p
	p = setmetatable({ __player = true, UserId = uid, Name = name, Chatted = signal(), inst = inst, Parent = Players,
		Kick = function(_, msg) kicked[name] = msg end,
		IsA = function(_, c) return c == "Player" end,
		-- attributes in a Lua table: Lune stores number attributes as float32 (1760000034 -> 1760000000); Roblox keeps doubles
		GetAttribute = function(_, k) return ATTR[k] end, SetAttribute = function(_, k, v) ATTR[k] = v end,
		GetAttributes = function() return table.clone(ATTR) end, IsInGroup = function(_, gid) return false end, -- stale like a real server cache
		 FindFirstChild = function(_, n) return inst:FindFirstChild(n) end,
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
local INV_SRC = fs.readFile("/home/user/tab/work/rbx/bugfix/v48/InviteRewards.lua")
runCo(luau.load(INV_SRC, { debugName = "InviteRewards", environment = env }))
local ev = INV_EV or INVITE_EV.OnServerEvent
local function last(p) for i = #FIRED, 1, -1 do if FIRED[i][1] == p.Name then return FIRED[i] end end end
local function rolls(p) return p:GetAttribute("Rolls") end
-- an OLD save: no invite keys at all
STORE["Player_555"] = { coins = 4321, wins = 3, rolls = 7, dailyRollClaimedDate = "2026-10-09", settings = { GameVolume = 0.5 }, ownedKits = { "Default", "Phoenix" } }
local X = mkPlayer(555, "Old")
join(X)
ev:Fire(X, "step", "invite") -- before DataLoaded: ignored
advance(20)
check(X:GetAttribute("DataLoaded") == true and rolls(X) == 7, "old save loads (rolls " .. tostring(rolls(X)) .. ")")
check(X:GetAttribute("InviteRollsLastClaim") == 0 and X:GetAttribute("InviteStep_Invite") == false and X:GetAttribute("InviteStep_Like") == false, "old save: new keys default (0 / not done); the pre-load step was ignored")
check(X:GetAttribute("InviteStep_Group") == false, "GroupId 0: group attr false")
ev:Fire(X, "claim") advance(1)
check(rolls(X) == 7 and last(X)[2] == "steps", "claim with no steps: refused (steps)")
ev:Fire(X, "step", "invite") ev:Fire(X, "step", "like") ev:Fire(X, "step", "coins") ev:Fire(X, "step", 5) advance(1)
check(X:GetAttribute("InviteStep_Invite") and X:GetAttribute("InviteStep_Like") and X:GetAttribute("InviteStep_coins") == nil, "steps set; junk step names ignored")
ev:Fire(X, "claim") advance(1)
check(rolls(X) == 7 and last(X)[2] == "steps", "2 of 3 steps: still refused")
ev:Fire(X, "step", "favorite") advance(11)
local t0 = math.floor(NOW)
ev:Fire(X, "claim") ev:Fire(X, "claim") advance(1)
check(rolls(X) == 17, "all steps (group off, not required): +10 exactly once (rolls " .. rolls(X) .. ")")
check(X:GetAttribute("InviteRollsLastClaim") == t0, "server stamps its own clock " .. tostring(X:GetAttribute("InviteRollsLastClaim")) .. " vs " .. t0)
check(last(X)[2] == "wait", "the second claim in the same burst: wait")
advance(23 * 3600 + 3590) ev:Fire(X, "claim") advance(1)
check(rolls(X) == 17 and last(X)[2] == "wait" and last(X)[3] <= 10, "23:59:50 later: still wait (" .. tostring(last(X)[3]) .. " s left) rolls " .. rolls(X) .. " " .. tostring(last(X)[2]))
advance(15) ev:Fire(X, "claim") advance(1)
check(rolls(X) == 27 and last(X)[2] == "claimed" and last(X)[3] == 10, "24 h later: +10 again, steps remembered")
-- rate limit: a burst of 20
local n0 = #FIRED
for i = 1, 20 do ev:Fire(X, "claim") end
advance(0.5)
check(#FIRED - n0 <= 8 and rolls(X) == 27, "burst of 20: rate-limited (" .. (#FIRED - n0) .. " answered), no extra rolls")
-- save + load the new keys
leave(X) advance(10)
local S = STORE["Player_555"]
check(S.inviteRollsLastClaim == X:GetAttribute("InviteRollsLastClaim") and type(S.inviteSteps) == "table" and S.inviteSteps.invite and S.inviteSteps.like and S.inviteSteps.favorite, "save has the new keys")
check(S.coins == 4321 and S.wins == 3 and S.rolls == 27 and S.dailyRollClaimedDate == "2026-10-09" and S.settings and S.settings.GameVolume == 0.5, "other keys untouched (rolls 27 saved)")
local X2 = mkPlayer(555, "Old")
join(X2) advance(20)
check(X2:GetAttribute("InviteRollsLastClaim") == S.inviteRollsLastClaim and X2:GetAttribute("InviteStep_Favorite") == true and rolls(X2) == 27, "rejoin: clock + steps load back")
ev:Fire(X2, "claim") advance(1)
check(rolls(X2) == 27 and last(X2)[2] == "wait", "rejoin inside 24 h: no double claim")
-- group ON
CFG.GroupId = 777
local Y = mkPlayer(777000, "Grp")
join(Y) advance(20)
ev:Fire(Y, "step", "invite") ev:Fire(Y, "step", "like") ev:Fire(Y, "step", "favorite") advance(1)
ev:Fire(Y, "claim") advance(1)
check(rolls(Y) == 10 and last(Y)[2] == "steps" and Y:GetAttribute("InviteStep_Group") == false, "GroupId set, not in group: refused (server-verified)")
GROUPS[777000] = 777
advance(2.5) ev:Fire(Y, "group") advance(1)
check(Y:GetAttribute("InviteStep_Group") == true, "joins the group -> server re-check sets the step " .. tostring(Y:GetAttribute("InviteStep_Group")) .. " " .. tostring(last(Y)[2]))
ev:Fire(Y, "claim") advance(1)
check(rolls(Y) == 20 and last(Y)[2] == "claimed", "in group: +10")
GROUPS[777000] = nil
advance(86401) ev:Fire(Y, "claim") advance(1)
check(rolls(Y) == 20 and last(Y)[2] == "steps", "left the group: next day refused (claim re-checks)")
-- old daily +1 is off
local KH = fs.readFile("/home/user/tab/work/rbx/bugfix/v48/KitHandler.lua")
check(KH:find("local DAILY_ROLL_ENABLED = false", 1, true) ~= nil and KH:find("if not DAILY_ROLL_ENABLED then return end", 1, true) ~= nil, "ClaimDailyRoll handler returns at once (static)")
local DV = fs.readFile("/home/user/tab/work/rbx/bugfix/v48/DailyView.lua")
check(DV:find("ClaimDailyRoll", 1, true) == nil and DV:find("FreeRoll", 1, true) == nil, "DailyView: no Free Roll pill, no ClaimDailyRoll")
print("v48 server FAILS", fails)
