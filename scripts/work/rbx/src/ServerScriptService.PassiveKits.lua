-- PassiveKits — server-side passives for kits with NO Q ability:
--   Phoenix: once per round, if you fall to your death you're flung back up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local KILL_Y = -3
local REVIVE_VELOCITY = 130

local phoenixUsed = {}
local lastSafeY = {}

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			if hrp.Position.Y > KILL_Y + 5 then
				lastSafeY[player] = hrp.Position.Y
			end
		end
	end
end)

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("CurrentKit") == "Phoenix" and player:GetAttribute("InRound") and not phoenixUsed[player] then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and hrp.Position.Y < KILL_Y then
				phoenixUsed[player] = true
				local targetY = (lastSafeY[player] or (hrp.Position.Y + 40)) + 10
				hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
				hrp.AssemblyLinearVelocity = Vector3.new(0, REVIVE_VELOCITY, 0)
				local light = Instance.new("PointLight")
				light.Color = Color3.fromRGB(255, 140, 40)
				light.Range = 14
				light.Brightness = 4
				light.Parent = hrp
				task.delay(0.6, function() if light and light.Parent then light:Destroy() end end)
			end
		end
	end
end)

local RoundStateEvent = game.ServerScriptService:FindFirstChild("RoundStateEvent")
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			phoenixUsed = {}
		end
	end)
end
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function() phoenixUsed[player] = nil end)
end)
for _, p in ipairs(Players:GetPlayers()) do
	p.CharacterAdded:Connect(function() phoenixUsed[p] = nil end)
end
Players.PlayerRemoving:Connect(function(player)
	phoenixUsed[player] = nil
	lastSafeY[player] = nil
end)
