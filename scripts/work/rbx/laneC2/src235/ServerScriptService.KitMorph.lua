-- KitMorph — swaps the player into an R6 kit-morph rig (and back).
-- Players keep their normal R15 avatar; equipping a kit turns them into that kit's character.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KitMorph = {}
local morphing = {} -- [player] = true while a swap is in progress

-- tell the client to re-point their camera (created once)
local camEvent = ReplicatedStorage:FindFirstChild("KitMorphCamera")
if not camEvent then
	camEvent = Instance.new("RemoteEvent")
	camEvent.Name = "KitMorphCamera"
	camEvent.Parent = ReplicatedStorage
end

local function getRigFolder()
	return ServerStorage:FindFirstChild("KitRigs")
end

local function snapshotTools(player)
	local tools = {}
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, t in ipairs(backpack:GetChildren()) do
			if t:IsA("Tool") then table.insert(tools, t) end
		end
	end
	return tools
end

function KitMorph.equip(player, kitName)
	if morphing[player] then return false end
	if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then return false end
	if player.Character:FindFirstChild("Humanoid") and player.Character.Humanoid.Health <= 0 then return false end
	if player:GetAttribute("ActiveKit") == kitName then return false end

	local folder = getRigFolder()
	local rig = folder and folder:FindFirstChild(kitName)
	if not rig then return false end

	morphing[player] = true

	local oldChar = player.Character
	local hrp = oldChar:FindFirstChild("HumanoidRootPart")
	local savedCFrame = hrp.CFrame
	local savedHealthPct = 1
	local oldHum = oldChar:FindFirstChildOfClass("Humanoid")
	if oldHum then savedHealthPct = oldHum.Health / math.max(oldHum.MaxHealth, 1) end

	-- detach tools so they don't get destroyed with the old character
	local tools = snapshotTools(player)
	local equipped = oldChar:FindFirstChildOfClass("Tool")
	for _, t in ipairs(tools) do
		if t.Parent then t.Parent = player end
	end
	if equipped and equipped.Parent then equipped.Parent = player end

	local newChar = rig:Clone()
	newChar.Name = player.Name
	newChar.Parent = workspace
	newChar:PivotTo(savedCFrame)

	-- Roblox only copies StarterCharacterScripts into a normally-spawned character.
	-- Since we swap the character ourselves, copy them in manually so character-local
	-- scripts (BackpackUI hotbar, Flight, etc.) still load on the morph.
	local scs = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
	if scs then
		for _, c in ipairs(scs:GetChildren()) do
			if c:IsA("BaseScript") then
				c:Clone().Parent = newChar
			end
		end
	end

	player.Character = newChar
	player:SetAttribute("ActiveKit", kitName)

	-- restore health + tools
	local newHum = newChar:FindFirstChildOfClass("Humanoid")
	if newHum then
		newHum.Health = math.clamp(savedHealthPct * newHum.MaxHealth, 1, newHum.MaxHealth)
		-- lift the camera aim to the MESH's visual head (the mesh is taller than canonical R6)
		local camOff = newChar:GetAttribute("CameraLift")
		if typeof(camOff) == "number" then
			newHum.CameraOffset = Vector3.new(0, camOff, 0)
		elseif newChar:FindFirstChild("Skin_Head") and newChar:FindFirstChild("Torso") then
			local delta = newChar["Skin_Head"].Position.Y - newChar["Head"].Position.Y
			newHum.CameraOffset = Vector3.new(0, delta, 0)
		end
		newHum.Died:Connect(function()
			KitMorph.unequip(player)
		end)
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	for _, t in ipairs(tools) do
		if backpack then t.Parent = backpack end
	end
	if equipped and backpack then equipped.Parent = newChar end

	-- re-apply the kit's stats (jump/speed/mass) to the NEW morphed character -
	-- the morph swaps the character AFTER stats were set, so the rig has defaults otherwise
	task.spawn(function()
		local ok, KM = pcall(function()
			return require(game:GetService("ServerScriptService"):WaitForChild("KitManager", 5))
		end)
		if ok and KM and KM.applyKit then
			pcall(function() KM:applyKit(player) end)
		end
	end)

	-- remove the old character
	if oldChar and oldChar.Parent then oldChar:Destroy() end

	camEvent:FireClient(player, newChar)
	morphing[player] = nil
	return true
end

function KitMorph.unequip(player)
	if morphing[player] then return false end
	if not player:GetAttribute("ActiveKit") then return false end
	morphing[player] = true

	local oldChar = player.Character
	local savedCFrame = nil
	local savedHealthPct = 1
	local died = false
	if oldChar then
		local hrp = oldChar:FindFirstChild("HumanoidRootPart")
		local hum = oldChar:FindFirstChildOfClass("Humanoid")
		if hum then
			savedHealthPct = hum.Health / math.max(hum.MaxHealth, 1)
			died = hum.Health <= 0
		end
		-- Only restore the previous position when the player is still alive (e.g. swapping
		-- kits in the lobby). If they just DIED, let LoadCharacter spawn them at the lobby
		-- spawn instead of yanking them back to where they fell on the arena.
		if hrp and not died then savedCFrame = hrp.CFrame end
	end

	player:SetAttribute("ActiveKit", nil)

	-- if the player has already left, there is nothing to respawn - bail out cleanly
	if not player.Parent then
		morphing[player] = nil
		return false
	end

	local tools = snapshotTools(player)
	local equipped = oldChar and oldChar:FindFirstChildOfClass("Tool")
	if died then
		-- v92: on a DEATH the round's items go with the body (as for every normal death). They used to be carried into the
		-- respawned body's hotbar (the round's own item clear could run before this and miss them), so a knocked-out
		-- Kangaroo / Tank / Seraph walked around the lobby with a hotbar full of dead items, and the held one was left
		-- parented under the Player forever.
		for _, t in ipairs(tools) do pcall(function() t:Destroy() end) end
		if equipped then pcall(function() equipped:Destroy() end) end
		tools, equipped = {}, nil
	end
	for _, t in ipairs(tools) do
		if t.Parent then t.Parent = player end
	end
	if equipped then equipped.Parent = player table.insert(tools, equipped) end -- v92: the held tool comes back too (it was left under the Player)

	local okLoad = pcall(function() player:LoadCharacter() end)
	if not okLoad then
		morphing[player] = nil
		return false
	end

	local newChar = player.Character
	if savedCFrame and newChar then newChar:PivotTo(savedCFrame) end
	-- LoadCharacter's new character doesn't run this module's equip, so just restore tools
	task.defer(function()
		local backpack = player:FindFirstChildOfClass("Backpack")
		for _, t in ipairs(tools) do
			if backpack then pcall(function() t.Parent = backpack end) end -- v92: a tool destroyed meanwhile can't error the restore
		end
	end)

	camEvent:FireClient(player, newChar)
	morphing[player] = nil
	return true
end

function KitMorph.isMorphed(player)
	return player:GetAttribute("ActiveKit") ~= nil
end

Players.PlayerRemoving:Connect(function(player)
	morphing[player] = nil
end)

return KitMorph