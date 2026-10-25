local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local Debris = game:GetService("Debris")

local RoundWon = SSS:FindFirstChild("RoundWon")
if not RoundWon then return end

local function spawnCrown(player)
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

	Debris:AddItem(crown, 8)
end

RoundWon.Event:Connect(function(player)
	if player and player:IsA("Player") then
		spawnCrown(player)
	end
end)
