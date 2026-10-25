local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

-- v80 (Tab): this script runs again on every respawn (RespawnTime is 0.6 s). The previous run's effects stay behind in
-- Lighting / PlayerGui, frozen at whatever they showed when you died, so dying while the water rose left the lobby blurred,
-- tinted (and red if past 70%) until you rejoined, and it stacked each death. Remove the previous run's copies first.
pcall(function()
    for _, child in ipairs(Lighting:GetChildren()) do
        if child.Name == "WaterFX" or child.Name == "WaterRisingBlur" then child:Destroy() end
    end
    local pg0 = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
    if pg0 then
        for _, child in ipairs(pg0:GetChildren()) do
            if child.Name == "WaterDangerFlash" then child:Destroy() end
        end
    end
end)

-- Separate effects (do not touch existing underwater ones)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "WaterFX"
cc.Parent = Lighting

local blur = Instance.new("BlurEffect")
blur.Name = "WaterRisingBlur"
blur.Size = 0
blur.Parent = Lighting

-- Red danger flash overlay
local flashGui = Instance.new("ScreenGui")
flashGui.Name = "WaterDangerFlash"
flashGui.IgnoreGuiInset = true
flashGui.ResetOnSpawn = false
flashGui.DisplayOrder = 50
flashGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 5)

local flashFrame = Instance.new("Frame")
flashFrame.Size = UDim2.fromScale(1, 1)
flashFrame.BackgroundColor3 = Color3.fromRGB(200, 20, 20)
flashFrame.BackgroundTransparency = 1
flashFrame.BorderSizePixel = 0
flashFrame.Parent = flashGui

local waterLevel = 0
local active = false

local function resetEffects()
    active = false
    waterLevel = 0
    TweenService:Create(cc, TweenInfo.new(0.8), {
        Brightness = 0,
        Contrast = 0,
        Saturation = 0,
        TintColor = Color3.fromRGB(255, 255, 255)
    }):Play()
    TweenService:Create(blur, TweenInfo.new(0.8), { Size = 0 }):Play()
    flashFrame.BackgroundTransparency = 1
end

local function updateEffects(level)
    local t = level / 100
    cc.Brightness = -t * 0.12
    cc.Contrast = t * 0.18
    cc.Saturation = t * 0.12
    cc.TintColor = Color3.fromRGB(255 - t * 35, 255 - t * 45, 255)
    blur.Size = t * 5
end

event.OnClientEvent:Connect(function(action, text)
    if action == "SuddenDeath" or action == "WaterRising" then
        active = true
        waterLevel = 0
    elseif action == "WaterLevel" then
        waterLevel = tonumber(text) or 0
        if active then
            updateEffects(waterLevel)
        end
    elseif action == "ResetToLobby" or action == "Winner" then
        resetEffects()
    end
end)

task.spawn(function()
    while true do
        if active and waterLevel > 70 then
            local fadeIn = TweenService:Create(flashFrame, TweenInfo.new(0.4), {
                BackgroundTransparency = 0.65
            })
            fadeIn:Play()
            task.wait(0.4)
            local fadeOut = TweenService:Create(flashFrame, TweenInfo.new(0.4), {
                BackgroundTransparency = 1
            })
            fadeOut:Play()
            task.wait(0.4)
        else
            task.wait(0.5)
        end
    end
end)

-- v199 (Tab): runs once per session now (it used to restart on every respawn). A respawn still starts you with clean
-- effects, exactly like the fresh copy did: no tint, no blur, no red flash until the next rise.
Players.LocalPlayer.CharacterAdded:Connect(function()
    active = false
    waterLevel = 0
    cc.Brightness = 0
    cc.Contrast = 0
    cc.Saturation = 0
    cc.TintColor = Color3.fromRGB(255, 255, 255)
    blur.Size = 0
    flashFrame.BackgroundTransparency = 1
end)
