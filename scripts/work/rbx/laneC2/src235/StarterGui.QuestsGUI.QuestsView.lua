-- QuestsView (Tab, Oct 10 2026, SOP Test v25): the Daily Quests side drawer in the shop's look (SopUI primitives).
-- LOOK-ONLY restyle of QuestsGUI.Builder (kept beside it as BuilderLegacy, disabled): same drawer behaviour (a tab on the right
-- edge slides the panel in/out; the ToggleQuests attribute toggles it), same root frame name "Container" (LobbyHUDVisibility and
-- PanelHud hide QuestsGUI.Container), same data (DailyQuestUpdate list: id, name, desc, goal, progress, claimed, rewardCash/XP/Rolls),
-- same claim remote (ClaimDailyQuest:FireServer(id) when a finished quest is tapped), same DeviceProfile fit.
-- v54 (Oct 10 2026): each quest card its own colour (orange / pink / green), shop sunburst on the card, a claimed quest keeps its
-- colour (dimmed) with a big check, the reward row = 3 even, wider pills (cash / XP / rolls) with an icon each (XP has its own badge).
-- Look-only: same data, same claim remote, same drawer.
-- ROLLBACK: QuestsGUI.QuestsView.Disabled = true and QuestsGUI.BuilderLegacy.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = true
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 20
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, INK, NAVY, GOLD = K.hex, K.WHITE, K.INK, K.NAVY, K.GOLD
local otext, frame, corner, stroke, img, new = K.otext, K.frame, K.corner, K.stroke, K.img, K.new
local tween = K.tween

local PANEL_W, PANEL_H, TAB_W, TAB_H = 380, 540, 46, 112 -- v54: 540 tall (was 500) so all 3 cards show without scrolling on PC/iPad
local HIDDEN_X, SHOWN_X = PANEL_W, 0
local container = frame(gui, { Name = "Container", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, HIDDEN_X, 0.5, 0),
	Size = UDim2.new(0, PANEL_W + TAB_W, 0, PANEL_H), ZIndex = 2 })
local qScale = new("UIScale", { Name = "DeviceScale", Scale = 1 }, container)
local isOpen = false
local function qFit()
	local avail = DP.Viewport.Y - DP.TopInset - DP.Safe.Bottom - 2 * DP.Margin
	local ph = PANEL_H
	if DP.IsPhone then ph = math.floor(math.clamp(avail / DP.HudScale, 300, PANEL_H)) end
	container.Size = UDim2.new(0, PANEL_W + TAB_W, 0, ph)
	local s = math.min(DP.HudScale, avail / ph)
	qScale.Scale = s
	return s, ph
end
local function qPos(state)
	local s, ph = qFit()
	return UDim2.new(1, state and SHOWN_X or (HIDDEN_X * s + DP.Safe.Right + 8), 0.5, DP.panelOffsetY(ph, s, gui))
end
container.Position = qPos(false)
DP.Changed:Connect(function() container.Position = qPos(isOpen) end)

-- ===== the tab (glossy purple, quest scroll icon, chevron) =====
local tabWrap = frame(container, { Name = "TabWrap", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(TAB_W, TAB_H), ZIndex = 3 })
local tabDrop = frame(tabWrap, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 3 })
corner(tabDrop, 14)
local tabFace = frame(tabWrap, { Name = "TabFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 4 })
corner(tabFace, 14) stroke(tabFace, 4)
K.grad(tabFace, "purple")
K.gloss(tabFace, TAB_H, 14, 4)
local tab = new("TextButton", { Name = "Tab", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 4 }, tabWrap)
img(tab, ART.ic_quests or "", { Name = "TabIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(40, 40), ZIndex = 6 })
local chev, setChev = otext(tab, { name = "Chevron", text = "<", x = 0, y = 54, w = TAB_W, h = 44, size = 36, sw = 9, sh = 3, z = 6 })
local tabScale = new("UIScale", { Scale = 1 }, tabWrap)

-- ===== the panel =====
local outer = frame(container, { Name = "Outer", Position = UDim2.new(0, TAB_W + 6, 0, 0), Size = UDim2.new(0, PANEL_W - 6, 1, 0), ZIndex = 2 })
local pdrop = frame(outer, { Name = "PanelDrop", Position = UDim2.fromOffset(0, 6), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.45, ZIndex = 2 })
corner(pdrop, 26)
local pnl = frame(outer, { Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 3 })
corner(pnl, 24) stroke(pnl, 5)
img(pnl, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), ZIndex = 3 })
-- title band
local band = frame(pnl, { Name = "TitleBand", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 70), BackgroundColor3 = WHITE, ZIndex = 4 })
corner(band, 18) stroke(band, 4)
K.grad(band, "purple")
K.gloss(band, 70, 18, 4)
img(band, ART.ic_quests or "", { Name = "TitleIcon", Position = UDim2.fromOffset(6, -6), Size = UDim2.fromOffset(74, 74), Rotation = -8, ZIndex = 7 })
otext(band, { name = "Title", text = "Quests!", x = 84, y = 0, w = 200, h = 50, size = 40, sw = 11, sh = 4, z = 6, alignX = Enum.TextXAlignment.Left })
otext(band, { name = "Sub", text = "New quests every day", x = 86, y = 42, w = 240, h = 20, size = 16, sw = 5, sh = 2, z = 6, alignX = Enum.TextXAlignment.Left })
local scroll = new("ScrollingFrame", { Name = "Scroll", Position = UDim2.fromOffset(8, 90), Size = UDim2.new(1, -16, 1, -98), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = hex("C9CCD6"), CanvasSize = UDim2.new(),
	ZIndex = 4, Selectable = false }, pnl)

local CW = PANEL_W - 6 - 16 - 10 - 6
local XP_ICON = "rbxassetid://98735241979275" -- the XP badge (uploaded Oct 10 2026, Approved)
local QUEST_PALS = { "orange", "pink", "green" }
-- one even reward pill: icon hanging off the left, the number centred in the rest
local function pill(parent, x, w, icon, text)
	local h = 34
	local f = frame(parent, { Name = "Chip", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, ZIndex = 9 })
	corner(f, h / 2) stroke(f, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, f)
	img(f, icon, { Name = "ChipIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.5, -1), Size = UDim2.fromOffset(40, 40), ZIndex = 10 })
	local size = 21
	while size > 14 and K.textW(text, size) > w - 44 do size -= 1 end
	K.ptext(f, { name = "ChipText", text = text, x = 36, y = 0, w = w - 40, h = h, size = size, color = NAVY, z = 10 })
	return f
end
local function buildQuests(data)
	for _, c in ipairs(scroll:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	if not data or #data == 0 then
		scroll.CanvasSize = UDim2.new()
		local f = frame(scroll, { Name = "Empty", Size = UDim2.new(1, 0, 0, 60), ZIndex = 5 })
		K.ptext(f, { name = "EmptyText", text = "No quests right now!", x = 0, y = 0, w = CW, h = 60, size = 22, color = NAVY, z = 6 })
		return
	end
	for i, q in ipairs(data) do
		local claimed = q.claimed == true
		local prog = math.min(q.progress or 0, q.goal or 1)
		local done = prog >= (q.goal or 1)
		local pal = QUEST_PALS[((i - 1) % #QUEST_PALS) + 1]
		local CH = 132
		local slot = frame(scroll, { Name = "Quest_" .. tostring(q.id), Position = UDim2.fromOffset(4, 4 + (i - 1) * (CH + 12)), Size = UDim2.new(1, -10, 0, CH + 6), ZIndex = 5 })
		scroll.CanvasSize = UDim2.fromOffset(0, 4 + i * (CH + 12) + 4)
		local hov = frame(slot, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 5 })
		local hs = new("UIScale", { Scale = 1 }, hov)
		local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = 5 })
		corner(d, 18)
		local face = frame(hov, { Name = "Face", Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 6 })
		corner(face, 18) stroke(face, 4)
		K.grad(face, pal)
		-- the shop's sunburst, soft, behind the top-right corner
		img(face, ART.rays_card or "", { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CW - 40, 22),
			Size = UDim2.fromOffset(230, 230), ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Stretch, Rotation = (i - 1) * 13, ZIndex = 6 })
		K.gloss(face, CH, 18, 6)
		local title = q.name or "Quest"
		otext(face, { name = "QuestName", text = title .. "!", x = 12, y = 6, w = CW - 24, h = 30, size = 24, sw = 8, sh = 3, z = 8, alignX = Enum.TextXAlignment.Left })
		local desc = (q.desc and #q.desc > 0) and q.desc or ""
		otext(face, { name = "QuestDesc", text = desc, x = 12, y = 36, w = CW - 24, h = 22, size = 17, sw = 5, sh = 2, z = 8, alignX = Enum.TextXAlignment.Left })
		-- progress bar
		local trW = CW - 24
		local barW = claimed and (trW - 72) or trW -- claimed: room for the big check beside the bar
		local tr = frame(face, { Name = "Bar", Position = UDim2.fromOffset(12, 62), Size = UDim2.fromOffset(barW, 24), BackgroundColor3 = hex("2A2747"), ZIndex = 8 })
		corner(tr, 12) stroke(tr, 3)
		local frac = math.clamp(prog / math.max(q.goal or 1, 1), 0, 1)
		if frac > 0 then
			local fill = frame(tr, { Name = "Fill", Size = UDim2.fromScale(math.max(frac, 24 / barW), 1), BackgroundColor3 = WHITE, ZIndex = 9 })
			corner(fill, 12)
			K.grad(fill, done and "gold" or "lime")
		end
		otext(tr, { name = "BarText", text = claimed and "Done!" or (prog .. "/" .. tostring(q.goal)), x = 0, y = -1, w = barW, h = 24, size = 17, sw = 5, sh = 2, z = 11 })
		-- rewards: 3 even pills across the card
		local row = frame(face, { Name = "Rewards", Position = UDim2.fromOffset(12, 92), Size = UDim2.fromOffset(trW, 34), ZIndex = 9 })
		local GAPW = 10
		local pw = math.floor((trW - 2 * GAPW - 4) / 3)
		pill(row, 4, pw, ART.cash2 or K.Icon.cash, K.format(q.rewardCash or 0))
		pill(row, 4 + pw + GAPW, pw, XP_ICON, tostring(q.rewardXP or 0))
		pill(row, 4 + 2 * (pw + GAPW), pw, ART.roll2 or K.Icon.roll, tostring(q.rewardRolls or 0))
		if claimed then
			-- done: the same colour, dimmed, with a big check (not grey)
			local dim = frame(face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.cols3(pal)[3], BackgroundTransparency = 0.45, ZIndex = 20 })
			corner(dim, 18)
			local dk = frame(face, { Name = "DimInk", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 0.75, ZIndex = 20 })
			corner(dk, 18)
			img(face, ART.ic_check or "", { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -40, 0, 56), Size = UDim2.fromOffset(70, 70), Rotation = -6, ZIndex = 22 })
		elseif done then
			local tag = frame(slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(104, 38), BackgroundColor3 = WHITE, ZIndex = 30 })
			corner(tag, 19) stroke(tag, 4)
			K.grad(tag, "lime")
			K.gloss(tag, 38, 19, 30)
			otext(tag, { name = "ClaimText", text = "Claim!", x = 0, y = -1, w = 104, h = 38, size = 22, sw = 7, sh = 2, z = 31 })
			local ts = new("UIScale", { Scale = 1 }, tag)
			if not K.reduced() then
				task.spawn(function()
					while tag.Parent do
						tween(ts, 0.45, { Scale = 1.08 }, Enum.EasingStyle.Sine) task.wait(0.5)
						tween(ts, 0.45, { Scale = 1 }, Enum.EasingStyle.Sine) task.wait(0.5)
					end
				end)
			end
			local btn = new("TextButton", { Name = "Button", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 40 }, slot)
			btn.MouseButton1Down:Connect(function() tween(hs, 0.08, { Scale = 0.96 }) end)
			btn.MouseButton1Up:Connect(function() tween(hs, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end)
			btn.MouseButton1Click:Connect(function()
				tween(hs, 0.14, { Scale = 1 }, Enum.EasingStyle.Back)
				K.sfx("Claim", 0.5)
				local ev = RS:FindFirstChild("ClaimDailyQuest")
				if ev then ev:FireServer(q.id) end
			end)
		end
	end
end

local function setOpen(state)
	isOpen = state
	setChev(state and ">" or "<")
	TweenService:Create(container, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = qPos(state) }):Play()
end
tab.MouseButton1Click:Connect(function() K.sfx("Click", 0.4) setOpen(not isOpen) end)
tab.MouseEnter:Connect(function() tween(tabScale, 0.15, { Scale = 1.06 }) end)
tab.MouseLeave:Connect(function() tween(tabScale, 0.15, { Scale = 1 }) end)
gui:SetAttribute("ToggleQuests", 0)
gui:GetAttributeChangedSignal("ToggleQuests"):Connect(function() setOpen(not isOpen) end)

local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
if updateEvent then
	updateEvent.OnClientEvent:Connect(function(data) buildQuests(data) end)
end
buildQuests(nil)
