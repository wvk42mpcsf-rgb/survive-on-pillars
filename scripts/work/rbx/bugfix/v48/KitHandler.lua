local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local KitManager = require(script.Parent:WaitForChild("KitManager"))
local InventoryManager = require(script.Parent:WaitForChild("InventoryManager"))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local RARITY_ORDER = {
	Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythical = 5, Celestial = 6,
}

local KIT_RARITIES = {
	Kangaroo = "Common", Flash = "Common", Tank = "Common",
	Swimmer = "Rare", ["Hot Potato"] = "Rare", Sloth = "Rare",
	Phantom = "Epic", ["Web Shooter"] = "Epic", Builderman = "Epic",
	["Keyboard Warrior"] = "Legendary", Phoenix = "Legendary", Judas = "Legendary",
	Berserker = "Mythical", Infinity = "Mythical", Necromancer = "Mythical",
	Seraph = "Celestial", Chronos = "Celestial",
}

-- v39 (Tab, Oct 10 2026, Nguyen's call): Epic 50 (was 15), Legendary 100 (new), Mythic 250 (was 80).
-- Each counter counts rolls since that rarity or better; at the threshold the roll is guaranteed AT LEAST that rarity.
local EPIC_PITY_THRESHOLD = 50
local LEGENDARY_PITY_THRESHOLD = 100
local MYTHIC_PITY_THRESHOLD = 250

local function rarityRank(rarity)
	return RARITY_ORDER[rarity] or 0
end

-- v40 (Nguyen, Oct 10): equipping a blessing no longer touches pity. Only PerformRoll changes the pity counters.

local selectEvent = RS:FindFirstChild("SelectKit")
if not selectEvent then
	selectEvent = Instance.new("RemoteEvent")
	selectEvent.Name = "SelectKit"
	selectEvent.Parent = RS
end
selectEvent.OnServerEvent:Connect(function(player, kitName)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "SelectKit", 6, 5) then return end
	-- v43: no equips mid-round (a mid-round morph replaced the body and the round lost track of the player)
	if player:GetAttribute("InRound") then return end
	if kitName and InventoryManager:hasKit(player, kitName) then
		KitManager:setKit(player, kitName)
		player:SetAttribute("KitUseCount_" .. kitName, (player:GetAttribute("KitUseCount_" .. kitName) or 0) + 1)
		print("[KitHandler] " .. player.Name .. " selected " .. kitName)
	end
end)

-- Server-authoritative roll pool. Rarer kits MUST have LOWER weight.
-- Weights are relative; drop chance = weight / total. Must match RollUI.Builder.
local KIT_POOL = {
	-- COMMON
	{name = "Kangaroo", rarity = "COMMON", weight = 20},
	{name = "Flash", rarity = "COMMON", weight = 20},
	{name = "Tank", rarity = "COMMON", weight = 20},
	-- RARE
	{name = "Swimmer", rarity = "RARE", weight = 10},
	{name = "Hot Potato", rarity = "RARE", weight = 10},
	{name = "Sloth", rarity = "RARE", weight = 10},
	-- EPIC
	{name = "Phantom", rarity = "EPIC", weight = 5},
	{name = "Web Shooter", rarity = "EPIC", weight = 5},
	{name = "Builderman", rarity = "EPIC", weight = 5},
	-- LEGENDARY
	{name = "Keyboard Warrior", rarity = "LEGENDARY", weight = 2},
	{name = "Phoenix", rarity = "LEGENDARY", weight = 2},
	{name = "Judas", rarity = "LEGENDARY", weight = 2},
	-- MYTHICAL
	{name = "Berserker", rarity = "MYTHICAL", weight = 0.5},
	{name = "Infinity", rarity = "MYTHICAL", weight = 0.5},
	{name = "Necromancer", rarity = "MYTHICAL", weight = 0.5},
	-- CELESTIAL
	{name = "Seraph", rarity = "CELESTIAL", weight = 0.3},
	{name = "Chronos", rarity = "CELESTIAL", weight = 0.3},
}

local RARITY_RANK = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Luck (Tab, Oct 2026): SuperLuck keeps its +50% on MYTHICAL/CELESTIAL. The 2x Luck pass (Pass_Luck2x) and the
-- server-wide Global 2x Luck (workspace attribute GlobalLuck2x, set by ServerScriptService.GlobalLuck while an owner
-- is in the server) each double the weight of LEGENDARY, MYTHICAL and CELESTIAL. They stack (both = 4x).
local LUCKY = { LEGENDARY = true, MYTHICAL = true, CELESTIAL = true }
local function luckWeight(player, k)
	local weight = k.weight
	if player and player:GetAttribute("Pass_SuperLuck") and (k.rarity == "MYTHICAL" or k.rarity == "CELESTIAL") then
		weight = weight * 1.5
	end
	if LUCKY[k.rarity] then
		if player and player:GetAttribute("Pass_Luck2x") == true then weight = weight * 2 end
		if workspace:GetAttribute("GlobalLuck2x") == true then weight = weight * 2 end
	end
	return weight
end

local function rollRandomKit(player)
	local total = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = luckWeight(player, k)
		total = total + weight
	end
	local r = math.random() * total
	local acc = 0
	for _, k in ipairs(KIT_POOL) do
		local weight = luckWeight(player, k)
		acc = acc + weight
		if r <= acc then return k end
	end
	return KIT_POOL[1]
end

local function rollWithPityServer(player, epicPity, mythicPity, legendaryPity)
	legendaryPity = legendaryPity or 0
	-- v39: the highest pity that is due wins (Mythic 250 > Legendary 100 > Epic 50)
	local pityRank = nil
	if mythicPity >= MYTHIC_PITY_THRESHOLD then
		pityRank = RARITY_RANK.MYTHICAL
	elseif legendaryPity >= LEGENDARY_PITY_THRESHOLD then
		pityRank = RARITY_RANK.LEGENDARY
	elseif epicPity >= EPIC_PITY_THRESHOLD then
		pityRank = RARITY_RANK.EPIC
	end
	local function candidatesFromRank(minRank)
		local c = {}
		for _, k in ipairs(KIT_POOL) do
			if RARITY_RANK[k.rarity] >= minRank then table.insert(c, k) end
		end
		return c
	end
	-- Luck potions (Tab, Oct 10 2026 fix): PotionManager sets RollLuck = "EPIC"/"LEGENDARY"/"MYTHICAL"/"CELESTIAL"
	-- when a luck potion is used ("Next roll: guaranteed X or better"), but nothing ever read it, so the potion was
	-- consumed for nothing. The next roll now honours it (weighted among the qualifying kits, same luck multipliers),
	-- then clears it. Pity still applies on top when it guarantees a higher tier.
	local luck = player and player:GetAttribute("RollLuck")
	local luckRank = type(luck) == "string" and RARITY_RANK[luck] or nil
	if luckRank then
		player:SetAttribute("RollLuck", nil)
		local minRank = math.max(luckRank, pityRank or 0)
		local c = candidatesFromRank(minRank)
		if #c > 0 then
			local total = 0
			for _, k in ipairs(c) do total = total + luckWeight(player, k) end
			local r = math.random() * total
			local acc = 0
			for _, k in ipairs(c) do
				acc = acc + luckWeight(player, k)
				if r <= acc then return k end
			end
			return c[#c]
		end
	end
	if pityRank then
		-- v39: weighted by the normal odds among the qualifying kits (was a flat pick, which made a Celestial as likely as an Epic)
		local c = candidatesFromRank(pityRank)
		if #c > 0 then
			local total = 0
			for _, k in ipairs(c) do total = total + luckWeight(player, k) end
			local r = math.random() * total
			local acc = 0
			for _, k in ipairs(c) do
				acc = acc + luckWeight(player, k)
				if r <= acc then return k end
			end
			return c[#c]
		end
	end
	return rollRandomKit(player)
end

-- Main roll remote: server picks the kit, deducts the roll, and unlocks it.
local performRollFunction = Instance.new("RemoteFunction")
performRollFunction.Name = "PerformRoll"
performRollFunction.Parent = RS
performRollFunction.OnServerInvoke = function(player)
	if not AntiCheat:isSane(player) then return nil end
	if not AntiCheat:rateLimit(player, "PerformRoll", 3, 1) then return nil end
	-- v43: no rolls mid-round (a roll equips, and equipping mid-round broke elimination tracking)
	if player:GetAttribute("InRound") then return nil end

	local rolls = player:GetAttribute("Rolls") or 0
	if rolls <= 0 then return nil end

	player:SetAttribute("Rolls", rolls - 1)
	local epicPity = (player:GetAttribute("EpicPityCounter") or 0) + 1
	local mythicPity = (player:GetAttribute("MythicPityCounter") or 0) + 1
	local legendaryPity = (player:GetAttribute("LegendaryPityCounter") or 0) + 1
	player:SetAttribute("EpicPityCounter", epicPity)
	player:SetAttribute("MythicPityCounter", mythicPity)
	player:SetAttribute("LegendaryPityCounter", legendaryPity)

	local kit = rollWithPityServer(player, epicPity, mythicPity, legendaryPity)
	if not kit then return nil end

	-- a hit resets its own counter and every lower one (Mythical/Celestial -> all 3, Legendary -> Legendary + Epic, Epic -> Epic)
	local rank = RARITY_RANK[kit.rarity] or 0
	if rank >= RARITY_RANK.MYTHICAL then
		player:SetAttribute("MythicPityCounter", 0)
		player:SetAttribute("LegendaryPityCounter", 0)
		player:SetAttribute("EpicPityCounter", 0)
	elseif rank >= RARITY_RANK.LEGENDARY then
		player:SetAttribute("LegendaryPityCounter", 0)
		player:SetAttribute("EpicPityCounter", 0)
	elseif rank >= RARITY_RANK.EPIC then
		player:SetAttribute("EpicPityCounter", 0)
	end

	if not InventoryManager:hasKit(player, kit.name) then
		InventoryManager:addKit(player, kit.name)
	end
	-- v45 (Nguyen, Oct 10): only auto-equip the rolled kit if it's RARER than the equipped one (or nothing is equipped),
	-- so a Common roll no longer replaces an equipped Celestial.
	local current = KitManager.getKitName and KitManager:getKitName(player) or player:GetAttribute("CurrentKit")
	local currentRank = (current and current ~= "Default" and KIT_RARITIES[current]) and rarityRank(KIT_RARITIES[current]) or 0
	local equipped = false
	if currentRank == 0 or rank > currentRank then
		KitManager:setKit(player, kit.name)
		equipped = true
	end

	local rollSpentHook = script.Parent:FindFirstChild("RollSpent")
	if rollSpentHook then rollSpentHook:Fire(player) end

	return {name = kit.name, rarity = kit.rarity, equipped = equipped}
end

-- Legacy SpendRoll remote kept only for backwards compatibility.
-- New rolls should use PerformRoll so results are server-authoritative.
local spendRollEvent = RS:FindFirstChild("SpendRoll")
if not spendRollEvent then
	spendRollEvent = Instance.new("RemoteEvent")
	spendRollEvent.Name = "SpendRoll"
	spendRollEvent.Parent = RS
end

-- Daily free roll remote
local dailyRollEvent = RS:FindFirstChild("ClaimDailyRoll")
if not dailyRollEvent then
	dailyRollEvent = Instance.new("RemoteEvent")
	dailyRollEvent.Name = "ClaimDailyRoll"
	dailyRollEvent.Parent = RS
end
-- In-flight lock so a rapid double-fire can't pass the date check twice.
local dailyRollClaiming = {}

-- v48 (Tab, Oct 10 2026): the daily +1 is replaced by the Free Rolls panel (InviteRewards: 10 Rolls every 24 h).
-- The remote and the code stay for rollback; set DAILY_ROLL_ENABLED = true to turn the old +1 back on.
local DAILY_ROLL_ENABLED = false
dailyRollEvent.OnServerEvent:Connect(function(player)
	if not DAILY_ROLL_ENABLED then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimDailyRoll", 5, 60) then return end

	local uid = player.UserId
	if dailyRollClaiming[uid] then return end

	local today = os.date("%Y-%m-%d")
	local claimed = player:GetAttribute("DailyRollClaimedDate")
	if claimed == today then return end

	dailyRollClaiming[uid] = true
	-- mark FIRST, then grant
	player:SetAttribute("DailyRollClaimedDate", today)
	player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + 1)
	dailyRollClaiming[uid] = nil
end)

Players.PlayerRemoving:Connect(function(player)
	dailyRollClaiming[player.UserId] = nil
end)

-- Starter values and saved/default data are owned by DataManager.
-- Do NOT assign coins/rolls/kits here, or saved data can be clobbered.
