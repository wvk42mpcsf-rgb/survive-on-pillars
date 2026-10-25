local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 10)
if not event then return end

event.OnClientEvent:Connect(function(action, text)
    if (action == "KillFeed" or action == "WaterDeath") and text then
        -- Find the eliminated player's last known position
        for _, plr in ipairs(game.Players:GetPlayers()) do
            if text:find(plr.Name) then
                local char = plr.Character
                if char then
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if root then
                        -- Create death marker at their position
                        local marker = Instance.new("Part")
                        marker.Anchored = true
                        marker.CanCollide = false
                        marker.Size = Vector3.new(1, 1, 1)
                        marker.Shape = Enum.PartType.Ball
                        marker.Material = Enum.Material.Neon
                        marker.Color = Color3.fromRGB(255, 60, 40)
                        marker.CFrame = CFrame.new(root.Position)
                        marker.Parent = workspace
                        
                        -- Expand and fade
                        game.TweenService:Create(marker, TweenInfo.new(1), {
                            Size = Vector3.new(5, 5, 5),
                            Transparency = 1
                        }):Play()
                        game.Debris:AddItem(marker, 1.5)
                        break
                    end
                end
            end
        end
    end
end)
