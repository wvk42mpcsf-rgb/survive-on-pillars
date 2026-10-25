local player = game.Players.LocalPlayer
if not player then return end

local RS = game:GetService("ReplicatedStorage")
local SoundManager = require(RS:WaitForChild("SoundManager", 8))
local function sfx(name, vol)
	pcall(function() SoundManager:playSFX(name, vol or 0.5) end)
end

player.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 2)
	if not hum then return end
	
	local lastHealth = hum.Health
	-- Show hit marker + play a hurt sound when THIS player takes damage
	hum.HealthChanged:Connect(function(health)
		if health < lastHealth and health > 0 then
			sfx("Hit", 0.45)
			-- Create hit marker effect
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(1, 0, 1, 0)
			frame.BackgroundColor3 = Color3.fromRGB(240, 110, 130)
			frame.BackgroundTransparency = 0.82
			frame.BorderSizePixel = 0
			frame.Parent = player.PlayerGui
			
			game.TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
			game.Debris:AddItem(frame, 0.3)
		end
		lastHealth = health
	end)
end)
