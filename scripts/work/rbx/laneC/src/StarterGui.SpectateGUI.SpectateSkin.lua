-- SpectateSkin (Tab, Oct 10 2026, SOP Test v27): the spectate bar in the shop's look. LOOK-ONLY.
-- SpectateController is untouched and still owns every behaviour: it finds Main / Status / TargetName / PrevBtn / NextBtn /
-- ExitBtn by name and sets their text; this script only restyles those same objects once (no per-frame work, no new inputs).
-- New look: a white pattern bar with a thick ink outline and a drop, a purple "SPECTATING" title pill on its top edge,
-- the target's name in big navy Fredoka, glossy blue round arrows, and the red-pink X of every other panel.
-- ROLLBACK: SpectateGUI.SpectateSkin.Disabled = true (the next respawn/rejoin shows the old bar; Main is static in StarterGui).
local RS = game:GetService("ReplicatedStorage")
local screen = script.Parent
local main = screen:WaitForChild("Main", 5)
if not main then return end
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 5)) end)
if not okK or not K then return end
local status = main:WaitForChild("Status", 5)
local targetLabel = main:WaitForChild("TargetName", 5)
local prevBtn = main:WaitForChild("PrevBtn", 5)
local nextBtn = main:WaitForChild("NextBtn", 5)
local exitBtn = main:WaitForChild("ExitBtn", 5)
if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end
if main:FindFirstChild("SkinFace") then return end

local ART, INK, NAVY, WHITE, FONT, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.FONT, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local W, H = 500, 92
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(0.5, 0, 1, -24)
main.BackgroundTransparency = 1
for _, c in ipairs(main:GetChildren()) do if c:IsA("UIStroke") then c.Enabled = false end end

-- drop + white face (inside Main so they follow DeviceLayout's scale and position)
local drop = frame(main, { Name = "SkinDrop", Position = UDim2.fromOffset(0, 7), Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0A0A19"),
	BackgroundTransparency = 0.45, ZIndex = 1 })
corner(drop, 28)
local face = frame(main, { Name = "SkinFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 2 })
corner(face, 26) stroke(face, 5)
img(face, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 2 })

local function strokeOf(o)
	for _, c in ipairs(o:GetChildren()) do if c:IsA("UIStroke") then return c end end
	return nil
end

-- title pill on the top edge; the controller's Status label sits on it
local pill = frame(main, { Name = "StatusPill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, -2), Size = UDim2.fromOffset(330, 42),
	BackgroundColor3 = WHITE, ZIndex = 4 })
corner(pill, 21) stroke(pill, 4)
K.grad(pill, "purple", 90)
K.gloss(pill, 42, 21, 5)
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.new(0.5, 0, 0, -3)
status.Size = UDim2.fromOffset(300, 30)
status.BackgroundTransparency = 1
status.Font = FONT
status.TextColor3 = WHITE
status.TextScaled = true
status.ZIndex = 6
local ss = strokeOf(status) or new("UIStroke", {}, status)
ss.Enabled = true ss.Color = INK ss.Thickness = 3 ss.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual ss.LineJoinMode = Enum.LineJoinMode.Round
local sc = status:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, status)
sc.MaxTextSize = 22 sc.MinTextSize = 12

-- target name: big navy text on the white bar
targetLabel.AnchorPoint = Vector2.new(0.5, 0.5)
targetLabel.Position = UDim2.new(0.5, 0, 0.5, 8)
targetLabel.Size = UDim2.new(1, -170, 0, 44)
targetLabel.BackgroundTransparency = 1
targetLabel.Font = FONT
targetLabel.TextColor3 = NAVY
targetLabel.TextScaled = true
targetLabel.ZIndex = 6
local ts = strokeOf(targetLabel)
if ts then ts.Enabled = false end
local tc = targetLabel:FindFirstChildOfClass("UITextSizeConstraint") or new("UITextSizeConstraint", {}, targetLabel)
tc.MaxTextSize = 34 tc.MinTextSize = 14

-- arrows: glossy blue round buttons. The face + glyph are children (a UIGradient on the button itself would tint its text too).
for i, b in ipairs({ prevBtn, nextBtn }) do
	local glyph = b.Text ~= "" and b.Text or (i == 1 and "◀" or "▶")
	b.AnchorPoint = Vector2.new(i == 1 and 0 or 1, 0.5)
	b.Position = UDim2.new(i == 1 and 0 or 1, i == 1 and 14 or -14, 0.5, 6)
	b.Size = UDim2.fromOffset(60, 60)
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	b.Text = ""
	b.ZIndex = 7
	local bs = strokeOf(b)
	if bs then bs.Enabled = false end
	local f = frame(b, { Name = "ArrowFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 7 })
	corner(f, 30) stroke(f, 4)
	K.grad(f, "blue", 90)
	K.gloss(f, 60, 30, 8)
	f.Active = false
	local t = new("TextLabel", { Name = "ArrowGlyph", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(i == 1 and -2 or 2, -1),
		Font = FONT, Text = glyph, TextSize = 28, TextColor3 = WHITE, ZIndex = 9 }, b)
	t.Active = false
	new("UIStroke", { Thickness = 3, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, t)
end

-- the shop's red-pink X on the top-right corner
exitBtn.AnchorPoint = Vector2.new(0.5, 0.5)
exitBtn.Position = UDim2.new(1, 0, 0, -6)
exitBtn.Size = UDim2.fromOffset(54, 54)
exitBtn.BackgroundTransparency = 1
exitBtn.Text = ""
exitBtn.ZIndex = 9
local es = strokeOf(exitBtn)
if es then es.Enabled = false end
local xDrop = img(exitBtn, ART.close_x, { Name = "XDrop", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, 4), ImageColor3 = hex("0A0A19"),
	ImageTransparency = 0.5, ZIndex = 9 })
xDrop.Active = false
local xImg = img(exitBtn, ART.close_x, { Name = "XArt", Size = UDim2.fromScale(1, 1), ZIndex = 10 })
xImg.Active = false
