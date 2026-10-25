-- v199 (Tab): DISABLED on purpose. This only hooked CharacterAdded, and while it sat loose in StarterGui it was re-run on
-- every spawn AFTER the character already existed, so it never fired: players have never seen this effect. Now that the
-- client scripts run once per session it WOULD start firing, so it stays off to keep the game looking exactly the same.
-- Enable it (Disabled = false) only if you want this effect added.
local player = game.Players.LocalPlayer
if not player then return end

local function isShakeEnabled()
	if player:GetAttribute("ReducedMotion") then return false end
	if player:GetAttribute("CameraShake") == false then return false end
	return true
end

player.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid", 2)
    if not hum then return end
    
    local lastHealth = hum.Health
    hum.HealthChanged:Connect(function(health)
        local diff = lastHealth - health
        if diff > 0 and isShakeEnabled() then
            local camera = workspace.CurrentCamera
            if camera then
                local originalCFrame = camera.CFrame
                local intensity = math.min(diff / 10, 1.5)
                local shakeTime = 0.15
                local start = os.clock()
                
                task.spawn(function()
                    while os.clock() - start < shakeTime do
                        local elapsed = os.clock() - start
                        local decay = 1 - (elapsed / shakeTime)
                        local offset = Vector3.new(
                            (math.random() - 0.5) * intensity * decay * 1.5,
                            (math.random() - 0.5) * intensity * decay * 1.5,
                            (math.random() - 0.5) * intensity * decay * 1.5
                        )
                        camera.CFrame = originalCFrame * CFrame.new(offset) * CFrame.Angles(
                            math.rad((math.random() - 0.5) * intensity * 5),
                            math.rad((math.random() - 0.5) * intensity * 5),
                            math.rad((math.random() - 0.5) * intensity * 5)
                        )
                        task.wait(0.016)
                    end
                    camera.CFrame = originalCFrame
                end)
            end
        end
        lastHealth = health
    end)
end)
