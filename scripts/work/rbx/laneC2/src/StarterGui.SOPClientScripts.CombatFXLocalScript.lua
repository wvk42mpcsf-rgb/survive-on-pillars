-- v199 (Tab): DISABLED on purpose. This only hooked CharacterAdded, and while it sat loose in StarterGui it was re-run on
-- every spawn AFTER the character already existed, so it never fired: players have never seen this effect. Now that the
-- client scripts run once per session it WOULD start firing, so it stays off to keep the game looking exactly the same.
-- Enable it (Disabled = false) only if you want this effect added.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
if not player then return end

local function spawnHitImpact(position, color)
	-- Outer expansion ring
	local part = Instance.new("Part")
	part.Size = Vector3.new(0.5, 0.5, 0.5)
	part.Position = position
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Neon
	part.Color = color or Color3.fromRGB(245, 243, 238)
	part.Shape = Enum.PartType.Ball
	part.Transparency = 0.2
	part.Parent = workspace

	TweenService:Create(part, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(3.5, 3.5, 3.5),
		Transparency = 1
	}):Play()
	Debris:AddItem(part, 0.3)

	-- Spurt sparks
	for i = 1, 4 do
		local spark = Instance.new("Part")
		spark.Size = Vector3.new(0.2, 0.2, 0.6)
		spark.CFrame = CFrame.new(position) * CFrame.Angles(math.rad(math.random(-180, 180)), math.rad(math.random(-180, 180)), 0)
		spark.Anchored = true
		spark.CanCollide = false
		spark.Material = Enum.Material.Neon
		spark.Color = color or Color3.fromRGB(240, 200, 120)
		spark.Transparency = 0.1
		spark.Parent = workspace

		local targetCF = spark.CFrame * CFrame.new(0, 0, -math.random(2, 4))
		TweenService:Create(spark, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = targetCF,
			Size = Vector3.new(0.05, 0.05, 0.1),
			Transparency = 1
		}):Play()
		Debris:AddItem(spark, 0.25)
	end
end

-- Connect to character health changes / combat feedback
player.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 3)
	local hrp = char:WaitForChild("HumanoidRootPart", 3)
	if not hum or not hrp then return end

	hum.HealthChanged:Connect(function(health)
		if health < hum.MaxHealth and health > 0 then
			spawnHitImpact(hrp.Position + Vector3.new(0, 1, 0), Color3.fromRGB(225, 130, 135))
		end
	end)
end)
