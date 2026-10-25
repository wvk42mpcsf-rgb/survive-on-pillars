-- ============================================================
-- ShopProducts — single source of truth for shop products & gamepasses.
-- ⚙️ FILL IN the real productId / gamepassId values below.
-- Used by BOTH the client shop UI (to show prices + prompt) and the
-- server receipt handler (to actually grant the reward).
-- ============================================================
local ShopProducts = {}

-- Developer Products (Robux, one-time purchase) -> grant coins or rolls
ShopProducts.Products = {
	Cash500   = { productId = 0, price = 49,  type = "coins", amount = 500 },
	Cash2000  = { productId = 0, price = 149, type = "coins", amount = 2000 },
	Cash5000  = { productId = 0, price = 299, type = "coins", amount = 5000 },
	Cash15000 = { productId = 0, price = 699, type = "coins", amount = 15000 },
	Rolls25   = { productId = 0, price = 49,  type = "rolls", amount = 25 },
	Rolls100  = { productId = 0, price = 149, type = "rolls", amount = 100 },
	Rolls250  = { productId = 0, price = 299, type = "rolls", amount = 250 },
	Rolls600  = { productId = 0, price = 699, type = "rolls", amount = 600 },
}

-- Game Passes (Robux, permanent) -> set player attribute Pass_<pass>
ShopProducts.GamePasses = {
	VIPPass     = { gamepassId = 0, price = 199, pass = "VIPPass" },
	DoubleCoins = { gamepassId = 0, price = 149, pass = "DoubleCoins" },
	SuperLuck   = { gamepassId = 0, price = 249, pass = "SuperLuck" },
	FastRoll    = { gamepassId = 0, price = 199, pass = "FastRoll" },
}

-- In-game (cash) prices for the pass cards
ShopProducts.CashPrices = {
	VIPPass = 1000,
	DoubleCoins = 800,
	SuperLuck = 1200,
}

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

return ShopProducts
