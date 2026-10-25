-- harness_v92.luau [old|new]: v92 deeper-sweep fixes, on the game's REAL scripts in srvmock.
-- A BounceTrap: a hat/hair/held-item handle touching the pad errored (Accessory has no PrimaryPart) and bounced nobody.
-- B Web Shooter: a NaN aim point passed the server's range check and was sent back to the client.
-- C KitMorph: a morphed fighter's death carried the round's items into the respawned body (and lost the held one under Player).
-- D RoundSystem: when the morph respawn ran first, the KO credit was read from the NEW body (no knock record) = no credit.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v92/"
local V93 = { ItemHandler = true, KitAbilityHandler = true, RoundSystem = true }
local function src(n) if MODE == "new" and V93[n] then return fs.readFile("/home/user/tab/work/rbx/bugfix/v93/" .. n .. ".new.lua") end return fs.readFile(B .. n .. "." .. MODE .. ".lua") end
local function plain(n) return fs.readFile(B .. n .. ".lua") end
local CU = fs.readFile("/home/user/tab/work/rbx/bugfix/v91/CombatUtil.lua")
local function modulesIn(game, list)
	local mods = {}
	for n, s in pairs(list) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = game.ServerScriptService; mods[m] = s end
	return mods
end
local function errCount() return #M.errors end

-- A. Bounce Trap ------------------------------------------------------------------------------------------------
do
	local game = M.world()
	local use = M.new("RemoteEvent"); use.Name = "UseItem"; use.Parent = game.ReplicatedStorage
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag"), CombatUtil = CU })
	local H = M.player(game, "Hero", 1, V3.new(0, 100, 0)); H:SetAttribute("InRound", true)
	local tool = M.new("Tool"); tool.Name = "Bounce Trap"; tool.Parent = H.Backpack
	local V = M.player(game, "Vic", 2, V3.new(0, 100, -6)); V:SetAttribute("InRound", true)
	local W = M.player(game, "Leg", 3, V3.new(3, 100, -6)); W:SetAttribute("InRound", true)
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = game.ServerScriptService
	M.run(game, src("ItemHandler"), ih, mods)
	use.OnServerEvent:Fire(H, "BounceTrap"); M.advance(0.05)
	local pad
	for _, c in ipairs(game.Workspace:GetChildren()) do if c.ClassName == "Part" and c.Size == V3.new(1, 6, 6) then pad = c end end
	M.check(pad ~= nil, "bounce: the pad was placed")
	-- a hat handle: parent is an Accessory, which (like in Roblox) has no PrimaryPart member
	local acc = M.new("Accessory"); acc.Name = "Hat"; acc.Parent = V.Character
	local Inst = getmetatable(acc)
	setmetatable(acc, { __index = function(s, k) if k == "PrimaryPart" then error("PrimaryPart is not a valid member of Accessory \"Hat\"") end return Inst.__index(s, k) end,
		__newindex = Inst.__newindex, __tostring = Inst.__tostring })
	local handle = M.new("Part"); handle.Name = "Handle"; handle.Parent = acc
	local e0 = errCount()
	if pad then pad.Touched:Fire(handle) end
	M.check(errCount() == e0, "bounce: a hat touching the pad raises no script error (" .. (errCount() - e0) .. " errors)")
	M.check(V.Character.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil, "bounce: the hat's owner gets bounced")
	local leg = M.new("Part"); leg.Name = "Left Leg"; leg.Parent = W.Character
	if pad then pad.Touched:Fire(leg) end
	M.check(W.Character.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil, "bounce: a leg touch still bounces (unchanged)")
end

-- B. Web Shooter aim point --------------------------------------------------------------------------------------
do
	local game = M.world()
	local ka = M.new("ModuleScript"); ka.Name = "KitAbilities"; ka.Parent = game.ReplicatedStorage
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag"), CombatUtil = CU })
	mods[ka] = plain("KitAbilities")
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = game.ServerScriptService; rawset(m, "__stub", t) end
	stub("KitManager", { getKitName = function() return "Web Shooter" end })
	stub("AirWalk", { isActive = function() return false end, start = function() end, stop = function() end })
	local H = M.player(game, "Hero", 1, V3.new(0, 100, 0)); H:SetAttribute("InRound", true)
	local s = M.new("Script"); s.Name = "KitAbilityHandler"; s.Parent = game.ServerScriptService
	M.run(game, src("KitAbilityHandler"), s, mods)
	local gr = game.ReplicatedStorage.GrappleStart
	local nan = 0 / 0
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(H, nil, V3.new(nan, nan, nan)); M.advance(0.1)
	M.check(#rawget(gr, "__fired") == 0, "grapple: a NaN aim point is refused (" .. #rawget(gr, "__fired") .. " swings sent)")
	M.advance(5)
	local n0 = #rawget(gr, "__fired")
	game.ReplicatedStorage.UseKitAbility.OnServerEvent:Fire(H, nil, V3.new(0, 110, -60)); M.advance(0.1)
	M.check(#rawget(gr, "__fired") == n0 + 1, "grapple: a normal aim point still swings (unchanged)")
end

-- C. KitMorph unequip -------------------------------------------------------------------------------------------
local function morphWorld(died)
	local game = M.world()
	local kmI = M.new("ModuleScript"); kmI.Name = "KitMorph"; kmI.Parent = game.ServerScriptService
	local OUT = {}
	local loader = M.new("Script"); loader.Name = "Loader"; loader.Parent = game.ServerScriptService
	M.run(game, "OUT.km = require(game.ServerScriptService.KitMorph)", loader, { [kmI] = src("KitMorph") }, { OUT = OUT })
	local P = M.player(game, "Tanky", 1, V3.new(0, 100, 0))
	P:SetAttribute("ActiveKit", "Tank"); P:SetAttribute("InRound", true)
	for i = 1, 2 do local t = M.new("Tool"); t.Name = "Item" .. i; t.Parent = P.Backpack end
	local held = M.new("Tool"); held.Name = "Held"; held.Parent = P.Character
	if died then rawget(P.Character.Humanoid, "__p").Health = 0 end
	return game, P, OUT.km
end
local function tools(c) local n = 0 for _, x in ipairs(c:GetChildren()) do if x.ClassName == "Tool" then n += 1 end end return n end
do -- death: the morph's respawn runs, then the round's item clear (Backpack + Character), then the deferred restore
	local game, P, km = morphWorld(true)
	km.unequip(P)
	for _, c in ipairs({ P.Backpack, P.Character }) do for _, x in ipairs(c:GetChildren()) do if x.ClassName == "Tool" then x:Destroy() end end end
	P:SetAttribute("InRound", false)
	M.advance(0.2)
	M.check(tools(P.Backpack) == 0, "morph death: no round items come back in the respawned hotbar (" .. tools(P.Backpack) .. ")")
	M.check(tools(P) == 0, "morph death: no tool left parented under the Player (" .. tools(P) .. ")")
end
do -- live swap (alive): every tool comes back, the held one too
	local game, P, km = morphWorld(false)
	km.unequip(P)
	M.advance(0.2)
	M.check(tools(P.Backpack) == 3, "morph swap: all 3 tools back in the backpack (" .. tools(P.Backpack) .. ")")
	M.check(tools(P) == 0, "morph swap: nothing stranded under the Player (" .. tools(P) .. ")")
end

-- D. RoundSystem KO credit with an instant morph respawn ------------------------------------------------------------
do
	local game = M.world()
	local RS, SSS, SS, WS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage, game.Workspace
	for _, n in ipairs({ "RoundUIEvent", "SkipVote", "CameraReset" }) do local r = M.new("RemoteEvent"); r.Name = n; r.Parent = RS end
	local function stub(n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; rawset(m, "__stub", t) end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = WS
	local botModels = {}
	local log = { credit = {} }
	stub("KitManager", { applyKit = function() end, getKitName = function() return "Tank" end, resetStats = function() end })
	stub("BotManager", { fillEmptyPillars = function()
		for i = 1, 2 do local b = M.character("Bot" .. i, V3.new(i * 20, 105, 0), bots); b:SetAttribute("BotName", "Bot" .. i); botModels[i] = b end
		return botModels end, startBots = function() end, freezeBots = function() end, clearBots = function() for _, b in ipairs(bots:GetChildren()) do b:Destroy() end end })
	stub("ServerUtil", { addWins = function() end, addCoins = function() end, addAttribute = function() end })
	stub("WaterImmune", { trySurvive = function() return false end, resetForRound = function() end })
	local mods = modulesIn(game, { AntiCheat = plain("AntiCheat"), KnockTag = plain("KnockTag") })
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	pe.Event:Connect(function(target, knocker) if target then log.credit[target.Name] = knocker and knocker.Name or "nobody" end end)
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	local tool = M.new("Tool"); tool.Name = "Shield"; tool.Parent = items
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 4 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = roblox.CFrame.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	local Q = M.player(game, "Victim", 2, V3.new(0, 482, 0))
	-- KitMorph stand-in: a morphed body respawns the instant it dies (its Died handler connected before the round's)
	Q.Character.Humanoid.Died:Connect(function() Q:LoadCharacter() end)
	local h = M.new("Script"); h.Name = "RoundSystem"; h.Parent = SSS
	M.run(game, src("RoundSystem"), h, mods)
	local rue = RS.RoundUIEvent
	local function fired(a) for _, f in ipairs(rawget(rue, "__fired")) do if f[1] == a then return f end end end
	local t = 0
	while t < 80 and not fired("RoundStart") do M.advance(0.5) t += 0.5 end
	M.check(fired("RoundStart") ~= nil, "credit: round started")
	M.advance(1)
	local body = Q.Character
	-- Hero knocks Victim off (what every push does), then Victim dies
	body:SetAttribute("LastKnocker", 1); body:SetAttribute("LastKnockTime", M.now())
	body.Humanoid.Health = 0
	M.advance(0.5)
	M.check(log.credit.Victim == "Hero", "credit: Hero gets the KO for knocking off a morphed Victim (credit went to " .. tostring(log.credit.Victim) .. ")")
	M.check(Q:GetAttribute("InRound") == false, "credit: Victim is out of the round")
end

print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 200)) end
