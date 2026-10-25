local player = game.Players.LocalPlayer
if not player then return end

player.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 2)
	if not hum then return end
	
	hum.HealthChanged:Connect(function(health)
		if health <= 25 and health > 0 then
			-- Create warning vignette
			local frame = Instance.new("Frame")
			frame.Size = UDim2.new(1, 0, 1, 0)
			frame.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
			frame.BackgroundTransparency = 0.8
			frame.BorderSizePixel = 0
			frame.Parent = player.PlayerGui
			
			game.TweenService:Create(frame, TweenInfo.new(0.3), {BackgroundTransparency = 1}):Play()
			game.Debris:AddItem(frame, 0.5)
		end
	end)
end)
