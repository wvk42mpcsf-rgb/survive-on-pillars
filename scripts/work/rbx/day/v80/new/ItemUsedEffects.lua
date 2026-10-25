local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundManager = require(RS:WaitForChild("SoundManager", 5))

local player = Players.LocalPlayer
if not player then return end

local itemEvent = RS:WaitForChild("ItemUsed", 5)
if not itemEvent then return end

local pg = player:WaitForChild("PlayerGui", 10)
-- v80 (Tab): this script runs again on every respawn; drop the previous run's overlay (ResetOnSpawn=false) so one empty
-- full-screen ScreenGui doesn't pile up per death.
for _, old in ipairs(pg:GetChildren()) do
	if old.Name == "ItemEffectOverlay" and old:IsA("ScreenGui") then old:Destroy() end
end
local overlay = Instance.new("ScreenGui")
overlay.Name = "ItemEffectOverlay"
overlay.ResetOnSpawn = false
overlay.IgnoreGuiInset = true
overlay.DisplayOrder = 999
overlay.Parent = pg

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
flash.BorderSizePixel = 0
flash.BackgroundTransparency = 1
flash.ZIndex = 100
flash.Parent = overlay

local colors = {
	WindBlower = Color3.fromRGB(120, 195, 205),
	FreezeGun = Color3.fromRGB(110, 175, 220),
	SpeedBoost = Color3.fromRGB(240, 200, 120),
	Pull = Color3.fromRGB(215, 145, 175),
	Grapple = Color3.fromRGB(245, 170, 115),
	Swap = Color3.fromRGB(165, 145, 215),
	Shield = Color3.fromRGB(140, 195, 210),
	BombLauncher = Color3.fromRGB(225, 130, 135),
	BounceTrap = Color3.fromRGB(205, 175, 105),
	LaserSword = Color3.fromRGB(225, 130, 135),
	BlackHole = Color3.fromRGB(140, 160, 195),
}

itemEvent.OnClientEvent:Connect(function(itemName)
	local color = colors[itemName] or Color3.fromRGB(245, 243, 238)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 0.78
	TweenService:Create(flash, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1
	}):Play()

	local sfxName = (itemName == "LaserSword" or itemName == "BombLauncher" or itemName == "BlackHole") and "Unlock" or "Click"
	SoundManager:playSFX(sfxName, 0.35)
end)
