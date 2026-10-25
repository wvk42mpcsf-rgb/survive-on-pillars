-- harness_v60.luau [old|new]: Judas lands behind on ground; coin route refused; bot KO counts once; item cap 20.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local CF = roblox.CFrame
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v60/"
local function src(n)
	if MODE == "new" and fs.isFile(B .. "src/" .. n .. ".lua") then return fs.readFile(B .. "src/" .. n .. ".lua") end
	if fs.isFile(B .. "old/" .. n .. ".lua") then return fs.readFile(B .. "old/" .. n .. ".lua") end
	return fs.readFile("/tmp/sweep/src59/" .. n .. ".lua")
end
local function stub(parent, n, t) local m = M.new("ModuleScript"); m.Name = n; m.Parent = parent; rawset(m, "__stub", t) return m end
-- one square pillar top at Y=100, |x|,|z| <= 5
local function addRaycast(ws, boxes)
	function ws:Raycast(o, d, params)
		if math.abs(d.Y) < 1e-6 then return nil end -- no walls in this arena
		for _, b in ipairs(boxes) do
			local x, z = o.X, o.Z
			if math.abs(x - b.x) <= b.h and math.abs(z - b.z) <= b.h and o.Y >= b.top and o.Y + d.Y <= b.top then
				return { Position = V3.new(x, b.top, z), Normal = V3.new(0, 1, 0), Instance = ws }
			end
		end
		return nil
	end
end

-- ===== A) JUDAS =====
local function judas(label, tpos, look, boxes, expect)
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	addRaycast(game.Workspace, boxes)
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src("ServerScriptService." .. n) end
	local kitOf = {}
	stub(SSS, "KitManager", { getKitName = function(_, p) return kitOf[p] end })
	stub(RS, "KitAbilities", { Judas = { kind = "judas", cooldown = 14, radius = 60 } })
	stub(SSS, "AirWalk", { isActive = function() return false end })
	local J = M.player(game, "Jud", 1, V3.new(0, 103, 30)); J:SetAttribute("InRound", true); kitOf[J] = "Judas"
	local T = M.player(game, "Tgt", 2, tpos); T:SetAttribute("InRound", true)
	T.Character.HumanoidRootPart.CFrame = CF.new(tpos) * CF.Angles(0, math.atan2(-look.X, -look.Z), 0)
	assert((T.Character.HumanoidRootPart.CFrame.LookVector - look.Unit).Magnitude < 1e-3, "harness: target facing")
	local h = M.new("Script"); h.Name = "KitAbilityHandler"; h.Parent = SSS; M.run(game, src("ServerScriptService.KitAbilityHandler"), h, mods)
	local jr = J.Character.HumanoidRootPart
	local before = jr.Position
	RS.UseKitAbility.OnServerEvent:Fire(J, 2) M.advance(0.1)
	local p = jr.Position
	print("DBG", label, p, jr.CFrame.LookVector)
	local fired = rawget(RS.KitAbility or RS:FindFirstChild("KitAbilityCooldown") or {}, "__fired")
	if expect == "fail" then
		M.check((p - before).Magnitude < 0.01, label .. ": no ground anywhere -> Judas stays put")
		return
	end
	local ground = game.Workspace:Raycast(p, V3.new(0, -14, 0))
	M.check(ground ~= nil and math.abs(ground.Position.Y + 3 - p.Y) < 0.2, label .. ": solid ground under Judas (" .. string.format("%.2f,%.2f,%.2f", p.X, p.Y, p.Z) .. ")")
	local back = -V3.new(look.X, 0, look.Z).Unit
	local off = V3.new(p.X - tpos.X, 0, p.Z - tpos.Z)
	M.check(off.Magnitude >= 1.49, label .. ": not on top of the target (" .. string.format("%.2f", off.Magnitude) .. " studs)")
	if expect == "behind" then
		M.check(off.Unit:Dot(back) >= math.cos(math.rad(61)), label .. ": behind the target (angle " .. string.format("%.0f", math.deg(math.acos(math.clamp(off.Unit:Dot(back), -1, 1)))) .. ")")
	elseif expect == "exact" then
		M.check((off - back * 3.5).Magnitude < 0.05, label .. ": unchanged 3.5 studs straight behind on open ground")
	end
	local lv = jr.CFrame.LookVector
	M.check(V3.new(lv.X, 0, lv.Z).Unit:Dot(-off.Unit) > 0.98, label .. ": facing the target's back")
end
local pillar = { { x = 0, z = 0, h = 5, top = 100 } }
judas("judas centre", V3.new(0, 103, 0), V3.new(0, 0, -1), pillar, "exact")
judas("judas edge (behind = 3 studs of air)", V3.new(3, 103, 0), V3.new(-1, 0, 0), pillar, "behind")
judas("judas near edge (straight behind is air at any range)", V3.new(3.8, 103, 0), V3.new(-1, 0, 0), pillar, "behind")
judas("judas on the lip (no ground behind at all)", V3.new(4.9, 103, 0), V3.new(-1, 0, 0), pillar, "side")
judas("judas target over the void", V3.new(40, 103, 0), V3.new(-1, 0, 0), pillar, "fail")

-- ===== B) COIN ROUTE =====
do
	local game = M.world()
	local RS, SSS = game.ReplicatedStorage, game.ServerScriptService
	local r = M.new("RemoteEvent"); r.Name = "ShopPurchase"; r.Parent = RS
	local coins = { v = 5000 }
	stub(SSS, "AntiCheat", { isSane = function() return true end, rateLimit = function() return true end })
	stub(SSS, "ServerUtil", { getCoins = function() return coins.v end, addCoins = function(_, p, n) coins.v += n end, addAttribute = function(_, p, a, n) p:SetAttribute(a, (p:GetAttribute(a) or 0) + n) end })
	local cat = M.new("ModuleScript"); cat.Name = "ShopCatalog"; cat.Parent = SSS
	local P = M.player(game, "Buyer", 1, V3.new(0, 0, 0))
	local h = M.new("Script"); h.Name = "ShopPurchaseHandler"; h.Parent = SSS
	M.run(game, src("ServerScriptService.ShopPurchaseHandler"), h, { [cat] = src("ServerScriptService.ShopCatalog") })
	for _, id in ipairs({ "VIPPass", "DoubleCoins", "SuperLuck", "FastRoll" }) do
		local c0 = coins.v
		r.OnServerEvent:Fire(P, id) M.advance(1)
		M.check(coins.v == c0 and P:GetAttribute("Pass_" .. id) == nil, "coin route refused: " .. id .. " (coins " .. c0 .. " -> " .. coins.v .. ")")
	end
end

-- ===== C + D) ROUND: bot KOs + item cap =====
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
	for _, n in ipairs({ "KnockTag", "ItemCap" }) do
		if n ~= "ItemCap" or MODE == "new" then local m = M.new("ModuleScript"); m.Name = n; m.Parent = SSS; mods[m] = src("ServerScriptService." .. n) end
	end
	local pe = M.new("BindableEvent"); pe.Name = "PlayerEliminated"; pe.Parent = SSS
	local items = M.new("Folder"); items.Name = "Items"; items.Parent = SS
	for _, nm in ipairs({ "Shield", "Bomb" }) do local tool = M.new("Tool"); tool.Name = nm; tool.Parent = items end
	local arena = M.new("Model"); arena.Name = "Arena"; arena.Parent = WS
	for i = 1, 5 do local o = M.new("Model"); o.Name = "Outer" .. i; o.Parent = arena; local p = M.new("Part"); p.CFrame = CF.new(i * 20, 100, 0); p.Size = V3.new(8, 2, 8); p.Parent = o end
	local P = M.player(game, "Hero", 1, V3.new(0, 482, 0))
	local Q = M.player(game, "Second", 2, V3.new(0, 482, 0))
	for _, n in ipairs({ "CoinHandler", "StatsTracker", "DailyQuestManager" }) do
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
	P:SetAttribute("Eliminations", 0); Q:SetAttribute("Eliminations", 0)
	local e0, c0, q0 = P:GetAttribute("Eliminations") or 0, coins[P] or 0, P:GetAttribute("Quest_elim") or 0
	-- Hero knocks Bot1 off; it dies (twice, to try a double count)
	KnockTag:tag(botModels[1], P)
	M.advance(0.5)
	botModels[1].Humanoid.Health = 0
	M.advance(0.5)
	botModels[1].Humanoid.Health = 0
	botModels[1].Humanoid.Died:Fire()
	M.advance(0.5)
	M.check((P:GetAttribute("Eliminations") or 0) - e0 == 1, "bot KO: +1 Eliminations exactly (" .. tostring((P:GetAttribute("Eliminations") or 0) - e0) .. ")")
	M.check((coins[P] or 0) - c0 == 50, "bot KO: +50 coins exactly, same as a player KO (" .. tostring((coins[P] or 0) - c0) .. ")")
	M.check((P:GetAttribute("Quest_elim") or 0) - q0 == 1, "bot KO: Knock 3 quest +1 exactly (" .. tostring((P:GetAttribute("Quest_elim") or 0) - q0) .. ")")
	M.check((P:GetAttribute("Deaths") or 0) == 0 and (Q:GetAttribute("Eliminations") or 0) == 0, "bot KO: nobody else credited, no Death")
	-- Bot2 drowns with nobody pushing it: nobody credited
	local e1, c1 = P:GetAttribute("Eliminations"), coins[P] or 0
	botModels[2].Humanoid.Health = 0
	M.advance(0.5)
	M.check(P:GetAttribute("Eliminations") == e1 and (coins[P] or 0) == c1, "bot death with no knocker: nothing credited")
	-- items: wait long and count
	local function cnt(c) local n = 0 if c then for _, x in ipairs(c:GetChildren()) do if x:IsA("Tool") then n += 1 end end end return n end
	local heldP, heldB = 0, 0
	for i = 1, 200 do
		-- keep the fighters dry on their pillars so the round runs long (we only measure items here)
		for _, m in ipairs({ P.Character, botModels[3] }) do local r = m and m:FindFirstChild("HumanoidRootPart") if r and r.Position.Y < 300 then r.Position = V3.new(r.Position.X, 1000, r.Position.Z) end end
		M.advance(1)
		heldP = math.max(heldP, cnt(P.Backpack) + cnt(P.Character)); heldB = math.max(heldB, cnt(botModels[3]))
		if fired("Winner") then break end
	end
	M.check(heldP <= 20 and heldP >= 19, "item cap: player holds " .. heldP .. " (cap 20)")
	M.check(heldB <= 20, "item cap: bot holds " .. heldB .. " (cap 20)")
	M.check(fired("BackpackFull") ~= nil, "item cap: Backpack full! toast sent")
	if MODE == "new" then
		-- a 21st item picked up off the ground goes back on the ground
		local extra = M.new("Tool"); extra.Name = "Bomb"; local hd = M.new("Part"); hd.Name = "Handle"; hd.Parent = extra
		while cnt(P.Backpack) + cnt(P.Character) < 20 do local x = M.new("Tool"); x.Parent = P.Backpack end
		extra.Parent = P.Backpack
		M.advance(0.2)
		M.check(extra.Parent == WS and cnt(P.Backpack) + cnt(P.Character) == 20, "item cap: 21st pickup left on the ground")
	end
end
print(MODE, "fails", M.fails, "script errors", #M.errors)
for _, e in ipairs(M.errors) do print("ERR", string.sub(tostring(e), 1, 220)) end
