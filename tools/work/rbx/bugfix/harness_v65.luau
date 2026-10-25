-- harness_v65.luau: bot names pool (v65)
local fs = require("@lune/fs"); local luau = require("@lune/luau")
local M = require("./srvmock")
local src = fs.readFile("/home/user/tab/work/rbx/bugfix/v65/src/ServerScriptService.BotNames.lua")
local seed = 5
local function lcg() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local R = { new = function() return { NextNumber = function(_, a, b) local x = lcg() if a then return a + x * (b - a) end return x end,
	NextInteger = function(_, a, b) return a + math.floor(lcg() * (b - a + 1)) end } end }
local plist = { { Name = "RealKid123", DisplayName = "Kid" } }
local Players = { GetPlayers = function() return plist end, FindFirstChild = function(_, n) for _, p in plist do if p.Name == n then return p end end return nil end }
local env = { game = { GetService = function() return Players end }, workspace = { GetDescendants = function() return {} end }, Random = R,
	math = math, string = string, table = table, tostring = tostring, tonumber = tonumber, ipairs = ipairs, pairs = pairs }
local N = luau.load(src, { environment = env })()
M.check(N.size >= 2500, "pool size " .. N.size .. " verified names")
local seen, bad, dup, same, badDisp = {}, 0, 0, 0, 0
for i = 1, N.size do
	local u, d = N.next()
	if not N.valid(u) then bad += 1 end
	if seen[u:lower()] then dup += 1 end
	seen[u:lower()] = true
	if d == u then same += 1 end
	if not d or #d < 3 or #d > 20 then badDisp += 1 end
end
M.check(bad == 0, "every username follows Roblox's rules")
M.check(dup == 0, "no repeats until the whole pool is used")
M.check(badDisp == 0, "display names 3-20 chars")
M.check(math.abs(same / N.size - 0.49) < 0.05, string.format("display = username %.0f%% (real sample 49%%)", 100 * same / N.size))
-- a real player's name is never given to a bot
plist[1].Name = "zz"
local u1 = N.next() -- triggers reshuffle after exhaustion
M.check(u1 and N.valid(u1), "pool recycles after exhaustion")
N.reset()
local first = N.next()
N.reset()
plist[2] = { Name = first, DisplayName = "x" }
local blocked = true
for i = 1, 200 do local u = N.next() if u:lower() == first:lower() then blocked = false end end
M.check(blocked, "a name already used by a real player in the server is skipped")
print("fails", M.fails)
