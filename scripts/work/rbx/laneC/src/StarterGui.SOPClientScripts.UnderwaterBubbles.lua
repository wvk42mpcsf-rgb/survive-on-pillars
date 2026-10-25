local player = game.Players.LocalPlayer
if not player then return end

local function spawnBubble()
	local char = player.Character
	if not char then return end
	local head = char:FindFirstChild("Head")
	if not head then return end
	
	local bubble = Instance.new("Part")
	bubble.Anchored = true
	bubble.CanCollide = false
	bubble.Size = Vector3.new(0.3, 0.3, 0.3)
	bubble.Shape = Enum.PartType.Ball
	bubble.Material = Enum.Material.Glass
	bubble.Color = Color3.fromRGB(215, 240, 248) -- SOP Test v211 (v210 220,244,250) (v209 220,245,245): clear air bubbles with a hint of turquoise (v208 225,238,245; v207 195,245,240)
	bubble.Transparency = 0.5
	bubble.CFrame = head.CFrame * CFrame.new(math.random(-1,1), math.random(-1,1), math.random(-1,1))
	bubble.Parent = workspace
	
	-- Float upward and pop
	local startY = bubble.Position.Y
	local targetY = startY + 10
	game.TweenService:Create(bubble, TweenInfo.new(1.5), {Position = Vector3.new(bubble.Position.X, targetY, bubble.Position.Z), Transparency = 1}):Play()
	game.Debris:AddItem(bubble, 2)
end

task.spawn(function()
	while true do
		local char = player.Character
		if char then
			local root = char:FindFirstChild("HumanoidRootPart")
			if root and root.Position.Y < -15 then
				spawnBubble()
			end
		end
		task.wait(0.3)
	end
end)
