-- BattlePassClaimServer (HARDENED)
-- Server-authoritative: validates tier, level, premium ownership and double-claim,
-- and looks the reward up from BattlePassData instead of trusting the client.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")

local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local BPData = require(RS:WaitForChild("BattlePassData", 10))

local claimRemote = RS:FindFirstChild("BattlePassClaim")
if not claimRemote then
	claimRemote = Instance.new("RemoteEvent")
	claimRemote.Name = "BattlePassClaim"
	claimRemote.Parent = RS
end

local purchaseRemote = RS:FindFirstChild("BattlePassPurchase")
if not purchaseRemote then
	purchaseRemote = Instance.new("RemoteEvent")
	purchaseRemote.Name = "BattlePassPurchase"
	purchaseRemote.Parent = RS
end

-- In-flight lock so a client can't spam the same claim in the same tick
local claiming = {}

local function playerLevel(player)
	local xp = player:GetAttribute("BattlePassXP") or 0
	return math.floor(xp / BPData.XP_PER_LEVEL) + 1
end

local function grantReward(player, r)
	local t = r.type
	if t == "cash" then
		ServerUtil:addCoins(player, r.amt)
	elseif t == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", r.amt, 0)
	elseif t == "potion" then
		local pm = SSS:FindFirstChild("PotionManager")
		local addFn = pm and pm:FindFirstChild("AddPotion")
		if addFn then pcall(function() addFn:Invoke(player, r.id, r.amount or 1) end) end
	elseif t == "kit" then
		InventoryManager:addKit(player, r.kit)
	end
end

claimRemote.OnServerEvent:Connect(function(player, track, tier)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassClaim", 4, 1) then return end
	if track ~= "Free" and track ~= "Premium" then return end
	tier = tonumber(tier)
	if not tier then return end
	tier = math.floor(tier)

	-- must be a real reward slot
	local reward = BPData:getReward(track, tier)
	if not reward then return end

	-- premium rewards require the pass
	if track == "Premium" and player:GetAttribute("BattlePassPremium") ~= true then
		return
	end

	-- must have reached the level
	if playerLevel(player) < tier then return end

	-- must not already be claimed
	local flag = "BP_" .. track .. "Claimed_" .. tier
	if player:GetAttribute(flag) then return end

	-- in-flight lock
	local uid = player.UserId
	claiming[uid] = claiming[uid] or {}
	if claiming[uid][flag] then return end
	claiming[uid][flag] = true

	-- set the flag FIRST so a retry can't double-grant
	player:SetAttribute(flag, true)

	local ok = pcall(grantReward, player, reward)
	if not ok then
		-- roll back the flag so the player can try again
		player:SetAttribute(flag, nil)
	end
	claiming[uid][flag] = nil
end)

-- BUY BATTLE PASS: server decides how premium is granted (never the client)
purchaseRemote.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassPurchase", 3, 2) then return end
	if player:GetAttribute("BattlePassPremium") == true then return end

	local gid = BPData.PremiumGamePassId
	if gid and gid > 0 then
		pcall(function()
			MarketplaceService:PromptGamePassPurchase(player, gid)
		end)
	end
end)

-- Grant premium when the game pass purchase completes
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamepassId, wasPurchased)
	if not wasPurchased then return end
	if BPData.PremiumGamePassId and BPData.PremiumGamePassId > 0 and gamepassId == BPData.PremiumGamePassId then
		player:SetAttribute("BattlePassPremium", true)
	end
end)

-- Also re-check ownership on join (in case the purchase signal was missed)
Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		local gid = BPData.PremiumGamePassId
		if not gid or gid <= 0 then return end
		task.wait(5)
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gid)
		end)
		if ok and owns then player:SetAttribute("BattlePassPremium", true) end
	end)
end)
