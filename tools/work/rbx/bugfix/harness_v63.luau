-- harness_v63.luau: bot names + avatars (offline parts)
local fs = require("@lune/fs"); local luau = require("@lune/luau"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local B = "/home/user/tab/work/rbx/bugfix/v63/src/"
local seed = 3
local function lcg() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local R = { new = function() return { NextNumber = function(_, a, b) local x = lcg() if a then return a + x * (b - a) end return x end,
	NextInteger = function(_, a, b) return a + math.floor(lcg() * (b - a + 1)) end } end }
local players = { Taken = true }
local env = { game = { GetService = function() return { FindFirstChild = function(_, n) return players[n] end } end }, Random = R,
	math = math, string = string, table = table, tostring = tostring, tonumber = tonumber, ipairs = ipairs, pairs = pairs }
local N = luau.load(fs.readFile(B .. "ServerScriptService.BotNames.lua"), { environment = env })()
local seen, bad, dup, styles = {}, 0, 0, {}
local endsSame = {}
for i = 1, 3000 do
	local u, d = N.next()
	if not N.valid(u) then bad += 1 end
	if seen[u:lower()] then dup += 1 end
	seen[u:lower()] = true
	endsSame[u:sub(-2)] = (endsSame[u:sub(-2)] or 0) + 1
	assert(d and #d > 0)
end
local maxEnd = 0
for _, c in pairs(endsSame) do maxEnd = math.max(maxEnd, c) end
M.check(bad == 0, "3000 names all follow Roblox username rules")
M.check(dup == 0, "no duplicate names in a server")
M.check(maxEnd / 3000 < 0.05, string.format("no single ending dominates (top 2-char ending %.1f%%)", maxEnd / 30))
local xx = 0
for n in pairs(seen) do if n:find("xx") then xx += 1 end end
M.check(xx / 3000 < 0.02, "the old xX-style is rare")
local bm = fs.readFile(B .. "ServerScriptService.BotManager.lua")
M.check(bm:find("BotNames.next%(%)") and bm:find("BotAvatars.next%(%)") and bm:find('SetAttribute%("BotDisplayName"') and bm:find("hum.DisplayName = displayName"), "BotManager uses the new names + avatars, display name overhead")
M.check(bm:find("local randomDescription %-%-") ~= nil, "fallback avatar no longer calls an undefined function")
local av = fs.readFile(B .. "ServerScriptService.BotAvatars.lua")
local n = 0 for _ in av:match('ID_POOL = "([^"]*)"'):gmatch("[^,]+") do n += 1 end
M.check(n >= 1500, "avatar donor pool: " .. n .. " real accounts (mixed 3 per bot)")
M.check(av:find("GetHumanoidDescriptionFromUserId") and av:find("d.Torso, d.LeftArm, d.RightArm, d.LeftLeg, d.RightLeg = 0, 0, 0, 0, 0"), "no body bundles; normal sizes")
-- skin filter with real Color3
local A = luau.load(av, { environment = { game = { GetService = function() return {} end }, Random = R, Color3 = roblox.Color3, math = math, string = string,
	table = table, tonumber = tonumber, ipairs = ipairs, pairs = pairs, task = {}, pcall = pcall, typeof = typeof, tostring = tostring } })()
local C = roblox.Color3.fromRGB
M.check(A.naturalSkin(C(234, 184, 146)) and A.naturalSkin(C(86, 66, 54)) and A.naturalSkin(C(242, 243, 243)) and A.naturalSkin(C(253, 234, 141)), "natural skin tones kept")
M.check(not A.naturalSkin(C(0, 0, 0)) and not A.naturalSkin(C(0, 255, 0)) and not A.naturalSkin(C(30, 60, 255)), "black / neon skins swapped for a natural tone")
print("fails", M.fails)
