local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui", 5)
if not pg then return end
local gui = pg:WaitForChild("SettingsGUI", 5)
if not gui then return end
script.Parent.MouseButton1Click:Connect(function()
	gui.Enabled = false
end)
