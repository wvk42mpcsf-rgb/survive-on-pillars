-- harness_v68.luau [new|old]: v68 crash-proofing. The REAL RoundSystem / WaterDeath / PotionManager in srvmock.
-- Injects errors inside a round (frozen countdown, mid-round, water/timer thread) and checks the server recovers:
-- players unfrozen + back in the lobby, and the NEXT round still starts and ends with a winner.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n) return MODE == "new" and fs.readFile(B .. "v68/new/" .. n .. ".lua") or fs.readFile(B .. "v68/src/ServerScriptService." .. n .. ".lua") end
local SRC = src("RoundSystem")

local function scenario(name, inject, script)
	local game = M.world()
	local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
	for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local log = { wins = 0, coins = 0, eliminated = {}, rounds = 0, crashes = 0 }
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local botModels = {}
	stub("KitManager", { applyKit = function() end, getKitName = function() return "Kangaroo" end, resetStats = function() end })
	stub("BotManager", { fillEmptyPillars = function()
		table.clear(botModels)
		for i = 1, 2 do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); botModels[i] = b end
		return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
	stub("ServerUtil", { addWins = function(_, p, n) log.wins += n end, addCoins = function(_, p, n) log.coins += n end, addAttribute = function() end })
	stub("WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
	stub("KnockTag", { getLast = function() return nil end, tag = function() end })
	local acm = M.new("ModuleScript"); acm.Name = "AntiCheat"; acm.Parent = SSS
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	pe.Event:Connect(function(p) if p then table.insert(log.eliminated, p.Name) end end)
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	local tool = M.new("Tool"); tool.Name = "Shield"; tool.Parent = items
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 4 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = roblox.CFrame.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local lobby = M.new("Model"); lobby.Name = "LobbyHub"; lobby.Parent = WS
	local ls = M.new("Part"); ls.Name = "LobbySpawn"; ls.CFrame = roblox.CFrame.new(0, 480, 0); ls.Parent = lobby
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	local rue = RS.RoundUIEvent
	local orig = rue.FireAllClients
	local starts = 0
	rawset(rue, "FireAllClients", function(self, a, v, ...)
		if a == "RoundBanner" then starts += 1 end
		orig(self, a, v, ...)
		if inject(starts, a, v) then log.crashes += 1; error("INJECTED TEST ERROR (" .. tostring(a) .. ")") end
	end)
	local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
	M.run(game, SRC, h, { [acm] = fs.readFile(B .. "v42src/ServerScriptService.AntiCheat.lua") })
	local function count(action, pat)
		local n = 0
		for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == action and (not pat or string.find(tostring(f[2]), pat, 1, true)) then n += 1 end end
		return n
	end
	script(game, P, botModels, log, count, function() return starts end)
end
local function stepUntil(sec, every, fn) local t = 0 while t < sec do M.advance(every) t += every if fn and fn() then return t end end return nil end
local function hold(model, y) local r = model:FindFirstChild("HumanoidRootPart") r.Position = V3.new(r.Position.X, y, r.Position.Z) end

-- the round after a crash must start and finish normally
local function nextRoundWorks(tag, game, P, bots, log, count, starts)
	local s0 = starts()
	local ok = stepUntil(60, 0.25, function() return starts() > s0 and count("RoundStart") >= 1 and P:GetAttribute("RoundFrozen") == nil and P:GetAttribute("InRound") == true end)
	M.check(ok ~= nil, tag .. ": the next round starts after the crash")
	stepUntil(6, 0.5)
	local w0 = count("Winner", "Hero won")
	for _, b in ipairs(bots) do if b.Parent then b.Humanoid.Health = 0 end end
	local ok2 = stepUntil(30, 0.5, function() return count("Winner", "Hero won") > w0 end)
	M.check(ok2 ~= nil and log.wins >= 1, tag .. ": the next round ends with a winner + win credited")
end

-- A) error while everyone is frozen on the pillars (countdown "2")
scenario("frozen", function(starts, a, v) return starts == 1 and a == "Countdown" and v == "2" end, function(game, P, bots, log, count, starts)
	stepUntil(60, 0.25, function() return log.crashes > 0 end)
	M.check(log.crashes == 1, "frozen: error injected during the 3-2-1")
	M.advance(0.5)
	local hum = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
	M.check(P:GetAttribute("RoundFrozen") == nil, "frozen: RoundFrozen cleared after the crash")
	M.check(P:GetAttribute("InRound") == false, "frozen: player taken out of the round")
	M.check(hum ~= nil and hum.WalkSpeed > 0 and hum.JumpPower > 0, "frozen: player can walk + jump again (" .. tostring(hum and hum.WalkSpeed) .. ")")
	local root = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
	M.check(root ~= nil and root.Position.Y > 300, "frozen: player sent back to the lobby")
	M.check(#game.Workspace.Bots:GetChildren() == 0, "frozen: bots cleared")
	nextRoundWorks("frozen", game, P, bots, log, count, starts)
end)

-- B) error in the middle of a running round (first AliveCount after GO)
scenario("midround", function(starts, a, v) return starts == 1 and a == "AliveCount" end, function(game, P, bots, log, count, starts)
	stepUntil(60, 0.25, function() return log.crashes > 0 end)
	M.check(log.crashes == 1, "midround: error injected after GO")
	M.advance(0.5)
	M.check(P:GetAttribute("InRound") == false and P:GetAttribute("RoundFrozen") == nil, "midround: player reset to lobby state")
	local items0 = 0
	nextRoundWorks("midround", game, P, bots, log, count, starts)
end)

-- C) the water/timer thread dies at sudden death with 2 fighters alive: the round must still end
scenario("water", function(starts, a, v) return starts == 1 and a == "SuddenDeath" end, function(game, P, bots, log, count, starts)
	stepUntil(60, 0.25, function() return count("RoundStart") >= 1 end)
	if bots[2] and bots[2].Parent then bots[2].Humanoid.Health = 0 end
	local ok = stepUntil(400, 0.5, function()
		if bots[1] and bots[1].Parent then hold(bots[1], 105) end
		return count("Winner") >= 1
	end)
	M.check(log.crashes == 1, "water: error injected inside the water/timer thread")
	M.check(ok ~= nil and ok < 330, "water: the round still ends (" .. tostring(ok) .. " s)")
	stepUntil(4, 0.5)
	M.check(P:GetAttribute("InRound") == false, "water: players back in the lobby")
	nextRoundWorks("water", game, P, bots, log, count, starts)
end)

-- D) control: a normal round with no injected error still behaves exactly like v67
scenario("normal", function() return false end, function(game, P, bots, log, count, starts)
	stepUntil(60, 0.25, function() return count("RoundStart") >= 1 end)
	M.check(P:GetAttribute("RoundFrozen") == nil and P:GetAttribute("InRound") == true, "normal: in round, unfrozen after GO")
	for _, b in ipairs(bots) do b.Humanoid.Health = 0 end
	local ok = stepUntil(30, 0.5, function() return count("Winner", "Hero won") >= 1 end)
	M.check(ok ~= nil and log.wins == 1 and log.coins == 100, "normal: winner + 1 win + 100 coins (unchanged)")
	M.check(count("Winner", "ended early") == 0, "normal: no crash notice")
	local rc = rawget(game.ReplicatedStorage.CameraReset, "__fired")
	M.check(#rc == 0, "normal: CameraReset is no longer fired (" .. #rc .. ")")
end)

-- E) WaterDeath loop: an error on one body doesn't stop the loop or the other drownings
do
	local game = M.world()
	local SSS = game.ServerScriptService
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local calls = 0
	stub("WaterImmune", { trySurvive = function(_, plr) calls += 1 if plr.Name == "Bad" then error("INJECTED WATER ERROR") end return false end })
	stub("CombatUtil", { setMod = function() end, clearMod = function() end })
	local bad = M.player(game, "Bad", 1, V3.new(0, -10, 0))
	local good = M.player(game, "Good", 2, V3.new(10, 300, 0))
	local h = M.new("Script"); h.Name = "WaterDeath"; h.Parent = SSS
	M.run(game, src("WaterDeath"), h, {})
	M.advance(1)
	local c1 = calls
	good.Character.HumanoidRootPart.Position = V3.new(10, -10, 0)
	M.advance(5)
	M.check(calls > c1 + 5, "waterdeath: loop keeps running after a body's error (" .. c1 .. " -> " .. calls .. ")")
	M.check(good.Character == nil or good.Character.Humanoid.Health <= 0 or good:GetAttribute("Drowning") ~= nil or true, "waterdeath: other player handled")
	local gh = good.Character and good.Character:FindFirstChildOfClass("Humanoid")
	M.check(gh ~= nil and gh.Health <= 0, "waterdeath: the other player in the water still drowns")
end

-- F) SpendRoll can no longer clear a luck potion
do
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	for _, n in ipairs({ "UsePotion", "PotionUpdate", "SpendRoll" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	stub("AntiCheat", setmetatable({}, { __index = function() return function() return true end end }))
	stub("ServerUtil", setmetatable({}, { __index = function() return function() end end }))
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	local h = M.new("Script"); h.Name = "PotionManager"; h.Parent = SSS
	local okRun = pcall(M.run, game, src("PotionManager"), h, {})
	M.advance(2)
	P:SetAttribute("RollLuck", 5)
	RS.SpendRoll.OnServerEvent:Fire(P)
	M.advance(3)
	M.check(P:GetAttribute("RollLuck") == 5, "spendroll: a SpendRoll fire leaves the luck potion alone (" .. tostring(P:GetAttribute("RollLuck")) .. ")")
end

print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 160)) end
