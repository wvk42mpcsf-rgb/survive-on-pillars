-- harness_v43.luau [old|new]: items (id->tool map, hit bots), abilities hit bots, no equip/roll in round. Real scripts, srvmock.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/"
local function src(n)
	if MODE == "final" then for _, v in ipairs({ "v47", "v46", "v45", "v44", "v43" }) do if fs.isFile(B .. v .. "/" .. n .. ".lua") then return fs.readFile(B .. v .. "/" .. n .. ".lua") end end end
	if MODE == "new" and fs.isFile(B .. "v43/" .. n .. ".lua") then return fs.readFile(B .. "v43/" .. n .. ".lua") end return fs.readFile(B .. "v42src/ServerScriptService." .. n .. ".lua") end
local place = roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local realTools = {}
for _, t in place:GetService("ServerStorage").Items:GetChildren() do if t:IsA("Tool") then table.insert(realTools, t.Name) end end
local IDS = { "WindBlower", "FreezeGun", "SpeedBoost", "Pull", "Grapple", "Swap", "Shield", "BombLauncher", "BounceTrap", "LaserSword", "BlackHole" }

local function setup()
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do
		local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS
		if n ~= "CombatUtil" or MODE ~= "old" then mods[m] = (n == "CombatUtil" and src("CombatUtil") or fs.readFile( B .. "v42src/ServerScriptService." .. n .. ".lua")) end
	end
	local ue = M.new("RemoteEvent"); ue.Name = "UseItem"; ue.Parent = RS
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local A, achar = M.player(game, "Shooter", 1, V3.new(0, 10, 0)); A:SetAttribute("InRound", true)
	local Bp, bchar = M.player(game, "Victim", 2, V3.new(8, 10, 0)); Bp:SetAttribute("InRound", true)
	local bot = M.character("Bot1", V3.new(0, 10, 8), bots); bot:SetAttribute("IsBot", true)
	local lobby = M.player(game, "Lobby", 3, V3.new(5, 10, 5)) -- not InRound (lobby/spectating)
	return game, mods, A, Bp, bot, ue, lobby
end
local function hasBV(model) local r = model:FindFirstChild("HumanoidRootPart") return r and r:FindFirstChildOfClass("BodyVelocity") ~= nil end

-- 1. every real tool name is covered and each id is accepted when the player holds the real tool
if MODE ~= "old" then
	local s = src("ItemHandler")
	for _, n in ipairs(realTools) do M.check(string.find(s, '"' .. n .. '"', 1, true) ~= nil, "map covers real tool '" .. n .. "'") end
end
local accepted = 0
for i, id in ipairs(IDS) do
	local game, mods, A, Bp, bot, ue = setup()
	local tname = realTools[1]
	-- give the player the real tool for this id (by matching the id's words)
	local want = ({ WindBlower = "Wind Blower", FreezeGun = "Freeze Gun", SpeedBoost = "Speed Boost", Pull = "Magnet Pull", Grapple = "Grapple Hook", Swap = "Swapper", Shield = "Shield", BombLauncher = "Bomb Launcher", BounceTrap = "Bounce Trap", LaserSword = "Laser Sword", BlackHole = "Black Hole" })[id]
	local tool = M.new("Tool"); tool.Name = want; tool.ToolTip = "Use " .. want .. "!"; tool.Parent = A.Backpack
	local h = M.new("Script"); h.Name = "ItemHandler"; h.Parent = game.ServerScriptService
	M.run(game, src("ItemHandler"), h, mods)
	local cd = game.ReplicatedStorage:FindFirstChild("ItemCooldown")
	ue.OnServerEvent:Fire(A, id)
	M.advance(0.05)
	if cd and #rawget(cd, "__fired") > 0 then accepted += 1 end
end
M.check(accepted == 11, "all 11 item uses accepted by the server (" .. accepted .. "/11)")

-- 2. items hit bots and players, not lobby players
local function useItem(id, prep)
	local game, mods, A, Bp, bot, ue, lobby = setup()
	local want = ({ WindBlower = "Wind Blower", FreezeGun = "Freeze Gun", Pull = "Magnet Pull", Swap = "Swapper", BombLauncher = "Bomb Launcher", LaserSword = "Laser Sword", BlackHole = "Black Hole" })[id]
	local tool = M.new("Tool"); tool.Name = want; tool.Parent = A.Character
	if prep then prep(game, A, Bp, bot, lobby) end
	local h = M.new("Script"); h.Name = "ItemHandler"; h.Parent = game.ServerScriptService
	M.run(game, src("ItemHandler"), h, mods)
	ue.OnServerEvent:Fire(A, id)
	return game, A, Bp, bot, lobby
end
do
	local game, A, Bp, bot, lobby = useItem("WindBlower")
	M.advance(0.05)
	M.check(hasBV(Bp.Character) and hasBV(bot), "Wind Blower knocks a nearby player AND a bot")
	M.check(not hasBV(lobby.Character), "Wind Blower ignores a player who isn't in the round")
	M.check(Bp.Character:GetAttribute("LastKnocker") == 1 and bot:GetAttribute("LastKnocker") == 1, "knock credit tagged on player and bot")
end
do -- freeze the nearest = the bot (move the player away)
	local game, A, Bp, bot = useItem("FreezeGun", function(g, A, Bp) Bp.Character.HumanoidRootPart.Position = V3.new(100, 10, 0) end)
	M.advance(0.05)
	M.check(bot.HumanoidRootPart.Anchored == true and bot.Humanoid.WalkSpeed == 0, "Freeze Gun freezes the nearest target, a bot")
	M.advance(2.1)
	M.check(bot.HumanoidRootPart.Anchored == false and bot.Humanoid.WalkSpeed > 0, "bot unfreezes after 2 s")
end
do
	local game, A, Bp, bot = useItem("Pull", function(g, A, Bp) Bp.Character.HumanoidRootPart.Position = V3.new(100, 10, 0) end)
	M.advance(0.05)
	M.check(hasBV(bot), "Magnet Pull pulls a bot")
end
do
	local game, A, Bp, bot = useItem("Swap", function(g, A, Bp) Bp.Character.HumanoidRootPart.Position = V3.new(100, 10, 0) end)
	M.advance(0.05)
	M.check((A.Character.HumanoidRootPart.Position - V3.new(0, 13, 8)).Magnitude < 0.1, "Swapper swaps with a bot")
end
do
	local game, A, Bp, bot = useItem("LaserSword", function(g, A, Bp, bot) bot.HumanoidRootPart.Position = V3.new(0, 10, -6) end) -- in front (-Z)
	M.advance(0.05)
	M.check(hasBV(bot), "Laser Sword hits a bot in front")
end
do
	local game, A, Bp, bot = useItem("BombLauncher")
	M.advance(1.7)
	-- bomb lands at the launch point in the mock (no physics) = 3 studs ahead; both within 18
	M.check(hasBV(bot) or bot.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil or MODE == "old" and false, "Bomb Launcher blast knocks a bot")
end
do
	local game, A, Bp, bot = useItem("BlackHole")
	M.advance(0.1)
	M.check(bot.HumanoidRootPart.AssemblyLinearVelocity.Magnitude > 1, "Black Hole drags a bot")
end
do -- spoofed / out-of-round uses are refused
	local game, A, Bp, bot = useItem("WindBlower", function(g, A) A:SetAttribute("InRound", false) end)
	M.advance(0.05)
	M.check(not hasBV(Bp.Character) and not hasBV(bot), "item use outside a round is refused")
end

-- 3. abilities hit bots
local function ability(kind, def, prep)
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do
		local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS
		if n ~= "CombatUtil" or MODE ~= "old" then mods[m] = (n == "CombatUtil" and src("CombatUtil") or fs.readFile( B .. "v42src/ServerScriptService." .. n .. ".lua")) end
	end
	local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
	stub(SSS, "KitManager", { getKitName = function() return "TestKit" end })
	stub(RS, "KitAbilities", { TestKit = def })
	stub(SSS, "AirWalk", { isActive = function() return false end })
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local A = M.player(game, "Caster", 1, V3.new(0, 10, 0)); A:SetAttribute("InRound", true)
	local Bp = M.player(game, "Other", 2, V3.new(200, 10, 0)); Bp:SetAttribute("InRound", true)
	local bot = M.character("Bot1", V3.new(0, 10, 8), bots)
	if prep then prep(game, A, Bp, bot) end
	local h = M.new("Script"); h.Name = "KitAbilityHandler"; h.Parent = SSS
	M.run(game, src("KitAbilityHandler"), h, mods)
	local remote = RS.UseKitAbility
	remote.OnServerEvent:Fire(A)
	M.advance(0.05)
	return game, A, Bp, bot, remote
end
do local g, A, Bp, bot = ability("knock", { kind = "knock", cooldown = 5, radius = 18 }) M.check(hasBV(bot), "Knock ability hits a bot") end
do local g, A, Bp, bot = ability("pull", { kind = "pull", cooldown = 5, radius = 26 }) M.check(hasBV(bot), "Pull ability hits a bot") end
do local g, A, Bp, bot = ability("slow", { kind = "slow", cooldown = 5, radius = 20, duration = 3 }) M.check(bot.Humanoid.WalkSpeed < 16, "Chronos slow hits a bot") end
do
	local g, A, Bp, bot = ability("judas", { kind = "judas", cooldown = 5, radius = 60 })
	local r = A.Character.HumanoidRootPart.Position
	M.check((r - V3.new(0, 10, 11.5)).Magnitude < 0.6, "Judas teleports behind the nearest bot")
end

-- 4. no SelectKit / PerformRoll in a round
do
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local mods = {}
	local ac = M.new("ModuleScript"); ac.Name = "AntiCheat"; ac.Parent = SSS; mods[ac] = fs.readFile(B .. "v42src/ServerScriptService.AntiCheat.lua")
	local equips = {}
	local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
	stub(SSS, "KitManager", { setKit = function(_, p, k) table.insert(equips, k) end, Kits = {} })
	stub(SSS, "InventoryManager", { hasKit = function() return true end, addKit = function() end })
	local hsrc = src("KitHandler")
	-- KitHandler requires more modules; stub whatever it asks for
	for mod in string.gmatch(hsrc, 'require%(([^\n]-)%)\n') do end
	for _, n in ipairs({ "KitCatalog", "RollConfig", "PotionManager", "GlobalLuck", "GlobalLuckService" }) do end
	local h = M.new("Script"); h.Name = "KitHandler"; h.Parent = SSS
	local ok, err = pcall(function() M.run(game, hsrc, h, mods) end)
	local pf = RS:FindFirstChild("PerformRoll")
	local P = M.player(game, "P", 5, V3.new(0, 482, 0)); P:SetAttribute("Rolls", 5)
	P:SetAttribute("InRound", true)
	local se = RS:FindFirstChild("SelectKit")
	if se then se.OnServerEvent:Fire(P, "Tank") end
	local res = rawget(pf, "__p").OnServerInvoke(P)
	M.check(se ~= nil and #equips == 0 and res == nil and P:GetAttribute("Rolls") == 5, "in a round: SelectKit and PerformRoll do nothing (equips " .. #equips .. ", rolls " .. tostring(P:GetAttribute("Rolls")) .. ")")
	P:SetAttribute("InRound", false)
	M.advance(6)
	if se then se.OnServerEvent:Fire(P, "Tank") end
	M.check(#equips == 1, "in the lobby: SelectKit still equips")
	local okr, res2 = pcall(rawget(pf, "__p").OnServerInvoke, P)
	if not okr then print("ROLLERR", res2) res2 = nil end
	M.check(res2 ~= nil and P:GetAttribute("Rolls") == 4, "in the lobby: PerformRoll still rolls (" .. tostring(res2 and res2.name) .. ", rolls " .. tostring(P:GetAttribute("Rolls")) .. ")")
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
