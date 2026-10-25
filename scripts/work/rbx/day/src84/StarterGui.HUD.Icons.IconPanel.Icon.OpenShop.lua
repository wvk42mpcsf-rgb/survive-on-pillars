local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

btn.MouseButton1Click:Connect(function()
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local shop = pg:FindFirstChild("ShopGui")
	if shop then
		shop.Enabled = not shop.Enabled
	end
end)
