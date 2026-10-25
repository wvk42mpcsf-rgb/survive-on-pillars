-- v224 (Tab, Oct 13 2026): DISABLED. It paid 500 Cash on the client's word (exploitable) and rewarding likes breaks Roblox's rules.
-- The Free Rolls panel never showed its LikeFrame since v48. Re-enable only with a server-verifiable condition.
--!strict
-- LIKE FOR REWARD - SERVER

local SERVER_CONFIG = {
	GAME_ID = game.PlaceId, -- v46: this place's id (was hard-coded to the main game's id)
	REWARD_TYPE = "cash",
	REWARD_AMOUNT = 500,
	REWARD_ITEM_NAME = "",
	DATASTORE_KEY = "LikedGameReward",
	DATASTORE_NAME = "LikeRewardStore",
	REMOTE_REQUEST_NAME = "LikeRewardRequest",
	REMOTE_RESPONSE_NAME = "LikeRewardResponse",
	CHECK_COOLDOWN = 10,
	USE_MARKETPLACE_CHECK = true,
	DEBUG = false,
}

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 5))

local remotesFolder = ReplicatedStorage:FindFirstChild("LikeRewardRemotes")
if not remotesFolder then
	remotesFolder = Instance.new("Folder")
	remotesFolder.Name = "LikeRewardRemotes"
	remotesFolder.Parent = ReplicatedStorage
end

local function ensureRemote(name)
	local r = remotesFolder:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotesFolder
	end
	return r
end

local requestRemote = ensureRemote(SERVER_CONFIG.REMOTE_REQUEST_NAME)
local responseRemote = ensureRemote(SERVER_CONFIG.REMOTE_RESPONSE_NAME)

local rewardStore
local storeOk, storeErr = pcall(function()
	rewardStore = DataStoreService:GetDataStore(SERVER_CONFIG.DATASTORE_NAME)
end)
if not storeOk then
	warn("[LikeReward] DataStore unavailable: " .. tostring(storeErr))
end

local lastCheckTime = {}

local function canCheck(player)
	local userId = player.UserId
	local now = tick()
	local last = lastCheckTime[userId]
	if last and (now - last) < SERVER_CONFIG.CHECK_COOLDOWN then
		return false
	end
	lastCheckTime[userId] = now
	return true
end

local function hasAlreadyClaimed(player)
	if not rewardStore then return nil end
	local key = SERVER_CONFIG.DATASTORE_KEY .. "_" .. tostring(player.UserId)
	local ok, result = pcall(function() return rewardStore:GetAsync(key) end)
	if not ok then warn("[LikeReward] GetAsync failed: " .. tostring(result)); return nil end
	return result == true
end

local function markClaimed(player)
	if not rewardStore then return false end
	local key = SERVER_CONFIG.DATASTORE_KEY .. "_" .. tostring(player.UserId)
	local ok, err = pcall(function() rewardStore:SetAsync(key, true) end)
	if not ok then warn("[LikeReward] SetAsync failed: " .. tostring(err)); return false end
	return true
end

local function grantReward(player)
	local rewardType = SERVER_CONFIG.REWARD_TYPE
	if rewardType == "cash" or rewardType == "gems" then
		local leaderstats = player:FindFirstChild("leaderstats")
		if leaderstats then
			local currencyName = rewardType == "cash" and "Cash" or "Gems"
			local stat = leaderstats:FindFirstChild(currencyName) or leaderstats:FindFirstChild("Coins")
			if stat and (stat:IsA("IntValue") or stat:IsA("NumberValue")) then
				stat.Value = stat.Value + SERVER_CONFIG.REWARD_AMOUNT
				if SERVER_CONFIG.DEBUG then print("[LikeReward] Gave " .. SERVER_CONFIG.REWARD_AMOUNT .. " to " .. player.Name) end
				return true
			end
			warn("[LikeReward] currency stat not found for " .. player.Name)
			return false
		end
		warn("[LikeReward] leaderstats missing for " .. player.Name)
		return false
	end
	warn("[LikeReward] Unknown reward type: " .. tostring(rewardType))
	return false
end

requestRemote.OnServerEvent:Connect(function(player, clientReportsLiked)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "LikeRewardRequest", 3, 10) then return end
	if not canCheck(player) then
		responseRemote:FireClient(player, "cooldown")
		return
	end
	local claimed = hasAlreadyClaimed(player)
	if claimed == nil then
		responseRemote:FireClient(player, "error")
		return
	end
	if claimed then
		responseRemote:FireClient(player, "already_claimed")
		return
	end
	-- v46: only a literal true counts. NOTE: Roblox has no server-side "has this user favorited" API, so the favorite itself
	-- is checked on the client (AvatarEditorService:GetFavorite). The reward stays once per account (DataStore flag).
	if clientReportsLiked ~= true then
		responseRemote:FireClient(player, "not_liked")
		return
	end
	local granted = grantReward(player)
	if not granted then
		responseRemote:FireClient(player, "grant_failed")
		return
	end
	-- v73: save the cash right away (the claimed flag lives in its own store and is written next; without this a server
	-- closing before the next autosave kept the flag but lost the 500 cash)
	local sn = ServerScriptService:FindFirstChild("DataSaveNow")
	if sn then sn:Fire(player) end
	local saved = markClaimed(player)
	if not saved then
		warn("[LikeReward] Reward granted but flag not saved for " .. player.Name)
	end
	responseRemote:FireClient(player, "success", SERVER_CONFIG.REWARD_TYPE, SERVER_CONFIG.REWARD_AMOUNT)
end)

Players.PlayerRemoving:Connect(function(player)
	lastCheckTime[player.UserId] = nil
end)

print("[LikeReward] Server ready.")