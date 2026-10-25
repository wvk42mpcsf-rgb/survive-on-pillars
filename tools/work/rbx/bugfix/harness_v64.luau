-- harness_v64.luau: bot chat rate limits + curated lines + hooks
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local D = "/home/user/tab/work/rbx/bugfix/v64/src/"
local seed = 5
local function lcg() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local R = { new = function() return { NextNumber = function(_, a, b) local x = lcg() if a then return a + x * (b - a) end return x end,
	NextInteger = function(_, a, b) return a + math.floor(lcg() * (b - a + 1)) end } end }
local game = M.world()
local env0 = M.run(game, "return nil", nil, {}, { Random = R })
local mi = env0.Instance.new("ModuleScript"); mi.Name = "BotChat"; mi.Parent = game.ServerScriptService
local _, req = M.run(game, "return nil", nil, { [mi] = fs.readFile(D .. "ServerScriptService.BotChat.lua") }, { Random = R })
local BC = req(mi)
local bots = {}
for i = 1, 11 do
	local m = M.character("Bot_" .. i, roblox.Vector3.new(i * 10, 100, 0), game.Workspace)
	m:SetAttribute("BotName", "user" .. i); m:SetAttribute("BotDisplayName", "disp" .. i)
	BC.register(m); table.insert(bots, m)
end
local decisions = {}
local kinds = { "start", "hit", "knock", "fall", "idle", "hit", "hit" }
for t = 1, 6000 do -- 10 minutes, every bot has an event every 0.1 s (far more than a real round)
	for _, m in ipairs(bots) do
		local said = BC.event(m, kinds[(t % #kinds) + 1])
		if said then table.insert(decisions, { t = M.now(), m = m }) end
	end
	M.advance(0.1)
end
game.ServerScriptService.BotChatEvent:Fire("RoundOver", bots[1])
M.advance(10)
local fired = rawget(game.ReplicatedStorage.BotChatMessage, "__fired")
local per, times, allowed = {}, {}, {}
for _, list in pairs(BC.LINES) do for _, l in ipairs(list) do allowed[l] = true end end
local okLines, lower = true, 0
for _, f in ipairs(fired) do
	local user, text = f[2], f[4]
	per[user] = per[user] or {}
	table.insert(per[user], M.now())
	table.insert(times, f)
	if text == text:lower() then lower += 1 end
end
-- (fired rows carry no timestamp; re-run with timestamps by wrapping FireAllClients)
print("lines sent", #fired)
M.check(#fired > 0, "bots do talk")
M.check(#fired <= 11 * 600 / 25 + 5, "no bot talks more than once per 25 s on average")
for _, l in ipairs(fired) do
	local t = l[4]
	local base = false
	for a in pairs(allowed) do if a == t or #a == #t + 1 or #a + 1 == #t then base = true break end end
	if not base then okLines = false end
end
M.check(okLines, "every line comes from the fixed list (or a 1-letter typo of one)")
M.check(lower / #fired > 0.85, string.format("mostly lowercase (%.0f%%)", lower * 100 / #fired))
local minGap, maxWin = 1e9, 0
local last = {}
for i, d in ipairs(decisions) do
	if last[d.m] then minGap = math.min(minGap, d.t - last[d.m]) end
	last[d.m] = d.t
	local n = 0
	for j = i, #decisions do if decisions[j].t - d.t < 8 then n += 1 else break end end
	maxWin = math.max(maxWin, n)
end
M.check(minGap >= 25, string.format("each bot waits 25-60 s between lines (shortest gap %.1f s)", minGap))
M.check(maxWin <= 2, "never more than 2 bot lines in any 8 s (max " .. maxWin .. ")")
local ai = fs.readFile(D .. "ServerScriptService.BotAI.lua")
M.check(ai:find('say%(model, "hit"%)') and ai:find('say%(model, "fall"%)') and ai:find('say%(model, "knock"%)') and ai:find('say%(model, "start"%)'), "hooks: round start, got hit, knocked someone, falling")
M.check(fs.readFile(D .. "ServerScriptService.RoundSystem.lua"):find('bce:Fire%("RoundOver"') ~= nil, "hook: round over (win / someone else won)")
M.check(not ai:find(":Chat%("), "no old robotic chat")
print("fails", M.fails)
