--[[
	BattlePassData — single source of truth for battle pass tiers/rewards, XP curve and XP sources.
	Used by BOTH the server (validation + granting) and the client (display).
	The server NEVER trusts a client-sent reward table; it looks rewards up here by (track, tier).
	Season 1 (Tab, lane C, Oct 14 2026) per night/BATTLE-PASS-SPEC.md: free rewards on tiers 1,3,...,23 + 25 (Mythic Potion),
	premium on all 25 with SERAPH (the celestial blessing) at 25; XP curve 1,100 -> 3,170 per tier (51,240 total).
	The level math lives ONLY here (levelFromXP / progress / xpToReach): every reader must call it.
--]]
local BattlePassData = {}

BattlePassData.TIERS = 25
BattlePassData.SeasonNumber = 1
BattlePassData.SeasonName = "Sky Isles"
BattlePassData.SeasonEndsUtc = nil -- unix seconds; nil hides the countdown

-- LEGACY: the old flat curve. Kept so an old reader does not crash; NOTHING should use it (use levelFromXP).
BattlePassData.XP_PER_LEVEL = 3000

-- Battle Pass premium Game Pass ID (0 = purchase disabled).
-- Nguyen: create a Game Pass named 'Battle Pass Premium', suggested 399 R$, paste its id here.
BattlePassData.PremiumGamePassId = 0

-- ===== XP curve =====
-- XP to go from tier t to t+1 = Base + Step*(t-1). Tier 1 is reached at 0 XP.
BattlePassData.CurveBase = 1100
BattlePassData.CurveStep = 90

local reach = { [1] = 0 }
for t = 2, BattlePassData.TIERS do
	reach[t] = reach[t - 1] + BattlePassData.CurveBase + BattlePassData.CurveStep * (t - 2)
end
BattlePassData.Reach = reach -- cumulative XP needed to REACH each tier (Reach[25] = 51,240)

function BattlePassData:xpToReach(tier)
	tier = math.clamp(math.floor(tonumber(tier) or 1), 1, BattlePassData.TIERS)
	return reach[tier]
end

function BattlePassData:levelFromXP(xp)
	xp = tonumber(xp) or 0
	if xp ~= xp then xp = 0 end -- NaN guard
	local lvl = 1
	for t = 2, BattlePassData.TIERS do
		if xp >= reach[t] then lvl = t else break end
	end
	return lvl
end

-- tier, xpIntoTier, xpNeeded (xpNeeded = 0 at max tier)
function BattlePassData:progress(xp)
	xp = math.max(0, tonumber(xp) or 0)
	local lvl = BattlePassData:levelFromXP(xp)
	if lvl >= BattlePassData.TIERS then return lvl, xp - reach[lvl], 0 end
	return lvl, xp - reach[lvl], reach[lvl + 1] - reach[lvl]
end

-- ===== XP sources (server only: ServerScriptService.BattlePassXP) =====
BattlePassData.XP = {
	RoundPlayed = 60,      -- in the round >= MinRoundSeconds AND moved >= MinMoveStuds (or knocked someone off); AFK = 0
	MinRoundSeconds = 30,
	MinMoveStuds = 25,
	SurvivalEvery = 5,     -- 1 XP per 5 s alive in the round after GO!
	SurvivalCap = 60,      -- per round
	KnockOff = 30,         -- credited knock-off (v229 last hitter), players and bots count as victims
	KnockOffCapPerRound = 5,
	FirstWinOfDay = 250,   -- on top of RoundSystem's existing +250 win XP (UTC day, attribute BP_FirstWinDay)
}

-- owned blessing -> cash instead (the card says so before claiming)
BattlePassData.DupeCash = { COMMON = 250, RARE = 500, EPIC = 1000, LEGENDARY = 2500, MYTHICAL = 5000, CELESTIAL = 10000 }

-- ===== rewards =====
BattlePassData.Premium = {
	{ type = "cash", amt = 500, name = "500 Cash" },
	{ type = "rolls", amt = 2, name = "2 Rolls" },
	{ type = "potion", id = "XPPotion", name = "XP Potion", amount = 1 },
	{ type = "cash", amt = 750, name = "750 Cash" },
	{ type = "potion", id = "LuckPotion", name = "Luck Potion", amount = 1, milestone = true },
	{ type = "rolls", amt = 4, name = "4 Rolls" },
	{ type = "cash", amt = 1000, name = "1,000 Cash" },
	{ type = "potion", id = "CashPotion", name = "2 Cash Potions", amount = 2 },
	{ type = "rolls", amt = 5, name = "5 Rolls" },
	{ type = "kit", kit = "Phantom", name = "Phantom", rarity = "EPIC", milestone = true },
	{ type = "cash", amt = 1250, name = "1,250 Cash" },
	{ type = "potion", id = "LegendaryLuckPotion", name = "Legendary Potion", amount = 1 },
	{ type = "rolls", amt = 6, name = "6 Rolls" },
	{ type = "potion", id = "XPPotion", name = "2 XP Potions", amount = 2 },
	{ type = "kit", kit = "Judas", name = "Judas", rarity = "LEGENDARY", milestone = true },
	{ type = "cash", amt = 1750, name = "1,750 Cash" },
	{ type = "rolls", amt = 8, name = "8 Rolls" },
	{ type = "potion", id = "MythicLuckPotion", name = "Mythic Potion", amount = 1 },
	{ type = "cash", amt = 2000, name = "2,000 Cash" },
	{ type = "kit", kit = "Necromancer", name = "Necromancer", rarity = "MYTHICAL", milestone = true },
	{ type = "rolls", amt = 10, name = "10 Rolls" },
	{ type = "potion", id = "LegendaryLuckPotion", name = "2 Legendary Potions", amount = 2 },
	{ type = "cash", amt = 2500, name = "2,500 Cash" },
	{ type = "rolls", amt = 15, name = "15 Rolls" },
	{ type = "kit", kit = "Seraph", name = "Seraph", rarity = "CELESTIAL", milestone = true, featured = true },
}

BattlePassData.Free = {
	[1] = { type = "cash", amt = 150, name = "150 Cash" },
	[3] = { type = "rolls", amt = 1, name = "1 Roll" },
	[5] = { type = "potion", id = "CashPotion", name = "Cash Potion", amount = 1 },
	[7] = { type = "rolls", amt = 2, name = "2 Rolls" },
	[9] = { type = "cash", amt = 400, name = "400 Cash" },
	[11] = { type = "potion", id = "XPPotion", name = "XP Potion", amount = 1 },
	[13] = { type = "rolls", amt = 3, name = "3 Rolls" },
	[15] = { type = "potion", id = "LuckPotion", name = "Luck Potion", amount = 1 },
	[17] = { type = "cash", amt = 750, name = "750 Cash" },
	[19] = { type = "rolls", amt = 4, name = "4 Rolls" },
	[21] = { type = "potion", id = "LegendaryLuckPotion", name = "Legendary Potion", amount = 1 },
	[23] = { type = "rolls", amt = 5, name = "5 Rolls" },
	[25] = { type = "potion", id = "MythicLuckPotion", name = "Mythic Potion", amount = 1, milestone = true, featured = true },
}

-- Returns the reward table for a given track/tier, or nil
function BattlePassData:getReward(track, tier)
	if type(tier) ~= "number" or tier ~= tier then return nil end
	tier = math.floor(tier)
	if tier < 1 or tier > BattlePassData.TIERS then return nil end
	if track == "Free" then return BattlePassData.Free[tier]
	elseif track == "Premium" then return BattlePassData.Premium[tier] end
	return nil
end

-- the attribute that marks a claim (saved by DataManager's BP_* sweep)
function BattlePassData:flag(track, tier)
	return "BP_" .. track .. "Claimed_" .. tostring(tier)
end

-- every (track, tier) a player could claim right now, given their attributes (for the HUD pip and CLAIM ALL)
-- attrs: function(name) -> value  (player:GetAttribute on the server, the same on the client for display)
function BattlePassData:claimable(getAttr)
	local out = {}
	local lvl = BattlePassData:levelFromXP(getAttr("BattlePassXP") or 0)
	local premium = getAttr("BattlePassPremium") == true
	for tier = 1, math.min(lvl, BattlePassData.TIERS) do
		for _, track in ipairs({ "Free", "Premium" }) do
			if BattlePassData:getReward(track, tier) and (track == "Free" or premium) and not getAttr(BattlePassData:flag(track, tier)) then
				table.insert(out, { track = track, tier = tier })
			end
		end
	end
	return out
end

return BattlePassData
