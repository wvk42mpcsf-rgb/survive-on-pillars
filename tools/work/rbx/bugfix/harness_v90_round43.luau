-- harness_v43_round.luau [old|new]: the REAL RoundSystem in srvmock with stubbed modules. Proves the v42 hang (2 survivors above the
-- risen water = no round end) and the v43 fix (water keeps killing after the rise; DRAW 30 s after the rise; no winner rewards).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local SRC = MODE == "new" and fs.readFile(B .. (process.args[2] or "v90/RoundSystem.new.lua")) or MODE == "v45" and fs.readFile(B .. "v45/RoundSystem.lua") or MODE == "v47" and fs.readFile(B .. "v47/RoundSystem.lua") or fs.readFile(B .. "v42src/ServerScriptService.RoundSystem.lua")

local function scenario(name, script)
	local game = M.world()
	local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
	local ev = {}
	for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local log = { wins = 0, coins = 0, eliminated = {} }
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local botModels = {}
	stub("KitManager", { applyKit = function() end, getKitName = function() return "Kangaroo" end, resetStats = function() end })
	stub("BotManager", { fillEmptyPillars = function()
		for i = 1, 2 do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); botModels[i] = b end
		return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
	stub("ServerUtil", { addWins = function(_, p, n) log.wins += n end, addCoins = function(_, p, n) log.coins += n end, addAttribute = function() end })
	stub("WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
	stub("KnockTag", { getLast = function() return nil end, tag = function() end })
	local acm = M.new("ModuleScript"); acm.Name = "AntiCheat"; acm.Parent = SSS
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	pe.Event:Connect(function(p) table.insert(log.eliminated, p.Name) end)
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	local tool = M.new("Tool"); tool.Name = "Shield"; tool.Parent = items
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 4 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = roblox.CFrame.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	if name == "skip" then local Q = M.player(game, "Second", 2, V3.new(0, 482, 0)) end
	if MODE == "v45" or MODE == "v47" then local pk = M.new("Script"); pk.Name = "PassiveKits"; pk.Parent = SSS; M.run(game, fs.readFile(B .. "v45/PassiveKits.lua"), pk, {}) end
	local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
	M.run(game, SRC, h, { [acm] = fs.readFile(B .. "v42src/ServerScriptService.AntiCheat.lua") })
	local rue = RS.RoundUIEvent
	local function fired(action, pat)
		for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == action and (not pat or string.find(tostring(f[2]), pat, 1, true)) then return f end end
	end
	local function clear() table.clear(rawget(rue, "__fired")) end
	script(game, P, botModels, log, fired, clear)
end
local function hold(model, y) local r = model:FindFirstChild("HumanoidRootPart") r.Position = V3.new(r.Position.X, y, r.Position.Z) end
local function stepUntil(sec, every, fn) local t = 0 while t < sec do M.advance(every) t += every if fn and fn() then return t end end return nil end

-- A: the player and Bot1 stay above the water (flying at Y 300). Bot2 stands on its pillar and drowns in the rise.
scenario("draw", function(game, P, bots, log, fired, clear)
	stepUntil(40, 1, function() return fired("RoundStart") ~= nil end)
	M.check(fired("RoundStart") ~= nil and P:GetAttribute("InRound") == true, "round started (1 player + 2 bots)")
	hold(P.Character, 300); hold(bots[1], 300)
	local tRise = stepUntil(200, 1, function() return fired("WaterRising") ~= nil end)
	stepUntil(121, 1)
	M.check(bots[2].Humanoid.Health == 0, "the pillar bot drowned during the rise")
	clear()
	local t = stepUntil(60, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil and string.find(w[2], "DRAW", 1, true) ~= nil, "2 survivors 30 s after the rise -> DRAW (" .. tostring(w and w[2]) .. ", after " .. tostring(t) .. " s)")
	M.check(t ~= nil and t >= 28 and t <= 33, "draw lands ~30 s after the rise ends")
	M.check(fired("TimerUpdate") ~= nil, "the draw countdown is shown on the round timer")
	M.check(log.wins == 0 and log.coins == 0, "a draw pays no winner rewards")
	stepUntil(5, 0.5)
	M.check(fired("ResetToLobby") ~= nil and P:GetAttribute("InRound") == false, "everyone goes back to the lobby; the server loop continues")
	clear()
	local nxt = stepUntil(60, 1, function() return fired("RoundStart") ~= nil end)
	M.check(nxt ~= nil, "a new round starts after the draw")
end)

-- B: after the rise, Bot1 drops into the risen water -> it drowns (the water keeps killing) and the player wins.
scenario("drown after rise", function(game, P, bots, log, fired, clear)
	stepUntil(40, 1, function() return fired("RoundStart") ~= nil end)
	hold(P.Character, 300); hold(bots[1], 300)
	stepUntil(200, 1, function() return fired("WaterRising") ~= nil end)
	stepUntil(122, 1)
	clear()
	hold(bots[1], 190) -- below the risen surface (195)
	local t = stepUntil(20, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(bots[1].Humanoid.Health == 0, "after the rise, a bot in the risen water drowns")
	M.check(w ~= nil and string.find(w[2], "Hero won", 1, true) ~= nil and log.wins == 1, "the last one standing wins normally (" .. tostring(w and w[2]) .. ")")
end)

-- C: the player's body is replaced mid-round (kit morph) -> their new body's death still eliminates them.
scenario("rehook", function(game, P, bots, log, fired, clear)
	stepUntil(40, 1, function() return fired("RoundStart") ~= nil end)
	hold(bots[1], 300); hold(bots[2], 300)
	P:LoadCharacter() -- new body
	M.advance(0.5)
	P.Character.Humanoid.Health = 0
	M.advance(1)
	M.check(#log.eliminated == 1, "death of a replaced body still eliminates the player (" .. #log.eliminated .. ")")
end)
-- D (v45): a Phoenix standing on its pillar when the rising water reaches it is flung up once, then drowns the next time.
if MODE == "v45" or MODE == "v47" then scenario("phoenix rise", function(game, P, bots, log, fired, clear)
	stepUntil(40, 1, function() return fired("RoundStart") ~= nil end)
	P:SetAttribute("CurrentKit", "Phoenix")
	hold(bots[1], 300); hold(bots[2], 300)
	local y0 = P.Character.HumanoidRootPart.Position.Y
	stepUntil(200, 1, function() return fired("WaterRising") ~= nil end)
	local revivedAt = stepUntil(120, 0.5, function() return P.Character.HumanoidRootPart.Position.Y > y0 + 5 end)
	M.check(revivedAt ~= nil and P.Character.Humanoid.Health > 0, "Phoenix caught by the rising water: revived (flung up) instead of drowning")
	stepUntil(120, 0.5, function() return #log.eliminated > 0 end)
	M.check(#log.eliminated == 1, "...only once: the water gets it the next time (hp " .. P.Character.Humanoid.Health .. ", y " .. math.floor(P.Character.HumanoidRootPart.Position.Y) .. ", elim " .. #log.eliminated .. ", revivedAt " .. tostring(revivedAt) .. ")")
end) end
if MODE == "v47" or MODE == "v45" then
-- E (v47): skip vote passes when the other player goes AFK during the countdown; AFK votes don't count
scenario("skip", function(game, P, bots, log, fired, clear)
	local Q = game.Players.Second
	M.advance(4) -- first-iteration wait, now in the countdown
	local sv = game.ReplicatedStorage.SkipVote
	Q:SetAttribute("AFKMode", true)
	sv.OnServerEvent:Fire(Q) -- AFK vote: must not count
	local t0 = stepUntil(3, 0.5, function() return fired("Countdown", "Round will start") ~= nil end)
	M.check(t0 == nil, "an AFK player's vote alone doesn't skip")
	Q:SetAttribute("AFKMode", false)
	sv.OnServerEvent:Fire(P)
	Q.Parent = nil -- Second leaves without voting
	local t = stepUntil(6, 0.5, function() return fired("Countdown", "Round will start") ~= nil end)
	M.check(t ~= nil, "Hero voted, Second left -> the vote recounts and the round starts early (" .. tostring(t) .. " s)")
end)
-- F (v47): a participant with no body when items are handed out doesn't kill the item loop
scenario("items", function(game, P, bots, log, fired, clear)
	stepUntil(40, 1, function() return fired("RoundStart") ~= nil end)
	hold(P.Character, 300); hold(bots[1], 300); hold(bots[2], 300)
	local body = P.Character
	P.Character = nil
	local errs = #M.errors
	M.advance(6)
	P.Character = body
	local n0 = 0 for _, c in ipairs(bots[1]:GetChildren()) do if c.ClassName == "Tool" then n0 += 1 end end
	M.advance(11)
	local n1 = 0 for _, c in ipairs(bots[1]:GetChildren()) do if c.ClassName == "Tool" then n1 += 1 end end
	M.check(#M.errors == errs and n1 > n0, "no error, and items keep coming after a body-less tick (" .. n0 .. " -> " .. n1 .. ")")
end)
-- G (v47): AFK toggle spam is rate-limited (AntiCheat is now loaded before the handler)
scenario("afk", function(game, P, bots, log, fired, clear)
	local su = game.ReplicatedStorage.SettingsUpdate
	local changes = 0
	P:GetAttributeChangedSignal("AFKMode"):Connect(function() changes += 1 end)
	for i = 1, 40 do su.OnServerEvent:Fire(P, "AFKMode", i % 2 == 1) end
	M.check(changes <= 12, "40 AFK toggles in a burst -> only " .. changes .. " applied")
end)
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
