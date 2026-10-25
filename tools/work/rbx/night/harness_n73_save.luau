-- harness_n73_save.luau [new|old]: v73 DataManager save serialization + InventoryManager leave hardening.
-- REAL DataManager + DataSaveCore + InventoryManager in srvmock with a mock DataStore whose UpdateAsync commits after a
-- scripted latency (the transform runs on the value current at COMMIT time, like Roblox).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("../bugfix/srvmock")
local MODE = process.args[1] or "new"
local N = "/home/user/tab/work/rbx/night/"
local function src(n)
	if MODE == "new" and fs.isFile(N .. "v73/new/" .. n .. ".lua") then return fs.readFile(N .. "v73/new/" .. n .. ".lua") end
	return fs.readFile(N .. "src72/ServerScriptService." .. n .. ".lua")
end
local function deep(v) if type(v) ~= "table" then return v end local t = {} for k, x in pairs(v) do t[k] = deep(x) end return t end

local function world(order)
	local game = M.world()
	local SSS, RS = game.ServerScriptService, game.ReplicatedStorage
	-- LIFO (real Roblox, verified live) or FIFO PlayerRemoving
	local fns = {}
	local sig = {}
	function sig:Connect(fn) table.insert(fns, fn) return { Disconnect = function() end, Connected = true } end
	function sig:Fire(...) local list = table.clone(fns) if order == "lifo" then for i = #list, 1, -1 do M.runCo(list[i], ...) end else for i = 1, #list do M.runCo(list[i], ...) end end end
	game.Players.PlayerRemoving = sig
	local store = { data = {}, lat = {}, writes = 0 }
	function store:UpdateAsync(key, fn)
		local l = table.remove(self.lat, 1) or 0.1
		M.task.wait(l)
		local nv = fn(deep(self.data[key]))
		if nv ~= nil then self.data[key] = deep(nv) self.writes += 1 end
		return deep(self.data[key])
	end
	function store:SetAsync(key, v) self.data[key] = deep(v) end
	function store:RemoveAsync(key) self.data[key] = nil end
	game.DataStoreService.GetDataStore = function() return store end
	game.MarketplaceService.UserOwnsGamePassAsync = function() return false end
	local closers = {}
	game.BindToClose = function(_, f) table.insert(closers, f) end
	game.JobId = "job-A"
	local km = M.new("ModuleScript"); km.Name = "KitManager"; km.Parent = SSS
	rawset(km, "__stub", { setKit = function(_, p, k) p:SetAttribute("CurrentKit", k) end })
	local dsc = M.new("ModuleScript"); dsc.Name = "DataSaveCore"; dsc.Parent = SSS
	local im = M.new("ModuleScript"); im.Name = "InventoryManager"; im.Parent = SSS
	return game, store, { [dsc] = src("DataSaveCore"), [im] = src("InventoryManager") }, im, closers
end

local function join(game, uid)
	local p = M.player(game, "P" .. uid, uid, roblox.Vector3.new(0, 482, 0))
	p:SetAttribute("DataLoaded", nil)
	function p:Kick() p:SetAttribute("Kicked", true) end
	return p
end

local function runDM(game, mods)
	local h = M.new("Script"); h.Name = "DataManager"; h.Parent = game.ServerScriptService
	local env, req = M.run(game, src("DataManager"), h, mods)
	return req
end

local function leave(game, p)
	game.Players.PlayerRemoving:Fire(p)
	p.Parent = nil
end

local saved = { Kangaroo = true, Seraph = true, Default = true }
local function seed(store, uid)
	store.data["Player_" .. uid] = { coins = 5000, wins = 7, rolls = 30, ownedKits = { "Default", "Kangaroo", "Seraph" }, currentKit = "Seraph", potions = { CelestialPotion = 3 } }
end

-- 1) autosave in flight when the player leaves (old: the older autosave snapshot lands LAST and re-locks the save)
for _, order in ipairs({ "lifo", "fifo" }) do
	local game, store, mods, im, closers = world(order)
	seed(store, 1)
	local p = join(game, 1)
	local req = runDM(game, mods)
	M.advance(1)
	M.check(p:GetAttribute("DataLoaded") == true, order .. ": loaded")
	-- autosave fires at ~61 s: make that write slow (3 s); the leave write fast (0.2 s)
	store.lat = { 3.0, 0.2 }
	M.advance(60.5) -- autosave starts, gathered coins 5000
	p.leaderstats.Coins.Value = 5600 -- a purchase lands while the autosave is in flight
	p:SetAttribute("Potion_CelestialPotion", 4)
	leave(game, p)
	M.advance(10)
	local d = store.data["Player_1"]
	M.check(d and d.coins == 5600, order .. ": final save has the coins from the moment they left (got " .. tostring(d and d.coins) .. ")")
	M.check(d and d.potions and d.potions.CelestialPotion == 4, order .. ": final save has the last potion count (got " .. tostring(d and d.potions and d.potions.CelestialPotion) .. ")")
	M.check(d and d._lock == nil, order .. ": session lock released after leaving (got " .. tostring(d and d._lock and d._lock.job) .. ")")
	local kits = {}
	for _, k in ipairs(d and d.ownedKits or {}) do kits[k] = true end
	M.check(kits.Kangaroo and kits.Seraph, order .. ": kits kept on leave (" .. table.concat(d and d.ownedKits or {}, ",") .. ")")
end

-- 2) plain leave with nothing in flight: kits + coins saved, lock released
do
	local game, store, mods = world("fifo")
	seed(store, 2)
	local p = join(game, 2)
	runDM(game, mods)
	M.advance(1)
	p.leaderstats.Coins.Value = 5100
	leave(game, p)
	M.advance(5)
	local d = store.data["Player_2"]
	M.check(d and d.coins == 5100 and #d.ownedKits == 3 and d._lock == nil, "fifo plain leave: coins 5100, 3 kits, unlocked (" .. tostring(d and d.coins) .. "," .. tostring(d and #d.ownedKits) .. ")")
end

-- 3) sync save (receipt path) waits for an in-flight autosave and lands the newer snapshot last
if MODE == "new" then
	local game, store, mods = world("lifo")
	seed(store, 3)
	local p = join(game, 3)
	runDM(game, mods)
	M.advance(1)
	store.lat = { 2.0, 0.1 }
	M.advance(60.5) -- autosave in flight (old snapshot)
	p.leaderstats.Coins.Value = 9999
	local result
	M.runCo(function() result = game.ServerScriptService.DataSaveSync:Invoke(p) end)
	M.advance(5)
	local d = store.data["Player_3"]
	M.check(result == true, "DataSaveSync returned true")
	M.check(d and d.coins == 9999, "sync save landed after the in-flight autosave (coins " .. tostring(d and d.coins) .. ")")
	M.check(d and d._lock and d._lock.job == "job-A", "lock still held by this server while playing")
end

-- 4) shutdown with saves in flight: BindToClose waits and every player is saved + unlocked
do
	local game, store, mods, im, closers = world("lifo")
	seed(store, 4); seed(store, 5)
	local a, b = join(game, 4), join(game, 5)
	runDM(game, mods)
	M.advance(1)
	store.lat = { 2.5, 2.5, 0.3, 0.3 }
	M.advance(60.2)
	a.leaderstats.Coins.Value = 4444; b.leaderstats.Coins.Value = 5555
	local done = false
	M.runCo(function() for _, f in ipairs(closers) do f() end done = true end)
	M.advance(30)
	local da, db = store.data.Player_4, store.data.Player_5
	M.check(done, "BindToClose returned")
	M.check(da.coins == 4444 and db.coins == 5555, "shutdown saved both (" .. da.coins .. "," .. db.coins .. ")")
	M.check(da._lock == nil and db._lock == nil, "shutdown released both locks")
end
print(MODE, "FAILS", M.fails, "ERRORS", #M.errors)
