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
