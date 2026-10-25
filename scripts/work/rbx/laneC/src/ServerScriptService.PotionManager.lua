local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

local usePotionEvent = RS:WaitForChild("UsePotion", 5)
local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)

local potions = {
	{id="CashPotion", name="Cash Potion", desc="Instantly grants $500 cash.", effect="cash", amount=500},
	{id="XPPotion", name="XP Potion", desc="Instantly grants 300 Battle Pass XP.", effect="xp", amount=300},
	{id="LuckPotion", name="Luck Potion", desc="Next roll: guaranteed EPIC or better.", effect="luck", rarity="EPIC"},
	{id="LegendaryLuckPotion", name="Legendary Potion", desc="Next roll: guaranteed LEGENDARY or better.", effect="luck", rarity="LEGENDARY"},
	{id="MythicLuckPotion", name="Mythic Potion", desc="Next roll: guaranteed MYTHICAL or better.", effect="luck", rarity="MYTHICAL"},
	{id="CelestialPotion", name="Celestial Potion", desc="Next roll: GUARANTEED CELESTIAL blessing.", effect="luck", rarity="CELESTIAL"},
}

local function ensurePotionData(player)
	for _, p in ipairs(potions) do
		if player:GetAttribute("Potion_" .. p.id) == nil then
			player:SetAttribute("Potion_" .. p.id, 0)
		end
	end
end

local function getPotionCount(player, id)
	ensurePotionData(player)
	return player:GetAttribute("Potion_" .. id) or 0
end

local function setPotionCount(player, id, count)
	ensurePotionData(player)
	player:SetAttribute("Potion_" .. id, math.max(0, count))
end

local function sendPotions(player)
	ensurePotionData(player)
	local payload = {}
	for _, p in ipairs(potions) do
		table.insert(payload, {
			id = p.id,
			name = p.name,
			desc = p.desc,
			effect = p.effect,
			amount = p.amount,
			rarity = p.rarity,
			count = getPotionCount(player, p.id),
		})
	end
	potionUpdateEvent:FireClient(player, payload)
end

local function addPotion(player, id, amount)
	amount = amount or 1
	local cur = getPotionCount(player, id)
	setPotionCount(player, id, cur + amount)
	sendPotions(player)
end

if usePotionEvent then
	usePotionEvent.OnServerEvent:Connect(function(player, potionId)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "UsePotion", 3, 1) then return end

		local potion = nil
		for _, p in ipairs(potions) do
			if p.id == potionId then
				potion = p
				break
			end
		end
		if not potion then return end

		local count = getPotionCount(player, potionId)
		if count <= 0 then return end
		-- v35 (Tab): only one luck potion can wait on the next roll. Using a second one used to overwrite the first
		-- (a Celestial could be replaced by a plain Luck potion), wasting it. Now it's refused and kept.
		if potion.effect == "luck" and player:GetAttribute("RollLuck") ~= nil then return end

		setPotionCount(player, potionId, count - 1)

		if potion.effect == "cash" then
			ServerUtil:addCoins(player, potion.amount)
		elseif potion.effect == "xp" then
			ServerUtil:addAttribute(player, "BattlePassXP", potion.amount, 0)
		elseif potion.effect == "luck" then
			player:SetAttribute("RollLuck", potion.rarity)
		end

		sendPotions(player)
	end)
end

-- v68: the old SpendRoll listener (cleared RollLuck 1 s after ANY SpendRoll fire) is gone. No client fires SpendRoll any
-- more, and a real roll already uses up the luck potion itself (KitHandler PerformRoll), so the listener could only ever
-- erase a waiting Celestial/Mythic luck potion. The remote object stays (KitHandler keeps it for old clients).

-- Initialize existing players
for _, player in ipairs(Players:GetPlayers()) do
	ensurePotionData(player)
	task.delay(1, function() sendPotions(player) end)
end
Players.PlayerAdded:Connect(function(player)
	ensurePotionData(player)
	task.delay(1, function() sendPotions(player) end)
end)

local DataLoadedEvent = SSS:FindFirstChild("DataLoadedEvent")
if DataLoadedEvent then
	DataLoadedEvent.Event:Connect(function(player)
		ensurePotionData(player)
		sendPotions(player)
	end)
end

-- Expose addPotion for other scripts via BindableFunction
local addPotionFunction = Instance.new("BindableFunction")
addPotionFunction.Name = "AddPotion"
addPotionFunction.Parent = script
addPotionFunction.OnInvoke = function(player, id, amount)
	addPotion(player, id, amount)
	return true
end
