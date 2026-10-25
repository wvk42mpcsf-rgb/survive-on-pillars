local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

btn.MouseButton1Click:Connect(function()
    local pg = player:WaitForChild("PlayerGui", 5)
    if not pg then return end
    local hud = pg:FindFirstChild("HUD")
    local panel = hud and hud:FindFirstChild("DailyRewards")
    if panel then
        panel.Visible = not panel.Visible
    end
end)
