-- harness_v56_kits.luau [old|new]: Phantom phase hides face + restores exactly, sets Phased; Necro skeletons end with owner.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n)
	if n == "KitAbilityHandler" then return fs.readFile(B .. "v93/KitAbilityHandler.new.lua") end
	if n == "Necromancer" then return fs.readFile(B .. "v91/Necromancer.new.lua") end
	if MODE == "new" and fs.isFile(B .. "v56/src/" .. n .. ".lua") then return fs.readFile(B .. "v56/src/" .. n .. ".lua") end
	if fs.isFile(B .. "v56/old/" .. n .. ".lua") then return fs.readFile(B .. "v56/old/" .. n .. ".lua") end
	return fs.readFile("/tmp/sweep/src54/ServerScriptService." .. n .. ".lua")
end
-- 1. Phantom
do
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n) end
	local kitOf = {}
	local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
	stub(SSS, "KitManager", { getKitName = function(_, p) return kitOf[p] end })
	stub(RS, "KitAbilities", { Phantom = { kind = "invis", cooldown = 18, duration = 3 } })
	stub(SSS, "AirWalk", { isActive = function() return false end })
	local P = M.player(game, "Ph", 1, V3.new(0, 10, 0)); P:SetAttribute("InRound", true); kitOf[P] = "Phantom"
	local char = P.Character
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	local face = M.new("Decal"); face.Name = "face"; face.Transparency = 0; face.Parent = head
	local ghost = M.new("Part"); ghost.Name = "HiddenPart"; ghost.Transparency = 1; ghost.Parent = char
	local half = M.new("Part"); half.Name = "Glass"; half.Transparency = 0.5; half.Parent = char
	local h2 = M.new("Script"); h2.Name = "KitAbilityHandler"; h2.Parent = SSS; M.run(game, src("KitAbilityHandler"), h2, mods)
	RS.UseKitAbility.OnServerEvent:Fire(P) M.advance(0.1)
	M.check(half.Transparency == 1, "phase: parts invisible")
	M.check(face.Transparency == 1, "phase: face hidden too")
	M.check(char:GetAttribute("Phased") == true, "Phased attribute set")
	M.advance(3.2)
	M.check(half.Transparency == 0.5 and ghost.Transparency == 1, "restore: each part back to what it was (" .. half.Transparency .. "," .. ghost.Transparency .. ")")
	M.check(face.Transparency == 0 and char:GetAttribute("Phased") == nil, "restore: face back, Phased cleared")
end
-- 2. Necromancer skeleton ends when owner leaves the round
do
	local game = M.world()
	local SSS, SS = game.ServerScriptService, game.ServerStorage
	local mods = {}
	for _, n in ipairs({ "CombatUtil", "KnockTag" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src(n) end
	local dt = M.new("Folder"); dt.Name = "DummyTemplates"; dt.Parent = SS
	M.character("Dummy_1", V3.new(0, 0, 0), dt)
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local P = M.player(game, "Necro", 1, V3.new(0, 10, 0)); P:SetAttribute("InRound", true); P:SetAttribute("CurrentKit", "Necromancer")
	local nc = M.new("Script"); nc.Name = "Necromancer"; nc.Parent = SSS; M.run(game, src("Necromancer"), nc, mods)
	P:SetAttribute("SkeletonCharges", 3)
	M.check(nc.RaiseSkeleton:Invoke(P) == true, "raise a skeleton")
	M.advance(1)
	local function count() local n = 0 for _, m in ipairs(game.Workspace:GetChildren()) do if m.Name == "Skeleton" then n += 1 end end return n end
	M.check(count() == 1, "skeleton alive while owner in round")
	P:SetAttribute("InRound", false) M.advance(1.2)
	M.check(count() == 0, "skeleton gone after its owner is eliminated (" .. count() .. ")")
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 160)) end
