-- harness_v43_round.luau [old|new]: the REAL RoundSystem in srvmock with stubbed modules. Proves the v42 hang (2 survivors above the
-- risen water = no round end) and the v43 fix (water keeps killing after the rise; DRAW 30 s after the rise; no winner rewards).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local SRC0 = MODE == "new" and fs.readFile(B .. "v43/RoundSystem.lua") or MODE == "v45" and fs.readFile(B .. "v45/RoundSystem.lua") or MODE == "v47" and fs.readFile(B .. "v47/RoundSystem.lua") or fs.readFile(B .. "v42src/ServerScriptService.RoundSystem.lua")

local SRC = MODE == "new" and fs.readFile(B .. "v90/RoundSystem.new.lua") or fs.readFile(B .. "v90/RoundSystem.old.lua")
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
	if name == "skip" or name == "reset" or name == "leave" or name == "noplace" or name == "lcthrow" then local Q = M.player(game, "Second", 2, V3.new(0, 482, 0)) end
	if MODE == "v45" or MODE == "v47" then local pk = M.new("Script"); pk.Name = "PassiveKits"; pk.Parent = SSS; M.run(game, fs.readFile(B .. "v45/PassiveKits.lua"), pk, {}) end
	local Qx = game.Players:FindFirstChild("Second")
	if Qx and name == "noplace" then Qx.Character:Destroy(); Qx.Character = nil; function Qx:LoadCharacter() end end
	if Qx and name == "lcthrow" then Qx.Character:Destroy(); Qx.Character = nil; function Qx:LoadCharacter() Qx.Parent = nil; game.Players.PlayerRemoving:Fire(Qx); error("LoadCharacter can only be called when Player is in the world") end end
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


for _, mode in ipairs({ "reset", "leave" }) do
scenario(mode, function(game, P, bots, log, fired, clear)
	local Q = game.Players:FindFirstChild("Second")
	local function exact(a, v) for _, f in ipairs(rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")) do if f[1] == a and f[2] == v then return f end end end
	stepUntil(60, 0.25, function() return exact("Countdown", "3") ~= nil end)
	M.check(P:GetAttribute("RoundFrozen") == true, mode .. ": frozen flag set during the countdown")
	if mode == "reset" then
		Q.Character.Humanoid.Health = 0
		M.advance(0.1)
		Q:LoadCharacter()
	else
		Q.Parent = nil
		game.Players.PlayerRemoving:Fire(Q)
	end
	stepUntil(10, 0.5, function() return fired("RoundStart") ~= nil end)
	M.check(P:GetAttribute("RoundFrozen") == nil, mode .. ": frozen flag cleared at GO")
	M.advance(1)
	for _, b in ipairs(bots) do if b.Parent then b.Humanoid.Health = 0 end end
	local t = stepUntil(30, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil and string.find(tostring(w[2]), "Hero won", 1, true) ~= nil, mode .. ": the real survivor wins (" .. tostring(w and w[2]) .. ")")
	M.check(log.wins == 1, mode .. ": win credited")
	stepUntil(5, 0.5)
	M.check(P:GetAttribute("RoundFrozen") == nil and P:GetAttribute("InRound") == false, mode .. ": round-end reset")
end)
end

for _, mode in ipairs({ "noplace", "lcthrow" }) do
scenario(mode, function(game, P, bots, log, fired, clear)
	stepUntil(80, 0.5, function() return fired("RoundStart") ~= nil end)
	M.check(fired("RoundStart") ~= nil, mode .. ": round started")
	M.advance(1)
	for _, b in ipairs(bots) do if b.Parent then b.Humanoid.Health = 0 end end
	stepUntil(30, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil and string.find(tostring(w[2]), "Hero won", 1, true) ~= nil, mode .. ": the real survivor wins (" .. tostring(w and w[2]) .. ")")
	M.check(log.wins == 1, mode .. ": win credited")
end)
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
