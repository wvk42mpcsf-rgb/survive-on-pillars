-- harness_v57_fx.luau: every ability kind through KitAbilityHandler -> AbilityFX; no script errors, effects made, then cleaned up.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local V3 = roblox.Vector3
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n)
	for _, v in ipairs({ "v57", "v56" }) do if fs.isFile(B .. v .. "/src/" .. n .. ".lua") then return fs.readFile(B .. v .. "/src/" .. n .. ".lua") end end
	return fs.readFile("/tmp/sweep/src54/ServerScriptService." .. n .. ".lua")
end
local KITS = {
	Kangaroo = { kind = "jump", cooldown = 10, power = 175 }, Flash = { kind = "speed", cooldown = 9, power = 60, duration = 3 },
	Berserker = { kind = "speed", cooldown = 14, power = 70, duration = 3 }, Phantom = { kind = "invis", cooldown = 18, duration = 3 },
	Seraph = { kind = "glide", cooldown = 15, duration = 4 }, Builderman = { kind = "shield", cooldown = 20, duration = 4 },
	Tank = { kind = "knock", cooldown = 16, radius = 18, power = 70 }, ["Hot Potato"] = { kind = "knock", cooldown = 14, radius = 22, power = 60 },
	Infinity = { kind = "pull", cooldown = 15, radius = 26, power = 55 }, Sloth = { kind = "sloth", cooldown = 25, duration = 6 },
	Judas = { kind = "judas", cooldown = 14, radius = 60 }, Chronos = { kind = "slow", cooldown = 18, radius = 26, duration = 4 },
}
local game = M.world()
local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
local mods = {}
for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n) end
local kitOf = {}
local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
stub(SSS, "KitManager", { getKitName = function(_, p) return kitOf[p] end })
stub(RS, "KitAbilities", KITS)
stub(SSS, "AirWalk", { isActive = function() return false end })
local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
local fx = M.new("Script"); fx.Name = "AbilityFX"; fx.Parent = SSS; M.run(game, src("AbilityFX"), fx, mods)
local h2 = M.new("Script"); h2.Name = "KitAbilityHandler"; h2.Parent = SSS; M.run(game, src("KitAbilityHandler"), h2, mods)
local target = M.character("Bot1", V3.new(8, 10, 0), bots)
local uid = 1
for kit, def in pairs(KITS) do
	uid += 1
	local P = M.player(game, kit, uid, V3.new(0, 10, uid * 200)); P:SetAttribute("InRound", true); kitOf[P] = kit
	if kit == "Judas" then target.HumanoidRootPart.Position = V3.new(8, 10, uid * 200) end
	local before = #game.Workspace.AbilityFX:GetChildren()
	local hasFx = false
	RS.UseKitAbility.OnServerEvent:Fire(P) M.advance(0.05)
	local made = #game.Workspace.AbilityFX:GetChildren() - before
	for _, d in ipairs(P.Character:GetDescendants()) do if string.sub(d.Name, 1, 5) == "SopFx" then hasFx = true end end
	local f = rawget(RS.UseKitAbility, "__fired"); local last = f[#f]
	M.check(last and last.plr == P and (last[2] or 0) > 0, kit .. " ability succeeded")
	M.check(made > 0 or hasFx, kit .. " made a visible effect (" .. made .. " parts, char fx " .. tostring(hasFx) .. ")")
	M.advance(7)
end
M.check(#game.Workspace.AbilityFX:GetChildren() == 0, "all effect parts cleaned up (" .. #game.Workspace.AbilityFX:GetChildren() .. ")")
print("fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
