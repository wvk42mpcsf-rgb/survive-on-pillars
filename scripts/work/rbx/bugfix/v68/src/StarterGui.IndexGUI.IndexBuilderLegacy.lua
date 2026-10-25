-- IndexBuilder — Blessing Collection screen (grid of all blessings + completion % + milestones)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Vide = require(ReplicatedStorage:WaitForChild("Vide"))
local Catalog = require(ReplicatedStorage:WaitForChild("BlessingCatalog"))

local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 195

for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local C = {
	White = Color3.fromRGB(255,255,255),
	Ink = Color3.fromRGB(28,22,54),
	Deep = Color3.fromRGB(34,24,66),
	Panel = Color3.fromRGB(42,30,80),
	Card = Color3.fromRGB(54,40,98),
	Sub = Color3.fromRGB(180,172,210),
	Gold = Color3.fromRGB(245,185,45),
	Green = Color3.fromRGB(74,205,138),
}

local function mk(cl, props)
	local o = Instance.new(cl)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p,r) return mk("UICorner",{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return mk("UIStroke",{Thickness=t or 2,Color=col or C.Deep,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local function grad(p, a, b, rot) return mk("UIGradient",{Color=ColorSequence.new(a,b),Rotation=rot or 90,Parent=p}) end
local function label(parent, props)
	local l = mk("TextLabel", {
		BackgroundTransparency=1, Font=props.Font or Enum.Font.FredokaOne, Text=props.Text or "",
		TextColor3=props.Color or C.White, TextSize=props.Size or 14, Size=props.Dim or UDim2.fromScale(1,1),
		Position=props.Pos or UDim2.new(), AnchorPoint=props.Anchor or Vector2.zero,
		TextXAlignment=props.X or Enum.TextXAlignment.Center, TextYAlignment=props.Y or Enum.TextYAlignment.Center,
		TextWrapped=props.Wrap or false, TextScaled=props.Scaled or false, ZIndex=props.Z or 10, Parent=parent,
	})
	if props.Max then mk("UITextSizeConstraint",{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then mk("UIStroke",{Thickness=props.Stroke,Color=props.StrokeColor or C.Deep,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,Parent=l}) end
	return l
end

-- full-screen dark backdrop
local backdrop = mk("TextButton",{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=C.Ink,BackgroundTransparency=0.25,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=1,Parent=gui})

local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local main = mk("Frame",{Name="Main",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(900,600),BackgroundColor3=C.Deep,BorderSizePixel=0,ZIndex=3,Parent=gui})
corner(main,24)
stroke(main,4,C.Deep)
grad(main, Color3.fromRGB(60,42,112), Color3.fromRGB(30,20,60), 90)
mk("UISizeConstraint",{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1100,760),Parent=main})

local mainScale = mk("UIScale",{Scale=0.85,Parent=main})
local scaleTarget = Vide.source(0.85)
local scaleSp
Vide.root(function() scaleSp = Vide.spring(function() return scaleTarget() end, 0.45, 0.75) end)
-- LW x LH = current layout design size (900x600; the phone layout is 1040x426, see applyLayout)
local LW, LH = 900, 600
RunService.Heartbeat:Connect(function() local fit = DP.panelFactor(LW, LH); mainScale.Scale = scaleSp() * fit; main.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(LH, fit, gui)) end)
local function hide() scaleTarget(0.85) task.delay(0.18, function() gui.Enabled = false end) end
backdrop.MouseButton1Click:Connect(hide)

-- header
label(main,{Text="PROFILE", Size=30, Color=C.White, Pos=UDim2.fromOffset(24,18), Dim=UDim2.new(1,-260,0,40), X=Enum.TextXAlignment.Left, Stroke=4, StrokeColor=C.Deep})
local pctLabel = label(main,{Text="0%", Size=22, Color=C.Gold, Pos=UDim2.new(1,-220,0,20), Dim=UDim2.fromOffset(150,36), X=Enum.TextXAlignment.Right, Stroke=3, StrokeColor=C.Deep})

local closeBtn = mk("TextButton",{Name="Close",Size=UDim2.fromOffset(44,44),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-18,0,18),BackgroundColor3=C.Card,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=12,Parent=main})
corner(closeBtn,12); stroke(closeBtn,2.5,C.Deep)
label(closeBtn,{Text="X",Size=22,Color=C.White,Dim=UDim2.fromScale(1,1),Z=15})
closeBtn.MouseButton1Click:Connect(hide)
-- console (Tab, v11): DeviceLayout fires DP_Close when B is pressed, so B gets the same animated close as the X
gui:SetAttribute("DP_CloseHook", true)
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)




-- ===== PROFILE (MAIN) =====
local profilePanel = mk("Frame",{Name="ProfilePanel",Position=UDim2.fromOffset(24,74),Size=UDim2.new(1,-48,0,300),BackgroundColor3=C.Card,BorderSizePixel=0,ZIndex=7,Parent=main})
corner(profilePanel,16); stroke(profilePanel,2.5,C.Deep)
local av = mk("ImageLabel",{Name="Avatar",Size=UDim2.fromOffset(110,110),Position=UDim2.fromOffset(18,18),BackgroundColor3=Color3.fromRGB(30,20,58),BorderSizePixel=0,ZIndex=9,Parent=profilePanel})
corner(av,999)
task.spawn(function()
	local ok, content = pcall(function() return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150) end)
	if ok and type(content)=="string" then av.Image = content end
end)
local nameLbl = label(profilePanel,{Text=player.DisplayName,Size=22,Color=C.White,Pos=UDim2.fromOffset(144,22),Dim=UDim2.new(1,-170,0,28),X=Enum.TextXAlignment.Left,Z=9,Stroke=2,StrokeColor=C.Deep})
local idLbl = label(profilePanel,{Text="@"..player.Name.."  ·  "..tostring(player.UserId),Size=12,Color=C.Sub,Pos=UDim2.fromOffset(146,50),Dim=UDim2.new(1,-170,0,18),X=Enum.TextXAlignment.Left,Z=9})
local eqLbl = label(profilePanel,{Text="Blessing: Default",Size=15,Color=C.Gold,Pos=UDim2.fromOffset(146,76),Dim=UDim2.new(1,-170,0,20),X=Enum.TextXAlignment.Left,Z=9,Stroke=2,StrokeColor=C.Deep})
local statRow = mk("Frame",{Name="StatRow",Position=UDim2.fromOffset(18,148),Size=UDim2.new(1,-36,0,92),BackgroundTransparency=1,ZIndex=9,Parent=profilePanel})
mk("UIGridLayout",{CellSize=UDim2.new(0.25,-9,0,64),CellPadding=UDim2.new(0,10,0,8),SortOrder=Enum.SortOrder.LayoutOrder,Parent=statRow})
local statVals = {}
local function statTile(order, title)
	local t = mk("Frame",{Name="Stat_"..title,BackgroundColor3=Color3.fromRGB(28,18,54),BorderSizePixel=0,LayoutOrder=order,ZIndex=9,Parent=statRow})
	corner(t,12)
	label(t,{Text=title,Size=11,Color=C.Sub,Pos=UDim2.fromOffset(0,8),Dim=UDim2.new(1,0,0,16),Z=10})
	return label(t,{Text="0",Size=20,Color=C.White,Pos=UDim2.fromOffset(0,26),Dim=UDim2.new(1,0,0,36),Z=10,Stroke=2.5,StrokeColor=C.Deep})
end
statVals.level = statTile(1,"LEVEL")
statVals.play = statTile(2,"PLAYTIME")
statVals.wins = statTile(3,"WINS")
statVals.coins = statTile(4,"COINS")
statVals.elim = statTile(5,"ELIMS")
statVals.losses = statTile(6,"LOSSES")
statVals.kd = statTile(7,"K/D")
statVals.rounds = statTile(8,"ROUNDS")
-- ===== COLLECTION (SECONDARY) =====
local collLbl = label(main,{Text="COLLECTION",Size=18,Color=C.Green,Pos=UDim2.fromOffset(24,386),Dim=UDim2.new(1,-260,0,24),X=Enum.TextXAlignment.Left,Z=9,Stroke=2,StrokeColor=C.Deep})
-- progress bar
local progBg = mk("Frame",{Name="ProgressBg",Position=UDim2.fromOffset(24,416),Size=UDim2.new(1,-48,0,16),BackgroundColor3=Color3.fromRGB(24,16,48),BorderSizePixel=0,ZIndex=8,Parent=main})
corner(progBg,8)
local progFill = mk("Frame",{Name="ProgressFill",Size=UDim2.new(0,0,1,0),BackgroundColor3=C.Green,BorderSizePixel=0,ZIndex=9,Parent=progBg})
corner(progFill,8)
grad(progFill, Color3.fromRGB(120,245,150), C.Green, 0)

-- scroll grid of blessing cards
local scroll = mk("ScrollingFrame",{Name="Scroll",Position=UDim2.fromOffset(24,444),Size=UDim2.new(1,-48,1,-510),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,ScrollBarImageColor3=C.Sub,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=6,Parent=main})
local scrollGrid = mk("UIGridLayout",{CellSize=UDim2.new(0.245,-8,0,120),CellPadding=UDim2.new(0.006,0,0,12),SortOrder=Enum.SortOrder.LayoutOrder,Parent=scroll})
mk("UIPadding",{PaddingTop=UDim.new(0,4),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4),PaddingBottom=UDim.new(0,16),Parent=scroll})

-- milestone bar at bottom
local milestoneBar = mk("Frame",{Name="Milestones",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-14),Size=UDim2.new(1,-48,0,52),BackgroundTransparency=1,ZIndex=8,Parent=main})
local mileList = mk("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Center,VerticalAlignment=Enum.VerticalAlignment.Center,Padding=UDim.new(0,10),Parent=milestoneBar})
-- phone layout (Tab, v9): milestones become a 2x2 grid in the left column (see applyLayout)
local mileGrid = mk("UIGridLayout",{CellSize=UDim2.new(0.5,-5,0,40),CellPadding=UDim2.new(0,10,0,8),SortOrder=Enum.SortOrder.LayoutOrder})

local milestoneButtons = {}
for i, m in ipairs(Catalog.Milestones) do
	local btn = mk("TextButton",{Name="Mile"..i,Size=UDim2.fromOffset(180,46),BackgroundColor3=C.Card,BorderSizePixel=0,Text="",AutoButtonColor=false,LayoutOrder=i,ZIndex=10,Parent=milestoneBar})
	corner(btn,12); stroke(btn,2.5,C.Deep)
	local txt = label(btn,{Text="...",Size=14,Color=C.White,Dim=UDim2.fromScale(1,1),Z=12,Stroke=2,StrokeColor=C.Deep})
	milestoneButtons[i] = {btn = btn, label = txt, def = m}
end

local ownedKits = { Default = true }
local claimedMilestones = {}

local function refreshMilestones()
	local ownedCount = 0
	for _, b in ipairs(Catalog.List) do
		if ownedKits[b.name] then ownedCount += 1 end
	end
	for i, entry in ipairs(milestoneButtons) do
		local m = entry.def
		local reached = ownedCount >= m.count
		local claimed = claimedMilestones[tostring(i)] == true
		if claimed then
			entry.label.Text = "CLAIMED ✓"
			entry.btn.BackgroundColor3 = Color3.fromRGB(40,60,44)
			entry.btn.Active = false
		elseif reached then
			entry.label.Text = "CLAIM: " .. m.label
			entry.btn.BackgroundColor3 = C.Green
			entry.btn.Active = true
		else
			entry.label.Text = m.count .. " blessings -> " .. m.label
			entry.btn.BackgroundColor3 = C.Card
			entry.btn.Active = false
		end
	end
end

local function buildGrid()
	for _, c in ipairs(scroll:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end
	local owned, total = Catalog.percentOwned(ownedKits)
	pctLabel.Text = owned .. " / " .. total .. "  (" .. math.floor((owned/total)*100 + 0.5) .. "%)"
	TweenService:Create(progFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.new(owned/total, 0, 1, 0)}):Play()

	for i, b in ipairs(Catalog.List) do
		local isOwned = ownedKits[b.name] == true
		local rc = Catalog.color(b.rarity)
		local card = mk("Frame",{Name="B_"..b.name,BackgroundColor3=C.Card,BorderSizePixel=0,ZIndex=7,Parent=scroll})
		card.LayoutOrder = i
		corner(card,14); stroke(card,2.5,C.Deep)
		-- rarity band at bottom
		local band = mk("Frame",{Name="Band",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,0),Size=UDim2.new(1,0,0,10),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=8,Parent=card})
		corner(band,3)
		-- rarity name (top)
		label(card,{Text=b.rarity,Size=11,Color=rc,Pos=UDim2.fromOffset(0,8),Dim=UDim2.new(1,0,0,16),Z=10})
		-- blessing name
		label(card,{Text=isOwned and string.upper(b.name) or "???",Size=15,Color=isOwned and C.White or Color3.fromRGB(120,112,150),Pos=UDim2.fromOffset(6,30),Dim=UDim2.new(1,-12,0,36),Z=10,Wrap=true,Max=15,Min=10,Stroke=isOwned and 2 or nil,StrokeColor=C.Deep})
		-- lock icon if not owned
		if not isOwned then
			label(card,{Text="🔒",Size=26,Color=C.Sub,Anchor=Vector2.new(0.5,0.5),Pos=UDim2.new(0.5,0,0.62,0),Dim=UDim2.fromOffset(40,40),Z=11})
		else
			-- count of how many times used
			local uses = player:GetAttribute("KitUseCount_"..b.name) or 0
			label(card,{Text="Used "..tostring(uses).."x",Size=11,Color=C.Sub,Pos=UDim2.new(0,0,1,-22),Dim=UDim2.new(1,0,0,14),Z=11})
		end
	end
end

local function refreshProfile()
	local bpxp = player:GetAttribute("BattlePassXP") or 0
	local lvl = math.floor(bpxp / 1000) + 1
	statVals.level.Text = tostring(lvl)
	local gt = player:GetAttribute("GameTime") or 0
	statVals.play.Text = string.format("%dh %dm", math.floor(gt/3600), math.floor((gt%3600)/60))
	local ls = player:FindFirstChild("leaderstats")
	local wins = ls and ls:FindFirstChild("Wins")
	statVals.wins.Text = tostring(wins and wins.Value or 0)
	local coins = ls and ls:FindFirstChild("Coins")
	statVals.coins.Text = tostring(coins and coins.Value or 0)
	local e = player:GetAttribute("Eliminations") or 0
	local d = player:GetAttribute("Deaths") or 0
	statVals.elim.Text = tostring(e)
	statVals.losses.Text = tostring(player:GetAttribute("Losses") or 0)
	statVals.kd.Text = string.format("%.2f", (d > 0) and (e/d) or e)
	statVals.rounds.Text = tostring(player:GetAttribute("RoundsPlayed") or 0)
	eqLbl.Text = "Blessing: " .. tostring(player:GetAttribute("CurrentKit") or "Default")
end

task.spawn(function()
	while gui.Parent do
		if gui.Enabled then refreshProfile() end
		task.wait(1)
	end
end)

local function refresh()
	buildGrid()
	refreshMilestones()
end

-- milestone claim
for i, entry in ipairs(milestoneButtons) do
	local idx = i
	entry.btn.MouseButton1Click:Connect(function()
		if not entry.btn.Active then return end
		local remote = ReplicatedStorage:FindFirstChild("ClaimIndexMilestone")
		if remote then remote:FireServer(idx) end
	end)
end

-- inventory events
local invEvent = ReplicatedStorage:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(action, data)
		if action == "FullKitList" then
			ownedKits = { Default = true }
			for kitName in pairs(data) do ownedKits[kitName] = true end
			refresh()
		end
	end)
end

-- Milestone state + grant confirmations arrive on the ClaimIndexMilestone remote.
local mileEvent = ReplicatedStorage:WaitForChild("ClaimIndexMilestone", 5)
if mileEvent then
	mileEvent.OnClientEvent:Connect(function(action, a, b)
		if action == "Milestones" then
			claimedMilestones = a or {}
			refreshMilestones()
		elseif action == "Granted" then
			-- a = index, b = label
			claimedMilestones[tostring(a)] = true
			refreshMilestones()
		end
	end)
end
local requestEv = ReplicatedStorage:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end

for _, b in ipairs(Catalog.List) do
	player:GetAttributeChangedSignal("KitUseCount_"..b.name):Connect(refresh)
end

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then refresh() scaleTarget(1) else scaleTarget(0.85) end
end)

-- ===== DEVICE LAYOUT (Tab, v9): phones get a two-column layout instead of shrinking the 900x600 design.
-- Phone: 1040x426. Left column = profile card (avatar, name, 2x4 stats) + milestones as a 2x2 grid;
-- right column = COLLECTION, progress bar and the card grid (3 wide, scrolls). Other devices: original.
local orig = {}
local function setL(inst, props)
	if not inst then return end
	local o = orig[inst]
	if not o then o = {}; orig[inst] = o end
	for k, v in pairs(props) do
		if o[k] == nil then o[k] = inst[k] end
		inst[k] = v
	end
end
local function restoreL()
	for inst, o in pairs(orig) do
		for k, v in pairs(o) do pcall(function() inst[k] = v end) end
	end
end
local layoutMode = nil
local function applyLayout()
	local mode = DP.IsPhone and "phone" or "full"
	if mode == layoutMode then return end
	layoutMode = mode
	restoreL()
	if mode == "phone" then
		LW, LH = 1040, 426
		setL(main, {Size = UDim2.fromOffset(LW, LH)})
		setL(pctLabel, {Position = UDim2.new(1, -236, 0, 18)})
		setL(closeBtn, {Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -14, 0, 12)})
		setL(profilePanel, {Position = UDim2.fromOffset(24, 66), Size = UDim2.fromOffset(430, 250)})
		setL(av, {Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(76, 76)})
		setL(nameLbl, {Position = UDim2.fromOffset(104, 16), Size = UDim2.new(1, -116, 0, 26)})
		setL(idLbl, {Position = UDim2.fromOffset(106, 44), Size = UDim2.new(1, -116, 0, 18)})
		setL(eqLbl, {Position = UDim2.fromOffset(106, 64), Size = UDim2.new(1, -116, 0, 20)})
		setL(statRow, {Position = UDim2.fromOffset(14, 100), Size = UDim2.new(1, -28, 0, 136)})
		setL(collLbl, {Position = UDim2.fromOffset(472, 66), Size = UDim2.fromOffset(300, 24)})
		setL(progBg, {Position = UDim2.fromOffset(472, 94), Size = UDim2.fromOffset(544, 14)})
		setL(scroll, {Position = UDim2.fromOffset(472, 116), Size = UDim2.fromOffset(544, 298)})
		setL(scrollGrid, {CellSize = UDim2.new(0.333, -8, 0, 110)})
		setL(milestoneBar, {AnchorPoint = Vector2.new(0, 0), Position = UDim2.fromOffset(24, 326), Size = UDim2.fromOffset(430, 88)})
		mileList.Parent = nil
		mileGrid.Parent = milestoneBar
		for _, e in ipairs(milestoneButtons) do setL(e.label, {TextSize = 13}) end
	else
		LW, LH = 900, 600
		mileGrid.Parent = nil
		mileList.Parent = milestoneBar
	end
end
applyLayout()
DP.Changed:Connect(applyLayout)

refresh()
