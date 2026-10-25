-- harness_v94.luau [old|new]: v94 fixes.
-- 1) DailyQuestManager (REAL script in srvmock): after the daily reset (00:00 UTC) the quests panel must get fresh numbers
--    (a pushed update, and a re-send when a stale Claim is refused). Old code: no update until the next KO / roll / win.
-- 2) BattlePassView: the XP bar says MAX! at Level 25 (the last tier), not "x / 3,000 XP".
local fs = require("@lune/fs"); local process = require("@lune/process"); local luau = require("@lune/luau")
local M = require("./srvmock")
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v94/"
local DQ = fs.readFile(B .. "DailyQuestManager." .. MODE .. ".lua")
local BPV = fs.readFile(B .. "BattlePassView." .. MODE .. ".lua")

local game = M.world()
local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
local upd = M.new("RemoteEvent"); upd.Name = "DailyQuestUpdate"; upd.Parent = RS
local claim = M.new("RemoteEvent"); claim.Name = "ClaimDailyQuest"; claim.Parent = RS
for _, n in ipairs({ "PlayerEliminated", "RollSpent", "RoundWon", "DataLoadedEvent" }) do local e = M.new("BindableEvent"); e.Name = n; e.Parent = SSS end
local coins = 0
local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
stub("AntiCheat", { isSane = function() return true end, rateLimit = function() return true end })
stub("ServerUtil", { addCoins = function(_, p, n) coins += n return true end, addAttribute = function(_, p, k, n, d) p:SetAttribute(k, (p:GetAttribute(k) or d or 0) + n) end })
local A = M.player(game, "Ann", 1, nil and nil or require("@lune/roblox").Vector3.new(0, 482, 0))
local Bp = M.player(game, "Ben", 2, require("@lune/roblox").Vector3.new(0, 482, 0))
local h = M.new("Script"); h.Name = "DailyQuestManager"; h.Parent = SSS
M.run(game, DQ, h, {})
M.advance(2)
local fired = rawget(upd, "__fired")
local function lastFor(p) for i = #fired, 1, -1 do if fired[i].plr == p then return fired[i][1], i end end end
local function q(list, id) for _, x in ipairs(list or {}) do if x.id == id then return x end end end
-- earn + claim the win quest, earn the KO quest (not claimed) on day 1
SSS.RoundWon:Fire(A)
claim.OnServerEvent:Fire(A, "win")
for _ = 1, 3 do SSS.PlayerEliminated:Fire(Bp, A) end
local l = lastFor(A)
M.check(q(l, "win").claimed == true and q(l, "elim").progress == 3, "day 1: win claimed, KO 3/3 shown")
local coinsDay1 = coins
-- go to 1 s after the next 00:00 UTC
local t = os.time and nil
local now = math.floor(M.now()) + 1760000000
local toMidnight = 86400 - (now % 86400) + 1
local bBefore = #fired
M.advance(toMidnight)
local before = #fired
-- the stale panel still shows KO 3/3 "Claim": the player taps it
claim.OnServerEvent:Fire(A, "elim")
local l2, i2 = lastFor(A)
M.check(i2 ~= nil and i2 > before and q(l2, "elim").progress == 0 and q(l2, "win").claimed == false,
	"after the reset a refused Claim sends the fresh list (KO 0/3, win not claimed)")
M.check(coins == coinsDay1, "no reward for yesterday's quest after the reset (unchanged rule)")
-- Ben never touches anything: within 30 s of the reset his panel gets the fresh list too
M.advance(30)
local l3, i3 = lastFor(Bp)
M.check(i3 ~= nil and i3 > bBefore and q(l3, "elim").progress == 0, "within 30 s of the reset every player gets the fresh quests pushed")
M.check(#M.errors == 0, "no script errors (" .. #M.errors .. ")")

-- 2) Battle Pass XP bar condition, evaluated straight from the script's own line
local cond = string.match(BPV, "if (lvl [<>=]+ TIERS) then xpBar%.set%(1, \"MAX!\"%)")
M.check(cond ~= nil, "found the MAX! line")
local function maxAt(lvl) local f = luau.load("local lvl, TIERS = ...; return " .. cond) return f(lvl, 25) end
M.check(maxAt(24) == false, "Level 24: bar shows XP progress")
M.check(maxAt(25) == true, "Level 25 (last tier): bar says MAX!")
M.check(maxAt(26) == true, "Level 26+: bar says MAX!")
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
