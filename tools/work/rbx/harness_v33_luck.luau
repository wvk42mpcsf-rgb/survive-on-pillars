-- harness_v33_luck.luau: runs the real (patched or original) KitHandler source with mocks and checks luck potions.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local process = require("@lune/process")
local SRC = fs.readFile(process.args[1] or "/home/user/tab/work/rbx/patch_gui/v33/KitHandler.lua")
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
local env = setmetatable({ game = game, script = script, workspace = WS,
	Instance = { new = function(c) return inst(c) end },
	require = function(m) return m.__mod end, print = function() end, warn = function() end,
}, { __index = _G })
luau.load(SRC, { debugName = "KitHandler", environment = env })()
local roll = RS.children.PerformRoll and RS.children.PerformRoll.OnServerInvoke
check(type(roll) == "function", "PerformRoll.OnServerInvoke wired")
local RANK = { COMMON = 1, RARE = 2, EPIC = 3, LEGENDARY = 4, MYTHICAL = 5, CELESTIAL = 6 }
local function newPlayer()
	local a = { Rolls = 100000 }
	return { Name = "T", UserId = 1, GetAttribute = function(_, k) return a[k] end, SetAttribute = function(_, k, v) a[k] = v end, attrs = a }
end
for _, tier in { "EPIC", "LEGENDARY", "MYTHICAL", "CELESTIAL" } do
	local okAll, n, counts = true, 300, {}
	local p = newPlayer()
	for i = 1, n do
		p.attrs.RollLuck = tier; p.attrs.EpicPityCounter = 0; p.attrs.MythicPityCounter = 0
		local r = roll(p)
		if not r or RANK[r.rarity] < RANK[tier] then okAll = false end
		if p.attrs.RollLuck ~= nil then okAll = false end
		counts[r and r.rarity or "nil"] = (counts[r and r.rarity or "nil"] or 0) + 1
	end
	local parts = {} for k, v in counts do table.insert(parts, k .. "=" .. v) end
	check(okAll, tier .. " potion: " .. n .. "/" .. n .. " rolls >= " .. tier .. " and RollLuck cleared (" .. table.concat(parts, " ") .. ")")
end
-- the potion applies to ONE roll only
do
	local p = newPlayer(); p.attrs.RollLuck = "CELESTIAL"
	roll(p)
	local low = 0
	for i = 1, 500 do p.attrs.EpicPityCounter = 0 p.attrs.MythicPityCounter = 0 local r = roll(p) if RANK[r.rarity] <= 2 then low += 1 end end
	check(low > 300, "after the potion roll, normal odds return (" .. low .. "/500 common/rare)")
end
-- no potion: distribution unchanged-ish (commons ~ 60/112.6)
do
	local p = newPlayer(); local c = 0
	for i = 1, 4000 do p.attrs.EpicPityCounter = 0 p.attrs.MythicPityCounter = 0 if roll(p).rarity == "COMMON" then c += 1 end end
	check(math.abs(c / 4000 - 60 / 112.6) < 0.04, ("no potion: common rate %.3f (expected %.3f)"):format(c / 4000, 60 / 112.6))
end
-- pity still wins when it guarantees higher (EPIC potion + mythic pity 79 -> 80 on this roll)
do
	local p = newPlayer(); local ok = true
	for i = 1, 100 do p.attrs.RollLuck = "EPIC" p.attrs.MythicPityCounter = 79 p.attrs.EpicPityCounter = 0 local r = roll(p) if RANK[r.rarity] < 5 then ok = false end end
	check(ok, "EPIC potion + mythic pity: still MYTHICAL or better")
end
-- a bogus RollLuck is ignored (and the roll still works)
do
	local p = newPlayer(); p.attrs.RollLuck = "BANANA"; local r = roll(p)
	check(r ~= nil, "unknown RollLuck value ignored, roll still works")
end
-- roll cost: exactly one roll per call, and 0 rolls -> nil
do
	local p = newPlayer(); p.attrs.Rolls = 2; p.attrs.RollLuck = "MYTHICAL"; roll(p)
	check(p.attrs.Rolls == 1, "potion roll still costs exactly 1 roll")
	p.attrs.Rolls = 0; p.attrs.RollLuck = "MYTHICAL"
	check(roll(p) == nil and p.attrs.RollLuck == "MYTHICAL", "0 rolls: no roll and the potion is kept")
end
print(fails == 0 and "ALL PASS" or ("FAILS " .. fails))
