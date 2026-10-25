-- HUDIconAnimator: Vide hover/press springs for all HUD icon buttons
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local container = script.Parent
if not container then return end

local animated = {}

local function animate(btn)
	if animated[btn] then return end
	animated[btn] = true

	local us = btn:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = btn
	end

	local target = Vide.source(1)
	local sp
	Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.65)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us and us.Parent then us.Scale = v end
		end)
	end)


	btn.MouseEnter:Connect(function() target(1.08) end)
	btn.MouseLeave:Connect(function() target(1) end)
	btn.MouseButton1Down:Connect(function() target(0.95) end)
	btn.MouseButton1Up:Connect(function() target(1.08) end)
end

local function scan()
	for _, desc in ipairs(container:GetDescendants()) do
		if desc:IsA("ImageButton") then animate(desc) end
	end
end

scan()
container.DescendantAdded:Connect(function(desc)
	if desc:IsA("ImageButton") then animate(desc) end
end)