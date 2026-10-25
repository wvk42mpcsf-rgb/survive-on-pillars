-- ============================================================
-- ShopConfig: THE one config file for the shop (Robux ids, prices, catalog, art).
-- Read by: ShopService (client purchase API) + the shop view, the receipt handler
-- (LeaderboardManager.ProcessReceipt), DataManager (pass save + re-check on join),
-- KitHandler (luck), GlobalLuck, RollUI (Auto/Fast roll locks).
-- ReplicatedStorage.ShopProducts is a one-line alias of this module (older scripts
-- require it by that name), so there is still only one place to edit.
--
-- SHIPPING TO THE REAL GAME: gamepasses + developer products belong to ONE
-- universe. The ids below were created on SOP Test (universe 10770059892).
-- Re-create them on the real game and paste the new ids here; nothing else
-- needs to change.
-- ============================================================
local ShopProducts = {}

-- Developer Products (Robux, buy many times) -> grant coins or rolls
ShopProducts.Products = {
	Cash500   = { productId = 3717553772, price = 49,  type = "coins", amount = 500 },
	Cash2000  = { productId = 3717553775, price = 149, type = "coins", amount = 2000 },
	Cash5000  = { productId = 3717553780, price = 299, type = "coins", amount = 5000 },
	Cash15000 = { productId = 3717553786, price = 699, type = "coins", amount = 15000 },
	Rolls25   = { productId = 3717553792, price = 49,  type = "rolls", amount = 25 },
	Rolls100  = { productId = 3717553794, price = 149, type = "rolls", amount = 100 },
	Rolls250  = { productId = 3717553799, price = 299, type = "rolls", amount = 250 },
	Rolls600  = { productId = 3717553804, price = 699, type = "rolls", amount = 600 },
}

-- Game Passes (Robux, permanent) -> player attribute Pass_<pass> = true
ShopProducts.GamePasses = {
	-- new shop (Oct 2026)
	Global2xLuck = { gamepassId = 2027030302, price = 2499, pass = "Global2xLuck" }, -- 2x luck for EVERYONE in the server while the owner is in it
	VIPPass      = { gamepassId = 2026082316, price = 399,  pass = "VIPPass" },      -- existing VIP perks (+50% cash)
	Luck2x       = { gamepassId = 2026466313, price = 249,  pass = "Luck2x" },       -- 2x luck on the owner's rolls
	AutoRoll     = { gamepassId = 2026568299, price = 79,   pass = "AutoRoll",     ownedBy = { "AutoRoll", "FastRoll" } },     -- unlocks AUTO ROLL only
	FastRollPass = { gamepassId = 2025806325, price = 49,   pass = "FastRollPass", ownedBy = { "FastRollPass", "FastRoll" } }, -- unlocks FAST ROLL only
	-- legacy passes (no Robux pass on this universe; still honoured for anyone who has the attribute)
	DoubleCoins = { gamepassId = 0, price = 149, pass = "DoubleCoins" },
	SuperLuck   = { gamepassId = 0, price = 249, pass = "SuperLuck" },
	FastRoll    = { gamepassId = 0, price = 199, pass = "FastRoll" }, -- legacy combo: unlocks FAST + AUTO
}

-- Every pass attribute DataManager saves (Pass_<name>)
ShopProducts.SavedPasses = { "VIPPass", "DoubleCoins", "SuperLuck", "FastRoll", "AutoRoll", "FastRollPass", "Luck2x", "Global2xLuck" }

-- Luck multipliers (used server-side by KitHandler on LEGENDARY / MYTHICAL / CELESTIAL weights)
ShopProducts.Luck = { Personal2x = 2, Global2x = 2 }

-- In-game (cash) prices for the legacy pass cards (ShopCatalog)
ShopProducts.CashPrices = {
	VIPPass = 1000,
	DoubleCoins = 800,
	SuperLuck = 1200,
}

-- Shop art (uploaded Oct 2026, owner user 681077373)
ShopProducts.Art = {
	autoroll = "rbxassetid://71158619412145",
	basket = "rbxassetid://128572864215250",
	burst = "rbxassetid://139895958550221",
	cash1 = "rbxassetid://115179315525239",
	cash2 = "rbxassetid://133785702618262",
	cash3 = "rbxassetid://130928457935608",
	cash4 = "rbxassetid://138665679556345",
	codes = "rbxassetid://129582997860247",
	fastroll = "rbxassetid://100803107965995",
	glow = "rbxassetid://72181544636936",
	hero_clover = "rbxassetid://106170674554654",
	luck2x = "rbxassetid://99279310548801",
	pattern = "rbxassetid://101794532067528",
	roll1 = "rbxassetid://81654220434649",
	roll2 = "rbxassetid://138662124921800",
	roll3 = "rbxassetid://80074944345157",
	roll4 = "rbxassetid://136341738605931",
	sparkle = "rbxassetid://126830701242503",
	sparkle_flat = "rbxassetid://73705147708558",
	star_gold = "rbxassetid://130880546666715",
	tab_cash = "rbxassetid://125228382715338",
	tab_clover = "rbxassetid://82629454126434",
	tab_codes = "rbxassetid://131212576046188",
	tab_dice = "rbxassetid://97383829158301",
	tab_star = "rbxassetid://114297922074788",
	vip = "rbxassetid://120112096419854",
	robux = "rbxassetid://104482518836699",
}

-- What the shop shows, in order. A view renders this; to add a section or an item, add it here.
-- kind = "pass" (key into GamePasses) or "product" (key into Products) or "codes".
-- layout is a hint for the view: "hero" (full width), "pair" (2 per row), "tiles" (4 per row), "codes".
local ShopConfig_Catalog = {
	{ key = "boost", title = "Global Boost", layout = "hero", items = {
		{ kind = "pass", key = "Global2xLuck", title = "GLOBAL 2x LUCK", desc = "2x luck for EVERYONE in the server!", art = "hero_clover" },
	} },
	{ key = "passes", title = "Passes", layout = "pair", items = {
		{ kind = "pass", key = "VIPPass",      title = "VIP",       desc = "+50% cash from every win & elimination!", art = "vip" },
		{ kind = "pass", key = "Luck2x",       title = "2x LUCK",   desc = "Double your luck on every roll, forever!", art = "luck2x" },
		{ kind = "pass", key = "AutoRoll",     title = "AUTO ROLL", desc = "Rolls for you automatically!",            art = "autoroll" },
		{ kind = "pass", key = "FastRollPass", title = "FAST ROLL", desc = "Skip the spin and roll way faster!",      art = "fastroll" },
	} },
	{ key = "cash", title = "Cash", layout = "tiles", items = {
		{ kind = "product", key = "Cash500",   art = "cash1" },
		{ kind = "product", key = "Cash2000",  art = "cash2" },
		{ kind = "product", key = "Cash5000",  art = "cash3", badge = "POPULAR" },
		{ kind = "product", key = "Cash15000", art = "cash4", badge = "BEST" },
	} },
	{ key = "rolls", title = "Rolls", layout = "tiles", items = {
		{ kind = "product", key = "Rolls25",  art = "roll1" },
		{ kind = "product", key = "Rolls100", art = "roll2" },
		{ kind = "product", key = "Rolls250", art = "roll3", badge = "POPULAR" },
		{ kind = "product", key = "Rolls600", art = "roll4", badge = "BEST" },
	} },
	{ key = "codes", title = "Codes", layout = "codes", items = {} },
}
ShopProducts.Catalog = ShopConfig_Catalog

-- Which ModuleScript inside StarterGui.ShopGui draws the shop. Swap the look by dropping in a new view module
-- and changing this name (the view contract is at the top of ShopGui.ShopController).
ShopProducts.View = "ShopView"

-- Lookups by real id (only non-zero ids are registered)
local byProduct, byPass = {}, {}
for key, p in pairs(ShopProducts.Products) do
	if p.productId and p.productId > 0 then byProduct[p.productId] = { key = key, def = p } end
end
for key, g in pairs(ShopProducts.GamePasses) do
	if g.gamepassId and g.gamepassId > 0 then byPass[g.gamepassId] = { key = key, def = g } end
end

function ShopProducts:getByProductId(id)
	return byProduct[id]
end

function ShopProducts:getByGamePassId(id)
	return byPass[id]
end

-- Attributes that count as owning a pass (legacy FastRoll owners own both Auto and Fast).
function ShopProducts:ownedAttrs(passKey)
	local g = self.GamePasses[passKey]
	if not g then return {} end
	local t = {}
	for _, n in ipairs(g.ownedBy or { g.pass }) do table.insert(t, "Pass_" .. n) end
	return t
end

return ShopProducts
