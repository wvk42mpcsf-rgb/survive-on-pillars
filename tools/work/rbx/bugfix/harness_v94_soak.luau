-- harness_v94_soak.luau: run the REAL RoundSystem (current TEST source) for many rounds in srvmock and watch for growth:
-- Workspace instances, total live signal connections, player attributes. 1 real player + 2 bots per round.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local B = "/home/user/tab/work/rbx/bugfix/"
local SRC = fs.readFile(process.args[1] or "/home/user/tab/tasks/6bc11f95-6169-46dc-8583-4d7cab8ca574/w/src/ServerScriptService.RoundSystem.lua")
local ROUNDS = tonumber(process.args[2] or "15")
local game = M.world()
local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
local log = { wins = 0 }
local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
local botModels = {}
stub("KitManager", { applyKit = function() end, getKitName = function() return "Kangaroo" end, resetStats = function() end })
stub("BotManager", { fillEmptyPillars = function()
	for _, b in ipairs(bots:GetChildren()) do b:Destroy() end
	table.clear(botModels)
	for i = 1, 2 do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); botModels[i] = b end
	return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
stub("ServerUtil", { addWins = function(_, p, n) log.wins += n end, addCoins = function() end, addAttribute = function() end })
stub("WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
stub("KnockTag", { getLast = function() return nil end, tag = function() end })
local acm = M.new("ModuleScript"); acm.Name = "AntiCheat"; acm.Parent = SSS
local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
local tool = M.new("Tool"); tool.Name = "Shield"; tool.Parent = items
local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
for i = 1, 4 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = roblox.CFrame.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
M.run(game, SRC, h, { [acm] = fs.readFile(B .. "v42src/ServerScriptService.AntiCheat.lua") })
local rue = RS.RoundUIEvent
local function fired(action) for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == action then return f end end end
local function stepUntil(sec, every, fn) local t = 0 while t < sec do M.advance(every) t += every if fn and fn() then return t end end return nil end
local function countConns()
	local n = 0
	local seen = {}
	local function sig(s) if type(s) == "table" and s.fns and not seen[s] then seen[s] = true n += #s.fns end end
	local function walk(o)
		for _, v in pairs(rawget(o, "__p")) do sig(v) end
		for _, v in pairs(rawget(o, "__attrSig")) do sig(v) end
		for _, v in pairs(rawget(o, "__propSig")) do sig(v) end
		for _, c in ipairs(rawget(o, "__children")) do walk(c) end
	end
	walk(game)
	return n
end
local function nattrs(o) local n = 0 for _ in pairs(o:GetAttributes()) do n += 1 end return n end
local first, last
for r = 1, ROUNDS do
	table.clear(rawget(rue, "__fired"))
	stepUntil(120, 0.5, function() return fired("RoundStart") ~= nil end)
	M.advance(2)
	for _, b in ipairs(botModels) do if b.Parent and b.Humanoid.Health > 0 then b.Humanoid.Health = 0 end end
	stepUntil(40, 0.5, function() return fired("Winner") ~= nil end)
	stepUntil(15, 0.5)
	local snap = { ws = #WS:GetDescendants(), conns = countConns(), pattrs = nattrs(P), sss = #SSS:GetDescendants(), rs = #RS:GetDescendants(), wins = log.wins, started = fired("RoundStart") ~= nil }
	print(string.format("round %d: started=%s wins=%d ws=%d conns=%d playerAttrs=%d sss=%d rs=%d", r, tostring(snap.started), snap.wins, snap.ws, snap.conns, snap.pattrs, snap.sss, snap.rs))
	if r == 3 then first = snap end
	last = snap
end
M.check(last.wins >= ROUNDS - 1, "every round finished with a winner (" .. last.wins .. "/" .. ROUNDS .. ")")
M.check(last.ws <= first.ws, "workspace instance count flat from round 3 to " .. ROUNDS .. " (" .. first.ws .. " -> " .. last.ws .. ")")
M.check(last.conns <= first.conns, "live connections flat from round 3 to " .. ROUNDS .. " (" .. first.conns .. " -> " .. last.conns .. ")")
M.check(last.sss <= first.sss and last.rs <= first.rs, "SSS/RS instance counts flat")
print("soak fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
