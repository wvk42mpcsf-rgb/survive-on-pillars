-- ===== SPECTATOR SERVER HANDLER (FIXED) =====
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local spectateEvent = RS:FindFirstChild("SpectateEvent")
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)

if not spectateEvent then return end

local spectators = {}
local alivePlayers = {}
local roundRunning = false

-- Track alive players
local function updateAliveList()
	alivePlayers = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		if char then
			local hum = char:FindFirstChildWhichIsA("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(alivePlayers, plr.Name)
			else
				-- Dead, add to spectators if not already
				if not (function() for _,v in ipairs(spectators) do if v==plr then return true end end return false end)() then
					table.insert(spectators, plr)
					spectateEvent:FireClient(plr, "StartSpectate", #alivePlayers > 0 and alivePlayers[1] or nil)
				end
			end
		else
			if not (function() for _,v in ipairs(spectators) do if v==plr then return true end end return false end)() then
				table.insert(spectators, plr)
				spectateEvent:FireClient(plr, "StartSpectate", nil)
			end
		end
	end
	
	-- Send update to all spectators
	for _, spec in ipairs(spectators) do
		spectateEvent:FireClient(spec, "UpdateTargets", alivePlayers)
	end
end

-- Listen for round state changes
if RoundStateEvent then
	RoundStateEvent.Event:Connect(function(state)
		if state == "RoundStart" then
			spectators = {}
			alivePlayers = {}
			roundRunning = true
			-- Start a loop to update spectators during round
			task.spawn(function()
				while roundRunning do
					task.wait(2)
					if not roundRunning then break end
					updateAliveList()
				end
			end)
		elseif state == "Intermission" then
			roundRunning = false
			-- Stop spectating, clear list
			for _, spec in ipairs(spectators) do
				spectateEvent:FireClient(spec, "StopSpectate", nil)
			end
			spectators = {}
		end
	end)
end

-- Also update when a player is eliminated (immediate feedback)
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer)
		if typeof(targetPlayer) ~= "Instance" or not targetPlayer:IsA("Player") then updateAliveList() return end -- v60: bot KOs have no Player
		-- Add target to spectators immediately
		if not (function() for _,v in ipairs(spectators) do if v==targetPlayer then return true end end return false end)() then
			table.insert(spectators, targetPlayer)
			spectateEvent:FireClient(targetPlayer, "StartSpectate", #alivePlayers > 0 and alivePlayers[1] or nil)
		end
		updateAliveList()
	end)
end
