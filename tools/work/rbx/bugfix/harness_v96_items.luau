
-- harness_v96_items.luau (Tab, v96 item overhaul): the new server item code in the srvmock world.
-- Real ItemHandler + ItemDefs + Ballistics + CombatUtil + KnockTag; AntiCheat stubbed (passes); a tiny physics stand-in
-- for Workspace:Spherecast/Raycast (fighters = 1.6-stud spheres at their root, a floor at y = 0).
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local luau = require("@lune/luau")
local V3 = roblox.Vector3; local CF = roblox.CFrame
local SRC = process.args[1] or "/home/user/tab/work/items/src/"
local KT = "/home/user/tab/work/rbx/v95/src/ServerScriptService.KnockTag.lua"
local function s(n) return fs.readFile(SRC .. n .. ".lua") end

local function newWorld()
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local IS = M.new("Folder"); IS.Name = "ItemSystem"; IS.Parent = RS
	local mods = {}
	local function mod(parent, name, source) local m = M.new("ModuleScript"); m.Name = name; m.Parent = parent; mods[m] = source; return m end
	mod(IS, "ItemDefs", s("ReplicatedStorage.ItemSystem.ItemDefs"))
	mod(IS, "Ballistics", s("ReplicatedStorage.ItemSystem.Ballistics"))
	mod(SSS, "CombatUtil", s("ServerScriptService.CombatUtil"))
	mod(SSS, "KnockTag", fs.readFile(KT))
	local ac = M.new("ModuleScript"); ac.Name = "AntiCheat"; ac.Parent = SSS
	rawset(ac, "__stub", {
		isSane = function() return true end, rateLimit = function() return true end,
		validNumber = function(_, v, mn, mx) if type(v) ~= "number" or v ~= v then return nil end if mn and v < mn then return nil end if mx and v > mx then return nil end return v end,
	})
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local rse = M.new("BindableEvent"); rse.Name = "RoundStateEvent"; rse.Parent = SSS
	-- physics stand-in
	local floor = M.new("Part"); floor.Name = "Floor"; floor.Parent = game.Workspace
	local function bodies(params)
		local ex = params and params.FilterDescendantsInstances or {}
		local out = {}
		local function excluded(m) for _, e in ipairs(ex) do if m == e then return true end end return false end
		for _, p in ipairs(game.Players:GetPlayers()) do if p.Character and not excluded(p.Character) then table.insert(out, p.Character) end end
		for _, b in ipairs(bots:GetChildren()) do if not excluded(b) then table.insert(out, b) end end
		return out
	end
	local function cast(origin, radius, dir, params)
		local best, bt = nil, 2
		for _, m in ipairs(bodies(params)) do
			local r = m:FindFirstChild("HumanoidRootPart")
			local c = r.Position
			-- segment vs sphere (radius 1.6 + cast radius)
			local R = 1.6 + radius
			local f = origin - c
			local a = dir:Dot(dir); local b = 2 * f:Dot(dir); local cc = f:Dot(f) - R * R
			local disc = b * b - 4 * a * cc
			if disc >= 0 and a > 0 then
				local t = (-b - math.sqrt(disc)) / (2 * a)
				if t >= 0 and t <= 1 and t < bt then bt = t best = { Position = origin + dir * t, Instance = r, Normal = (origin + dir * t - c).Unit } end
			end
		end
		local y0, y1 = origin.Y, origin.Y + dir.Y
		if y0 > 0 and y1 <= 0 then
			local t = y0 / (y0 - y1)
			if t < bt then bt = t best = { Position = origin + dir * t, Instance = floor, Normal = V3.new(0, 1, 0) } end
		end
		return best
	end
	function game.Workspace:Spherecast(o, r, d, p) return cast(o, r, d, p) end
	function game.Workspace:Raycast(o, d, p) return cast(o, 0, d, p) end
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = SSS
	M.run(game, s("ServerScriptService.ItemHandler"), ih, mods, { RaycastParams = { new = function() return {} end }, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Vector2 = roblox.Vector2 })
	return game
end

local function fighter(game, name, uid, pos)
	local p, ch = M.player(game, name, uid, pos)
	p:SetAttribute("InRound", true)
	local head = M.new("Part"); head.Name = "Head"; head.CFrame = CF.new(pos + V3.new(0, 1.5, 0)); head.Parent = ch
	ch.Humanoid.JumpHeight = 7.2
	ch.HumanoidRootPart.ChildAdded:Connect(function(c) if c.Name == "SOPItemKnock" then ch:SetAttribute("_kvx", c.Velocity.X) ch:SetAttribute("_kvy", c.Velocity.Y) ch:SetAttribute("_kvz", c.Velocity.Z) end end)
	return p, ch
end
local function bot(game, name, pos)
	local m = M.character(name, pos, game.Workspace.Bots)
	m:SetAttribute("IsBot", true)
	local head = M.new("Part"); head.Name = "Head"; head.CFrame = CF.new(pos + V3.new(0, 1.5, 0)); head.Parent = m
	return m
end
local function giveTool(game, char, id, uses)
	local t = M.new("Tool"); t.Name = id; t:SetAttribute("ItemId", id)
	if uses and uses > 0 then t:SetAttribute("Uses", uses); t:SetAttribute("MaxUses", uses) end
	local h = M.new("Part"); h.Name = "Handle"; h.CFrame = char.HumanoidRootPart.CFrame; h.Parent = t
	t.Parent = char
	return t
end
local function act(game, plr, id, a) game.ReplicatedStorage.ItemRemotes.ItemAction.OnServerEvent:Fire(plr, id, a) end
local function step(game, secs) local n = math.ceil(secs / (1 / 60)) for _ = 1, n do M.advance(1 / 60) game.RunService.Heartbeat:Fire(1 / 60) end end
local function knock(char) local x = char:GetAttribute("_kvx") if not x then return nil end return { Velocity = V3.new(x, char:GetAttribute("_kvy"), char:GetAttribute("_kvz")) } end
local function clearKnock(char) char:SetAttribute("_kvx", nil) end
local function fired(game, kind)
	local n = 0
	for _, f in ipairs(rawget(game.ReplicatedStorage.ItemRemotes.ItemFX, "__fired")) do if f[1] == kind then n += 1 end end
	return n
end
local Ballistics = luau.load(s("ReplicatedStorage.ItemSystem.Ballistics"), { environment = setmetatable({ Vector3 = V3, CFrame = CF }, { __index = _G }) })()
local Defs = nil

-- ================= 1. Ballistics math =================
do
	local B = Ballistics
	local o, v0, g, t1 = V3.new(0, 10, 0), V3.new(40, 30, -70), 75, 1.3
	local c0, c1, cf0, cf1 = B.beamCurve(o, v0, g, t1)
	local P0, P3 = cf0.Position, cf1.Position
	local P1 = P0 + cf0.RightVector * c0
	local P2 = P3 - cf1.RightVector * c1
	local worst = 0
	for i = 0, 20 do
		local u = i / 20
		local bz = P0 * (1 - u) ^ 3 + P1 * 3 * (1 - u) ^ 2 * u + P2 * 3 * (1 - u) * u ^ 2 + P3 * u ^ 3
		worst = math.max(worst, (bz - B.position(o, v0, g, t1 * u)).Magnitude)
	end
	M.check(worst < 1e-3, ("ballistics: beam Bezier == the flight path (max err %.5f studs)"):format(worst))
	local tgt = V3.new(70, 4, -50)
	local dir = B.solve(o, tgt, 150, 75)
	local tt, hitPos = B.trace(o, dir * 150, 75, 4, 1 / 120, function(a, b)
		if (b - a).Magnitude > 0 and ((b - tgt).Magnitude < 1.2 or (a - tgt).Magnitude < 1.2) then return b, true, V3.new() end return nil end)
	M.check(hitPos and (hitPos - tgt).Magnitude < 2, "ballistics: solve() + trace() land on the target")
	M.check(B.solve(o, V3.new(5000, 0, 0), 100, 75) == nil, "ballistics: out of range -> nil (no NaN)")
	M.check(B.speedFor({ speedMin = 60, speedMax = 175 }, 1) == 175 and B.speedFor({ speedMin = 60, speedMax = 175 }, 0) == 60, "ballistics: speed range by charge")
	local j = B.jitter(V3.new(0, 0, -1), 10, 0)
	M.check(math.abs(math.deg(math.acos(math.abs(j:Dot(V3.new(0, 0, -1))))) - 10) < 0.01, "ballistics: jitter rotates by the given degrees (Lune's lookAt is mirrored; Roblox's is not)")
end

-- ================= 2. Bow =================
local function bowWorld(dist, tank)
	local game = newWorld()
	local U, uc = fighter(game, "Archer", 1, V3.new(0, 10, 0))
	local V, vc = fighter(game, "Target", 2, V3.new(0, 10, -dist))
	if tank then V:SetAttribute("CurrentKit", "Tank") end
	local bow = giveTool(game, uc, "Bow", 5)
	return game, U, uc, V, vc, bow
end
local function shoot(game, U, uc, target, hold, clientCharge, originOverride)
	act(game, U, "Bow", { phase = "start" })
	step(game, hold)
	local origin = originOverride or (uc.Head.Position + V3.new(0, 0, -1.2))
	local speed = Ballistics.speedFor({ speedMin = 60, speedMax = 175 }, clientCharge)
	local dir = Ballistics.solve(origin, target, speed, 75)
	act(game, U, "Bow", { phase = "fire", origin = origin, dir = dir, charge = clientCharge, nonce = 1 })
	step(game, 1.5)
end
do
	local game, U, uc, V, vc, bow = bowWorld(60)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	local k = knock(vc)
	M.check(k ~= nil, "bow: a full draw at 60 studs hits and pushes the target")
	if k then
		local hz = V3.new(k.Velocity.X, 0, k.Velocity.Z).Magnitude
		M.check(math.abs(hz - 60) < 0.5 and k.Velocity.Z < 0, ("bow: full-draw push = 60 away from the archer (got %.1f)"):format(hz))
		M.check(math.abs(k.Velocity.Y - 60 * 0.32) < 0.5, "bow: lift 0.32")
	end
	M.check(vc:GetAttribute("LastKnocker") == 1, "bow: KO credit (LastKnocker = archer)")
	M.check(bow:GetAttribute("Uses") == 4, "bow: 5 arrows -> 4 left")
	M.check(fired(game, "proj") == 1 and fired(game, "hit") == 1, "bow: clients told about the arrow and the hit")
	-- cooldown: two shots in the same instant -> only one
	step(game, 1)
	local before = fired(game, "proj")
	act(game, U, "Bow", { phase = "fire", origin = uc.Head.Position, dir = V3.new(0, 0, -1), charge = 1, nonce = 2 })
	act(game, U, "Bow", { phase = "fire", origin = uc.Head.Position, dir = V3.new(0, 0, -1), charge = 1, nonce = 3 })
	M.check(fired(game, "proj") == before + 1, "bow: 0.75 s cooldown blocks an instant second shot")
end
do -- charge can't be faked: 0.1 s held but the client says 1.0
	local game, U, uc, V, vc = bowWorld(40)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 0.1, 1)
	local sp = 0
	for _, f in ipairs(rawget(game.ReplicatedStorage.ItemRemotes.ItemFX, "__fired")) do if f[1] == "proj" then sp = f[5].Magnitude end end
	M.check(sp > 0 and sp <= Ballistics.speedFor({ speedMin = 60, speedMax = 175 }, 0.3) + 0.01, ("bow: a 0.1 s draw can't claim a full-power shot (speed %.0f, full is 175)"):format(sp))
end
do -- spoofed origin far away -> fired from the head instead (and it misses the far target)
	local game, U, uc, V, vc = bowWorld(60)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1, V3.new(0, 10, -58))
	local pr = nil
	for _, f in ipairs(rawget(game.ReplicatedStorage.ItemRemotes.ItemFX, "__fired")) do if f[1] == "proj" then pr = f end end
	M.check(pr ~= nil and (pr[4] - uc.Head.Position).Magnitude < 0.01, "bow: a spoofed origin is replaced by the archer's head")
end
do -- tank takes 35% less
	local game, U, uc, V, vc = bowWorld(60, true)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	local k = knock(vc)
	local hz = k and V3.new(k.Velocity.X, 0, k.Velocity.Z).Magnitude or 0
	M.check(math.abs(hz - 39) < 0.5, ("bow: Tank takes 0.65x (%.1f)"):format(hz))
end
do -- not in round / frozen / tool not in hand -> nothing
	local game, U, uc, V, vc, bow = bowWorld(40)
	U:SetAttribute("RoundFrozen", true)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	M.check(knock(vc) == nil and fired(game, "proj") == 0, "bow: nothing before GO! (RoundFrozen)")
	U:SetAttribute("RoundFrozen", nil)
	bow.Parent = U.Backpack
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	M.check(fired(game, "proj") == 0, "bow: a bow in the backpack (not in hand) can't fire")
	bow.Parent = uc
	U:SetAttribute("InRound", false)
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	M.check(fired(game, "proj") == 0, "bow: lobby players can't shoot")
end
do -- runs out after 5 arrows
	local game, U, uc, V, vc, bow = bowWorld(40)
	for i = 1, 5 do shoot(game, U, uc, V3.new(30, 0, 30), 0.5, 0.5) step(game, 1) end
	M.check(bow.Parent == nil, "bow: used up after 5 arrows (tool removed)")
end
do -- shooting the floor: projectile ends, no push
	local game, U, uc, V, vc = bowWorld(40)
	shoot(game, U, uc, V3.new(10, 0, -10), 1.05, 1)
	M.check(knock(vc) == nil and fired(game, "projEnd") == 1, "bow: a miss lands in the world, nobody pushed")
	M.check(next(_G.SOPItemHandler.active) == nil, "bow: no projectile left in flight")
end

-- ================= 3. Shield =================
do
	local game, U, uc, V, vc = bowWorld(50)
	local sh = giveTool(game, vc, "Shield", 1)
	act(game, V, "Shield", { phase = "use" })
	step(game, 0.3)
	M.check(vc:FindFirstChild("SOPShield") ~= nil and vc:FindFirstChild("SOPShieldBubble") ~= nil, "shield: protection + bubble on")
	shoot(game, U, uc, vc.HumanoidRootPart.Position, 1.05, 1)
	M.check(knock(vc) == nil and fired(game, "projEnd") >= 1, "shield: an arrow does not push a shielded player")
	step(game, 4.5)
	M.check(vc:FindFirstChild("SOPShield") == nil and sh.Parent == nil, "shield: ends after 4 s and is used up")
	act(game, V, "Shield", { phase = "use" })
	M.check(vc:FindFirstChild("SOPShield") == nil, "shield: can't be used twice")
end

-- ================= 4. Sword =================
do
	local game = newWorld()
	local U, uc = fighter(game, "Knight", 1, V3.new(0, 10, 0))
	local F, fc = fighter(game, "Front", 2, V3.new(0, 10, -5))
	local B, bc = fighter(game, "Behind", 3, V3.new(0, 10, 6))
	local Far, farc = fighter(game, "Far", 4, V3.new(0, 10, -14))
	giveTool(game, uc, "Sword", 0)
	act(game, U, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.05)
	local k = knock(fc)
	M.check(k ~= nil and k.Velocity.Z < -40, "sword: hits the player in front, pushes them away (42)")
	M.check(knock(bc) == nil, "sword: does not hit someone behind you")
	M.check(knock(farc) == nil, "sword: does not reach 14 studs")
	M.check(fc:GetAttribute("LastKnocker") == 1, "sword: KO credit")
	clearKnock(fc)
	act(game, U, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	M.check(knock(fc) == nil, "sword: 0.5 s cooldown")
	step(game, 0.6)
	act(game, U, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	M.check(knock(fc) ~= nil, "sword: swings again after the cooldown (unlimited uses)")
end

-- ================= 5. Energy Drink =================
do
	local game = newWorld()
	local U, uc = fighter(game, "Runner", 1, V3.new(0, 10, 0))
	local t = giveTool(game, uc, "EnergyDrink", 1)
	local hum = uc.Humanoid
	act(game, U, "EnergyDrink", { phase = "use" })
	step(game, 0.4)
	M.check(hum.WalkSpeed == 16, "drink: nothing until it's drunk (0.75 s)")
	step(game, 0.5)
	M.check(math.abs(hum.WalkSpeed - 16 * 1.35) < 0.01, ("drink: 35%% faster (%.1f)"):format(hum.WalkSpeed))
	M.check(math.abs(hum.JumpHeight - 7.2 * 1.5) < 0.01, ("drink: jump height x1.5 (%.2f)"):format(hum.JumpHeight))
	step(game, 0.2)
	M.check(t.Parent == nil, "drink: the can is used up")
	step(game, 8)
	M.check(hum.WalkSpeed == 16 and math.abs(hum.JumpHeight - 7.2) < 0.01, "drink: back to normal after 8 s")
end

-- ================= 6. Swapper =================
do
	local game = newWorld()
	local U, uc = fighter(game, "Swapper", 1, V3.new(0, 10, 0))
	local V, vc = fighter(game, "Victim", 2, V3.new(50, 10, -40))
	local t = giveTool(game, uc, "Swapper", 1)
	act(game, U, "Swapper", { phase = "use", dir = (V3.new(0, 0, 1)) })
	M.check(t.Parent == uc and uc.HumanoidRootPart.Position.X == 0, "swapper: aiming at nobody does nothing (kept)")
	local d = (vc.HumanoidRootPart.Position - uc.Head.Position).Unit
	act(game, U, "Swapper", { phase = "use", dir = d })
	M.check((uc.HumanoidRootPart.Position - V3.new(50, 13, -40)).Magnitude < 0.01 and (vc.HumanoidRootPart.Position - V3.new(0, 13, 0)).Magnitude < 0.01, "swapper: swaps the two places")
	M.check(vc:GetAttribute("LastKnocker") == 1, "swapper: counts as your knock")
	step(game, 0.5)
	M.check(t.Parent == nil, "swapper: used up")
end

-- ================= 7. Bots =================
do
	local game = newWorld()
	local V, vc = fighter(game, "Player", 2, V3.new(0, 10, -60))
	local b = bot(game, "Bot1", V3.new(0, 10, 0))
	giveTool(game, b, "Bow", 5)
	local bu = game.ServerScriptService.BotUseItem
	M.check(bu:Invoke(b, "Bow", { phase = "start" }) == true, "bots: start drawing through BotUseItem")
	step(game, 1.05)
	local origin = b.Head.Position + V3.new(0, 0, -1.2)
	local dir = Ballistics.solve(origin, vc.HumanoidRootPart.Position, 175, 75)
	M.check(bu:Invoke(b, "Bow", { phase = "fire", origin = origin, dir = dir, charge = 1 }) == true, "bots: fire through the same server code")
	step(game, 1.5)
	M.check(knock(vc) ~= nil, "bots: a bot's arrow pushes a player")
	M.check(vc:GetAttribute("LastKnocker") == 0, "bots: a bot push credits nobody (uid 0)")
	b:SetAttribute("Frozen", true)
	M.check(bu:Invoke(b, "Bow", { phase = "start" }) == false, "bots: nothing while frozen (before GO!)")
	local fake = M.character("NotABot", V3.new(0, 10, 0), game.Workspace)
	fake:SetAttribute("IsBot", true)
	M.check(bu:Invoke(fake, "Bow", { phase = "start" }) == false, "bots: a model outside Workspace.Bots is refused")
end


-- ================= 8. BotAI item table + choice =================
do
	local game = newWorld()
	local SSS = game.ServerScriptService
	local bm = M.new("ModuleScript"); bm.Name = "BotAI"; bm.Parent = SSS
	local IS = game.ReplicatedStorage.ItemSystem
	local mods = { [bm] = s("ServerScriptService.BotAI"), [IS.ItemDefs] = s("ReplicatedStorage.ItemSystem.ItemDefs"), [IS.Ballistics] = s("ReplicatedStorage.ItemSystem.Ballistics"), [SSS.CombatUtil] = s("ServerScriptService.CombatUtil") }
	local seed = 12345
	local function lcg() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
	local Random = { new = function(sd) if sd then seed = sd end
		return { NextNumber = function(_, a, b) local x = lcg() if a then return a + x * (b - a) end return x end,
			NextInteger = function(_, a, b) return a + math.floor(lcg() * (b - a + 1)) end } end }
	local env, req = M.run(game, "return nil", nil, mods, { Random = Random })
	local BotAI = req(bm)
	local n = 0
	for name, inf in pairs(BotAI.ITEMS) do n += 1 end
	M.check(n == 5 and BotAI.ITEMS["Bow"].use == "ranged" and BotAI.ITEMS["Sword"].use == "melee" and BotAI.ITEMS["Energy Drink"].use == "self"
		and BotAI.ITEMS["Shield"].use == "defend" and BotAI.ITEMS["Swapper"].use == "swap", "botai: the 5 new items with the right use kinds (from ItemDefs)")
	M.check(BotAI.ITEMS["Bow"].id == "Bow" and BotAI.ITEMS["Energy Drink"].id == "EnergyDrink", "botai: ids match the server ids")
	local bowT = M.new("Tool"); bowT.Name = "Bow"
	local swT = M.new("Tool"); swT.Name = "Sword"
	local pers = { forgetChance = 0, wasteChance = 0 }
	local r = Random.new(3)
	local pick = BotAI.chooseItem({ bowT, swT }, { dist = 70, myEdge = 20 }, pers, r)
	M.check(pick == bowT, "botai: at 70 studs a bot reaches for the Bow, not the Sword")
	local pick2 = BotAI.chooseItem({ bowT, swT }, { dist = 200, myEdge = 20 }, pers, r)
	M.check(pick2 == nil, "botai: nobody in range -> no item")
	local src8 = s("ServerScriptService.BotAI")
	M.check(not src8:find("Grapple Hook") and not src8:find("Wind Blower") and not src8:find("LaserSword"), "botai: no references to the removed items")
end

print(M.fails == 0 and "ALL PASS" or ("FAILS " .. M.fails), "script errors:", #M.errors)
