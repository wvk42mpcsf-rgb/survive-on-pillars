-- LeaderboardManager: tracks Most Rolls, Most Wins, Most Robux Spent
-- Updates 3 SurfaceGuis under Workspace.LeaderboardHub every 30s.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")

local STORE_VERSION = "v1"
local rollsStore = DataStoreService:GetOrderedDataStore("LB_TotalRolls_" .. STORE_VERSION)
local winsStore  = DataStoreService:GetOrderedDataStore("LB_TotalWins_" .. STORE_VERSION)
local robuxStore = DataStoreService:GetOrderedDataStore("LB_RobuxSpent_" .. STORE_VERSION)

-- v74 (Tab night shift): names are cached. The boards refresh every 30 s and used to look up all 30 names again each time
-- (30 web calls per refresh per server, each one yielding; a throttled call showed "Player_<id>" on the board).
local nameCache = {} -- [userId] = name (a failed lookup is retried on a later refresh)
local function safeGetName(userId)
	if nameCache[userId] then return nameCache[userId] end
	local inGame = Players:GetPlayerByUserId(userId)
	if inGame then nameCache[userId] = inGame.Name return inGame.Name end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	 end)
	if ok and name then nameCache[userId] = name return name end
	return "Player_" .. userId
end

-- ==================== Track TotalRolls ====================
local RollSpent = SSS:WaitForChild("RollSpent", 10)
if RollSpent then
	RollSpent.Event:Connect(function(player)
		local cur = player:GetAttribute("TotalRolls") or 0
		player:SetAttribute("TotalRolls", cur + 1)
	end)
end

-- ==================== Track RobuxSpent ====================
-- Product prices lookup via MarketplaceService
local productPriceCache = {}
local function getProductPrice(productId)
	if productPriceCache[productId] then return productPriceCache[productId] end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(productId, Enum.InfoType.Product)
	end)
	if ok and info and info.PriceInRobux then
		productPriceCache[productId] = info.PriceInRobux
		return info.PriceInRobux
	end
	return 0
end

-- Shared product config (single source of truth for ids + rewards)
local ShopProducts = require(RS:WaitForChild("ShopProducts", 10))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))

-- THE ONLY ProcessReceipt in the game (Tab, Oct 2026: hardened for the new shop's real developer products).
-- Grants cash / rolls from ShopConfig.Products (v13: and +1 hour of world-wide Global 2x Luck, see GlobalLuckService). Waits for the player's data to load, never grants the same
-- PurchaseId twice in one server, only counts RobuxSpent once the grant really happened, and asks DataManager
-- to save right away so a purchase isn't lost if the server closes before the next autosave.
local grantedReceipts = {} -- [PurchaseId] = true
local saveNow = SSS:FindFirstChild("DataSaveNow")
MarketplaceService.ProcessReceipt = function(receiptInfo)
	if grantedReceipts[receiptInfo.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		-- Player left before we could grant; Roblox retries the next time they join a server.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if player:GetAttribute("DataLoaded") ~= true then
		local t0 = os.clock()
		repeat task.wait(0.25) until player:GetAttribute("DataLoaded") == true or not player.Parent or os.clock() - t0 > 15
		if player:GetAttribute("DataLoaded") ~= true or not player.Parent then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	-- Tab (save-wipe fix follow-up, Oct 10 2026): a session whose save is blocked (its load failed, or another server owns the
	-- save) could never keep this grant, so don't consume the receipt: Roblox retries it on their next join. Studio is exempt.
	if player:GetAttribute("SaveBlocked") == true and not game:GetService("RunService"):IsStudio() then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local entry = ShopProducts:getByProductId(receiptInfo.ProductId)
	local rewardInfo = nil
	if entry and entry.def.type == "globalluck" then
		-- Global 2x Luck (1 hour, repeatable): extend the WORLD-WIDE end time (MemoryStore, atomic, idempotent per
		-- PurchaseId across servers). Granted only after the shared write succeeded; otherwise Roblox retries.
		local okGL, newEnd = pcall(function()
			return require(SSS:WaitForChild("GlobalLuckService", 10)).extend(receiptInfo.PurchaseId, entry.def.seconds or 3600, player)
		end)
		if not okGL or not newEnd then
			warn("[Shop] Global 2x Luck could not be extended for " .. player.Name .. ": " .. tostring(newEnd))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		rewardInfo = { type = "globalluck", amount = entry.def.seconds or 3600, key = entry.key, endsAt = newEnd }
	elseif entry then
		local def = entry.def
		local ok, granted = pcall(function()
			if def.type == "coins" then
				return ServerUtil:addCoins(player, def.amount) == true
			elseif def.type == "rolls" then
				ServerUtil:addAttribute(player, "Rolls", def.amount, 0)
				return true
			end
			return false
		end)
		if not ok or not granted then
			-- Do not consume the receipt if granting failed, so Roblox retries it.
			warn("[Shop] could not grant product " .. tostring(receiptInfo.ProductId) .. " to " .. player.Name)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	grantedReceipts[receiptInfo.PurchaseId] = true
	-- tell the buyer's client so the shop can play its reward animation (visual only; never affects the grant)
	if entry then
		local rewardEvent = RS:FindFirstChild("ShopRewardGranted")
		if rewardEvent then
			pcall(function() rewardEvent:FireClient(player, rewardInfo or { type = entry.def.type, amount = entry.def.amount, key = entry.key }) end)
		end
	end

	-- track RobuxSpent (leaderboard) once the purchase is granted
	local price = tonumber(receiptInfo.CurrencySpent) or 0
	if price <= 0 then price = getProductPrice(receiptInfo.ProductId) end
	if price > 0 then
		local cur = player:GetAttribute("RobuxSpent") or 0
		player:SetAttribute("RobuxSpent", cur + price)
	end
	-- v73: save right now and WAIT for it (up to ~10 s) before telling Roblox the purchase is done, so a server that closes
	-- a moment later can't lose a paid grant. Falls back to the old fire-and-forget save if the sync save isn't there.
	local saveSync = SSS:FindFirstChild("DataSaveSync")
	local synced = false
	if saveSync then
		local done = false
		task.spawn(function()
			local ok, r = pcall(function() return saveSync:Invoke(player) end)
			synced = ok and r == true
			done = true
		end)
		local t0 = os.clock()
		while not done and os.clock() - t0 < 10 do task.wait(0.1) end
	end
	if not synced then
		saveNow = saveNow or SSS:FindFirstChild("DataSaveNow")
		if saveNow then saveNow:Fire(player) end
	end

	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Gamepass bought in this session: unlock it right away (DataManager also re-checks real ownership on every join).
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamepassId, wasPurchased)
	if not wasPurchased or not player then return end
	local entry = ShopProducts:getByGamePassId(gamepassId)
	if entry then
		pcall(function() player:SetAttribute("Pass_" .. entry.def.pass, true) end)
		saveNow = saveNow or SSS:FindFirstChild("DataSaveNow")
		if saveNow then saveNow:Fire(player) end
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(gamepassId, Enum.InfoType.GamePass)
	end)
	if ok and info and info.PriceInRobux then
		local cur = player:GetAttribute("RobuxSpent") or 0
		player:SetAttribute("RobuxSpent", cur + info.PriceInRobux)
	end
end)

-- ==================== Save to OrderedDataStores ====================
local lastWritten = {} -- [userId] = { r = rolls, w = wins, x = robux } last values this server wrote
local function saveStats(player)
	local uid = player.UserId
	local totalRolls = player:GetAttribute("TotalRolls") or 0
	local wins = 0
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local w = leaderstats:FindFirstChild("Wins")
		if w then wins = w.Value end
	end
	local robuxSpent = player:GetAttribute("RobuxSpent") or 0

	-- v74: only write a board value that changed since this server last wrote it (these writes share the per-server
	-- DataStore budget with player saves; unchanged values were rewritten for every player every minute)
	local last = lastWritten[uid] or {}
	lastWritten[uid] = last
	if totalRolls > 0 and last.r ~= totalRolls then if pcall(function() rollsStore:SetAsync(tostring(uid), totalRolls) end) then last.r = totalRolls end end
	if wins > 0       and last.w ~= wins then if pcall(function() winsStore:SetAsync(tostring(uid), wins) end) then last.w = wins end end
	if robuxSpent > 0 and last.x ~= robuxSpent then if pcall(function() robuxStore:SetAsync(tostring(uid), robuxSpent) end) then last.x = robuxSpent end end
end

Players.PlayerRemoving:Connect(function(player)
	task.spawn(function() pcall(saveStats, player) lastWritten[player.UserId] = nil end)
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			pcall(saveStats, p)
		end
	end
end)

-- ==================== Update SurfaceGui displays ====================
local hub = workspace:WaitForChild("LeaderboardHub", 30)
if not hub then return end

local function formatNumber(n)
	if n >= 1000000 then return string.format("%.1fM", n/1000000) end
	if n >= 1000    then return string.format("%.1fK", n/1000) end
	return tostring(n)
end

local function fetchTop(store)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then return {} end
	local ok2, data = pcall(function() return pages:GetCurrentPage() end)
	if not ok2 then return {} end
	local out = {}
	for _, entry in ipairs(data) do
		table.insert(out, {userId = tonumber(entry.key), value = entry.value})
	end
	return out
end

local function refreshBoard(boardModel, storeName, store)
	local display = boardModel:FindFirstChild("DisplayBoard")
	if not display then return end
	local ui = display:FindFirstChild("UI")
	if not ui then return end
	local list = ui:FindFirstChild("List")
	if not list then return end

	local top = fetchTop(store)
	for i = 1, 10 do
		local row = list:FindFirstChild("Row_" .. i)
		if row then
			local pname = row:FindFirstChild("PlayerName")
			local val = row:FindFirstChild("Value")
			local entry = top[i]
			if entry then
				if pname then pname.Text = safeGetName(entry.userId) end
				if val then val.Text = formatNumber(entry.value) end
			else
				if pname then pname.Text = "---" end
				if val then val.Text = "0" end
			end
		end
	end
end

local boards = {
	{name = "Leaderboard_MostRolls", store = rollsStore},
	{name = "Leaderboard_MostWins",  store = winsStore},
	{name = "Leaderboard_MostRobux", store = robuxStore},
}

local function refreshAll()
	for _, b in ipairs(boards) do
		local model = hub:FindFirstChild(b.name)
		if model then
			pcall(refreshBoard, model, b.name, b.store)
		end
	end
end

-- Initial refresh after a short delay so data has time to appear
task.spawn(function()
	task.wait(3)
	refreshAll()
	while true do
		task.wait(30)
		refreshAll()
	end
end)
