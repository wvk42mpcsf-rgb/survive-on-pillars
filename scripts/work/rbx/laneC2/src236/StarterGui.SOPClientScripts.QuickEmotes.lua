-- QuickEmotes v235 (Tab, lane A, Oct 14 2026): keys 1-4 pop a speech bubble over your head with one of the game's own
-- emote glyphs (emo_wave, emo_smile, emo_fire, emo_skull from ReplicatedStorage.SOPIcons) instead of Roblox emoji.
-- White bubble, ink outline, little tail, pops 1 -> 1.2 -> 1, floats up and fades (2 s). Local only, same as before.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
if not player then return end
local okI, Icons = pcall(function() return require(RS:WaitForChild("SOPIcons", 10)) end)
local function ic(n) if okI and Icons then return Icons.get(n) end return "" end
local INK = Color3.fromRGB(21, 19, 31)
local EMOTES = { "emo_wave", "emo_smile", "emo_fire", "emo_skull" }
local KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
local current
local function tw(o, t, p, s, d) local x = TweenService:Create(o, TweenInfo.new(t, s or Enum.EasingStyle.Quad, d or Enum.EasingDirection.Out), p) x:Play() return x end
local function showEmote(i)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then return end
	if current then current:Destroy() current = nil end
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPQuickEmote"
	bb.Size = UDim2.fromOffset(64, 70)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 120
	bb.ZIndexBehavior = Enum.ZIndexBehavior.Global -- tail (z0) sits under the bubble (z1)
	local root = Instance.new("Frame")
	root.Name = "Bubble"
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.45)
	root.Size = UDim2.fromOffset(58, 58)
	root.BackgroundColor3 = Color3.new(1, 1, 1)
	root.BorderSizePixel = 0
	root.ZIndex = 1
	root.Parent = bb
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = root
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.Parent = root
	-- tail: a small rotated square under the bubble
	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, -2)
	tail.Size = UDim2.fromOffset(14, 14)
	tail.Rotation = 45
	tail.BackgroundColor3 = Color3.new(1, 1, 1)
	tail.BorderSizePixel = 0
	tail.ZIndex = 0
	tail.Parent = root
	local ts = Instance.new("UIStroke") ts.Thickness = 3 ts.Color = INK ts.Parent = tail
	local glyph = Instance.new("ImageLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	glyph.Position = UDim2.fromScale(0.5, 0.5)
	glyph.Size = UDim2.fromScale(0.78, 0.78)
	glyph.ScaleType = Enum.ScaleType.Fit
	glyph.Image = ic(EMOTES[i])
	glyph.ZIndex = 2
	glyph.Parent = root
	local sc = Instance.new("UIScale") sc.Scale = 0.3 sc.Parent = root
	bb.Parent = head
	current = bb
	tw(sc, 0.14, { Scale = 1.2 }, Enum.EasingStyle.Back)
	task.delay(0.14, function() if sc.Parent then tw(sc, 0.1, { Scale = 1 }) end end)
	tw(bb, 2, { StudsOffset = Vector3.new(0, 3.6, 0) }, Enum.EasingStyle.Sine)
	task.delay(1.4, function()
		if not root.Parent then return end
		tw(root, 0.5, { BackgroundTransparency = 1 })
		tw(glyph, 0.5, { ImageTransparency = 1 })
		tw(tail, 0.5, { BackgroundTransparency = 1 })
		tw(s, 0.5, { Transparency = 1 })
		tw(ts, 0.5, { Transparency = 1 })
	end)
	task.delay(2, function() if bb.Parent then bb:Destroy() end if current == bb then current = nil end end)
end
_G.SOPQuickEmote = showEmote
UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	local i = KEYS[input.KeyCode]
	if i then showEmote(i) end
end)
