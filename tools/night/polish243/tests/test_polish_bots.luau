-- test_polish_bots.luau (Tab, Oct 14 2026): pure-logic + client checks for the SOP Test polish.
-- lune run test_polish_bots.luau   (from this tests/ directory; reads ../src and the base_ copies = the v243 originals)
-- Proves: bots are not faster/pushier than v243 (reaction floor, quick shot), bots still pick every usable ItemsV2 item,
-- never lob a min-range item at their own feet, never "waste" the feather/pad/hook, mix items up, step round obstacles
-- inside the rim; no force/velocity/cooldown/aim/item-table line changed; ImpactFX paints sparks/puffs, obeys settings.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local M = require("./srvmock")
local V3, CF = roblox.Vector3, roblox.CFrame
local fails = 0
local function check(c, msg) if not M.check(c, msg) then fails += 1 end return c end

local NEW = fs.readFile("../src/ServerScriptService.BotAI.lua")
local OLD = fs.readFile("base_ServerScriptService.BotAI.lua")
local DEFS = fs.readFile("base_ReplicatedStorage.ItemSystem.ItemDefs.lua")
local BAL = fs.readFile("base_ReplicatedStorage.ItemSystem.Ballistics.lua")

local function loadBot(src, seed)
	math.randomseed(seed or 7)
	local game = M.world()
	local IS = M.new("Folder"); IS.Name = "ItemSystem"; IS.Parent = game.ReplicatedStorage
	local d = M.new("ModuleScript"); d.Name = "ItemDefs"; d.Parent = IS
	local b = M.new("ModuleScript"); b.Name = "Ballistics"; b.Parent = IS
	local bi = M.new("ModuleScript"); bi.Name = "BotAI"; bi.Parent = game.ServerScriptService
	local rngStub = { new = function() return { NextNumber = function() return math.random() end, NextInteger = function(_, a, b2) return math.random(a, b2) end } end }
	local env, req = M.run(game, "return nil", bi, { [bi] = src, [d] = DEFS, [b] = BAL }, { Random = rngStub })
	return req(bi), game, rngStub
end
local R = { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end }

local BotAI, game = loadBot(NEW, 11)
local OldAI = loadBot(OLD, 11)
local nItems = 0 for _ in pairs(BotAI.ITEMS) do nItems += 1 end
check(nItems == 14, "module loads with the 14 ItemsV2 items (" .. nItems .. ")")
check(type(BotAI.reactDelay) == "function" and type(BotAI.quickShotDelay) == "function" and type(BotAI.unstickPoint) == "function", "new helpers exported")

-- ===== 1. not faster than v243 =====
local function stats(AI, n)
	local mn, sum, aggMin = 9, 0, 9
	for _ = 1, n do
		local p = AI.makePersonality(R)
		mn = math.min(mn, p.reactMin); sum += (p.reactMin + p.reactMax) / 2
		if p.style == "aggressive" then aggMin = math.min(aggMin, p.reactMin) end
	end
	return mn, sum / n, aggMin
end
local nmn, nmean, nagg = stats(BotAI, 6000)
local omn, omean, oagg = stats(OldAI, 6000)
check(nmn >= 0.40, ("reaction floor 0.40 s for every bot (new min %.3f, v243 min %.3f)"):format(nmn, omn))
check(nagg >= 0.40, ("aggressive bots no longer react faster than 0.40 s (new %.3f, v243 %.3f)"):format(nagg, oagg))
check(nmean >= omean, ("average reaction not faster than v243 (new %.3f s, v243 %.3f s)"):format(nmean, omean))
local okSpread = true
for _ = 1, 3000 do local p = BotAI.makePersonality(R) if p.reactMax < p.reactMin + 0.4 - 1e-9 or not p.favUse or not p.fumble or not p.distracted then okSpread = false end end
check(okSpread, "every personality keeps a >=0.4 s reaction spread and has favUse/fumble/distracted")

local below, sumD, sumBase, n = 0, 0, 0, 20000
for _ = 1, n do
	local p = BotAI.makePersonality(R)
	local d = BotAI.reactDelay(p, R)
	if d < p.reactMin - 1e-9 then below += 1 end
	sumD += d; sumBase += (p.reactMin + p.reactMax) / 2
end
check(below == 0 and sumD >= sumBase, ("reactDelay never below the bot's floor, on average a bit slower (%.3f vs %.3f)"):format(sumD / n, sumBase / n))

local nilc, qmin, qn = 0, 9, 20000
for _ = 1, qn do
	local p = BotAI.makePersonality(R)
	local q = BotAI.quickShotDelay(p, R)
	if q == nil then nilc += 1 else qmin = math.min(qmin, q) end
end
check(nilc / qn > 0.45 and nilc / qn < 0.55, ("quick shot only about half the time (%.2f skipped)"):format(nilc / qn))
check(qmin >= 1.2, ("quick shot waits at least 1.2 s (new min %.2f s; v243 was the reaction alone, min %.2f s)"):format(qmin, omn - 0.05))
check(string.find(NEW, "local qd = BotAI.quickShotDelay(pers)", 1, true) ~= nil and not string.find(NEW, "nextThought = math.min(nextThought, now + rand(pers.reactMin", 1, true),
	"the brain uses quickShotDelay (the v231 reaction-only quick shot line is gone)")

-- ===== 2. items: every usable item still gets used; never at our own feet; mix-up =====
local holderM = M.new("Model"); holderM.Name = "BotX"; holderM.Parent = game.Workspace
local tools = {}
for name in pairs(BotAI.ITEMS) do local t = M.new("Tool"); t.Name = name; t.Parent = holderM; table.insert(tools, t) end
table.sort(tools, function(a, b) return a.Name < b.Name end)
local function tally(AI, pers, trials, fixed)
	local c, feet, plan = {}, 0, 0
	for _ = 1, trials do
		local ctx = fixed or { dist = math.random() < 0.08 and nil or math.random() * 150, hitRecently = math.random() < 0.25, myEdge = math.random() * 20 }
		local t, why = AI.chooseItem(tools, ctx, pers, R)
		if t then
			c[t.Name] = (c[t.Name] or 0) + 1
			local inf = AI.ITEMS[t.Name]
			if inf.use == "ranged" and ctx.dist and ctx.dist < (inf.min or 0) then feet += 1 end
			if inf.use == "pad" or inf.use == "grapple" or inf.use == "jet" or inf.use == "leap" then plan += 1 end
		end
	end
	return c, feet, plan
end
local pers = BotAI.makePersonality(R); pers.forgetChance = 0.15; pers.wasteChance = 0.18
local c, feet, plan = tally(BotAI, pers, 40000)
local missing = {}
for name, inf in pairs(BotAI.ITEMS) do
	local planOnly = inf.use == "pad" or inf.use == "grapple" or inf.use == "jet"
	if not planOnly and (c[name] or 0) == 0 then table.insert(missing, name) end
end
check(#missing == 0, "every usable item still gets chosen (missing: " .. table.concat(missing, ",") .. ")")
local parts = {}
for _, t in ipairs(tools) do table.insert(parts, t.Name .. "=" .. (c[t.Name] or 0)) end
print("INFO choice counts:", table.concat(parts, " "))
check(feet == 0, ("never a min-range throw/shot at someone inside its minimum range (%d)"):format(feet))
check(plan == 0, ("feather / launch pad / hookshot are never picked as an attack or a waste (%d)"):format(plan))
local _, ofeet, oplan = tally(OldAI, pers, 40000)
print(("INFO v243 for comparison: min-range-at-feet picks %d, plan-only wasted %d"):format(ofeet, oplan))

local fixed = { dist = 7, hitRecently = false, myEdge = 12 } -- sword, hammer(6? no), gust, freeze, swap... fit at 7 studs
local pA = BotAI.makePersonality(R); pA.forgetChance = 0; pA.wasteChance = 0; pA.favUse = nil; pA.lastItem = nil
local cA = tally(BotAI, pA, 30000, fixed)
local pB = table.clone(pA); pB.lastItem = "Sword"
local cB = tally(BotAI, pB, 30000, fixed)
check((cB["Sword"] or 0) < (cA["Sword"] or 0) * 0.6, ("the item used last is picked less next time (Sword %d -> %d)"):format(cA["Sword"] or 0, cB["Sword"] or 0))
local pC = table.clone(pA); pC.favUse = "zap"
local cC = tally(BotAI, pC, 30000, fixed)
check((cC["Freeze Ray"] or 0) > (cA["Freeze Ray"] or 0) * 1.4, ("a bot's favourite kind is picked more (Freeze Ray %d -> %d)"):format(cA["Freeze Ray"] or 0, cC["Freeze Ray"] or 0))

-- ===== 3. unstick: always a point inside the rim margin, off to the side, 6-10 studs away =====
local pl = { cx = 0, cz = 0, hx = 24, hz = 24, top = 143 }
local bad, nils, tries = 0, 0, 4000
for _ = 1, tries do
	local margin = 4.5 + math.random() * 3.5
	local pos = V3.new((math.random() * 2 - 1) * (24 - margin), 143, (math.random() * 2 - 1) * (24 - margin))
	local a = math.random() * math.pi * 2
	local blocked = V3.new(math.cos(a), 0, math.sin(a))
	local p = BotAI.unstickPoint(pl, pos, blocked, margin, R)
	if p == nil then nils += 1 else
		local d = V3.new(p.X - pos.X, 0, p.Z - pos.Z)
		if BotAI.edgeDist(pl, p) < margin - 1e-6 or d.Magnitude < 6 - 1e-6 or d.Magnitude > 10 + 1e-6 or d.Unit:Dot(blocked) > math.cos(math.rad(89)) or p.Y ~= 143 then bad += 1 end
	end
end
check(bad == 0, ("unstickPoint: inside the rim margin, 6-10 studs, 90-150 deg off the blocked direction, same height (%d bad)"):format(bad))
check(nils / tries < 0.2, ("unstickPoint finds a side step most of the time (%.1f%% fall back to walking to the middle)"):format(100 * nils / tries))
check(string.find(NEW, "stuckCount < 3 and BotAI.unstickPoint", 1, true) ~= nil and string.find(NEW, "if edge > 8 and chance(0.35) then hum.Jump = true end", 1, true) ~= nil,
	"brain: stuck 1.6 s -> side step (a hop only >8 studs from the rim), 3 stucks -> back to the middle")

-- ===== 4. static: nothing that pushes, aims, cools down or defines items changed =====
local oldSet = {}
for line in string.gmatch(OLD, "[^\n]+") do oldSet[line] = true end
local added, badLines = 0, {}
for line in string.gmatch(NEW, "[^\n]+") do
	if not oldSet[line] then
		added += 1
		for _, pat in ipairs({ "Velocity", "ApplyImpulse", "Force", "WalkSpeed", "setSpeed", "knock", "Knock", "CD%[.-%]%s*=", "cooldown%s*=", "myCooldowns%[.-%]%s*=", "aimError", "jitter", "Ballistics", "ITEMS%[d%.tool%]", "BotUseItem" }) do
			if string.find(line, pat) and not string.find(line, "^%s*%-%-") then table.insert(badLines, pat .. ": " .. line) end
		end
	end
end
check(#badLines == 0, ("%d new/changed lines; none touch force/velocity/speed/knock/cooldowns/aim/item table/item calls %s"):format(added, badLines[1] or ""))
local function fnBody(src, name) local s = string.find(src, "function " .. name, 1, true) if not s then return nil end local e = string.find(src, "\nend\n", s, true) return string.sub(src, s, e) end
check(fnBody(NEW, "BotAI.aimError") == fnBody(OLD, "BotAI.aimError") and fnBody(NEW, "BotAI.aimError") ~= nil, "aimError identical to v243")
local function itemsBlock(src) local s = string.find(src, "BotAI.ITEMS = {}", 1, true) local e = string.find(src, "-- R15 default animations", s, true) return string.sub(src, s, e) end
check(itemsBlock(NEW) == itemsBlock(OLD), "BotAI item table (uses/ranges/mins) identical to v243")
check(select(2, string.gsub(NEW, "BotUseItem:Invoke", "")) == select(2, string.gsub(OLD, "BotUseItem:Invoke", "")), "same number of item-use calls as v243 (no new item path)")

-- ===== 5. ImpactFX on a mock client =====
local FXSRC = fs.readFile("../src/StarterPlayer.StarterPlayerScripts.ImpactFX.lua")
check(not string.find(FXSRC, "FireServer") and not string.find(FXSRC, "InvokeServer") and not string.find(FXSRC, "Velocity =") and not string.find(FXSRC, "ApplyImpulse"),
	"ImpactFX: no remotes, never sets a velocity or impulse")
do
	local g = M.world()
	local Inst = getmetatable(M.new("Part"))
	Inst.Emit = function(self, k) rawset(self, "__emitted", (rawget(self, "__emitted") or 0) + k) end
	local plr = M.player(g, "Kid", 1, V3.new(0, 150, 0))
	g.Players.LocalPlayer = plr
	g.Workspace.CurrentCamera = { CFrame = CF.new(0, 160, 30) }
	local arena = M.new("Folder"); arena.Name = "Arena"; arena.Parent = g.Workspace
	local top = M.new("Part"); top.Name = "capital_geom"; top.Color = roblox.Color3.fromRGB(242, 66, 60); top.Parent = arena
	local rays = 0
	g.Workspace.Raycast = function(_, origin, dir) rays += 1 return { Instance = top, Position = V3.new(origin.X, 143.4, origin.Z) } end
	local bots = M.new("Folder"); bots.Name = "Bots"; bots.Parent = g.Workspace
	local victim = M.character("Bot_Ava", V3.new(10, 146, 0), bots)
	local hitter = M.character("Bot_Max", V3.new(0, 146, 0), bots)
	local GG = {}
	local scriptInst = M.new("LocalScript"); scriptInst.Name = "ImpactFX"
	M.run(g, FXSRC, scriptInst, {}, { _G = GG, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint })
	check(GG.SOPImpactFX ~= nil, "ImpactFX: runs on a client and exposes its hooks")
	local fxF = g.Workspace:FindFirstChild("SOPImpactFX")
	local function count(nm) local k, em = 0, 0 for _, d in ipairs(fxF:GetDescendants()) do if d.Name == nm then k += 1 em += rawget(d, "__emitted") or 0 end end return k, em end
	g.RunService.Heartbeat:Fire(0.6) -- scan
	victim:SetAttribute("LastHitBy", "Bot_Max"); victim:SetAttribute("LastHitTime", 1)
	local k, em = count("Sparks")
	check(k == 1 and em == 11, ("a hit stamps one spark burst (11 sparks) on the victim (%d bursts, %d sparks)"):format(k, em))
	local h = fxF:GetChildren()[1]
	local up = h and h.CFrame.UpVector
	check(up ~= nil and up.X > 0.5, ("sparks fly away from the hitter (+X), up vector %s"):format(tostring(up)))
	check(select(1, count("Flash")) == 1, "a star flash with it")
	victim:SetAttribute("LastHitTime", 2)
	check(select(1, count("Sparks")) == 1, "a second stamp within 0.12 s is ignored (no spam)")
	M.advance(0.2); victim:SetAttribute("LastHitTime", 3)
	check(select(1, count("Sparks")) == 2, "the next hit 0.2 s later bursts again")
	plr:SetAttribute("ReducedMotion", true); M.advance(0.2); victim:SetAttribute("LastHitTime", 4)
	check(select(1, count("Sparks")) == 3 and select(1, count("Flash")) == 2, "Reduced Motion: sparks yes, no star flash")
	plr:SetAttribute("ReducedMotion", false)
	plr:SetAttribute("DisableVisualEffects", true); M.advance(0.2); victim:SetAttribute("LastHitTime", 5)
	check(select(1, count("Sparks")) == 3, "Disable Visual Effects: nothing")
	plr:SetAttribute("DisableVisualEffects", nil); plr:SetAttribute("LowDetailMode", true); M.advance(0.2); victim:SetAttribute("LastHitTime", 6)
	check(select(1, count("Sparks")) == 3, "Low Detail: nothing")
	plr:SetAttribute("LowDetailMode", nil)
	-- landing
	local r = victim.HumanoidRootPart
	r.AssemblyLinearVelocity = V3.new(0, -50, 0); g.RunService.Heartbeat:Fire(0.016)
	r.AssemblyLinearVelocity = V3.new(0, 0, 0); g.RunService.Heartbeat:Fire(0.016)
	check(select(1, count("Puff")) == 0, "a plain jump landing (-50 studs/s) makes no puff")
	r.AssemblyLinearVelocity = V3.new(0, -85, 0); g.RunService.Heartbeat:Fire(0.016)
	r.AssemblyLinearVelocity = V3.new(0, -1, 0); g.RunService.Heartbeat:Fire(0.016)
	local pk, pe = count("Puff")
	check(pk >= 1 and pe >= 14, ("a big landing on a pillar kicks up a dust puff (%d puffs)"):format(pk))
	local puff = nil for _, d in ipairs(fxF:GetDescendants()) do if d.Name == "Puff" then puff = d end end
	local col = puff and puff.Color and puff.Color.Keypoints[1].Value
	check(col ~= nil and col.R > col.G and col.R > 0.85, "the puff is tinted with that pillar's colour (coral -> light coral)")
	local okParts = true
	for _, d in ipairs(fxF:GetChildren()) do if d.CanCollide ~= false or d.CanQuery ~= false or d.CanTouch ~= false or d.Anchored ~= true or d.Transparency ~= 1 then okParts = false end end
	check(okParts, "every FX holder is anchored, invisible, non-colliding, non-queryable, non-touchable")
	M.advance(2)
	check(#fxF:GetChildren() == 0, "holders clean themselves up (Debris)")
end

print(fails == 0 and "ALL PASS" or ("FAILS " .. fails))
