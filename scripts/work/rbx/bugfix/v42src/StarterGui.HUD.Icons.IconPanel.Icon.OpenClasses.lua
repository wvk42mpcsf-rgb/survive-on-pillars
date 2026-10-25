local btn = script.Parent
local player = game:GetService("Players").LocalPlayer

local function setAlpha(root, a)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") then
			local ob = d:GetAttribute("_OrigBg") or d.BackgroundTransparency
			d:SetAttribute("_OrigBg", ob)
			d.BackgroundTransparency = ob + (1 - ob) * a
			if d:IsA("ImageLabel") or d:IsA("ImageButton") then
				local oi = d:GetAttribute("_OrigIm") or d.ImageTransparency
				d:SetAttribute("_OrigIm", oi)
				d.ImageTransparency = oi + (1 - oi) * a
			end
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
				local ot = d:GetAttribute("_OrigTx") or d.TextTransparency
				d:SetAttribute("_OrigTx", ot)
				d.TextTransparency = ot + (1 - ot) * a
			end
		end
	end
end

btn.MouseButton1Click:Connect(function()
	local pg = player:WaitForChild("PlayerGui", 5)
	if not pg then return end
	local ui = pg:FindFirstChild("BlessingsGUI")
	if not ui then return end
	if ui.Enabled then ui.Enabled = false return end
	setAlpha(ui, 1)
	ui.Enabled = true
	local steps = 18
	for i = 1, steps do
		setAlpha(ui, 1 - i / steps)
		task.wait(0.02)
	end
	setAlpha(ui, 0)
end)
