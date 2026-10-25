-- harness_v45.luau [old|new]: roll equip only if rarer, Phoenix revive from water kills, crown after respawn, Necro skeletons fight + prune.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3, CF = roblox.Vector3, roblox.CFrame
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n)
	for _, v in ipairs(MODE == "new" and { "v45", "v44", "v43" } or { "v44", "v43" }) do
		if fs.isFile(B .. v .. "/" .. n .. ".lua") then return fs.readFile(B .. v .. "/" .. n .. ".lua") end
	end
	return fs.readFile(B .. "v42src/ServerScriptService." .. n .. ".lua")
end
local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
local RANK = { Kangaroo = 1, Flash = 1, Tank = 1, Swimmer = 2, ["Hot Potato"] = 2, Sloth = 2, Phantom = 3, ["Web Shooter"] = 3, Builderman = 3,
	["Keyboard Warrior"] = 4, Phoenix = 4, Judas = 4, Berserker = 5, Infinity = 5, Necromancer = 5, Seraph = 6, Chronos = 6, Default = 0 }

-- 1. rolls
local function rollWorld(startKit)
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local cur = { k = startKit }
	stub(SSS, "KitManager", { setKit = function(_, p, k) cur.k = k p:SetAttribute("CurrentKit", k) end, getKitName = function() return cur.k end, Kits = {} })
	stub(SSS, "InventoryManager", { hasKit = function() return true end, addKit = function() end })
	local ac = M.new("ModuleScript"); ac.Name = "AntiCheat"; ac.Parent = SSS
	local h = M.new("Script"); h.Name = "KitHandler"; h.Parent = SSS
	M.run(game, src("KitHandler"), h, { [ac] = fs.readFile(B .. "v42src/ServerScriptService.AntiCheat.lua") })
	local P = M.player(game, "P", 1, V3.new(0, 482, 0)); P:SetAttribute("Rolls", 100000)
	local inv = rawget(RS.PerformRoll, "__p").OnServerInvoke
	return function() M.advance(0.5) return inv(P) end, cur, P
end
do
	local roll, cur = rollWorld("Seraph")
	local changed = 0
	for i = 1, 300 do roll() if cur.k ~= "Seraph" then changed += 1 cur.k = "Seraph" end end
	M.check(changed == 0, "Seraph (Celestial) equipped: 300 rolls never replace it (" .. changed .. " replaced)")
	local roll2, cur2 = rollWorld("Swimmer")
	local downgrades, ups = 0, 0
	for i = 1, 300 do local before = RANK[cur2.k] local r = roll2() if RANK[cur2.k] < before then downgrades += 1 end if RANK[cur2.k] > before then ups += 1 end end
	M.check(downgrades == 0 and ups > 0, "Rare equipped: never downgraded, upgraded " .. ups .. " times")
	local roll3, cur3 = rollWorld("Default")
	local r = roll3()
	M.check(cur3.k == r.name and r.equipped == true, "nothing equipped: the first roll equips (" .. tostring(r.name) .. ")")
end

-- 2. Phoenix: WaterDeath + PassiveKits
do
	local game = M.world()
	local SSS = game.ServerScriptService
	local mods = {}
	for _, n in ipairs({ "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n) end
	stub(SSS, "WaterImmune", { trySurvive = function() return false end })
	local rue = M.new("RemoteEvent"); rue.Name = "RoundUIEvent"; rue.Parent = game.ReplicatedStorage
	local P = M.player(game, "Phx", 1, V3.new(50, 105, 0)); P:SetAttribute("InRound", true); P:SetAttribute("CurrentKit", "Phoenix")
	local pk = M.new("Script"); pk.Name = "PassiveKits"; pk.Parent = SSS; M.run(game, src("PassiveKits"), pk, mods)
	local wd = M.new("Script"); wd.Name = "WaterDeath"; wd.Parent = SSS; M.run(game, src("WaterDeath"), wd, mods)
	local hum, root = P.Character.Humanoid, P.Character.HumanoidRootPart
	hum.FloorMaterial = roblox.Enum.Material.Plastic
	game.RunService.Heartbeat:Fire(0.03)
	hum.FloorMaterial = roblox.Enum.Material.Air
	root.Position = V3.new(60, 0.5, 0) -- fell off into the water (Y < 1), never reached -3
	game.RunService.Heartbeat:Fire(0.03)
	M.advance(0.3)
	M.check(hum.Health > 0 and root.Position.Y > 100 and not P:GetAttribute("Drowning"), "Phoenix in the water: revived back onto its pillar (Y " .. math.floor(root.Position.Y) .. ")")
	root.Position = V3.new(60, 0.5, 0)
	M.advance(0.3)
	M.check(P:GetAttribute("Drowning") == true, "second time in the same round: drowns (once per round)")
end

-- 3. Phoenix in the rising water (RoundSystem path): reuse the round harness world
do
	local okR = pcall(function() end)
end

-- 4. crown after the un-morph respawn
do
	local game = M.world()
	local SSS = game.ServerScriptService
	local rw = M.new("BindableEvent"); rw.Name = "RoundWon"; rw.Parent = SSS
	local P = M.player(game, "W", 1, V3.new(0, 10, 0))
	local head = M.new("Part"); head.Name = "Head"; head.Parent = P.Character
	local wc = M.new("Script"); wc.Name = "WinnerCrown"; wc.Parent = SSS; M.run(game, src("WinnerCrown"), wc, {})
	rw:Fire(P)
	M.check(head:FindFirstChild("Crown") ~= nil, "crown on the winner")
	M.advance(0.2)
	-- un-morph: brand-new body with a head
	local c = M.character("W", V3.new(0, 482, 0), game.Workspace)
	local h2 = M.new("Part"); h2.Name = "Head"; h2.Parent = c
	P.Character:Destroy(); P.Character = c; P.CharacterAdded:Fire(c)
	M.advance(0.1)
	M.check(h2:FindFirstChild("Crown") ~= nil, "Kangaroo/Tank winner's new body gets the crown back")
	M.advance(9)
	M.check(h2:FindFirstChild("Crown") == nil, "crown still expires after 8 s")
end

-- 5. Necromancer: skeletons fight (knock a nearby bot, not the owner) + prune
do
	local game = M.world()
	local SSS, SS = game.ServerScriptService, game.ServerStorage
	local mods = {}
	for _, n in ipairs({ "CombatUtil", "KnockTag" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n) end
	local dt = M.new("Folder"); dt.Name = "DummyTemplates"; dt.Parent = SS
	local tpl = M.character("Dummy_1", V3.new(0, 0, 0), dt)
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local P = M.player(game, "Necro", 1, V3.new(0, 10, 0)); P:SetAttribute("InRound", true); P:SetAttribute("CurrentKit", "Necromancer")
	local bot = M.character("Bot1", V3.new(20, 10, 0), bots)
	local nc = M.new("Script"); nc.Name = "Necromancer"; nc.Parent = SSS; M.run(game, src("Necromancer"), nc, mods)
	P:SetAttribute("SkeletonCharges", 30)
	local raise = nc.RaiseSkeleton
	M.check(raise:Invoke(P) == true, "raise a skeleton")
	local hits, ownerHit = 0, false
	for i = 1, 8 do M.advance(0.5)
		if bot.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") then hits += 1 end
		if P.Character.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") then ownerHit = true end
	end
	M.check(hits > 0, "the skeleton chases and knocks back a bot 20 studs away")
	M.check(not ownerHit, "it never hits its owner")
	M.check(bot:GetAttribute("LastKnocker") == 1, "knock credit goes to the Necromancer")
	-- prune: raise up to the cap, kill them all, raise again
	for i = 1, 12 do raise:Invoke(P) end
	for _, m in ipairs(game.Workspace:GetChildren()) do if m.Name == "Skeleton" then m.Humanoid.Health = 0 end end
	M.advance(0.6)
	M.check(raise:Invoke(P) == true, "after the skeletons die, Raise Dead works again (dead ones pruned from the cap)")
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
