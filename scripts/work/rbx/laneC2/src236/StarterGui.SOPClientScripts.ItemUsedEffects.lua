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

local colors = { -- v97: only the "big moment" items tint the screen (a swing or a shot every half second must not flash it)
	EnergyDrink = Color3.fromRGB(170, 240, 110),
	Shield = Color3.fromRGB(140, 195, 210),
	Swapper = Color3.fromRGB(165, 145, 215),
	TeleportPearl = Color3.fromRGB(110, 235, 210),
	GoldenApple = Color3.fromRGB(255, 215, 90),
}

itemEvent.OnClientEvent:Connect(function(itemName)
	local color = colors[itemName]
	if not color then return end
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 0.88
	TweenService:Create(flash, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1
	}):Play()

	-- v96: each item makes its own sound now (ItemClient); this is only the soft screen tint
end)
