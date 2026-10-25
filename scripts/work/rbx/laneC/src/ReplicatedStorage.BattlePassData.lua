--[[
	BattlePassData — single source of truth for battle pass tiers/rewards.
	Used by BOTH the server (validation + granting) and the client (display).
	The server NEVER trusts a client-sent reward table; it looks rewards up here by (track, tier).
--]]
local BattlePassData = {}

BattlePassData.TIERS = 25
BattlePassData.XP_PER_LEVEL = 3000

-- ⚙️ Set this to your Battle Pass premium Game Pass ID (0 = purchase disabled)
BattlePassData.PremiumGamePassId = 0

BattlePassData.Premium = {
	{type="cash", amt=500, name="500 Cash"}, {type="rolls", amt=2, name="2 Rolls"},
	{type="cash", amt=750, name="750 Cash"}, {type="rolls", amt=3, name="3 Rolls"},
	{type="kit", kit="Phantom", name="Phantom", rarity="EPIC"}, {type="cash", amt=1000, name="1,000 Cash"},
	{type="rolls", amt=5, name="5 Rolls"}, {type="potion", id="LuckPotion", name="Luck Potion", amount=1},
	{type="cash", amt=1250, name="1,250 Cash"}, {type="kit", kit="Keyboard Warrior", name="Keyboard Warrior", rarity="LEGENDARY"},
	{type="rolls", amt=8, name="8 Rolls"}, {type="cash", amt=1500, name="1,500 Cash"},
	{type="potion", id="MythicLuckPotion", name="Mythic Potion", amount=1}, {type="rolls", amt=10, name="10 Rolls"},
	{type="kit", kit="Berserker", name="Berserker", rarity="MYTHICAL"}, {type="cash", amt=2000, name="2,000 Cash"},
	{type="rolls", amt=15, name="15 Rolls"}, {type="potion", id="CelestialPotion", name="Celestial Potion", amount=1},
	{type="cash", amt=2500, name="2,500 Cash"}, {type="kit", kit="Infinity", name="Infinity", rarity="MYTHICAL"},
	{type="rolls", amt=20, name="20 Rolls"}, {type="cash", amt=3000, name="3,000 Cash"},
	{type="potion", id="CelestialPotion", name="Celestial Potion", amount=1}, {type="rolls", amt=25, name="25 Rolls"},
	{type="kit", kit="Chronos", name="Chronos", rarity="CELESTIAL"},
}

BattlePassData.Free = {
	[1]={type="cash", amt=250, name="250 Cash"}, [3]={type="rolls", amt=1, name="1 Roll"},
	[5]={type="kit", kit="Kangaroo", name="Kangaroo", rarity="COMMON"}, [7]={type="cash", amt=400, name="400 Cash"},
	[9]={type="rolls", amt=2, name="2 Rolls"}, [11]={type="cash", amt=600, name="600 Cash"},
	[13]={type="kit", kit="Swimmer", name="Swimmer", rarity="RARE"}, [15]={type="cash", amt=800, name="800 Cash"},
	[17]={type="rolls", amt=3, name="3 Rolls"}, [19]={type="potion", id="LuckPotion", name="Luck Potion", amount=1},
	[21]={type="cash", amt=1000, name="1,000 Cash"}, [23]={type="kit", kit="Phantom", name="Phantom", rarity="EPIC"},
	[25]={type="cash", amt=1200, name="1,200 Cash"},
}

-- Returns the reward table for a given track/tier, or nil
function BattlePassData:getReward(track, tier)
	if type(tier) ~= "number" then return nil end
	tier = math.floor(tier)
	if tier < 1 or tier > BattlePassData.TIERS then return nil end
	if track == "Free" then return BattlePassData.Free[tier]
	elseif track == "Premium" then return BattlePassData.Premium[tier] end
	return nil
end

return BattlePassData
