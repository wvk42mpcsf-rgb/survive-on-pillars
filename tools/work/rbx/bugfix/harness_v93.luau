-- harness_v93.luau [old|new]: v93 gameplay fixes (Nguyen OK'd 5:17 PM Oct 11), on the game's REAL scripts in srvmock.
-- A Infinity Void Pull: stops ~4 studs in front of the user (never past/behind), close targets stay put, no NaN, same speed.
-- B Black Hole: real players are pulled with a BodyVelocity (client-replicated) instead of a server velocity write that
--   network ownership ignores; bots unchanged; no stacking; no slingshot past the orb; cleans up.
-- C Solo round: 1 player, 0 bots, 0 other players = no win / coins / RoundWon; rounds with opponents unchanged.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v93/"
local function src(n) return fs.readFile(B .. n .. "." .. MODE .. ".lua") end
local function plain(n) return fs.readFile(B .. n .. ".lua") end
local function modulesIn(game, list)
	local mods = {}
	for n, s in pairs(list) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = game.ServerScriptService; mods[m] = s end
	return mods
end
local function flat(a, b) return V3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
-- integrate every BodyVelocity on a root (axes with MaxForce > 0)
local function simulate(r, secs, onStep)
	local t, nan, firstVel, maxBV = 0, false, nil, 0
	while t < secs do
		local dt = 0.01
		local n = 0
		for _, c in ipairs(r:GetChildren()) do
			if c.ClassName == "BodyVelocity" then
				n += 1
				local v = c.Velocity
				if v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z then nan = true end
				firstVel = firstVel or v
				if v == v then
					local mf = c.MaxForce
					r.Position = r.Position + V3.new(mf.X > 0 and v.X or 0, mf.Y > 0 and v.Y or 0, mf.Z > 0 and v.Z or 0) * dt
				end
			end
		end
		if n > maxBV then maxBV = n end
		if onStep then onStep() end
		M.advance(dt); t += dt
	end
	return firstVel, nan, maxBV
end

-- A. Void Pull ----------------------------------------------------------------------------------------------------
local function voidWorld(up, tp, tank)
	local game = M.world()
	local ka = M.new("ModuleScript"); ka.Name = "KitAbilities"; ka.Parent = game.ReplicatedStorage
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag"), CombatUtil = plain("CombatUtil") })
	mods[ka] = plain("KitAbilities")
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = game.ServerScriptService; rawset(m, "__stub", t) end
	stub("KitManager", { getKitName = function() return "Infinity" end })
	stub("AirWalk", { isActive = function() return false end, start = function() end, stop = function() end })
	local U = M.player(game, "User", 1, up); U:SetAttribute("InRound", true)
	local V = M.player(game, "Victim", 2, tp); V:SetAttribute("InRound", true)
	if tank then V.Character:SetAttribute("ActiveKit", "Tank"); V:SetAttribute("ActiveKit", "Tank"); V:SetAttribute("CurrentKit", "Tank") end
	local s = M.new("Script"); s.Name = "KitAbilityHandler"; s.Parent = game.ServerScriptService
	M.run(game, src("KitAbilityHandler"), s, mods)
	return game, U, V
end
for _, case in ipairs({ { d = 20 }, { d = 10 }, { d = 6 }, { d = 25.5 }, { d = 3, still = true }, { d = 20, tank = true } }) do
	local up, tp = V3.new(0, 100, 0), V3.new(case.d * 0.8, 100, case.d * 0.6)
	local game, U, V = voidWorld(up, tp, case.tank)
	local r = V.Character.HumanoidRootPart
	local e0 = #M.errors
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(U); M.advance(0.01)
	local v, nan = simulate(r, 1.0)
	local e = r.Position
	local label = "void d=" .. case.d .. (case.tank and " tank" or "")
	M.check(#M.errors == e0, label .. ": no script error")
	M.check(not nan and e == e, label .. ": no NaN")
	local along = V3.new(e.X - up.X, 0, e.Z - up.Z):Dot(V3.new(tp.X - up.X, 0, tp.Z - up.Z).Unit)
	if case.still then
		M.check(flat(e, tp) < 0.01, label .. ": a target already within 4 studs is left where it is (moved " .. string.format("%.2f", flat(e, tp)) .. ")")
	else
		M.check(v ~= nil and V3.new(v.X, 0, v.Z):Dot(V3.new(up.X - tp.X, 0, up.Z - tp.Z)) > 0, label .. ": pulled TOWARD the user")
		M.check(along >= 3.4, label .. ": stops in front of the user, not past/behind (" .. string.format("%.2f", along) .. " studs in front)")
		local want = case.tank and 55 * 0.65 or 55
		local expectEnd = math.max(4, case.d - want * 0.4) -- 4 studs in front, or as far as the old 0.4 s pull reaches
		M.check(flat(e, up) <= expectEnd + 0.8, label .. ": ends next to the user (" .. string.format("%.2f", flat(e, up)) .. ", expected ~" .. string.format("%.1f", expectEnd) .. ")")
		M.check(v ~= nil and math.abs(v.Magnitude - want) < 0.01, label .. ": same pull speed " .. want .. " (" .. string.format("%.2f", v and v.Magnitude or -1) .. ")")
	end
	-- cooldown unchanged (15 s): a second use right away adds nothing
	local n0 = #r:GetChildren()
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(U); M.advance(0.01)
	M.check(#r:GetChildren() == n0, label .. ": cooldown still blocks a second use")
end
do -- far target at the edge of the radius: same 0.4 s / ~22 studs pull as before
	local up, tp = V3.new(0, 100, 0), V3.new(0, 100, 26)
	local game, U, V = voidWorld(up, tp, false)
	local r = V.Character.HumanoidRootPart
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(U); M.advance(0.01)
	simulate(r, 1.0)
	M.check(math.abs(flat(r.Position, tp) - 22) < 0.8, "void d=26: still pulled the full ~22 studs (" .. string.format("%.2f", flat(r.Position, tp)) .. ")")
end
do -- two players on exactly the same spot
	local up = V3.new(5, 100, 5)
	local game, U, V = voidWorld(up, up, false)
	local r = V.Character.HumanoidRootPart
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(U); M.advance(0.01)
	local v, nan = simulate(r, 1.0)
	M.check(not nan and r.Position == r.Position and flat(r.Position, up) < 0.01, "void same spot: no NaN, nobody flung (" .. string.format("%.2f", flat(r.Position, up)) .. ")")
end

-- B. Black Hole ---------------------------------------------------------------------------------------------------
do
	local game = M.world()
	local use = M.new("RemoteEvent"); use.Name = "UseItem"; use.Parent = game.ReplicatedStorage
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag"), CombatUtil = plain("CombatUtil") })
	local H = M.player(game, "Hero", 1, V3.new(0, 100, 0)); H:SetAttribute("InRound", true)
	local tool = M.new("Tool"); tool.Name = "Black Hole"; tool.Parent = H.Backpack
	local V = M.player(game, "Vic", 2, V3.new(0, 103, -30)); V:SetAttribute("InRound", true)
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local bot = M.character("Bot1", V3.new(20, 103, -12), bots); bot:SetAttribute("IsBot", true)
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = game.ServerScriptService
	M.run(game, src("ItemHandler"), ih, mods)
	local orb
	local e0 = #M.errors
	use.OnServerEvent:Fire(H, "BlackHole"); M.advance(0.01)
	for _, c in ipairs(game.Workspace:GetChildren()) do if c.ClassName == "Part" and c.Size == V3.new(3, 3, 3) then orb = c end end
	M.check(orb ~= nil, "blackhole: the orb is placed")
	local r = V.Character.HumanoidRootPart
	local bv = r:FindFirstChildOfClass("BodyVelocity")
	-- the old code wrote AssemblyLinearVelocity from the server; on a client-owned character that write is overwritten
	M.check(bv ~= nil, "blackhole: a real player gets a BodyVelocity pull (client-replicated), not a server velocity write")
	M.check(r.AssemblyLinearVelocity.Magnitude < 0.01, "blackhole: no server-side velocity write on the player's client-owned root")
	if orb and bv then
		local want = (orb.Position - V3.new(0, 103, -30)).Unit * 50
		M.check((bv.Velocity - want).Magnitude < 0.01, "blackhole: same speed 50 straight at the orb")
	end
	local br = bot.HumanoidRootPart
	M.check(br.AssemblyLinearVelocity.Magnitude > 49 and br:FindFirstChildOfClass("BodyVelocity") == nil, "blackhole: bots pulled exactly as before (velocity 50, no BodyVelocity)")
	-- run the 3 s: the player gets pulled to the orb, never more than one pull at once, never shot past the orb
	local passed, minD = false, math.huge
	local startD = orb and (r.Position - orb.Position).Magnitude or 0
	local _, nan, maxBV = simulate(r, 3.6, function()
		if orb and orb.Parent then
			local d = (r.Position - orb.Position).Magnitude
			if d < minD then minD = d end
			if (r.Position - orb.Position):Dot(V3.new(0, 103, -30) - orb.Position) < -0.6 then passed = true end
		end
	end)
	M.check(not nan, "blackhole: no NaN")
	M.check(minD < 2, "blackhole: the player is pulled right into the orb (" .. string.format("%.1f -> %.2f", startD, minD) .. " studs)")
	M.check(not passed, "blackhole: never slingshot past the orb")
	M.check(maxBV <= 1, "blackhole: pulls don't stack (max " .. maxBV .. " at once)")
	M.check(r:FindFirstChildOfClass("BodyVelocity") == nil, "blackhole: nothing left on the player afterwards")
	M.check(#M.errors == e0, "blackhole: no script error")
	-- a shielded/frozen-anchored player is not touched (unchanged)
end
do -- an anchored player (Sloth / freeze) is still left alone
	local game = M.world()
	local use = M.new("RemoteEvent"); use.Name = "UseItem"; use.Parent = game.ReplicatedStorage
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag"), CombatUtil = plain("CombatUtil") })
	local H = M.player(game, "Hero", 1, V3.new(0, 100, 0)); H:SetAttribute("InRound", true)
	local tool = M.new("Tool"); tool.Name = "Black Hole"; tool.Parent = H.Backpack
	local V = M.player(game, "Vic", 2, V3.new(0, 103, -30)); V:SetAttribute("InRound", true)
	V.Character.HumanoidRootPart.Anchored = true
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = game.ServerScriptService
	M.run(game, src("ItemHandler"), ih, mods)
	use.OnServerEvent:Fire(H, "BlackHole"); M.advance(0.5)
	M.check(V.Character.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") == nil, "blackhole: an anchored player is left alone (unchanged)")
end

-- C. Solo round ---------------------------------------------------------------------------------------------------
local SRC = src("RoundSystem")
local function scenario(nBots, twoPlayers, script)
	local game = M.world()
	local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
	for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local log = { wins = 0, coins = 0, won = 0 }
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local botModels = {}
	stub("KitManager", { applyKit = function() end, getKitName = function() return "Kangaroo" end, resetStats = function() end })
	stub("BotManager", { fillEmptyPillars = function()
		for i = 1, nBots do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); botModels[i] = b end
		return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
	stub("ServerUtil", { addWins = function(_, p, n) log.wins += n end, addCoins = function(_, p, n) log.coins += n end, addAttribute = function() end })
	stub("WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
	stub("KnockTag", { getLast = function() return nil end, tag = function() end })
	local acm = M.new("ModuleScript"); acm.Name = "AntiCheat"; acm.Parent = SSS
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	local rw = M.new("BindableEvent"); rw.Name = "RoundWon"; rw.Parent = SSS
	rw.Event:Connect(function() log.won += 1 end)
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	local tool = M.new("Tool"); tool.Name = "Shield"; tool.Parent = items
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 4 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = roblox.CFrame.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	if twoPlayers then M.player(game, "Second", 2, V3.new(0, 482, 0)) end
	local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
	M.run(game, SRC, h, { [acm] = plain("AntiCheat") })
	local rue = RS.RoundUIEvent
	local function fired(action, pat)
		for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == action and (not pat or string.find(tostring(f[2]), pat, 1, true)) then return f end end
	end
	script(game, P, botModels, log, fired)
end
local function stepUntil(sec, every, fn) local t = 0 while t < sec do M.advance(every) t += every if fn and fn() then return t end end return nil end

scenario(0, false, function(game, P, bots, log, fired) -- bots failed to spawn: alone on the arena
	stepUntil(90, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil, "solo: the round still ends normally (" .. tostring(w and w[2]) .. ")")
	M.check(log.wins == 0, "solo: no win given (" .. log.wins .. ")")
	M.check(log.coins == 0, "solo: no win coins (" .. log.coins .. ")")
	M.check(log.won == 0, "solo: no RoundWon (quest step / crown) (" .. log.won .. ")")
	M.check(w ~= nil and string.find(string.upper(tostring(w[2])), "DRAW", 1, true) ~= nil and not string.find(tostring(w[2]), "Hero won", 1, true), "solo: result card says no winner, not 'Hero won'")
	stepUntil(5, 0.5)
	M.check(P:GetAttribute("InRound") == false, "solo: back to the lobby as usual")
	-- and the next round starts again (loop not stuck)
	local n0 = 0 for _, f in ipairs(rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")) do if f[1] == "RoundStart" then n0 += 1 end end
	stepUntil(90, 0.5, function() local n = 0 for _, f in ipairs(rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")) do if f[1] == "RoundStart" then n += 1 end end return n > n0 end)
	local n1 = 0 for _, f in ipairs(rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")) do if f[1] == "RoundStart" then n1 += 1 end end
	M.check(n1 > n0, "solo: the next round still starts")
	M.check(log.wins == 0 and log.coins == 0, "solo: still nothing after the 2nd solo round")
end)
scenario(2, false, function(game, P, bots, log, fired) -- 1 player + bots: unchanged
	stepUntil(90, 0.5, function() return fired("RoundStart") ~= nil end)
	M.advance(1)
	for _, b in ipairs(bots) do if b.Parent then b.Humanoid.Health = 0 end end
	stepUntil(30, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil and string.find(tostring(w[2]), "Hero won", 1, true) ~= nil, "1 player + bots: still wins (" .. tostring(w and w[2]) .. ")")
	M.check(log.wins == 1 and log.coins == 100 and log.won == 1, "1 player + bots: still +1 win, 100 coins, RoundWon")
end)
scenario(0, true, function(game, P, bots, log, fired) -- 2 real players, 0 bots (private server): a real win
	stepUntil(90, 0.5, function() return fired("RoundStart") ~= nil end)
	M.advance(1)
	game.Players.Second.Character.Humanoid.Health = 0
	stepUntil(30, 0.5, function() return fired("Winner") ~= nil end)
	local w = fired("Winner")
	M.check(w ~= nil and string.find(tostring(w[2]), "Hero won", 1, true) ~= nil, "2 players, 0 bots: the survivor still wins (" .. tostring(w and w[2]) .. ")")
	M.check(log.wins == 1 and log.coins == 100, "2 players, 0 bots: still +1 win, 100 coins")
end)

print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
