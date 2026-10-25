-- harness_v67.luau [old|new]: Tank 0.65x knockback (items, abilities, black hole, skeletons); Swimmer 5 s water; Necro charge on bot KO + player KO, once.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local CF = roblox.CFrame
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v67/"
local function src(n)
	if MODE == "new" and fs.isFile("/tmp/src68/" .. n .. ".lua") then return fs.readFile("/tmp/src68/" .. n .. ".lua") end
	if fs.isFile(B .. "old/" .. n .. ".lua") then return fs.readFile(B .. "old/" .. n .. ".lua") end
	return fs.readFile("/tmp/src66/" .. n .. ".lua")
end
local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
local function bvMag(root) local bv = root:FindFirstChildOfClass("BodyVelocity") return bv and bv.Velocity.Magnitude or 0 end
local function near(a, b) return math.abs(a - b) < 0.02 end

-- ===== 1) TANK: items =====
do
	local game = M.world()
	local RS, SSS, WS = game.ReplicatedStorage, game.ServerScriptService, game.Workspace
	for _, n in ipairs({ "UseItem", "ItemCooldown", "ItemUsed", "RoundUIEvent" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src("ServerScriptService." .. n) end
	local bbm = M.new("ModuleScript"); bbm.Name = "BotBackpack"; bbm.Parent = SSS; mods[bbm] = src("ServerScriptService.BotBackpack")
	local A = M.player(game, "Attacker", 1, V3.new(0, 103, 0)); A:SetAttribute("InRound", true)
	local T = M.player(game, "TankGuy", 2, V3.new(10, 103, 0)); T:SetAttribute("InRound", true); T:SetAttribute("CurrentKit", "Tank")
	local N = M.player(game, "Normal", 3, V3.new(-10, 103, 0)); N:SetAttribute("InRound", true); N:SetAttribute("CurrentKit", "Flash")
	local bm = M.character("Bot_1", V3.new(0, 103, 10), bots); bm:SetAttribute("IsBot", true)
	local h = M.new("Script"); h.Name = "ItemHandler"; h.Parent = SSS
	M.run(game, src("ServerScriptService.ItemHandler"), h, mods)
	local t = M.new("Tool"); t.Name = "Wind Blower"; t.Parent = A.Backpack
	RS.UseItem.OnServerEvent:Fire(A, "WindBlower")
	M.advance(0.05)
	local vt, vn, vb = bvMag(T.Character.HumanoidRootPart), bvMag(N.Character.HumanoidRootPart), bvMag(bm.HumanoidRootPart)
	M.check(vn > 0 and vb > 0, "wind blower knocks the normal player and the bot (" .. math.floor(vn) .. ")")
	M.check(vn > 0 and near(vt / vn, 0.65), string.format("wind blower: Tank gets 0.65x knockback (%.3f)", vn > 0 and vt / vn or 0))
	M.check(near(vb, vn), "bots (no kit) get the full knockback")
	-- black hole pull (velocity set directly)
	M.advance(1)
	for _, p in ipairs({ T, N }) do p.Character.HumanoidRootPart.AssemblyLinearVelocity = V3.new() end
	A.Character.HumanoidRootPart.CFrame = CF.new(0, 103, 0)
	T.Character.HumanoidRootPart.Position = V3.new(10, 106, -12); N.Character.HumanoidRootPart.Position = V3.new(-10, 106, -12)
	local bh = M.new("Tool"); bh.Name = "Black Hole"; bh.Parent = A.Backpack
	RS.UseItem.OnServerEvent:Fire(A, "BlackHole")
	M.advance(0.1)
	local at = T.Character.HumanoidRootPart.AssemblyLinearVelocity.Magnitude
	local an = N.Character.HumanoidRootPart.AssemblyLinearVelocity.Magnitude
	M.check(an > 0 and near(at / an, 0.65), string.format("black hole pull: Tank 0.65x (%.3f)", an > 0 and at / an or 0))
	M.advance(4)
end

-- ===== 2) TANK: kit abilities (Ground Pound knock, pull) =====
for _, kind in ipairs({ "knock", "pull" }) do
	local game = M.world()
	local RS, SSS, WS = game.ReplicatedStorage, game.ServerScriptService, game.Workspace
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src("ServerScriptService." .. n) end
	local kitOf = {}
	stub(SSS, "KitManager", { getKitName = function(_, p) return kitOf[p] end })
	stub(RS, "KitAbilities", { Caster = { kind = kind, cooldown = 10, radius = 30, power = 70 } })
	stub(SSS, "AirWalk", { isActive = function() return false end })
	local A = M.player(game, "Caster", 1, V3.new(0, 103, 0)); A:SetAttribute("InRound", true); kitOf[A] = "Caster"
	local T = M.player(game, "TankGuy", 2, V3.new(10, 103, 0)); T:SetAttribute("InRound", true); T:SetAttribute("CurrentKit", "Tank")
	local N = M.player(game, "Normal", 3, V3.new(-10, 103, 0)); N:SetAttribute("InRound", true)
	local h2 = M.new("Script"); h2.Name = "KitAbilityHandler"; h2.Parent = SSS; M.run(game, src("ServerScriptService.KitAbilityHandler"), h2, mods)
	RS.UseKitAbility.OnServerEvent:Fire(A) M.advance(0.05)
	local vt, vn = bvMag(T.Character.HumanoidRootPart), bvMag(N.Character.HumanoidRootPart)
	M.check(vn > 0 and near(vt / vn, 0.65), string.format("kit ability '%s': Tank 0.65x (%.3f)", kind, vn > 0 and vt / vn or 0))
	M.advance(1)
end

-- ===== 3) TANK: every BodyVelocity/velocity applied to someone else is scaled (static) =====
do
	local okIH = select(2, src("ServerScriptService.ItemHandler"):gsub("knockbackScale", "")) >= 3
	local okNe = src("ServerScriptService.Necromancer"):find("knockbackScale%(enemy.model%)") ~= nil
	M.check(okIH, "ItemHandler: knockback(), bounce trap, black hole use the Tank scale")
	M.check(okNe, "Necromancer skeleton hits use the Tank scale")
	local cu = src("ServerScriptService.CombatUtil")
	M.check(cu:find("TANK_KNOCKBACK = 0.65") ~= nil, "one helper, 0.65")
end

-- ===== 4) SWIMMER: 5 s in water =====
do
	local game = M.world()
	local SSS = game.ServerScriptService
	local m = M.new("ModuleScript"); m.Name = "WaterImmune"; m.Parent = SSS
	local _, req = M.run(game, "return 1", M.new("Script"), { [m] = src("ServerScriptService.WaterImmune") })
	local WI = req(m)
	local P = M.player(game, "Swim", 1, V3.new(0, 10, 0))
	WI:resetForRound(P, "Swimmer")
	local t = 0
	while WI:trySurvive(P, 0.1) do t += 0.1 if t > 20 then break end end
	M.check(math.abs(t - 5) < 0.15, string.format("Swimmer survives %.1f s in water (want 5)", t))
	local Q = M.player(game, "Other", 2, V3.new(0, 10, 0))
	WI:resetForRound(Q, "Flash")
	M.check(WI:trySurvive(Q, 0.1) == false, "non-Swimmer still gets no water time")
	local ui = src("StarterPlayer.StarterPlayerScripts.KitAbilityUI")
	M.check(ui:find("local meterMax = 5") ~= nil, "water bar UI scaled to 5 s")
end

-- ===== 5) NECRO: charge on bot KO + player KO (real RoundSystem) =====
do
	local game = M.world()
	local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
	for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset", "DailyQuestUpdate", "ClaimDailyQuest" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local coins = {}
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local botModels = {}
	stub(SSS, "KitManager", { applyKit = function() end, getKitName = function() return "Kangaroo" end, resetStats = function() end })
	stub(SSS, "BotManager", { fillEmptyPillars = function()
		for i = 1, 3 do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); b:SetAttribute("IsBot", true); botModels[i] = b end
		return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
	stub(SSS, "ServerUtil", { addWins = function() end, addCoins = function(_, p, n) coins[p] = (coins[p] or 0) + n end, addAttribute = function() end, getCoins = function() return 0 end })
	stub(SSS, "WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
	stub(SSS, "AntiCheat", { isSane = function() return true end, rateLimit = function() return true end, ownsTool = function() return true end })
	local mods = {}
	for _, n in ipairs({ "KnockTag", "ItemCap", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src("ServerScriptService." .. n) end
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	local dt = M.new("Folder"); dt.Name = "DummyTemplates"; dt.Parent = SS
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 5 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = CF.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local P = M.player(game, "Necro", 1, V3.new(0, 482, 0))
	local Q = M.player(game, "Second", 2, V3.new(0, 482, 0))
	local R = M.player(game, "Third", 3, V3.new(0, 482, 0))
	for _, n in ipairs({ "CoinHandler", "StatsTracker", "DailyQuestManager", "Necromancer" }) do
		local s = M.new("Script"); s.Name = n; s.Parent = SSS; M.run(game, src("ServerScriptService." .. n), s, mods)
	end
	local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
	M.run(game, src("ServerScriptService.RoundSystem"), h, mods)
	local KT = nil
	for m, _ in pairs(mods) do if m.Name == "KnockTag" then KT = m end end
	local _, req = M.run(game, "return 1", M.new("Script"), mods)
	local KnockTag = req(KT)
	local rue = RS.RoundUIEvent
	local function fired(action) for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == action then return f end end end
	local t = 0
	while t < 90 and not fired("RoundStart") do M.advance(0.5) t += 0.5 end
	M.check(fired("RoundStart") ~= nil, "round started")
	P:SetAttribute("CurrentKit", "Necromancer"); P:SetAttribute("SkeletonCharges", 2)
	M.check(P:GetAttribute("InRound") == true, "necro is in the round")
	local c0 = P:GetAttribute("SkeletonCharges")
	local e0 = P:GetAttribute("Eliminations") or 0
	-- Necro knocks Bot1 off; it dies (fired twice to try a double count)
	KnockTag:tag(botModels[1], P)
	M.advance(0.5)
	botModels[1].Humanoid.Health = 0
	botModels[1].Humanoid.Died:Fire()
	M.advance(0.5)
	botModels[1].Humanoid.Died:Fire()
	M.advance(0.5)
	local c1 = P:GetAttribute("SkeletonCharges")
	M.check(c1 - c0 == 1, "bot KO: Necromancer +1 skeleton charge exactly (" .. tostring(c1 - c0) .. ")")
	M.check((P:GetAttribute("Eliminations") or 0) - e0 == 1, "bot KO: v60 credit still +1 elim")
	M.check(botModels[2]:GetAttribute("SkeletonCharges") == nil, "bots get no charges (no kits)")
	-- a real player is knocked off and dies
	KnockTag:tag(Q.Character, P)
	Q.Character.Humanoid.Health = 0 -- (the mock fires Died once on Health 0, like Roblox)
	M.advance(0.5)
	local c2 = P:GetAttribute("SkeletonCharges")
	M.check(c2 - c1 == 1, "player KO: Necromancer +1 skeleton charge (" .. tostring(c2 - c1) .. ")")
	-- cap
	P:SetAttribute("SkeletonCharges", 8)
	KnockTag:tag(botModels[2], P)
	botModels[2].Humanoid.Health = 0
	botModels[2].Humanoid.Died:Fire()
	M.advance(0.5)
	M.check(P:GetAttribute("SkeletonCharges") == 8, "still capped at 8")
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 220)) end
