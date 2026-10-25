-- GlobalLuckService (Tab, Oct 10 2026, shop v13): the SERVER side of Global 2x Luck.
-- Global 2x Luck is a repeatable developer product (ShopConfig.Products.Global2xLuck1h). Every purchase adds
-- ShopConfig.GlobalLuck.Seconds (1 hour) to ONE world-wide end time shared by every server of the game:
--   * the end time lives in MemoryStoreService (sorted map "GlobalLuck", key "GlobalLuckEnd"), value
--     { endsAt = unix seconds, ids = { recent PurchaseIds } } -> new end = max(now, current end) + 3600 (buys stack);
--   * the write is one atomic UpdateAsync, and a PurchaseId already in ids is never applied twice (idempotent across
--     servers, so a Roblox receipt retry that lands on another server cannot add a second hour);
--   * after a write the server broadcasts on MessagingService topic "GlobalLuck" so other servers update at once,
--     and every server also re-reads the store every ~30 s as a fallback.
-- While now < endsAt, workspace attribute GlobalLuck2x = true (KitHandler doubles LEGENDARY/MYTHICAL/CELESTIAL for
-- everyone in the server). Clients read the end time from ReplicatedStorage.GlobalLuckEndsAt (NumberValue, unix
-- seconds; compare with workspace:GetServerTimeNow()) and the workspace attribute GlobalLuckEndsAt.
-- Legacy: the old Global 2x Luck GAMEPASS (owner-in-server = luck) only counts when
-- ShopConfig.GlobalLuck.LegacyPassGivesServerLuck = true (off: the shop sells the product now).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local GLC = Config.GlobalLuck or {}
local MAP_NAME = GLC.MemoryMap or "GlobalLuck"
local KEY = GLC.MemoryKey or "GlobalLuckEnd"
local TOPIC = GLC.Topic or "GlobalLuck"
local POLL = GLC.PollSeconds or 30
local KEEP_IDS = 60
local MAX_EXPIRY = 3888000 -- MemoryStore's 45-day cap

local S = {}
S.endsAt = 0
S.lastBuyer = ""
local started = false
local map = nil
local function getMap()
	if map then return map end
	local ok, m = pcall(function() return game:GetService("MemoryStoreService"):GetSortedMap(MAP_NAME) end)
	if ok then map = m end
	return map
end
local function now() return DateTime.now().UnixTimestamp end

local endsValue
local function legacyOwner()
	if not GLC.LegacyPassGivesServerLuck then return nil end
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Pass_Global2xLuck") == true then return p end
	end
	return nil
end

local expiryToken = 0
function S.refresh()
	local active = now() < S.endsAt
	local owner = legacyOwner()
	workspace:SetAttribute("GlobalLuck2x", active or owner ~= nil)
	workspace:SetAttribute("GlobalLuckEndsAt", S.endsAt)
	workspace:SetAttribute("GlobalLuckOwner", owner and owner.DisplayName or (active and S.lastBuyer or ""))
	if endsValue and endsValue.Value ~= S.endsAt then endsValue.Value = S.endsAt end
	-- flip off exactly when the hour runs out
	expiryToken += 1
	local my = expiryToken
	if active then
		task.delay(math.max(0.05, S.endsAt - now() + 0.05), function()
			if my == expiryToken then S.refresh() end
		end)
	end
end

-- take a newer end time from anywhere (store read, broadcast, our own write); never moves it backwards
function S.apply(endsAt, buyer)
	endsAt = tonumber(endsAt) or 0
	if endsAt > S.endsAt then
		S.endsAt = endsAt
		if type(buyer) == "string" and buyer ~= "" then S.lastBuyer = buyer end
		S.refresh()
		return true
	end
	return false
end

function S.active() return now() < S.endsAt end
function S.remaining() return math.max(0, S.endsAt - now()) end

-- Called by ProcessReceipt. Returns the new end time ONLY after the shared write succeeded; errors otherwise
-- (the receipt then returns NotProcessedYet and Roblox retries it).
-- In Studio without API access the store can't be reached; then (Studio only) the hour is applied to this server
-- so the effect can still be tried. A live server never grants without the write.
function S.extend(purchaseId, seconds, player)
	seconds = tonumber(seconds) or 3600
	purchaseId = tostring(purchaseId or "")
	local buyer = player and player.DisplayName or ""
	local m = getMap()
	local newEnd, already = nil, false
	local ok, err = pcall(function()
		assert(m, "MemoryStore unavailable")
		m:UpdateAsync(KEY, function(old)
			already = false
			old = type(old) == "table" and old or { endsAt = 0, ids = {} }
			local ids = type(old.ids) == "table" and old.ids or {}
			local cur = tonumber(old.endsAt) or 0
			if purchaseId ~= "" and table.find(ids, purchaseId) then
				already = true
				newEnd = cur
				return nil -- this purchase was already applied: no second hour
			end
			local t = DateTime.now().UnixTimestamp
			newEnd = math.max(t, cur) + seconds
			table.insert(ids, purchaseId)
			while #ids > KEEP_IDS do table.remove(ids, 1) end
			return { endsAt = newEnd, ids = ids, by = buyer }
		end, MAX_EXPIRY)
	end)
	if not ok or not newEnd then
		if RunService:IsStudio() then
			warn("[GlobalLuck] MemoryStore write failed in Studio (" .. tostring(err) .. "); applying to this server only")
			newEnd = math.max(now(), S.endsAt) + seconds
			S.apply(newEnd, buyer)
			return newEnd, false
		end
		error("GlobalLuck write failed: " .. tostring(err))
	end
	S.apply(newEnd, buyer)
	if not already then
		pcall(function()
			game:GetService("MessagingService"):PublishAsync(TOPIC, { endsAt = newEnd, by = buyer })
		end)
	end
	return newEnd, already
end

function S.poll()
	local m = getMap()
	if not m then return end
	local ok, v = pcall(function() return m:GetAsync(KEY) end)
	if ok and type(v) == "table" then S.apply(v.endsAt, v.by) end
end

function S.start()
	if started then return S end
	started = true
	endsValue = ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
	if not (endsValue and endsValue:IsA("NumberValue")) then
		endsValue = Instance.new("NumberValue")
		endsValue.Name = "GlobalLuckEndsAt"
		endsValue.Parent = ReplicatedStorage
	end
	endsValue.Value = S.endsAt
	-- legacy gamepass owners (only when switched on)
	local function hook(p)
		p:GetAttributeChangedSignal("Pass_Global2xLuck"):Connect(S.refresh)
		S.refresh()
	end
	for _, p in ipairs(Players:GetPlayers()) do hook(p) end
	Players.PlayerAdded:Connect(hook)
	Players.PlayerRemoving:Connect(function() task.defer(S.refresh) end)
	S.refresh()
	-- live updates from other servers
	task.spawn(function()
		local ok, err = pcall(function()
			game:GetService("MessagingService"):SubscribeAsync(TOPIC, function(msg)
				local d = msg and msg.Data
				if type(d) == "table" then S.apply(d.endsAt, d.by) end
			end)
		end)
		if not ok then warn("[GlobalLuck] MessagingService subscribe failed: " .. tostring(err)) end
	end)
	-- fallback poll (also picks up a running hour when this server starts)
	task.spawn(function()
		while true do
			local okP, errP = pcall(S.poll) -- v68: one failed poll can't stop the global-luck refresh for good
			if not okP then warn("[GlobalLuck] v68: poll failed: " .. tostring(errP)) end
			task.wait(POLL)
		end
	end)
	return S
end

return S
