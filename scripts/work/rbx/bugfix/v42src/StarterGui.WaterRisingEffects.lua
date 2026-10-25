local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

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
