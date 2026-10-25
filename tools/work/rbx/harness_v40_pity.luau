-- harness_v40_pity.luau (v39 checks + v40 equip-does-not-touch-pity) (Tab, Oct 10 2026): the real v39 KitHandler with mocks; checks Epic 50 / Legendary 100 / Mythic 250 pity.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local process = require("@lune/process")
local SRC = fs.readFile(process.args[1] or "/home/user/tab/work/rbx/patch_gui/v40/KitHandler.lua")
local fails = 0
local function check(c, m) print(c and "PASS" or "FAIL", m) if not c then fails += 1 end end
local function sig() local s = { conns = {} } function s:Connect(f) table.insert(self.conns, f) return { Disconnect = function() end } end return s end
local function inst(class, name)
	local o = { ClassName = class, Name = name, children = {}, OnServerEvent = sig(), Event = sig() }
	function o:FindFirstChild(n) return self.children[n] end
	function o:WaitForChild(n) return self.children[n] end
	function o:Fire(...) for _, f in self.Event.conns do f(...) end end
	return setmetatable(o, { __newindex = function(t, k, v)
		if k == "Parent" and v then v.children[t.Name] = t end
		rawset(t, k, v)
	end })
end
local RS, SSS, Players, WS = inst("RS"), inst("SSS"), inst("Players"), inst("Workspace")
Players.PlayerRemoving = sig(); Players.PlayerAdded = sig()
function Players:GetPlayers() return {} end
local wsAttrs = {}
function WS:GetAttribute(k) return wsAttrs[k] end
local game = { GetService = function(_, n) return ({ ReplicatedStorage = RS, ServerScriptService = SSS, Players = Players })[n] end }
local KitManagerMod, InvMod, ACMod = {}, {}, {}
SSS.children.KitManager = { __mod = KitManagerMod }
SSS.children.InventoryManager = { __mod = InvMod }
SSS.children.AntiCheat = { __mod = ACMod }
local owned, current = {}, nil
function KitManagerMod:setKit(_, k) current = k end
function InvMod:hasKit(_, k) return owned[k] == true end
function InvMod:addKit(_, k) owned[k] = true end
function ACMod:isSane() return true end
function ACMod:rateLimit() return true end
local script = { Parent = SSS, Name = "KitHandler" }
local RNG = nil -- nil = real math.random; a function = forced rolls
local mathx = setmetatable({ random = function(...) if RNG then return RNG(...) end return math.random(...) end }, { __index = math })
local env = setmetatable({ math = mathx, game = game, script = script, workspace = WS,
	Instance = { new = function(c) return inst(c) end },
	require = function(m) return m.__mod end, print = function() end, warn = function() end,
}, { __index = _G })
luau.load(SRC, { debugName = "KitHandler", environment = env })()
local roll = RS.children.PerformRoll and RS.children.PerformRoll.OnServerInvoke
check(type(roll) == "function", "PerformRoll.OnServerInvoke wired")
local RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6 }

local RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6 }
local function newPlayer(a) a = a or {} a.Rolls = a.Rolls or 1e9
	return { Name = "T", UserId = 1, GetAttribute = function(_, k) return a[k] end, SetAttribute = function(_, k, v) a[k] = v end, attrs = a } end
-- 1) real odds, 300k rolls: no drought ever passes a threshold
do
	local p = newPlayer()
	local since = { 0, 0, 0 } local maxS = { 0, 0, 0 } local thr = { 50, 100, 250 } local minR = { 3, 4, 5 }
	local counts = {}
	local N = 300000
	for i = 1, N do
		local r = roll(p)
		counts[r.rarity] = (counts[r.rarity] or 0) + 1
		for j = 1, 3 do
			since[j] += 1
			if since[j] > maxS[j] then maxS[j] = since[j] end
			if RANK[r.rarity] >= minR[j] then since[j] = 0 end
		end
		-- the visible counters always equal the drought (so the bars are honest)
		if i % 997 == 0 then
			assert(p.attrs.EpicPityCounter == since[1] and p.attrs.LegendaryPityCounter == since[2] and p.attrs.MythicPityCounter == since[3], "counters drift at " .. i)
		end
	end
	check(maxS[1] <= 50 and maxS[2] <= 100 and maxS[3] <= 250, string.format("%d real rolls: longest drought Epic+ %d/50, Legendary+ %d/100, Mythic+ %d/250", N, maxS[1], maxS[2], maxS[3]))
	check(true, "counters == droughts on every sampled roll")
	local parts = {} for _, k in { "COMMON", "RARE", "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" } do table.insert(parts, k:sub(1,3) .. string.format(" %.2f%%", (counts[k] or 0) / N * 100)) end
	print("RATES " .. table.concat(parts, " "))
end
-- 2) worst luck forced (every roll would be a Common): pity is the only source -> exact schedule
do
	RNG = function(a, b) if a then return a end return 0 end
	local p = newPlayer()
	local got = {}
	for i = 1, 500 do local r = roll(p) if RANK[r.rarity] >= 3 then table.insert(got, i .. ":" .. r.rarity) end end
	RNG = nil
	local s = table.concat(got, " ")
	print("SCHEDULE " .. s)
	check(s == "50:EPIC 100:LEGENDARY 150:EPIC 200:LEGENDARY 250:MYTHICAL 300:EPIC 350:LEGENDARY 400:EPIC 450:LEGENDARY 500:MYTHICAL",
		"all-Common luck: Epic at 50, Legendary at 100, Mythical at 250 (higher pity wins, resets lower)")
end
-- 3) existing save carries over: old counters above the new thresholds pay out next roll; a save with no Legendary key starts at 0
do
	local p = newPlayer({ EpicPityCounter = 70, MythicPityCounter = 40 })
	RNG = function(a, b) if a then return a end return 0 end
	local r = roll(p)
	RNG = nil
	check(RANK[r.rarity] >= 3 and p.attrs.EpicPityCounter == 0 and p.attrs.MythicPityCounter == 41 and p.attrs.LegendaryPityCounter == 1,
		"old save (Epic 70, no Legendary key): next roll Epic+, Legendary counter starts at 1, Mythic keeps counting (" .. r.rarity .. ")")
	local p2 = newPlayer({ EpicPityCounter = 10, LegendaryPityCounter = 10, MythicPityCounter = 300 })
	RNG = function(a, b) if a then return a end return 0 end
	local r2 = roll(p2)
	RNG = nil
	check(RANK[r2.rarity] >= 5 and p2.attrs.MythicPityCounter == 0 and p2.attrs.LegendaryPityCounter == 0 and p2.attrs.EpicPityCounter == 0, "Mythic 300 (>250): next roll Mythical+, all 3 reset")
end
-- 4) luck potion + pity: the higher guarantee wins
do
	local ok = true
	for i = 1, 200 do
		local p = newPlayer({ RollLuck = "EPIC", MythicPityCounter = 249, LegendaryPityCounter = 5, EpicPityCounter = 5 })
		local r = roll(p)
		if RANK[r.rarity] < 5 or p.attrs.RollLuck ~= nil then ok = false end
	end
	check(ok, "Epic potion + Mythic pity due: 200/200 Mythical+ and the potion is used")
	local ok2 = true
	for i = 1, 200 do
		local p = newPlayer({ RollLuck = "MYTHICAL", LegendaryPityCounter = 99 })
		if RANK[roll(p).rarity] < 5 then ok2 = false end
	end
	check(ok2, "Mythic potion + Legendary pity due: still Mythical+")
end
-- 5) pity picks are weighted (not flat): Epic pity mostly gives Epics
do
	local c = {}
	for i = 1, 4000 do
		local p = newPlayer({ EpicPityCounter = 49 })
		local r = roll(p) c[r.rarity] = (c[r.rarity] or 0) + 1
	end
	print(string.format("EPIC-PITY picks: EPIC %d LEG %d MYTH %d CEL %d", c.EPIC or 0, c.LEGENDARY or 0, c.MYTHICAL or 0, c.CELESTIAL or 0))
	check((c.COMMON or 0) + (c.RARE or 0) == 0 and (c.EPIC or 0) > 2500 and (c.CELESTIAL or 0) < 250, "Epic pity: always Epic+, weighted by the real odds")
end
-- 6) v40: equipping any blessing (SelectKit) leaves all 3 counters unchanged; rolls still reset as in v39
do
	local sel = RS.children.SelectKit
	check(sel ~= nil and #sel.OnServerEvent.conns == 1, "SelectKit handler wired")
	for _, k in { "Kangaroo", "Swimmer", "Phantom", "Phoenix", "Berserker", "Seraph", "Chronos" } do
		owned[k] = true
		local p = newPlayer({ EpicPityCounter = 40, LegendaryPityCounter = 90, MythicPityCounter = 240 })
		for _, f in sel.OnServerEvent.conns do f(p, k) end
		local a = p.attrs
		check(current == k and a.EpicPityCounter == 40 and a.LegendaryPityCounter == 90 and a.MythicPityCounter == 240,
			string.format("equip %s -> kit set, pity %d/%d/%d (want 40/90/240)", k, a.EpicPityCounter, a.LegendaryPityCounter, a.MythicPityCounter))
	end
	-- a forced-Common roll after equipping still counts up, and pity still pays + resets
	RNG = function(a, b) if a then return a end return 0 end
	local p = newPlayer({ EpicPityCounter = 49, LegendaryPityCounter = 90, MythicPityCounter = 240 })
	for _, f in sel.OnServerEvent.conns do f(p, "Berserker") end
	local r = roll(p)
	RNG = nil
	check(RANK[r.rarity] >= 3 and p.attrs.EpicPityCounter == 0 and (RANK[r.rarity] >= 4 or p.attrs.LegendaryPityCounter == 91) and (RANK[r.rarity] >= 5 or p.attrs.MythicPityCounter == 241),
		string.format("roll after equip: Epic pity pays %s, counters now %d/%d/%d", r.rarity, p.attrs.EpicPityCounter, p.attrs.LegendaryPityCounter, p.attrs.MythicPityCounter))
end
print(fails == 0 and "ALL PASS" or ("FAILS " .. fails))
