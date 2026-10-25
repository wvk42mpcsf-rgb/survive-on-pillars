-- v199 (Tab): DISABLED on purpose. This only hooked CharacterAdded, and while it sat loose in StarterGui it was re-run on
-- every spawn AFTER the character already existed, so it never fired: players have never seen this effect. Now that the
-- client scripts run once per session it WOULD start firing, so it stays off to keep the game looking exactly the same.
-- Enable it (Disabled = false) only if you want this effect added.
local player = game.Players.LocalPlayer
if not player then return end

local function showDamage(char, amount, color)
    local head = char:FindFirstChild("Head")
    if not head then return end
    
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 60, 0, 30)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = head
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,0,1,0)
    label.BackgroundTransparency = 1
    label.Text = tostring(amount)
    label.TextColor3 = color or Color3.fromRGB(255, 60, 40)
    label.TextSize = 20
    label.Font = Enum.Font.FredokaOne
    label.Parent = billboard
    
    -- Float up and fade
    local startPos = label.Position
    game.TweenService:Create(label, TweenInfo.new(1), {
        Position = UDim2.new(0, 0, -0.5, 0),
        TextTransparency = 1
    }):Play()
    
    game.Debris:AddItem(billboard, 1.5)
end

player.CharacterAdded:Connect(function(char)
    local hum = char:WaitForChild("Humanoid", 2)
    if not hum then return end
    
    local lastHealth = hum.MaxHealth
    hum.HealthChanged:Connect(function(health)
        local diff = lastHealth - health
        if diff > 0 then
            showDamage(char, math.floor(diff), Color3.fromRGB(255, 60, 40))
        end
        lastHealth = health
    end)
end)
