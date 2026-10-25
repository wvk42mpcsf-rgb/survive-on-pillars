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
	-- v13: Global 2x Luck is a REPEATABLE product: each buy = +1 hour of 2x luck for every player in every server
	-- (ServerScriptService.GlobalLuckService). Buys stack (end = max(now, end) + 1 hour).
	Global2xLuck1h = { productId = 3717583297, price = 2499, type = "globalluck", seconds = 3600 },
}

-- Game Passes (Robux, permanent) -> player attribute Pass_<pass> = true
ShopProducts.GamePasses = {
	-- new shop (Oct 2026)
	Global2xLuck = { gamepassId = 2027030302, price = 2499, pass = "Global2xLuck" }, -- OLD pass (v12). The shop sells the product Global2xLuck1h now; see GlobalLuck below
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

-- v13 world-wide Global 2x Luck (ServerScriptService.GlobalLuckService)
ShopProducts.GlobalLuck = {
	ProductKey = "Global2xLuck1h",    -- the product the hero card sells
	Seconds = 3600,                   -- per purchase
	MemoryMap = "GlobalLuck",         -- MemoryStore sorted map ...
	MemoryKey = "GlobalLuckEnd",      -- ... and key holding { endsAt = unix seconds, ids = recent PurchaseIds }
	Topic = "GlobalLuck",             -- MessagingService topic (instant cross-server update)
	PollSeconds = 30,                 -- fallback re-read of the store
	LegacyPassGivesServerLuck = false, -- true = the OLD gamepass also turns luck on while its owner is in the server
}

-- ===== v13 shop behaviour switches =====
-- TESTING ONLY: true = every pass card shows its price / buy pill even if you own it (the game's owner owns every
-- pass, so otherwise the test shop says "Owned!" everywhere) and tapping still opens Roblox's prompt.
-- THE REAL GAME MUST HAVE THIS false (then players see "Owned!" on passes they bought; Global 2x Luck is never owned).
ShopProducts.PreviewIgnoreOwnership = false -- v224 (Tab, Oct 13 2026): launch mode, owners see "Owned!" (was true = test mode)

-- The shop only opens in the lobby: it won't open while the player is in a round (player attribute InRound, set by
-- ServerScriptService.RoundSystem), and it closes itself if a round pulls the player in.
ShopProducts.LobbyOnly = true

-- HUD hidden while the shop is open (faded + slid out, restored exactly on close). "Gui/Child" = a top-level frame
-- inside a ScreenGui in PlayerGui, "Gui" alone = a whole ScreenGui, "@PlayerList" = Roblox's player list (only if
-- it was showing). To keep one of these on screen, move it to KeepHudWhenOpen (Keep wins).
ShopProducts.HideHudWhenOpen = {
	"HUD/Icons",               -- left button grid: Pass, Blessings, Shop, Roll, Settings, Items + Spectate
	"HUD/CurrencyContainer",   -- the cash box with +
	"HUD/DailyRewardsButton",  -- top-left calendar "31"
	"HUD/IndexButton",         -- top-left book
	"HUD/Icon",                -- top-left face with +
	"QuestsGUI/Container",     -- the purple side tab on the right edge
	"@PlayerList",             -- Roblox leaderboard, if it is open
}
-- Stays visible while the shop is open; the shop is centred in the space BELOW these when they show at the top.
-- RoundUI = the ROUND STARTING / INTERMISSION banner and the round timer + players-left pill.
ShopProducts.KeepHudWhenOpen = { "RoundUI" }
-- v14: the exact on-screen bars the shop measures (live AbsolutePosition / AbsoluteSize) and sits BELOW, 12 px clear,
-- together with Roblox's own top bar (GuiService:GetGuiInset / TopbarInset). Only these count: RoundUI also holds
-- an invisible full-time KillFeedContainer (top-right, 320x300) that v13 wrongly treated as part of the banner.
-- v15 (Nguyen, Oct 10 12:29 AM: "remove all the gui except the shop one when the shop is open"): while the shop is open
-- EVERY other game GUI is switched off by ReplicatedStorage.PanelHud (RoundUI's banner / timer / players-left included);
-- the shop is centred once below Roblox's top bar. false = back to the v13/v14 behaviour (HideHudWhenOpen only, RoundUI
-- kept; KeepHudBars is no longer measured in v15 either way).
ShopProducts.UsePanelHud = true
ShopProducts.KeepHudBars = { "RoundUI/IntermissionBar", "RoundUI/BannerShadow", "RoundUI/MatchStatusContainer" }

-- In-game (cash) prices for the legacy pass cards (ShopCatalog)
ShopProducts.CashPrices = {
	VIPPass = 1000,
	DoubleCoins = 800,
	SuperLuck = 1200,
}

-- Shop art (uploaded Oct 2026, owner user 681077373)
-- Shop art. v12 (Oct 10 2026, the approved v4m look) uploaded by Tab as Images for owner user 681077373;
-- ids + source files: files/game/shop/asset_ids_v12.json. Swap any icon by pasting a new rbxassetid here
-- (e.g. bal_cash / bal_roll = the balance-box icons, which the purchase fly-to-counter also uses).
ShopProducts.Art = {
	hero_earth = "rbxassetid://108592491890594",
	vip = "rbxassetid://98321729209491",
	luck2x = "rbxassetid://121521400614244",
	autoroll = "rbxassetid://115713349087240",
	fastroll = "rbxassetid://86651916858147",
	cash1 = "rbxassetid://137231125533467",
	cash2 = "rbxassetid://79089179045034",
	cash3 = "rbxassetid://100753751850655",
	cash4 = "rbxassetid://130635670666178",
	roll1 = "rbxassetid://80161755444471",
	roll2 = "rbxassetid://74853785672566",
	roll3 = "rbxassetid://94630739906074",
	roll4 = "rbxassetid://113175513768343",
	codes = "rbxassetid://115613909963626",
	bal_cash = "rbxassetid://89949741033281",
	bal_roll = "rbxassetid://77170855709570",
	basket = "rbxassetid://128243723889060",
	close_x = "rbxassetid://113515451471885",
	robux_dark = "rbxassetid://114428700749381",
	robux_hero = "rbxassetid://126279165450450",
	pattern = "rbxassetid://99269512886973",
	rays_card = "rbxassetid://113918428317679",
	rays_hero = "rbxassetid://79184445564938",
	clover_fx = "rbxassetid://124878965645535",
	fx_sparkle = "rbxassetid://112381050041303",
	fx_softglow = "rbxassetid://92572439839617",
	fx_pillglow = "rbxassetid://91434631402833",
	fx_ripple = "rbxassetid://117340115897655",
	-- older uploads, kept for the legacy / v2 views
	burst = "rbxassetid://139895958550221",
	glow = "rbxassetid://72181544636936",
	hero_clover = "rbxassetid://106170674554654",
	sparkle = "rbxassetid://126830701242503",
	sparkle_flat = "rbxassetid://73705147708558",
	star_gold = "rbxassetid://130880546666715",
	tab_cash = "rbxassetid://125228382715338",
	tab_clover = "rbxassetid://82629454126434",
	tab_codes = "rbxassetid://131212576046188",
	tab_dice = "rbxassetid://97383829158301",
	tab_star = "rbxassetid://114297922074788",
	robux = "rbxassetid://104482518836699",
}

-- What the shop shows, in order. A view renders this; to add a section or an item, add it here.
-- kind = "pass" (key into GamePasses) or "product" (key into Products) or "codes".
-- layout is a hint for the view: "hero" (full width), "pair" (2 per row), "tiles" (4 per row), "codes".
local ShopConfig_Catalog = {
	{ key = "boost", title = "Global Boost", layout = "hero", items = {
		{ kind = "product", key = "Global2xLuck1h", title = "GLOBAL 2x LUCK", desc = "2x luck for EVERYONE in the World for 1 hour!", art = "hero_earth" },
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

-- v48 (Tab, Oct 10 2026): the Roblox GROUP for the Free Rolls panel's "Join the Group" step.
-- 0 = no group yet: the step shows "COMING SOON", is greyed out, and is NOT required for the 10 rolls.
-- Once you make a group, paste its id here (the number in its link: roblox.com/communities/<THIS NUMBER>/name)
-- and republish. The step turns on by itself (the server checks player:IsInGroup); nothing else needs to change.
ShopProducts.GroupId = 0

return ShopProducts
