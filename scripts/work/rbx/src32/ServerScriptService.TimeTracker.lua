local Players = game:GetService("Players")

local function startTracking(player)
	task.spawn(function()
		while player and player.Parent do
			local cur = player:GetAttribute("GameTime") or 0
			player:SetAttribute("GameTime", cur + 1)
			task.wait(1)
		end
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	startTracking(player)
end
Players.PlayerAdded:Connect(function(player)
	startTracking(player)
end)
