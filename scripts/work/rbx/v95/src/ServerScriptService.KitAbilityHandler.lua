-- KitAbilityHandler — server-authoritative kit abilities.
-- Abilities are DATA-DRIVEN: each entry in ReplicatedStorage.KitAbilities has a "kind"
-- (jump/speed/invis/glide/shield/knock/pull/slow/buff) and the handler dispatches on it.
-- Adding a new kit ability = add a data entry (no code change needed for existing kinds).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KitManager = require(SSS:WaitForChild("KitManager", 10))
local KitAbilities = require(RS:WaitForChild("KitAbilities", 10))
local AirWalk = require(SSS:WaitForChild("AirWalk", 10))
local KnockTag = require(SSS:WaitForChild("KnockTag", 10))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) -- v43: abilities hit bots too

local remote = RS:FindFirstChild("UseKitAbility")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "UseKitAbility"
	remote.Parent = RS
end

-- Grappling (Web Shooter) --
local GrappleMain = nil
pcall(function()
	local gs = workspace:WaitForChild("GrapplingSystem", 5)
	GrappleMain = require(gs:WaitForChild("grappleMain", 5))
end)

local activeGrapples = {} -- [player] = grapple instance (legacy; swing is client-side now)

-- dedicated remote: tells the firing client to start its local swing
local grappleRemote = RS:FindFirstChild("GrappleStart")
if not grappleRemote then
	grappleRemote = Instance.new("RemoteEvent")
	grappleRemote.Name = "GrappleStart"
	grappleRemote.Parent = RS
end

local lastUse = {}
local function getRoot(player)
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart"), char
end
local function impulse(part, vel)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = vel
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = part
	Debris:AddItem(bv, 0.4)
end

-- movement -----------------------------------------------------------
local function doJump(player, def)
	local root = getRoot(player)
	if not root then return false end
	impulse(root, Vector3.new(0, def.power or 140, 0))
	return true
end
local function doSpeed(player, def)
	local _, char = getRoot(player)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	-- v44: one speed system (a timed modifier; can't leave anyone stuck fast or slow)
	CombatUtil.setMod(hum, "ability_speed", { add = def.power or 50 }, def.duration or 3)
	return true
end
local function doBuff(player, def)
	local _, char = getRoot(player)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	CombatUtil.setMod(hum, "ability_buff", { add = def.power or 30, jumpAdd = def.jump or 50 }, def.duration or 4) -- v44
	return true
end

-- evasion ------------------------------------------------------------
local function doInvis(player, def)
	local char = player.Character
	if not char then return false end
	-- v56: hide the face / decals / name tags too (a floating face gave the Phantom away), and restore every part to
	-- what it was before (it used to set ALL parts to 0, so parts meant to be invisible came back as solid blocks).
	local saved = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("Decal") or d:IsA("Texture") then
			saved[d] = d.Transparency d.Transparency = 1
		elseif d:IsA("BillboardGui") then
			saved[d] = d.Enabled d.Enabled = false
		end
	end
	char:SetAttribute("Phased", true)
	task.delay(def.duration or 3, function()
		if not char or not char.Parent then return end
		for d, v in pairs(saved) do
			if d.Parent then
				if d:IsA("BillboardGui") then d.Enabled = v else d.Transparency = v end
			end
		end
		char:SetAttribute("Phased", nil)
	end)
	return true
end
local function doGlide(player, def)
	local root = getRoot(player)
	if not root then return false end
	local elapsed = 0
	task.spawn(function()
		while elapsed < (def.duration or 4) and root and root.Parent do
			if root.AssemblyLinearVelocity.Y < -2 then
				root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, -2, root.AssemblyLinearVelocity.Z)
			end
			task.wait(0.1)
			elapsed = elapsed + 0.1
		end
	end)
	return true
end
local function doShield(player, def)
	local char = player.Character
	if not char then return false end
	-- v44: Fortify now really protects (knockback/pull/swap/freeze/slow/Judas skip shielded fighters)
	CombatUtil.addShield(char, def.duration or 4)
	return true
end

-- offensive ----------------------------------------------------------
-- Hermes Blink: teleport a short distance in the look direction, then stop
-- (so you don't carry momentum into a wall).
local function doBlink(player, def)
	local root, char = getRoot(player)
	if not root or not char then return false end
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) else flat = flat.Unit end
	local dest = root.Position + flat * (def.power or 40)
	-- keep them at the same height (don't blink into the air/ground)
	root.CFrame = CFrame.new(dest.X, root.Position.Y, dest.Z) * (root.CFrame - root.Position)
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	return true
end

local function doKnock(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 18, CombatUtil.notProtected)) do
		KnockTag:tag(e.model, player)
		local dir = (e.root.Position - myRoot.Position)
		if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
		impulse(e.root, (dir.Unit * (def.power or 70) + Vector3.new(0, 35, 0)) * CombatUtil.knockbackScale(e.model)) -- v67: Tank 35% less
	end
	return true
end
-- v93 (Nguyen OK'd 5:17 PM Oct 11, "ok fix all that"): Infinity's Void Pull used a fixed 0.4 s pull at 55 studs/s (~22 studs),
-- so anyone closer than that was flung past/behind the user. Clamped like v91 Magnet Pull: the same speed (55, Tank 35% less),
-- same radius 26 and cooldown 15, but each target only flies as long as it takes to reach VOID_GAP studs in front of the user
-- (never longer than the old 0.4 s), then its sideways speed is braked. Anyone already within VOID_GAP stays where they are.
-- Zero-vector / NaN guarded.
local VOID_GAP, VOID_MAX_TIME, VOID_BRAKE = 4, 0.4, 0.15
local function voidPullToward(targetRoot, toPos, speed)
	local dir = toPos - targetRoot.Position
	local dist = dir.Magnitude
	if dist ~= dist or speed ~= speed or speed <= 0 then return end -- NaN position / speed: do nothing
	local travel = dist - VOID_GAP
	if travel <= 0 then return end -- already right next to the user (also covers a shared spot = zero vector): leave them
	local t = math.min(VOID_MAX_TIME, travel / speed)
	local bv = Instance.new("BodyVelocity")
	bv.Velocity = dir.Unit * speed
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	task.delay(t, function()
		if bv.Parent then
			bv.Velocity = Vector3.new(0, 0, 0)
			bv.MaxForce = Vector3.new(1e5, 0, 1e5) -- stop the sideways flight in front of the user, let them drop normally
		end
	end)
	Debris:AddItem(bv, t + VOID_BRAKE)
end
local function doPull(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 26, CombatUtil.notProtected)) do
		KnockTag:tag(e.model, player)
		voidPullToward(e.root, myRoot.Position, (def.power or 55) * CombatUtil.knockbackScale(e.model)) -- v67: Tank 35% less
	end
	return true
end
local function doSlow(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, e in ipairs(CombatUtil.inRadius(myRoot.Position, player.Character, def.radius or 20, CombatUtil.notProtected)) do
		CombatUtil.setMod(e.hum, "slow", { mult = 0.4 }, def.duration or 3) -- v44: same 40% slow, min 6, can't stick
	end
	return true
end

-- Sloth: collapse in place, immune to EVERYTHING (knockback included) for the
-- duration, but can't move at all. Anchoring the root is what makes the immunity
-- real - a BodyVelocity knockback can't move an anchored part.
local slothActive = {}
local function doSloth(player, def)
	local root, char = getRoot(player)
	if not root or not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local dur = def.duration or 10

	player:SetAttribute("SlothImmune", true)
	player:SetAttribute("SlothUntil", os.clock() + dur)
	-- v44: through the speed system (anchored, can't move or jump), and SlothImmune is now read by every hit (CombatUtil.isProtected)
	CombatUtil.clearMod(hum, "freeze")
	CombatUtil.setMod(hum, "sloth", { freeze = true, noJump = true, anchor = root, platformStand = true }, nil)
	slothActive[player] = true

	local function release()
		if not slothActive[player] then return end
		slothActive[player] = nil
		if player and player.Parent then
			player:SetAttribute("SlothImmune", false)
			player:SetAttribute("SlothUntil", 0)
		end
		CombatUtil.clearMod(hum, "sloth")
	end
	task.delay(dur, release)
	return true
end

-- Judas: teleport directly behind the aimed player (within radius).
-- v60 (Nguyen, Oct 10: "Judas should always teleport behind the opponent"): Judas ALWAYS lands BEHIND the target and on
-- solid ground. Before, he went 3.5 studs straight behind, which near a pillar edge is empty air, so he fell off.
-- Now: straight behind first, stepping closer (3.5 -> 1.5 studs), then a little to the left/right of behind (30, 60 deg).
-- Only if there is no ground anywhere behind: the closest-to-behind spot BESIDE the target (never on top of them).
-- No ground anywhere near the target (they are mid-air over the void) = the ability fails and the cooldown is refunded.
local JUDAS_DISTS = { 3.5, 3, 2.5, 2, 1.5 }
local JUDAS_BEHIND = { 0, 30, -30, 60, -60 }
local JUDAS_SIDE = { 90, -90, 120, -120, 150, -150, 180 }
local function judasParams(player, tmodel)
	local ex = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(ex, p.Character) end end
	for _, n in ipairs({ "Bots", "CenterLoot", "Skeletons" }) do local f = workspace:FindFirstChild(n) if f then table.insert(ex, f) end end
	if tmodel then table.insert(ex, tmodel) end
	if player.Character then table.insert(ex, player.Character) end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ex
	rp.IgnoreWater = true
	return rp
end
local function rotY(v, deg)
	local a = math.rad(deg)
	local c, s = math.cos(a), math.sin(a)
	return Vector3.new(v.X * c + v.Z * s, 0, -v.X * s + v.Z * c)
end
-- returns the CFrame for Judas's root, or nil when there is no standable spot around the target
local function judasSpot(player, root, troot)
	local params = judasParams(player, troot.Parent)
	local tpos = troot.Position
	local under = workspace:Raycast(tpos, Vector3.new(0, -40, 0), params)
	local refY = under and under.Position.Y or (tpos.Y - 3) -- the floor the target stands on
	local myHum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	local lift = 3 -- R6: root centre is 3 studs above the feet
	if myHum and myHum.RigType == Enum.HumanoidRigType.R15 then lift = myHum.HipHeight + root.Size.Y / 2 end
	local lv = troot.CFrame.LookVector
	local back = Vector3.new(-lv.X, 0, -lv.Z)
	if back.Magnitude < 0.05 then back = Vector3.new(0, 0, 1) else back = back.Unit end
	local function try(deg, d)
		local dir = rotY(back, deg)
		if workspace:Raycast(tpos, dir * d, params) then return nil end -- a wall between them
		local spot = tpos + dir * d
		local hit = workspace:Raycast(Vector3.new(spot.X, tpos.Y + 2, spot.Z), Vector3.new(0, -14, 0), params)
		if not hit or hit.Normal.Y < 0.6 or math.abs(hit.Position.Y - refY) > 3 then return nil end
		-- and a bit further out too, so his feet aren't hanging over the edge
		local o2 = spot + dir * 0.5
		local hit2 = workspace:Raycast(Vector3.new(o2.X, tpos.Y + 2, o2.Z), Vector3.new(0, -14, 0), params)
		if not hit2 or math.abs(hit2.Position.Y - hit.Position.Y) > 1 then return nil end
		local p = Vector3.new(spot.X, hit.Position.Y + lift + 0.05, spot.Z)
		local dx, dz = tpos.X - p.X, tpos.Z - p.Z
		return CFrame.new(p) * CFrame.Angles(0, math.atan2(-dx, -dz), 0) -- facing the target's back
	end
	for _, deg in ipairs(JUDAS_BEHIND) do
		for _, d in ipairs(JUDAS_DISTS) do local cf = try(deg, d) if cf then return cf, deg end end
	end
	for _, deg in ipairs(JUDAS_SIDE) do
		for _, d in ipairs({ 2.5, 2, 1.5 }) do local cf = try(deg, d) if cf then return cf, deg end end
	end
	return nil
end

local function doJudas(player, def, targetUserId)
	local root = getRoot(player)
	if not root then return false end
	local radius = def.radius or 60
	-- v43: targets players AND bots; an aimed player who is out of range falls back to the nearest one in range.
	local troot
	if type(targetUserId) == "number" then
		local tp = Players:GetPlayerByUserId(targetUserId)
		local tr = tp and tp ~= player and tp:GetAttribute("InRound") and tp.Character and tp.Character:FindFirstChild("HumanoidRootPart")
		if tr and (tr.Position - root.Position).Magnitude <= radius and not CombatUtil.isProtected(tp.Character) then troot = tr end
	end
	if not troot then
		local best = CombatUtil.nearest(root.Position, player.Character, radius + 0.001, CombatUtil.notProtected)
		troot = best and best.root
	end
	if not troot then return false end
	local cf = judasSpot(player, root, troot)
	if not cf then return false, "No safe spot behind them!" end
	root.CFrame = cf
	root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	return true
end

-- Necromancer: raise a skeleton via the Necromancer system's BindableFunction.
local function doRaise(player, def)
	local necro = SSS:FindFirstChild("Necromancer")
	local bf = necro and necro:FindFirstChild("RaiseSkeleton")
	if not bf then return false end
	local ok, result = pcall(function() return bf:Invoke(player) end)
	return ok and result == true
end

local function doGrapple(player, def, _targetUserId, targetPos)
	-- The swing runs on the CLIENT (which owns the character) so it's smooth; the server
	-- only validates the click here and tells that client to start the swing.
	if typeof(targetPos) ~= "Vector3" then return false end
	local root = getRoot(player)
	if not root then return false end
	local range = def.range or 160
	local dist = (targetPos - root.Position).Magnitude
	if dist > range or dist < 4 then return false end
	grappleRemote:FireClient(player, targetPos)
	return true
end

local FAIL_MSG = { judas = "No target in range!", raise = "Can't raise right now!", grapple = "Too far!" }

local DISPATCH = {
	jump = doJump, speed = doSpeed, buff = doBuff,
	invis = doInvis, glide = doGlide, shield = doShield,
	knock = doKnock, pull = doPull, slow = doSlow,
	blink = doBlink, sloth = doSloth, judas = doJudas, raise = doRaise,
	grapple = doGrapple,
}

remote.OnServerEvent:Connect(function(player, targetUserId, targetPos)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "UseKitAbility", 8, 1) then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end -- v58: nothing before GO!

	local kitName = KitManager:getKitName(player)
	local def = KitAbilities[kitName]
	if not def then return end

	-- grapple target must be a real surface the player can actually see within range
	if def.kind == "grapple" then
		if typeof(targetPos) ~= "Vector3" then return end
		if targetPos.X ~= targetPos.X or targetPos.Y ~= targetPos.Y or targetPos.Z ~= targetPos.Z then return end -- v92: NaN passed the range check
		local root = getRoot(player)
		if not root then return end
		if (targetPos - root.Position).Magnitude > (def.range or 160) + 5 then return end
	end

	-- Toggle abilities (e.g. Keyboard Warrior air-walk): press to turn on/off.
	if def.toggle then
		if def.kind == "airwalk" then
			if AirWalk:isActive(player) then
				AirWalk:stop(player)
			else
				AirWalk:start(player)
			end
		end
		remote:FireClient(player, kitName, 0)
		return
	end

	local fn = DISPATCH[def.kind]
	if not fn then return end

	local uid = player.UserId
	lastUse[uid] = lastUse[uid] or {}
	local now = os.clock()
	if lastUse[uid][kitName] and now - lastUse[uid][kitName] < (def.cooldown or 10) then return end
	local prevUse = lastUse[uid][kitName]
	lastUse[uid][kitName] = now

	-- v44: an ability that FAILS (no target, out of range, no charges, error) refunds its cooldown and says why.
	local preRoot = getRoot(player)
	local prePos = preRoot and preRoot.Position
	local ok, res, why = pcall(fn, player, def, targetUserId, targetPos)
	if ok and res ~= false then
		-- v57: look-only cast effect + sound for everyone (ServerScriptService.AbilityFX; skipped if it's missing/disabled)
		local fx = SSS:FindFirstChild("AbilityFX")
		local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
		if castEv then castEv:Fire(player, kitName, def, prePos) end
		remote:FireClient(player, kitName, def.cooldown or 10)
	else
		if not ok then warn("[KitAbilityHandler] " .. kitName .. " errored: " .. tostring(res)) end
		lastUse[uid][kitName] = prevUse
		remote:FireClient(player, kitName, 0, (ok and type(why) == "string" and why) or FAIL_MSG[def.kind] or "No target!") -- v60: an ability may say why
	end
end)

-- safety: release Sloth on death / leave so nobody stays anchored
Players.PlayerRemoving:Connect(function(player)
	lastUse[player.UserId] = nil
	slothActive[player] = nil
	if activeGrapples[player] then
		pcall(function() activeGrapples[player]:Detach() end)
		activeGrapples[player] = nil
	end
end)
print("[KitAbilityHandler] Ready")
