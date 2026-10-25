-- Necromancer — raises skeletons.
-- * Passive: every time a player dies in a round, you GAIN a charge (capped).
-- * Active (Q): spend 1 charge to raise a small skeleton that carries one random
--   item and follows you. Skeletons never attack you.
-- Player attribute "SkeletonCharges" drives the UI indicator.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SSS = game:GetService("ServerScriptService")
local CombatUtil, KnockTag = nil, nil
pcall(function() CombatUtil = require(SSS:WaitForChild("CombatUtil", 10)) end)
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 10)) end)
-- v45 (Tab, Oct 10 2026): skeletons FIGHT. Each one chases the nearest enemy (player or bot, not its owner, not shielded)
-- within AGGRO studs and knocks it back (modest) when it gets within HIT_RANGE, at most once per HIT_COOLDOWN s.
local AGGRO, HIT_RANGE, HIT_COOLDOWN, HIT_POWER, HIT_UP = 35, 5, 1.5, 38, 14

local KIT = "Necromancer"
local MAX_CHARGES = 8
local MAX_SKELETONS = 10
local START_CHARGES = 2

local skellies = {}      -- [player] = { models = {model,...} }

-- pick a dummy template + item list
local templates = ServerStorage:FindFirstChild("DummyTemplates")
local templateList = {}
if templates then
	for _, c in ipairs(templates:GetChildren()) do
		if c:IsA("Model") then table.insert(templateList, c) end
	end
end

local itemsFolder = ServerStorage:FindFirstChild("Items")
local itemList = {}
if itemsFolder then
	for _, c in ipairs(itemsFolder:GetChildren()) do
		if c:IsA("Tool") then table.insert(itemList, c) end
	end
end

local function bones(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Color = Color3.fromRGB(238, 238, 230)
			d.Material = Enum.Material.SmoothPlastic
			pcall(function() d.Anchored = false end)
		end
	end
end

local function raiseSkeleton(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	if #templateList == 0 then return nil end

	local template = templateList[math.random(1, #templateList)]
	local sk = template:Clone()
	sk.Name = "Skeleton"
	bones(sk)
	sk:ScaleTo(0.55)
	-- spawn slightly beside the necromancer
	local offset = Vector3.new(math.random(-6,6), 2, math.random(-6,6))
	sk:PivotTo(CFrame.new(hrp.Position + offset))
	sk.Parent = workspace

	-- a humanoid, made passive
	local hum = sk:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 10
		hum.DisplayName = "Skeleton"
	end

	-- give it ONE random item
	if #itemList > 0 and hum then
		local tool = itemList[math.random(1, #itemList)]:Clone()
		tool.Parent = sk
		pcall(function() hum:EquipTool(tool) end)
	end

	-- move it toward the necromancer (follow), keep it simple
	task.spawn(function()
		local life = 0
		while sk.Parent and life < 60 do
			task.wait(0.5)
			life = life + 0.5
			if hum and hum.Health <= 0 then break end
			-- v56: a Necromancer who is eliminated / leaves takes their skeletons with them
			if not player.Parent or player:GetAttribute("InRound") ~= true then break end
			local myChar = player.Character
			local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local sHrp = sk:FindFirstChild("HumanoidRootPart")
			local enemy = nil
			if sHrp and hum and CombatUtil then
				enemy = CombatUtil.nearest(sHrp.Position, myChar, AGGRO, function(e)
					return e.model ~= sk and e.model.Name ~= "Skeleton" and not CombatUtil.isProtected(e.model)
				end)
			end
			if enemy then
				hum:MoveTo(enemy.root.Position)
				local now = os.clock()
				if (enemy.root.Position - sHrp.Position).Magnitude <= HIT_RANGE and now - (sk:GetAttribute("LastHit") or 0) >= HIT_COOLDOWN then
					sk:SetAttribute("LastHit", now)
					if KnockTag then KnockTag:tag(enemy.model, player) end
					local dir = enemy.root.Position - sHrp.Position
					dir = Vector3.new(dir.X, 0, dir.Z)
					if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
					local bv = Instance.new("BodyVelocity")
					bv.Velocity = (dir.Unit * HIT_POWER + Vector3.new(0, HIT_UP, 0)) * ((CombatUtil and CombatUtil.knockbackScale) and CombatUtil.knockbackScale(enemy.model) or 1) -- v67: Tank 35% less
					bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
					bv.P = 3000
					bv.Parent = enemy.root
					Debris:AddItem(bv, 0.3)
				end
			elseif myHrp and sHrp and hum then
				local d = (myHrp.Position - sHrp.Position)
				if d.Magnitude > 14 then
					hum:MoveTo(myHrp.Position + Vector3.new(math.random(-8,8), 0, math.random(-8,8)))
				end
			end
		end
		if sk and sk.Parent then sk:Destroy() end
	end)

	return sk
end

local function necroRaise(player)
	if player:GetAttribute("CurrentKit") ~= KIT then return false end
	local charges = player:GetAttribute("SkeletonCharges") or 0
	if charges <= 0 then return false end
	local data = skellies[player]
	if not data then data = { models = {} } skellies[player] = data end
	-- v45: prune destroyed / dead skeletons so they stop counting against the cap
	for i = #data.models, 1, -1 do
		local m = data.models[i]
		local h = m and m.Parent and m:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then table.remove(data.models, i) end
	end
	if #data.models >= MAX_SKELETONS then return false end
	local sk = raiseSkeleton(player)
	if not sk then return false end
	table.insert(data.models, sk)
	player:SetAttribute("SkeletonCharges", charges - 1)
	return true
end

-- expose to KitAbilityHandler via a BindableFunction
local bf = Instance.new("BindableFunction")
bf.Name = "RaiseSkeleton"
bf.OnInvoke = function(player)
	return necroRaise(player)
end
bf.Parent = script

-- gain a charge whenever any player dies in a round
Players.PlayerAdded:Connect(function(player)
	player:SetAttribute("SkeletonCharges", START_CHARGES)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p:SetAttribute("SkeletonCharges", START_CHARGES)
end

-- grant a charge to every Necromancer in the round (one death = +1 each, max MAX_CHARGES)
local function grantDeathCharge()
	for _, other in ipairs(Players:GetPlayers()) do
		if other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(MAX_CHARGES, c + 1))
		end
	end
end

-- v67 (Nguyen OK'd 3:27 PM Oct 10, "#5"): a bot going out counts exactly like a player death. RoundSystem fires this
-- once per bot when it removes the bot from the round (bots fill empty pillars and should count like players).
local botOut = Instance.new("BindableEvent")
botOut.Name = "BotEliminated"
botOut.Event:Connect(function() grantDeathCharge() end)
botOut.Parent = script

-- v91 (Nguyen OK'd 4:50 PM Oct 11, "fix both of them"): only the death of ANOTHER fighter who was in the running round
-- (on the arena) gives a charge. A friend resetting in the lobby, a reset outside a round, or the Necromancer's own death
-- gives nothing. Bots still count through BotEliminated above. Charge amount, cap and everything else unchanged.
-- RoundSystem may take the dead player out of the round (InRound = false) in the same frame as the death, so a player
-- who left the round within the last moment still counts as "in the round".
local roundOutAt = {} -- [player] = os.clock() when their InRound last went from true to false
local function watchInRound(player)
	local was = player:GetAttribute("InRound") == true
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		local now = player:GetAttribute("InRound") == true
		if was and not now then roundOutAt[player] = os.clock() end
		was = now
	end)
end
local function wasInRound(victim)
	if victim:GetAttribute("InRound") == true then return true end
	local t = roundOutAt[victim]
	return t ~= nil and os.clock() - t <= 1.5
end
local function grantFromDeathOf(victim)
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= victim and other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
			local c = other:GetAttribute("SkeletonCharges") or 0
			other:SetAttribute("SkeletonCharges", math.min(MAX_CHARGES, c + 1))
		end
	end
end

-- hook deaths via Humanoid.Died on each character
local function hookChar(player, char)
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	hum.Died:Connect(function()
		local inNow = player:GetAttribute("InRound") == true
		task.wait(0.1) -- let RoundSystem's own death handling (InRound -> false) land first, whichever order they run in
		if player.Parent and (inNow or wasInRound(player)) then grantFromDeathOf(player) end
	end)
end
Players.PlayerAdded:Connect(function(p) watchInRound(p) p.CharacterAdded:Connect(function(c) hookChar(p, c) end) if p.Character then hookChar(p, p.Character) end end)
for _, p in ipairs(Players:GetPlayers()) do
	watchInRound(p)
	p.CharacterAdded:Connect(function(c) hookChar(p, c) end)
	if p.Character then hookChar(p, p.Character) end
end

-- reset charges + clear skeletons at round start
local RoundStateEvent = game.ServerScriptService:FindFirstChild("RoundStateEvent")
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			for _, player in ipairs(Players:GetPlayers()) do
				player:SetAttribute("SkeletonCharges", START_CHARGES)
			end
		elseif state == "Intermission" then
			for _, data in pairs(skellies) do
				for _, m in ipairs(data.models) do if m and m.Parent then m:Destroy() end end
				data.models = {}
			end
		end
	end)
end
Players.PlayerRemoving:Connect(function(player) skellies[player] = nil roundOutAt[player] = nil end)

print("[Necromancer] Ready")
