-- harness_v91.luau [old|new]: v91 gameplay fixes.
-- (1) Necromancer: a charge only from ANOTHER fighter's death in the running round (not lobby resets, not its own death).
-- (2) Magnet Pull: pulls the target TOWARD the user, stops in front of them (never through/past), no NaN on a shared spot.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v91on92/"
local function src(n) return fs.readFile(B .. n .. "." .. MODE .. ".lua") end

-- 1. Necromancer
local function necroWorld(rsFirst)
	local game = M.world()
	local SSS, SS = game.ServerScriptService, game.ServerStorage
	local mods = {}
	for _, n in ipairs({ "CombatUtil", "KnockTag" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = fs.readFile(B .. n .. ".lua") end
	local dt = M.new("Folder"); dt.Name = "DummyTemplates"; dt.Parent = SS
	M.character("Dummy_1", V3.new(0, 0, 0), dt)
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local N = M.player(game, "Necro", 1, V3.new(0, 100, 0)); N:SetAttribute("CurrentKit", "Necromancer")
	local F = M.player(game, "Friend", 2, V3.new(10, 482, 0)); F:SetAttribute("CurrentKit", "Kangaroo")
	-- RoundSystem stand-in: a participant who dies is taken out of the round (InRound = false) by RoundSystem's own Died
	-- handler. rsFirst = that handler runs BEFORE the Necromancer's (the worst order for the fix).
	local function rsHook(p)
		local h = p.Character.Humanoid
		h.Died:Connect(function() if p:GetAttribute("InRound") == true then p:SetAttribute("InRound", false) end end)
	end
	if rsFirst then rsHook(N); rsHook(F) end
	local nc = M.new("Script"); nc.Name = "Necromancer"; nc.Parent = SSS; M.run(game, src("Necromancer"), nc, mods)
	if not rsFirst then rsHook(N); rsHook(F) end
	return game, N, F, nc
end
local function ch(p) return p:GetAttribute("SkeletonCharges") end

do -- friend resets in the LOBBY (not in the round) while the Necro is in a round
	local game, N, F = necroWorld(false)
	N:SetAttribute("InRound", true); F:SetAttribute("InRound", false)
	local c0 = ch(N)
	F.Character.Humanoid.Health = 0; M.advance(0.5)
	M.check(ch(N) == c0, "necro: friend's lobby reset gives NO charge (" .. c0 .. " -> " .. ch(N) .. ")")
	F:LoadCharacter(); M.advance(0.2)
	F.Character.Humanoid.Health = 0; M.advance(0.5)
	M.check(ch(N) == c0, "necro: repeated lobby resets still give nothing (" .. ch(N) .. ")")
end
do -- Necro and friend both in the lobby (no round): reset spam gives nothing
	local game, N, F = necroWorld(false)
	N:SetAttribute("InRound", false); F:SetAttribute("InRound", false)
	local c0 = ch(N)
	for i = 1, 3 do F.Character.Humanoid.Health = 0; M.advance(0.3); F:LoadCharacter(); M.advance(0.3) end
	M.check(ch(N) == c0, "necro: resets outside a round give nothing (" .. ch(N) .. ")")
end
for _, rsFirst in ipairs({ false, true }) do -- a fighter dies IN the round -> +1 (both handler orders)
	local game, N, F = necroWorld(rsFirst)
	N:SetAttribute("InRound", true); F:SetAttribute("InRound", true)
	local c0 = ch(N)
	F.Character.Humanoid.Health = 0; M.advance(0.5)
	M.check(ch(N) == c0 + 1, "necro: a round kill gives +1 (RoundSystem handler first=" .. tostring(rsFirst) .. ", " .. c0 .. " -> " .. ch(N) .. ")")
	-- the eliminated friend then resets in the lobby a few seconds later: nothing
	M.advance(5); F:LoadCharacter(); M.advance(0.2)
	local c1 = ch(N)
	F.Character.Humanoid.Health = 0; M.advance(0.5)
	M.check(ch(N) == c1, "necro: the eliminated friend's later lobby reset gives nothing (" .. c1 .. " -> " .. ch(N) .. ")")
end
do -- the Necromancer's OWN death gives itself nothing
	local game, N, F = necroWorld(false)
	N:SetAttribute("InRound", true)
	local c0 = ch(N)
	N.Character.Humanoid.Health = 0; M.advance(0.5)
	M.check(ch(N) == c0, "necro: its own death gives no charge (" .. c0 .. " -> " .. ch(N) .. ")")
end
do -- bots still count, cap still 8
	local game, N, F, nc = necroWorld(false)
	N:SetAttribute("InRound", true)
	local c0 = ch(N)
	nc.BotEliminated:Fire(); M.advance(0.1)
	M.check(ch(N) == c0 + 1, "necro: a bot going out still gives +1")
	for i = 1, 12 do nc.BotEliminated:Fire() end M.advance(0.1)
	M.check(ch(N) == 8, "necro: cap still 8 (" .. ch(N) .. ")")
end

-- 2. Magnet Pull
local function pullWorld(userPos, targetPos, tank)
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local ue = M.new("RemoteEvent"); ue.Name = "UseItem"; ue.Parent = RS
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local target = nil
	stub("AntiCheat", setmetatable({}, { __index = function() return function() return true end end })) -- every AntiCheat check passes
	stub("KnockTag", { tag = function() end, getLast = function() return nil end })
	stub("CombatUtil", {
		notProtected = function() return true end,
		knockbackScale = function() return tank and 0.65 or 1 end,
		inRadius = function() return {} end,
		nearest = function(pos, excl, maxd) local r = target.HumanoidRootPart if (r.Position - pos).Magnitude <= maxd then return { root = r, hum = target.Humanoid, model = target } end return nil end,
		addShield = function() end, freeze = function() end, setMod = function() end, isProtected = function() return false end,
	})
	local U = M.player(game, "User", 1, userPos); U:SetAttribute("InRound", true)
	local V = M.player(game, "Victim", 2, targetPos); V:SetAttribute("InRound", true)
	target = V.Character
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = SSS; M.run(game, src("ItemHandler"), ih, {})
	return game, U, V, ue
end
-- integrate the BodyVelocity on the target's root (horizontal only while its MaxForce has a horizontal part)
local function simulate(V, secs)
	local r = V.Character.HumanoidRootPart
	local start = r.Position
	local firstVel, nan = nil, false
	local t = 0
	while t < secs do
		local dt = 0.01
		for _, c in ipairs(r:GetChildren()) do
			if c.ClassName == "BodyVelocity" then
				local v = c.Velocity
				if v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z then nan = true end
				firstVel = firstVel or v
				if c.MaxForce.X > 0 and v == v then r.Position = r.Position + V3.new(v.X, 0, v.Z) * dt end
			end
		end
		M.advance(dt); t += dt
	end
	return start, r.Position, firstVel, nan
end
local function flatDist(a, b) return V3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude end
for _, case in ipairs({ { d = 20, tank = false }, { d = 38, tank = false }, { d = 8, tank = false }, { d = 20, tank = true } }) do
	local up, tp = V3.new(0, 100, 0), V3.new(case.d, 100, 6)
	local game, U, V, ue = pullWorld(up, tp, case.tank)
	ue.OnServerEvent:Fire(U, "Pull")
	local s, e, v, nan = simulate(V, 1.5)
	local label = "pull d=" .. case.d .. (case.tank and " tank" or "")
	local toward = v ~= nil and (V3.new(v.X, 0, v.Z):Dot(V3.new(up.X - tp.X, 0, up.Z - tp.Z)) > 0)
	M.check(toward, label .. ": velocity points TOWARD the user (" .. tostring(v) .. ")")
	M.check(not nan, label .. ": no NaN")
	M.check(flatDist(e, up) < flatDist(s, up), label .. ": ends closer to the user (" .. string.format("%.1f -> %.1f", flatDist(s, up), flatDist(e, up)) .. ")")
	-- never past/behind the user: the user->target direction keeps its sign, and the target stops >= 2.5 studs in front (4 minus one 10 ms sim step)
	local along = V3.new(e.X - up.X, 0, e.Z - up.Z):Dot(V3.new(tp.X - up.X, 0, tp.Z - up.Z).Unit)
	M.check(along >= 2.5, label .. ": stops in front of the user, not through/behind (" .. string.format("%.2f", along) .. " studs in front)")
	if not case.tank and case.d <= 38 then M.check(flatDist(e, up) <= 6, label .. ": ends near the user (" .. string.format("%.2f", flatDist(e, up)) .. ")") end
	if case.tank then M.check(v ~= nil and math.abs(V3.new(v.X, 0, v.Z).Magnitude - 70 * 0.65) < 0.01, label .. ": Tank still pulled 35% slower") end
	if not case.tank and case.d == 20 then M.check(v ~= nil and math.abs(V3.new(v.X, 0, v.Z).Magnitude - 70) < 0.01 and math.abs(v.Y - 24.5) < 0.01, label .. ": same speed 70 + same lift 24.5") end
	-- cooldown unchanged: a second use right away does nothing
	local n0 = #V.Character.HumanoidRootPart:GetChildren()
	ue.OnServerEvent:Fire(U, "Pull"); M.advance(0.01)
	M.check(#V.Character.HumanoidRootPart:GetChildren() == n0, label .. ": cooldown still blocks a second use")
end
do -- two players on exactly the same spot: no NaN, no fling
	local up = V3.new(5, 100, 5)
	local game, U, V, ue = pullWorld(up, up, false)
	for i = 1, 20 do
		ue.OnServerEvent:Fire(U, "Pull")
		local s, e, v, nan = simulate(V, 0.8)
		M.check(not nan and e == e and flatDist(e, up) <= 6, "same spot try " .. i .. ": no NaN, stays at the user (" .. string.format("%.2f", flatDist(e, up)) .. ")")
		M.advance(7.1)
		V.Character.HumanoidRootPart.Position = up
	end
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
