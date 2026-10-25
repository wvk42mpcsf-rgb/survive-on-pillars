-- harness_v35_potion.luau: real PotionManager source (v35 or original) with mocks; one luck potion at a time.
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local process = require("@lune/process")
local SRC = fs.readFile(process.args[1] or "/home/user/tab/work/rbx/patch_gui/v35/PotionManager.lua")
local fails = 0
local function check(c, m) print(c and "PASS" or "FAIL", m) if not c then fails += 1 end end
local function sig() local s = { conns = {} } function s:Connect(f) table.insert(self.conns, f) end return s end
local function inst(name)
	local o = { Name = name, children = {}, OnServerEvent = sig(), Event = sig(), sent = {} }
	function o:FindFirstChild(n) return self.children[n] end
	function o:WaitForChild(n) return self.children[n] end
	function o:FireClient(_, p) table.insert(self.sent, p) end
	return setmetatable(o, { __newindex = function(t, k, v) if k == "Parent" and v then v.children[t.Name] = t end rawset(t, k, v) end })
end
local RS, SSS, Players = inst("RS"), inst("SSS"), inst("Players")
Players.PlayerAdded = sig(); Players.PlayerRemoving = sig()
function Players:GetPlayers() return {} end
local use = inst("UsePotion"); use.Parent = RS
local upd = inst("PotionUpdate"); upd.Parent = RS
local coins = 0
SSS.children.AntiCheat = { __mod = { isSane = function() return true end, rateLimit = function() return true end } }
SSS.children.ServerUtil = { __mod = { addCoins = function(_, _, n) coins += n return true end, addAttribute = function(_, p, k, n, d) p:SetAttribute(k, (p:GetAttribute(k) or d) + n) end } }
local game = { GetService = function(_, n) return ({ ReplicatedStorage = RS, ServerScriptService = SSS, Players = Players })[n] end }
local env = setmetatable({ game = game, script = inst("PotionManager"),
	Instance = { new = function() return inst("x") end }, require = function(m) return m.__mod end,
	print = function() end, warn = function() end, task = { delay = function() end, wait = function() end, spawn = function(f, ...) f(...) end } }, { __index = _G })
luau.load(SRC, { debugName = "PotionManager", environment = env })()
local h = use.OnServerEvent.conns[1]
check(h ~= nil, "UsePotion handler wired")
local a = {}
local p = { Name = "T", UserId = 1, GetAttribute = function(_, k) return a[k] end, SetAttribute = function(_, k, v) a[k] = v end }
a.Potion_CelestialPotion = 1; a.Potion_LuckPotion = 2; a.Potion_CashPotion = 1
h(p, "CelestialPotion")
check(a.RollLuck == "CELESTIAL" and a.Potion_CelestialPotion == 0, "Celestial used -> RollLuck CELESTIAL, count 0")
h(p, "LuckPotion")
check(a.RollLuck == "CELESTIAL" and a.Potion_LuckPotion == 2, "2nd luck potion refused: Celestial kept, Luck potion kept (x2)")
h(p, "CashPotion")
check(a.Potion_CashPotion == 0 and coins == 500, "Cash potion still works while luck is waiting (+500)")
a.RollLuck = nil
h(p, "LuckPotion")
check(a.RollLuck == "EPIC" and a.Potion_LuckPotion == 1, "after the roll clears it, a Luck potion works again")
print(fails == 0 and "ALL PASS" or ("FAILS " .. fails))
