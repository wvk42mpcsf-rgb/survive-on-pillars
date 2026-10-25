local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local killStreaks = {}
local event = RS:WaitForChild("RoundUIEvent", 5)

-- Listen for kills via the event system
if event then
	-- We'll track kills through player deaths
	local function onPlayerDied(player)
		-- Find who killed them (last attacker from Humanoid)
		local char = player.Character
		if not char then return end
		local hum = char:FindFirstChildWhichIsA("Humanoid")
		if not hum then return end
	end
end

-- Give streak rewards
local function checkStreak(player)
	local streak = killStreaks[player.UserId] or 0
	local coins = player:FindFirstChild("leaderstats")
	coins = coins and coins:FindFirstChild("Coins")
	
	if streak >= 3 and coins then
		coins.Value = coins.Value + (streak * 10)
		if event then event:FireClient(player, "KillFeed", "KILL STREAK x" .. streak .. "! +" .. (streak*10) .. " coins") end
	end
end

Players.PlayerAdded:Connect(function(player)
	killStreaks[player.UserId] = 0
	
	player.CharacterAdded:Connect(function(char)
		local hum = char:WaitForChild("Humanoid", 2)
		if not hum then return end
		
		hum.Died:Connect(function()
			killStreaks[player.UserId] = 0
		end)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	killStreaks[player.UserId] = nil
end)
