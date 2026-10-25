local player = game.Players.LocalPlayer
if not player then return end
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local function createTransition(color, duration, isEnter)
    local pg = player:WaitForChild("PlayerGui", 3)
    if not pg then return end
    
    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = color or Color3.fromRGB(10, 12, 20)
    overlay.BackgroundTransparency = isEnter and 1 or 0
    overlay.BorderSizePixel = 0
    overlay.Parent = pg
    
    local targetTransparency = isEnter and 0 or 1
    game.TweenService:Create(overlay, TweenInfo.new(duration or 0.5), {
        BackgroundTransparency = targetTransparency
    }):Play()
    
    game.Debris:AddItem(overlay, duration + 0.2)
end

event.OnClientEvent:Connect(function(action)
    if action == "RoundStart" then
        createTransition(Color3.fromRGB(10, 12, 20), 0.4, false)
    elseif action == "SuddenDeath" then
        createTransition(Color3.fromRGB(40, 5, 5), 0.3, false)
    elseif action == "Winner" then
        createTransition(Color3.fromRGB(30, 25, 5), 0.6, false)
    end
end)
