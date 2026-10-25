local Players = game:GetService("Players")

Players.PlayerAdded:Connect(function(player)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
	end

	if not folder:FindFirstChild("Coins") then
		local coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Value = 100
		coins.Parent = folder
	end

	if not folder:FindFirstChild("Wins") then
		local wins = Instance.new("IntValue")
		wins.Name = "Wins"
		wins.Value = 0
		wins.Parent = folder
	end
end)
