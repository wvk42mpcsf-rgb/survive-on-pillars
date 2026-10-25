--[[
	BACKPACK / HOTBAR UI  —  pure black & white, transparent, sinks into the bottom.
	LOCATION: StarterPlayer > StarterCharacterScripts
	Items: angled 3D thumbnails (ViewportFrame).
	Features: pulsing RED edge on equipped item, draining cooldown overlay (blocks clicks),
	hover tooltip: item name + what it does (v191). NEXT ITEM timer pill above the hotbar (v193). Logic preserved: strict overflow, relink, hotkeys.
--]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Config = {
	MaxHotbarSlots = 6,
	BackpackKey = Enum.KeyCode.Backquote,
	SlotSize = 76,
}

local WHITE = Color3.fromRGB(255, 255, 255)
local BLACK = Color3.fromRGB(0, 0, 0)
local RED = Color3.fromRGB(255, 60, 60)

-- Maps a tool's display name to its server cooldown key
local CD_ALIAS = {} -- v96: the server cooldown key is the item id = the Tool name without spaces ("Energy Drink" -> EnergyDrink)
local function cdKeyFor(toolName)
	local n = string.gsub(toolName, "%s+", "")
	return CD_ALIAS[n] or n
end

local player = Players.LocalPlayer
local character = script:FindFirstAncestorWhichIsA("Model")
if not character or not character:FindFirstChild("Humanoid") then
	error("[BackpackUI] Place this in StarterPlayer > StarterCharacterScripts")
end
local humanoid = character:WaitForChild("Humanoid", 10)
if not humanoid then return end

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local playerGui = player:WaitForChild("PlayerGui")
for _, gui in ipairs(playerGui:GetChildren()) do
	if gui.Name == "BackpackHUD" then gui:Destroy() end
end

local function mk(cls, props)
	local o = Instance.new(cls)
	for k, v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p, r) return mk("UICorner", {CornerRadius = UDim.new(0, r), Parent = p}) end
local function stroke(p, t, col, trans, mode)
	return mk("UIStroke", {
		Thickness = t,
		Color = col or WHITE,
		Transparency = trans or 0,
		ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = p,
	})
end

local screenGui = mk("ScreenGui", {
	Name = "BackpackHUD",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 5,
	Parent = playerGui,
})

-- ===== BOTTOM FADE =====
local fade = mk("Frame", {
	Name = "BottomFade",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = BLACK,
	BorderSizePixel = 0,
	ZIndex = 1,
	Parent = screenGui,
})
mk("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.45),
	}),
	Parent = fade,
})

-- ===== HOTBAR CONTAINER =====
local hotbarContainer = mk("Frame", {
	Name = "Hotbar",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 12),
	Size = UDim2.new(0, 0, 0, Config.SlotSize),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 3,
	Parent = screenGui,
})

mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 12),
	Parent = hotbarContainer,
})

-- ===== TOGGLE ARROW =====
local toggleBtn = mk("TextButton", {
	Name = "Toggle",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -80),
	Size = UDim2.fromOffset(44, 18),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.7,
	BorderSizePixel = 0,
	Text = "^",
	Font = Enum.Font.FredokaOne,
	TextSize = 14,
	TextColor3 = WHITE,
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 4,
	Parent = screenGui,
})
corner(toggleBtn, 9)
stroke(toggleBtn, 1.5, WHITE, 0.5)

-- ===== OVERFLOW PANEL =====
local invContainer = mk("Frame", {
	Name = "Overflow",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -96),
	Size = UDim2.fromOffset(460, 300),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 2,
	Parent = screenGui,
})
corner(invContainer, 16)
stroke(invContainer, 2, WHITE, 0.55)
local invScale = mk("UIScale", { Scale = 1, Parent = invContainer })

mk("TextLabel", {
	Position = UDim2.fromOffset(18, 8),
	Size = UDim2.new(1, -36, 0, 22),
	BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne,
	Text = "INVENTORY",
	TextColor3 = WHITE,
	TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTransparency = 0.15,
	ZIndex = 3,
	Parent = invContainer,
})

local scrollFrame = mk("ScrollingFrame", {
	Name = "Scroll",
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 1, -48),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = WHITE,
	ScrollBarImageTransparency = 0.5,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
	Parent = invContainer,
})
mk("UIGridLayout", {
	CellSize = UDim2.fromOffset(78, 78),
	CellPadding = UDim2.fromOffset(12, 12),
	SortOrder = Enum.SortOrder.LayoutOrder,
	Parent = scrollFrame,
})

-- ===== HOVER TOOLTIP (matches backpack scheme) =====
-- v191 (Nguyen 10:38 AM Oct 12): the item's description shows HERE, on hover (PC mouse over a hotbar / inventory slot),
-- instead of popping up when you get the item. Name (item colour) + what it does (ItemDefs desc). Touch: long-press a slot.
-- v192 (Nguyen 10:49 AM): shorter + smaller: one short line (ItemDefs.ShortDesc), box sized to the text, max 156 px (was 250).
local TIP_W = 156 -- max width (v191 was a fixed 250)
local TIP_MIN_W = 84
local TIP_PAD_X = 7
local TIP_NAME_SIZE = 13
local TIP_DESC_SIZE = 12
local okTS, TextService = pcall(function() return game:GetService("TextService") end)
if not okTS then TextService = nil end
local tooltip = mk("Frame", {
	Name = "Tooltip",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(TIP_W, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 50,
	Parent = screenGui,
})
corner(tooltip, 6)
stroke(tooltip, 1, WHITE, 0.4)
mk("UIPadding", {
	PaddingLeft = UDim.new(0, TIP_PAD_X),
	PaddingRight = UDim.new(0, TIP_PAD_X),
	PaddingTop = UDim.new(0, 3),
	PaddingBottom = UDim.new(0, 4),
	Parent = tooltip,
})
mk("UIListLayout", {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 0),
	Parent = tooltip,
})
local tooltipLabel = mk("TextLabel", {
	Name = "Label",
	LayoutOrder = 1,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Font = Enum.Font.FredokaOne,
	Text = "",
	TextColor3 = WHITE,
	TextSize = TIP_NAME_SIZE,
	TextWrapped = true,
	TextStrokeTransparency = 0.35,
	ZIndex = 51,
	Parent = tooltip,
})
local tooltipDesc = mk("TextLabel", {
	Name = "Desc",
	LayoutOrder = 2,
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Font = Enum.Font.GothamMedium,
	Text = "",
	TextColor3 = WHITE,
	TextSize = TIP_DESC_SIZE,
	TextWrapped = true,
	TextTransparency = 0.05,
	TextStrokeTransparency = 0.6,
	Visible = false,
	ZIndex = 51,
	Parent = tooltip,
})

-- item defs (name, colour, desc) for every round item; loaded on first hover so the hotbar never waits on it
local Defs, defsTried = nil, false
local function itemInfo(tool)
	if not defsTried then
		defsTried = true
		pcall(function()
			local is = ReplicatedStorage:FindFirstChild("ItemSystem") or ReplicatedStorage:WaitForChild("ItemSystem", 3)
			local m = is and (is:FindFirstChild("ItemDefs") or is:WaitForChild("ItemDefs", 3))
			if m then Defs = require(m) end
		end)
	end
	local def = nil
	if Defs and Defs.idForTool and Defs.Items then
		pcall(function() local id = Defs.idForTool(tool) def = id and Defs.Items[id] end)
	end
	local name = (def and def.tool) or tool.Name
	-- v192: the tooltip reads the SHORT line (ShortDesc); the long desc is only a fallback
	local short = nil
	if def and Defs.ShortDesc then
		pcall(function() local id = Defs.idForTool(tool) short = id and Defs.ShortDesc[id] end)
	end
	return name, short or (def and def.desc), def and def.color
end

-- v192: width of one line of text (TextService, with a per-character estimate if it is unavailable)
local function textWidth(text, size, font)
	local ok, v = pcall(function()
		if not TextService then return nil end
		return TextService:GetTextSize(text, size, font, Vector2.new(1000, 100)).X
	end)
	if ok and typeof(v) == "number" and v > 0 then return v end
	return #text * size * 0.55
end
local function tipWidth(name, desc)
	local w = textWidth(string.upper(name), TIP_NAME_SIZE, Enum.Font.FredokaOne)
	if desc and desc ~= "" then w = math.max(w, textWidth(desc, TIP_DESC_SIZE, Enum.Font.GothamMedium)) end
	return math.clamp(math.ceil(w) + TIP_PAD_X * 2 + 2, TIP_MIN_W, TIP_W)
end

local tooltipSlot, tipTok = nil, 0
local function showTooltip(slot)
	if not slot or not slot.Tool or not slot.Button.Visible then return end
	tipTok += 1
	tooltipSlot = slot
	local name, desc, col = itemInfo(slot.Tool)
	tooltipLabel.Text = string.upper(name)
	-- the item colour lifted toward white (dark items stay readable on the dark card)
	tooltipLabel.TextColor3 = (typeof(col) == "Color3" and col or WHITE):Lerp(WHITE, 0.5)
	tooltipDesc.Text = desc or ""
	tooltipDesc.Visible = desc ~= nil and desc ~= ""
	local w = tipWidth(name, desc)
	tooltip.Size = UDim2.fromOffset(w, 0)
	local absPos = slot.Button.AbsolutePosition
	local absSize = slot.Button.AbsoluteSize
	local vw = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize.X) or 1280
	local x = math.clamp(absPos.X + absSize.X * 0.5, w * 0.5 + 6, math.max(w * 0.5 + 6, vw - w * 0.5 - 6))
	tooltip.Position = UDim2.fromOffset(x, absPos.Y - 5)
	tooltip.Visible = true
end
local function hideTooltip(slot)
	if slot and slot ~= tooltipSlot then return end
	tooltipSlot = nil
	tooltip.Visible = false
end
local function lastInputWasTouch()
	local ok, t = pcall(function() return UserInputService:GetLastInputType() end)
	return ok and t == Enum.UserInputType.Touch
end

-- ===== 3D THUMBNAIL RENDERER =====
local THUMB_DIR = Vector3.new(1.8, 1.4, -3.6).Unit
local THUMB_FOV = 26

-- world-axis-aligned bounding box. Model:GetBoundingBox() is pivot-aligned (it does
-- NOT change when you rotate the model), so we measure our own from all 8 part corners.
local function worldAABB(model)
	local min = Vector3.new(math.huge, math.huge, math.huge)
	local max = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local h = d.Size * 0.5
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local c = d.CFrame * Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)
						min = Vector3.new(math.min(min.X, c.X), math.min(min.Y, c.Y), math.min(min.Z, c.Z))
						max = Vector3.new(math.max(max.X, c.X), math.max(max.Y, c.Y), math.max(max.Z, c.Z))
					end
				end
			end
		end
	end
	if min.X == math.huge then return Vector3.new(), Vector3.new() end
	return (min + max) * 0.5, max - min
end

local function renderThumb(view, tool)
	view:ClearAllChildren()

	-- build a clean Model from just the tool's parts (no scripts; safe to pivot)
	local model = Instance.new("Model")
	model.Name = tool.Name
	local hasPart = false
	for _, d in ipairs(tool:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d:Clone()
			if d:GetAttribute("ThumbShow") then p.Transparency = 0 end -- v105: a left-hand bow's resting string (drawn live by beams in hand)
			local bt = d:GetAttribute("SOPBaseT") if bt ~= nil and not d:GetAttribute("ThumbShow") then p.Transparency = bt end -- v106: mid-throw parts are hidden for a beat
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Parent = model
			hasPart = true
		end
	end
	if not hasPart then
		model:Destroy()
		return
	end
	model.Parent = view

	-- center the model's bounding box on the origin
	local center = worldAABB(model)
	model:PivotTo(model:GetPivot() + (Vector3.new() - center))

	-- if the longest axis points into the screen, rotate 90 so we see its full length
	-- instead of a tiny end-on view
	local _, size = worldAABB(model)
	if size.Z > size.X and size.Z > size.Y then
		model:PivotTo(CFrame.Angles(0, math.rad(90), 0) * model:GetPivot())
		local c2 = worldAABB(model)
		model:PivotTo(model:GetPivot() + (Vector3.new() - c2))
	end

	-- fit the camera distance to the item so every thumbnail reads the same size
	local _, size2 = worldAABB(model)
	local longest = math.max(size2.X, size2.Y, size2.Z)
	if longest <= 0 then longest = 1 end
	local dist = (longest * 0.5 * 1.3) / math.tan(math.rad(THUMB_FOV * 0.5))

	local cam = mk("Camera", { Parent = view })
	cam.FieldOfView = THUMB_FOV
	cam.CFrame = CFrame.lookAt(THUMB_DIR * dist, Vector3.new())
	view.CurrentCamera = cam
end

-- ===== NEXT ITEM TIMER (v193) =====
-- Nguyen 11:19 AM Oct 12: "during rounds ... a timer somewhere that shows every player their next item in the seconds".
-- A small pill docked right above the hotbar: gift icon + "NEXT ITEM IN" + big seconds + a bar that fills over the interval.
-- Last 3 s: the number turns gold and pops each second, the gift wiggles. At 0: "NEW ITEM!" flash (0.6 s), then it resets.
-- Sync: RoundSystem sets player attribute SOPNextItemAt = server time of this player's next give (nil = not getting items);
-- the pill counts to it with workspace:GetServerTimeNow(), so it hits 0 when the server gives, with no drift.
-- Shown only mid-round while alive (attribute set + InRound); this gui is destroyed on death like the hotbar.
-- Docking: it sits above the hotbar and glides up over anything else in that column (hover tooltip, inventory arrow,
-- kit water/air meter, item name card) so it never covers them; hidden while the inventory panel is open.
local NI_ATTR = "SOPNextItemAt"
local NI_W, NI_H = 176, 40
local NI_GAP = 6
local NI_INTERVAL = 10 -- bar length (RoundSystem ITEM_INTERVAL); the deadline itself always comes from the server
local NI_MAX_ITEMS = 20 -- ItemCap.MAX: a full bag skips the give
local NI_GOLD = Color3.fromRGB(255, 204, 64)
local NI_FULL = Color3.fromRGB(255, 120, 120)
local NI_POP_T = 0.6

local niPill = mk("Frame", {
	Name = "NextItemTimer",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -76),
	Size = UDim2.fromOffset(NI_W, NI_H),
	BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.28,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 40,
	Parent = screenGui,
})
corner(niPill, 14)
local niStroke = stroke(niPill, 1.5, WHITE, 0.45)
local niScale = mk("UIScale", { Name = "NiScale", Scale = 1, Parent = niPill })
local niFlash = mk("Frame", {
	Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = NI_GOLD, BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 41, Parent = niPill,
})
corner(niFlash, 14)
-- gift icon (built from frames: box, lid, ribbon, bow) so it matches the flat black/white HUD
local niGift = mk("Frame", {
	Name = "Gift", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(22, 17), Size = UDim2.fromOffset(22, 22),
	BackgroundTransparency = 1, ZIndex = 42, Parent = niPill,
})
local function niPart(name, x, y, w, h, col, r, rot)
	local f = mk("Frame", { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col,
		BorderSizePixel = 0, Rotation = rot or 0, ZIndex = 43, Parent = niGift })
	if r then corner(f, r) end
	return f
end
niPart("Box", 2, 10, 18, 12, WHITE, 3)
niPart("Lid", 0, 6, 22, 6, WHITE, 2)
local niRibbon = niPart("Ribbon", 9, 6, 4, 16, RED)
local niBowL = niPart("BowL", 4, 1, 7, 6, RED, 3, -25)
local niBowR = niPart("BowR", 11, 1, 7, 6, RED, 3, 25)
local niLabel = mk("TextLabel", {
	Name = "Label", Position = UDim2.fromOffset(39, 5), Size = UDim2.fromOffset(84, 24), BackgroundTransparency = 1,
	Font = Enum.Font.FredokaOne, Text = "NEXT ITEM IN", TextColor3 = WHITE, TextTransparency = 0.12, TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5, ZIndex = 42, Parent = niPill,
})
local niNum = mk("TextLabel", {
	Name = "Num", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(NI_W - 23, 17), Size = UDim2.fromOffset(36, 28),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "10", TextColor3 = WHITE, TextSize = 25,
	TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.3, ZIndex = 42, Parent = niPill,
})
local niNumScale = mk("UIScale", { Scale = 1, Parent = niNum })
local niSec = mk("TextLabel", {
	Name = "Sec", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(NI_W - 22, 20), Size = UDim2.fromOffset(12, 16),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "s", TextColor3 = WHITE, TextTransparency = 0.25, TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5, ZIndex = 42, Parent = niPill,
})
local niTrack = mk("Frame", {
	Name = "Track", Position = UDim2.fromOffset(12, NI_H - 9), Size = UDim2.fromOffset(NI_W - 24, 4), BackgroundColor3 = WHITE,
	BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 42, Parent = niPill,
})
corner(niTrack, 2)
local niFill = mk("Frame", {
	Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 43, Parent = niTrack,
})
corner(niFill, 2)
local niPop = mk("TextLabel", {
	Name = "Pop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(NI_W * 0.5 + 12, 17), Size = UDim2.fromOffset(NI_W - 48, 28),
	BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = "NEW ITEM!", TextColor3 = NI_GOLD, TextSize = 21,
	TextStrokeTransparency = 0.2, Visible = false, ZIndex = 44, Parent = niPill,
})

local niState = { shown = false, showAt = 0, curAt = nil, poppedFor = nil, popAt = -100, popFull = false, y = nil, mode = "hidden", sec = nil }
local function niToolCount()
	local n = 0
	for _, c in ipairs({ player:FindFirstChild("Backpack"), character }) do
		if c then for _, t in ipairs(c:GetChildren()) do if t:IsA("Tool") then n += 1 end end end
	end
	return n
end
local function niHudScale()
	-- DeviceLayout puts a DeviceScale UIScale on the hotbar (phone ~0.7); the pill follows it, but stays readable on phones
	local sc = hotbarContainer:FindFirstChild("DeviceScale")
	local s = (sc and sc:IsA("UIScale") and sc.Scale) or 1
	return math.clamp(s, 0.82, 1.25)
end
local function niRect(g)
	if not g or not g.Visible then return nil end
	local ok, p, s = pcall(function() return g.AbsolutePosition, g.AbsoluteSize end)
	if not ok or not p or s.X <= 0 or s.Y <= 0 then return nil end
	return p, s
end
-- everything that lives in the pill's column; the pill docks above whichever of them overlaps it
local function niBlockers()
	local list = { tooltip, toggleBtn }
	if hotbarContainer.Visible then table.insert(list, hotbarContainer) end
	local ka = playerGui:FindFirstChild("KitAbilityUI")
	if ka and ka.Enabled ~= false then
		for _, n in ipairs({ "WaterMeter", "AirMeter" }) do local m = ka:FindFirstChild(n) if m then table.insert(list, m) end end
	end
	local note = playerGui:FindFirstChild("SOPItemNote")
	local hint = note and note:FindFirstChild("ItemHint")
	if hint and (hint.BackgroundTransparency < 0.95) then table.insert(list, hint) end
	return list
end
-- where the pill's bottom edge goes (absolute Y) for a pill of abs size w x h centred at cx
local function niDockBottom(cx, w, h)
	local hp, hs = hotbarContainer.AbsolutePosition, hotbarContainer.AbsoluteSize
	local bottom = hp.Y - NI_GAP * (hs.Y / Config.SlotSize)
	local blockers = niBlockers()
	for _ = 1, 6 do
		local moved = false
		for _, b in ipairs(blockers) do
			local p, s = niRect(b)
			if p and p.X < cx + w * 0.5 + 4 and p.X + s.X > cx - w * 0.5 - 4 and p.Y < bottom and p.Y + s.Y > bottom - h then
				bottom = p.Y - NI_GAP
				moved = true
			end
		end
		if not moved then break end
	end
	local top = screenGui.AbsolutePosition.Y
	return math.max(bottom, top + h + 64)
end

local function niHide()
	if niState.shown then niPill.Visible = false end
	niState.shown = false
	niState.mode = "hidden"
end
local function niUpdate(dt)
	local now = os.clock()
	local at = player:GetAttribute(NI_ATTR)
	local serverNow = workspace:GetServerTimeNow()
	-- a new give cycle arrived before our own countdown reached 0 (clock a hair behind): still pop for the one that landed
	if niState.curAt and at ~= niState.curAt then
		if niState.poppedFor ~= niState.curAt and type(at) == "number" and niState.curAt - serverNow < 1 then
			niState.poppedFor = niState.curAt
			niState.popFull = niToolCount() >= NI_MAX_ITEMS
			niState.popAt = niState.popFull and -100 or now -- full bag: no give, no "NEW ITEM!"
		end
	end
	niState.curAt = type(at) == "number" and at or nil
	local alive = humanoid.Parent ~= nil and humanoid.Health > 0
	if type(at) ~= "number" or player:GetAttribute("InRound") ~= true or not alive or (at - serverNow) < -3 or invContainer.Visible then
		niHide()
		return
	end
	local r = at - serverNow
	if r <= 0 and niState.poppedFor ~= at then
		niState.poppedFor = at
		niState.popFull = niToolCount() >= NI_MAX_ITEMS
		niState.popAt = niState.popFull and -100 or now -- full bag: no give, no "NEW ITEM!"
	end
	if not niState.shown then
		niState.shown = true
		niState.showAt = now
		niState.y = nil
		niPill.Visible = true
	end
	local s = niHudScale()
	local pt = now - niState.popAt
	local popping = pt >= 0 and pt < NI_POP_T
	local full = niToolCount() >= NI_MAX_ITEMS
	local sec = math.clamp(math.ceil(r - 1e-6), 0, 99)
	local urgent = (not popping) and r > 0 and r <= 3
	local ph = sec - r -- 0 right when the number ticks down
	-- scale: pop-in when it first shows, a bump on "NEW ITEM!"
	local appear = math.clamp((now - niState.showAt) / 0.22, 0, 1)
	local back = 1 + 2.2 * (appear - 1) ^ 3 + 1.2 * (appear - 1) ^ 2 -- easeOutBack 0->1
	local bump = popping and (0.14 * math.sin(math.pi * math.clamp(pt / 0.3, 0, 1))) or 0
	niScale.Scale = s * (0.6 + 0.4 * back) * (1 + bump)
	-- text
	niPop.Visible = popping
	niLabel.Visible = not popping
	niNum.Visible = not popping
	niSec.Visible = not popping
	if popping then
		niPop.Text = niState.popFull and "BAG FULL" or "NEW ITEM!"
		niPop.TextColor3 = niState.popFull and NI_FULL or NI_GOLD
		niFlash.BackgroundColor3 = niState.popFull and NI_FULL or NI_GOLD
		niFlash.BackgroundTransparency = 0.6 + 0.4 * math.clamp(pt / NI_POP_T, 0, 1)
	else
		niFlash.BackgroundTransparency = 1
		-- a full bag (20) skips gives until you use one: say so instead of counting to an item that will not come
		niLabel.Text = full and "BAG FULL! USE ONE" or "NEXT ITEM IN"
		niLabel.TextColor3 = full and NI_FULL or WHITE
		niLabel.TextSize = full and 12 or 13
		niLabel.Size = UDim2.fromOffset(full and 116 or 84, 24)
		niNum.Visible = not full
		niSec.Visible = not full
		niNum.Text = tostring(sec)
		niNum.TextColor3 = urgent and NI_GOLD or WHITE
		niSec.TextColor3 = urgent and NI_GOLD or WHITE
		niNumScale.Scale = (urgent and ph < 0.3) and (1 + 0.38 * (1 - ph / 0.3) ^ 2) or 1
	end
	niState.sec = sec
	niState.mode = popping and (niState.popFull and "full-pop" or "pop") or (urgent and "urgent" or "normal")
	-- bar fills 0 -> 100% over the interval (stays full through the pop)
	local frac = popping and 1 or math.clamp(1 - r / NI_INTERVAL, 0, 1)
	niFill.Size = UDim2.fromScale(frac, 1)
	niFill.BackgroundColor3 = (popping or urgent) and NI_GOLD or (full and NI_FULL or WHITE)
	niStroke.Color = (popping or urgent) and NI_GOLD or WHITE
	niStroke.Transparency = (popping or urgent) and 0.2 or 0.45
	-- gift: wiggles on each of the last 3 ticks, hops when the item lands
	local rot, hop = 0, 0
	if urgent and ph < 0.4 then rot = math.sin(ph * 42) * 16 * (1 - ph / 0.4) end
	if popping then hop = -5 * math.sin(math.pi * math.clamp(pt / 0.3, 0, 1)) end
	niGift.Rotation = rot
	niGift.Position = UDim2.fromOffset(22, 17 + hop)
	local ribbonCol = (popping or urgent) and NI_GOLD or RED
	niRibbon.BackgroundColor3 = ribbonCol
	niBowL.BackgroundColor3 = ribbonCol
	niBowR.BackgroundColor3 = ribbonCol
	-- dock: centred over the hotbar, glides above whatever is in the way
	local sg = screenGui.AbsolutePosition
	local cx = sg.X + screenGui.AbsoluteSize.X * 0.5
	local w, h = NI_W * s, NI_H * s
	local target = niDockBottom(cx, w, h)
	if not niState.y then niState.y = target else niState.y += (target - niState.y) * math.clamp((dt or 0.016) * 16, 0, 1) end
	if math.abs(niState.y - target) < 0.5 then niState.y = target end
	niPill.Position = UDim2.fromOffset(math.floor(cx - sg.X + 0.5), math.floor(niState.y - sg.Y + 0.5))
end
local niConn = RunService.RenderStepped:Connect(function(dt)
	local ok, err = pcall(niUpdate, dt)
	if not ok then niHide() warn("[BackpackUI] v193 next-item timer: " .. tostring(err)) end
end)
humanoid.Died:Connect(function() if niConn then niConn:Disconnect() niConn = nil end end)

-- ===== SLOTS =====
local function createSlotUI(parentFrame, index, isHotbar)
	local button = mk("ImageButton", {
		Name = "Slot" .. index,
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(Config.SlotSize, Config.SlotSize),
		AutoButtonColor = false,
		LayoutOrder = index,
		ZIndex = 3,
		Parent = parentFrame,
	})
	corner(button, 12)
	local st = stroke(button, 1.5, WHITE, 0.45)

	local view = mk("ViewportFrame", {
		Name = "Thumb",
		Size = UDim2.fromScale(0.92, 0.92),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(255, 255, 255),
		LightColor = Color3.fromRGB(255, 255, 255),
		LightDirection = Vector3.new(-0.4, -1, -0.6),
		ZIndex = 4,
		Parent = button,
	})

	-- Cooldown overlay: anchored at bottom, shrinks downward as cooldown drains
	local cdOverlay = mk("Frame", {
		Name = "Cooldown",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 8,
		Parent = button,
	})

	-- Countdown number shown over the cooldown fill
	local cdLabel = mk("TextLabel", {
		Name = "CooldownLabel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Visible = false,
		ZIndex = 9,
		Parent = button,
	})
	mk("UIStroke", {Thickness = 2, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = cdLabel})

	if isHotbar then
		mk("TextLabel", {
			Name = "Key",
			Position = UDim2.fromOffset(4, 2),
			Size = UDim2.fromOffset(14, 14),
			BackgroundTransparency = 1,
			Font = Enum.Font.FredokaOne,
			Text = tostring(index),
			TextColor3 = WHITE,
			TextSize = 11,
			TextTransparency = 0.25,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 5,
			Parent = button,
		})
	end

	-- v96: uses left on items that run out (Bow arrows etc.), bottom-right "x4"
	local usesLabel = mk("TextLabel", {
		Name = "Uses",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -2),
		Size = UDim2.fromOffset(30, 14),
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		Text = "",
		TextColor3 = WHITE,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		Visible = false,
		ZIndex = 10,
		Parent = button,
	})
	mk("UIStroke", {Thickness = 1.5, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Parent = usesLabel})

	local slotData = {Button = button, Stroke = st, View = view, Cooldown = cdOverlay, CooldownLabel = cdLabel, Uses = usesLabel, Tool = nil, onCooldown = false}

	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.35}):Play()
		if lastInputWasTouch() then return end -- v191: a tap fakes MouseEnter on phones; touch uses long-press below
		showTooltip(slotData)
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundTransparency = 0.6}):Play()
		hideTooltip(slotData)
	end)
	-- v191 touch: long-press a slot to read what the item does (hides itself after 3 s)
	pcall(function()
		button.TouchLongPress:Connect(function(_, state)
			if state ~= Enum.UserInputState.Begin then return end
			showTooltip(slotData)
			local tok = tipTok
			task.delay(3, function() if tok == tipTok then hideTooltip(slotData) end end)
		end)
	end)

	button.MouseButton1Click:Connect(function()
		if slotData.onCooldown then return end
		if slotData.Tool then
			if slotData.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(slotData.Tool)
			end
		end
	end)
	return slotData
end

local hotbarSlots = {}
local invSlots = {}
local InventoryData = {}
local isInvOpen = false
local cooldowns = {}

for i = 1, Config.MaxHotbarSlots do
	hotbarSlots[i] = createSlotUI(hotbarContainer, i, true)
	hotbarSlots[i].Button.Visible = false
end

local function toggleInventory()
	isInvOpen = not isInvOpen
	toggleBtn.Text = isInvOpen and "v" or "^"
	if isInvOpen then
		invContainer.Visible = true
		local dps = invContainer:GetAttribute("DP_Scale") or 1 -- device fit (Tab)
		invScale.Scale = 0.9 * dps
		TweenService:Create(invScale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = dps}):Play()
	else
		invContainer.Visible = false
		hideTooltip()
	end
end
toggleBtn.MouseButton1Click:Connect(toggleInventory)

local function applySlotVisual(slot, data)
	if data and data.Tool then
		local tool = data.Tool
		slot.Button.Visible = true
		slot.Tool = tool
		if not slot._renderedFor or slot._renderedFor ~= tool.Name then
			slot._renderedFor = tool.Name
			pcall(renderThumb, slot.View, tool)
		end
		if tool.Parent == character then
			slot.Button.BackgroundTransparency = 0.4
		else
			slot.Button.BackgroundTransparency = 0.6
		end
	else
		slot.Button.Visible = false
		slot.Tool = nil
		slot._renderedFor = nil
		slot.View:ClearAllChildren()
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
	end
	-- v191: the hovered slot changed under the mouse (item used up / moved): refresh or hide its tooltip
	if tooltipSlot == slot then
		if slot.Tool and slot.Button.Visible then showTooltip(slot) else hideTooltip(slot) end
	end
end

local function refreshVisuals()
	if #InventoryData == 0 then
		hotbarContainer.Visible = false
		hideTooltip() -- v191: no items left, no tooltip
		if isInvOpen then toggleInventory() end
		return
	end
	hotbarContainer.Visible = true

	for i = 1, Config.MaxHotbarSlots do
		applySlotVisual(hotbarSlots[i], InventoryData[i])
	end

	local overflowCount = math.max(0, #InventoryData - Config.MaxHotbarSlots)
	while #invSlots < overflowCount do
		table.insert(invSlots, createSlotUI(scrollFrame, Config.MaxHotbarSlots + #invSlots + 1, false))
	end
	for i, slot in ipairs(invSlots) do
		applySlotVisual(slot, InventoryData[Config.MaxHotbarSlots + i])
	end

	toggleBtn.Visible = (#InventoryData > Config.MaxHotbarSlots)
	if not toggleBtn.Visible and isInvOpen then toggleInventory() end
end

local function triggerSync()
	task.defer(function()
		if not screenGui.Parent then return end -- v230: an old copy (previous life) no longer touches its destroyed hotbar
		local allTools = {}
		local backpack = player:FindFirstChild("Backpack")
		if backpack then
			for _, child in ipairs(backpack:GetChildren()) do
				if child:IsA("Tool") then table.insert(allTools, child) end
			end
		end
		for _, child in ipairs(character:GetChildren()) do
			if child:IsA("Tool") then table.insert(allTools, child) end
		end

		local assignedTools = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool and not table.find(allTools, slot.Tool) then
				local found = false
				for _, liveTool in ipairs(allTools) do
					if liveTool.Name == slot.Name and not assignedTools[liveTool] then
						slot.Tool = liveTool
						assignedTools[liveTool] = true
						found = true
						break
					end
				end
				if not found then slot.Tool = nil end
			elseif slot.Tool then
				assignedTools[slot.Tool] = true
			end
		end

		for _, liveTool in ipairs(allTools) do
			if not assignedTools[liveTool] then
				table.insert(InventoryData, {Tool = liveTool, Name = liveTool.Name})
			end
		end

		local compressed = {}
		for _, slot in ipairs(InventoryData) do
			if slot.Tool then table.insert(compressed, slot) end
		end
		InventoryData = compressed

		refreshVisuals()
	end)
end

character.ChildAdded:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
character.ChildRemoved:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)

local function hookBackpack(bp)
	bp.ChildAdded:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
	bp.ChildRemoved:Connect(function(c) if c:IsA("Tool") then triggerSync() end end)
	triggerSync()
end

if player:FindFirstChild("Backpack") then hookBackpack(player.Backpack) end
player.ChildAdded:Connect(function(child)
	if child:IsA("Backpack") then hookBackpack(child) end
end)

triggerSync()

-- ===== COOLDOWN EVENT =====
local cdEvent = ReplicatedStorage:WaitForChild("ItemCooldown", 8)
if cdEvent then
	cdEvent.OnClientEvent:Connect(function(itemName, duration)
		cooldowns[itemName] = { start = os.clock(), duration = duration or 5 }
	end)
end

-- ===== PER-FRAME UPDATE (cooldown overlays + equipped pulse) =====
local function updateSlotDynamic(slot, pulseAlpha)
	if not slot.Tool then if slot.Uses then slot.Uses.Visible = false end return end
	if slot.Uses then
		local u = slot.Tool:GetAttribute("Uses")
		local mx = slot.Tool:GetAttribute("MaxUses")
		slot.Uses.Visible = (u ~= nil and mx ~= nil and mx > 1)
		if slot.Uses.Visible then slot.Uses.Text = "x" .. tostring(u) end
	end
	local equipped = (slot.Tool.Parent == character)

	-- Equipped: pulsing red edge
	if equipped then
		slot.Stroke.Color = RED
		slot.Stroke.Thickness = 2.5
		slot.Stroke.Transparency = 0.1 + pulseAlpha * 0.55
	else
		slot.Stroke.Color = WHITE
		slot.Stroke.Thickness = 1.5
		slot.Stroke.Transparency = 0.45
	end

	-- Cooldown overlay
	local key = cdKeyFor(slot.Tool.Name)
	local cd = cooldowns[key]
	if cd then
		local elapsed = os.clock() - cd.start
		local remaining = cd.duration - elapsed
		if remaining > 0 then
			local frac = math.clamp(remaining / cd.duration, 0, 1)
			slot.Cooldown.Visible = true
			slot.Cooldown.Size = UDim2.new(1, 0, frac, 0)
			-- countdown in decimals, one place (e.g. 2, 1.9, 1.8)
			local shown = math.ceil(remaining * 10) / 10
			slot.CooldownLabel.Text = string.format("%.1f", shown)
			slot.CooldownLabel.Visible = true
			slot.onCooldown = true
		else
			slot.Cooldown.Visible = false
			slot.CooldownLabel.Visible = false
			slot.onCooldown = false
		end
	else
		slot.Cooldown.Visible = false
		slot.CooldownLabel.Visible = false
		slot.onCooldown = false
	end
end

-- v198 (iPad perf): the slot overlays (cooldown fill, x-uses, equipped pulse) refresh 30x a second instead of every
-- frame; the cooldown text is in tenths of a second and the pulse is a slow 0.8 Hz wave, so it looks the same.
local slotAcc = 0
RunService.RenderStepped:Connect(function(dt)
	slotAcc += dt
	if slotAcc < 1 / 30 then return end
	slotAcc = 0
	local pulseAlpha = (math.sin(os.clock() * 5) + 1) * 0.5
	for _, slot in ipairs(hotbarSlots) do
		if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
	end
	if isInvOpen then
		for _, slot in ipairs(invSlots) do
			if slot.Button.Visible then updateSlotDynamic(slot, pulseAlpha) end
		end
	end
end)

-- ===== KEYBINDS =====
local keybinds = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5, [Enum.KeyCode.Six] = 6,
}

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Config.BackpackKey and #InventoryData > Config.MaxHotbarSlots then
		toggleInventory()
		return
	end
	local slotIndex = keybinds[input.KeyCode]
	if slotIndex and slotIndex <= Config.MaxHotbarSlots then
		local targetSlot = hotbarSlots[slotIndex]
		if targetSlot and targetSlot.Tool and not targetSlot.onCooldown then
			if targetSlot.Tool.Parent == character then
				humanoid:UnequipTools()
			else
				humanoid:EquipTool(targetSlot.Tool)
			end
		end
	end
end)

humanoid.Died:Connect(function()
	screenGui:Destroy()
end)
