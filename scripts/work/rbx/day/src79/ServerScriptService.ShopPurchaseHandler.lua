local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))
local ShopCatalog = require(SSS:WaitForChild("ShopCatalog", 5))

local remote = RS:FindFirstChild("ShopPurchase")
if not remote then return end

remote.OnServerEvent:Connect(function(player, itemId)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ShopPurchase", 3, 2) then return end
	if type(itemId) ~= "string" then return end

	local item = ShopCatalog:getItem(itemId)
	if not item then return end
	-- v60 (Nguyen OK'd, Oct 10): the 4 Robux passes (VIP, 2X Coins, Super Luck, Fast Roll) are NEVER sold for coins.
	-- They come only from a real Robux purchase / ownership check (LeaderboardManager + DataManager). No charge, no grant.
	if item.type == "pass" then return end
	-- v58: never charge again for a pass the player already owns
	if item.type == "pass" and player:GetAttribute("Pass_" .. tostring(item.pass)) == true then return end

	local coins = ServerUtil:getCoins(player)
	if coins < item.price then
		remote:FireClient(player, "InsufficientFunds")
		return
	end

	ServerUtil:addCoins(player, -item.price)

	if item.type == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", item.amount, 0)
	elseif item.type == "coins" then
		ServerUtil:addCoins(player, item.amount)
	elseif item.type == "pass" then
		player:SetAttribute("Pass_" .. item.pass, true)
	end

	remote:FireClient(player, "PurchaseSuccess", itemId, item.name)
end)
