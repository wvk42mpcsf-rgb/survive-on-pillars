local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
btn.MouseButton1Click:Connect(function()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local gui = pg and pg:FindFirstChild("IndexGUI")
	if gui then gui.Enabled = not gui.Enabled end
end)