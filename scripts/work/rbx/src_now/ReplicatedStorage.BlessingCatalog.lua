-- BlessingCatalog — single source of truth for every blessing (name, rarity, desc).
-- Used by the Index (collection screen) and milestone rewards. Keep in sync with
-- ServerScriptService.KitHandler.KIT_POOL.

local BlessingCatalog = {}

BlessingCatalog.RarityOrder = { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" }

BlessingCatalog.RarityColors = {
	COMMON    = Color3.fromRGB(120, 230, 95),
	RARE      = Color3.fromRGB(70, 160, 255),
	EPIC      = Color3.fromRGB(170, 85, 255),
	LEGENDARY = Color3.fromRGB(255, 200, 50),
	MYTHICAL  = Color3.fromRGB(235, 45, 45),
	CELESTIAL = Color3.fromRGB(255, 230, 140),
}

BlessingCatalog.RarityRank = {
	COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6,
}

-- Every rollable blessing (Default is NOT rollable so it is excluded).
BlessingCatalog.List = {
	{ name = "Kangaroo",         rarity = "COMMON",    desc = "Massive jump power. Bounces around the battlefield like crazy." },
	{ name = "Flash",            rarity = "COMMON",    desc = "Blazing footspeed. Fragile but very hard to catch." },
	{ name = "Tank",             rarity = "COMMON",    desc = "Heavy and slow, but hard to knock off a pillar." },
	{ name = "Swimmer",          rarity = "RARE",      desc = "Born in the deep. Survives in water on a meter, swims fast." },
	{ name = "Hot Potato",       rarity = "RARE",      desc = "Tick tock... pass the heat or get burned. Explosive chaos." },
	{ name = "Sloth",            rarity = "RARE",      desc = "Lie down and become untouchable — but you can't move for 10s." },
	{ name = "Phantom",          rarity = "EPIC",      desc = "Phase through danger. An otherworldly presence on the battlefield." },
	{ name = "Web Shooter",      rarity = "EPIC",      desc = "Swings into battle with sticky web shots." },
	{ name = "Builderman",       rarity = "EPIC",      desc = "The original legend. Builds his way to victory." },
	{ name = "Keyboard Warrior", rarity = "LEGENDARY", desc = "Types fury into existence. Walks on keys across thin air." },
	{ name = "Phoenix",          rarity = "LEGENDARY", desc = "Rises from the ashes — cheat death once each round." },
	{ name = "Judas",            rarity = "LEGENDARY", desc = "Betrayal. Blink straight behind the enemy you're aiming at." },
	{ name = "Berserker",        rarity = "MYTHICAL",  desc = "Raging power that grows stronger the closer to defeat." },
	{ name = "Infinity",         rarity = "MYTHICAL",  desc = "Boundless energy. Power that never runs out." },
	{ name = "Necromancer",      rarity = "MYTHICAL",  desc = "Raise the dead. Summon skeletons that fight beside you." },
	{ name = "Seraph",           rarity = "CELESTIAL", desc = "Angelic radiance. The rarest blessing — blessed with divine power." },
	{ name = "Chronos",          rarity = "CELESTIAL", desc = "Master of time itself. Bends moments to his will." },
}

BlessingCatalog.Total = #BlessingCatalog.List

-- Milestone rewards: claimable when the player owns >= count unique blessings.
BlessingCatalog.Milestones = {
	{ count = 6,  reward = "coins", amount = 1000,  label = "1,000 Coins" },
	{ count = 10, reward = "rolls", amount = 10,    label = "10 Rolls" },
	{ count = 14, reward = "coins", amount = 5000,  label = "5,000 Coins" },
	{ count = 17, reward = "coins", amount = 15000, label = "15,000 Coins" },
}

local byName = {}
for _, b in ipairs(BlessingCatalog.List) do
	byName[b.name] = b
end

function BlessingCatalog.get(name)
	return byName[name]
end

function BlessingCatalog.color(rarity)
	return BlessingCatalog.RarityColors[rarity] or BlessingCatalog.RarityColors.COMMON
end

function BlessingCatalog.percentOwned(ownedSet)
	local n = 0
	for _, b in ipairs(BlessingCatalog.List) do
		if ownedSet[b.name] then n += 1 end
	end
	return n, BlessingCatalog.Total
end

return BlessingCatalog