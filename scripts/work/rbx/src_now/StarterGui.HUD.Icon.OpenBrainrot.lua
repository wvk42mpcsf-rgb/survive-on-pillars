local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
btn.MouseButton1Click:Connect(function()
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("BrainrotUI")
	if ui then ui.Enabled = not ui.Enabled end
end)
