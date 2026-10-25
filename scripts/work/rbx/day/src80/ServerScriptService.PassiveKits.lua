-- PassiveKits — server-side passives for kits with NO Q ability:
--   Phoenix: once per round, if you fall to your death you're flung back up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local KILL_Y = -3
local REVIVE_VELOCITY = 130

local phoenixUsed = {}
local lastSafeY = {}
local revive
local lastGround = {} -- v45: last spot the player stood on (pillar top), where Phoenix flings them back to

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			if hrp.Position.Y > KILL_Y + 5 then
				lastSafeY[player] = hrp.Position.Y
			end
			if hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and hrp.Position.Y > KILL_Y + 5 then
				lastGround[player] = hrp.Position
			end
		end
	end
end)

-- v45: the revive itself, shared by the fall check below AND the water-kill paths (WaterDeath + the RoundSystem rise),
-- which used to catch a Phoenix long before Y -3 so the revive almost never fired. Once per round, as before.
revive = function(player)
	if player:GetAttribute("CurrentKit") ~= "Phoenix" or not player:GetAttribute("InRound") or phoenixUsed[player] then return false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hrp and hum and hum.Health > 0) then return false end
	phoenixUsed[player] = true
	local g = lastGround[player]
	if g and g.Y > hrp.Position.Y + 3 then
		hrp.CFrame = CFrame.new(g.X, g.Y + 10, g.Z)
	else
		local targetY = (lastSafeY[player] or (hrp.Position.Y + 40)) + 10
		if targetY < hrp.Position.Y + 20 then targetY = hrp.Position.Y + 20 end
		hrp.CFrame = CFrame.new(hrp.Position.X, targetY, hrp.Position.Z)
	end
	hrp.AssemblyLinearVelocity = Vector3.new(0, REVIVE_VELOCITY, 0)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 40)
	light.Range = 14
	light.Brightness = 4
	light.Parent = hrp
	task.delay(0.6, function() if light and light.Parent then light:Destroy() end end)
	-- v57: look-only fire burst + trail + sound (ServerScriptService.AbilityFX)
	local fx = game:GetService("ServerScriptService"):FindFirstChild("AbilityFX")
	local castEv = fx and not fx.Disabled and fx:FindFirstChild("Cast")
	if castEv then castEv:Fire(player, "Phoenix", { kind = "phoenix" }) end
	return true
end
local reviveFn = Instance.new("BindableFunction")
reviveFn.Name = "PhoenixRevive"
reviveFn.OnInvoke = function(player) return revive(player) end
reviveFn.Parent = script

RunService.Heartbeat:Connect(function(dt)
	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("CurrentKit") == "Phoenix" and player:GetAttribute("InRound") and not phoenixUsed[player] then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hrp and hum and hum.Health > 0 and hrp.Position.Y < KILL_Y then
				revive(player)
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
	lastGround[player] = nil
end)
