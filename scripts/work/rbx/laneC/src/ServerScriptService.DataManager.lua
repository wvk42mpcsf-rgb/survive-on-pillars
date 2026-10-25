local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local dataStore = DataStoreService:GetDataStore("SurviveOnPillars_PlayerData_v1")
-- SAVE-WIPE FIX (Tab, Oct 10 2026, SOP Test): load/save go through ServerScriptService.DataSaveCore (UpdateAsync, retries,
-- session lock). A failed load NEVER falls back to saveable defaults: saving is blocked for that session and the player is
-- asked to rejoin. Same store name, same key, same fields (plus a "_lock" field). Diagnosis: see DataSaveCore's header.
-- ROLLBACK: restore this script from surviveonpillars-TEST-presavefix.rbxl (DataSaveCore can stay; nothing else uses it).
local RunService = game:GetService("RunService")
local DataSaveCore = require(ServerScriptService:WaitForChild("DataSaveCore", 10))
local core = DataSaveCore.new(dataStore)
local LOAD_FAIL_KICK = "We couldn't load your save right now (Roblox data servers are busy). Your progress is safe - please rejoin!"

local function safeSetWithRetry(key, value, attempts)
	attempts = attempts or 3
	for _ = 1, attempts do
		local ok, err = pcall(function()
			dataStore:SetAsync(key, value)
		end)
		if ok then return true end
		task.wait(0.5)
	end
	return false
end

local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local KitManager = require(ServerScriptService:WaitForChild("KitManager", 10))

local POTION_IDS = {"CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion"}
local QUEST_IDS = {"elim", "roll", "win"}

local function getKey(player)
	return "Player_" .. player.UserId
end

local applySavedSettings, collectSettings

-- ===== v47 (Tab, Oct 10 2026): saved Settings =====
-- The Settings panel's values (volume, camera shake, UI scale, reduced motion, ...) used to reset every join. The client sends
-- changes through RS.SettingsUpdate; only these keys, with these types/ranges, are kept (as server attributes) and saved in ONE
-- new field, data.settings.
local SAVED_SETTINGS = {
	GameVolume = { "number", 0, 1 }, MusicVolume = { "number", 0, 1 }, UIScaleSetting = { "number", 0.5, 1.5 },
	CameraShake = { "boolean" }, ReducedMotion = { "boolean" }, LowDetailMode = { "boolean" },
	DisableVisualEffects = { "boolean" }, DisableGlobalMessages = { "boolean" },
	TradeRequest = { "string", All = true, Friends = true, None = true },
}
local function validSetting(name, v)
	local spec = SAVED_SETTINGS[name]
	if not spec or type(v) ~= spec[1] then return false end
	if spec[1] == "number" then return v == v and v >= spec[2] and v <= spec[3] end
	if spec[1] == "string" then return spec[v] == true end
	return true
end
-- kept server-side per player (NOT re-written as attributes after load, so a late echo can never overwrite a newer client value)
local savedSettings = setmetatable({}, { __mode = "k" })
applySavedSettings = function(player, t)
	local keep = {}
	if type(t) == "table" then
		for name, v in pairs(t) do
			if validSetting(name, v) then keep[name] = v player:SetAttribute(name, v) end
		end
	end
	savedSettings[player] = keep
end
collectSettings = function(player)
	local t = {}
	for name, v in pairs(savedSettings[player] or {}) do
		if validSetting(name, v) then t[name] = v end
	end
	return t
end
task.spawn(function()
	local RSx = game:GetService("ReplicatedStorage")
	local ev = RSx:WaitForChild("SettingsUpdate", 30)
	if not ev then return end
	local AC = nil
	pcall(function() AC = require(game:GetService("ServerScriptService"):WaitForChild("AntiCheat", 5)) end)
	ev.OnServerEvent:Connect(function(player, name, value)
		if type(name) ~= "string" or not SAVED_SETTINGS[name] then return end
		if not player:GetAttribute("DataLoaded") then return end
		if AC and not AC:rateLimit(player, "SettingsSave", 30, 10) then return end
		if validSetting(name, value) then
			savedSettings[player] = savedSettings[player] or {}
			savedSettings[player][name] = value
		end
	end)
end)

local function defaultData()
	return {
		coins = 100,
		wins = 0,
		losses = 0,
		eliminations = 0,
		deaths = 0,
		roundsPlayed = 0,
		gameTime = 0,
		rolls = 10,
		totalRolls = 0,
		epicPityCounter = 0,
		mythicPityCounter = 0,
		legendaryPityCounter = 0, -- v39: new key (Legendary pity); older saves don't have it and load as 0
		dailyRollClaimedDate = "",
		dailyRewardStreak = 0,
		dailyRewardLastClaimDate = "",
		settings = {}, -- v47: NEW key, the player's saved Settings (empty = the game's defaults); older saves load as {}
		inviteRollsLastClaim = 0, -- v48: NEW key, os.time() of the last 10-roll Free Rolls claim (0 = never); older saves load as 0
		inviteSteps = {}, -- v48: NEW key, Free Rolls steps done once per account {invite, like, favorite}; older saves load as {}
		robuxSpent = 0,
		redeemedCodes = "",
		battlePassXP = 0,
		battlePassPremium = false,
		passes = { VIPPass = false, DoubleCoins = false, SuperLuck = false },
		currentKit = "Default",
		ownedKits = {"Default"},
		potions = {
			CashPotion = 0,
			XPPotion = 0,
			LuckPotion = 0,
			MythicLuckPotion = 0,
			CelestialPotion = 0,
		},
		quests = {
			day = 0,
			progress = {elim = 0, roll = 0, win = 0},
			claimed = {elim = false, roll = false, win = false},
		},
		bpClaims = {},
	}
end

local function notifyLoaded(player)
	task.delay(0.5, function()
		local ev = ServerScriptService:FindFirstChild("DataLoadedEvent")
		if ev then ev:Fire(player) end
	end)
end

local function applyData(player, data)
	-- Leaderstats
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end

	local coins = leaderstats:FindFirstChild("Coins")
	if not coins then
		coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Parent = leaderstats
	end
	coins.Value = data.coins or 100
	player:SetAttribute("Losses", data.losses or 0)
	player:SetAttribute("Eliminations", data.eliminations or 0)
	player:SetAttribute("Deaths", data.deaths or 0)
	player:SetAttribute("GameTime", data.gameTime or 0)
	player:SetAttribute("RoundsPlayed", data.roundsPlayed or 0)

	local wins = leaderstats:FindFirstChild("Wins")
	if not wins then
		wins = Instance.new("IntValue")
		wins.Name = "Wins"
		wins.Parent = leaderstats
	end
	wins.Value = data.wins or 0

	player:SetAttribute("Rolls", data.rolls or 10)
	player:SetAttribute("TotalRolls", data.totalRolls or 0)
	player:SetAttribute("EpicPityCounter", data.epicPityCounter or 0)
	player:SetAttribute("MythicPityCounter", data.mythicPityCounter or 0)
	player:SetAttribute("LegendaryPityCounter", data.legendaryPityCounter or 0)
	player:SetAttribute("DailyRollClaimedDate", data.dailyRollClaimedDate or "")
	player:SetAttribute("DailyRewardStreak", data.dailyRewardStreak or 0)
	player:SetAttribute("DailyRewardLastClaimDate", data.dailyRewardLastClaimDate or "")
	applySavedSettings(player, data.settings)
	-- v48: Free Rolls (InviteRewards): the 24 h clock and the once-per-account steps
	player:SetAttribute("InviteRollsLastClaim", tonumber(data.inviteRollsLastClaim) or 0)
	do
		local st = type(data.inviteSteps) == "table" and data.inviteSteps or {}
		player:SetAttribute("InviteStep_Invite", st.invite == true)
		player:SetAttribute("InviteStep_Like", st.like == true)
		player:SetAttribute("InviteStep_Favorite", st.favorite == true)
	end
	player:SetAttribute("RobuxSpent", data.robuxSpent or 0)
	player:SetAttribute("RedeemedCodes", data.redeemedCodes or "")
	player:SetAttribute("BattlePassXP", data.battlePassXP or 0)
	player:SetAttribute("BattlePassPremium", data.battlePassPremium == true)
	for passName, passValue in pairs(data.passes or {}) do
		player:SetAttribute("Pass_" .. passName, passValue == true)
	end
	pcall(function()
		KitManager:setKit(player, data.currentKit or "Default")
	end)

	for _, potionId in ipairs(POTION_IDS) do
		local count = (data.potions and data.potions[potionId]) or 0
		player:SetAttribute("Potion_" .. potionId, count)
	end

	for _, questId in ipairs(QUEST_IDS) do
		local progress = (data.quests and data.quests.progress and data.quests.progress[questId]) or 0
		local claimed = (data.quests and data.quests.claimed and data.quests.claimed[questId]) == true
		player:SetAttribute("Quest_" .. questId, progress)
		player:SetAttribute("QuestClaimed_" .. questId, claimed)
	end
	player:SetAttribute("QuestDay", (data.quests and data.quests.day) or 0)

	-- Clear then apply Battle Pass claim attributes.
	local bpAttrsToClear = {}
	for attrName in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 3) == "BP_" then
			table.insert(bpAttrsToClear, attrName)
		end
	end
	for _, attrName in ipairs(bpAttrsToClear) do
		player:SetAttribute(attrName, nil)
	end
	for attrName, value in pairs(data.bpClaims or {}) do
		player:SetAttribute(attrName, value)
	end

	-- Apply kit use counts
	for attrName, value in pairs(data.kitUseCounts or {}) do
		player:SetAttribute(attrName, value)
	end

	-- Apply collection milestone claims (IndexMilestone_<n>)
	for attrName, value in pairs(data.indexMilestones or {}) do
		player:SetAttribute(attrName, value)
	end

	InventoryManager:setKits(player, data.ownedKits or {"Default"})
	player:SetAttribute("DataLoaded", true)
	notifyLoaded(player)
end

-- Re-check real gamepass ownership on join, so a pass is never lost if a save failed.
-- Only grants (never revokes): if Roblox says they own it, the attribute is set true.
local function verifyGamePasses(player)
	local products = ReplicatedStorage:FindFirstChild("ShopProducts")
	if not products then return end
	-- ShopProducts is a ModuleScript; require it safely
	local okMod, mod = pcall(function()
		return require(products)
	end)
	if not okMod or not mod or not mod.GamePasses then return end
	for _, def in pairs(mod.GamePasses) do
		local gid = def.gamepassId
		if gid and gid > 0 then
			local attr = "Pass_" .. def.pass
			if player:GetAttribute(attr) ~= true then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gid)
				end)
				if ok and owns then
					player:SetAttribute(attr, true)
				end
			end
		end
	end
end

local function gatherData(player)
	local ownedKits = {}
	for kitName in pairs(InventoryManager:getKits(player)) do
		table.insert(ownedKits, kitName)
	end
	table.sort(ownedKits)

	local kitUseCounts = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 12) == "KitUseCount_" then
			kitUseCounts[attrName] = value
		end
	end

	local potions = {}
	for _, potionId in ipairs(POTION_IDS) do
		potions[potionId] = player:GetAttribute("Potion_" .. potionId) or 0
	end

	local questProgress = {}
	local questClaimed = {}
	for _, questId in ipairs(QUEST_IDS) do
		questProgress[questId] = player:GetAttribute("Quest_" .. questId) or 0
		questClaimed[questId] = player:GetAttribute("QuestClaimed_" .. questId) == true
	end

	local bpClaims = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 3) == "BP_" then
			bpClaims[attrName] = value
		end
	end

	local indexMilestones = {}
	for attrName, value in pairs(player:GetAttributes()) do
		if string.sub(attrName, 1, 15) == "IndexMilestone_" then
			indexMilestones[attrName] = value
		end
	end

	local coins = 100
	local wins = 0
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		local coinObj = leaderstats:FindFirstChild("Coins")
		if coinObj then coins = coinObj.Value end
		local winsObj = leaderstats:FindFirstChild("Wins")
		if winsObj then wins = winsObj.Value end
	end

	return {
		coins = coins,
		wins = wins,
		losses = player:GetAttribute("Losses") or 0,
		eliminations = player:GetAttribute("Eliminations") or 0,
		deaths = player:GetAttribute("Deaths") or 0,
		roundsPlayed = player:GetAttribute("RoundsPlayed") or 0,
		gameTime = player:GetAttribute("GameTime") or 0,
		kitUseCounts = kitUseCounts,
		rolls = player:GetAttribute("Rolls") or 10,
		totalRolls = player:GetAttribute("TotalRolls") or 0,
		epicPityCounter = player:GetAttribute("EpicPityCounter") or 0,
		mythicPityCounter = player:GetAttribute("MythicPityCounter") or 0,
		legendaryPityCounter = player:GetAttribute("LegendaryPityCounter") or 0,
		dailyRollClaimedDate = player:GetAttribute("DailyRollClaimedDate") or "",
		dailyRewardStreak = player:GetAttribute("DailyRewardStreak") or 0,
		dailyRewardLastClaimDate = player:GetAttribute("DailyRewardLastClaimDate") or "",
		settings = collectSettings(player),
		inviteRollsLastClaim = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0,
		inviteSteps = {
			invite = player:GetAttribute("InviteStep_Invite") == true,
			like = player:GetAttribute("InviteStep_Like") == true,
			favorite = player:GetAttribute("InviteStep_Favorite") == true,
		},
		robuxSpent = player:GetAttribute("RobuxSpent") or 0,
		battlePassXP = player:GetAttribute("BattlePassXP") or 0,
		battlePassPremium = player:GetAttribute("BattlePassPremium") == true,
		passes = (function()
			-- every pass in ShopProducts.SavedPasses (Tab, Oct 2026: new shop passes + legacy FastRoll)
			local t = {}
			local names = { "VIPPass", "DoubleCoins", "SuperLuck", "FastRoll", "AutoRoll", "FastRollPass", "Luck2x", "Global2xLuck" }
			pcall(function()
				local m = require(ReplicatedStorage:WaitForChild("ShopProducts", 2))
				if m and m.SavedPasses then names = m.SavedPasses end
			end)
			for _, n in ipairs(names) do t[n] = player:GetAttribute("Pass_" .. n) == true end
			return t
		end)(),
		redeemedCodes = player:GetAttribute("RedeemedCodes") or "",
		currentKit = player:GetAttribute("CurrentKit") or "Default",
		ownedKits = ownedKits,
		potions = potions,
		quests = {
			day = player:GetAttribute("QuestDay") or 0,
			progress = questProgress,
			claimed = questClaimed,
		},
		bpClaims = bpClaims,
		indexMilestones = indexMilestones,
	}
end

-- v73 (Tab night shift, Oct 11 2026): ONE write at a time per player. Before, the 60 s autosave, a DataSaveNow save and
-- the leave save could be in flight together; whichever UpdateAsync landed LAST won, so an older autosave snapshot could
-- land after the leave save (losing the last seconds, e.g. a purchase right before leaving) and re-stamp the session lock
-- (the next server then waited 20 s to load them). Now: the snapshot is gathered FIRST (synchronously, before any yield,
-- so the leave save still reads the player before other PlayerRemoving handlers clear their state), then the write waits
-- for any write already in flight, and an older snapshot is never written after a newer one has landed.
local saveBusy, saveSeq, savedSeq = {}, {}, {} -- [userId]
local function save(player, release)
	if not player:GetAttribute("DataLoaded") then return false end
	if player:GetAttribute("SaveBlocked") then return false end -- the load failed (or another server owns the save): never write
	if player:GetAttribute("SaveReleased") and not release then return false end -- the final save already ran
	local ok, result = pcall(function()
		return gatherData(player)
	end)
	if not ok then return false end
	local uid = player.UserId
	local seq = (saveSeq[uid] or 0) + 1
	saveSeq[uid] = seq
	local t0 = os.clock()
	while saveBusy[uid] and os.clock() - t0 < 25 do task.wait(0.1) end
	if not release and player:GetAttribute("SaveReleased") then return false end -- the final save got there first
	if (savedSeq[uid] or 0) > seq then return true end -- a newer snapshot already landed; this one is stale
	saveBusy[uid] = true
	local okS, saved, why = pcall(function() return core:save(getKey(player), result, release) end)
	saveBusy[uid] = nil
	if not okS then saved, why = false, saved end
	if saved then savedSeq[uid] = math.max(savedSeq[uid] or 0, seq) end
	if release then saveSeq[uid] = nil savedSeq[uid] = nil end -- session over (a rejoin starts a fresh sequence)
	if not saved then
		warn("[DataManager] save failed for " .. player.Name .. ": " .. tostring(why))
		if why == "locked by another server" then player:SetAttribute("SaveBlocked", true) end
	end
	return saved == true
end

local releasing = {} -- userId -> true while this server's final save for them is in flight
local function load(player)
	local key = getKey(player)
	-- rejoined this same server before their leave-save finished: let it land first, or we'd load the older copy
	local t0 = os.clock()
	while releasing[player.UserId] and os.clock() - t0 < 15 do task.wait(0.25) end
	local status, data, detail = core:load(key, function() return player.Parent == Players end)
	if status == "failed" then
		if detail == "left" then return end
		-- NEVER apply defaults as saveable data here: that is exactly what wiped saves before
		warn("[DataManager] load FAILED for " .. player.Name .. " (" .. tostring(detail) .. "): saving is blocked for this session")
		player:SetAttribute("SaveBlocked", true)
		if RunService:IsStudio() then
			applyData(player, defaultData()) -- Studio play-test only (e.g. API access off); never saved
		else
			pcall(function() player:Kick(LOAD_FAIL_KICK) end)
		end
		return
	end
	if player.Parent ~= Players then
		-- left while loading: hand the session lock straight back
		if status == "ok" and type(data) == "table" then task.spawn(function() pcall(function() core:save(key, data, true) end) end) end
		return
	end
	applyData(player, (status == "ok" and type(data) == "table") and data or defaultData())
	task.spawn(function() pcall(verifyGamePasses, player) end)
	print("[DataManager] Loaded data for " .. player.Name .. " (" .. status .. (detail and (", " .. detail) or "") .. ")")
end

local function reset(player)
	applyData(player, defaultData())
	pcall(function()
		dataStore:RemoveAsync(getKey(player))
	end)
	print("[DataManager] Reset data for " .. player.Name)
end

-- v41 (Tab, Oct 10 2026, Nguyen: "Lock /reset data to my account only"): only the owner (KryptonationYT) can use /resetdata.
local RESETDATA_OWNER_ID = 681077373

local function hookChat(player)
	pcall(function()
		if player.Chatted then
			player.Chatted:Connect(function(message)
				if string.lower(message) == "/resetdata" then
					if player.UserId ~= RESETDATA_OWNER_ID then
						warn("[DataManager] /resetdata refused for " .. player.Name .. " (" .. tostring(player.UserId) .. ")")
						return
					end
					reset(player)
					return
				end
				-- v70 (Tab, Oct 11 2026, Nguyen: "gimme just me like 100 celestial potions"): owner-only potion grant.
				-- Usage: /givepotion Celestial 100  (name = Cash, XP, Luck, Legendary, Mythic, Celestial; amount 1-1000, default 1)
				local lower = string.lower(message)
				if string.sub(lower, 1, 11) == "/givepotion" then
					if player.UserId ~= RESETDATA_OWNER_ID then
						warn("[DataManager] /givepotion refused for " .. player.Name .. " (" .. tostring(player.UserId) .. ")")
						return
					end
					if not player:GetAttribute("DataLoaded") then return end
					local name, amt = string.match(lower, "^/givepotion%s+(%a+)%s*(%d*)")
					if not name then return end
					local amount = math.clamp(tonumber(amt) or 1, 1, 1000)
					local alias = {cash = "CashPotion", xp = "XPPotion", luck = "LuckPotion", legendary = "LegendaryLuckPotion", legendaryluck = "LegendaryLuckPotion", mythic = "MythicLuckPotion", mythicluck = "MythicLuckPotion", celestial = "CelestialPotion"}
					local id = alias[name] or alias[string.gsub(name, "potion$", "")]
					if not id then
						for _, pid in ipairs(POTION_IDS) do
							if string.lower(pid) == name then id = pid end
						end
					end
					if not id then return end
					local pm = ServerScriptService:FindFirstChild("PotionManager")
					local fn = pm and pm:FindFirstChild("AddPotion")
					if fn then
						pcall(function() fn:Invoke(player, id, amount) end)
					else
						player:SetAttribute("Potion_" .. id, (player:GetAttribute("Potion_" .. id) or 0) + amount)
					end
					local sn = ServerScriptService:FindFirstChild("DataSaveNow")
					if sn then sn:Fire(player) end
					print("[DataManager] /givepotion " .. id .. " x" .. amount .. " for " .. player.Name)
				end
			end)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(function()
		pcall(load, player)
	end)
	hookChat(player)
end

Players.PlayerAdded:Connect(function(player)
	task.spawn(function()
		pcall(load, player)
	end)
	hookChat(player)
end)

Players.PlayerRemoving:Connect(function(player)
	task.spawn(function()
		player:SetAttribute("SaveReleased", true) -- first, so a concurrent autosave can't re-take the lock
		releasing[player.UserId] = true
		pcall(save, player, true) -- final save releases the session lock
		releasing[player.UserId] = nil
	end)
end)

-- Save one player right now (Tab, Oct 2026): fired by the receipt handler and the codes server after a grant.
local saveNowEv = ServerScriptService:FindFirstChild("DataSaveNow")
if not saveNowEv then
	saveNowEv = Instance.new("BindableEvent")
	saveNowEv.Name = "DataSaveNow"
	saveNowEv.Parent = ServerScriptService
end
local lastSaveNow = {}
saveNowEv.Event:Connect(function(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return end
	local t = os.clock()
	if lastSaveNow[player] and t - lastSaveNow[player] < 6 then
		-- coalesce bursts (DataStore write budget); a deferred save picks up everything granted meanwhile
		if lastSaveNow[player] > t then return end
		lastSaveNow[player] = lastSaveNow[player] + 6
		task.delay(lastSaveNow[player] - t, function() if player.Parent then pcall(save, player) end end)
		return
	end
	lastSaveNow[player] = t
	task.spawn(function() pcall(save, player) end)
end)
Players.PlayerRemoving:Connect(function(p) lastSaveNow[p] = nil end)
-- v73: synchronous save for the purchase receipt handler (returns true once the write landed, false otherwise)
local saveSyncFn = ServerScriptService:FindFirstChild("DataSaveSync")
if not saveSyncFn then
	saveSyncFn = Instance.new("BindableFunction")
	saveSyncFn.Name = "DataSaveSync"
	saveSyncFn.Parent = ServerScriptService
end
saveSyncFn.OnInvoke = function(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	local ok, r = pcall(save, player)
	return ok and r == true
end

-- Autosave every 60 seconds for all loaded players.
task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			if player:GetAttribute("DataLoaded") then
				pcall(save, player)
			end
		end
	end
end)
-- Save all loaded players on server shutdown: in parallel, releasing their locks, and wait for them (Roblox allows 30 s).
game:BindToClose(function()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("DataLoaded") and not player:GetAttribute("SaveReleased") then
			pending += 1
			task.spawn(function()
				player:SetAttribute("SaveReleased", true)
				pcall(save, player, true)
				pending -= 1
			end)
		end
	end
	local t0 = os.clock()
	-- v58: also wait for the leave-saves PlayerRemoving already started (they mark SaveReleased, so they weren't counted above)
	while (pending > 0 or next(releasing) ~= nil) and os.clock() - t0 < 25 do task.wait(0.1) end
end)
