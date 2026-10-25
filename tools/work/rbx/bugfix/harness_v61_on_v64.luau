-- harness_v61.luau [old|new]: bot overhaul v61 — no yellow balls / bot-only powers / kits; bots use items through
-- the players' ItemHandler path; beginner brain (reaction delay, rate, stays on its pillar, moves around); win-rate model.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local M = require("./srvmock")
local V3 = roblox.Vector3
local CF = roblox.CFrame
local MODE = process.args[1] or "new"
local B = "/home/user/tab/work/rbx/bugfix/v61/"
local function src(n)
	if MODE == "new" and fs.isFile("/home/user/tab/work/rbx/bugfix/v64/src/" .. n .. ".lua") then return fs.readFile("/home/user/tab/work/rbx/bugfix/v64/src/" .. n .. ".lua") end
	if MODE == "new" and fs.isFile(B .. "src/" .. n .. ".lua") then return fs.readFile(B .. "src/" .. n .. ".lua") end
	if fs.isFile(B .. "old/" .. n .. ".lua") then return fs.readFile(B .. "old/" .. n .. ".lua") end
	return fs.readFile("/tmp/bots/src60/" .. n .. ".lua")
end
-- a seeded Random for the mock env
local seed = 12345
local function lcg() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local RandomLib = { new = function(s) if s then seed = s end
	return { NextNumber = function(_, a, b) local x = lcg() if a then return a + x * (b - a) end return x end,
		NextInteger = function(_, a, b) return a + math.floor(lcg() * (b - a + 1)) end } end }
local EXTRA = { Random = RandomLib }

-- ===== 1) static: the yellow ball + bot-only powers + kits + robotic chat are gone =====
local ai = src("ServerScriptService.BotAI")
M.check(not ai:find("basicShoot"), "no basicShoot (the yellow/orange ball attack)")
M.check(not ai:find("PartType.Ball") and not ai:find('Instance.new%("Part"%)'), "BotAI makes no projectiles/parts of its own")
M.check(not ai:find("useLaserSword") and not ai:find("useBombLauncher") and not ai:find("BodyVelocity"), "no bot-only item copies or bot-made knockback")
M.check(ai:find("BotUseItem") ~= nil, "bots use items via BotUseItem (the players' ItemHandler path)")
local kitWords = { "KitAbility", "UseKitAbility", "KitManager", "PassiveKits", "Necromancer", "KitMorph", "Blessing" }
local kitHit = nil
for _, w in ipairs(kitWords) do if ai:find(w) or src("ServerScriptService.BotManager"):find(w) then kitHit = w end end
M.check(kitHit == nil, "no kit/blessing ability code in BotAI/BotManager" .. (kitHit and (" (found " .. kitHit .. ")") or ""))
M.check(not ai:find(":Chat%("), "old robotic chat lines removed (bots are quiet until v63)")
local ih = src("ServerScriptService.ItemHandler")
M.check(ih:find("BotUseItem") ~= nil and ih:find("performItem%(player.UserId, player, char, player, itemName%)") ~= nil, "players and bots share ItemHandler.performItem")

-- ===== world =====
local function world()
	local game = M.world()
	local ws, SSS = game.Workspace, game.ServerScriptService
	local arena = M.new and nil
	return game
end
local function mk(game, cls, name, parent) local o = M.run and nil end

local function setup()
	local game = M.world()
	local RS, SSS, ws = game.ReplicatedStorage, game.ServerScriptService, game.Workspace
	local env0, req0 = M.run(game, "return nil", nil, {}, EXTRA)
	local function I(c, n, parent) local o = env0.Instance.new(c) o.Name = n o.Parent = parent return o end
	I("RemoteEvent", "UseItem", RS); I("RemoteEvent", "ItemCooldown", RS); I("RemoteEvent", "ItemUsed", RS); I("RemoteEvent", "RoundUIEvent", RS)
	I("BindableEvent", "RoundStateEvent", SSS)
	local arena = I("Folder", "Arena", ws)
	local boxes = {}
	for i, z in ipairs({ 0, 88 }) do
		local m = I("Model", "Outer" .. i, arena)
		local p = I("Part", "Top", m); p.CFrame = CF.new(0, 95, z); p.Size = V3.new(48, 10, 48); p.Anchored = true
		table.insert(boxes, { x = 0, z = z, h = 24, top = 100 })
	end
	function ws:Raycast(o, d)
		if math.abs(d.Y) < 1e-6 then return nil end
		for _, b in ipairs(boxes) do
			if math.abs(o.X - b.x) <= b.h and math.abs(o.Z - b.z) <= b.h and o.Y >= b.top and o.Y + d.Y <= b.top then
				return { Position = V3.new(o.X, b.top, o.Z), Instance = arena }
			end
		end
		return nil
	end
	local bots = I("Folder", "Bots", ws)
	local mods = {}
	for _, n in ipairs({ "AntiCheat", "KnockTag", "CombatUtil" }) do local m = I("ModuleScript", n, SSS); mods[m] = src("ServerScriptService." .. n) end
	local gid = 0
	function game.HttpService:GenerateGUID() gid += 1 return "guid" .. gid end
	local BB = nil
	if MODE == "new" then
		local bbm = I("ModuleScript", "BotBackpack", SSS); mods[bbm] = src("ServerScriptService.BotBackpack")
		local _, rq = M.run(game, "return nil", nil, mods, EXTRA)
		BB = rq(bbm)
	end
	local function prep(hum)
		hum.FloorMaterial = roblox.Enum.Material.Plastic
		hum.MoveDirection = V3.new()
		hum.AutoRotate = true
		function hum:GetState() return roblox.Enum.HumanoidStateType.Running end
	end
	local function bot(name, pos)
		local m, root, hum = M.character(name, pos, bots)
		m:SetAttribute("IsBot", true); m:SetAttribute("Frozen", false); prep(hum)
		m.Destroying = M.Signal()
		return m, root, hum
	end
	local function tool(name, parent) local t = I("Tool", name, parent) I("Part", "Handle", t) return t end
	local function bp(m) if BB then return BB.get(m, true) end return m end
	return { game = game, RS = RS, SSS = SSS, ws = ws, mods = mods, bot = bot, tool = tool, I = I, prep = prep, boxes = boxes, bp = bp, SS = game.ServerStorage }
end

-- ===== 2) the shared item path =====
do
	local W = setup()
	local h = W.I("Script", "ItemHandler", W.SSS)
	local env, req = M.run(W.game, src("ServerScriptService.ItemHandler"), h, W.mods, EXTRA)
	local KT = nil
	for m in pairs(W.mods) do if m.Name == "KnockTag" then KT = req(m) end end
	local P = M.player(W.game, "Avg", 7, V3.new(10, 103, 0)); P:SetAttribute("InRound", true); W.prep(P.Character.Humanoid)
	local bm = W.bot("Bot_1", V3.new(0, 103, 0))
	W.tool("Wind Blower", W.bp(bm))
	local bf = W.SSS:FindFirstChild("BotUseItem")
	M.check(bf ~= nil, "ItemHandler creates the BotUseItem path")
	if bf then
		local ok = bf:Invoke(bm, "WindBlower")
		M.check(ok == true, "bot holding a Wind Blower can use it")
		M.check(P.Character.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil, "same knockback reaches the player")
		M.check(P.Character:GetAttribute("LastKnocker") == 0 and KT:getLast(P.Character) == nil, "a bot's push credits nobody (bots earn nothing)")
		M.check(P.Character:GetAttribute("LastHitBy") == "Bot_1", "the player's body remembers the bot hit it")
		local fired = rawget(W.RS.ItemUsed, "__fired")
		M.check(fired and #fired >= 1 and fired[#fired][1] == "WindBlower", "same ItemUsed effect broadcast as a player's use")
		M.check(bf:Invoke(bm, "WindBlower") == false, "same 6 s cooldown applies to the bot")
		M.check(bf:Invoke(bm, "FreezeGun") == false, "bot can't use an item it doesn't hold")
		bm:SetAttribute("Frozen", true)
		M.advance(7)
		M.check(bf:Invoke(bm, "WindBlower") == false, "nothing before GO! (frozen bot)")
		bm:SetAttribute("Frozen", false)
		local fake = W.I("Model", "Fake", W.ws); W.tool("Wind Blower", fake)
		M.check(bf:Invoke(fake, "WindBlower") == false, "a non-bot model can't use the bot path")
		M.check(W.bp(bm).Parent ~= nil and W.bp(bm):IsDescendantOf(W.SS), "a bot's stored items sit in ServerStorage, not lying in the world")
		-- player's remote path unchanged
		W.tool("Wind Blower", P.Backpack)
		M.advance(1)
		W.RS.UseItem.OnServerEvent:Fire(P, "WindBlower")
		M.check(bm.HumanoidRootPart:FindFirstChildOfClass("BodyVelocity") ~= nil, "player's Wind Blower still knocks the bot")
		M.check(KT:getLast(bm) == P, "player's push on a bot still credits the player (v60 KO rule)")
		M.check(bm:GetAttribute("LastHitBy") == "Avg", "the bot remembers who hit it (for its grudge)")
	end
end

-- ===== 3) the brain, 120 s in the mock =====
local function runBrain(seedv, holdTools)
	seed = seedv
	local W = setup()
	local calls = {}
	local bf = W.I("BindableFunction", "BotUseItem", W.SSS)
	bf.OnInvoke = function(model, id) table.insert(calls, { t = M.now(), id = id }) return true end
	local P = M.player(W.game, "Avg", 7, V3.new(0, 103, 70)); P:SetAttribute("InRound", true); W.prep(P.Character.Humanoid)
	local P2 = M.player(W.game, "Avg2", 8, V3.new(16, 103, 10)); P2:SetAttribute("InRound", true); W.prep(P2.Character.Humanoid)
	local bm, root, hum = W.bot("Bot_1", V3.new(0, 103, 0))
	local moveCmds = {}
	rawset(hum, "MoveTo", function(_, p) if (p - root.Position).Magnitude > 0.3 then table.insert(moveCmds, M.now()) end root.Position = p end)
	for _, n in ipairs(holdTools) do W.tool(n, W.bp(bm)) end
	local modInst = W.I("ModuleScript", "BotAI", W.SSS)
	W.mods[modInst] = src("ServerScriptService.BotAI")
	local _, req = M.run(W.game, "return nil", W.I("Script", "drv", W.SSS), W.mods, EXTRA)
	local BotAI = req(modInst)
	local partsBefore = #W.ws:GetChildren()
	local t0 = M.now()
	BotAI.start(bm)
	local positions, offEdge, minEdge = {}, 0, 99
	for i = 1, 1200 do
		M.advance(0.1)
		local p = root.Position
		local e = math.min(24 - math.abs(p.X), 24 - math.abs(p.Z))
		minEdge = math.min(minEdge, e)
		if e < 0 then offEdge += 1 end
		if i % 10 == 0 then table.insert(positions, p) end
	end
	local moved, maxGap, last = #moveCmds, 0, t0
	for _, t in ipairs(moveCmds) do maxGap = math.max(maxGap, t - last) last = t end
	maxGap = math.max(maxGap, M.now() - last)
	return { calls = calls, t0 = t0, moved = moved, nPos = #positions, offEdge = offEdge, minEdge = minEdge,
		newParts = #W.ws:GetChildren() - partsBefore, BotAI = BotAI, maxGap = maxGap }
end

if MODE == "new" then
	local tot, minFirst, maxRate, movedMin, off, minE, parts, maxStill = 0, 99, 0, 999, 0, 99, 0, 0
	local ids = {}
	local BotAI
	for s = 1, 12 do
		local r = runBrain(1000 + s * 77, { "Wind Blower", "Freeze Gun", "Bomb Launcher", "Shield", "Black Hole" })
		BotAI = r.BotAI
		tot += #r.calls
		if r.calls[1] then minFirst = math.min(minFirst, r.calls[1].t - r.t0) end
		local perMin = #r.calls / 2
		maxRate = math.max(maxRate, perMin)
		movedMin = math.min(movedMin, r.moved); maxStill = math.max(maxStill, r.maxGap)
		off += r.offEdge; minE = math.min(minE, r.minEdge); parts += r.newParts
		for _, c in ipairs(r.calls) do ids[c.id] = true end
	end
	local valid = true
	for id in pairs(ids) do
		local ok = false
		for _, info in pairs(BotAI.ITEMS) do if info.id == id then ok = true end end
		if not ok then valid = false end
	end
	M.check(tot > 0, "bots actually use their items (" .. tot .. " uses in 12 x 2 min)")
	M.check(valid, "every bot item use is a real item id")
	M.check(minFirst >= 1.5, string.format("no instant first shot (earliest %.1f s into the round)", minFirst))
	M.check(maxRate <= 20, string.format("beginner pace: at most %.1f item uses per minute", maxRate))
	M.check(movedMin >= 20, "keeps moving: at least " .. movedMin .. " walk steps per 2 min")
	M.check(maxStill <= 12, string.format("never stands still long (longest %.1f s without a step)", maxStill))
	M.check(off == 0, string.format("never walks off its pillar on its own (closest to the rim %.1f studs)", minE))
	M.check(parts == 0, "spawns no projectiles of its own")
	local r0 = runBrain(4242, {})
	M.check(#r0.calls == 0 and r0.moved >= 20, "with no items: uses nothing, still walks around")

	-- reaction delay + aim error + choices from the real functions
	local P = BotAI.makePersonality()
	local rng = RandomLib.new(9)
	local errs, n = 0, 2000
	for _ = 1, n do errs += math.abs(BotAI.aimError({ skill = 0.3 }, rng)) end
	M.check(errs / n > 12, string.format("aim is imperfect (mean yaw error %.1f°)", errs / n))
	local skills = {}
	for _ = 1, 200 do local q = BotAI.makePersonality(rng) table.insert(skills, q.skill) assert(q.reactMin == 0.4 and q.reactMax == 1.2) end
	table.sort(skills)
	M.check(skills[1] >= 0.2 and skills[#skills] <= 0.45, string.format("skill 0.20–0.45 (%.2f–%.2f), reaction 0.4–1.2 s", skills[1], skills[#skills]))

	-- ===== 4) 1v1 model: bot (real chooseItem/aimError/personality) vs a scripted average player =====
	local function duel(rr)
		local bp = BotAI.makePersonality(rr)
		local t, botItems, plItems = 0, {}, {}
		local pool = { "Wind Blower", "Freeze Gun", "Bomb Launcher", "Shield", "Black Hole", "Magnet Pull", "Laser Sword", "Speed Boost", "Swapper", "Bounce Trap", "Grapple Hook" }
		local RAD = { ["Bomb Launcher"] = 18, ["Black Hole"] = 40, ["Laser Sword"] = 4, ["Bounce Trap"] = 3 }
		local botNext, plNext = rr:NextNumber(1.5, 3.5), 1.0
		local botShield, plShield = -1, -1
		local d = rr:NextNumber(14, 40) -- how far apart they fight (same pillar / facing edges)
		local function tryHit(name, aimErrDeg, dist)
			local info = BotAI.ITEMS[name]
			if info.use == "defend" or info.use == "self" or info.use == "leap" or info.use == "swap" or name == "Freeze Gun" then return false end
			-- what the server item really reaches (bomb arcs down below the pillar tops after ~45 studs)
			local REAL = { ["Wind Blower"] = 30, ["Laser Sword"] = 10, ["Magnet Pull"] = 40, ["Bomb Launcher"] = 45, ["Black Hole"] = 52, ["Bounce Trap"] = 8 }
			if dist > (REAL[name] or 0) then return false end
			if info.aim then
				local half = math.deg(math.atan((RAD[name] or 3) / math.max(dist, 1)))
				return math.abs(aimErrDeg) <= half
			end
			return true
		end
		while t < 120 do
			t += 0.5
			if t % 5 < 0.5 then table.insert(botItems, pool[rr:NextInteger(1, #pool)]); table.insert(plItems, pool[rr:NextInteger(1, #pool)]) end
			if t >= plNext and #plItems > 0 then -- average player: picks a fitting item ~80%, aim sd 7°, every ~2 s
				plNext = t + 2.0
				local best = nil
				for _, it in ipairs(plItems) do local inf = BotAI.ITEMS[it] if inf.range and inf.use ~= "swap" and it ~= "Freeze Gun" and d <= inf.range and d >= (inf.min or 0) then best = it break end end
				if best and rr:NextNumber() < 0.8 then
					local u1, u2 = math.max(rr:NextNumber(), 1e-6), rr:NextNumber()
					local err = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2) * 7
					if t > botShield and tryHit(best, err, d) and rr:NextNumber() < 0.35 then return "player" end
				end
			end
			if t >= botNext then
				botNext = t + rr:NextNumber(bp.attackGap[1], bp.attackGap[2]) + rr:NextNumber(bp.reactMin, bp.reactMax)
				local tools = {}
				for _, it in ipairs(botItems) do table.insert(tools, { Name = it }) end
				local tl = BotAI.chooseItem(tools, { dist = d, hitRecently = false, myEdge = 10 }, bp, rr)
				if tl then
					if tl.Name == "Shield" then botShield = t + 3
					elseif t > plShield and tryHit(tl.Name, BotAI.aimError(bp, rr), d) and rr:NextNumber() < 0.35 then return "bot" end
				end
			end
		end
		return "draw"
	end
	local rr = RandomLib.new(77)
	local wins = { player = 0, bot = 0, draw = 0 }
	for _ = 1, 3000 do local w = duel(rr) wins[w] += 1 end
	local decided = wins.player + wins.bot
	local pw = wins.player / math.max(decided, 1)
	print(string.format("MODEL 1v1: average player wins %d, bot wins %d, no KO %d  => player wins %.0f%% of decided duels", wins.player, wins.bot, wins.draw, pw * 100))
	M.check(pw >= 0.65, string.format("an average player wins most 1v1s in the model (%.0f%%)", pw * 100))
end

print(MODE, "fails", M.fails, "errors", #M.errors)
