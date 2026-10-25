-- test_itemsv2.luau (ItemsV2, Tab lane C2, Oct 14 2026): the 14-item roster run on the REAL v232 server scripts
-- (ItemHandler patched with MeterItem's + ItemsV2's additive edits, CombatUtil, KnockTag, Ballistics, BotBackpack) plus
-- the new ItemDefs, ItemCap, SOPMeterItem, MeterItemServer and ItemsV2Server, in the srvmock world (virtual clock, a
-- tiny physics stand-in: fighters are 1.6-stud spheres at their root, a floor at y = 0). Same world as harness_v96_items.
-- usage: cd night/modules && lune run ItemsV2/tests/test_itemsv2.luau [script dump dir, default the v232 dump]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local luau = require("@lune/luau")
local M = require("../../../../../../work/rbx/bugfix/srvmock")
local V3, CF = roblox.Vector3, roblox.CFrame
local SRC = (require("@lune/process").args[1]) or "/home/user/tab/work/rbx/laneC2/src/" -- arg 1: another script dump (e.g. src235/)
local NEW = "/home/user/tab/files/game/night/modules/ItemsV2/"
local MET = "/home/user/tab/files/game/night/modules/MeterItem/"
local function s(n) return fs.readFile(SRC .. n .. ".lua") end
local function rd(p) return fs.readFile(p) end
local check = M.check

-- the mock has no AncestryChanged: give every instance one, fired when its Parent changes
do
	local Inst = getmetatable(M.new("Folder"))
	local oi, on = Inst.__index, Inst.__newindex
	Inst.__index = function(self, k)
		if k == "AncestryChanged" then
			local p = rawget(self, "__p")
			if not p.AncestryChanged then p.AncestryChanged = M.Signal() end
			return p.AncestryChanged
		end
		return oi(self, k)
	end
	Inst.__newindex = function(self, k, v)
		on(self, k, v)
		if k == "Parent" then local sig = rawget(self, "__p").AncestryChanged if sig then sig:Fire(self, v) end end
	end
end
local RandomMock = { new = function(seed)
	local st = seed or 12345
	local function nxt() st = (st * 1103515245 + 12345) % 2147483648 return st / 2147483648 end
	return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + (b - a) * nxt() end,
		NextInteger = function(_, a, b) return a + math.floor((b - a + 1) * nxt()) end }
end }

local GEN = luau.load(rd(NEW .. "ItemDefs.lua"), { environment = setmetatable({ Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum }, { __index = _G }) })()
local OLD = luau.load(s("ReplicatedStorage.ItemSystem.ItemDefs"), { environment = setmetatable({ Vector3 = V3, CFrame = CF, Color3 = roblox.Color3, Enum = roblox.Enum }, { __index = _G }) })()

WARNS = {}
local function newWorld()
	local game = M.world()
	local RS, SSS, SS = game.ReplicatedStorage, game.ServerScriptService, game.ServerStorage
	local IS = M.new("Folder"); IS.Name = "ItemSystem"; IS.Parent = RS
	local mods = {}
	local function mod(parent, name, source) local m = M.new("ModuleScript"); m.Name = name; m.Parent = parent; mods[m] = source; return m end
	mod(IS, "ItemDefs", rd(NEW .. "ItemDefs.lua"))
	mod(IS, "Ballistics", s("ReplicatedStorage.ItemSystem.Ballistics"))
	mod(RS, "SOPMeterItem", rd(MET .. "SOPMeterItem.lua"))
	mod(SSS, "CombatUtil", s("ServerScriptService.CombatUtil"))
	mod(SSS, "KnockTag", s("ServerScriptService.KnockTag"))
	mod(SSS, "BotBackpack", s("ServerScriptService.BotBackpack"))
	mod(SSS, "ItemCap", rd(NEW .. "ItemCap.lua"))
	local ac = M.new("ModuleScript"); ac.Name = "AntiCheat"; ac.Parent = SSS
	rawset(ac, "__stub", {
		isSane = function() return true end, rateLimit = function() return true end,
		validNumber = function(_, v, mn, mx) if type(v) ~= "number" or v ~= v then return nil end if mn and v < mn then return nil end if mx and v > mx then return nil end return v end,
	})
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = game.Workspace
	local rse = M.new("BindableEvent"); rse.Name = "RoundStateEvent"; rse.Parent = SSS
	local rue = M.new("RemoteEvent"); rue.Name = "RoundUIEvent"; rue.Parent = RS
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
			if t < bt then bt = t best = { Position = origin + dir * t, Instance = floor, Normal = V3.new(0, 1, 0), Material = roblox.Enum.Material.Plastic } end
		end
		return best
	end
	function game.Workspace:Spherecast(o, r, d, p) return cast(o, r, d, p) end
	function game.Workspace:GetServerTimeNow() return M.now() end
	function game.Workspace:Raycast(o, d, p) return cast(o, 0, d, p) end
	function game.Workspace:GetPartBoundsInRadius() return {} end
	local guid = 0
	function game.HttpService:GenerateGUID() guid += 1 return "guid-" .. guid end
	function game.Workspace:GetPartBoundsInBox() return {} end
	-- the 14 roster tools as templates in ServerStorage.Items (what lane A installs from ItemsV2-Tools.rbxm)
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	for _, id in ipairs(GEN.Order) do
		local d = GEN.Items[id]
		local t = M.new("Tool"); t.Name = d.tool; t:SetAttribute("ItemId", id)
		if (d.uses or 0) > 0 then t:SetAttribute("Uses", d.uses) t:SetAttribute("MaxUses", d.uses) end
		if d.starter then t:SetAttribute("SOPStarter", true) end
		local h = M.new("Part"); h.Name = "Handle"; h.Parent = t
		local body = M.new("Part"); body.Name = id .. "_body_FFFFFF"; body.Size = V3.new(1, 0.6, 1); body.Parent = t
		if id == "Hookshot" then
			local cb = M.new("Part"); cb.Name = "Hookshot_clawbase_C4D0E2"; cb.Parent = t
			for i = 1, 3 do local pr = M.new("Part"); pr.Name = "Hookshot_prong_FFBE1E" .. (i > 1 and (".00" .. (i - 1)) or ""); pr.Parent = t end
		end
		t.Parent = items
	end
	local env = { warn = function(...) table.insert(WARNS, table.concat({ tostring((...)) }, " ")) end, RaycastParams = { new = function() return {} end },
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, Random = RandomMock }
	local ih = M.new("Script"); ih.Name = "ItemHandler"; ih.Parent = SSS
	M.run(game, rd(NEW .. "patches/ItemHandler.v232-patched.lua"), ih, mods, env)
	local ms = M.new("Script"); ms.Name = "MeterItemServer"; ms.Parent = SSS
	M.run(game, rd(MET .. "MeterItemServer.lua"), ms, mods, env)
	local vs = M.new("Script"); vs.Name = "ItemsV2Server"; vs.Parent = SSS
	M.run(game, rd(NEW .. "ItemsV2Server.lua"), vs, mods, env)
	M.advance(0.2)
	return game
end

local function fighter(game, name, uid, pos)
	local p, ch = M.player(game, name, uid, pos)
	p:SetAttribute("InRound", true)
	local head = M.new("Part"); head.Name = "Head"; head.CFrame = CF.new(pos + V3.new(0, 1.5, 0)); head.Parent = ch
	ch.Humanoid.JumpHeight = 7.2
	ch.Humanoid.FloorMaterial = roblox.Enum.Material.Plastic
	game.Players.PlayerAdded:Fire(p)
	return p, ch
end
local function bot(game, name, pos)
	local m = M.character(name, pos, game.Workspace.Bots)
	m:SetAttribute("IsBot", true)
	local head = M.new("Part"); head.Name = "Head"; head.CFrame = CF.new(pos + V3.new(0, 1.5, 0)); head.Parent = m
	m.Humanoid.FloorMaterial = roblox.Enum.Material.Plastic
	return m
end
local seenKnock = setmetatable({}, { __mode = "k" })
local function scan(game)
	local list = {}
	for _, p in ipairs(game.Players:GetPlayers()) do if p.Character then table.insert(list, p.Character) end end
	for _, b in ipairs(game.Workspace.Bots:GetChildren()) do table.insert(list, b) end
	for _, c in ipairs(list) do
		local r = c:FindFirstChild("HumanoidRootPart")
		local k = r and r:FindFirstChild("SOPItemKnock")
		if k and seenKnock[c] == nil then seenKnock[c] = { v = k.Velocity, n = 1 } end
	end
end
local function step(game, secs) local n = math.ceil(secs / (1 / 60)) for _ = 1, n do M.advance(1 / 60) game.RunService.Heartbeat:Fire(1 / 60) scan(game) end end
local function knock(char) local k = char.HumanoidRootPart:FindFirstChild("SOPItemKnock") if k then return k.Velocity end local s2 = seenKnock[char] return s2 and s2.v end
local function clearKnock(char) seenKnock[char] = nil local k = char.HumanoidRootPart:FindFirstChild("SOPItemKnock") if k then k:Destroy() end end
local function hz(v) return v and V3.new(v.X, 0, v.Z).Magnitude or 0 end
local function act(game, plr, id, a) game.ReplicatedStorage.ItemRemotes.ItemAction.OnServerEvent:Fire(plr, id, a) end
local function meterAct(game, plr, tool, what) game.ReplicatedStorage.SOPMeterItemAction.OnServerEvent:Fire(plr, tool, what) end
local function fired(game, kind)
	local n = 0
	for _, f in ipairs(rawget(game.ReplicatedStorage.ItemRemotes.ItemFX, "__fired")) do if f[1] == kind then n += 1 end end
	return n
end
local function v2fired(game, kind, plr)
	local out = {}
	for _, f in ipairs(rawget(game.ReplicatedStorage.ItemsV2Event, "__fired")) do
		if f[1] == kind and (plr == nil or f.plr == plr or f.all) then table.insert(out, f) end
	end
	return out
end
local Ballistics = luau.load(s("ReplicatedStorage.ItemSystem.Ballistics"), { environment = setmetatable({ Vector3 = V3, CFrame = CF }, { __index = _G }) })()
local function giveRaw(game, char, id) return _G.SOPItemsV2.giveId(char, id) end
local give -- v254: defined after equip()
local function toolOf(char, id) for _, t in ipairs(char:GetChildren()) do if t.ClassName == "Tool" and t:GetAttribute("ItemId") == id then return t end end return nil end
local function equip(plr, char, id)
	local t = toolOf(char, id) or plr.Backpack:FindFirstChild(GEN.Items[id].tool)
	for _, o in ipairs(char:GetChildren()) do if o.ClassName == "Tool" and o ~= t then o.Parent = plr.Backpack end end
	if t then t.Parent = char end
	return t
end
-- v254: a new item waits in the backpack when the hand is busy; these item checks then hold it, as a player tapping its
-- hotbar slot would (the raw rule itself is checked with giveRaw)
give = function(game, char, id)
	local r = giveRaw(game, char, id)
	if r == "given" and toolOf(char, id) == nil then
		local plr = game:GetService("Players"):GetPlayerFromCharacter(char)
		if plr and plr.Backpack and plr.Backpack:FindFirstChild(GEN.Items[id].tool) then equip(plr, char, id) end
	end
	return r
end
local function shoot(game, U, uc, id, target, hold, charge)
	act(game, U, id, { phase = "start" })
	step(game, hold)
	local origin = uc.Head.Position + V3.new(0, 0, -1.2)
	local p = GEN.Items[id].proj
	local dir = Ballistics.solve(origin, target, Ballistics.speedFor(p, charge), p.gravity) or (target - origin).Unit
	act(game, U, id, { phase = "fire", origin = origin, dir = dir, charge = charge, nonce = math.random(1, 1e6) })
	step(game, 1.2)
end

-- ===================== 1. the roster table =====================
do
	local ids = { "Shield", "Sword", "Longbow", "Fireball", "SlamHammer", "Hookshot", "PhoenixFeather", "LaunchPad", "GustFan", "SwapBlaster", "TurboSoda", "BlackHoleBomb", "BananaPeel", "FreezeRay" }
	local n = 0 for _ in pairs(GEN.Items) do n += 1 end
	check(n == 14, "defs: exactly 14 items (got " .. n .. ")")
	local icons = rd("/home/user/tab/files/game/night/ICON-IDS.json")
	local allIcons, allRar = true, true
	for _, id in ipairs(ids) do
		local d = GEN.Items[id]
		if not d then check(false, "defs: has " .. id) else
			if not (d.action and d.ui and d.ui.action == d.action and icons:find('"' .. d.action .. '"', 1, true)) then allIcons = false print("  icon?", id) end
			if not (d.starter or GEN.RarityWeight[d.ui.rarity]) then allRar = false end
		end
	end
	check(allIcons, "defs: every item has an `action` mobile icon that exists in ICON-IDS.json (custom icons only)")
	check(allRar, "defs: every item but the starter Sword has a rarity weight")
	check(next(GEN.SelfAffect) == nil, "defs: SelfAffect is empty (no AOE / trap ever hits its owner)")
	-- numbers = the v229 ancestor's, except what ITEMS-REBUILD changes
	local function same(a, b, keys) for _, k in ipairs(keys) do if a[k] ~= b[k] then print("  diff", k, a[k], b[k]) return false end end return true end
	check(same(GEN.Items.Sword, OLD.Items.Sword, { "kind", "cooldown", "range", "arcDot", "knock", "lift", "maxTargets" }), "Sword = v229 Sword (knock 40, lift 0.45, cd 0.6, range 8)")
	check(same(GEN.Items.Longbow.proj, OLD.Items.Bow.proj, { "knockMin", "knockMax", "lift", "speedMin", "speedMax", "gravity" }) and GEN.Items.Longbow.uses == 5 and same(GEN.Items.Longbow, OLD.Items.Bow, { "cooldown", "chargeTime", "minCharge" }), "Longbow = v229 Bow, 5 arrows (22-56, lift 0.32)")
	check(same(GEN.Items.Fireball.proj, OLD.Items.Fireball.proj, { "blastRadius", "blastMax", "blastMin", "lift", "gravity" }) and GEN.Items.Fireball.uses == 2, "Fireball = v229 (radius 9, 24-50, lift 0.5, 2 throws)")
	local sh = GEN.Items.SlamHammer
	check(sh.windup == 0.45 and sh.knock == 38 and sh.lift == 0.75 and sh.range == 8 and sh.maxTargets == 6 and sh.cooldown == 1.6 and sh.uses == 3 and sh.arcDot == -1, "Slam Hammer = doc (wind-up 0.45, knock 38, lift 0.75, radius 8 all round, 6 targets, cd 1.6, 3 slams)")
	local hp, gh = GEN.Items.Hookshot.proj, OLD.Items.GrapplingHook.proj
	check(hp.pullSpeed == gh.pullSpeed and hp.climb == gh.climb and hp.speedMax == 150 and hp.life == 0.72 and hp.knockMax == 32 and hp.lift == 0.5 and GEN.Items.Hookshot.uses == 3, "Hookshot = v229 grapple (pull 80, climb 14, life 0.72) + yank 32 / lift 0.5, 3 shots")
	check(same(GEN.Items.LaunchPad.place, OLD.Items.JumpPad.place, { "up", "fwd", "life", "armTime", "radius", "maxPerOwner" }), "Launch Pad = v229 Jump Pad (up 66, fwd 54, 20 s)")
	check(same(GEN.Items.GustFan, OLD.Items.WindFan, { "range", "coneDot", "gustMax", "gustMin", "lift", "pulse" }), "Gust Fan = v229 Wind Fan cone (22, 0.72, 9-17, lift 0.12, every 0.45 s)")
	check(same(GEN.Items.SwapBlaster, OLD.Items.Swapper, { "kind", "range", "coneDeg", "uses" }), "Swap Blaster = v229 Swapper (range 120, 9 deg, 1 shot)")
	check(same(GEN.Items.TurboSoda, OLD.Items.EnergyDrink, { "duration", "speedMult", "jumpMult", "useTime", "uses" }), "Turbo Soda = v229 Energy Drink (8 s, x1.35, x1.5)")
	check(same(GEN.Items.BlackHoleBomb.proj, OLD.Items.GravityBomb.proj, { "pullRadius", "pullTime", "pullSpeed", "blastRadius", "blastMax", "blastMin", "lift" }), "Black Hole Bomb = v229 Gravity Bomb (pull 16 / 1.1 s, pop 20-36)")
	check(same(GEN.Items.BananaPeel.place, OLD.Items.BananaPeel.place, { "slip", "lift", "stun", "life", "maxPerOwner" }) and GEN.Items.BananaPeel.uses == 2, "Banana Peel = v229 (slip 38, lift 0.15, stun 0.9, 2 peels)")
	check(same(GEN.Items.FreezeRay, OLD.Items.FreezeRay, { "effect", "range", "coneDeg", "duration", "shatter", "uses" }), "Freeze Ray = v229 (45 studs, 12 deg, 1.5 s, x1.4 shatter, 2 zaps)")
	-- nothing hits harder than today's full bow shot (56)
	local worst, who = 0, ""
	for id, d in pairs(GEN.Items) do
		for _, v in ipairs({ d.knock or 0, d.gustMax or 0, d.proj and d.proj.knockMax or 0, d.proj and d.proj.blastMax or 0, d.place and d.place.slip or 0 }) do
			if v > worst then worst, who = v, id end
		end
	end
	check(worst <= 56 and who == "Longbow", ("balance: strongest single push is the Longbow's full draw (max %d, %s)"):format(worst, who))
	check(GEN.Items.Shield.kind == "meter" and GEN.Items.PhoenixFeather.kind == "meter" and GEN.Items.GustFan.kind == "meter", "Shield / Phoenix Feather / Gust Fan are meter items")
end

-- ===================== 2. Sword / Longbow / kill credit / used-up =====================
local T0 = os.clock()
do
	local game = newWorld()
	print(("  (world built in %.1f s)"):format(os.clock() - T0))
	local U, uc = fighter(game, "Hero", 1, V3.new(0, 3, 0))
	local V, vc = fighter(game, "Target", 2, V3.new(0, 3, -5))
	check(give(game, uc, "Sword") == "given", "give: Sword")
	local sword = toolOf(uc, "Sword") or U.Backpack:FindFirstChild("Sword")
	check(sword ~= nil and sword:GetAttribute("SOPStarter") == true and sword.CanBeDropped == false, "Sword: starter flag, can't be dropped")
	equip(U, uc, "Sword")
	act(game, U, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.3)
	local k = knock(vc)
	check(k ~= nil and math.abs(hz(k) - 40) < 0.6 and math.abs(k.Y - 40 * 0.45) < 0.6, ("Sword: hit pushes 40, lift 0.45 (got %.1f / %.1f)"):format(hz(k), k and k.Y or 0))
	check(vc:GetAttribute("LastKnocker") == 1, "Sword: kill credit (LastKnocker = the swinger)")
	clearKnock(vc)
	vc.HumanoidRootPart.CFrame = CF.new(0, 3, 6) -- behind
	step(game, 0.7)
	act(game, U, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.3)
	check(knock(vc) == nil, "Sword: a swing at nobody (target behind) pushes no one")
	check(fired(game, "use") >= 0 and sword.Parent ~= nil, "Sword: unlimited, still in hand after swings")

	-- Longbow
	vc.HumanoidRootPart.CFrame = CF.new(0, 3, -40) vc.Head.CFrame = CF.new(0, 4.5, -40)
	-- v254: you're holding the Sword, so the new Longbow waits in the backpack (it never steals your hand); equip it
	check(giveRaw(game, uc, "Longbow") == "given", "give: Longbow")
	check(toolOf(uc, "Longbow") == nil and U.Backpack:FindFirstChild("Longbow") ~= nil and toolOf(uc, "Sword") ~= nil, "v254: holding the Sword -> the Longbow goes to the backpack, the Sword stays in hand")
	local bow = equip(U, uc, "Longbow")
	check(bow ~= nil and bow:GetAttribute("Uses") == 5, "Longbow: 5 arrows")
	shoot(game, U, uc, "Longbow", vc.HumanoidRootPart.Position, 1.05, 1)
	k = knock(vc)
	check(k ~= nil and math.abs(hz(k) - 56) < 0.6, ("Longbow: full draw = 56 (got %.1f)"):format(hz(k)))
	check(bow:GetAttribute("Uses") == 4, "Longbow: 5 -> 4")
	for i = 1, 4 do clearKnock(vc) step(game, 0.8) shoot(game, U, uc, "Longbow", V3.new(20, 0, -20), 0.4, 0.4) end
	local uu = v2fired(game, "usedUp")
	check(#uu >= 1 and uu[#uu][2] == "Longbow", "Longbow: the 5th arrow fires the USED-UP moment (break FX + toast on every screen)")
	step(game, 0.6)
	check(bow.Parent == nil, "Longbow: then the tool is gone")
	local misses = 0 for _, f in ipairs(rawget(game.ReplicatedStorage.ItemRemotes.ItemFX, "__fired")) do if f[1] == "projEnd" then misses += 1 end end
	check(misses >= 5, "Longbow: every arrow (hit or miss) ends with a visible projEnd")
end

-- ===================== 3. Fireball / Black Hole Bomb / Slam Hammer: AOE, owner immunity =====================
do
	local game = newWorld()
	local U, uc = fighter(game, "Thrower", 1, V3.new(0, 3, 0))
	local V, vc = fighter(game, "Near", 2, V3.new(4, 3, -30))
	local W, wc = fighter(game, "Far", 3, V3.new(0, 3, -60))
	give(game, uc, "Fireball")
	shoot(game, U, uc, "Fireball", V3.new(0, 0, -30), 0.8, 1)
	local k = knock(vc)
	check(k ~= nil and hz(k) >= 24 - 0.5 and hz(k) <= 50 + 0.5, ("Fireball: blast pushes someone near the landing (%.1f within 24-50)"):format(hz(k)))
	check(knock(wc) == nil, "Fireball: someone 30 studs from the blast is not touched")
	check(vc:GetAttribute("LastKnocker") == 1, "Fireball: kill credit to the thrower")
	check(fired(game, "boom") >= 1, "Fireball: the boom effect fires (shock ring at the radius)")
	-- owner immunity: throw it at your own feet with an enemy next to you
	clearKnock(vc) clearKnock(uc)
	vc.HumanoidRootPart.CFrame = CF.new(2, 3, -2)
	step(game, 1)
	shoot(game, U, uc, "Fireball", V3.new(0, 0, -2.5), 0.45, 0.4)
	check(knock(vc) ~= nil, "Fireball at your own feet: the enemy next to you is blasted")
	check(knock(uc) == nil, "Fireball at your own feet: YOU are never blasted (owner immune)")
	step(game, 0.6)
	check(toolOf(uc, "Fireball") == nil and #v2fired(game, "usedUp") >= 1, "Fireball: 2 throws, then the used-up moment and it's gone")

	-- Black Hole Bomb at your own feet: pulls and pops the enemy, never you
	clearKnock(vc) clearKnock(uc)
	vc.HumanoidRootPart.CFrame = CF.new(5, 3, -3)
	give(game, uc, "BlackHoleBomb")
	shoot(game, U, uc, "BlackHoleBomb", V3.new(0, 0, -3), 0.6, 0.45)
	step(game, 1.6)
	check(knock(vc) ~= nil, "Black Hole Bomb: the enemy is pulled in then popped out")
	check(knock(uc) == nil and not uc.HumanoidRootPart:FindFirstChild("SOPGravPull"), "Black Hole Bomb: never pulls or pops its owner")
	check(vc:GetAttribute("LastKnocker") == 1, "Black Hole Bomb: kill credit")

	-- Slam Hammer: everyone within 8 on every side, not the owner, after the 0.45 s wind-up
	clearKnock(vc) clearKnock(wc) clearKnock(uc)
	vc.HumanoidRootPart.CFrame = CF.new(0, 3, 5) -- BEHIND (slam is all round)
	wc.HumanoidRootPart.CFrame = CF.new(0, 3, -12) -- out of reach
	give(game, uc, "SlamHammer")
	equip(U, uc, "SlamHammer")
	step(game, 0.1)
	act(game, U, "SlamHammer", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.3)
	check(knock(vc) == nil, "Slam Hammer: nothing lands during the 0.45 s wind-up (telegraph)")
	step(game, 0.5)
	k = knock(vc)
	check(k ~= nil and math.abs(hz(k) - 38) < 0.6 and math.abs(k.Y - 38 * 0.75) < 0.8, ("Slam Hammer: someone BEHIND you within 8 gets 38, lift 0.75 (got %.1f / %.1f)"):format(hz(k), k and k.Y or 0))
	check(knock(wc) == nil, "Slam Hammer: 12 studs away is out of reach")
	check(knock(uc) == nil, "Slam Hammer: the owner is never hit")
	local ham = toolOf(uc, "SlamHammer")
	check(ham and ham:GetAttribute("Uses") == 2, "Slam Hammer: 3 slams -> 2")
end

-- ===================== 4. Hookshot / Swap Blaster / Freeze Ray / Turbo Soda =====================
do
	local game = newWorld()
	local U, uc = fighter(game, "Hooker", 1, V3.new(0, 10, 0))
	local V, vc = fighter(game, "Fish", 2, V3.new(0, 10, -40))
	give(game, uc, "Hookshot")
	local hs = toolOf(uc, "Hookshot")
	shoot(game, U, uc, "Hookshot", vc.HumanoidRootPart.Position, 0.35, 1)
	local k = knock(vc)
	check(k ~= nil and k.Z > 0 and math.abs(hz(k) - 32) < 0.6, ("Hookshot on a player: YANKS them toward you with 32 (got %.1f, z %.1f)"):format(hz(k), k and k.Z or 0))
	check(vc:GetAttribute("LastKnocker") == 1, "Hookshot yank: kill credit")
	check(fired(game, "hook") >= 1, "Hookshot yank: the taut-line effect fires")
	local cb = hs:FindFirstChild("Hookshot_clawbase_C4D0E2")
	local pr = hs:FindFirstChild("Hookshot_prong_FFBE1E")
	check(cb.Transparency == 1 and pr.Transparency == 1, "Hookshot: the claw (base + 3 prongs) leaves the gun while it flies")
	step(game, 2.5)
	check(cb.Transparency == 0 and pr.Transparency == 0, "Hookshot: the claw is back on the gun after the shot")
	-- the world: reel yourself in
	clearKnock(vc)
	step(game, 1.3)
	local before = fired(game, "grapple")
	shoot(game, U, uc, "Hookshot", V3.new(30, 0, -30), 0.35, 1)
	check(fired(game, "grapple") == before + 1 and knock(vc) == nil, "Hookshot on the ground/pillar: reels YOU in (grapple), pushes nobody")
	-- shielded target: clanks off, shot spent, nobody moves
	step(game, 3)
	local Sh, shc = fighter(game, "Turtle", 3, V3.new(0, 10, -30))
	vc.HumanoidRootPart.CFrame = CF.new(60, 10, 0)
	give(game, shc, "Shield")
	local shield = toolOf(shc, "Shield")
	meterAct(game, Sh, shield, "start")
	step(game, 0.1)
	check(shc:FindFirstChild("SOPShield") ~= nil, "Shield: raised = protected (SOPShield)")
	local usesBefore = hs:GetAttribute("Uses")
	shoot(game, U, uc, "Hookshot", shc.HumanoidRootPart.Position, 0.35, 1)
	check(knock(shc) == nil and hs:GetAttribute("Uses") == usesBefore - 1, "Hookshot vs a raised Shield: clanks off (no yank), the shot is spent")
	check(shield:GetAttribute("MeterBlockSeq") ~= nil, "Hookshot vs Shield: the block is shown (and costs meter)")
	meterAct(game, Sh, shield, "stop")
	step(game, 0.2)

	-- Swap Blaster: swaps places, credit; vs Shield = fizzle, charge kept
	uc.HumanoidRootPart.CFrame = CF.new(-60, 10, 60) vc.HumanoidRootPart.CFrame = CF.new(-80, 10, 60) -- out of the way
	local A, ac = fighter(game, "Swapper", 4, V3.new(0, 10, 20))
	local B, bc = fighter(game, "Victim", 5, V3.new(0, 10, -10))
	give(game, ac, "SwapBlaster")
	local sb = toolOf(ac, "SwapBlaster")
	meterAct(game, Sh, shield, "start") step(game, 0.05)
	shc.HumanoidRootPart.CFrame = CF.new(0, 10, -5)
	act(game, A, "SwapBlaster", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.2)
	check(sb.Parent ~= nil and sb:GetAttribute("Uses") == 1, "Swap Blaster vs a raised Shield (nearest in the cone): fizzles, charge kept")
	meterAct(game, Sh, shield, "stop")
	shc.HumanoidRootPart.CFrame = CF.new(50, 10, 50)
	step(game, 0.8)
	local a0, b0 = ac.HumanoidRootPart.Position, bc.HumanoidRootPart.Position
	act(game, A, "SwapBlaster", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.2)
	check((ac.HumanoidRootPart.Position - (b0 + V3.new(0, 3, 0))).Magnitude < 0.1 and (bc.HumanoidRootPart.Position - (a0 + V3.new(0, 3, 0))).Magnitude < 0.1, "Swap Blaster: you and the target swap places")
	check(bc:GetAttribute("LastKnocker") == 4, "Swap Blaster: counts as your knock (credit)")
	step(game, 0.5)
	check(sb.Parent == nil, "Swap Blaster: 1 shot, then used up")

	-- Freeze Ray: frozen 1.5 s; vs Shield = fizzle, zap kept
	local F, fc = fighter(game, "Freezer", 6, V3.new(100, 10, 0))
	local G, gc = fighter(game, "Ice", 7, V3.new(100, 10, -20))
	give(game, fc, "FreezeRay")
	local fr = toolOf(fc, "FreezeRay")
	act(game, F, "FreezeRay", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.1)
	check((gc:GetAttribute("SOPFrozenUntil") or 0) > os.clock() or gc:FindFirstChild("SOPIce") ~= nil or (gc:GetAttribute("SOPFrozenUntil") or 0) > 0, "Freeze Ray: the target is frozen")
	check(fr:GetAttribute("Uses") == 1, "Freeze Ray: 2 zaps -> 1")
	check(gc:GetAttribute("LastKnocker") == 6, "Freeze Ray: credit")
	step(game, 2)
	shc.HumanoidRootPart.CFrame = CF.new(100, 10, -10)
	meterAct(game, Sh, shield, "start") step(game, 0.05)
	act(game, F, "FreezeRay", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.1)
	check(fr.Parent ~= nil and fr:GetAttribute("Uses") == 1 and (shc:GetAttribute("SOPFrozenUntil") or 0) == 0, "Freeze Ray vs a raised Shield: fizzles, the zap is KEPT (patched; was spent in v229)")
	meterAct(game, Sh, shield, "stop")

	-- Turbo Soda (the v229 Energy Drink code, renamed)
	local D, dc = fighter(game, "Drinker", 8, V3.new(-100, 10, 0))
	give(game, dc, "TurboSoda")
	local soda = toolOf(dc, "TurboSoda")
	act(game, D, "TurboSoda", { phase = "use" })
	step(game, 0.9)
	local CU = nil
	for m, src in pairs({}) do end
	check(fired(game, "energy") >= 1, "Turbo Soda: the speed boost runs (energy effect after the 0.75 s drink)")
	check(dc.Humanoid.WalkSpeed > 16 * 1.3, ("Turbo Soda: walk speed x1.35 (%.1f)"):format(dc.Humanoid.WalkSpeed))
	step(game, 0.5)
	check(soda.Parent == nil and #v2fired(game, "usedUp") >= 1, "Turbo Soda: the can is used up visibly (break moment), then gone")
end

-- ===================== 5. Shield costs / Phoenix Feather / Gust Fan / Launch Pad / Banana Peel =====================
do
	local game = newWorld()
	local MI = _G.SOPMeterItem
	local A, ac = fighter(game, "Attacker", 1, V3.new(0, 3, 0))
	local S, sc = fighter(game, "Shieldy", 2, V3.new(0, 3, -5))
	give(game, sc, "Shield")
	local sh = toolOf(sc, "Shield")
	step(game, 0.05)
	check(sh:GetAttribute("MeterValue") == 100 and sh:GetAttribute("MeterState") == "ready", "Shield: arrives at 100 %")
	meterAct(game, S, sh, "start")
	step(game, 0.05)
	give(game, ac, "Sword") equip(A, ac, "Sword")
	local v0, t0 = MI.value(sh), M.now()
	act(game, A, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.05)
	local drain = (M.now() - t0) * 100 / 7
	check(knock(sc) == nil, "Shield raised: the Sword hit is blocked (no push)")
	check(math.abs((v0 - MI.value(sh)) - drain - 8) < 0.6, ("Shield: a blocked Sword hit costs 8 %% (%.2f)"):format(v0 - MI.value(sh) - drain))
	-- heavy: Slam Hammer
	step(game, 0.4)
	give(game, ac, "SlamHammer") equip(A, ac, "SlamHammer")
	step(game, 0.05)
	act(game, A, "SlamHammer", { phase = "swing", dir = V3.new(0, 0, -1) })
	step(game, 0.4)
	v0, t0 = MI.value(sh), M.now()
	step(game, 0.15)
	drain = (M.now() - t0) * 100 / 7
	check(knock(sc) == nil and math.abs((v0 - MI.value(sh)) - drain - 15) < 0.8, ("Shield: a blocked Slam Hammer costs 15 %% (heavy) (%.2f)"):format(v0 - MI.value(sh) - drain))
	meterAct(game, S, sh, "stop")
	step(game, 0.1)
	check(sc:FindFirstChild("SOPShield") == nil and sh:GetAttribute("MeterState") == "waiting", "Shield: lowered = not protected, recharge waits 1.25 s")
	-- heavy: a Fireball blast
	step(game, 8)
	meterAct(game, S, sh, "start")
	step(game, 0.05)
	give(game, ac, "Fireball") equip(A, ac, "Fireball")
	ac.HumanoidRootPart.CFrame = CF.new(0, 3, 30) ac.Head.CFrame = CF.new(0, 4.5, 30)
	act(game, A, "Fireball", { phase = "start" })
	step(game, 0.65)
	local blk = sh:GetAttribute("MeterBlockSeq") or 0
	v0, t0 = MI.value(sh), M.now()
	local origin = ac.Head.Position + V3.new(0, 0, -1.2)
	local pj = GEN.Items.Fireball.proj
	act(game, A, "Fireball", { phase = "fire", origin = origin, dir = Ballistics.solve(origin, V3.new(0, 0, -7), Ballistics.speedFor(pj, 1), pj.gravity), charge = 1, nonce = 77 })
	local landed = false
	for _ = 1, 90 do step(game, 1 / 60) if (sh:GetAttribute("MeterBlockSeq") or 0) > blk then landed = true break end end
	drain = (M.now() - t0) * 100 / 7
	check(landed and knock(sc) == nil and math.abs((v0 - MI.value(sh)) - drain - 15) < 0.8, ("Shield: a blocked Fireball blast costs 15 %% (heavy) (%.2f)"):format(v0 - MI.value(sh) - drain))
	meterAct(game, S, sh, "stop")

	-- Phoenix Feather
	local P, pc = fighter(game, "Phoenix", 3, V3.new(50, 3, 0))
	give(game, pc, "PhoenixFeather")
	local fe = toolOf(pc, "PhoenixFeather")
	meterAct(game, P, fe, "start")
	step(game, 1)
	check(MI.value(fe) == 100 and not pc.HumanoidRootPart:FindFirstChild("SOPFeatherFlap"), "Feather: held on the ground = ready, NO drain, no flap")
	pc.Humanoid.FloorMaterial = roblox.Enum.Material.Air
	pc.HumanoidRootPart.AssemblyLinearVelocity = V3.new(0, -30, 0)
	step(game, 0.05)
	local g = pc.HumanoidRootPart:FindFirstChild("SOPFeatherGlide")
	check(g ~= nil and g.Velocity.Y == -9, "Feather: holding while falling = GLIDE (fall speed capped at 9)")
	step(game, 1)
	check(math.abs(MI.value(fe) - 80) < 1.5, ("Feather: gliding drains 5 s of fuel (1 s -> %.1f %%)"):format(MI.value(fe)))
	meterAct(game, P, fe, "stop")
	step(game, 0.05)
	check(pc.HumanoidRootPart:FindFirstChild("SOPFeatherGlide") == nil, "Feather: let go = glide off")
	local before = MI.value(fe)
	meterAct(game, P, fe, "start")
	step(game, 0.02)
	local fl = pc.HumanoidRootPart:FindFirstChild("SOPFeatherFlap")
	check(fl ~= nil and math.abs(fl.Velocity.Y - 50) < 0.01, "Feather: pressing in the air = a FLAP (up 50)")
	check(math.abs((before - MI.value(fe)) - 20) < 1, ("Feather: a flap costs 20 %% (%.1f)"):format(before - MI.value(fe)))
	check(#v2fired(game, "flap") >= 1, "Feather: the flap effect is sent to every screen")
	step(game, 0.3)
	meterAct(game, P, fe, "stop") step(game, 0.4) meterAct(game, P, fe, "start") step(game, 0.02)
	meterAct(game, P, fe, "stop") step(game, 0.4) meterAct(game, P, fe, "start")
	step(game, 4)
	check(fe:GetAttribute("UsedUp") == true and #v2fired(game, "usedUp") >= 1, "Feather: empty = it burns out (used-up moment)")
	step(game, 0.5)
	check(fe.Parent == nil and pc.HumanoidRootPart:FindFirstChild("SOPFeatherGlide") == nil, "Feather: then it's gone, and so is the glide")

	-- Gust Fan
	local F, fc = fighter(game, "Fanner", 4, V3.new(-50, 3, 0))
	local X, xc = fighter(game, "InFront", 5, V3.new(-50, 3, -10))
	local Y, yc = fighter(game, "Behind", 6, V3.new(-50, 3, 5))
	local Z, zc = fighter(game, "Side", 7, V3.new(-40, 3, 0))
	give(game, fc, "GustFan")
	local fan = toolOf(fc, "GustFan")
	meterAct(game, F, fan, "start")
	step(game, 0.1)
	local k = knock(xc)
	local expect = 17 + (9 - 17) * (10 / 22)
	check(k ~= nil and math.abs(hz(k) - expect) < 0.6 and math.abs(k.Y - expect * 0.12) < 0.3, ("Gust Fan: someone 10 studs in front is blown back %.1f (v229 falloff 17->9, got %.1f)"):format(expect, hz(k)))
	check(knock(yc) == nil and knock(zc) == nil, "Gust Fan: nobody behind or beside (outside the cone) is touched")
	check(knock(fc) == nil, "Gust Fan: never pushes its owner")
	check(xc:GetAttribute("LastKnocker") == 4, "Gust Fan: kill credit")
	check(fired(game, "gust") >= 1, "Gust Fan: the wind effect shows while blowing")
	clearKnock(xc)
	step(game, 0.5)
	check(knock(xc) ~= nil, "Gust Fan: steady pulses while held (every 0.45 s)")
	meterAct(game, F, fan, "stop")
	step(game, 0.1)
	check(fired(game, "gustEnd") >= 1 and math.abs(MI.value(fan) - (100 - 0.6 * 100 / 3)) < 2, ("Gust Fan: let go = wind stops; fuel only used while blowing (%.1f %% left)"):format(MI.value(fan)))
	meterAct(game, F, fan, "start")
	step(game, 2.6)
	check(fan:GetAttribute("UsedUp") == true, "Gust Fan: 3 s of wind in total, then it sputters out (used up)")

	-- Launch Pad + Banana Peel
	local L, lc = fighter(game, "Placer", 8, V3.new(0, 3, 100))
	local E, ec = fighter(game, "Enemy", 9, V3.new(30, 3, 100))
	give(game, lc, "BananaPeel")
	local peel = toolOf(lc, "BananaPeel")
	act(game, L, "BananaPeel", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.8)
	check(peel:GetAttribute("Uses") == 1, "Banana Peel: dropped (2 -> 1)")
	-- the owner walks over their own peel: nothing
	lc.HumanoidRootPart.CFrame = CF.new(0, 3, 97)
	step(game, 0.5)
	check(knock(lc) == nil, "Banana Peel: its owner can walk on it (owner immune; v229 caught you after 1 s)")
	lc.HumanoidRootPart.CFrame = CF.new(0, 3, 110)
	ec.HumanoidRootPart.CFrame = CF.new(0, 3, 97)
	step(game, 0.5)
	k = knock(ec)
	check(k ~= nil and ec:GetAttribute("LastKnocker") == 8, ("Banana Peel: an enemy who steps on it slips (push %.1f) and the owner gets the credit"):format(hz(k)))
	give(game, lc, "LaunchPad")
	local pad = toolOf(lc, "LaunchPad")
	act(game, L, "LaunchPad", { phase = "use", dir = V3.new(0, 0, -1) })
	step(game, 0.3)
	check(pad:GetAttribute("UsedUp") == true and #v2fired(game, "usedUp") >= 1, "Launch Pad: set down (1 use), the tool shows its used-up moment")
	local placed = false
	for _, d in ipairs(game.Workspace:GetDescendants()) do if d.Name == "LaunchPad_body_FFFFFF" and d.Parent and d.Parent.ClassName == "Model" then placed = true end end
	check(placed, "Launch Pad: the pad model sits on the ground (built from the tool's own parts)")
end

-- ===================== 6. the giving rule =====================
do
	local game = newWorld()
	local V2 = _G.SOPItemsV2
	-- weighted by rarity (Common 10, Rare 6, Epic 3), never the starter
	local rng = RandomMock.new(4242)
	local cnt, N = {}, 18600
	for _ = 1, N do local id = V2.pick(rng) cnt[id] = (cnt[id] or 0) + 1 end
	local total = 0
	for id, d in pairs(GEN.Items) do if not d.starter then total += GEN.RarityWeight[d.ui.rarity] end end
	local ok, worst = true, 0
	for id, d in pairs(GEN.Items) do
		if not d.starter then
			local exp = N * GEN.RarityWeight[d.ui.rarity] / total
			local err = math.abs((cnt[id] or 0) - exp) / exp
			worst = math.max(worst, err)
			if err > 0.12 then ok = false print("  pick", id, cnt[id], exp) end
		end
	end
	check(ok, ("giving: weighted by rarity, every item within 12 %% of its weight (worst %.1f %%; total weight %d)"):format(worst * 100, total))
	check(cnt.Sword == nil, "giving: the starter Sword is never a random grant")
	check((cnt.Longbow or 0) > 2.5 * (cnt.SlamHammer or 1), "giving: a Common (Longbow) comes ~3.3x as often as an Epic (Slam Hammer)")
	-- cap 6 held, the Sword not counted
	local U, uc = fighter(game, "Collector", 1, V3.new(0, 3, 0))
	local ids = { "Longbow", "Fireball", "Hookshot", "LaunchPad", "TurboSoda", "BananaPeel" }
	local allGiven = true
	for _, id in ipairs(ids) do if give(game, uc, id) ~= "given" then allGiven = false end end
	check(allGiven, "giving: 6 different items fit")
	check(give(game, uc, "FreezeRay") == "full", "giving: a 7th is refused (cap 6)")
	local toast = false for _, f in ipairs(rawget(game.ReplicatedStorage.RoundUIEvent, "__fired")) do if f[1] == "BackpackFull" and tostring(f[2]):find("6") then toast = true end end
	check(toast, "giving: the player is told 'Backpack full! (6 items)'")
	check(give(game, uc, "Sword") == "given", "giving: the starter Sword still comes on top of a full 6 (not counted)")
	-- duplicate = refill, never a second tool
	local bow = toolOf(uc, "Longbow") or U.Backpack:FindFirstChild("Longbow")
	bow:SetAttribute("Uses", 1)
	local cards0 = #v2fired(game, "card", U)
	check(give(game, uc, "Longbow") == "refill", "giving: a duplicate tops the held one up instead of a second tool")
	local n = 0 for _, c in ipairs({ uc, U.Backpack }) do for _, x in ipairs(c:GetChildren()) do if x:GetAttribute("ItemId") == "Longbow" then n += 1 end end end
	check(n == 1 and bow:GetAttribute("Uses") == 5, "giving: still one Longbow, back to 5 arrows")
	local cs = v2fired(game, "card", U)
	check(#cs == cards0 + 1 and cs[#cs][2] == "Longbow" and cs[#cs][3] == true, "giving: the receive card says +REFILL")
	-- meter refill
	local S, sc = fighter(game, "Shielder", 2, V3.new(20, 3, 0))
	give(game, sc, "Shield")
	local sh = toolOf(sc, "Shield")
	step(game, 0.05)
	game.ReplicatedStorage.SOPMeterItemAction.OnServerEvent:Fire(S, sh, "start")
	step(game, 3)
	game.ReplicatedStorage.SOPMeterItemAction.OnServerEvent:Fire(S, sh, "stop")
	step(game, 0.1)
	local low = sh:GetAttribute("MeterValue")
	give(game, sc, "Shield")
	step(game, 0.05)
	check(low < 60 and sh:GetAttribute("MeterValue") == 100, ("giving: a duplicate Shield refills the meter (%.0f -> 100)"):format(low))
	-- a new item gets its own card
	cs = v2fired(game, "card", S)
	check(#cs >= 1 and cs[1][2] == "Shield" and cs[1][3] == false, "giving: a new item sends its receive card (name + icon + verb, client side)")
	-- starter Sword at GO! (RoundFrozen cleared), once
	local G, gc = fighter(game, "Newbie", 3, V3.new(40, 3, 0))
	G:SetAttribute("RoundFrozen", true)
	step(game, 0.1)
	G:SetAttribute("RoundFrozen", nil)
	step(game, 0.1)
	local sw = G.Backpack:FindFirstChild("Sword")
	check(sw ~= nil and sw:GetAttribute("SOPStarter") == true, "giving: everyone gets the Sword at GO!")
	G:SetAttribute("RoundFrozen", true) step(game, 0.05) G:SetAttribute("RoundFrozen", nil) step(game, 0.1)
	local ns = 0 for _, x in ipairs(G.Backpack:GetChildren()) do if x.Name == "Sword" then ns += 1 end end
	check(ns == 1, "giving: never a second Sword")
	-- without the RoundSystem patch: RoundSystem's own uniform grant (a template clone put in the hand) is still a refill
	local tpl = game.ServerStorage.Items:FindFirstChild("Fireball")
	give(game, gc, "Fireball")
	local before = toolOf(gc, "Fireball") or G.Backpack:FindFirstChild("Fireball")
	before:SetAttribute("Uses", 1)
	local clone = tpl:Clone()
	clone.Parent = gc
	step(game, 0.1)
	local nf = 0 for _, c in ipairs({ gc, G.Backpack }) do for _, x in ipairs(c:GetChildren()) do if x:GetAttribute("ItemId") == "Fireball" then nf += 1 end end end
	check(nf == 1 and before:GetAttribute("Uses") == 2, "unpatched RoundSystem path: a duplicate grant still becomes a refill (no second tool)")
	-- bots: grants go to the BotBackpack, same cap
	local b = bot(game, "Bot1", V3.new(0, 3, 50))
	local r1 = { V2.giveToModel(b) }
	local bb = game.ServerStorage:FindFirstChild("BotBackpacks")
	local inBB = 0 if bb then for _, f in ipairs(bb:GetChildren()) do inBB += #f:GetChildren() end end
	check(r1[1] == "given" and inBB == 1, "giving: a bot's item goes to its BotBackpack (v61 rule)")
	for _ = 1, 40 do V2.giveToModel(b) end
	inBB = 0 for _, f in ipairs(bb:GetChildren()) do inBB += #f:GetChildren() end
	check(inBB <= 6, ("giving: bots stop at 6 too (%d held)"):format(inBB))
	-- the RoundSystem patch compiles and only hands off
	local rsrc = rd(NEW .. "patches/RoundSystem.v232-patched.lua")
	local okc = pcall(function() luau.compile(rsrc) end)
	local _, added = rsrc:gsub("%[ItemsV2%]", "")
	check(okc and added == 1, "RoundSystem patch: compiles, exactly 1 added line (hand-off to ItemsV2 when present)")
	local gri = rsrc:match("local function giveRandomItem%(player%)(.-)\nend\n")
	check(gri and gri:find("ItemCap.isFull", 1, true) and gri:find('"ItemReceived"', 1, true) and not gri:find("ItemsV2", 1, true),
		"RoundSystem patch: giveRandomItem untouched (cap toast + ItemReceived for FirstItemTip / pickup effects still fire)")
	local orig = s("ServerScriptService.RoundSystem")
	local stripped = rsrc:gsub("\t[^\n]-%[ItemsV2%][^\n]*\n", "", 1)
	check(stripped == orig, "RoundSystem patch: removing the one line gives back the live RoundSystem byte for byte")
end

-- ===================== 7. bots use items (BotUseItem, the same path BotAI calls) =====================
do
	local game = newWorld()
	local MI = _G.SOPMeterItem
	local use = game.ServerScriptService.BotUseItem
	local P, pc = fighter(game, "Kid", 1, V3.new(0, 3, -6))
	local function botWith(name, pos, id)
		local b = bot(game, name, pos)
		b:SetAttribute("Frozen", nil)
		_G.SOPItemsV2.giveId(b, id)
		local bb = game.ServerStorage.BotBackpacks
		for _, f in ipairs(bb:GetChildren()) do for _, t2 in ipairs(f:GetChildren()) do if t2:GetAttribute("ItemId") == id then t2.Parent = b end end end
		step(game, 0.05)
		return b, toolOf(b, id)
	end
	-- BotAI's own item -> use mapping (copied from its source) covers every roster item with a branch BotAI has
	local botSrc = s("ServerScriptService.BotAI")
	check(botSrc:find('(id == "Shield" and "defend")', 1, true) ~= nil, "BotAI (v231) still maps item kinds the same way (charge/throw = ranged, melee, target = swap, Shield = defend)")
	local handled = { ranged = true, melee = true, swap = true, defend = true, self = true }
	local allOk = true
	for id, d in pairs(GEN.Items) do
		local u = (d.kind == "charge" or d.kind == "throw") and "ranged" or (d.kind == "melee" and "melee") or (d.kind == "target" and "swap") or (id == "Shield" and "defend") or "self"
		if d.bot and d.bot.use then u = d.bot.use end
		if not (handled[u] or botSrc:find('info.use == "' .. u .. '"', 1, true) or botSrc:find('inf.use == "' .. u .. '"', 1, true)) then allOk = false print("  bot use?", id, u) end
	end
	check(allOk, "bots: every roster item maps to a use BotAI already has a branch for (no BotAI change needed)")

	local b1 = botWith("SwordBot", V3.new(0, 3, 0), "Sword")
	check(use:Invoke(b1, "Sword", { phase = "swing", dir = V3.new(0, 0, -1) }) == true, "bot Sword: swings")
	step(game, 0.2)
	local k = knock(pc)
	check(k ~= nil and math.abs(hz(k) - 40) < 0.6 and pc:GetAttribute("LastKnocker") == 0 and pc:GetAttribute("LastHitBy") == "SwordBot", "bot Sword: pushes 40 and the bot is credited as the hitter")
	b1.Parent = nil clearKnock(pc)

	local b2 = botWith("BowBot", V3.new(0, 10, 40), "Longbow")
	pc.HumanoidRootPart.CFrame = CF.new(0, 10, 0)
	use:Invoke(b2, "Longbow", { phase = "start" })
	step(game, 1.05)
	local origin = b2.Head.Position + V3.new(0, 0, -1.2)
	local pj = GEN.Items.Longbow.proj
	local okb = use:Invoke(b2, "Longbow", { phase = "fire", origin = origin, dir = Ballistics.solve(origin, pc.HumanoidRootPart.Position, Ballistics.speedFor(pj, 1), pj.gravity), charge = 1 })
	step(game, 1)
	check(okb == true and knock(pc) ~= nil, "bot Longbow: draws, fires and hits")
	b2.Parent = nil clearKnock(pc)

	local b3, bsh = botWith("ShieldBot", V3.new(30, 3, 0), "Shield")
	check(use:Invoke(b3, "Shield", { phase = "use" }) == true, "bot Shield: raises it (BotAI 'defend')")
	step(game, 0.1)
	check(b3:FindFirstChild("SOPShield") ~= nil and bsh:GetAttribute("MeterState") == "active", "bot Shield: protected while raised")
	step(game, 2.6)
	check(b3:FindFirstChild("SOPShield") == nil and bsh:GetAttribute("MeterState") ~= "active", "bot Shield: lowers itself after 1.5-2.5 s (no turtling forever)")
	MI.spend(bsh, (MI.value(bsh) or 0) - 30)
	check(use:Invoke(b3, "Shield", { phase = "use" }) == false, "bot Shield: won't raise under 40 % meter")
	b3.Parent = nil

	local b4, bfan = botWith("FanBot", V3.new(0, 3, 4), "GustFan")
	pc.HumanoidRootPart.CFrame = CF.new(0, 3, -6)
	check(use:Invoke(b4, "GustFan", { phase = "use", dir = V3.new(0, 0, -1) }) == true, "bot Gust Fan: switches it on, pointed at the target")
	step(game, 0.2)
	check(knock(pc) ~= nil and pc:GetAttribute("LastHitBy") == "FanBot", "bot Gust Fan: blows the target back, credited")
	step(game, 2)
	check(bfan:GetAttribute("MeterState") ~= "active" and next(_G.SOPItemsV2.fans) == nil, "bot Gust Fan: stops by itself after 1-1.6 s")
	b4.Parent = nil clearKnock(pc)

	local b5, bfe = botWith("FeatherBot", V3.new(60, 3, 0), "PhoenixFeather")
	b5.Humanoid.FloorMaterial = roblox.Enum.Material.Air
	b5.HumanoidRootPart.AssemblyLinearVelocity = V3.new(0, -40, 0)
	local okf = use:Invoke(b5, "PhoenixFeather", { phase = "use", dir = V3.new(0.89, 0.45, 0) })
	step(game, 0.02)
	local fl = b5.HumanoidRootPart:FindFirstChild("SOPFeatherFlap")
	check(okf == true and fl ~= nil and fl.Velocity.Y == 50 and fl.Velocity.X > 20, "bot Phoenix Feather (BotAI knock-recovery call): flaps up AND back toward its pillar")
	check(math.abs(MI.value(bfe) - 80) < 1, "bot Phoenix Feather: the flap costs the same 20 % fuel")
	step(game, 0.3)
	check(b5.HumanoidRootPart:FindFirstChild("SOPFeatherGlide") ~= nil, "bot Phoenix Feather: then glides down slowly")
	b5.Parent = nil

	local b6 = botWith("ZapBot", V3.new(0, 3, 20), "FreezeRay")
	pc.HumanoidRootPart.CFrame = CF.new(0, 3, 0)
	check(use:Invoke(b6, "FreezeRay", { phase = "use", dir = V3.new(0, 0, -1) }) == true and (pc:GetAttribute("SOPFrozenUntil") or 0) > 0, "bot Freeze Ray: zaps and freezes")
	b6.Parent = nil
	local b7 = botWith("PeelBot", V3.new(-30, 3, 0), "BananaPeel")
	check(use:Invoke(b7, "BananaPeel", { phase = "use" }) == true, "bot Banana Peel: drops a peel")
	local b8 = botWith("PadBot", V3.new(-60, 3, 0), "LaunchPad")
	check(use:Invoke(b8, "LaunchPad", { phase = "use", dir = V3.new(1, 0, 0) }) == true, "bot Launch Pad: sets it down (BotAI's pad hop)")
	local b9 = botWith("HookBot", V3.new(-90, 10, 0), "Hookshot")
	use:Invoke(b9, "Hookshot", { phase = "start" })
	step(game, 0.35)
	local o9 = b9.Head.Position
	check(use:Invoke(b9, "Hookshot", { phase = "fire", origin = o9, dir = (V3.new(-90, 0, -30) - o9).Unit, charge = 1 }) == true, "bot Hookshot: fires the claw (BotAI's grapple plan)")
	-- a player can't drive the bot path, and the bot path can't drive a player's meter item
	local myFe = nil
	_G.SOPItemsV2.giveId(pc, "PhoenixFeather")
	myFe = toolOf(pc, "PhoenixFeather")
	check(MI.start(myFe, pc) == false, "meter bot API refuses a player's tool (players only through their own remote)")
end

-- ===================== v254: a new item never steals your hand =====================
do
	local game = newWorld()
	local H, hc = fighter(game, "Holder", 31, V3.new(200, 3, 0))
	step(game, 0.2)
	check(giveRaw(game, hc, "Sword") == "given", "v254 setup: Sword")
	local sw = equip(H, hc, "Sword")
	step(game, 0.1)
	check(giveRaw(game, hc, "Fireball") == "given" and toolOf(hc, "Fireball") == nil and H.Backpack:FindFirstChild(GEN.Items.Fireball.tool) ~= nil and toolOf(hc, "Sword") == sw, "v254 giveId: holding the Sword -> the new Fireball goes to the backpack, the Sword stays in hand")
	-- RoundSystem's own timed give (untouched): clone into the character + EquipTool; Roblox moves the held tool to the backpack
	local t1 = M.new("Tool"); t1.Name = GEN.Items.Hookshot.tool; t1:SetAttribute("ItemId", "Hookshot")
	t1.Parent = hc
	hc.Humanoid:EquipTool(t1)
	sw.Parent = H.Backpack
	step(game, 0.1)
	check(sw.Parent == hc and t1.Parent == H.Backpack, "v254 RoundSystem give: holding the Sword -> new item to the backpack, the Sword re-equipped")
	sw.Parent = H.Backpack
	step(game, 0.1)
	local t2 = M.new("Tool"); t2.Name = GEN.Items.LaunchPad.tool; t2:SetAttribute("ItemId", "LaunchPad")
	t2.Parent = hc
	hc.Humanoid:EquipTool(t2)
	step(game, 0.1)
	check(t2.Parent == hc and sw.Parent == H.Backpack, "v254 RoundSystem give: empty hand -> the new item is equipped")
	t2.Parent = H.Backpack
	step(game, 0.1)
	check(giveRaw(game, hc, "BananaPeel") == "given" and toolOf(hc, "BananaPeel") ~= nil, "v254 giveId: empty hand -> the new item is equipped")
	local fb = H.Backpack:FindFirstChild(GEN.Items.Fireball.tool)
	equip(H, hc, "Fireball")
	step(game, 0.1)
	check(fb ~= nil and fb.Parent == hc, "v254: equipping a backpack item yourself is never undone")
end

print(("ItemsV2 tests: %d failed"):format(M.fails))
for _, e in ipairs(M.errors) do print("ERR", e) end
for i, w in ipairs(WARNS) do if i <= 8 then print("WARN", w) end end
