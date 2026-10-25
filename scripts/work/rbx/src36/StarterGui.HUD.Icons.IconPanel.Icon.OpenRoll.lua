local btn = script.Parent
local player = game:GetService("Players").LocalPlayer
btn.MouseButton1Click:Connect(function()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	local ui = pg and pg:FindFirstChild("RollUI")
	if ui then ui.Enabled = not ui.Enabled end
end)