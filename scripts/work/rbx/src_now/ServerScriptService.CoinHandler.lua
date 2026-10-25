-- ===== COIN SYSTEM =====
-- Gives coins to players for eliminations and round wins

local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

-- Create leaderstats for each player
Players.PlayerAdded:Connect(function(player)
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		leaderstats = Instance.new("Folder")
		leaderstats.Name = "leaderstats"
		leaderstats.Parent = player
	end
	if not leaderstats:FindFirstChild("Coins") then
		local coins = Instance.new("IntValue")
		coins.Name = "Coins"
		coins.Value = 0
		coins.Parent = leaderstats
	end
end)

-- Listen for eliminations and reward knocker
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer)
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			local reward = 50
			if knockerPlayer:GetAttribute("Pass_DoubleCoins") then reward *= 2 end
			if knockerPlayer:GetAttribute("Pass_VIPPass") then reward = math.floor(reward * 1.5) end
			ServerUtil:addCoins(knockerPlayer, reward)
		end
	end)
end
