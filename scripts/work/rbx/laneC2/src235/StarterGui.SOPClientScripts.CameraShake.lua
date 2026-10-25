-- ===== DROWNING CAMERA SHAKE (INTENSE) =====
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
if not player then return end

local function isShakeEnabled()
	if player:GetAttribute("ReducedMotion") then return false end
	if player:GetAttribute("CameraShake") == false then return false end
	return true
end

local roundEvent = RS:FindFirstChild("RoundUIEvent")
if not roundEvent then return end

local shaking = false

roundEvent.OnClientEvent:Connect(function(action, text)
	if action == "WaterDeath" and not shaking and isShakeEnabled() then
		if text and text:find(player.Name) then
			shaking = true
			
			local camera = workspace.CurrentCamera
			if not camera then
				shaking = false
				return
			end
			
			local startTime = os.clock()
			local shakeDuration = 2.0
			local maxShake = 2.5  -- huge initial shake
			local originalCFrame = camera.CFrame

			-- Apply a sudden big jolt right at the start
			camera.CFrame = originalCFrame * CFrame.new(Vector3.new(math.random(-3,3), math.random(-2,2), math.random(-3,3)))

			local conn
			conn = RunService.RenderStepped:Connect(function(dt)
				if not shaking or not isShakeEnabled() or _G.SOPKillCamActive then -- v226: the kill cam owns the camera
					shaking = false
					if conn then conn:Disconnect() end -- don't leak a per-frame callback
					return
				end

				local elapsed = os.clock() - startTime
				if elapsed >= shakeDuration then
					shaking = false
					if camera then
						camera.CFrame = originalCFrame
					end
					if conn then conn:Disconnect() end
					return
				end
				
				-- Rapid chaotic shake that decays
				local decay = 1 - (elapsed / shakeDuration)
				local intensity = maxShake * decay * (1 + math.sin(elapsed * 30) * 0.5)
				
				local offset = Vector3.new(
					(math.random() - 0.5) * intensity * 2.5,
					(math.random() - 0.5) * intensity * 3,
					(math.random() - 0.5) * intensity * 2.5
				)
				
				if camera then
					camera.CFrame = originalCFrame * CFrame.new(offset) * CFrame.Angles(
						math.rad((math.random() - 0.5) * intensity * 8),
						math.rad((math.random() - 0.5) * intensity * 8),
						math.rad((math.random() - 0.5) * intensity * 8)
					)
				end
			end)
		end
	end
end)

-- v199 (Tab): runs once per session now (it used to restart on every respawn). A respawn still ends a shake, as before.
player.CharacterAdded:Connect(function() shaking = false end)
