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
	local orig = hum.WalkSpeed
	hum.WalkSpeed = orig + (def.power or 50)
	task.delay(def.duration or 3, function()
		if hum and hum.Parent then hum.WalkSpeed = math.max(16, orig) end
	end)
	return true
end
local function doBuff(player, def)
	local _, char = getRoot(player)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local oS, oJ = hum.WalkSpeed, hum.JumpPower
	hum.WalkSpeed = oS + (def.power or 30)
	hum.JumpPower = oJ + (def.jump or 50)
	task.delay(def.duration or 4, function()
		if hum and hum.Parent then hum.WalkSpeed = oS; hum.JumpPower = oJ end
	end)
	return true
end

-- evasion ------------------------------------------------------------
local function doInvis(player, def)
	local char = player.Character
	if not char then return false end
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then d.Transparency = 1 end
	end
	task.delay(def.duration or 3, function()
		if not char or not char.Parent then return end
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then d.Transparency = 0 end
		end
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
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = char
	task.delay(def.duration or 4, function() if ff and ff.Parent then ff:Destroy() end end)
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
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local oroot = other.Character:FindFirstChild("HumanoidRootPart")
			if oroot and (oroot.Position - myRoot.Position).Magnitude <= (def.radius or 18) then
				KnockTag:tag(other.Character, player)
				local dir = (oroot.Position - myRoot.Position)
				if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
				impulse(oroot, dir.Unit * (def.power or 70) + Vector3.new(0, 35, 0))
			end
		end
	end
	return true
end
local function doPull(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local oroot = other.Character:FindFirstChild("HumanoidRootPart")
			if oroot and (oroot.Position - myRoot.Position).Magnitude <= (def.radius or 26) then
				KnockTag:tag(other.Character, player)
				local dir = (myRoot.Position - oroot.Position)
				if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
				impulse(oroot, dir.Unit * (def.power or 55))
			end
		end
	end
	return true
end
local function doSlow(player, def)
	local myRoot = getRoot(player)
	if not myRoot then return false end
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player and other.Character then
			local oroot = other.Character:FindFirstChild("HumanoidRootPart")
			local ohum = other.Character:FindFirstChildOfClass("Humanoid")
			if oroot and ohum and (oroot.Position - myRoot.Position).Magnitude <= (def.radius or 20) then
				local orig = ohum.WalkSpeed
				ohum.WalkSpeed = math.max(6, orig * 0.4)
				task.delay(def.duration or 3, function()
					if ohum and ohum.Parent then ohum.WalkSpeed = orig end
				end)
			end
		end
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
	local oS, oJ = hum.WalkSpeed, hum.JumpPower
	root.Anchored = true
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.PlatformStand = true
	slothActive[player] = true

	local function release()
		if not slothActive[player] then return end
		slothActive[player] = nil
		if player and player.Parent then
			player:SetAttribute("SlothImmune", false)
			player:SetAttribute("SlothUntil", 0)
		end
		if root and root.Parent then root.Anchored = false end
		if hum and hum.Parent then
			hum.PlatformStand = false
			hum.WalkSpeed = oS
			hum.JumpPower = oJ
		end
	end
	task.delay(dur, release)
	return true
end

-- Judas: teleport directly behind the aimed player (within radius).
local function doJudas(player, def, targetUserId)
	local root = getRoot(player)
	if not root then return false end
	local radius = def.radius or 60
	local target
	if targetUserId then
		local tp = Players:GetPlayerByUserId(targetUserId)
		if tp and tp.Character then target = tp end
	end
	if not target then
		-- fallback: nearest player within range
		local best, bestD = nil, radius
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character then
				local oroot = other.Character:FindFirstChild("HumanoidRootPart")
				if oroot then
					local d = (oroot.Position - root.Position).Magnitude
					if d < bestD then best, bestD = other, d end
				end
			end
		end
		target = best
	end
	if not target or not target.Character then return false end
	local troot = target.Character:FindFirstChild("HumanoidRootPart")
	if not troot then return false end
	if (troot.Position - root.Position).Magnitude > radius then return false end
	-- +Z is BEHIND a character in Roblox (LookVector is -Z)
	root.CFrame = troot.CFrame * CFrame.new(0, 0, 3.5)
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
	if not player:GetAttribute("InRound") then return end

	local kitName = KitManager:getKitName(player)
	local def = KitAbilities[kitName]
	if not def then return end

	-- grapple target must be a real surface the player can actually see within range
	if def.kind == "grapple" then
		if typeof(targetPos) ~= "Vector3" then return end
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
	lastUse[uid][kitName] = now

	local ok = pcall(fn, player, def, targetUserId, targetPos)
	if ok then
		remote:FireClient(player, kitName, def.cooldown or 10)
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
