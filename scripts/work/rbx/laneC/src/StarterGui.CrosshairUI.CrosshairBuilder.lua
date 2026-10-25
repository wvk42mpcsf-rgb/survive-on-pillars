local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end

-- v85 (Oct 11 2026, Nguyen: "remove this little + cross hair ... for all devices, I wanna add it later"):
-- The crosshair is OFF while the ScreenGui attribute "CrosshairEnabled" is false (StarterGui > CrosshairUI >
-- Properties > Attributes). Tick it back on (true) to bring the "+" back on every device, exactly as before.
-- While off: no "+" label is built, the gui is switched off and the normal mouse cursor stays visible on PC.
if gui:GetAttribute("CrosshairEnabled") == false then
	gui.Enabled = false
	pcall(function() UIS.MouseIconEnabled = true end)
	return
end

for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local function mk(className, props)
	local o = Instance.new(className)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end

local cross = mk("TextLabel", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(40, 40),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Text = "+",
	Font = Enum.Font.FredokaOne,
	TextColor3 = Color3.fromRGB(255, 255, 255),
	TextSize = 36,
	TextScaled = false,
	TextXAlignment = Enum.TextXAlignment.Center,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 10,
	Parent = gui,
})

mk("UIStroke", {
	Thickness = 2,
	Color = Color3.fromRGB(0, 0, 0),
	ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	LineJoinMode = Enum.LineJoinMode.Round,
	Parent = cross,
})

local isMousePlatform = UIS.MouseEnabled

-- Always show crosshair; hide real cursor on PC.
cross.Visible = true
if isMousePlatform then
	pcall(function()
		UIS.MouseIconEnabled = false
	end)
end

if isMousePlatform then
	RunService.RenderStepped:Connect(function()
		if not cross.Visible then return end
		local mousePos = UIS:GetMouseLocation()
		if mousePos.X < 0 or mousePos.Y < 0 then
			local cam = workspace.CurrentCamera
			if cam then
				mousePos = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
			end
		end
		cross.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
	end)
else
	cross.Position = UDim2.fromScale(0.5, 0.5)
end

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and isMousePlatform then
		pcall(function() UIS.MouseIconEnabled = true end)
	end
end)
