-- harness_v44.luau [old|new]: cooldown refund + toast, one speed system, Shield/Fortify/Sloth immunity. Real scripts in srvmock.
-- old = the v43 sources (published), new = v44.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n)
	for _, v in ipairs(MODE == "new" and { "v44", "v43" } or { "v43" }) do
		if fs.isFile(B .. v .. "/" .. n .. ".lua") then return fs.readFile(B .. v .. "/" .. n .. ".lua") end
	end
	return fs.readFile(B .. "v42src/ServerScriptService." .. n .. ".lua")
end
local TOOLS = { WindBlower = "Wind Blower", FreezeGun = "Freeze Gun", SpeedBoost = "Speed Boost", Pull = "Magnet Pull", Swap = "Swapper", Shield = "Shield" }
local KITS = {
	Flash = { kind = "speed", cooldown = 8, power = 60, duration = 3 },
	Chronos = { kind = "slow", cooldown = 10, radius = 20, duration = 3 },
	Judas = { kind = "judas", cooldown = 12, radius = 60 },
	Builderman = { kind = "shield", cooldown = 12, duration = 4 },
	Sloth = { kind = "sloth", cooldown = 15, duration = 10 },
	Knock = { kind = "knock", cooldown = 5, radius = 18 },
	Necro = { kind = "raise", cooldown = 10 },
}
-- one world: players with kits, the ItemHandler + KitAbilityHandler running
local function world()
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do
		local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n)
	end
	local kitOf = {}
	local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
	stub(SSS, "KitManager", { getKitName = function(_, p) return kitOf[p] end })
	stub(RS, "KitAbilities", KITS)
	stub(SSS, "AirWalk", { isActive = function() return false end })
	local ue = M.new("RemoteEvent"); ue.Name = "UseItem"; ue.Parent = RS
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local W = { game = game, kitOf = kitOf, bots = bots, ue = ue, mods = mods }
	function W.player(name, uid, pos, kit, tools)
		local p = M.player(game, name, uid, pos); p:SetAttribute("InRound", true); kitOf[p] = kit
		for _, t in ipairs(tools or {}) do local tl = M.new("Tool"); tl.Name = TOOLS[t]; tl.Parent = p.Backpack end
		return p
	end
	function W.start()
		local h1 = M.new("Script"); h1.Name = "ItemHandler"; h1.Parent = SSS; M.run(game, src("ItemHandler"), h1, mods)
		local h2 = M.new("Script"); h2.Name = "KitAbilityHandler"; h2.Parent = SSS; M.run(game, src("KitAbilityHandler"), h2, mods)
		W.ab = RS.UseKitAbility; W.icd = RS.ItemCooldown
	end
	function W.ability(p) W.ab.OnServerEvent:Fire(p) M.advance(0.01) end
	function W.item(p, id) ue.OnServerEvent:Fire(p, id) M.advance(0.01) end
	function W.lastClient(remote, p) local f = rawget(remote, "__fired") for i = #f, 1, -1 do if f[i].plr == p then return f[i] end end end
	return W
end
local function hum(p) return p.Character.Humanoid end
local function root(p) return p.Character.HumanoidRootPart end
local function hasBV(model) return model.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil end

-- 1. Flash dash, then a Chronos slow during it -> back to 16 afterwards (v42/v43: stuck at 76)
do
	local W = world()
	local F = W.player("Flash", 1, V3.new(0, 10, 0), "Flash")
	local C = W.player("Chronos", 2, V3.new(10, 10, 0), "Chronos")
	W.start()
	W.ability(F); M.check(hum(F).WalkSpeed == 76, "Flash dash: 16 -> 76")
	M.advance(1); W.ability(C)
	M.check(math.abs(hum(F).WalkSpeed - 76 * 0.4) < 0.01, "Chronos slow during the dash: 76 x 0.4 = " .. hum(F).WalkSpeed)
	M.advance(2.2); M.check(math.abs(hum(F).WalkSpeed - 6.4) < 0.01, "dash ends first: slowed base 16 x 0.4 = 6.4 (" .. hum(F).WalkSpeed .. ")")
	M.advance(1.5); M.check(hum(F).WalkSpeed == 16, "slow ends: back to 16, not stuck fast (" .. hum(F).WalkSpeed .. ")")
end
-- 2. two Freeze Guns on one player -> unfrozen 2 s after the FIRST, speed restored (v43: 0 for the round)
do
	local W = world()
	local A = W.player("A", 1, V3.new(0, 10, 0), "Knock", { "FreezeGun" })
	local Bp = W.player("B", 2, V3.new(20, 10, 0), "Knock", { "FreezeGun" })
	local T = W.player("T", 3, V3.new(10, 10, 0), "Knock")
	W.start()
	W.item(A, "FreezeGun"); M.check(hum(T).WalkSpeed == 0 and root(T).Anchored, "1st freeze: frozen")
	M.advance(1); W.item(Bp, "FreezeGun")
	M.advance(1.1); M.check(not root(T).Anchored and hum(T).WalkSpeed == 16, "2nd freeze can't extend or save 0: free after 2 s at 16 (" .. hum(T).WalkSpeed .. ")")
	M.advance(5); M.check(hum(T).WalkSpeed == 16 and not root(T).Anchored, "still 16 later")
end
-- 3. Speed Boost + Chronos slow + expiry order
do
	local W = world()
	local A = W.player("A", 1, V3.new(0, 10, 0), "Knock", { "SpeedBoost" })
	local C = W.player("C", 2, V3.new(10, 10, 0), "Chronos")
	W.start()
	W.ability(C); M.advance(0.5); W.item(A, "SpeedBoost")
	M.check(math.abs(hum(A).WalkSpeed - 56 * 0.4) < 0.01, "boost while slowed: (16+40) x 0.4 (" .. hum(A).WalkSpeed .. ")")
	M.advance(5); M.check(hum(A).WalkSpeed == 16, "both expire: 16 (" .. hum(A).WalkSpeed .. ")")
end
-- 4. Shield item / Fortify / Sloth: immune to knockback, pull, swap, freeze, slow and Judas
for _, how in ipairs({ "Shield item", "Builderman Fortify", "Sloth hibernation" }) do
	local W = world()
	local kit = how == "Builderman Fortify" and "Builderman" or how == "Sloth hibernation" and "Sloth" or "Knock"
	local S = W.player("S", 1, V3.new(0, 10, 0), kit, { "Shield" })
	local A = W.player("A", 2, V3.new(8, 10, 0), "Knock", { "WindBlower", "FreezeGun", "Pull", "Swap" })
	local C = W.player("C", 3, V3.new(-8, 10, 0), "Chronos")
	local J = W.player("J", 4, V3.new(0, 10, 30), "Judas")
	local bot = M.character("Bot1", V3.new(0, 10, 50), W.bots)
	W.start()
	if how == "Shield item" then W.item(S, "Shield") else W.ability(S) end
	local base = hum(S).WalkSpeed
	W.item(A, "WindBlower"); M.check(not hasBV(S.Character), how .. ": no knockback")
	W.item(A, "Pull"); M.check(not hasBV(S.Character), how .. ": no pull")
	local before = root(A).Position
	W.item(A, "Swap"); M.check((root(S).Position - V3.new(0, 10, 0)).Magnitude < 0.01, how .. ": no swap")
	W.item(A, "FreezeGun"); M.check(hum(S).WalkSpeed == base, how .. ": no freeze")
	W.ability(C); M.check(hum(S).WalkSpeed == base, how .. ": no slow")
	W.ability(J); M.check((root(J).Position - root(S).Position).Magnitude > 10, how .. ": Judas skips them (goes for someone else)")
end
-- 5. Judas: no one in range -> cooldown refunded + "No target in range!"; usable again at once
do
	local W = world()
	local J = W.player("J", 1, V3.new(0, 10, 0), "Judas")
	local far = W.player("Far", 2, V3.new(200, 10, 0), "Knock")
	W.start()
	W.ability(J)
	local f = W.lastClient(W.ab, J)
	M.check(f and f[2] == 0 and f[3] == "No target in range!", "Judas, nobody in range: refund (0) + toast (" .. tostring(f and f[2]) .. ", " .. tostring(f and f[3]) .. ")")
	root(far).Position = V3.new(30, 10, 0)
	M.advance(0.5); W.ability(J)
	M.check((root(J).Position - V3.new(30, 10, 3.5)).Magnitude < 0.6, "...and works right away once someone is in range")
	f = W.lastClient(W.ab, J); M.check(f and f[2] == 12, "successful use starts the full cooldown")
end
-- 6. Necro out of charges -> refund
do
	local W = world()
	local N = W.player("N", 1, V3.new(0, 10, 0), "Necro")
	local necro = M.new("Script"); necro.Name = "Necromancer"; necro.Parent = W.game.ServerScriptService
	local bf = M.new("BindableFunction"); bf.Name = "RaiseSkeleton"; bf.Parent = necro; bf.OnInvoke = function() return false end
	W.start(); W.ability(N)
	local f = W.lastClient(W.ab, N); M.check(f and f[2] == 0 and type(f[3]) == "string", "Necro raise fails: refund + toast")
end
-- 7. item with nothing to hit -> refund
do
	local W = world()
	local A = W.player("A", 1, V3.new(0, 10, 0), "Knock", { "FreezeGun" })
	W.start(); W.item(A, "FreezeGun")
	local f = W.lastClient(W.icd, A); M.check(f and f[1] == "FreezeGun" and f[2] == 0, "Freeze Gun with no target: cooldown refunded")
end
-- 8. swim boost + slow, and round reset clears everything (CombatUtil directly)
do
	local W = world(); W.start()
	local P = W.player("P", 1, V3.new(0, 10, 0), "Knock")
	local env, req = M.run(W.game, "return 1", nil, W.mods)
	local CU = req(W.game.ServerScriptService.CombatUtil)
	if CU.setMod then
		CU.setMod(hum(P), "swim", { mult = 3 }, nil)
		CU.setMod(hum(P), "slow", { mult = 0.4 }, 3)
		M.check(math.abs(hum(P).WalkSpeed - 19.2) < 0.01, "swim x3 + slow x0.4 = 19.2")
		CU.clearMod(hum(P), "swim"); M.check(math.abs(hum(P).WalkSpeed - 6.4) < 0.01, "out of the water, still slowed: 6.4")
		M.advance(3.1); M.check(hum(P).WalkSpeed == 16, "slow over: 16")
		CU.freeze(hum(P), root(P), 2); CU.clearAll(hum(P)); M.check(not root(P).Anchored, "clearAll (round reset) unanchors a frozen player")
	else
		M.check(false, "CombatUtil has a speed system")
	end
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
