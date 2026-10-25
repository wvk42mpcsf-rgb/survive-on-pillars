-- ===== SHOP PURCHASE HANDLER =====
-- Processes coin purchases from the shop UI

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local purchaseEvent = RS:FindFirstChild("PurchaseTrail")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

if not purchaseEvent then return end

-- Store player purchases
local playerPurchases = {}  -- [userId] = {trails = {}, killEffects = {}}

-- ===== SERVER-SIDE PRICE CATALOG =====
-- The server NEVER trusts a price sent by the client. Only items listed here can be bought,
-- at exactly these prices. Add new sellable items here (name = price in coins).
local PRICE_CATALOG = {
	-- Trails
	["RainbowTrail"] = 500,
	["FireTrail"] = 400,
	["IceTrail"] = 400,
	["GalaxyTrail"] = 750,
	-- Kill effects
	["ExplosionEffect"] = 600,
	["LightningEffect"] = 800,
	["ConfettiEffect"] = 300,
}

purchaseEvent.OnServerEvent:Connect(function(player, itemName, _clientPrice)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "PurchaseTrail", 3, 2) then return end
	if type(itemName) ~= "string" then return end

	-- Look the price up server-side; ignore whatever the client sent.
	local price = PRICE_CATALOG[itemName]
	if not price then
		warn("[PurchaseHandler] " .. player.Name .. " tried to buy unknown item: " .. tostring(itemName))
		return
	end

	-- Get player's coins
	local coins = player:FindFirstChild("leaderstats") and player.leaderstats:FindFirstChild("Coins")
	if not coins then
		print("[PurchaseHandler] " .. player.Name .. " has no coins leaderstat")
		return
	end
	
	if coins.Value >= price then
		coins.Value = coins.Value - price
		
		-- Store purchase
		if not playerPurchases[player.UserId] then
			playerPurchases[player.UserId] = {trails = {}, killEffects = {}}
		end
		
		if itemName:find("Trail") then
			table.insert(playerPurchases[player.UserId].trails, itemName)
		elseif itemName:find("Effect") or itemName:find("Explosion") then
			table.insert(playerPurchases[player.UserId].killEffects, itemName)
		end
		
		print("[PurchaseHandler] " .. player.Name .. " bought " .. itemName .. " for " .. price .. " coins")
		
		-- Notify client of successful purchase
		local roundEvent = RS:FindFirstChild("RoundUIEvent")
		if roundEvent then
			roundEvent:FireClient(player, "PurchaseSuccess", "Purchased " .. itemName .. "!")
		end
	else
		print("[PurchaseHandler] " .. player.Name .. " can't afford " .. itemName .. " (" .. coins.Value .. " < " .. price .. ")")
	end
end)

-- Get player's owned items
function getPlayerPurchases(userId)
	return playerPurchases[userId] or {trails = {}, killEffects = {}}
end
