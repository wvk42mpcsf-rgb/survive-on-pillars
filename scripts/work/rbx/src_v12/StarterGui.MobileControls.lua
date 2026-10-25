local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
if not player then return end

-- re-runs on every respawn: remove the previous run's ScreenGui (ResetOnSpawn=false) so buttons don't stack (Tab)
do
	local pg0 = player:WaitForChild("PlayerGui", 10)
	if pg0 then
		for _, old in ipairs(pg0:GetChildren()) do
			if old.Name == "MobileControls" and old:IsA("ScreenGui") then old:Destroy() end
		end
	end
end
local screen = Instance.new("ScreenGui")
screen.Name = "MobileControls"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.DisplayOrder = 200
screen.Parent = player:WaitForChild("PlayerGui", 10)

local function makeButton(name, position, label, color)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = position
	btn.Size = UDim2.fromOffset(76, 76)
	btn.BackgroundColor3 = color
	btn.BackgroundTransparency = 0.25
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.FredokaOne
	btn.TextSize = 14
	btn.Text = label
	btn.AutoButtonColor = false
	btn.Parent = screen
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(0, 0, 0)
	stroke.Parent = btn
	return btn
end

local jumpBtn = makeButton("JumpButton", UDim2.new(1, -16, 1, -16), "JUMP", Color3.fromRGB(40, 150, 255))
local itemBtn = makeButton("ItemButton", UDim2.new(1, -104, 1, -16), "ITEM", Color3.fromRGB(255, 130, 40))

local itemDebounce = false

jumpBtn.Activated:Connect(function()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Jump = true
	end
end)

itemBtn.Activated:Connect(function()
	if itemDebounce then return end
	itemDebounce = true
	task.delay(0.3, function() itemDebounce = false end)

	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
end)

-- Device adaptation (Tab, Oct 9 2026): these two used to sit on top of Roblox's own jump button and
-- ControlSystem's ITEM button (same corner, same job). Now:
--   * ITEM: never shown here; ControlSystem.TouchItemButton does the same thing (and equips if needed).
--   * JUMP: only shown as a fallback when Roblox's own touch jump button is missing, placed where it would be.
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile"))
local pg = player:WaitForChild("PlayerGui")

local function nativeJump()
	local tg = pg:FindFirstChild("TouchGui")
	local jb = tg and tg:FindFirstChild("JumpButton", true)
	return jb and jb:IsA("GuiObject") and jb.Visible and jb
end

local function refresh()
	local touchEnabled = UserInputService.TouchEnabled
	itemBtn.Visible = false
	local hasNative = nativeJump() ~= nil
	jumpBtn.Visible = touchEnabled and not hasNative
	if jumpBtn.Visible then
		local jp, js = DP.jumpRect()
		local p = DP.toLocal(screen, jp)
		jumpBtn.AnchorPoint = Vector2.new(0, 0)
		jumpBtn.Position = UDim2.fromOffset(p.X, p.Y)
		jumpBtn.Size = UDim2.fromOffset(js.X, js.Y)
	end
end

UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(refresh)
DP.Changed:Connect(refresh)
pg.DescendantAdded:Connect(function(d)
	if d.Name == "JumpButton" then
		task.defer(refresh)
		if d:IsA("GuiObject") then d:GetPropertyChangedSignal("Visible"):Connect(refresh) end
	end
end)
pg.DescendantRemoving:Connect(function(d) if d.Name == "JumpButton" or d.Name == "TouchGui" then task.defer(refresh) end end)
refresh()
task.delay(2, refresh)
