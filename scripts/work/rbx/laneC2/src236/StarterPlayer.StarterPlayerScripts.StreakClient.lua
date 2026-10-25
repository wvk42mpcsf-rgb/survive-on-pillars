-- StreakClient (StarterPlayer.StarterPlayerScripts LocalScript) - Tab, lane C, Oct 14 2026. KNOCK STREAKS & BOUNTIES.
-- Your own streak: a big slam banner (DOUBLE KNOCK! / TRIPLE KNOCK! / RAMPAGE! ...). Everyone's news (callouts, bounties
-- claimed or lost): an ink-glass chip under the round timer. Shop family: FredokaOne, white + 7.5 INK stroke + hard drop.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local Rules = require(RS:WaitForChild("SOPStreaks"))
local ev = RS:WaitForChild("SOPStreakEvent", 30)
if not ev then return end
local DP = nil
pcall(function() DP = require(RS:WaitForChild("DeviceProfile", 5)) end)
local INK = Color3.fromRGB(21, 19, 31)

for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPStreaks" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPStreaks"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 230
gui.Parent = pg
local root = Instance.new("Frame")
root.Name = "Root"
root.BackgroundTransparency = 1
root.Size = UDim2.fromScale(1, 1)
-- v236 (reviewer fix): the UIScale shrinks around the frame's anchor, so the anchor must be the screen centre
-- (it was top-left, so on phones every banner slid toward the top-left, ~105 px off on an iPhone 14)
root.AnchorPoint = Vector2.new(0.5, 0.5)
root.Position = UDim2.fromScale(0.5, 0.5)
root.Parent = gui
local rootScale = Instance.new("UIScale") rootScale.Parent = root
pcall(function() if DP and DP.onChange then DP.onChange(function() rootScale.Scale = DP.HudScale or 1 end) end end)

local function bigText(name, size, color)
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Size = UDim2.fromOffset(640, size + 16)
	local drop = Instance.new("TextLabel")
	drop.Name = "Drop"
	drop.BackgroundTransparency = 1
	drop.Size = UDim2.fromScale(1, 1)
	drop.Position = UDim2.fromOffset(0, 6)
	drop.Font = Enum.Font.FredokaOne
	drop.TextSize = size
	drop.TextColor3 = INK
	drop.Parent = holder
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextSize = size
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Parent = holder
	local s = Instance.new("UIStroke") s.Thickness = 7.5 s.Color = INK s.Parent = t
	local sc = Instance.new("UIScale") sc.Parent = holder
	holder.Parent = root
	return holder, t, drop, sc
end

-- your banner (upper third, centred)
local banner, bannerText, bannerDrop, bannerScale = bigText("Banner", 64)
banner.Position = UDim2.fromScale(0.5, 0.3)
banner.Visible = false
local bannerSeq = 0
local function showBanner(text, color)
	bannerSeq += 1
	local my = bannerSeq
	bannerText.Text, bannerDrop.Text = text, text
	bannerText.TextColor3 = color or Color3.new(1, 1, 1)
	banner.Visible = true
	bannerScale.Scale = 0.86
	TweenService:Create(bannerScale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.08 }):Play()
	task.delay(0.12, function()
		if my == bannerSeq then TweenService:Create(bannerScale, TweenInfo.new(0.1), { Scale = 1 }):Play() end
	end)
	task.delay(1.6, function() if my == bannerSeq then banner.Visible = false end end)
end

-- news chip (under the timer, top centre)
local chip = Instance.new("TextLabel")
chip.Name = "News"
chip.AnchorPoint = Vector2.new(0.5, 0)
chip.Position = UDim2.new(0.5, 0, 0, 104)
chip.Size = UDim2.fromOffset(460, 34)
chip.BackgroundColor3 = INK
chip.BackgroundTransparency = 0.25
chip.Font = Enum.Font.FredokaOne
chip.TextSize = 20
chip.TextColor3 = Color3.new(1, 1, 1)
chip.Visible = false
chip.Parent = root
do
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 14) c.Parent = chip
	local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = chip
	local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 14) pad.PaddingRight = UDim.new(0, 14) pad.Parent = chip
end
local chipSeq = 0
local function news(text, color)
	chipSeq += 1
	local my = chipSeq
	chip.Text = text
	chip.TextColor3 = color or Color3.new(1, 1, 1)
	chip.Visible = true
	task.delay(3, function() if my == chipSeq then chip.Visible = false end end)
end

local function nameOf(p) return (typeof(p) == "Instance" and (p.DisplayName or p.Name)) or "Someone" end

ev.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "streak" then
		local text, color = Rules.banner(b)
		if text then showBanner(text, color) end
	elseif kind == "callout" then
		if a and b ~= player then news(a, Color3.fromRGB(255, 212, 59)) end
	elseif kind == "bounty" then
		if a == player and b == Rules.bounty(Rules.Config.BountyAt) then news("You're the BOUNTY! Everyone is coming for you", Color3.fromRGB(255, 212, 59)) end
	elseif kind == "claimed" then
		if a == player then showBanner("BOUNTY CLAIMED! +" .. tostring(c), Color3.fromRGB(255, 212, 59)) end
		news(string.format("%s claimed %s's bounty! +%d", nameOf(a), nameOf(b), c or 0), Color3.fromRGB(255, 212, 59))
	elseif kind == "lost" then
		news(string.format("%s's %d bounty washed away", nameOf(a), b or 0), Color3.fromRGB(143, 211, 255))
	end
end)
