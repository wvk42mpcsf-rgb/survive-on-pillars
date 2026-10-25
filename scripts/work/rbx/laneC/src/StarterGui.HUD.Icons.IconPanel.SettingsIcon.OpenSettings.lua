-- Toggle the imported SettingsGUI when the SettingsIcon is clicked
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui", 10)
if not playerGui then return end

local button = script.Parent
if not button:IsA("GuiButton") then return end

button.MouseButton1Click:Connect(function()
	local gui = playerGui:FindFirstChild("SettingsGUI")
	if not gui then
		gui = playerGui:WaitForChild("SettingsGUI", 5)
	end
	if gui then
		gui.Enabled = not gui.Enabled
	end
end)
