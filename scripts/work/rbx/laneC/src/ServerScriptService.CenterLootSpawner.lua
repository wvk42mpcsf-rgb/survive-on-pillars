-- ===== CENTER LOOT SPAWNER =====
-- Every 25 seconds during a round, spawns a legendary item on the center pillar
-- Players must reach the center to claim it (touch to equip)

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
local ItemCap = nil -- v60: a full backpack (20 items) can't take the centre loot; the orb stays for someone else
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)

local CENTER_LOOT_INTERVAL = 25
local centerPlat = nil

-- Find the center pillar platform
local function findCenterPlatform()
	local arena = Workspace:FindFirstChild("Arena")
	if arena then
		local center = arena:FindFirstChild("Center")
		if center then
			local plat = center:FindFirstChild("Platform")
			if plat then return plat end
		end
		-- fallback: this arena's center structure is actually "MiddlePillar"
		local mid = arena:FindFirstChild("MiddlePillar")
		if mid then
			if mid:IsA("BasePart") then return mid end
			local p = mid:FindFirstChildWhichIsA("BasePart")
			if p then return p end
		end
	end
	return nil
end

-- Create a special glowing loot orb
local function createLootOrb()
	local orb = Instance.new("Part")
	orb.Name = "CenterLoot"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(4, 4, 4)
	orb.Material = Enum.Material.Neon
	orb.BrickColor = BrickColor.new("Bright gold")
	orb.Anchored = true
	orb.CanCollide = false
	
	-- Glow effect
	local light = Instance.new("PointLight")
	light.Brightness = 3
	light.Range = 15
	light.Color = Color3.fromRGB(255, 200, 0)
	light.Parent = orb
	
	-- Particle effect
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxassetid://243098098"
	particles.Rate = 20
	particles.Lifetime = NumberRange.new(0.5, 1)
	particles.Speed = NumberRange.new(1, 3)
	particles.Size = NumberSequence.new(0.3, 0.8)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 200, 0))
	particles.Parent = orb
	
	-- v76 (Tab night shift): a soft gold light beam rises from the loot so players can spot it from any pillar
	local a0 = Instance.new("Attachment")
	a0.Name = "BeamBottom"
	a0.Parent = orb
	local a1 = Instance.new("Attachment")
	a1.Name = "BeamTop"
	a1.Position = Vector3.new(0, 70, 0)
	a1.Parent = orb
	local beam = Instance.new("Beam")
	beam.Name = "LootBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Width0 = 2.2
	beam.Width1 = 0.8
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 80), Color3.fromRGB(255, 245, 190))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.6, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = orb

	return orb
end

-- Create a legendary item (clone from ServerStorage)
local function getLegendaryItem()
	local itemsFolder = ServerStorage:FindFirstChild("Items")
	if not itemsFolder then return nil end
	
	-- Pick a random item to make "legendary"
	local items = {}
	for _, item in ipairs(itemsFolder:GetChildren()) do
		if item:IsA("Tool") then
			table.insert(items, item)
		end
	end
	if #items == 0 then return nil end
	
	local template = items[math.random(1, #items)]
	local clone = template:Clone()
	
	-- Make it legendary (change handle color to gold)
	local handle = clone:FindFirstChild("Handle")
	if handle then
		handle.BrickColor = BrickColor.new("Bright gold")
		local light = handle:FindFirstChildWhichIsA("PointLight")
		if light then
			light.Color = Color3.fromRGB(255, 200, 0)
			light.Brightness = 3
		end
	end
	
	return clone
end

-- Spawn loot on center pillar
local function spawnLoot()
	if not centerPlat then
		centerPlat = findCenterPlatform()
	end
	if not centerPlat then return end
	
	-- Remove any existing loot orb
	local oldOrb = Workspace:FindFirstChild("CenterLoot")
	if oldOrb then oldOrb:Destroy() end
	
	-- Create orb and position it above the center platform
	local orb = createLootOrb()
	orb.Position = centerPlat.Position + Vector3.new(0, centerPlat.Size.Y/2 + 4, 0)
	orb.Parent = Workspace
	
	-- Create item inside the orb
	local item = getLegendaryItem()
	local handle
	if item then
		item.Parent = orb
		-- v59: hold the item inside the orb (its Handle was unanchored, so it fell out onto the pillar)
		handle = item:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then handle.Anchored = true handle.CFrame = orb.CFrame end
	end
	
	-- When touched by a player, give them the item
	orb.Touched:Connect(function(hit)
		local character = hit.Parent
		if character and character:IsA("Model") then
			local humanoid = character:FindFirstChildWhichIsA("Humanoid")
			if humanoid and humanoid.Health > 0 then
				local player = game.Players:GetPlayerFromCharacter(character)
				if player and ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end
				-- v61: a bot can claim the centre loot the same way (into its BotBackpack), unless it holds 20
				if not player and character:GetAttribute("IsBot") and character.Parent == Workspace:FindFirstChild("Bots") then
					if ItemCap and ItemCap.isModelFull(character) then return end
					if item and item.Parent == orb then
						if handle and handle:IsA("BasePart") then handle.Anchored = false end
						local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
						local bp = ok and BB and BB.get(character, true)
						if bp then item.Parent = bp else item:Destroy() end
					end
					orb:Destroy()
					return
				end
				if player then
					-- Give the legendary item to the player
					if item and item.Parent == orb then
						if handle and handle:IsA("BasePart") then handle.Anchored = false end
						item.Parent = player.Backpack
						print("[CenterLoot] " .. player.Name .. " claimed the center loot: " .. item.Name)
					end
					orb:Destroy()
				end
			end
		end
	end)
	
	-- Destroy after 15 seconds if not collected
	task.delay(15, function()
		if orb and orb.Parent then
			orb:Destroy()
		end
	end)
end

-- Listen for round start/stop
local lootRoundActive = false
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			if lootRoundActive then return end
			lootRoundActive = true
			task.spawn(function()
				-- First loot appears after 10 seconds
				task.wait(10)
				while lootRoundActive do
					local cp = findCenterPlatform()
					if not cp then break end
					local okL, errL = pcall(spawnLoot) -- v68: one bad spawn can't end centre loot for the rest of the round
					if not okL then warn("[CenterLootSpawner] v68: spawn failed: " .. tostring(errL)) end
					-- wait the interval, but bail early if the round ends
					local waited = 0
					while waited < CENTER_LOOT_INTERVAL and lootRoundActive do
						task.wait(1)
						waited = waited + 1
					end
				end
				-- clean up any leftover orb when the round ends
				local oldOrb = Workspace:FindFirstChild("CenterLoot")
				if oldOrb then oldOrb:Destroy() end
			end)
		elseif state == "Intermission" then
			lootRoundActive = false
		end
	end)
end
