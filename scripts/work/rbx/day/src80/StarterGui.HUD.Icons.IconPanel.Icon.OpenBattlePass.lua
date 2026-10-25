local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
script.Parent.MouseButton1Click:Connect(function()
	local gui = pg:FindFirstChild("BattlePassUI")
	if gui then gui.Enabled = not gui.Enabled end
end)
