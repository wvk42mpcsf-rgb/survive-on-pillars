-- BotAI v61 (Tab, Oct 10 2026) — complete rewrite for Nguyen: bots fill empty pillars and should play like real
-- (beginner) players. No bot-only attacks (the old yellow/orange ball shot is gone) and no kit/blessing
-- abilities. Bots get the same random item every 5 s as players (RoundSystem, into their BotBackpack, 20 max) and use
-- them through the SAME server item code players use (ItemHandler.performItem via the BotUseItem BindableFunction),
-- so ranges, knockback, cooldowns and effects are identical. On top of that, a "beginner human" brain: reaction
-- delays, aim error, wrong or wasted items, hesitating at edges, wandering, looking around, idling, little hops.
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

-- Tool name -> item id (the id the player tool LocalScripts fire) and how a person would use it.
-- range = how far away the enemy may be for it to make sense (a bit under the real server range: beginners guess).
-- aim = the item goes where you face (bot turns toward the target, with error, first).
BotAI.ITEMS = {
	["Wind Blower"]   = { id = "WindBlower",   use = "push",   range = 30 },
	["Laser Sword"]   = { id = "LaserSword",   use = "melee",  range = 10,  aim = true },
	["Magnet Pull"]   = { id = "Pull",         use = "push",   range = 40 },
	["Freeze Gun"]    = { id = "FreezeGun",    use = "ranged", range = 140 },
	["Swapper"]       = { id = "Swap",         use = "swap",   range = 78 },
	["Shield"]        = { id = "Shield",       use = "defend" },
	["Speed Boost"]   = { id = "SpeedBoost",   use = "self" },
	["Bomb Launcher"] = { id = "BombLauncher", use = "ranged", range = 95,  min = 6,  aim = true },
	["Black Hole"]    = { id = "BlackHole",    use = "ranged", range = 54,  min = 10, aim = true },
	["Bounce Trap"]   = { id = "BounceTrap",   use = "melee",  range = 10,  aim = true },
	["Grapple Hook"]  = { id = "Grapple",      use = "leap" },
}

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
		reactMin = 0.4, reactMax = 1.2,
		edgeMargin = rr(4.5, 8),          -- how close to the rim they dare to walk
		jumpiness = rr(0.01, 0.06),       -- hops per second while walking
		lookAround = rr(0.2, 0.5),
		attackGap = { 1.8, 3.6 },         -- seconds between "I should use an item" thoughts
		wasteChance = rr(0.12, 0.22),     -- uses a random/wrong item
		forgetChance = rr(0.1, 0.22),     -- has items but doesn't think to use one
		recoverChance = rr(0.45, 0.75),   -- walks back to the middle after being knocked toward the rim
		grappleUses = 0,
	}
	if style == "aggressive" then
		p.attackGap = { 1.4, 3 }; p.edgeMargin -= 1; p.forgetChance -= 0.05
	elseif style == "cautious" then
		p.attackGap = { 2.4, 4.5 }; p.edgeMargin += 1; p.recoverChance += 0.1
	else
		p.attackGap = { 2.8, 5 }; p.lookAround += 0.15
	end
	return p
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

------------------------------------------------------------------------------------------------------------------
-- targets: everyone else in the round (players and bots alike), spread attention, grudge on whoever hit us last
------------------------------------------------------------------------------------------------------------------
local function fighters(model)
	if CombatUtil then return CombatUtil.getTargets(model) end
	return {}
end

local function resolveByName(name)
	if not name then return nil end
	local plr = Players:FindFirstChild(name)
	if plr and plr:IsA("Player") then return plr.Character end
	local bots = Workspace:FindFirstChild("Bots")
	return bots and bots:FindFirstChild(name) or nil
end

function BotAI.pickTarget(model, myPos, list, current)
	local grudge = nil
	local t = model:GetAttribute("LastHitTime")
	if t and os.clock() - t < 12 then grudge = resolveByName(model:GetAttribute("LastHitBy")) end
	local total, weighted = 0, {}
	for _, e in ipairs(list) do
		if not e.model:GetAttribute("Phased") then -- an invisible Phantom can't be seen
			local d = (e.root.Position - myPos).Magnitude
			if d < 140 then
				local w = 1 / (1 + d / 20) ^ 2 -- mostly whoever is closest (the next pillar over), sometimes others
				if e.model == grudge then w *= 1.8 end
				if e.model == current then w *= 1.3 end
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
			elseif info.use == "leap" then good = false -- only used by the rare "jump over" plan
			elseif info.use == "swap" then good = d ~= nil and d <= info.range and ((ctx.myEdge ~= nil and ctx.myEdge < 8) or r:NextNumber() < 0.35)
			elseif d ~= nil then good = d <= info.range and d >= (info.min or 0) end
			if good then table.insert(fits, t) end
		end
	end
	-- beginners: sometimes grab the wrong thing or waste one
	if r:NextNumber() < pers.wasteChance then
		local pool = {}
		for _, t in ipairs(tools) do
			if BotAI.ITEMS[t.Name].use ~= "leap" and (ctx.cooldownOk == nil or ctx.cooldownOk(t.Name)) then table.insert(pool, t) end
		end
		if #pool > 0 then return pool[r:NextInteger(1, #pool)], "waste" end
	end
	if #fits == 0 then return nil end
	-- they don't always pick the best one; pick any fitting item
	return fits[r:NextInteger(1, #fits)], "fit"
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
		local nextIdleChat = os.clock() + rand(40, 90)

		local tracks = setupAnimations(hum)
		local animState = {}
		local held = nil            -- the Tool in hand
		local path, pathIdx, pathDeadline = nil, 0, 0
		local plan, planUntil = "idle", os.clock() + rand(0.3, 1.5) -- first beat: look around like a person loading in
		local target, retargetAt = nil, 0
		local nextThought = os.clock() + rand(1.5, 3.5)
		local pending = nil         -- an action waiting out its reaction delay
		local lastPos, stuckSince = root.Position, os.clock()
		local nextHopCheck = 0
		local hesitateUntil = 0
		local nextEquipCheck = os.clock() + rand(1, 2)
		local resumeAfterHesitate = false
		local recovering = false
		local myCooldowns = {}
		local CD = { WindBlower = 6, FreezeGun = 8, SpeedBoost = 10, Pull = 7, Grapple = 7, Swap = 9, Shield = 12,
			BombLauncher = 8, BounceTrap = 10, LaserSword = 5, BlackHole = 12 }

		local function myPillar() return BotAI.pillarAt(root.Position) end

		local function setSpeed(s)
			if CombatUtil then CombatUtil.setBase(hum, s) else hum.WalkSpeed = s end
		end

		local function walkTo(goal)
			path = BotAI.curvedPath(root.Position, goal)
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
			if tracks.tool and not tracks.tool.IsPlaying then tracks.tool:Play(0.2) end
			-- debug counters (read by the live check): equips per bot and per server
			model:SetAttribute("BotEquips", (model:GetAttribute("BotEquips") or 0) + 1)
			SSS:SetAttribute("BotEquipsTotal", (SSS:GetAttribute("BotEquipsTotal") or 0) + 1)
		end

		local function useTool(tool, aimAt, forceAim)
			local info = BotAI.ITEMS[tool.Name]
			if not info or not BotUseItem then return false end
			equip(tool)
			task.wait(rand(0.25, 0.7)) -- switching to the item, like a thumb finding the slot
			if not (model.Parent and hum.Health > 0) or model:GetAttribute("Frozen") then return false end
			if (info.aim or forceAim) and aimAt then
				local dir = flat(aimAt - root.Position)
				if dir.Magnitude > 0.1 then
					local yaw = math.rad(BotAI.aimError(pers))
					dir = (CFrame.Angles(0, yaw, 0) * dir.Unit)
					turnToward(dir)
				end
			end
			local ok, used = pcall(function() return BotUseItem:Invoke(model, info.id) end)
			task.delay(rand(0.2, 0.5), function() if hum.Parent then hum.AutoRotate = true end end)
			if ok and used then
				myCooldowns[info.id] = os.clock()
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

		local function cooldownOk(name)
			local info = BotAI.ITEMS[name]
			local t = info and myCooldowns[info.id]
			return not t or os.clock() - t >= (CD[info.id] or 5)
		end

		local function choosePlan(pl, list)
			local r = rng:NextNumber()
			local loot = Workspace:FindFirstChild("CenterLoot")
			local y = root.Position.Y
			if loot and loot:IsA("BasePart") and chance(0.15) then
				-- go have a look at the centre loot (they can't jump that far, so they stop at the rim and stare)
				plan = "loot"; planUntil = os.clock() + rand(3, 6)
				walkTo(BotAI.edgePointToward(pl, loot.Position, pers.edgeMargin + 1, y))
			elseif target and r < (pers.style == "aggressive" and 0.85 or pers.style == "cautious" and 0.65 or 0.6) then
				plan = "engage"; planUntil = os.clock() + rand(5, 10)
				walkTo(BotAI.edgePointToward(pl, target.root.Position, pers.edgeMargin, y))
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

			local pl = myPillar()
			if not pl then task.wait(0.5) continue end
			-- chat moments (BotChat decides if anything is actually said; most of the time nothing is)
			local hitT = model:GetAttribute("LastHitTime")
			if hitT and hitT ~= lastHitSeen then lastHitSeen = hitT say(model, "hit") end
			if not saidFall and root.Position.Y < pl.top - 10 then saidFall = true say(model, "fall") end
			if now >= nextIdleChat then nextIdleChat = now + rand(40, 90) say(model, "idle") end
			local edge = BotAI.edgeDist(pl, root.Position)
			local onGround = hum.FloorMaterial ~= Enum.Material.Air

			-- knocked toward the rim? a person needs a moment, and not everyone reacts
			if onGround and edge < 4 and not recovering and hspeed > 6 and chance(pers.recoverChance) then
				recovering = true
				local back = Vector3.new(pl.cx, root.Position.Y, pl.cz)
				task.delay(rand(pers.reactMin, pers.reactMax), function()
					if hum.Parent and hum.Health > 0 then plan = "recover" planUntil = os.clock() + 2 walkTo(back) end
					recovering = false
				end)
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
			if path and now - stuckSince > 3 then path = nil; planUntil = 0 end

			-- spread attention: re-pick who we're watching every few seconds
			local list = nil
			if now >= retargetAt or not (target and target.model.Parent and target.hum.Health > 0) then
				list = fighters(model)
				target = BotAI.pickTarget(model, root.Position, list, target and target.model)
				retargetAt = now + rand(5, 12)
			end

			-- next plan when this one runs out
			if now >= planUntil and not path then choosePlan(pl, list) end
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
						task.delay(rand(pers.reactMin, pers.reactMax), function()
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

			-- item thoughts, with a human reaction delay before acting on them
			if not pending and now >= nextThought then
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
				-- rare "jump over" with the Grapple Hook toward a nearby enemy pillar (often ends badly, like a real noob)
				if not tool and target and pers.grappleUses < 2 then
					for _, t in ipairs(tools) do
						if t.Name == "Grapple Hook" and chance(pers.style == "aggressive" and 0.35 or 0.12) then
							local tp = BotAI.pillarAt(target.root.Position)
							if tp and tp ~= pl and (Vector3.new(tp.cx, 0, tp.cz) - Vector3.new(pl.cx, 0, pl.cz)).Magnitude < 100 then
								tool = t; pers.grappleUses += 1
								ctx.leapTo = Vector3.new(tp.cx, root.Position.Y, tp.cz)
							end
							break
						end
					end
				end
				if tool then
					pending = { tool = tool, at = now + rand(pers.reactMin, pers.reactMax), target = target, leapTo = ctx.leapTo }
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
				end
			end

			task.wait(BotAI.TICK)
		end
		if tracks.tool and tracks.tool.IsPlaying then pcall(function() tracks.tool:Stop() end) end
	end
end

return BotAI
