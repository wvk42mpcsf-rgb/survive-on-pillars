-- BotAI v61 (Tab, Oct 10 2026) — complete rewrite for Nguyen: bots fill empty pillars and should play like real
-- v244 POLISH (Tab, Oct 14 2026; NOT play-tested): bots feel more human and a little LESS pushy. Nothing here touches
--   force, hit detection, cooldowns, aim error or item code. (1) reaction floor back to 0.40 s for every bot (v231 let
--   aggressive bots react in 0.27 s); (2) the v231 "quick shot" after reaching the rim now happens half the time and
--   waits reaction + 0.8-1.4 s (was reaction only, 0.27-1.3 s); (3) sometimes a slower beat (distracted / fumbling for
--   the slot), never a faster one; (4) each bot has a favourite kind of item and avoids spamming the same item twice in
--   a row, so the 14 items get mixed; a "wasted" throw never goes at someone standing inside the item's minimum range;
--   (5) stuck walking for 1.6 s -> side-step round the obstacle (a hop only well away from the rim), 3 stucks in 10 s ->
--   back to the middle of the pillar instead of grinding against it. All pure helpers are exposed for the Lune harness.
-- (beginner) players. No bot-only attacks (the old yellow/orange ball shot is gone) and no kit/blessing
-- abilities. Bots get the same random item every 10 s (v191) as players (RoundSystem, into their BotBackpack, 20 max) and use
-- them through the SAME server item code players use (ItemHandler.performItem via the BotUseItem BindableFunction),
-- so ranges, knockback, cooldowns and effects are identical. On top of that, a "beginner human" brain: reaction
-- delays, aim error, wrong or wasted items, hesitating at edges, wandering, looking around, idling, little hops.
-- v231 (Tab, Oct 14 2026, "smarter bots"): solo / low-player rounds feel alive. Bots pick targets like players do (the
-- closest, whoever hit them, someone teetering at their rim, someone a friend just hit, a real player a bit more often),
-- but never more than ~2 bots pile on one person. On the same pillar they walk right up; at the rim they act sooner once
-- someone is in range; aggressive ones hop pillars with pads / grapples more. They back off the rim when someone is
-- aiming at them, and take a step in after a shot. Every bot has its own reaction speed and zones out now and then.
-- Still beginners: same aim error, wrong items, hesitation and reaction delays; no new force, no aimbot, no labels.
local BotAI = {}

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")

local CombatUtil = nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
local BotUseItem = SSS:WaitForChild("BotUseItem", 10)
local BotBackpack = nil
pcall(function() BotBackpack = require(SSS:WaitForChild("BotBackpack", 10)) end)
local BotChat = nil -- v64: rare, human chat lines
pcall(function() BotChat = require(SSS:WaitForChild("BotChat", 10)) end)
local function say(model, kind) if BotChat then pcall(BotChat.event, model, kind) end end
local function backpackOf(model, create) return BotBackpack and BotBackpack.get(model, create) or nil end

BotAI.TICK = 0.15
BotAI.BASE_SPEED = 16

-- v96 (Tab, item overhaul): the item list comes from ReplicatedStorage.ItemSystem.ItemDefs (same items as players).
-- Tool name -> { id, use, range, min, def }. use: "ranged" (charge/throw, aimed arc), "melee", "self", "defend", "swap".
-- range = how far away the enemy may be for it to make sense (beginners guess a bit short of the real range).
local ItemDefs, Ballistics = nil, nil
pcall(function()
	local IS = game:GetService("ReplicatedStorage"):WaitForChild("ItemSystem", 10)
	ItemDefs = require(IS:WaitForChild("ItemDefs"))
	Ballistics = require(IS:WaitForChild("Ballistics"))
end)
BotAI.ITEMS = {}
if ItemDefs then
	for id, d in pairs(ItemDefs.Items) do
		local use = (d.kind == "charge" or d.kind == "throw") and "ranged" or (d.kind == "melee" and "melee")
			or (d.kind == "target" and "swap") or (id == "Shield" and "defend") or "self"
		if d.bot and d.bot.use then use = d.bot.use end
		BotAI.ITEMS[d.tool] = { id = id, use = use, range = d.bot and d.bot.range or d.range, min = d.bot and d.bot.min or (use == "ranged" and 8 or nil), def = d }
	end
end

-- R15 default animations (bots are built like the players' R15 avatars)
local ANIM_IDS = {
	idle = "rbxassetid://507766388", walk = "rbxassetid://507777826", run = "rbxassetid://507767714",
	jump = "rbxassetid://507765000", fall = "rbxassetid://507767968", tool = "rbxassetid://507768375",
}

local rng = Random.new()
local function rand(a, b) return a + rng:NextNumber() * (b - a) end
local function chance(p) return rng:NextNumber() < p end
local function gauss() -- ~N(0,1)
	local u1, u2 = math.max(rng:NextNumber(), 1e-6), rng:NextNumber()
	return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
end
local function flat(v) return Vector3.new(v.X, 0, v.Z) end

------------------------------------------------------------------------------------------------------------------
-- personality: every bot is a different beginner. skill 0.2–0.45 (1 = a perfect player).
------------------------------------------------------------------------------------------------------------------
function BotAI.makePersonality(r)
	r = r or rng
	local function rr(a, b) return a + r:NextNumber() * (b - a) end
	local styles = { "aggressive", "cautious", "wanderer" }
	local style = styles[r:NextInteger(1, 3)]
	local p = {
		style = style,
		skill = rr(0.2, 0.45),
		reactMin = rr(0.40, 0.60), reactMax = 0, -- v244: floor back to 0.40 s (v231 was 0.32-0.55; v230 0.4-1.2 for all)
		edgeMargin = rr(4.5, 8),          -- how close to the rim they dare to walk
		jumpiness = rr(0.01, 0.06),       -- hops per second while walking
		lookAround = rr(0.2, 0.5),
		attackGap = { 1.8, 3.6 },         -- seconds between "I should use an item" thoughts
		wasteChance = rr(0.12, 0.22),     -- uses a random/wrong item
		forgetChance = rr(0.1, 0.22),     -- has items but doesn't think to use one
		recoverChance = rr(0.45, 0.75),   -- walks back to the middle after being knocked toward the rim
		grappleUses = 0,
		clumsy = rr(0.10, 0.15),          -- v200: chance to forget about your own armed trap and walk right into it
	}
	p.reactMax = p.reactMin + rr(0.5, 0.9)
	p.fumble = rr(0.08, 0.16)          -- v244: chance of an extra beat before using an item (looking for the slot)
	p.distracted = rr(0.12, 0.22)      -- v244: chance a reaction takes 1.2-1.6x longer (never shorter)
	p.grudge = rr(1.6, 2.2)              -- v231: how much they want revenge on whoever hit them
	p.hopChance = rr(0.5, 0.65)          -- v231: Jump Pad hop over to a target's pillar
	p.grappleChase = rr(0.1, 0.16)       -- v231: Grappling Hook over to a target's pillar
	p.zoneOut = rr(0.25, 0.45)           -- v231: chance, every 25-60 s, to zone out for a few seconds (like checking chat)
	if style == "aggressive" then
		p.attackGap = { 1.4, 3 }; p.edgeMargin -= 1; p.forgetChance -= 0.05
		p.reactMax -= 0.1; p.grudge += 0.3; p.hopChance += 0.12; p.grappleChase += 0.08; p.zoneOut -= 0.1
	elseif style == "cautious" then
		p.attackGap = { 2.4, 4.5 }; p.edgeMargin += 1; p.recoverChance += 0.1; p.hopChance -= 0.15
	else
		p.attackGap = { 2.8, 5 }; p.lookAround += 0.15
	end
	p.reactMax = math.max(p.reactMax, p.reactMin + 0.4) -- v244: every bot keeps a real spread of reaction times
	-- v244: a favourite kind of item (people have a go-to); weighted x2 when it fits, never forced
	local favs = { "ranged", "melee", "zap", "gust", "swap", "self", "defend" }
	p.favUse = favs[r:NextInteger(1, #favs)]
	return p
end

-- v244: one human reaction delay (s). Never below reactMin; now and then a distracted, slower one.
function BotAI.reactDelay(pers, r)
	r = r or rng
	local d = pers.reactMin + r:NextNumber() * (pers.reactMax - pers.reactMin)
	if r:NextNumber() < (pers.distracted or 0) then d *= 1.2 + r:NextNumber() * 0.4 end
	return d
end

-- v244: the v231 quick shot after reaching the rim, toned down: nil = no quick shot this time (half the time),
-- else the delay until the next item thought = a reaction + 0.8-1.4 s (v231: a reaction alone, 0.27-1.3 s).
function BotAI.quickShotDelay(pers, r)
	r = r or rng
	if r:NextNumber() < 0.5 then return nil end
	return BotAI.reactDelay(pers, r) + 0.8 + r:NextNumber() * 0.6
end

-- v244: stuck against something while walking: a point 6-10 studs off to one side of the blocked direction
-- (90-150 degrees round), kept `margin` inside the rim; nil when nothing fits (caller walks to the middle).
function BotAI.unstickPoint(pl, pos, blocked, margin, r)
	r = r or rng
	local b = Vector3.new(blocked.X, 0, blocked.Z)
	if b.Magnitude < 0.05 then b = Vector3.new(pl.cx - pos.X, 0, pl.cz - pos.Z) end
	if b.Magnitude < 0.05 then b = Vector3.new(1, 0, 0) end
	b = b.Unit
	local side = r:NextNumber() < 0.5 and 1 or -1
	for i = 1, 8 do
		local ang = math.rad(90 + r:NextNumber() * 60) * side
		if i % 2 == 0 then ang = -ang end
		local c, s = math.cos(ang), math.sin(ang)
		local d = Vector3.new(b.X * c - b.Z * s, 0, b.X * s + b.Z * c)
		local p = Vector3.new(pos.X, pos.Y, pos.Z) + d * (6 + r:NextNumber() * 4)
		if BotAI.edgeDist(pl, p) >= margin then return p end
	end
	return nil
end

------------------------------------------------------------------------------------------------------------------
-- arena geometry: the pillars (Arena.Outer1..12 + MiddlePillar)
------------------------------------------------------------------------------------------------------------------
local pillarCache = nil
function BotAI.getPillars()
	if pillarCache then return pillarCache end
	local list = {}
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		for _, m in ipairs(arena:GetChildren()) do
			if m:IsA("Model") and (m.Name:match("^Outer%d+$") or m.Name == "MiddlePillar") then
				local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
				if ok then
					table.insert(list, { model = m, cx = cf.Position.X, cz = cf.Position.Z, hx = size.X / 2, hz = size.Z / 2,
						top = cf.Position.Y + size.Y / 2 })
				end
			end
		end
	end
	if #list > 0 then pillarCache = list end
	return list
end

function BotAI.pillarAt(pos)
	local best, bestD = nil, math.huge
	for _, pl in ipairs(BotAI.getPillars()) do
		local dx, dz = math.max(0, math.abs(pos.X - pl.cx) - pl.hx), math.max(0, math.abs(pos.Z - pl.cz) - pl.hz)
		local d = dx * dx + dz * dz
		if d < bestD then best, bestD = pl, d end
	end
	return best
end

-- distance from pos to the pillar's rim (negative = outside)
function BotAI.edgeDist(pl, pos)
	return math.min(pl.hx - math.abs(pos.X - pl.cx), pl.hz - math.abs(pos.Z - pl.cz))
end

local rayParams = nil
local function groundBelow(pos)
	local pl = BotAI.getPillars()
	if #pl == 0 then return true end -- no arena info: don't block movement
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		local inc = {}
		for _, p in ipairs(pl) do table.insert(inc, p.model) end
		rayParams.FilterDescendantsInstances = inc
	end
	local hit = Workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -18, 0), rayParams)
	return hit ~= nil
end
BotAI._groundBelow = groundBelow

-- a random standable point on this pillar, at least `margin` from the rim
function BotAI.safePoint(pl, margin, y, near, nearRadius)
	for _ = 1, 8 do
		local x, z
		if near then
			local a = rand(0, math.pi * 2)
			local r = rand(2, nearRadius or 10)
			x, z = near.X + math.cos(a) * r, near.Z + math.sin(a) * r
		else
			x = pl.cx + rand(-1, 1) * math.max(1, pl.hx - margin)
			z = pl.cz + rand(-1, 1) * math.max(1, pl.hz - margin)
		end
		x = math.clamp(x, pl.cx - pl.hx + margin, pl.cx + pl.hx - margin)
		z = math.clamp(z, pl.cz - pl.hz + margin, pl.cz + pl.hz - margin)
		local p = Vector3.new(x, y, z)
		if groundBelow(p) then return p end
	end
	return Vector3.new(pl.cx, y, pl.cz)
end

-- a point on the near side of the pillar toward `toward`, stopping `margin` short of the rim (hesitant beginners)
function BotAI.edgePointToward(pl, toward, margin, y)
	local dir = flat(toward - Vector3.new(pl.cx, 0, pl.cz))
	if dir.Magnitude < 0.1 then return Vector3.new(pl.cx, y, pl.cz) end
	dir = dir.Unit
	local reach = math.min(pl.hx / math.max(math.abs(dir.X), 1e-3), pl.hz / math.max(math.abs(dir.Z), 1e-3))
	local d = math.max(0, reach - margin - rand(0, 4))
	local side = Vector3.new(-dir.Z, 0, dir.X) * rand(-5, 5)
	local p = Vector3.new(pl.cx, y, pl.cz) + dir * d + side
	if not groundBelow(p) then p = Vector3.new(pl.cx, y, pl.cz) + dir * (d * 0.5) end
	return p
end

-- v231: a spot a step or two short of `to` on the same pillar (slightly to one side), never closer than `margin` to the rim
function BotAI.approachPoint(pl, from, to, margin, y)
	local d = flat(to - from)
	local back = d.Magnitude > 0.1 and d.Unit or Vector3.new(1, 0, 0)
	local side = Vector3.new(-back.Z, 0, back.X) * rand(-1.5, 1.5)
	local p = to - back * rand(2.5, 4) + side
	local x = math.clamp(p.X, pl.cx - pl.hx + margin, pl.cx + pl.hx - margin)
	local z = math.clamp(p.Z, pl.cz - pl.hz + margin, pl.cz + pl.hz - margin)
	p = Vector3.new(x, y, z)
	if not groundBelow(p) then return Vector3.new(pl.cx, y, pl.cz) end
	return p
end

-- curved path (quadratic bezier with a random bow) so they never beeline in a perfect straight line
function BotAI.curvedPath(from, to)
	local d = flat(to - from)
	local len = d.Magnitude
	if len < 6 then return { to } end
	local perp = Vector3.new(-d.Z, 0, d.X).Unit
	local mid = from:Lerp(to, rand(0.4, 0.6)) + perp * (len * rand(-0.3, 0.3))
	local pts = {}
	local n = len > 18 and 3 or 2
	for i = 1, n do
		local t = i / n
		local p = from * (1 - t) ^ 2 + mid * 2 * (1 - t) * t + to * t * t
		table.insert(pts, Vector3.new(p.X, to.Y, p.Z))
	end
	return pts
end

-- v200 self-affect: items now catch their own owner (traps after a 1 s grace + once you've stepped out). A bot steps around
-- its OWN armed ones (ItemHandler publishes them as CombatUtil.ownHazards); `skip` = hazards this bot is being clumsy about.
function BotAI.ownHazards(model)
	if not (CombatUtil and CombatUtil.ownHazards) then return {} end
	local ok, list = pcall(CombatUtil.ownHazards, model)
	return ok and list or {}
end
-- bend a walk (from -> pts) around the hazards: a point inside one slides out sideways, a leg that cuts through gets
-- two detour points round the side (the other side if there's no ground there)
function BotAI.avoidPath(from, pts, hz, skip)
	if not hz or #hz == 0 then return pts, 0 end
	local bent = 0
	local function onGround(q, y) return groundBelow(Vector3.new(q.X, y, q.Z)) end
	for _, h in ipairs(hz) do
		if not (skip and skip[h.key]) then
			local out = {}
			local prev = from
			for _, p0 in ipairs(pts) do
				local p = p0
				local ab = flat(p - prev)
				local fwd = ab.Magnitude > 0.1 and ab.Unit or Vector3.new(0, 0, -1)
				local side = Vector3.new(-fwd.Z, 0, fwd.X)
				local dp = flat(p - h.pos)
				if dp.Magnitude < h.r then -- the stop itself is in it: stop beside it instead
					local s = (dp:Dot(side) >= 0) and side or -side
					local q = h.pos + s * (h.r + 1)
					if not onGround(q, p.Y) then q = h.pos - s * (h.r + 1) end
					if onGround(q, p.Y) then p = Vector3.new(q.X, p.Y, q.Z) bent += 1 end
					ab = flat(p - prev)
				end
				local L2 = ab:Dot(ab)
				if L2 > 1e-3 then
					local t = math.clamp(flat(h.pos - prev):Dot(ab) / L2, 0, 1)
					local c = flat(prev) + ab * t
					local dc = flat(c - flat(h.pos))
					if dc.Magnitude < h.r and t > 0 and t < 1 then
						local u = ab.Unit
						local sd = Vector3.new(-u.Z, 0, u.X)
						local s = (dc:Dot(sd) >= 0) and sd or -sd
						local function det(sg)
							local q1 = h.pos + sg * (h.r + 1.5) - u * (h.r * 0.75)
							local q2 = h.pos + sg * (h.r + 1.5) + u * (h.r * 0.75)
							if onGround(q1, p.Y) and onGround(q2, p.Y) then return q1, q2 end
							return nil
						end
						local q1, q2 = det(s)
						if not q1 then q1, q2 = det(-s) end
						if q1 then
							table.insert(out, Vector3.new(q1.X, p.Y, q1.Z))
							table.insert(out, Vector3.new(q2.X, p.Y, q2.Z))
							bent += 1
						end
					end
				end
				table.insert(out, p)
				prev = p
			end
			pts = out
		end
	end
	return pts, bent
end
-- the way out of an own armed hazard we're standing in (nil = not in one / nowhere safe to step)
function BotAI.escapeOwn(pos, hz, skip)
	for _, h in ipairs(hz or {}) do
		if not (skip and skip[h.key]) then
			local d = flat(pos - h.pos)
			if d.Magnitude < h.r then
				local base = d.Magnitude > 0.3 and d.Unit or Vector3.new(1, 0, 0)
				for _, ang in ipairs({ 0, 0.8, -0.8, 1.6, -1.6, math.pi }) do
					local c, s = math.cos(ang), math.sin(ang)
					local dir = Vector3.new(base.X * c - base.Z * s, 0, base.X * s + base.Z * c)
					local q = h.pos + dir * (h.r + 2)
					q = Vector3.new(q.X, pos.Y, q.Z)
					if groundBelow(q) then return q, h end
				end
				return nil, h
			end
		end
	end
	return nil, nil
end

------------------------------------------------------------------------------------------------------------------
-- targets: everyone else in the round (players and bots alike), spread attention, grudge on whoever hit us last
------------------------------------------------------------------------------------------------------------------
local function fighters(model)
	if CombatUtil then
		-- v120: a Ghost Potion drinker isn't seen
		local out = {}
		for _, t in ipairs(CombatUtil.getTargets(model)) do
			if (t.model:GetAttribute("SOPGhostUntil") or 0) <= os.clock() then table.insert(out, t) end
		end
		return out
	end
	return {}
end

-- v114 Decoy: an enemy's decoy within reach is who we go after (it has their name on it)
local function nearDecoy(model, pos)
	local pf = Workspace:FindFirstChild("SOPPlaced")
	if not pf then return nil end
	local best, bd = nil, 110
	for _, m in ipairs(pf:GetChildren()) do
		if m:GetAttribute("Decoy") and m:GetAttribute("OwnerName") ~= model.Name and m.PrimaryPart then
			local dd = (m.PrimaryPart.Position - pos).Magnitude
			if dd < bd then best, bd = m, dd end
		end
	end
	if not best then return nil end
	return { model = best, root = best.PrimaryPart, hum = { Health = 100 }, player = nil, isBot = false, isDecoy = true }
end
BotAI.nearDecoy = nearDecoy

local function resolveByName(name)
	if not name then return nil end
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then return plr.Character end
	local bots = Workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(name) or nil
end

-- v231: who each bot is currently going after (weak keys, server-only: nothing replicates, no labels)
BotAI._targetOf = setmetatable({}, { __mode = "k" })
local function chasersOf(targetModel, except)
	local n = 0
	for m, t in pairs(BotAI._targetOf) do
		if t == targetModel and m ~= except and m.Parent then n += 1 end
	end
	return n
end
BotAI._chasersOf = chasersOf

function BotAI.pickTarget(model, myPos, list, current, pers)
	local grudge = nil
	local t = model:GetAttribute("LastHitTime")
	if t and os.clock() - t < 12 then grudge = resolveByName(model:GetAttribute("LastHitBy")) end
	local total, weighted = 0, {}
	local now = os.clock()
	for _, e in ipairs(list) do
		if not e.model:GetAttribute("Phased") then -- an invisible Phantom can't be seen
			local d = (e.root.Position - myPos).Magnitude
			if d < 140 then
				local w = 1 / (1 + d / 20) ^ 2 -- mostly whoever is closest (the next pillar over), sometimes others
				if e.model == grudge then w *= (pers and pers.grudge or 1.8) end
				if e.model == current then w *= 1.3 end
				-- v231: kill credit goes to the last hitter (v229), so like players they go for the easy knock-offs:
				-- someone teetering near their own rim, or someone another fighter just hit
				local tp = BotAI.pillarAt(e.root.Position)
				if tp and BotAI.edgeDist(tp, e.root.Position) < 5 then w *= 1.5 end
				local eh = e.model:GetAttribute("LastHitTime")
				if eh and now - eh < 2 and e.model:GetAttribute("LastHitBy") ~= model.Name then w *= 1.35 end
				-- v231: a real player is a little more interesting than another bot (solo rounds get action) ...
				if e.player then w *= 1.35 end
				-- ... but nobody gets mobbed: each other bot already on them makes them much less likely
				if not e.isDecoy then w *= 0.5 ^ chasersOf(e.model, model) end
				w *= rand(0.7, 1.3)
				total += w
				table.insert(weighted, { e = e, w = w })
			end
		end
	end
	if total <= 0 then return nil end
	local roll = rng:NextNumber() * total
	for _, x in ipairs(weighted) do
		roll -= x.w
		if roll <= 0 then return x.e end
	end
	return weighted[#weighted].e
end

------------------------------------------------------------------------------------------------------------------
-- items
------------------------------------------------------------------------------------------------------------------
function BotAI.heldTools(model)
	local list = {}
	for _, c in ipairs({ model, backpackOf(model, false) or false }) do
		if c then
			for _, t in ipairs(c:GetChildren()) do
				if t:IsA("Tool") and BotAI.ITEMS[t.Name] then table.insert(list, t) end
			end
		end
	end
	return list
end

-- Which held item would a beginner reach for right now? Returns tool, reason ("fit" | "waste") or nil.
-- ctx = { dist = distance to target or nil, hitRecently = bool, enemyClose = bool, myEdge = rim distance,
--         cooldownOk = function(name) }
function BotAI.chooseItem(tools, ctx, pers, r)
	r = r or rng
	if #tools == 0 then return nil end
	if r:NextNumber() < pers.forgetChance then return nil end
	local fits = {}
	for _, t in ipairs(tools) do
		local info = BotAI.ITEMS[t.Name]
		local ok = ctx.cooldownOk == nil or ctx.cooldownOk(t.Name)
		if ok and info then
			local d = ctx.dist
			local good = false
			if info.use == "defend" then good = ctx.hitRecently or (d ~= nil and d < 10)
			elseif info.use == "self" then good = ctx.hitRecently or (d ~= nil and d < 14) or r:NextNumber() < 0.15
			elseif info.use == "leap" or info.use == "pad" or info.use == "grapple" then good = false -- only used by their own plans (v107: Jump Pad hop, v111: Grappling Hook)
			elseif info.use == "gust" then good = d ~= nil and d <= (info.range or 15) -- v111 Wind Fan: only when someone's close
			elseif info.use == "zap" then good = d ~= nil and d <= (info.range or 40) -- v112 Lightning Staff / Magnet: point at them
			elseif info.use == "pulse" then good = d ~= nil and d <= (info.range or 11) -- v113 Thunder Drum: when they're close
			elseif info.use == "rocket" then good = d ~= nil and d >= 8 and d <= (info.range or 20) -- v116 Rocket Boots: slam onto them
			elseif info.use == "plow" then good = d ~= nil and d <= (info.range or 10) -- v121 Umbrella: open it and walk into them
			elseif info.use == "remote" then good = d ~= nil and d <= (info.range or 38) and (t:GetAttribute("SOPBeaconDown") or (ctx.myEdge == nil or ctx.myEdge > 6)) -- v123: drop the beacon away from our own edge, then beam them over
			elseif info.use == "lantern" then good = d ~= nil and d <= (info.range or 20) and (ctx.hitRecently or r:NextNumber() < 0.5) -- v125 Lantern
			elseif info.use == "jet" then good = false -- v121 Jetpack: saves the bot when it's knocked off (recovery above)
			elseif info.use == "cloud" or info.use == "rewind" then good = false -- v115: only to save ourselves (recovery above)
			elseif info.use == "decoy" then good = ctx.hitRecently or (d ~= nil and d < 30) -- v114 Decoy: when someone's coming for us
			elseif info.use == "cannon" then good = d ~= nil and d >= 18 and d <= (info.range or 100) -- v114 Cannon: someone in range, not on top of us
			elseif info.use == "mirror" then good = d ~= nil and d >= 14 and d <= 90 and (ctx.hitRecently or r:NextNumber() < 0.3) -- v112 Mirror Shield vs shooters
			elseif info.use == "portal" then good = d ~= nil and d > 30 and r:NextNumber() < 0.4 -- v112 Portal Pads: a way over to them
			elseif info.use == "swap" then good = d ~= nil and d <= info.range and ((ctx.myEdge ~= nil and ctx.myEdge < 8) or r:NextNumber() < 0.35)
			elseif d ~= nil then good = d <= info.range and d >= (info.min or 0) end
			if good then table.insert(fits, t) end
		end
	end
	-- beginners: sometimes grab the wrong thing or waste one
	if r:NextNumber() < pers.wasteChance then
		local pool = {}
		for _, t in ipairs(tools) do
			local u = BotAI.ITEMS[t.Name].use
			local inf2 = BotAI.ITEMS[t.Name]
			local tooClose = inf2.use == "ranged" and ctx.dist ~= nil and ctx.dist < (inf2.min or 0) -- v244: never lob one at our own feet
			if u ~= "leap" and u ~= "pad" and u ~= "grapple" and u ~= "jet" and not tooClose and (ctx.cooldownOk == nil or ctx.cooldownOk(t.Name)) then table.insert(pool, t) end
		end
		if #pool > 0 then return pool[r:NextInteger(1, #pool)], "waste" end
	end
	if #fits == 0 then return nil end
	-- they don't always pick the best one; pick any fitting item. v244: the bot's favourite kind counts double, and the
	-- item it used last counts less (people mix it up instead of spamming one thing)
	local total, w = 0, {}
	for i, t in ipairs(fits) do
		local info = BotAI.ITEMS[t.Name]
		local wt = 1
		if pers.favUse and info.use == pers.favUse then wt *= 2 end
		if pers.lastItem and info.id == pers.lastItem and #fits > 1 then wt *= 0.4 end
		w[i] = wt; total += wt
	end
	local x = r:NextNumber() * total
	for i, t in ipairs(fits) do
		x -= w[i]
		if x <= 0 then return t, "fit" end
	end
	return fits[#fits], "fit"
end

-- yaw error in degrees for an aimed item: skill 0.2 -> sd ~40°, 0.45 -> sd ~28°; plus a habit of over/under-turning
function BotAI.aimError(pers, r)
	r = r or rng
	local u1, u2 = math.max(r:NextNumber(), 1e-6), r:NextNumber()
	local g = math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2)
	return g * (1 - pers.skill) * 50 + (r:NextNumber() < 0.15 and (r:NextNumber() < 0.5 and -25 or 25) or 0)
end

------------------------------------------------------------------------------------------------------------------
-- the brain
------------------------------------------------------------------------------------------------------------------
local function setupAnimations(hum)
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then animator = Instance.new("Animator") animator.Parent = hum end
	local tracks = {}
	for name, id in pairs(ANIM_IDS) do
		local ok, track = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = id
			return animator:LoadAnimation(a)
		end)
		if ok and track then
			track.Looped = (name ~= "jump")
			track.Priority = (name == "idle") and Enum.AnimationPriority.Idle
				or (name == "tool") and Enum.AnimationPriority.Action or Enum.AnimationPriority.Movement
			tracks[name] = track
		end
	end
	return tracks
end

local function playBase(tracks, state, name, speedScale)
	local tr = tracks[name]
	if not tr then return end
	if state.anim ~= name then
		state.anim = name
		for k, t in pairs(tracks) do
			if k ~= "tool" and k ~= name and t.IsPlaying then t:Stop(0.2) end
		end
		tr:Play(0.2)
	end
	if speedScale then tr:AdjustSpeed(speedScale) end
end

-- v68: a bot's brain that errors is restarted (up to 3 times) instead of leaving the bot standing still for the round.
-- Every bot runs its own brain, so one bot's error never stops the others.
local brain
function BotAI.start(model, isRestart)
	if model:GetAttribute("BotAIRunning") then return end
	model:SetAttribute("BotAIRunning", true)
	task.spawn(function()
		local ok, err = xpcall(brain, debug.traceback, model, isRestart)
		if ok then return end
		local n = (model:GetAttribute("BotAIRestarts") or 0) + 1
		warn("[BotAI] v68: brain error (restart " .. n .. "): " .. tostring(err))
		pcall(function() model:SetAttribute("BotAIRunning", nil) end)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if n <= 3 and model.Parent and hum and hum.Health > 0 then
			model:SetAttribute("BotAIRestarts", n)
			task.delay(1, function()
				if model.Parent and hum.Parent and hum.Health > 0 then BotAI.start(model, true) end
			end)
		end
	end)
end

brain = function(model, isRestart)
	do
		local root = model:FindFirstChild("HumanoidRootPart")
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not hum then return end
		local pers = BotAI.makePersonality()
		model:SetAttribute("BotStyle", pers.style)
		model:SetAttribute("BotSkill", math.floor(pers.skill * 100) / 100)
		if BotChat and not isRestart then
			pcall(BotChat.register, model)
			task.delay(rand(1, 6), function() if model.Parent then say(model, "start") end end)
		end
		local lastHitSeen = model:GetAttribute("LastHitTime")
		local saidFall = false
		local featherTried, featherEnd, featherFlaps, nextFlap = false, 0, 0, 0 -- v106 Feather recovery
		local nextPadCheck = os.clock() + 3 -- v107 Jump Pad hop
		local nextHazCheck = os.clock() + 1 -- v200: own armed traps
		local nextIdleChat = os.clock() + rand(40, 90)
		local nextZoneCheck = os.clock() + rand(15, 40) -- v231: zoning out now and then
		local zonedUntil = 0
		local quickShotUsed = false -- v231: one quicker shot after arriving at the rim with someone in range
		local nextThreatCheck = os.clock() + 1 -- v231: someone aiming at us while we stand near the rim
		local nextFollow = 0 -- v231: keep walking up to a target on our own pillar

		local tracks = setupAnimations(hum)
		local animState = {}
		local held = nil            -- the Tool in hand
		local path, pathIdx, pathDeadline = nil, 0, 0
		local plan, planUntil = "idle", os.clock() + rand(0.3, 1.5) -- first beat: look around like a person loading in
		local target, retargetAt = nil, 0
		local nextThought = os.clock() + rand(1.5, 3.5)
		local pending = nil         -- an action waiting out its reaction delay
		local lastPos, stuckSince = root.Position, os.clock()
		local stuckCount, lastStuckAt = 0, 0 -- v244: unstick
		local nextHopCheck = 0
		local hesitateUntil = 0
		local nextEquipCheck = os.clock() + rand(1, 2)
		local resumeAfterHesitate = false
		local recovering = false
		local myCooldowns = {}
		local myPortalSpot = nil -- v112: where this bot's first portal went
		local CD = {} -- v96: from ItemDefs
		for _, inf in pairs(BotAI.ITEMS) do CD[inf.id] = inf.def.cooldown or 1 end

		local function myPillar() return BotAI.pillarAt(root.Position) end

		local function setSpeed(s)
			if CombatUtil then CombatUtil.setBase(hum, s) else hum.WalkSpeed = s end
		end

		local clumsyAbout = setmetatable({}, { __mode = "k" }) -- v200: own hazards this bot forgot about (until a time)
		local function skipSet()
			local now0, s = os.clock(), {}
			for k, untilT in pairs(clumsyAbout) do if untilT > now0 then s[k] = true end end
			return s
		end
		local function walkTo(goal)
			path = BotAI.curvedPath(root.Position, goal)
			do -- v200: walk around our own armed traps (a clumsy moment and we forget one for a few seconds)
				local hz = BotAI.ownHazards(model)
				if #hz > 0 then
					for _, h in ipairs(hz) do
						if clumsyAbout[h.key] == nil and chance(pers.clumsy or 0) then clumsyAbout[h.key] = os.clock() + rand(3, 6) end
						if clumsyAbout[h.key] == nil then clumsyAbout[h.key] = 0 end
					end
					path = BotAI.avoidPath(root.Position, path, hz, skipSet())
				end
			end
			pathIdx = 1
			pathDeadline = os.clock() + 2.5
			hum:MoveTo(path[1])
		end
		local function stopWalking()
			path = nil
			resumeAfterHesitate = false
			hum:MoveTo(root.Position)
		end

		-- turn toward a direction over ~0.25 s (not an instant snap)
		local function turnToward(dir)
			dir = flat(dir)
			if dir.Magnitude < 0.05 then return end
			dir = dir.Unit
			hum.AutoRotate = false
			local start = flat(root.CFrame.LookVector)
			if start.Magnitude < 0.05 then start = dir end
			for i = 1, 5 do
				if not root.Parent then break end
				local v = start:Lerp(dir, i / 5)
				if v.Magnitude > 0.01 then root.CFrame = CFrame.lookAt(root.Position, root.Position + v.Unit) end
				task.wait(0.05)
			end
		end

		local function equip(tool)
			if held == tool and tool.Parent == model then return end
			local bp = backpackOf(model, true)
			for _, c in ipairs(model:GetChildren()) do
				if c:IsA("Tool") and c ~= tool then if bp then c.Parent = bp else c:Destroy() end end
			end
			pcall(function() hum:EquipTool(tool) end)
			if tool.Parent ~= model then tool.Parent = model end
			held = tool
			-- v96: item tools have their own hold animations (ItemHandler plays them on the bot); the stock tool pose only for others
			if not BotAI.ITEMS[tool.Name] and tracks.tool and not tracks.tool.IsPlaying then tracks.tool:Play(0.2) end
			if BotAI.ITEMS[tool.Name] and tracks.tool and tracks.tool.IsPlaying then tracks.tool:Stop(0.2) end
			-- debug counters (read by the live check): equips per bot and per server
			model:SetAttribute("BotEquips", (model:GetAttribute("BotEquips") or 0) + 1)
			SSS:SetAttribute("BotEquipsTotal", (SSS:GetAttribute("BotEquipsTotal") or 0) + 1)
		end

		-- v96: every item is used the way a player uses it (draw + aim an arc, swing, drink, point a swap), through the same
		-- server code (ItemHandler.perform via BotUseItem). Beginner aim: a small random error on top of a correct arc.
		local function useTool(tool, aimAt, forceAim)
			local info = BotAI.ITEMS[tool.Name]
			if not info or not BotUseItem then return false end
			equip(tool)
			task.wait(rand(0.25, 0.7)) -- switching to the item, like a thumb finding the slot
			if chance(pers.fumble or 0) then task.wait(rand(0.25, 0.7)) end -- v244: "wait, which one was it" (only ever slower)
			if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then return false end
			local def = info.def
			local head = model:FindFirstChild("Head") or root
			local function face(pos)
				local dir = flat(pos - root.Position)
				if dir.Magnitude > 0.1 then turnToward(dir) end
			end
			local ok, used
			-- v104 Smoke Bomb: a bot in a smoke cloud (or aiming at someone in one) can't see to shoot
			local function smoky(m) return m ~= nil and (m:GetAttribute("InSmokeUntil") or 0) > os.clock() end
			if info.use == "ranged" and aimAt and (smoky(model) or smoky(target and target.model)) then return false end
			if (info.use == "ranged" or info.use == "zap") and (model:GetAttribute("SOPInkUntil") or 0) > os.clock() then return false end -- v120: inked = can't aim
			if target and (target.model:GetAttribute("SOPGhostUntil") or 0) > os.clock() then return false end -- v120: lost them
			if (info.use == "ranged" or info.use == "portal") and aimAt and Ballistics then
				face(aimAt)
				-- v110: the server says no to a draw it couldn't fire (e.g. the Boomerang is still out): back off a moment
				local okS, started = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "start" }) end)
				if not (okS and started) then
					myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.5
					return false
				end
				local dist = (aimAt - root.Position).Magnitude
				local bmin, bmax = (def.bot and def.bot.minCharge) or 0.5, (def.bot and def.bot.maxCharge) or 1
				local charge = math.clamp(rand(bmin, bmax) + (dist > 90 and 0.25 or 0), bmin, 1)
				task.wait((def.chargeTime or 0.6) * charge + rand(0.05, 0.35)) -- drawing, then a beat to "aim"
				if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then
					BotUseItem:Invoke(model, info.id, { phase = "cancel" })
					return false
				end
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if def.proj.onHit == "portal" then
					-- v112 Portal Pads: the first one a few steps ahead, the second over by the target; then walk into the first
					local fwd = flat(tgtPos - root.Position)
					fwd = fwd.Magnitude > 0.1 and fwd.Unit or flat(root.CFrame.LookVector)
					if (tool:GetAttribute("Uses") or 2) >= 2 or not myPortalSpot then
						local spot = root.Position + fwd * 7 - Vector3.new(0, 2.5, 0)
						if groundBelow(spot + Vector3.new(0, 3, 0)) then tgtPos = spot myPortalSpot = spot end
					else
						tgtPos = tgtPos - Vector3.new(0, 2.5, 0)
					end
				end
				local look = flat(tgtPos - root.Position)
				local origin = head.Position + Vector3.new(0, 0.3, 0) + (look.Magnitude > 0.1 and look.Unit * 1.2 or Vector3.zero)
				-- v101: left-hand Bow / Slingshot shots leave from just in front of the bow, like a player's
				local heldTool = model:FindFirstChildOfClass("Tool")
				local nock = heldTool and heldTool:FindFirstChild("HoldRoot") and heldTool.HoldRoot:FindFirstChild("Nock")
				if nock and nock:IsA("Attachment") and look.Magnitude > 0.1 then
					local rest = nock:GetAttribute("Rest")
					local o2 = (typeof(rest) == "Vector3" and nock.Parent.CFrame:PointToWorldSpace(Vector3.new(0, rest.Y, 0)) or nock.WorldPosition) + look.Unit * 0.6
					if (o2 - head.Position).Magnitude < 6 then origin = o2 end
				end
				local speed, dir
				if def.proj.path == "boomerang" then
					-- v107 Boomerang: throw it just far enough, a little to the left (it curves right), so the far end of the
					-- loop passes through them
					local to = tgtPos - origin
					local fl = Vector3.new(to.X, 0, to.Z)
					local dist = fl.Magnitude
					local c = math.clamp(((dist + 1.5) - def.proj.speedMin) / math.max(def.proj.speedMax - def.proj.speedMin, 1), 0, 1)
					charge = math.max(def.minCharge or 0, c ^ (1 / 0.85))
					speed = Ballistics.speedFor(def.proj, charge)
					local f = dist > 0.1 and fl.Unit or flat(root.CFrame.LookVector)
					if f.Magnitude < 0.1 then f = Vector3.new(0, 0, -1) end
					local lean = math.atan2((def.proj.bulge or 6) * 0.86, math.max(speed, 1))
					f = CFrame.Angles(0, lean, 0) * f
					dir = (f + Vector3.new(0, math.clamp(to.Y / math.max(dist, 1), -0.35, 0.35), 0)).Unit
				else
					speed = Ballistics.speedFor(def.proj, charge)
					-- v194: same per-item flight table as players (Defs.Ballistics). A beginner bot aims at the body and
					-- guesses the drop itself (lead 1 = perfect); guns / rockets (gravity 0) are just a straight line
					local lead = math.clamp(0.95 + gauss() * 0.16 * (1.25 - (pers.skill or 0.5)), 0.6, 1.15)
					if Ballistics.botDir then
						dir = Ballistics.botDir(def.proj, origin, tgtPos + Vector3.new(0, 0.5, 0), speed, lead)
					else
						dir = Ballistics.solve(origin, tgtPos + Vector3.new(0, 0.5, 0), speed, def.proj.gravity)
					end
				end
				if not dir then dir = (look.Unit + Vector3.new(0, 0.85, 0)).Unit end
				local miss = chance(0.15) and (chance(0.5) and -6 or 6) or 0
				dir = Ballistics.jitter(dir, gauss() * (1 - pers.skill) * 9 + miss, gauss() * (1 - pers.skill) * 5)
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "fire", origin = origin, dir = dir, charge = charge }) end)
				if not (ok and used) then
					-- v110: a refused release (died, round over, smoke...) puts the draw away instead of freezing in the pose
					pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end)
					myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0
				elseif def.proj.path == "boomerang" then
					-- v110: don't think about the Boomerang again until it's back in the hand
					local back = Ballistics.boomerangTime and Ballistics.boomerangTime(speed) or 2
					myCooldowns[info.id] = os.clock() + math.max(0, back - (CD[info.id] or 1)) + 0.2
				end
			elseif info.use == "melee" then
				if aimAt then face(aimAt) end
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "swing", dir = root.CFrame.LookVector }) end)
			elseif info.use == "gust" then -- v111 Wind Fan: face them and switch it on
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if not tgtPos then return false end
				face(tgtPos)
				local d = flat(tgtPos - root.Position)
				local dir = d.Magnitude > 0.1 and Ballistics and Ballistics.jitter(d.Unit, gauss() * (1 - pers.skill) * 10, 0) or root.CFrame.LookVector
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use", dir = dir }) end)
			elseif info.use == "swap" or info.use == "zap" then
				local tgtPos = (target and target.root.Parent and target.root.Position) or aimAt
				if not tgtPos then return false end
				face(tgtPos)
				local d = (tgtPos - head.Position)
				local dir = d.Magnitude > 0.1 and Ballistics and Ballistics.jitter(d.Unit, gauss() * (1 - pers.skill) * 6, gauss() * 2) or root.CFrame.LookVector
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use", dir = dir }) end)
			else
				if (info.use == "mirror" or info.use == "cannon" or info.use == "rocket" or info.use == "plow") and aimAt then face(aimAt) end -- v112: the mirror faces the shooter (v114: + cannon)
				ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "use" }) end)
				if ok and used and info.use == "plow" and target and target.root.Parent then -- v121: umbrella up, charge at them
					local tr = target.root
					task.spawn(function()
						for _ = 1, 8 do
							if not (model.Parent and hum.Health > 0 and tr.Parent) then break end
							local dd = tr.Position - root.Position
							if dd.Magnitude > 14 or dd.Y < -3 then hum:MoveTo(root.Position) break end -- never chase them off the edge
							hum:MoveTo(tr.Position)
							task.wait(0.45)
						end
					end)
				end
			end
			task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
			if not (ok and used) and info.use ~= "ranged" then
				myCooldowns[info.id] = os.clock() - (CD[info.id] or 1) + 1.0 -- v110: refused: try something else first
			end
			if ok and used and def.proj and def.proj.onHit == "portal" and (tool:GetAttribute("Uses") or 0) <= 0 and myPortalSpot then
				-- both portals are down: step into the near one
				local spot = myPortalSpot
				myPortalSpot = nil
				task.delay(rand(0.4, 0.9), function() if model.Parent and hum.Health > 0 then hum:MoveTo(spot + Vector3.new(0, 2.5, 0)) end end)
			end
			if ok and used then
				pers.lastItem = info.id -- v244: mix it up next time
				if not (myCooldowns[info.id] and myCooldowns[info.id] > os.clock()) then myCooldowns[info.id] = os.clock() end
				model:SetAttribute("BotUses", (model:GetAttribute("BotUses") or 0) + 1)
				SSS:SetAttribute("BotUsesTotal", (SSS:GetAttribute("BotUsesTotal") or 0) + 1)
				-- did that knock someone off? (a person would notice a couple of seconds later)
				local tgt = target
				if tgt and BotChat then
					task.delay(2.5, function()
						local tp = BotAI.pillarAt(tgt.root.Position)
						if not tgt.model.Parent or tgt.hum.Health <= 0 or (tp and tgt.root.Position.Y < tp.top - 10) then say(model, "knock") end
					end)
				end
			end
			return ok and used
		end

		-- v111 Grappling Hook: draw and fire the claw at a spot (a pillar rim); the server reels the bot in
		local function grappleAt(tool, spot)
			local info = BotAI.ITEMS[tool.Name]
			if not (info and BotUseItem and Ballistics) then return false end
			equip(tool)
			local okS, started = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "start" }) end)
			if not (okS and started) then return false end
			task.wait((info.def.chargeTime or 0.3) + rand(0.05, 0.2))
			if not (model.Parent and hum.Health > 0) then return false end
			local head = model:FindFirstChild("Head") or root
			local origin = head.Position + Vector3.new(0, 0.3, 0)
			local speed = Ballistics.speedFor(info.def.proj, 1)
			local dir = Ballistics.solve(origin, spot, speed, info.def.proj.gravity) or (spot - origin).Unit
			dir = Ballistics.jitter(dir, gauss() * (1 - pers.skill) * 3, gauss() * (1 - pers.skill) * 2)
			local ok, used = pcall(function() return BotUseItem:Invoke(model, info.id, { phase = "fire", origin = origin, dir = dir, charge = 1 }) end)
			if not (ok and used) then pcall(function() BotUseItem:Invoke(model, info.id, { phase = "cancel" }) end) return false end
			myCooldowns[info.id] = os.clock()
			model:SetAttribute("BotUses", (model:GetAttribute("BotUses") or 0) + 1)
			return true
		end

		local function cooldownOk(name)
			local info = BotAI.ITEMS[name]
			local t = info and myCooldowns[info.id]
			return not t or os.clock() - t >= (CD[info.id] or 5)
		end

		local function choosePlan(pl, list)
			local r = rng:NextNumber()
			quickShotUsed = false
			local loot = Workspace:FindFirstChild("CenterLoot")
			local y = root.Position.Y
			if loot and loot:IsA("BasePart") and chance(0.15) then
				-- go have a look at the centre loot (they can't jump that far, so they stop at the rim and stare)
				plan = "loot"; planUntil = os.clock() + rand(3, 6)
				walkTo(BotAI.edgePointToward(pl, loot.Position, pers.edgeMargin + 1, y))
			elseif target and r < (pers.style == "aggressive" and 0.85 or pers.style == "cautious" and 0.65 or 0.6) then
				plan = "engage"; planUntil = os.clock() + rand(5, 10)
				if BotAI.pillarAt(target.root.Position) == pl and target.root.Position.Y > pl.top - 3 then
					-- v231: they're on OUR pillar: walk right up to them (stopping a step short, a bit off to one side)
					walkTo(BotAI.approachPoint(pl, root.Position, target.root.Position, pers.edgeMargin * 0.6, y))
				else
					walkTo(BotAI.edgePointToward(pl, target.root.Position, pers.edgeMargin, y))
				end
			elseif r < 0.9 then
				plan = "wander"; planUntil = os.clock() + rand(2.5, 6)
				walkTo(BotAI.safePoint(pl, pers.edgeMargin, y, chance(0.6) and root.Position or nil, 14))
				if chance(0.25) then setSpeed(rand(11, 14)) else setSpeed(BotAI.BASE_SPEED) end
			else
				plan = "idle"; planUntil = os.clock() + rand(0.8, 2.5)
				stopWalking()
			end
		end

		while model.Parent and root.Parent and hum.Parent and hum.Health > 0 do
			local now = os.clock()
			local vel = root.AssemblyLinearVelocity
			local hspeed = flat(vel).Magnitude

			-- animation follows what the body is actually doing
			local st = hum:GetState()
			if st == Enum.HumanoidStateType.Freefall then playBase(tracks, animState, "fall")
			elseif st == Enum.HumanoidStateType.Jumping then playBase(tracks, animState, "jump")
			elseif hspeed > 1.2 then
				if hspeed > 10 then playBase(tracks, animState, "run", hspeed / 16) else playBase(tracks, animState, "walk", hspeed / 8) end
			else playBase(tracks, animState, "idle") end

			if model:GetAttribute("Frozen") or (CombatUtil and CombatUtil.hasMod(hum, "freeze")) then
				pending = nil
				task.wait(0.3)
				continue
			end
			if model:GetAttribute("SOPRedLightUntil") and (model:GetAttribute("SOPRedLightCalm") or 0) < 0.8 then -- v125 Whistle: freeze (most bots)
				if model:GetAttribute("SOPRedLightCalm") == nil then model:SetAttribute("SOPRedLightCalm", math.random()) end
				if (model:GetAttribute("SOPRedLightCalm") or 0) < 0.8 then
					pending = nil
					path = nil
					hum:Move(Vector3.zero, false)
					hum:MoveTo(root.Position)
					task.wait(0.2)
					continue
				end
			elseif not model:GetAttribute("SOPRedLightUntil") and model:GetAttribute("SOPRedLightCalm") ~= nil then
				model:SetAttribute("SOPRedLightCalm", nil)
			end
			if model:GetAttribute("SOPDizzyUntil") then -- v123 Sticky Hand: dizzy bots stumble about (a short random walk)
				pending = nil
				path = nil
				local ang = math.random() * math.pi * 2
				hum:Move(Vector3.new(math.cos(ang), 0, math.sin(ang)), false)
				task.wait(0.35)
				hum:Move(Vector3.zero, false)
				continue
			end

			local pl = myPillar()
			if not pl then task.wait(0.5) continue end

			-- v231: zone out for a few seconds now and then (reading chat, looking at the sky) like a real kid. Only when
			-- standing safely; edge safety and knock recovery still run.
			if now >= nextZoneCheck then
				nextZoneCheck = now + rand(25, 60)
				if chance(pers.zoneOut) and hum.FloorMaterial ~= Enum.Material.Air and BotAI.edgeDist(pl, root.Position) > pers.edgeMargin then
					zonedUntil = now + rand(1.5, 4)
					pending = nil
					stopWalking()
					plan = "idle"; planUntil = zonedUntil
				end
			end

			-- v106 Feather recovery: knocked off the pillar while holding a Feather? A player would pull it out and flap
			-- back, so a bot does too (after a short human reaction, and not every bot reacts in time). Same server code
			-- path (BotUseItem); the flaps are the same 3 mid-air hops a player gets.
			if st == Enum.HumanoidStateType.Freefall and BotAI.edgeDist(pl, root.Position) < -1
				and root.Position.Y < pl.top + 8 and root.Position.Y > pl.top - 45 then
				local fu = model:GetAttribute("FeatherUntil")
				local floating = (featherEnd > now and (fu ~= nil)) or model:GetAttribute("SOPBalloons") ~= nil -- v114: + Balloons
				if not floating and not featherTried then
					featherTried = true
					for _, t in ipairs(BotAI.heldTools(model)) do
						local inf = BotAI.ITEMS[t.Name]
						if inf and inf.id == "Feather" and chance(math.min(0.95, pers.recoverChance + 0.35)) then
							pending = nil
							task.wait(rand(0.12, 0.35)) -- "wait, I'm falling!"
							if not (model.Parent and hum.Health > 0) then break end
							equip(t)
							local ok2, used2 = pcall(function() return BotUseItem and BotUseItem:Invoke(model, "Feather", { phase = "use" }) end)
							if ok2 and used2 then
								featherEnd = os.clock() + (inf.def.duration or 7)
								featherFlaps = inf.def.flaps or 3
								nextFlap = os.clock() + 0.25
							end
							break
						end
					end
					-- v114: Balloons carry you back up (then the floating branch steers over the pillar)
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and (inf.id == "BalloonBunch" or inf.id == "Hourglass" or inf.id == "CloudJar") then -- v115: + rewind / a cloud under us
								pending = nil
								task.wait(rand(0.15, 0.4))
								if model.Parent and hum.Health > 0 then
									equip(t)
									local ok3, used3 = pcall(function() return BotUseItem and BotUseItem:Invoke(model, inf.id, { phase = "use" }) end)
									if ok3 and used3 then featherEnd = os.clock() + 0.5 end -- (blocks the grapple try below this tick)
								end
								break
							end
						end
					end
					-- v121: a Jetpack: blast back toward the pillar top (a second blast if still short)
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and inf.use == "jet" and cooldownOk(t.Name) then
								pending = nil
								task.wait(rand(0.12, 0.35))
								for blast = 1, 2 do
									if not (model.Parent and hum.Health > 0 and t.Parent) then break end
									if blast == 2 and (hum.FloorMaterial ~= Enum.Material.Air or BotAI.edgeDist(pl, root.Position) > 1) then break end
									equip(t)
									local to = Vector3.new(pl.cx, pl.top + 6, pl.cz) - root.Position
									local dir = to.Magnitude > 0.1 and to.Unit or Vector3.new(0, 1, 0)
									if dir.Y < 0.45 then dir = (Vector3.new(dir.X, 0, dir.Z).Unit * 0.89 + Vector3.new(0, 0.45, 0)).Unit end
									local okJ, usedJ = pcall(function() return BotUseItem and BotUseItem:Invoke(model, inf.id, { phase = "use", dir = dir }) end)
									if okJ and usedJ then featherEnd = os.clock() + 0.5 end
									task.wait(rand(0.95, 1.2))
								end
								break
							end
						end
					end
					-- v111: no Feather (or it didn't go)? a Grappling Hook back onto the rim saves you too
					if featherEnd <= os.clock() and chance(math.min(0.95, pers.recoverChance + 0.3)) then
						for _, t in ipairs(BotAI.heldTools(model)) do
							local inf = BotAI.ITEMS[t.Name]
							if inf and inf.use == "grapple" and cooldownOk(t.Name) then
								pending = nil
								task.wait(rand(0.15, 0.4))
								if model.Parent and hum.Health > 0 then
									local rim = BotAI.edgePointToward(pl, root.Position, 2.5, pl.top)
									if rim then grappleAt(t, rim) end
								end
								break
							end
						end
					end
				elseif floating then
					-- steer back over the pillar and flap when sinking below its top
					path = nil
					hum:MoveTo(Vector3.new(pl.cx, root.Position.Y, pl.cz))
					if featherEnd > now and featherFlaps > 0 and now >= nextFlap and root.Position.Y < pl.top + 1.5 then
						featherFlaps -= 1
						nextFlap = now + rand(0.45, 0.8)
						local v = root.AssemblyLinearVelocity
						local def = BotAI.ITEMS["Feather"] and BotAI.ITEMS["Feather"].def
						root.AssemblyLinearVelocity = Vector3.new(v.X, (def and def.flapSpeed) or 50, v.Z)
						model:SetAttribute("FeatherFlaps", featherFlaps)
					end
				end
			elseif hum.FloorMaterial ~= Enum.Material.Air then
				featherTried = false
			end
			-- chat moments (BotChat decides if anything is actually said; most of the time nothing is)
			local hitT = model:GetAttribute("LastHitTime")
			if hitT and hitT ~= lastHitSeen then
				lastHitSeen = hitT say(model, "hit")
				retargetAt = math.min(retargetAt, now + BotAI.reactDelay(pers)) -- v231: turn on whoever hit us
				if zonedUntil > now then zonedUntil = 0; planUntil = now + BotAI.reactDelay(pers) end -- a hit snaps you out of it
			end
			if not saidFall and root.Position.Y < pl.top - 10 then saidFall = true say(model, "fall") end
			if now >= nextIdleChat then nextIdleChat = now + rand(40, 90) say(model, "idle") end
			local edge = BotAI.edgeDist(pl, root.Position)
			local onGround = hum.FloorMaterial ~= Enum.Material.Air

			-- knocked toward the rim? a person needs a moment, and not everyone reacts
			if onGround and edge < 4 and not recovering and hspeed > 6 and chance(pers.recoverChance) then
				recovering = true
				local back = Vector3.new(pl.cx, root.Position.Y, pl.cz)
				task.delay(BotAI.reactDelay(pers), function()
					if hum.Parent and hum.Health > 0 then plan = "recover" planUntil = os.clock() + 2 walkTo(back) end
					recovering = false
				end)
			end

			-- v200: standing in our own ARMED trap/zone? step out of it (unless this is a clumsy moment)
			if now >= nextHazCheck then
				nextHazCheck = now + 0.5
				local hz = BotAI.ownHazards(model)
				if #hz > 0 then
					for _, h in ipairs(hz) do
						if clumsyAbout[h.key] == nil then clumsyAbout[h.key] = chance(pers.clumsy or 0) and (now + rand(3, 6)) or 0 end
					end
					local out = BotAI.escapeOwn(root.Position, hz, skipSet())
					if out then
						plan = "avoid"; planUntil = now + 1.2
						path = { out }; pathIdx = 1; pathDeadline = now + 2
						hum:MoveTo(out)
					end
				end
			end

			-- never walk off on purpose: if a step would leave the ground, stop and turn back
			if onGround and path and hum.MoveDirection.Magnitude > 0.1 then
				local ahead = root.Position + hum.MoveDirection.Unit * 3
				if edge < 3.5 and not groundBelow(ahead) then
					stopWalking()
					hesitateUntil = now + rand(0.4, 1.0)
					plan = "idle"; planUntil = hesitateUntil + 0.2
				end
			end

			-- follow the current curved path; at the rim side, people slow down and hesitate
			if path and now >= hesitateUntil then
				if resumeAfterHesitate then resumeAfterHesitate = false; hum:MoveTo(path[pathIdx]) end
				local wp = path[pathIdx]
				if flat(wp - root.Position).Magnitude < 2.5 or now > pathDeadline then
					pathIdx += 1
					if pathIdx > #path then
						path = nil
					else
						local nxt = path[pathIdx]
						pathDeadline = now + 2.5
						if BotAI.edgeDist(pl, nxt) < pers.edgeMargin + 2 and chance(0.4) then
							hesitateUntil = now + rand(0.3, 1.1) -- "wait, is this the edge?"
							pathDeadline = hesitateUntil + 2.5
							resumeAfterHesitate = true
							hum:MoveTo(root.Position)
						else
							hum:MoveTo(nxt)
						end
					end
				end
			end

			-- little hops while moving, like a kid holding space now and then
			if now >= nextHopCheck then
				nextHopCheck = now + 1
				if onGround and hspeed > 4 and edge > 6 and chance(pers.jumpiness * (plan == "engage" and 2 or 1)) then
					hum.Jump = true
				end
			end

			-- stuck detection: if we've barely moved while trying to walk, pick something new
			if (root.Position - lastPos).Magnitude > 1 then lastPos = root.Position; stuckSince = now end
			if path and now - stuckSince > 1.6 and onGround then
				-- v244: walking into something (another fighter, a rim ornament): step round it like a person instead of
				-- grinding against it; three times in 10 s -> head back to the middle of the pillar and think again
				if now - lastStuckAt > 10 then stuckCount = 0 end
				stuckCount += 1; lastStuckAt = now
				local blocked = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or flat((path[pathIdx] or path[#path] or root.Position) - root.Position)
				path = nil
				local side = stuckCount < 3 and BotAI.unstickPoint(pl, root.Position, blocked, pers.edgeMargin, rng) or nil
				if side then
					walkTo(side)
					if edge > 8 and chance(0.35) then hum.Jump = true end -- a little hop over whatever it was, never near the rim
				else
					stuckCount = 0
					walkTo(BotAI.safePoint(pl, pers.edgeMargin + 2, root.Position.Y, Vector3.new(pl.cx, root.Position.Y, pl.cz), 6))
				end
				plan = "wander"; planUntil = now + rand(1.0, 2.0)
				lastPos = root.Position; stuckSince = now
				model:SetAttribute("BotUnsticks", (model:GetAttribute("BotUnsticks") or 0) + 1)
			end

			-- spread attention: re-pick who we're watching every few seconds
			local list = nil
			if now >= retargetAt or not (target and target.model.Parent and target.hum.Health > 0) then
				list = fighters(model)
				target = BotAI.pickTarget(model, root.Position, list, target and target.model, pers)
				retargetAt = now + rand(5, 12)
				BotAI._targetOf[model] = target and target.model or nil
			end
			do -- v114: a decoy pulls our attention while it stands
				local dk = nearDecoy(model, root.Position)
				if dk and not (target and target.model == dk.model) then target = dk end
			end

			-- next plan when this one runs out
			if now >= planUntil and not path and now >= zonedUntil then choosePlan(pl, list) end

			-- v231: someone on our own pillar: keep walking up to them while engaging (they move, we follow)
			if plan == "engage" and now >= nextFollow and target and target.root.Parent and onGround then
				nextFollow = now + rand(0.8, 1.4)
				if BotAI.pillarAt(target.root.Position) == pl and target.root.Position.Y > pl.top - 3
					and flat(target.root.Position - root.Position).Magnitude > 6 then
					walkTo(BotAI.approachPoint(pl, root.Position, target.root.Position, pers.edgeMargin * 0.6, root.Position.Y))
				end
			end

			-- v231: arrived at the rim with the target in range of something we hold: act a bit sooner (once per plan),
			-- still after this bot's own reaction delay; aim error and wrong-item mistakes are unchanged
			if plan == "engage" and not path and not quickShotUsed and not pending and target and target.root.Parent then
				local d = (target.root.Position - root.Position).Magnitude
				for _, t in ipairs(BotAI.heldTools(model)) do
					local inf = BotAI.ITEMS[t.Name]
					if inf and inf.range and d <= inf.range and d >= (inf.min or 0) and cooldownOk(t.Name) then
						quickShotUsed = true
						local qd = BotAI.quickShotDelay(pers) -- v244: half the time, and reaction + 0.8-1.4 s (was reaction only)
						if qd then nextThought = math.min(nextThought, now + qd) end
						break
					end
				end
			end

			-- v231: standing near the rim while someone across the gap is aiming our way? a person backs off a few steps
			-- (after their reaction time, and not every time)
			if now >= nextThreatCheck and onGround and not path and now >= zonedUntil then
				nextThreatCheck = now + rand(0.5, 0.8)
				if edge < pers.edgeMargin * 0.75 and chance(pers.recoverChance * 0.6) then
					local threatened = false
					for _, e in ipairs(list or fighters(model)) do
						local to = flat(root.Position - e.root.Position)
						if to.Magnitude < 45 and to.Magnitude > 0.1 and e.model:FindFirstChildOfClass("Tool")
							and flat(e.root.CFrame.LookVector):Dot(to.Unit) > 0.85 then
							threatened = true
							break
						end
					end
					if threatened then
						local inward = Vector3.new(pl.cx, root.Position.Y, pl.cz) - root.Position
						inward = flat(inward)
						if inward.Magnitude > 1 then
							local spot = root.Position + inward.Unit * math.min(inward.Magnitude, rand(4, 7))
							task.delay(BotAI.reactDelay(pers), function()
								if hum.Parent and hum.Health > 0 and not path and hum.FloorMaterial ~= Enum.Material.Air then
									plan = "backoff"; planUntil = os.clock() + rand(1, 2)
									walkTo(spot)
								end
							end)
						end
					end
				end
			end
			if plan == "idle" and now < planUntil and not path and chance(pers.lookAround * BotAI.TICK) then
				-- glance around: a tiny step turns the body toward something
				local a = rand(0, math.pi * 2)
				local look = Vector3.new(math.cos(a), 0, math.sin(a))
				if target and chance(0.6) then look = flat(target.root.Position - root.Position) end
				if look.Magnitude > 0.1 then
					local p = root.Position + look.Unit * 0.8
					if groundBelow(p) and BotAI.edgeDist(pl, p) > 3 then hum:MoveTo(p) end
				end
			end

			-- like a player, keep an item out in hand once you have some (pull one out a moment after it arrives)
			if not pending and now >= nextEquipCheck then
				nextEquipCheck = now + rand(1.2, 2.5)
				if not (held and held.Parent == model) then
					local tools = BotAI.heldTools(model)
					if #tools > 0 then
						local pick = tools[rng:NextInteger(1, #tools)]
						local d = target and (target.root.Position - root.Position).Magnitude
						for _, t in ipairs(tools) do
							local inf = BotAI.ITEMS[t.Name]
							if d and inf.range and d <= inf.range and d >= (inf.min or 0) then pick = t break end
						end
						task.delay(BotAI.reactDelay(pers), function()
							if model.Parent and hum.Health > 0 and pick.Parent and not (held and held.Parent == model) then equip(pick) end
						end)
					end
				end
			end

			-- waiting at the rim (watching someone / the loot): shuffle sideways now and then like a person would
			if (plan == "engage" or plan == "loot") and not path and now < planUntil and chance(0.3 * BotAI.TICK) then
				local out = flat(root.Position - Vector3.new(pl.cx, root.Position.Y, pl.cz))
				if out.Magnitude > 0.5 then
					local side = Vector3.new(-out.Z, 0, out.X).Unit * rand(-4, 4) - out.Unit * rand(0, 1.5)
					local p = root.Position + side
					if groundBelow(p) and BotAI.edgeDist(pl, p) > pers.edgeMargin - 1 then walkTo(p) end
				end
			end

			-- v107 Jump Pad hop: standing at our rim with an enemy on the next pillar, a bot drops the pad facing them
			-- (close enough to the rim that ~50 studs of launch clears the 40-stud gap) and steps on it
			if not pending and now >= nextPadCheck and now >= zonedUntil and onGround and target and target.root.Parent then
				nextPadCheck = now + rand(1.0, 2.0)
				local padT = nil
				for _, t in ipairs(BotAI.heldTools(model)) do
					local inf = BotAI.ITEMS[t.Name]
					if inf and inf.use == "pad" then padT = t break end
				end
				local toT = flat(target.root.Position - root.Position)
				local tp = BotAI.pillarAt(target.root.Position)
				if padT and tp and tp ~= pl and toT.Magnitude > 30 and toT.Magnitude < 100
					and BotAI.edgeDist(pl, root.Position + toT.Unit * 8) < 0 and BotAI.edgeDist(pl, root.Position) > 2
					and chance(pers.hopChance or 0.55) then
					stopWalking()
					turnToward(toT)
					equip(padT)
					task.wait(rand(0.3, 0.6))
					if model.Parent and hum.Health > 0 and padT.Parent == model then
						local okP, usedP = pcall(function() return BotUseItem and BotUseItem:Invoke(model, BotAI.ITEMS[padT.Name].id, { phase = "use", dir = toT.Unit }) end)
						if okP and usedP then
							task.wait(rand(0.5, 0.8)) -- it arms, then they step on
							if model.Parent and hum.Health > 0 then
								hum:MoveTo(root.Position + toT.Unit * 5)
								planUntil = os.clock() + 2.5
								plan = "padhop"
							end
						end
					end
					hum.AutoRotate = true
				end
			end

			-- v111: holding a Grappling Hook with the target on another pillar? sometimes zip over to them (lands near the rim)
			if not pending and now >= nextThought and now >= zonedUntil and onGround and target and target.root.Parent and chance(pers.grappleChase or 0.12) then
				local tp = BotAI.pillarAt(target.root.Position)
				if tp and tp ~= pl and (target.root.Position - root.Position).Magnitude < 95 then
					for _, t in ipairs(BotAI.heldTools(model)) do
						local inf = BotAI.ITEMS[t.Name]
						if inf and inf.use == "grapple" and cooldownOk(t.Name) then
							local spot = BotAI.edgePointToward(tp, root.Position, 4, tp.top)
							if spot then
								stopWalking()
								grappleAt(t, spot)
								nextThought = os.clock() + rand(pers.attackGap[1], pers.attackGap[2])
								planUntil = os.clock() + rand(1.2, 2)
							end
							break
						end
					end
				end
			end
			-- item thoughts, with a human reaction delay before acting on them
			if not pending and now >= nextThought and now >= zonedUntil then
				nextThought = now + rand(pers.attackGap[1], pers.attackGap[2])
				local tools = BotAI.heldTools(model)
				local hitT = model:GetAttribute("LastHitTime")
				local ctx = {
					dist = target and (target.root.Position - root.Position).Magnitude or nil,
					hitRecently = hitT ~= nil and now - hitT < 2.5,
					myEdge = edge,
					cooldownOk = cooldownOk,
				}
				local tool = BotAI.chooseItem(tools, ctx, pers)
				if tool then
					pending = { tool = tool, at = now + BotAI.reactDelay(pers), target = target, leapTo = ctx.leapTo }
				end
			end
			if pending and now >= pending.at then
				local p = pending
				pending = nil
				if p.tool.Parent and (p.tool.Parent == model or p.tool.Parent == backpackOf(model, false)) then
					local aimAt = p.leapTo or (p.target and p.target.root.Parent and p.target.root.Position) or nil
					stopWalking()
					useTool(p.tool, aimAt, p.leapTo ~= nil)
					planUntil = os.clock() + rand(0.4, 1.2) -- a beat after using something
					-- v231: after a shot from the rim, a step back in now and then (people don't hug the edge)
					if root.Parent and hum.Health > 0 and hum.FloorMaterial ~= Enum.Material.Air and chance(0.4) then
						local pl2 = myPillar()
						if pl2 and BotAI.edgeDist(pl2, root.Position) < pers.edgeMargin then
							local inward = flat(Vector3.new(pl2.cx, 0, pl2.cz) - Vector3.new(root.Position.X, 0, root.Position.Z))
							if inward.Magnitude > 1 then
								walkTo(root.Position + inward.Unit * math.min(inward.Magnitude, rand(3, 5)))
								planUntil = os.clock() + rand(0.8, 1.5)
							end
						end
					end
				end
			end

			task.wait(BotAI.TICK)
		end
		if tracks.tool and tracks.tool.IsPlaying then pcall(function() tracks.tool:Stop() end) end
	end
end

return BotAI
