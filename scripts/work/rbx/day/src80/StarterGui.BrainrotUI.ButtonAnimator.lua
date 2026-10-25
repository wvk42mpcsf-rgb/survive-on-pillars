local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local root = script.Parent
local animated = {}

local function animate(obj)
	if animated[obj] then return end
	animated[obj] = true
	if not (obj:IsA("GuiButton") and obj.Visible) then return end
	if obj.Name == "Backdrop" or obj.Name:sub(1,2) == "__" then return end
	local us = obj:FindFirstChildOfClass("UIScale")
	if not us then
		us = Instance.new("UIScale")
		us.Scale = 1
		us.Parent = obj
	end
	local target = Vide.source(1)
	local sp
	Vide.root(function()
		sp = Vide.spring(function() return target() end, 0.35, 0.7)
		target(1)
		-- v74: write the scale only when the spring moves (was a Heartbeat per button, every frame, forever)
		Vide.effect(function()
			local v = sp()
			if us.Parent == obj then us.Scale = v end
		end)
	end)
	obj.MouseEnter:Connect(function() target(1.06) end)
	obj.MouseLeave:Connect(function() target(1) end)
	obj.MouseButton1Down:Connect(function() target(0.96) end)
	obj.MouseButton1Up:Connect(function() target(1.06) end)
end

local function scan()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiButton") then animate(d) end
	end
end
scan()
root.DescendantAdded:Connect(function(d)
	if d:IsA("GuiButton") then animate(d) end
end)
