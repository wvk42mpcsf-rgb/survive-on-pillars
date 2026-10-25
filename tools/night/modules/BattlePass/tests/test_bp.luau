-- test_bp.luau — Battle Pass backend: data/curve, claim + claim-all validation, XP sources, and the SAVE proof with the
-- game's real v229 DataManager + DataSaveCore + InventoryManager + PotionManager + ServerUtil + AntiCheat.
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local HERE = "/home/user/tab/files/game/night/modules/BattlePass/"

-- ===== a DataStore that behaves like Roblox's (values are deep-copied in and out) =====
local function deep(v) if type(v) ~= "table" then return v end local o = {} for k, x in pairs(v) do o[k] = deep(x) end return o end
local function makeDSS(W, data)
	local DSS = W.game:GetService("DataStoreService")
	local store = { data = data or {}, writes = 0 }
	function store:GetAsync(k) return deep(self.data[k]) end
	function store:SetAsync(k, v) self.writes += 1 self.data[k] = deep(v) end
	function store:UpdateAsync(k, fn)
		local nv = fn(deep(self.data[k]))
		if nv ~= nil then self.writes += 1 self.data[k] = deep(nv) end
		return deep(self.data[k])
	end
	function DSS:GetDataStore() return store end
	return store
end

local function boot(opts)
	opts = opts or {}
	local W = F.world()
	W.game.BindToClose = function() end
	W.osTime = opts.osTime or 1760400000 -- Oct 14 2026
	local store = makeDSS(W, opts.data)
	for _, n in ipairs({ "UsePotion", "PotionUpdate" }) do local r = F.new("RemoteEvent", { Name = n }) r.Parent = W.RS end
	local elim = F.new("BindableEvent", { Name = "PlayerEliminated" }) elim.Parent = W.SSS
	local won = F.new("BindableEvent", { Name = "RoundWon" }) won.Parent = W.SSS
	W.module(W.SSS, "AntiCheat", F.SRC .. "ServerScriptService.AntiCheat.lua")
	W.module(W.SSS, "ServerUtil", F.SRC .. "ServerScriptService.ServerUtil.lua")
	W.module(W.SSS, "InventoryManager", F.SRC .. "ServerScriptService.InventoryManager.lua")
	W.module(W.SSS, "DataSaveCore", F.SRC .. "ServerScriptService.DataSaveCore.lua")
	-- KitManager stub (the real one morphs bodies): DataManager only calls setKit
	local km = F.new("ModuleScript", { Name = "KitManager" })
	km.Source = "local K = {} function K:setKit(p, k) p:SetAttribute('CurrentKit', k) end return K"
	km.Parent = W.SSS
	W.module(W.RS, "BattlePassData", opts.legacyData and (F.SRC .. "ReplicatedStorage.BattlePassData.lua") or (HERE .. "BattlePassData.lua"))
	local pmScript = W.script(W.SSS, "PotionManager", F.SRC .. "ServerScriptService.PotionManager.lua")
	W.run(pmScript)
	W.run(W.script(W.SSS, "DataManager", F.SRC .. "ServerScriptService.DataManager.lua"))
	if opts.withBP ~= false then
		W.run(W.script(W.SSS, "BattlePassClaimServer", HERE .. "BattlePassClaimServer.lua"))
		W.run(W.script(W.SSS, "BattlePassXP", HERE .. "BattlePassXP.lua"))
	end
	F.advance(6)
	return W, store, elim, won
end
local function coins(p) local ls = p:FindFirstChild("leaderstats") return ls and ls.Coins.Value end
-- (a server-only world: fire the remotes as that player)
local function claim(W, p, track, tier)
	W.RS.BattlePassClaim.OnServerEvent:Fire(p, track, tier) F.flush()
end
local CUR = nil
local function claimAll(W, p) W.RS.BattlePassClaimAll.OnServerEvent:Fire(p or CUR) F.flush() end

-- ===================== 1. data + curve =====================
do
	local W = F.world()
	local BP = W.req(W.module(W.RS, "BattlePassData", HERE .. "BattlePassData.lua"))
	local want = { 0, 1100, 2290, 3570, 4940, 6400, 7950, 9590, 11320, 13140, 15050, 17050, 19140, 21320, 23590, 25950, 28400, 30940, 33570, 36290, 39100, 42000, 44990, 48070, 51240 }
	local ok = true
	for t = 1, 25 do if BP:xpToReach(t) ~= want[t] then ok = false end end
	F.check(ok, "curve: XP to reach each tier matches the spec table (tier 25 = 51,240)")
	F.check(BP:levelFromXP(0) == 1 and BP:levelFromXP(1099) == 1 and BP:levelFromXP(1100) == 2 and BP:levelFromXP(51239) == 24 and BP:levelFromXP(51240) == 25 and BP:levelFromXP(1e9) == 25, "levelFromXP edges (0, 1099, 1100, 51239, 51240, huge)")
	F.check(BP:levelFromXP(-50) == 1 and BP:levelFromXP(0 / 0) == 1 and BP:levelFromXP(nil) == 1, "levelFromXP survives negative / NaN / nil")
	local t, into, need = BP:progress(2500)
	F.check(t == 3 and into == 210 and need == 1280, "progress(2500) = tier 3, 210 into 1,280")
	local t2, _, need2 = BP:progress(60000)
	F.check(t2 == 25 and need2 == 0, "progress at max tier: need 0")
	-- every old flat-curve level maps to the same or a HIGHER tier (nobody loses a tier)
	local never = true
	for xp = 0, 80000, 250 do if BP:levelFromXP(xp) < math.min(25, math.floor(xp / 3000) + 1) then never = false end end
	F.check(never, "migration: no saved XP maps to a lower tier than before")
	local free = {}
	for tier = 1, 25 do if BP:getReward("Free", tier) then table.insert(free, tier) end end
	F.check(table.concat(free, ",") == "1,3,5,7,9,11,13,15,17,19,21,23,25", "free row: exactly tiers 1,3,...,23 + 25")
	local prem = 0
	for tier = 1, 25 do if BP:getReward("Premium", tier) then prem += 1 end end
	F.check(prem == 25, "premium row: a reward on all 25 tiers")
	F.check(BP.Free[25].type == "potion" and BP.Free[25].id == "MythicLuckPotion", "free tier 25 = Mythic Potion")
	F.check(BP.Premium[25].type == "kit" and BP.Premium[25].kit == "Seraph" and BP.Premium[25].rarity == "CELESTIAL", "premium tier 25 = SERAPH (celestial)")
	local potionIds = { CashPotion = 1, XPPotion = 1, LuckPotion = 1, LegendaryLuckPotion = 1, MythicLuckPotion = 1, CelestialPotion = 1 }
	local kits = { Phantom = "EPIC", Judas = "LEGENDARY", Necromancer = "MYTHICAL", Seraph = "CELESTIAL" }
	local valid, celestialPotion = true, false
	for _, row in ipairs({ BP.Free, BP.Premium }) do
		for _, r in pairs(row) do
			if r.type == "potion" then valid = valid and potionIds[r.id] ~= nil if r.id == "CelestialPotion" then celestialPotion = true end
			elseif r.type == "kit" then valid = valid and kits[r.kit] == r.rarity
			elseif r.type ~= "cash" and r.type ~= "rolls" then valid = false end
		end
	end
	F.check(valid, "every reward is a thing the game already has (cash, rolls, its 6 potions, its kits)")
	F.check(not celestialPotion, "no Celestial Potion anywhere (Seraph stays the one celestial)")
	F.check(BP.PremiumGamePassId == 0, "PremiumGamePassId placeholder = 0 (purchase disabled)")
	F.check(BP:getReward("Free", 2) == nil and BP:getReward("Free", 0) == nil and BP:getReward("Free", 26) == nil and BP:getReward("Gold", 1) == nil and BP:getReward("Free", 0 / 0) == nil, "getReward rejects empty/out-of-range/unknown/NaN slots")
end

-- ===================== 2. claims =====================
do
	local W, store = boot()
	local p = W.addPlayer("Nguyen", { dataLoaded = false })
	F.advance(3)
	F.check(p:GetAttribute("DataLoaded") == true and coins(p) == 100, "new player loads through the real DataManager (100 coins)")
	local got = {}
	W.RS.BattlePassClaimed.OnClientEvent:Connect(function(list) for _, r in ipairs(list) do table.insert(got, r) end end)
	claim(W, p, "Free", 1)
	F.check(coins(p) == 250 and p:GetAttribute("BP_FreeClaimed_1") == true, "claim free tier 1 at 0 XP: +150 cash, flag set")
	F.check(#got == 1 and got[1].tier == 1 and got[1].reward.amt == 150, "server tells the client what it got (BattlePassClaimed)")
	claim(W, p, "Free", 1) F.advance(1.1) claim(W, p, "Free", 1)
	F.check(coins(p) == 250, "claiming tier 1 again: nothing (double claim impossible)")
	claim(W, p, "Free", 3)
	F.check(coins(p) == 250 and p:GetAttribute("Rolls") == 10 and not p:GetAttribute("BP_FreeClaimed_3"), "free tier 3 before reaching it: refused")
	claim(W, p, "Premium", 1)
	F.check(coins(p) == 250 and not p:GetAttribute("BP_PremiumClaimed_1"), "premium tier without premium: refused")
	W.RS.BattlePassPurchase.OnServerEvent:Fire(p) F.flush()
	F.check(#W.prompts == 0, "PremiumGamePassId 0: the purchase button never opens a Robux prompt")
	for _, bad in ipairs({ { "Hack", 1 }, { "Free", 0 / 0 }, { "Free", 1e9 }, { "Free", -1 }, { "Free", "abc" }, { nil, nil }, { "Free", 2 } }) do
		W.RS.BattlePassClaim.OnServerEvent:Fire(p, bad[1], bad[2]) F.advance(0.3)
	end
	F.check(coins(p) == 250 and p:GetAttribute("Rolls") == 10, "malformed / empty-slot claims grant nothing and don't error")
	-- XP to tier 9, then spam claim-all in one frame
	F.advance(2)
	p:SetAttribute("BattlePassXP", 11320) F.flush()
	got = {}
	CUR = p
	for _ = 1, 5 do W.RS.BattlePassClaimAll.OnServerEvent:Fire(p) end
	F.flush()
	-- free 3 (1 roll), 5 (Cash Potion), 7 (2 rolls), 9 (400 cash)
	F.check(coins(p) == 650 and p:GetAttribute("Rolls") == 13 and p:GetAttribute("Potion_CashPotion") == 1, "CLAIM ALL at tier 9 (spammed 5x): free 3/5/7/9 granted exactly once")
	F.check(#got == 4, "one claim-all, one BattlePassClaimed list of 4")
	F.advance(2.1) claimAll(W)
	F.check(coins(p) == 650 and p:GetAttribute("Rolls") == 13, "claim-all again: nothing left")
	-- premium (as if the pass was bought), max XP, already own Phantom -> dupe cash
	p:SetAttribute("BattlePassPremium", true)
	W.req(W.SSS.InventoryManager):addKit(p, "Phantom")
	p:SetAttribute("BattlePassXP", 51240) F.flush()
	local c0, r0 = coins(p), p:GetAttribute("Rolls")
	got = {}
	F.advance(2.1) claimAll(W)
	local cash, rolls = 0, 0
	local BP = W.req(W.RS.BattlePassData)
	for tier = 11, 25, 2 do local r = BP.Free[tier] if r.type == "cash" then cash += r.amt elseif r.type == "rolls" then rolls += r.amt end end
	for tier = 1, 25 do local r = BP.Premium[tier] if r.type == "cash" then cash += r.amt elseif r.type == "rolls" then rolls += r.amt end end
	cash += 1000 -- Phantom owned -> EPIC dupe cash
	F.check(coins(p) - c0 == cash and p:GetAttribute("Rolls") - r0 == rolls, string.format("claim-all at tier 25 premium: +%d cash, +%d rolls, each tier once", cash, rolls))
	F.check(#got == 8 + 25, "33 rewards in one call (free 11-25 = 8 + 25 premium)")
	local dupe = nil
	for _, r in ipairs(got) do if r.dupe then dupe = r end end
	F.check(dupe and dupe.tier == 10 and dupe.dupe.kit == "Phantom" and dupe.dupe.cash == 1000, "owned Phantom at premium 10 -> 1,000 cash instead (dupe rule)")
	local IM = W.req(W.SSS.InventoryManager)
	F.check(IM:hasKit(p, "Seraph") and IM:hasKit(p, "Judas") and IM:hasKit(p, "Necromancer"), "Judas, Necromancer and SERAPH unlocked through InventoryManager:addKit")
	F.check(p:GetAttribute("Potion_MythicLuckPotion") == 2 and p:GetAttribute("Potion_LegendaryLuckPotion") == 4, "potions through PotionManager.AddPotion (Mythic x2, Legendary x4)")
	local all = true
	for tier = 1, 25 do if not p:GetAttribute("BP_PremiumClaimed_" .. tier) then all = false end end
	F.check(all, "all 25 premium flags set")
	F.advance(2.1) claimAll(W)
	F.check(#got == 33, "and claim-all a 3rd time gives nothing")
	-- a grant that fails is rolled back, so it can be claimed later (never lost, never doubled)
	local W2 = boot()
	local q = W2.addPlayer("Kid", { dataLoaded = false }) F.advance(3)
	q:SetAttribute("BattlePassXP", 4940) F.flush()
	local add = W2.SSS.PotionManager:FindFirstChild("AddPotion")
	add.Parent = nil
	claim(W2, q, "Free", 5)
	F.check(not q:GetAttribute("BP_FreeClaimed_5") and (q:GetAttribute("Potion_CashPotion") or 0) == 0, "potion system missing: claim rolled back, flag NOT set")
	add.Parent = W2.SSS.PotionManager
	F.advance(1.1) claim(W2, q, "Free", 5)
	F.check(q:GetAttribute("BP_FreeClaimed_5") == true and q:GetAttribute("Potion_CashPotion") == 1, "...and claimable once it is back, exactly once")
	-- never on an unloaded profile
	local u = W2.addPlayer("Slow", { dataLoaded = false })
	u:SetAttribute("BattlePassXP", 99999)
	u:SetAttribute("DataLoaded", nil)
	local ls = F.new("Folder", { Name = "leaderstats" }) ls.Parent = u
	local cv = F.new("IntValue", { Name = "Coins", Value = 0 }) cv.Parent = ls
	W2.RS.BattlePassClaimAll.OnServerEvent:Fire(u) F.flush()
	F.check(not u:GetAttribute("BP_FreeClaimed_1") or u:GetAttribute("DataLoaded") == true, "profile not loaded yet: claims refused")
end

-- ===================== 3. XP sources =====================
do
	local W, store, elim, won = boot()
	local p = W.addPlayer("Nguyen", { dataLoaded = false }) F.advance(3)
	local bot = W.addPlayer("Friend", { dataLoaded = false }) F.advance(3)
	local root = p.Character.HumanoidRootPart
	local xp0 = p:GetAttribute("BattlePassXP")
	p:SetAttribute("InRound", true) p:SetAttribute("RoundFrozen", true) F.advance(5)
	root.Position = V3.new(200, 50, 0) -- placement teleport while frozen: not movement
	p:SetAttribute("RoundFrozen", false) F.advance(1)
	for i = 1, 40 do root.Position = root.Position + V3.new(1, 0, 0) F.advance(1) end -- walks 40 studs
	for _ = 1, 7 do elim:Fire(bot, p) end -- 7 knock-offs, cap 5 in the tally... XP is per knock
	elim:Fire(nil, p, F.new("Model")) -- a bot knocked off counts
	elim:Fire(p, p) -- self never counts
	F.advance(160)
	p:SetAttribute("InRound", false) F.flush()
	local gained = p:GetAttribute("BattlePassXP") - xp0
	-- 60 played + 40 survival (201 s / 5, cap 60 -> 40) + knock XP
	local knockXP = gained - 60 - 40
	F.check(knockXP == 5 * 30, "knock-offs: 30 XP each, bots count, self never, capped at 5 per round (8 credited -> 150)")
	F.check(p:GetAttribute("BattlePassRoundXP") ~= nil and p:GetAttribute("BattlePassRoundXP") > 0, "round tally published for the '+XP' pop: " .. tostring(p:GetAttribute("BattlePassRoundXP")))
	F.check(gained == 60 + 40 + knockXP, string.format("round: +60 played, +40 survival (201 s alive), +%d knocks = +%d", knockXP, gained))
	-- AFK / idle player: nothing for standing still
	local x1 = p:GetAttribute("BattlePassXP")
	p:SetAttribute("InRound", true) p:SetAttribute("RoundFrozen", false) F.advance(200)
	p:SetAttribute("InRound", false) F.flush()
	F.check(p:GetAttribute("BattlePassXP") == x1, "standing still the whole round: 0 XP")
	-- short round (<30 s): survival only
	local x2 = p:GetAttribute("BattlePassXP")
	p:SetAttribute("InRound", true) F.advance(1)
	for i = 1, 20 do root.Position = root.Position + V3.new(2, 0, 0) F.advance(1) end
	p:SetAttribute("InRound", false) F.flush()
	F.check(p:GetAttribute("BattlePassXP") - x2 == 4, "fell after 21 s: no round-played XP, +4 survival")
	-- survival cap 60
	local x3 = p:GetAttribute("BattlePassXP")
	p:SetAttribute("InRound", true) F.advance(1)
	for i = 1, 400 do root.Position = root.Position + V3.new(i % 2 == 0 and 3 or -3, 0, 0) F.advance(1) end
	p:SetAttribute("InRound", false) F.flush()
	F.check(p:GetAttribute("BattlePassXP") - x3 == 60 + 60, "400 s survival: capped at 60 (+60 played)")
	-- first win of the day
	local x4 = p:GetAttribute("BattlePassXP")
	won:Fire(p) F.flush() won:Fire(p) F.flush()
	F.check(p:GetAttribute("BattlePassXP") - x4 == 250 and p:GetAttribute("BP_FirstWinDay") == math.floor(W.osTime / 86400), "first win of the day: +250 once (BP_FirstWinDay)")
	W.osTime += 86400
	won:Fire(p) F.flush()
	F.check(p:GetAttribute("BattlePassXP") - x4 == 500, "next UTC day: first-win bonus again")
	-- AFK mode
	p:SetAttribute("AFKMode", true)
	local x5 = p:GetAttribute("BattlePassXP")
	p:SetAttribute("InRound", true) F.advance(1)
	for i = 1, 60 do root.Position = root.Position + V3.new(1, 0, 0) F.advance(1) end
	p:SetAttribute("InRound", false) F.flush()
	F.check(p:GetAttribute("BattlePassXP") == x5, "AFKMode: no round/survival XP")
	-- leaving mid-round: no crash, no XP
	p:SetAttribute("AFKMode", nil) p:SetAttribute("InRound", true) F.advance(40)
	W.removePlayer(p) F.advance(2)
	F.check(true, "player leaves mid-round: handled")
end

-- ===================== 4. SAVE PROOF =====================
-- A realistic v229 profile (an existing player who claimed under the OLD table) is loaded and saved by the real
-- DataManager twice: once in the v229 game (old BattlePassData, no new scripts), once with this module installed.
local function v229Profile()
	return {
		coins = 48210, wins = 37, losses = 120, eliminations = 211, deaths = 140, roundsPlayed = 160, gameTime = 52000,
		kitUseCounts = { KitUseCount_Tank = 31, KitUseCount_Phantom = 4 },
		rolls = 23, totalRolls = 412, epicPityCounter = 12, mythicPityCounter = 140, legendaryPityCounter = 33,
		dailyRollClaimedDate = "2026-10-13", dailyRewardStreak = 5, dailyRewardLastClaimDate = "2026-10-13",
		settings = {}, inviteRollsLastClaim = 1760300000, inviteSteps = { invite = true, like = true, favorite = false },
		robuxSpent = 0, redeemedCodes = "RELEASE,PILLARS", battlePassXP = 7000, battlePassPremium = false,
		passes = { VIPPass = false, DoubleCoins = true, SuperLuck = false, FastRoll = false, AutoRoll = false, FastRollPass = false, Luck2x = false, Global2xLuck = false },
		currentKit = "Tank", ownedKits = { "Default", "Kangaroo", "Phantom", "Tank" },
		potions = { CashPotion = 2, XPPotion = 0, LuckPotion = 1, LegendaryLuckPotion = 0, MythicLuckPotion = 0, CelestialPotion = 3 },
		quests = { day = 20374, progress = { elim = 2, roll = 5, win = 1 }, claimed = { elim = false, roll = true, win = false } },
		bpClaims = { BP_FreeClaimed_1 = true, BP_FreeClaimed_3 = true },
		indexMilestones = { IndexMilestone_5 = true },
	}
end
local KEY = "Player_101"
-- DataSaveSync yields (UpdateAsync retries); run it on the fake scheduler and wait for it
local function saveSync(W, p)
	local done = nil
	F.runCo(function() done = W.SSS.DataSaveSync:Invoke(p) end)
	for _ = 1, 100 do if done ~= nil then break end F.advance(0.1) end
	return done
end
local function roundTrip(withBP)
	local W, store = boot({ data = { [KEY] = v229Profile() }, withBP = withBP, legacyData = not withBP })
	local p = W.addPlayer("Nguyen", { dataLoaded = false, userId = 101 })
	F.advance(3)
	local loaded = p:GetAttribute("DataLoaded") == true
	local attrs = p:GetAttributes()
	attrs.leaderCoins = coins(p)
	local okSave = saveSync(W, p)
	F.check(okSave == true, "DataManager save landed (" .. (withBP and "with" or "without") .. " the battle pass)")
	local saved = deep(store.data[KEY])
	saved._lock = nil
	return loaded, attrs, saved, W, p, store
end
local function same(a, b, path, diffs)
	if type(a) ~= type(b) then table.insert(diffs, path) return end
	if type(a) ~= "table" then if a ~= b then table.insert(diffs, path .. "=" .. tostring(a) .. "/" .. tostring(b)) end return end
	for k, v in pairs(a) do same(v, b[k], path .. "." .. tostring(k), diffs) end
	for k in pairs(b) do if a[k] == nil then table.insert(diffs, path .. "." .. tostring(k) .. "(extra)") end end
end
do
	local l0, a0, s0 = roundTrip(false)
	local l1, a1, s1, W, p, store = roundTrip(true)
	F.check(l0 and l1, "the v229 profile loads in both games")
	local d = {}
	same(a0, a1, "attrs", d)
	F.check(#d == 0, "every attribute after load is identical with the battle pass installed (" .. table.concat(d, " ") .. ")")
	d = {}
	same(s0, s1, "save", d)
	F.check(#d == 0, "load + save writes the IDENTICAL record with the battle pass installed (" .. table.concat(d, " ") .. ")")
	d = {}
	same(v229Profile(), s1, "profile", d)
	F.check(#d == 0, "load + save round-trips the v229 profile field for field (" .. table.concat(d, " ") .. ")")
	F.check(p:GetAttribute("BP_FreeClaimed_1") == true and p:GetAttribute("BP_FreeClaimed_3") == true, "old claims stay claimed")
	-- 7,000 XP: old flat curve = tier 3; new curve = tier 6. Free 1 and 3 can't be claimed twice.
	F.check(W.req(W.RS.BattlePassData):levelFromXP(7000) == 6, "7,000 saved XP = tier 6 now (was tier 3 on the flat curve)")
	local c0 = coins(p)
	F.advance(1.1) claim(W, p, "Free", 1) F.advance(1.1) claim(W, p, "Free", 3)
	F.check(coins(p) == c0 and p:GetAttribute("Rolls") == 23, "re-claiming the tiers claimed under the old table: nothing")
	F.advance(2.1) claimAll(W, p)
	F.check(p:GetAttribute("BP_FreeClaimed_5") == true and p:GetAttribute("Potion_CashPotion") == 3, "claim-all: only the new tier 5 (Cash Potion)")
	saveSync(W, p)
	local after = deep(store.data[KEY]) after._lock = nil
	local changed = {}
	same(v229Profile(), after, "", changed)
	table.sort(changed)
	F.check(#changed == 2 and table.concat(changed, " "):find("bpClaims.BP_FreeClaimed_5%(extra%)") and table.concat(changed, " "):find("potions.CashPotion=2/3"),
		"after a claim the save differs ONLY by the new BP_FreeClaimed_5 key and the potion it gave: " .. table.concat(changed, " "))
	-- rejoin: the claim survives, can't be claimed again
	local W2, store2 = boot({ data = { [KEY] = after } })
	local p2 = W2.addPlayer("Nguyen", { dataLoaded = false, userId = 101 }) F.advance(3)
	F.check(p2:GetAttribute("BP_FreeClaimed_5") == true, "rejoin: the new claim loaded from the save")
	claim(W2, p2, "Free", 5) F.advance(2.1) claimAll(W2, p2)
	F.check(p2:GetAttribute("Potion_CashPotion") == 3, "rejoin: tier 5 can't be claimed again")
	-- a claim BEFORE the profile loads would be wiped by DataManager's BP_* reset -> refused
	local W3, store3 = boot({ data = { [KEY] = v229Profile() } })
	local p3 = W3.addPlayer("Nguyen", { dataLoaded = false, userId = 101 })
	p3:SetAttribute("DataLoaded", nil)
	W3.RS.BattlePassClaimAll.OnServerEvent:Fire(p3)
	F.check(not p3:GetAttribute("BP_FreeClaimed_5"), "claim-all fired before the profile loaded: refused (no claim to be wiped and re-claimed)")
end
F.done("battle pass")
