local tool = script.Parent
local RS = game:GetService("ReplicatedStorage")
local useEvent = RS:WaitForChild("UseItem", 5)
tool.Activated:Connect(function()
	if useEvent then useEvent:FireServer("BombLauncher") end
end)
