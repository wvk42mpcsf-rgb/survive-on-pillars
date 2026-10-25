-- QuestsView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the Daily Quests drawer.
-- Look: a PAPER SCROLL drawer on the right edge. Cream rolled ends top and bottom (ink outline, end caps), a parchment body
-- with faint ruled lines and a ruler of ink ticks down the left edge, "QUESTS!" on the top roll with the quests icon hanging
-- off its corner. Each quest is a gradient card (red knock-outs, purple rolls, gold wins...) with its own custom icon chip,
-- an ink progress bar, and 3 reward chips (cash / XP / rolls, custom icons). Finished = pulsing lime CLAIM pill + gold ring.
-- Claimed = greyed card with a red DONE! stamp. The tab is a little scroll with a red count badge of claimable quests.
-- Signature: the scroll UNROLLS when it opens (bottom roll drops, body height 0 -> full in 0.18 s), and claiming THUMPS the
-- DONE! stamp in (1.6 -> 1, -14 deg, 0.12 s) with a 2 px shake.
-- Centring fix: v25/v54 centred the drawer on the FULL screen (DP.panelOffsetY only nudged it under the top bar); v2 centres
-- it in the area below the top bar and inside the safe area, on every device.
-- Same behaviour as v25/v54: the drawer root is still "Container" (LobbyHUDVisibility / PanelHud hide it), the tab slides
-- it in and out, the ToggleQuests attribute toggles it, same DeviceProfile fit, same data (DailyQuestUpdate list: id, name,
-- desc, goal, progress, claimed, rewardCash / rewardXP / rewardRolls), same claim (ClaimDailyQuest:FireServer(id)).
-- No DataStore code. Custom icons only. ROLLBACK: put the previous QuestsView back (ServerStorage.SOPvNNN_Removed).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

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
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local INK = hex("15131F")
local otext, frame, corner, stroke, img, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.new, K.ptext
local tween = K.tween
local ICON = {
	ui_scroll = "rbxassetid://85472364967417",
	ui_stamp = "rbxassetid://90971163336434",
	hud_ko = "rbxassetid://111506393557292",
	cur_roll = "rbxassetid://132034209438504",
	hud_trophy = "rbxassetid://125136464314563",
	hud_timer = "rbxassetid://80031726661097",
	hud_streak = "rbxassetid://72559710570962",
	hud_gift = "rbxassetid://77095094093877",
	hud_crown = "rbxassetid://91387803537919",
	cur_cash = "rbxassetid://86574253232412",
	cur_xp = "rbxassetid://89540706322663",
}

local PARCH = { hex("FFF6D6"), hex("F6E2A8"), hex("DDBB72") } -- the rolled ends
local function parchGrad(o, rot) return new("UIGradient", { Rotation = rot or 90, Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, PARCH[1]), ColorSequenceKeypoint.new(0.55, PARCH[2]), ColorSequenceKeypoint.new(1, PARCH[3]) }) }, o) end

-- looping motion while the drawer is open
local loops = {}
local function loop(obj, prop, from, to, t, style, rev, delay)
	local l = { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false, delay = delay or 0 }
	table.insert(loops, l)
	return l
end
local looping = false
local function playLoop(l)
	l.obj[l.prop] = l.from
	l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.InOut, -1, l.rev, l.delay), { [l.prop] = l.to })
	l.tw:Play()
end
local function stopLoops() looping = false for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end if l.obj.Parent then l.obj[l.prop] = l.from end end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	looping = true
	for _, l in ipairs(loops) do if l.obj.Parent then playLoop(l) end end
end
local function pruneLoops() local keep = {} for _, l in ipairs(loops) do if l.obj.Parent then table.insert(keep, l) elseif l.tw then l.tw:Cancel() end end loops = keep end

local PANEL_W, PANEL_H, TAB_W, TAB_H = 400, 612, 50, 120 -- 612: all 3 quests show without scrolling on PC / iPad
local HIDDEN_X, SHOWN_X = PANEL_W, 0
local ROLL_H = 40
local container = frame(gui, { Name = "Container", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, HIDDEN_X, 0.5, 0),
	Size = UDim2.new(0, PANEL_W + TAB_W, 0, PANEL_H), ZIndex = 2 })
local qScale = new("UIScale", { Name = "DeviceScale", Scale = 1 }, container)
local isOpen = false
local curH = PANEL_H
-- the area below Roblox's top bar (and outside notches / home bar): the drawer is centred in THIS, not on the full screen
local function area()
	local top = math.max(DP.Safe.Top or 0, DP.TopInset or 0) + (DP.Margin or 16)
	local bottom = DP.Viewport.Y - (DP.Safe.Bottom or 0) - (DP.Margin or 16)
	return top, bottom
end
local function qFit()
	local top, bottom = area()
	local avail = bottom - top
	local ph = PANEL_H
	if DP.IsPhone then ph = math.floor(math.clamp(avail / DP.HudScale, 300, PANEL_H)) end
	container.Size = UDim2.new(0, PANEL_W + TAB_W, 0, ph)
	curH = ph
	local s = math.min(DP.HudScale, avail / ph)
	qScale.Scale = s
	return s, ph
end
local function qPos(state)
	local s, ph = qFit()
	local top, bottom = area()
	-- the gui ignores the inset, so (0.5, off) is the screen centre; move it to the centre of the area below the top bar
	local off = math.floor((top + bottom) / 2 - DP.Viewport.Y / 2 + 0.5)
	return UDim2.new(1, state and -((DP.Safe.Right or 0) + 8) or (HIDDEN_X * s + (DP.Safe.Right or 0) + 8), 0.5, off)
end

-- ===== the tab: a little scroll with a red count badge =====
local tabWrap = frame(container, { Name = "TabWrap", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(TAB_W, TAB_H), ZIndex = 3 })
local tabDrop = frame(tabWrap, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 3 })
corner(tabDrop, 14)
local tabFace = frame(tabWrap, { Name = "TabFace", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 4 })
corner(tabFace, 14) stroke(tabFace, 4)
parchGrad(tabFace, 0)
K.gloss(tabFace, TAB_H, 14, 4)
local tab = new("TextButton", { Name = "Tab", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", ZIndex = 4 }, tabWrap)
local tabIcon = img(tab, ICON.ui_scroll, { Name = "TabIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(42, 42), ZIndex = 6 })
local _, setChev = otext(tab, { name = "Chevron", text = "<", x = 0, y = 60, w = TAB_W, h = 44, size = 36, sw = 9, sh = 3, z = 6 })
local tabScale = new("UIScale", { Scale = 1 }, tabWrap)
local badge = frame(tabWrap, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = WHITE, ZIndex = 8, Visible = false })
corner(badge, 15) stroke(badge, 3)
K.grad(badge, "red")
local _, setBadge = otext(badge, { name = "BadgeText", text = "0", x = 0, y = -1, w = 30, h = 30, size = 18, sw = 5, sh = 2, z = 9 })
local badgeScale = new("UIScale", { Scale = 1 }, badge)

-- ===== the scroll =====
local outer = frame(container, { Name = "Outer", Position = UDim2.new(0, TAB_W + 6, 0, 0), Size = UDim2.new(0, PANEL_W - 6, 1, 0), ZIndex = 2 })
local OW = PANEL_W - 6
local function roll(name, y)
	local r = frame(outer, { Name = name, Position = UDim2.fromOffset(-6, y), Size = UDim2.new(1, 12, 0, ROLL_H), ZIndex = 20 })
	local d = frame(r, { Name = "Drop", Position = UDim2.fromOffset(0, 4), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.5, ZIndex = 20 })
	corner(d, ROLL_H / 2)
	local f = frame(r, { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 21 })
	corner(f, ROLL_H / 2) stroke(f, 4)
	parchGrad(f)
	K.gloss(f, ROLL_H, ROLL_H / 2, 21)
	for _, side in ipairs({ 0, 1 }) do -- the end caps (rolled paper seen end-on)
		local cap = frame(f, { Name = "Cap", AnchorPoint = Vector2.new(side, 0.5), Position = UDim2.new(side, side == 0 and 4 or -4, 0.5, 0), Size = UDim2.fromOffset(ROLL_H - 12, ROLL_H - 6),
			BackgroundColor3 = PARCH[3], ZIndex = 23 })
		corner(cap, (ROLL_H - 6) / 2) stroke(cap, 3)
		local inner = frame(cap, { Name = "Core", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), BackgroundColor3 = hex("A8823F"), ZIndex = 24 })
		corner(inner, 20)
	end
	return r, f
end
-- body (what unrolls): a clip under the top roll; the bottom roll rides its bottom edge
local clip = frame(outer, { Name = "BodyClip", Position = UDim2.fromOffset(0, ROLL_H / 2), Size = UDim2.new(1, 0, 1, -ROLL_H), ClipsDescendants = true, ZIndex = 3 })
local pdrop = frame(clip, { Name = "PanelDrop", Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 1, 0), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.6, ZIndex = 3 })
local body = frame(clip, { Name = "Panel", Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -14, 1, -2), BackgroundColor3 = hex("FFFDF4"), ClipsDescendants = true, ZIndex = 4 })
stroke(body, 5)
-- ruled lines + the ruler ticks (signature texture)
local lines = frame(body, { Name = "Ruled", Size = UDim2.fromScale(1, 1), ZIndex = 4 })
for i = 1, 22 do
	frame(lines, { Name = "Line", Position = UDim2.new(0, 34, 0, 26 + i * 34), Size = UDim2.new(1, -40, 0, 2), BackgroundColor3 = hex("9DB8E8"), BackgroundTransparency = 0.55, ZIndex = 4 })
end
frame(lines, { Name = "Margin", Position = UDim2.fromOffset(30, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = hex("F2423C"), BackgroundTransparency = 0.6, ZIndex = 4 })
for i = 0, 70 do
	local long = i % 5 == 0
	frame(lines, { Name = "Tick", Position = UDim2.fromOffset(4, 30 + i * 12), Size = UDim2.fromOffset(long and 16 or 9, long and 3 or 2), BackgroundColor3 = INK, BackgroundTransparency = long and 0.25 or 0.45, ZIndex = 5 })
end
local topRoll, topFace = roll("TopRoll", 0)
local botRoll = roll("BottomRoll", 0)
local function placeBottom(h) botRoll.Position = UDim2.new(0, -6, 0, ROLL_H / 2 + h - ROLL_H / 2) end
otext(topFace, { name = "Title", text = "QUESTS!", x = 70, y = -2, w = 220, h = ROLL_H, size = 30, sw = 8, sh = 3, z = 26, alignX = Enum.TextXAlignment.Left })
local titleIcon = K.shadowedImg(topRoll, ART.ic_quests or ICON.ui_scroll, -14, -26, 78, 78, 30, 3, 0.5, "TitleIcon")
titleIcon.Rotation = -10
loop(titleIcon, "Rotation", -14, -6, 1.4, Enum.EasingStyle.Sine, true)
ptext(body, { name = "Sub", text = "New quests every day", x = 40, y = ROLL_H / 2 + 6, w = OW - 60, h = 24, size = 18, color = hex("6E6A8F"), alignX = Enum.TextXAlignment.Left, z = 6 })

local scroll = new("ScrollingFrame", { Name = "Scroll", Position = UDim2.fromOffset(38, ROLL_H / 2 + 34), Size = UDim2.new(1, -46, 1, -(ROLL_H / 2 + 34) - ROLL_H / 2 - 6), BackgroundTransparency = 1,
	BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = hex("C9B27A"), CanvasSize = UDim2.new(), ZIndex = 6, Selectable = false }, body)
local CW = OW - 14 - 46 - 10

local function questStyle(q, i)
	local n = string.lower((q.name or "") .. " " .. (q.desc or ""))
	if n:find("knock") or n:find("elim") or n:find("kill") then return "red", ICON.hud_ko end
	if n:find("roll") then return "purple", ICON.cur_roll end
	if n:find("win") or n:find("champion") or n:find("victor") then return "gold", ICON.hud_trophy end
	if n:find("play") or n:find("round") or n:find("survive") then return "blue", ICON.hud_timer end
	local cyc = { { "orange", ICON.hud_streak }, { "pink", ICON.hud_gift }, { "green", ICON.hud_crown } }
	local c = cyc[((i - 1) % 3) + 1]
	return c[1], c[2]
end
local function rewardChip(parent, x, w, icon, text)
	local h = 32
	local f = frame(parent, { Name = "Chip", Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, ZIndex = 9 })
	corner(f, 14) stroke(f, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, f)
	img(f, icon, { Name = "ChipIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0.5, -1), Size = UDim2.fromOffset(38, 38), ZIndex = 10 })
	local size = 20
	while size > 14 and K.textW(text, size) > w - 40 do size -= 1 end
	ptext(f, { name = "ChipText", text = text, x = 32, y = 0, w = w - 36, h = h, size = size, color = NAVY, z = 10 })
	return f
end

local stampNext = {} -- quest ids claimed from this drawer: their stamp thumps in on the next update
local isTouchOnly = UIS.TouchEnabled and not UIS.MouseEnabled
local function shake()
	if K.reduced() then return end
	local p0 = outer.Position
	task.spawn(function()
		for _, dx in ipairs({ 2, -2, 1, -1, 0 }) do outer.Position = p0 + UDim2.fromOffset(dx, 0) task.wait(0.03) end
		outer.Position = p0
	end)
end
local function buildQuests(data)
	for _, c in ipairs(scroll:GetChildren()) do if c:IsA("GuiObject") then c:Destroy() end end
	pruneLoops()
	local claimable = 0
	if not data or #data == 0 then
		scroll.CanvasSize = UDim2.new()
		local f = frame(scroll, { Name = "Empty", Size = UDim2.new(1, 0, 0, 80), ZIndex = 7 })
		img(f, ICON.ui_scroll, { Name = "EmptyIcon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(44, 44), ImageTransparency = 0.3, ZIndex = 7 })
		ptext(f, { name = "EmptyText", text = "No quests right now!", x = 0, y = 52, w = CW, h = 26, size = 20, color = NAVY, z = 7 })
		badge.Visible = false
		return
	end
	local CH = 140
	for i, q in ipairs(data) do
		local claimed = q.claimed == true
		local goal = math.max(q.goal or 1, 1)
		local prog = math.min(q.progress or 0, goal)
		local done = prog >= goal
		local pal, icon = questStyle(q, i)
		if done and not claimed then claimable += 1 end
		local slot = frame(scroll, { Name = "Quest_" .. tostring(q.id), Position = UDim2.fromOffset(4, 6 + (i - 1) * (CH + 14)), Size = UDim2.new(1, -12, 0, CH + 6), ZIndex = 7 })
		scroll.CanvasSize = UDim2.fromOffset(0, 6 + i * (CH + 14) + 6)
		local hov = frame(slot, { Name = "Hov", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), ZIndex = 7 })
		local hs = new("UIScale", { Scale = 1 }, hov)
		local d = frame(hov, { Name = "Drop", Position = UDim2.fromOffset(0, 5), Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = Color3.fromRGB(10, 10, 25), BackgroundTransparency = 0.65, ZIndex = 7 })
		corner(d, 22)
		local face = frame(hov, { Name = "Face", Size = UDim2.new(1, 0, 0, CH), BackgroundColor3 = WHITE, ClipsDescendants = true, ZIndex = 8 })
		corner(face, 22)
		local fst = stroke(face, 4)
		local grad = K.grad(face, claimed and "grey" or pal)
		K.gloss(face, CH, 22, 8)
		K.shade(face, CH, 22, 8, 5, 0.12)
		-- shine sweep
		local sh = frame(face, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, ZIndex = 18 })
		corner(sh, 22)
		local sg = new("UIGradient", { Rotation = 20, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.40, 0.92), NumberSequenceKeypoint.new(0.50, 0.5),
			NumberSequenceKeypoint.new(0.60, 0.92), NumberSequenceKeypoint.new(1, 1) }) }, sh)
		if not claimed then local l = loop(sg, "Offset", Vector2.new(-1.4, 0), Vector2.new(1.4, 0), 1.1, Enum.EasingStyle.Sine, false, 2.4 + i * 0.4) if looping then playLoop(l) end end
		-- icon chip
		local chip = frame(face, { Name = "IconChip", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = WHITE, ZIndex = 10 })
		corner(chip, 28) stroke(chip, 3)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, chip)
		img(chip, icon, { Name = "QuestIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), ZIndex = 11 })
		local tw = CW - 12 - 76 - (done and not claimed and 96 or 6)
		local name = q.name or "Quest"
		local ns = 23
		while ns > 16 and K.textW(name .. "!", ns) > tw do ns -= 1 end
		otext(face, { name = "QuestName", text = name .. "!", x = 76, y = 8, w = tw, h = 28, size = ns, sw = 7, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
		local desc = (q.desc and #q.desc > 0) and q.desc or ""
		local ds = 16
		while ds > 13 and K.textW(desc, ds) > CW - 12 - 82 do ds -= 1 end
		otext(face, { name = "QuestDesc", text = desc, x = 76, y = 38, w = CW - 12 - 82, h = 22, size = ds, sw = 4, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
		-- ink progress bar
		local trW = CW - 12 - 20
		local tr = frame(face, { Name = "Bar", Position = UDim2.fromOffset(10, 72), Size = UDim2.fromOffset(trW, 22), BackgroundColor3 = hex("2A2747"), ZIndex = 12 })
		corner(tr, 11) stroke(tr, 3)
		local frac = math.clamp(prog / goal, 0, 1)
		if frac > 0 then
			local fill = frame(tr, { Name = "Fill", Size = UDim2.fromScale(math.max(frac, 22 / trW), 1), BackgroundColor3 = WHITE, ZIndex = 13 })
			corner(fill, 11)
			K.grad(fill, done and "gold" or "purple")
			K.gloss(fill, 22, 11, 13)
		end
		otext(tr, { name = "BarText", text = claimed and "COMPLETE" or (prog .. " / " .. tostring(goal)), x = 0, y = -1, w = trW, h = 22, size = 16, sw = 5, sh = 2, z = 15 })
		-- rewards
		local row = frame(face, { Name = "Rewards", Position = UDim2.fromOffset(16, 100), Size = UDim2.fromOffset(trW - 6, 32), ZIndex = 9 })
		local GAPW = 14
		local pw = math.floor((trW - 6 - 2 * GAPW) / 3)
		rewardChip(row, 6, pw - 6, ICON.cur_cash, K.format(q.rewardCash or 0))
		rewardChip(row, 6 + pw + GAPW, pw - 6, ICON.cur_xp, tostring(q.rewardXP or 0))
		rewardChip(row, 6 + 2 * (pw + GAPW), pw - 6, ICON.cur_roll, tostring(q.rewardRolls or 0))
		if claimed then
			local wash = frame(face, { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, ZIndex = 19 })
			corner(wash, 22)
			local st = img(slot, ICON.ui_stamp, { Name = "DoneStamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -86, 0, 46), Size = UDim2.fromOffset(150, 75), Rotation = -14, ZIndex = 30 })
			if stampNext[q.id] then
				stampNext[q.id] = nil
				if not K.reduced() then
					local ss = new("UIScale", { Scale = 1.6 }, st)
					st.ImageTransparency = 0.4
					TweenService:Create(ss, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					TweenService:Create(st, TweenInfo.new(0.12), { ImageTransparency = 0 }):Play()
					task.delay(0.1, shake)
				end
			end
		elseif done then
			local ring = frame(hov, { Name = "Ring", Position = UDim2.fromOffset(-4, -4), Size = UDim2.new(1, 8, 0, CH + 8), ZIndex = 7 })
			corner(ring, 26)
			local rs = stroke(ring, 5, hex("FFE23A"))
			local tag = frame(slot, { Name = "ClaimTag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(98, 40), BackgroundColor3 = WHITE, ZIndex = 30 })
			corner(tag, 20) stroke(tag, 4)
			K.grad(tag, "lime")
			K.gloss(tag, 40, 20, 30)
			otext(tag, { name = "ClaimText", text = "CLAIM!", x = 0, y = -1, w = 98, h = 40, size = 22, sw = 7, sh = 2, z = 31 })
			local ts = new("UIScale", { Scale = 1 }, tag)
			local l = loop(ts, "Scale", 1, 1.08, 0.5, Enum.EasingStyle.Sine, true) if looping then playLoop(l) end
			local btn = new("TextButton", { Name = "Button", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 40, Selectable = true }, slot)
			if not isTouchOnly then
				btn.MouseEnter:Connect(function() tween(hs, 0.08, { Scale = 1.03 }) end)
				btn.MouseLeave:Connect(function() tween(hs, 0.08, { Scale = 1 }) end)
			end
			btn.MouseButton1Down:Connect(function() tween(hs, 0.06, { Scale = 0.95 }) end)
			btn.MouseButton1Up:Connect(function() tween(hs, 0.10, { Scale = 1 }, Enum.EasingStyle.Back) end)
			btn.Activated:Connect(function()
				tween(hs, 0.10, { Scale = 1 }, Enum.EasingStyle.Back)
				K.sfx("Claim", 0.5)
				local ev = RS:FindFirstChild("ClaimDailyQuest")
				if ev then
					stampNext[q.id] = true
					ev:FireServer(q.id)
				end
			end)
		end
	end
	badge.Visible = claimable > 0
	setBadge(tostring(claimable))
	if claimable > 0 and not K.reduced() then
		badgeScale.Scale = 1.4
		tween(badgeScale, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

local function setOpen(state)
	isOpen = state
	setChev(state and ">" or "<")
	local s, ph = qFit()
	TweenService:Create(container, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = qPos(state) }):Play()
	local full = ph - ROLL_H
	if state then
		startLoops()
		if not K.reduced() then
			-- signature: the scroll unrolls (body 0 -> full, bottom roll rides its edge)
			clip.Size = UDim2.new(1, 0, 0, 0)
			placeBottom(0)
			TweenService:Create(clip, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.05), { Size = UDim2.new(1, 0, 0, full) }):Play()
			TweenService:Create(botRoll, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.05), { Position = UDim2.new(0, -6, 0, full) }):Play()
		else
			clip.Size = UDim2.new(1, 0, 0, full) placeBottom(full)
		end
	else
		stopLoops()
	end
end
local function layoutBody()
	local _, ph = qFit()
	local full = ph - ROLL_H
	clip.Size = UDim2.new(1, 0, 0, full)
	placeBottom(full)
end
layoutBody()
container.Position = qPos(false)
DP.Changed:Connect(function() container.Position = qPos(isOpen) layoutBody() end)
tab.MouseButton1Click:Connect(function() K.sfx("Click", 0.4) setOpen(not isOpen) end)
tab.MouseEnter:Connect(function() tween(tabScale, 0.12, { Scale = 1.06 }) end)
tab.MouseLeave:Connect(function() tween(tabScale, 0.12, { Scale = 1 }) end)
gui:SetAttribute("ToggleQuests", 0)
gui:GetAttributeChangedSignal("ToggleQuests"):Connect(function() setOpen(not isOpen) end)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if isOpen then startLoops() end end)

local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
if updateEvent then
	updateEvent.OnClientEvent:Connect(function(data) buildQuests(data) end)
end
buildQuests(nil)
