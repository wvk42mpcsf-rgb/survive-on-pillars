-- ShopService (Tab, Oct 2026): the shop's CLIENT wiring, with no visuals in it.
-- A shop view (StarterGui.ShopGui.<ShopConfig.View>) draws the shop and calls these; swapping the look never
-- touches purchases, ownership, balances or codes. Everything server-side is authoritative:
--   passes   -> MarketplaceService:PromptGamePassPurchase  (LeaderboardManager + DataManager grant Pass_<name>)
--   products -> MarketplaceService:PromptProductPurchase   (LeaderboardManager.ProcessReceipt grants cash / rolls)
--   codes    -> ReplicatedStorage.RedeemCode (RemoteFunction, ServerScriptService.CodesServer)
--   cash buys of legacy roll packs -> ReplicatedStorage.ShopPurchase (ServerScriptService.ShopPurchaseHandler; v60: passes refused)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage:WaitForChild("ShopConfig"))
local player = Players.LocalPlayer

local Shop = {}
Shop.Config = Config
Shop.Catalog = Config.Catalog
Shop.Art = Config.Art or {}

-- tiny signal
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		local c = { Connected = true }
		function c.Disconnect()
			c.Connected = false
			local i = table.find(s.fns, fn)
			if i then table.remove(s.fns, i) end
		end
		return c
	end
	function s:Fire(...)
		for _, fn in ipairs(table.clone(self.fns)) do task.spawn(fn, ...) end
	end
	return s
end

Shop.BalanceChanged = signal()      -- (cash, rolls)
Shop.OwnershipChanged = signal()    -- (passKey, owned)
Shop.GlobalLuckChanged = signal()   -- (active, ownerName)
Shop.PurchaseFinished = signal()    -- ("pass" | "product", key, bought)
Shop.CashPurchaseResult = signal()  -- (status, itemId, itemName) from the legacy cash shop remote
Shop.RewardGranted = signal()       -- ("cash" | "rolls" | "globalluck", amount, productKey, info) after the server GRANTED a dev product
                                    --   (purely visual: the view plays its fly-to-counter; balances still come from the server)

-- ===== numbers =====
function Shop.format(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	while true do
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then break end
	end
	return s
end

-- ===== catalog lookups =====
function Shop.pass(key) return Config.GamePasses[key] end
function Shop.product(key) return Config.Products[key] end
function Shop.price(item)
	if item.kind == "pass" then local g = Config.GamePasses[item.key] return g and g.price or 0 end
	if item.kind == "product" then local p = Config.Products[item.key] return p and p.price or 0 end
	return 0
end
function Shop.amount(item)
	local p = item.kind == "product" and Config.Products[item.key]
	return p and p.amount or 0, p and p.type or nil
end
function Shop.section(key)
	for _, s in ipairs(Config.Catalog or {}) do if s.key == key then return s end end
end

-- ===== ownership =====
function Shop.owns(passKey)
	for _, a in ipairs(Config:ownedAttrs(passKey)) do
		if player:GetAttribute(a) == true then return true end
	end
	return false
end
-- what the shop SHOWS: "Owned!" only for real ownership and only when ShopConfig.PreviewIgnoreOwnership is off
function Shop.showOwned(passKey)
	if Config.PreviewIgnoreOwnership then return false end
	return Shop.owns(passKey)
end
do
	local watched = {}
	for key in pairs(Config.GamePasses) do
		for _, a in ipairs(Config:ownedAttrs(key)) do
			watched[a] = watched[a] or {}
			table.insert(watched[a], key)
		end
	end
	for attr, keys in pairs(watched) do
		player:GetAttributeChangedSignal(attr):Connect(function()
			for _, k in ipairs(keys) do Shop.OwnershipChanged:Fire(k, Shop.owns(k)) end
		end)
	end
end

-- ===== buying (never spends anything by itself: Roblox shows its own confirm prompt) =====
-- returns false, reason when the item can't be bought here
function Shop.buyPass(key)
	local g = Config.GamePasses[key]
	if not g or (g.gamepassId or 0) <= 0 then return false, "unavailable" end
	if Shop.owns(key) and not Config.PreviewIgnoreOwnership then return false, "owned" end
	local ok = pcall(function() MarketplaceService:PromptGamePassPurchase(player, g.gamepassId) end)
	return ok, ok and nil or "prompt_failed"
end
function Shop.buyProduct(key)
	local p = Config.Products[key]
	if not p or (p.productId or 0) <= 0 then return false, "unavailable" end
	local ok = pcall(function() MarketplaceService:PromptProductPurchase(player, p.productId) end)
	return ok, ok and nil or "prompt_failed"
end
function Shop.buy(item)
	if item.kind == "pass" then return Shop.buyPass(item.key) end
	if item.kind == "product" then return Shop.buyProduct(item.key) end
	return false, "unknown"
end
local shopRemote = ReplicatedStorage:FindFirstChild("ShopPurchase")
function Shop.buyWithCash(legacyItemId) -- the old in-game cash prices (ServerScriptService.ShopCatalog)
	-- v60: passes are Robux-only now (the server refuses cash for them), so a pass card shows the real Robux prompt instead
	if Config.GamePasses[legacyItemId] then return Shop.buyPass(legacyItemId) end
	shopRemote = shopRemote or ReplicatedStorage:FindFirstChild("ShopPurchase")
	if not shopRemote then return false, "unavailable" end
	shopRemote:FireServer(legacyItemId)
	return true
end
task.spawn(function()
	shopRemote = shopRemote or ReplicatedStorage:WaitForChild("ShopPurchase", 10)
	if shopRemote then
		shopRemote.OnClientEvent:Connect(function(status, id, nm) Shop.CashPurchaseResult:Fire(status, id, nm) end)
	end
end)

local passById, productById = {}, {}
for k, g in pairs(Config.GamePasses) do if (g.gamepassId or 0) > 0 then passById[g.gamepassId] = k end end
for k, p in pairs(Config.Products) do if (p.productId or 0) > 0 then productById[p.productId] = k end end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
	if plr == player then Shop.PurchaseFinished:Fire("pass", passById[id], bought == true) end
end)
MarketplaceService.PromptProductPurchaseFinished:Connect(function(uid, id, bought)
	if uid == player.UserId then Shop.PurchaseFinished:Fire("product", productById[id], bought == true) end
end)

-- server -> client "your cash / rolls pack was granted" (LeaderboardManager.ProcessReceipt fires it after a successful grant)
task.spawn(function()
	local ev = ReplicatedStorage:WaitForChild("ShopRewardGranted", 15)
	if ev and ev:IsA("RemoteEvent") then
		ev.OnClientEvent:Connect(function(info)
			if type(info) ~= "table" then return end
			local kind = info.type == "rolls" and "rolls" or (info.type == "globalluck" and "globalluck" or "cash")
			Shop.RewardGranted:Fire(kind, tonumber(info.amount) or 0, info.key, info)
		end)
	end
end)

-- ===== codes =====
-- yields; returns ok, message (message is ready to show)
local redeemBusy = false
function Shop.redeem(code)
	if type(code) ~= "string" or code:gsub("%s", "") == "" then return false, "Type a code first!" end
	if redeemBusy then return false, "One sec..." end
	local rf = ReplicatedStorage:FindFirstChild("RedeemCode") or ReplicatedStorage:WaitForChild("RedeemCode", 5)
	if not rf then return false, "Codes are offline right now" end
	redeemBusy = true
	local ok, res = pcall(function() return rf:InvokeServer(code) end)
	redeemBusy = false
	if ok and type(res) == "table" then return res.ok == true, tostring(res.msg or "") end
	return false, "Try again in a sec!"
end

-- ===== balances =====
local coinsValue
function Shop.cash() return coinsValue and coinsValue.Value or 0 end
function Shop.rolls() return player:GetAttribute("Rolls") or 0 end
local function fireBalance() Shop.BalanceChanged:Fire(Shop.cash(), Shop.rolls()) end
player:GetAttributeChangedSignal("Rolls"):Connect(fireBalance)
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 30)
	coinsValue = ls and (ls:FindFirstChild("Coins") or ls:WaitForChild("Coins", 10))
	if coinsValue then coinsValue.Changed:Connect(fireBalance) end
	fireBalance()
end)

-- ===== global luck (v13: world-wide timer; ServerScriptService.GlobalLuckService sets these) =====
-- end time = ReplicatedStorage.GlobalLuckEndsAt (NumberValue, unix seconds) / workspace attribute GlobalLuckEndsAt;
-- workspace.GlobalLuck2x = the server's own "luck is on" flag.
local endsValue = ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
function Shop.serverNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return ok and t or os.time()
end
function Shop.globalLuckEndsAt()
	endsValue = endsValue or ReplicatedStorage:FindFirstChild("GlobalLuckEndsAt")
	local a = endsValue and endsValue.Value or 0
	local b = tonumber(workspace:GetAttribute("GlobalLuckEndsAt")) or 0
	return math.max(a, b)
end
function Shop.globalLuckRemaining() return math.max(0, Shop.globalLuckEndsAt() - Shop.serverNow()) end
-- returns active, buyerOrOwnerName, secondsLeft (0 when it has no timer, e.g. the legacy pass switch)
function Shop.globalLuck()
	local left = Shop.globalLuckRemaining()
	local on = left > 0 or workspace:GetAttribute("GlobalLuck2x") == true
	return on, workspace:GetAttribute("GlobalLuckOwner") or "", left
end
-- "42:10" / "1:05:09"
function Shop.formatTime(sec)
	sec = math.max(0, math.ceil(tonumber(sec) or 0))
	local h, m, s = math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end
local function fireGL() Shop.GlobalLuckChanged:Fire(Shop.globalLuck()) end
workspace:GetAttributeChangedSignal("GlobalLuck2x"):Connect(fireGL)
workspace:GetAttributeChangedSignal("GlobalLuckOwner"):Connect(fireGL)
workspace:GetAttributeChangedSignal("GlobalLuckEndsAt"):Connect(fireGL)
task.spawn(function()
	endsValue = endsValue or ReplicatedStorage:WaitForChild("GlobalLuckEndsAt", 30)
	if endsValue then endsValue.Changed:Connect(fireGL) fireGL() end
end)

-- ===== lobby / round =====
function Shop.inRound() return player:GetAttribute("InRound") == true end

-- ===== settings =====
function Shop.reducedMotion() return player:GetAttribute("ReducedMotion") == true end

return Shop
