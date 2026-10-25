local player = game.Players.LocalPlayer
if not player then return end
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

event.OnClientEvent:Connect(function(action, text)
    if action == "Winner" and text and text:find(player.Name) then
        -- I won! Show celebration particles
        local char = player.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        
        for i = 1, 20 do
            local particle = Instance.new("Part")
            particle.Anchored = true
            particle.CanCollide = false
            particle.Size = Vector3.new(0.4, 0.4, 0.4)
            particle.Shape = Enum.PartType.Ball
            particle.Material = Enum.Material.SmoothPlastic
            local hue = math.random() * 360
            particle.Color = Color3.fromHSV(hue/360, 0.8, 1)
            particle.CFrame = root.CFrame * CFrame.new(
                (math.random() - 0.5) * 4,
                math.random() * 3,
                (math.random() - 0.5) * 4
            )
            particle.Parent = workspace
            
            -- Burst outward
            local dir = (particle.Position - root.Position).Unit + Vector3.new(0, 1, 0)
            local targetPos = particle.Position + dir * (8 + math.random() * 10)
            game.TweenService:Create(particle, TweenInfo.new(0.8 + math.random() * 0.4), {
                Position = targetPos,
                Transparency = 1
            }):Play()
            
            game.Debris:AddItem(particle, 1.5)
        end
    end
end)
