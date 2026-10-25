-- Necromancer — raises skeletons.
-- * Passive: every time a player dies in a round, you GAIN a charge (capped).
-- * Active (Q): spend 1 charge to raise a small skeleton that carries one random
--   item and follows you. Skeletons never attack you.
-- Player attribute "SkeletonCharges" drives the UI indicator.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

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
			local myChar = player.Character
			local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local sHrp = sk:FindFirstChild("HumanoidRootPart")
			if myHrp and sHrp and hum then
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

-- hook deaths via Humanoid.Died on each character
local function hookChar(player, char)
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	hum.Died:Connect(function()
		-- grant a charge to every Necromancer in the round
		for _, other in ipairs(Players:GetPlayers()) do
			if other:GetAttribute("CurrentKit") == KIT and other:GetAttribute("InRound") then
				local c = other:GetAttribute("SkeletonCharges") or 0
				other:SetAttribute("SkeletonCharges", math.min(MAX_CHARGES, c + 1))
			end
		end
	end)
end
Players.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(function(c) hookChar(p, c) end) if p.Character then hookChar(p, p.Character) end end)
for _, p in ipairs(Players:GetPlayers()) do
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
Players.PlayerRemoving:Connect(function(player) skellies[player] = nil end)

print("[Necromancer] Ready")
