local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local RoundWon = SSS:FindFirstChild("RoundWon")
if not RoundWon then return end

local function spawnCrown(player, life)
	local char = player and player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end

	local existing = head:FindFirstChild("Crown")
	if existing then existing:Destroy() end

	local crown = Instance.new("Part")
	crown.Name = "Crown"
	crown.Anchored = false
	crown.CanCollide = false
	crown.Size = Vector3.new(1, 0.5, 1)
	crown.Shape = Enum.PartType.Ball
	crown.Material = Enum.Material.Neon
	crown.Color = Color3.fromRGB(255, 215, 0)

	local weld = Instance.new("Weld")
	weld.Part0 = head
	weld.Part1 = crown
	weld.C0 = CFrame.new(0, 1.5, 0)
	weld.Parent = crown
	crown.Parent = head

	Debris:AddItem(crown, life or 8)
end

-- v45: the round ends right after RoundWon, and Kangaroo/Tank winners get a NEW body (un-morph), which destroyed the crown.
-- Re-apply it on any new body during the crown's 8 s.
local CROWN_TIME = 8
RoundWon.Event:Connect(function(player)
	if player and player:IsA("Player") then
		local t0 = os.clock()
		spawnCrown(player, CROWN_TIME)
		local conn
		conn = player.CharacterAdded:Connect(function(char)
			local left = CROWN_TIME - (os.clock() - t0)
			if left <= 0.5 then return end
			char:WaitForChild("Head", 5)
			left = CROWN_TIME - (os.clock() - t0)
			if left > 0.5 and player.Character == char then spawnCrown(player, left) end
		end)
		task.delay(CROWN_TIME, function() if conn then conn:Disconnect() end end)
	end
end)
