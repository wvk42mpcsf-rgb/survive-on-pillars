local Players = game:GetService("Players")
local player = Players.LocalPlayer
local panel = script.Parent

local function toggleSpectate()
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("SpectateGUI")
	if not ui then return end
	ui.Enabled = not ui.Enabled
end

local fullBtn = panel:WaitForChild("FullClickButton", 5)
if fullBtn and fullBtn:IsA("GuiButton") then
	fullBtn.MouseButton1Click:Connect(toggleSpectate)
end

local icon = panel:FindFirstChild("Icon")
if icon and icon:IsA("GuiButton") then
	icon.MouseButton1Click:Connect(toggleSpectate)
end
