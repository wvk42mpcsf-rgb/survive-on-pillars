local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local WATER_Y = -1

-- Players only ever die by falling/drowning here, so don't leave them staring
-- at a 3-second ragdoll - send them back to the lobby fast.
Players.RespawnTime = 0.6
local DROWN_TIME = 3 -- flail in the water this long before dying, so the player can process it

local WaterImmune = require(SSS:WaitForChild("WaterImmune", 5))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5)) -- v44: one speed system (swim boost + drown hold are modifiers)

-- v45: Phoenix revive (PassiveKits) gets first call on a water kill
local function tryPhoenix(plr)
	local pk = SSS:FindFirstChild("PassiveKits")
	local bf = pk and pk:FindFirstChild("PhoenixRevive")
	if not bf then return false end
	local ok, r = pcall(function() return bf:Invoke(plr) end)
	return ok and r == true
end

-- Set respawn location to lobby for all players
local function setRespawn(player)
	local lobbySpawn = Workspace:FindFirstChild("LobbyHub") and Workspace.LobbyHub:FindFirstChild("LobbySpawn")
	if lobbySpawn then
		player.RespawnLocation = lobbySpawn
	end
end

-- Track each swimmer's underwater speed boost so we can restore it on surfacing
-- (declared BEFORE hookPlayer, which references it)
local underwater = {} -- [player] = originalWalkSpeed
local drowning = {} -- [player] = true while their drowning animation plays
-- v59: forget per-player swim state when a player leaves
game:GetService("Players").PlayerRemoving:Connect(function(p) underwater[p] = nil drowning[p] = nil end)
local BOOST_MULT = 3
-- Swimmers float in a shallow band just under the surface. They can't rise above
-- it (so they can't sit on top of the water to dodge the meter) and can't sink far.
local FLOAT_BAND = 5.5 -- how deep the swim band goes (a bit deeper so they visibly submerge)
local WATER_MARGIN = 2 -- count as "in water" up to this many studs above the line (fixes surface escape)
local DRAIN_TICK = 0.1 -- drain this often (smaller = smoother bar)

local function hookPlayer(player)
	setRespawn(player)
	player.CharacterAdded:Connect(function()
		setRespawn(player)
		underwater[player] = nil
		drowning[player] = nil
		player:SetAttribute("Drowning", nil)
	end)
end

-- players already in-game when this script loads
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(hookPlayer, player)
end
Players.PlayerAdded:Connect(hookPlayer)

-- Kill players and bots who touch the water
local lastWarn = -1e9
while true do
	task.wait(DRAIN_TICK)

	local models = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then table.insert(models, player.Character) end
	end
	local botsFolder = Workspace:FindFirstChild("Bots")
	if botsFolder then
		for _, bot in ipairs(botsFolder:GetChildren()) do
			if bot:IsA("Model") then table.insert(models, bot) end
		end
	end

	for _, model in ipairs(models) do
		local okM, errM = pcall(function() -- v68: one body's error can't stop water deaths for everyone (it used to end this loop for good)
		if model and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local hum = model:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local plr = Players:GetPlayerFromCharacter(model)
				local inWater = root.Position.Y < (WATER_Y + WATER_MARGIN)
				local spared = false

				-- v95: a player who is NOT in the active round (lobby / between rounds) never drowns and never shows
				-- "X drowned!" to everyone: they are quietly put back on the lobby spawn (no death, so no stats / round
				-- change). Round players (InRound) drown exactly as before. Elimination only happens on death or leaving,
				-- so a living player in the water without InRound is never part of the running round.
				if inWater and plr and plr:GetAttribute("InRound") ~= true and not drowning[plr] then
					local lobby = Workspace:FindFirstChild("LobbyHub")
					local spawnPart = lobby and lobby:FindFirstChild("LobbySpawn")
					if spawnPart then
						if underwater[plr] ~= nil then CombatUtil.clearMod(hum, "swim") underwater[plr] = nil end
						root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
						root.CFrame = CFrame.new(spawnPart.CFrame.Position + Vector3.new(0, 3, 0))
						return
					end
				end

				if inWater and plr and WaterImmune:trySurvive(plr, DRAIN_TICK) then
					-- Swimmer with meter: stay alive, swim faster, and stay pinned in a
					-- shallow band so the meter ALWAYS drains and they never sink deep.
					spared = true
					if underwater[plr] == nil then underwater[plr] = true CombatUtil.setMod(hum, "swim", { mult = BOOST_MULT }, nil) end
					local topY = WATER_Y - 2.5
					local botY = WATER_Y - FLOAT_BAND
					local y = root.Position.Y
					if y > topY then
						root.CFrame = CFrame.new(root.Position.X, topY, root.Position.Z)
					elseif y < botY then
						root.CFrame = CFrame.new(root.Position.X, botY, root.Position.Z)
					end
				end

				if inWater and not spared and plr and not drowning[plr] and tryPhoenix(plr) then
					spared = true
				end

				if inWater and not spared then
					if plr then
						-- Drown with a short flailing animation, then respawn quickly.
						if not drowning[plr] then
							drowning[plr] = {active = true}
							plr:SetAttribute("Drowning", true)
							local roundEvent = RS:FindFirstChild("RoundUIEvent")
							if roundEvent then roundEvent:FireAllClients("WaterDeath", plr.Name .. " drowned!") end
							CombatUtil.setMod(hum, "drown", { freeze = true, noJump = true }, nil)
							pcall(function() -- v68: a failed animation load must not skip the drown timer below (player stuck alive in the water)
							local animator = hum:FindFirstChildOfClass("Animator")
							if animator then
								local isR6 = model:FindFirstChild("Torso") and not model:FindFirstChild("UpperTorso")
								local animId = isR6 and "rbxassetid://180436148" or "rbxassetid://507767968"
								local anim = Instance.new("Animation")
								anim.AnimationId = animId
								local track = animator:LoadAnimation(anim)
								track.Priority = Enum.AnimationPriority.Action
								track.Looped = true
								track:Play(0.1)
								track:AdjustSpeed(0.5)
								drowning[plr].track = track
							end
							end)
							-- bob + back-tilt the body so they visibly flail and sink during the drown
							task.spawn(function()
								local t0 = os.clock()
								local baseY = root.Position.Y
								while drowning[plr] and drowning[plr].active and model.Parent and (os.clock() - t0) < DROWN_TIME do
									local e = os.clock() - t0
									local bob = math.sin(e * 5) * 0.5
									local tilt = -0.5 + math.sin(e * 4) * 0.25
									if root and root.Parent then
										root.CFrame = CFrame.new(root.Position.X, baseY + bob, root.Position.Z) * CFrame.Angles(tilt, 0, 0)
									end
									task.wait(0.03)
								end
							end)
							task.delay(DROWN_TIME, function()
								if drowning[plr] then drowning[plr].active = false end
								plr:SetAttribute("Drowning", nil)
								if model and model.Parent and hum and hum.Health > 0 then
									local r2 = model:FindFirstChild("HumanoidRootPart")
									if r2 and r2.Position.Y < (WATER_Y + WATER_MARGIN) then
										hum.Health = 0
									else
										local d = drowning[plr]
										if d then
											CombatUtil.clearMod(hum, "drown")
											if d.track then d.track:Stop() end
										end
										drowning[plr] = nil
									end
								end
							end)
						end
					else
						hum.Health = 0  -- bots drown instantly
					end
				end

				if not inWater and plr and underwater[plr] ~= nil then
					CombatUtil.clearMod(hum, "swim")
					underwater[plr] = nil
				end
			end
		end
		end)
		if not okM and os.clock() - lastWarn > 30 then
			lastWarn = os.clock()
			warn("[WaterDeath] v68: tick error (loop keeps running): " .. tostring(errM))
		end
	end
end
