local player = game.Players.LocalPlayer
if not player then return end

local RS = game:GetService("ReplicatedStorage")
local SoundManager = require(RS:WaitForChild("SoundManager", 8))
local function sfx(name, vol)
	pcall(function() SoundManager:playSFX(name, vol or 0.5) end)
end

-- v55 sweep (Tab, Oct 10 2026): the red hit flash never showed. Its Frame was parented straight to PlayerGui (a Frame only
-- draws inside a ScreenGui), and this script restarts on every respawn AFTER the new character exists, so CharacterAdded
-- never fired for it. Now: one ScreenGui for the flash, and the current character is bound too. Same flash, same sound.
local TweenService = game:GetService("TweenService")
local function flashGui()
	local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local g = pg:FindFirstChild("HitFlashGui")
	if not g then
		g = Instance.new("ScreenGui")
		g.Name = "HitFlashGui"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 40
		g.Parent = pg
	end
	return g
end
local bound = {}
local function bind(char)
	if not char or bound[char] then return end
	bound[char] = true
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end

	local lastHealth = hum.Health
	-- Show hit marker + play a hurt sound when THIS player takes damage
	hum.HealthChanged:Connect(function(health)
		if health < lastHealth and health > 0 then
			sfx("Hit", 0.45)
			local frame = Instance.new("Frame")
			frame.Name = "HitFlash"
			frame.Size = UDim2.new(1, 0, 1, 0)
			frame.BackgroundColor3 = Color3.fromRGB(240, 110, 130)
			frame.BackgroundTransparency = 0.82
			frame.BorderSizePixel = 0
			frame.Active = false
			frame.Parent = flashGui()

			TweenService:Create(frame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1}):Play()
			game:GetService("Debris"):AddItem(frame, 0.3)
		end
		lastHealth = health
	end)
	char.AncestryChanged:Connect(function(_, parent) if not parent then bound[char] = nil end end)
end
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind, player.Character) end
