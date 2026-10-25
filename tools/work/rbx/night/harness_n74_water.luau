-- harness_v68.luau [new|old]: v68 crash-proofing. The REAL RoundSystem / WaterDeath / PotionManager in srvmock.
-- Injects errors inside a round (frozen countdown, mid-round, water/timer thread) and checks the server recovers:
-- players unfrozen + back in the lobby, and the NEXT round still starts and ends with a winner.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("../bugfix/srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local NN = "/home/user/tab/work/rbx/night/"
local function src(n) return MODE == "new" and fs.readFile(NN .. "v74/new/" .. n .. ".lua") or fs.readFile(NN .. "v74/old/" .. n .. ".lua") end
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


scenario("rise", function() return false end, function(game, P, bots, log, count, starts)
	stepUntil(60, 0.25, function() return count("RoundStart") >= 1 end)
	if bots[2] and bots[2].Parent then bots[2].Humanoid.Health = 0 end
	local ok = stepUntil(420, 0.1, function()
		if bots[1] and bots[1].Parent then hold(bots[1], 300) end
		if P.Character then hold(P.Character, 300) end
		return count("Winner") >= 1
	end)
	local fired = rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")
	local n, vals, last, maxv = 0, {}, nil, -1
	for _, f in ipairs(fired) do if f[1] == "WaterLevel" then n += 1 vals[f[2]] = true last = f[2] maxv = math.max(maxv, f[2]) end end
	local distinct = 0 for _ in pairs(vals) do distinct += 1 end
	print(MODE, "WaterLevel events per rise:", n, "distinct values:", distinct, "max", maxv, "round ended", ok)
	M.check(ok ~= nil, "round ended (draw/winner) after the rise")
	M.check(maxv >= 99, "water bar reaches the top (" .. maxv .. ")")
	if MODE == "new" then M.check(n <= 260, "<= 260 WaterLevel events per rise (" .. n .. ")") M.check(distinct >= 95, "every percent still sent (" .. distinct .. ")") end
end)
print(MODE, "FAILS", M.fails, "ERRORS", #M.errors)
