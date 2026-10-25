local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 5))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 5))

local function grantPotion(player, potionId, amount)
	local potionScript = ServerScriptService:FindFirstChild("PotionManager")
	if not potionScript then return end
	local addPotion = potionScript:FindFirstChild("AddPotion")
	if addPotion and addPotion:IsA("BindableFunction") then
		addPotion:Invoke(player, potionId, amount or 1)
	end
end

local claimEvent = Instance.new("RemoteEvent")
claimEvent.Name = "ClaimDailyReward"
claimEvent.Parent = ReplicatedStorage

-- 7-day repeating calendar rewards.
local REWARDS = {
	{ coins = 250, label = "250 Coins" },
	{ rolls = 10, label = "10 Rolls" },
	{ potion = "LegendaryLuckPotion", amount = 1, label = "Free Legendary Potion" },
	{ rolls = 25, label = "25 Rolls" },
	{ coins = 500, label = "500 Coins" },
	{ rolls = 50, label = "Free 50 Rolls" },
	{ potion = "MythicLuckPotion", amount = 1, label = "Free Mythical Potion" },
}

local function grantReward(player, reward)
	if reward.coins then
		ServerUtil:addCoins(player, reward.coins)
	end
	if reward.rolls then
		ServerUtil:addAttribute(player, "Rolls", reward.rolls, 0)
	end
	if reward.kits then
		local kit = reward.kits[math.random(1, #reward.kits)]
		InventoryManager:addKit(player, kit)
	end
	if reward.potion then
		grantPotion(player, reward.potion, reward.amount or 1)
	end
end

local function getNextStreak(player)
	local today = os.date("%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	local streak = player:GetAttribute("DailyRewardStreak") or 0

	if not last or last == "" then
		return 1
	end

	if last == today then
		return streak
	end

	local function parseDate(s)
		local y, m, d = string.match(s, "(%d+)%-(%d+)%-(%d+)")
		if not y then return nil end
		return os.time({ year = tonumber(y), month = tonumber(m), day = tonumber(d) })
	end

	local lastTime = parseDate(last)
	if not lastTime then return 1 end

	local now = os.time()
	local diffDays = math.floor((now - lastTime) / 86400 + 0.5)
	if diffDays <= 1 then
		return streak + 1
	end
	return 1
end

-- In-flight lock so a client can't fire the remote twice in the same tick
-- and pass the "last == today" check before the attribute is written.
local claiming = {}

claimEvent.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimDailyReward", 4, 60) then return end

	local uid = player.UserId
	if claiming[uid] then return end

	local today = os.date("%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	if last == today then return end

	local nextStreak = getNextStreak(player)
	local dayIndex = ((nextStreak - 1) % #REWARDS) + 1
	local reward = REWARDS[dayIndex]
	if not reward then return end

	claiming[uid] = true

	-- Mark as claimed FIRST so a rapid second call can't double-grant,
	-- then roll the mark back only if granting actually fails.
	player:SetAttribute("DailyRewardStreak", nextStreak)
	player:SetAttribute("DailyRewardLastClaimDate", today)

	local ok = pcall(grantReward, player, reward)
	if not ok then
		player:SetAttribute("DailyRewardLastClaimDate", last or "")
		claiming[uid] = nil
		return
	end

	claiming[uid] = nil
	claimEvent:FireClient(player, "Claimed", dayIndex, reward.label, nextStreak)
end)

Players.PlayerRemoving:Connect(function(player)
	claiming[player.UserId] = nil
end)
