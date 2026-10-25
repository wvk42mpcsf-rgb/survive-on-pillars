local DataStoreService = game:GetService("DataStoreService")
local Core = (function()
-- DataSaveCore (Tab, Oct 10 2026, SOP Test save-wipe fix). Used by ServerScriptService.DataManager.
-- WHY DATA WIPED: DataManager.load() did ONE GetAsync; if it errored (DataStore throttle / outage / slow start) it applied
-- defaultData() AND marked the player DataLoaded, so the 60 s autosave, DataSaveNow and the leave/shutdown saves then wrote
-- those defaults over the real save with SetAsync. One failed read = a wiped player. Also: SetAsync blindly overwrote, so a
-- server hop could let the old server's late save land on top of the new server's newer data.
-- FIX (same store name, same key "Player_<UserId>", same fields; the only addition is a "_lock" field old code ignores):
--  * load: UpdateAsync with retries + backoff. A missing record = a new player (defaults, saving allowed). An error after
--    every retry = "failed": the caller blocks saving for that session (and kicks in a live server), defaults are NEVER saved.
--  * session lock: load/save stamp _lock = {job = JobId, t = os.time()}. A save never writes over a FRESH lock held by
--    another server; a load waits for another server's lock to be released (leave save) and takes it over after lockWait
--    seconds or once it is stale (no save for lockStale seconds, e.g. a crashed server).
--  * the leave / shutdown save releases the lock.
local Core = {}
Core.__index = Core

function Core.new(store, opts)
	opts = opts or {}
	local self = setmetatable({}, Core)
	self.store = store
	self.job = opts.job or ((game.JobId ~= "" and game.JobId) or "studio")
	self.loadAttempts = opts.loadAttempts or 5
	self.backoff = opts.backoff or { 1, 2, 4, 8 }
	self.saveAttempts = opts.saveAttempts or 3
	self.lockStale = opts.lockStale or 150
	self.lockWait = opts.lockWait or 20
	self.lockRetry = opts.lockRetry or 4
	self.now = opts.now or os.time
	self.wait = opts.wait or task.wait
	return self
end

local function lockOf(v)
	if type(v) == "table" and type(v._lock) == "table" then return v._lock end
	return nil
end

-- returns status ("ok" | "new" | "failed"), data (table or nil), detail
-- alive(): optional, false stops waiting (player left)
function Core:load(key, alive)
	local waited, errors, lastErr = 0, 0, nil
	while true do
		if alive and not alive() then return "failed", nil, "left" end
		local blocked = false
		local steal = waited >= self.lockWait
		local ok, res = pcall(function()
			return self.store:UpdateAsync(key, function(old)
				blocked = false
				if old == nil then return nil end -- new player: nothing to write yet
				if type(old) ~= "table" then return nil end
				local l = lockOf(old)
				if l and l.job ~= self.job and (self.now() - (tonumber(l.t) or 0)) < self.lockStale and not steal then
					blocked = true
					return nil -- another server still holds this save: don't touch it
				end
				old._lock = { job = self.job, t = self.now() }
				return old
			end)
		end)
		if ok then
			if blocked then
				self.wait(self.lockRetry)
				waited += self.lockRetry
			elseif res == nil then
				return "new", nil, nil
			elseif type(res) == "table" then
				return "ok", res, steal and "lock taken over" or nil
			else
				return "failed", nil, "unexpected value type " .. typeof(res)
			end
		else
			errors += 1
			lastErr = tostring(res)
			if errors >= self.loadAttempts then return "failed", nil, lastErr end
			self.wait(self.backoff[math.min(errors, #self.backoff)] or 8)
		end
	end
end

-- data: the full gathered table (it is stamped with _lock). release: true on leave / shutdown.
-- returns ok, why
function Core:save(key, data, release)
	if type(data) ~= "table" then return false, "no data" end
	local lastErr
	for i = 1, self.saveAttempts do
		local refused = false
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(old)
				refused = false
				local l = lockOf(old)
				if l and l.job ~= self.job and (self.now() - (tonumber(l.t) or 0)) < self.lockStale then
					refused = true
					return nil -- another server took this save over: never overwrite it from here
				end
				data._lock = (not release) and { job = self.job, t = self.now() } or nil
				return data
			end)
		end)
		if ok then
			if refused then return false, "locked by another server" end
			return true, nil
		end
		lastErr = tostring(err)
		if i < self.saveAttempts then self.wait(i) end
	end
	return false, lastErr
end


return Core
end)()
local store = DataStoreService:GetDataStore("SOP_SaveFixTest_tmp")
print("PlaceVersion", game.PlaceVersion, "JobId", game.JobId ~= "" and "set" or "empty")
local keys = { "T1", "T2", "T3", "T4" }
for _, k in keys do pcall(function() store:RemoveAsync(k) end) end
local A = Core.new(store, { lockWait = 6, lockRetry = 2 })
local B = Core.new(store, { job = "other-server", lockWait = 6, lockRetry = 2 })
-- what does UpdateAsync return when the transform cancels?
store:SetAsync("T4", { coins = 1 })
local r4 = store:UpdateAsync("T4", function(old) return nil end)
print("cancelled UpdateAsync returns", typeof(r4), type(r4) == "table" and r4.coins or "")
local s, d = A:load("T1")
print("1 new key:", s, d)
local ok, why = A:save("T1", { coins = 4321, ownedKits = { "Default", "Phoenix" } }, false)
local raw = store:GetAsync("T1")
print("2 save:", ok, why, "stored coins", raw and raw.coins, "lock job is A", raw and raw._lock and raw._lock.job == A.job)
s, d = A:load("T1")
print("3 load own:", s, d and d.coins, d and d.ownedKits and d.ownedKits[2])
store:SetAsync("T2", { coins = 5, _lock = { job = "other-server", t = os.time() } })
local t0 = os.clock()
s, d, why = A:load("T2")
print(string.format("4 fresh foreign lock: %s coins %s (%s) after %.1f s", s, tostring(d and d.coins), tostring(why), os.clock() - t0))
ok, why = B:save("T2", { coins = 1 }, false)
raw = store:GetAsync("T2")
print("5 other server's late save:", ok, why, "stored coins still", raw and raw.coins)
ok = A:save("T1", { coins = 4400 }, true)
raw = store:GetAsync("T1")
print("6 release:", ok, "coins", raw and raw.coins, "lock", raw and raw._lock)
store:SetAsync("T3", { coins = 777, wins = 3, passes = { VIPPass = true } })
s, d = A:load("T3")
print("7 legacy record:", s, d and d.coins, d and d.wins, d and d.passes and d.passes.VIPPass, "lock stamped", d and d._lock ~= nil)
store:SetAsync("T2", { coins = 9, _lock = { job = "other-server", t = os.time() - 1000 } })
t0 = os.clock()
s, d = A:load("T2")
print(string.format("8 stale lock: %s coins %s after %.1f s", s, tostring(d and d.coins), os.clock() - t0))
for _, k in keys do pcall(function() store:RemoveAsync(k) end) end
print("cleanup: T1..T4 removed", store:GetAsync("T1") == nil and store:GetAsync("T2") == nil)
return "done"
