-- BattlePassClaimServer (HARDENED; Season 1 backend, Tab lane C, Oct 14 2026)
-- Server-authoritative: validates track, tier, level (BattlePassData:levelFromXP), premium ownership and double-claim,
-- and looks the reward up from BattlePassData instead of trusting the client.
-- Remotes (ReplicatedStorage):
--   BattlePassClaim     (client -> server: track, tier)        existing, same arguments
--   BattlePassClaimAll  (client -> server: nothing)            NEW: claims every eligible tier in one go
--   BattlePassClaimed   (server -> client: list of results)    NEW: {track, tier, reward, dupe = {kit, cash} | nil} per claim
--   BattlePassPurchase  (client -> server)                     existing; prompts the gamepass only if the id > 0
-- Saving: claims are BP_<Free|Premium>Claimed_<tier> attributes, saved by DataManager's existing BP_* sweep (additive keys).
-- Rewards go through the game's own functions: ServerUtil:addCoins, ServerUtil:addAttribute("Rolls"),
-- PotionManager.AddPotion, InventoryManager:addKit. An owned blessing becomes BattlePassData.DupeCash cash.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")

local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local BPData = require(RS:WaitForChild("BattlePassData", 10))

local function remote(name)
	local r = RS:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = RS
	end
	return r
end
local claimRemote = remote("BattlePassClaim")
local claimAllRemote = remote("BattlePassClaimAll")
local claimedRemote = remote("BattlePassClaimed")
local purchaseRemote = remote("BattlePassPurchase")

-- One lock per player: a single claim and a claim-all can never run at the same time for the same player.
local busy = {}

local function playerLevel(player)
	return BPData:levelFromXP(player:GetAttribute("BattlePassXP") or 0)
end

-- what the claim will actually give (an owned blessing turns into cash)
local function resolve(player, r)
	if r.type == "kit" then
		local owned = false
		pcall(function() owned = InventoryManager:hasKit(player, r.kit) == true end)
		if owned then
			local cash = BPData.DupeCash[r.rarity or ""] or 1000
			return { type = "cash", amt = cash, name = string.format("%d Cash", cash) }, { kit = r.kit, cash = cash }
		end
	end
	return r, nil
end

local function grantReward(player, r)
	local t = r.type
	if t == "cash" then
		if ServerUtil:addCoins(player, r.amt) ~= true then error("no Coins stat yet") end
	elseif t == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", r.amt, 0)
	elseif t == "potion" then
		local pm = SSS:FindFirstChild("PotionManager")
		local addFn = pm and pm:FindFirstChild("AddPotion")
		if not addFn then error("PotionManager.AddPotion missing") end
		addFn:Invoke(player, r.id, r.amount or 1)
	elseif t == "kit" then
		InventoryManager:addKit(player, r.kit)
	else
		error("unknown reward type " .. tostring(t))
	end
end

-- Checks + grant for ONE (track, tier). Caller holds busy[player]. Returns a result row or nil.
local function claimOne(player, track, tier)
	if track ~= "Free" and track ~= "Premium" then return nil end
	if type(tier) ~= "number" or tier ~= tier then return nil end
	tier = math.floor(tier)
	local reward = BPData:getReward(track, tier)
	if not reward then return nil end -- must be a real reward slot
	if track == "Premium" and player:GetAttribute("BattlePassPremium") ~= true then return nil end
	if playerLevel(player) < tier then return nil end
	local flag = BPData:flag(track, tier)
	if player:GetAttribute(flag) then return nil end -- already claimed
	player:SetAttribute(flag, true) -- set FIRST so nothing can grant it twice
	local give, dupe = resolve(player, reward)
	local ok, err = pcall(grantReward, player, give)
	if not ok then
		player:SetAttribute(flag, nil) -- nothing was given: let them try again
		warn("[BattlePass] grant failed for " .. player.Name .. " " .. flag .. ": " .. tostring(err))
		return nil
	end
	return { track = track, tier = tier, reward = give, dupe = dupe, featured = reward.featured == true }
end

local function saveSoon(player)
	local sn = SSS:FindFirstChild("DataSaveNow")
	if sn then sn:Fire(player) end
end

local function run(player, fn)
	if not player:GetAttribute("DataLoaded") then return end -- never claim on top of a profile that is not loaded
	local uid = player.UserId
	if busy[uid] then return end
	busy[uid] = true
	local ok, results = pcall(fn)
	busy[uid] = nil
	if ok and results and #results > 0 then
		pcall(function() claimedRemote:FireClient(player, results) end)
		saveSoon(player)
	end
	return ok and results or nil
end

claimRemote.OnServerEvent:Connect(function(player, track, tier)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassClaim", 4, 1) then return end
	tier = tonumber(tier)
	if not tier then return end
	run(player, function()
		local r = claimOne(player, track, tier)
		return r and { r } or {}
	end)
end)

claimAllRemote.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "BattlePassClaimAll", 1, 2) then return end
	run(player, function()
		local out = {}
		for _, c in ipairs(BPData:claimable(function(k) return player:GetAttribute(k) end)) do
			local r = claimOne(player, c.track, c.tier)
			if r then table.insert(out, r) end
		end
		return out
	end)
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
		saveSoon(player)
	end
end)

-- Also re-check ownership on join (in case the purchase signal was missed)
local function checkOwnership(player)
	task.spawn(function()
		local gid = BPData.PremiumGamePassId
		if not gid or gid <= 0 then return end
		task.wait(5)
		if player.Parent ~= Players then return end
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gid)
		end)
		if ok and owns then player:SetAttribute("BattlePassPremium", true) end
	end)
end
Players.PlayerAdded:Connect(checkOwnership)
for _, p in ipairs(Players:GetPlayers()) do checkOwnership(p) end
Players.PlayerRemoving:Connect(function(p) busy[p.UserId] = nil end)
