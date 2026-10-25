-- BlessingsGUI Builder v15 — Clean professional white/sky-blue, working close
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundManager = require(ReplicatedStorage:WaitForChild("SoundManager", 5))
local Vide = require(ReplicatedStorage:WaitForChild("Vide"))

local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 192
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local C = {
	White=Color3.fromRGB(255,255,255), NavBar=Color3.fromRGB(210,230,255),
	Panel=Color3.fromRGB(245,250,255), Card=Color3.fromRGB(235,245,255),
	Navy=Color3.fromRGB(25,50,90), Sub=Color3.fromRGB(100,140,185),
	Blue=Color3.fromRGB(70,150,255), Sky=Color3.fromRGB(120,180,240),
	Green=Color3.fromRGB(46,200,110), GreenHi=Color3.fromRGB(80,230,140),
	Gold=Color3.fromRGB(245,185,45), GoldHi=Color3.fromRGB(255,215,80),
}
local RARITY_C = {
	COMMON=Color3.fromRGB(180,190,210), RARE=Color3.fromRGB(70,160,255),
	EPIC=Color3.fromRGB(170,85,255), LEGENDARY=Color3.fromRGB(255,200,50),
	MYTHICAL=Color3.fromRGB(255,60,100), CELESTIAL=Color3.fromRGB(255,230,140),
}

local function mk(className, props)
	local o = Instance.new(className)
	for k,v in pairs(props or {}) do o[k] = v end
	return o
end
local function corner(p,r) return mk("UICorner",{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return mk("UIStroke",{Thickness=t or 2,Color=col or C.Sky,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local function grad(p,a,b,rot) return mk("UIGradient",{Color=ColorSequence.new(a,b or a),Rotation=rot or 90,Parent=p}) end
local function label(parent,props)
	local l = mk("TextLabel",{
		BackgroundTransparency=1,Font=props.Font or Enum.Font.FredokaOne,Text=props.Text or "",
		TextColor3=props.Color or C.Navy,TextSize=props.Size or 14,Size=props.Dim or UDim2.fromScale(1,1),
		Position=props.Pos or UDim2.new(),AnchorPoint=props.Anchor or Vector2.zero,
		TextXAlignment=props.X or Enum.TextXAlignment.Center,TextYAlignment=props.Y or Enum.TextYAlignment.Center,
		TextWrapped=props.Wrap or false,TextScaled=props.Scaled or false,ZIndex=props.Z or 10,Parent=parent,
	})
	if props.Max then mk("UITextSizeConstraint",{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then mk("UIStroke",{Thickness=props.Stroke,Color=props.StrokeColor or C.Navy,ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual,Parent=l}) end
	return l
end

local kits = {
	{name="Default", rarity="COMMON", desc="Balanced baseline. No special traits, but no weaknesses either.", icon="🛡️"},
	{name="Kangaroo", rarity="COMMON", desc="Massive jump power. Bounces around the battlefield like crazy.", icon="🦘"},
	{name="Flash", rarity="COMMON", desc="Blazing footspeed and lightweight body. Fragile but very hard to catch.", icon="⚡"},
	{name="Tank", rarity="COMMON", desc="Heavy and slow, but nearly impossible to knock off a pillar.", icon="🛡️"},
	{name="Swimmer", rarity="RARE", desc="Born in the deep. Survives in water on a meter, swims fast.", icon="🌊"},
	{name="Hot Potato", rarity="RARE", desc="Tick tock... pass the heat or get burned. Explosive chaos.", icon="🥔"},
	{name="Sloth", rarity="RARE", desc="Lie down and become untouchable — but frozen in place for 10s.", icon="🛌"},
	{name="Phantom", rarity="EPIC", desc="Phase through danger. An otherworldly presence on the battlefield.", icon="👻"},
	{name="Web Shooter", rarity="EPIC", desc="Swings into battle with sticky web shots.", icon="🕸️"},
	{name="Builderman", rarity="EPIC", desc="The original legend. Builds his way to victory.", icon="🧱"},
	{name="Keyboard Warrior", rarity="LEGENDARY", desc="Types fury into existence. Walks on keys across thin air.", icon="⌨️"},
	{name="Phoenix", rarity="LEGENDARY", desc="Rises from the ashes — cheat death once each round.", icon="🔥"},
	{name="Judas", rarity="LEGENDARY", desc="Betrayal. Blink straight behind the enemy you're aiming at.", icon="🗡️"},
	{name="Berserker", rarity="MYTHICAL", desc="Raging power that grows stronger the closer to defeat.", icon="⚔️"},
	{name="Infinity", rarity="MYTHICAL", desc="Boundless energy. Power that never runs out.", icon="♾️"},
	{name="Necromancer", rarity="MYTHICAL", desc="Raise the dead. Summon skeletons that fight beside you.", icon="💀"},
	{name="Seraph", rarity="CELESTIAL", desc="Angelic radiance. The rarest blessing — blessed with divine power.", icon="👼"},
	{name="Chronos", rarity="CELESTIAL", desc="Master of time itself. Bends moments to his will.", icon="⏳"},
	{name="Tab Test", rarity="COMMON", desc="Test blessing added by Tab. Does nothing yet.", icon="🧪"},
}

local ownedKits = {Default=true}
local selectedKit = nil
local currentEquippedKit = player:GetAttribute("CurrentKit") or "Default"

local backdrop = mk("TextButton",{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=1,Parent=gui})
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local main = mk("Frame",{Name="Main",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(920,580),BackgroundColor3=C.White,BorderSizePixel=0,ZIndex=3,Parent=gui})
corner(main,18)
stroke(main,4,C.Sky)
local mainScale = mk("UIScale",{Scale=0.8,Parent=main})
mk("UISizeConstraint",{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1200,720),Parent=main})

local scaleTarget = Vide.source(0.8)
local scaleSp
Vide.root(function()
	scaleSp = Vide.spring(function() return scaleTarget() end, 0.45, 0.7)
	scaleTarget(0.8)
end)
RunService.Heartbeat:Connect(function()
	-- phone: shorter panel (the list scrolls), bigger text; 438 keeps the detail column whole (Tab)
	local fit, PH, PW = DP.panelFit(920, 580, 438)
	main.Size = UDim2.fromOffset(PW, PH)
	mainScale.Scale = scaleSp() * fit
	main.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(PH, fit, gui))
end)

local function hide()
	SoundManager:playSFX("Click",0.4)
	scaleTarget(0.8)
	task.delay(0.2, function() gui.Enabled=false end)
end

local header = mk("Frame",{Name="Header",Size=UDim2.new(1,0,0,56),BackgroundColor3=C.NavBar,BorderSizePixel=0,ZIndex=5,Parent=main})
corner(header,18)
mk("Frame",{Position=UDim2.new(0,0,1,-12),Size=UDim2.new(1,0,0,12),BackgroundColor3=C.NavBar,BorderSizePixel=0,ZIndex=5,Parent=header})
label(header,{Text="Blessings",Size=22,Pos=UDim2.fromOffset(18,0),Dim=UDim2.new(0.5,0,1,0),X=Enum.TextXAlignment.Left,Z=6})

local closeBtn = mk("TextButton",{Name="Close",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,0),Size=UDim2.fromOffset(30,30),BackgroundColor3=C.White,BorderSizePixel=0,Text="X",Font=Enum.Font.FredokaOne,TextSize=16,TextColor3=C.Navy,AutoButtonColor=false,ZIndex=7,Parent=header})
corner(closeBtn,8)
stroke(closeBtn,2,C.Sky)
closeBtn.MouseButton1Click:Connect(hide)
-- console (Tab, v11): DeviceLayout fires DP_Close when B is pressed, so B gets the same animated close as the X
gui:SetAttribute("DP_CloseHook", true)
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)

backdrop.MouseButton1Click:Connect(hide)

local body = mk("Frame",{Name="Body",Position=UDim2.fromOffset(14,66),Size=UDim2.new(1,-28,1,-78),BackgroundTransparency=1,ZIndex=5,Parent=main})
local leftPanel = mk("Frame",{Name="LeftPanel",Size=UDim2.new(0.56,-8,1,0),BackgroundColor3=C.Panel,BorderSizePixel=0,ZIndex=6,Parent=body})
corner(leftPanel,14)
stroke(leftPanel,2.5,C.Sky)
local scroll = mk("ScrollingFrame",{Name="KitScroll",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=C.Sky,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=7,Parent=leftPanel})
mk("UIPadding",{PaddingTop=UDim.new(0,10),PaddingBottom=UDim.new(0,12),PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),Parent=scroll})
mk("UIListLayout",{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder,Parent=scroll})

local rightPanel = mk("Frame",{Name="RightPanel",AnchorPoint=Vector2.new(1,0),Position=UDim2.fromScale(1,0),Size=UDim2.new(0.44,-8,1,0),BackgroundColor3=C.NavBar,BorderSizePixel=0,ClipsDescendants=true,ZIndex=6,Parent=body})
corner(rightPanel,14)
stroke(rightPanel,3,C.Sky)
grad(rightPanel,Color3.fromRGB(230,240,255),Color3.fromRGB(190,215,245),30)

local heroIcon = label(rightPanel,{Text="🛡️",Size=70,Pos=UDim2.new(0.5,0,0,28),Anchor=Vector2.new(0.5,0),Dim=UDim2.fromOffset(96,96),Z=8})
local heroName = label(rightPanel,{Text="DEFAULT",Size=26,Pos=UDim2.new(0.5,0,0,130),Anchor=Vector2.new(0.5,0),Dim=UDim2.new(0.9,0,0,36),Z=9})
local heroRarity = mk("TextLabel",{Name="HeroRarity",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,172),Size=UDim2.fromOffset(130,28),BackgroundColor3=RARITY_C.COMMON,BorderSizePixel=0,Font=Enum.Font.FredokaOne,Text="COMMON",TextColor3=C.White,TextSize=14,ZIndex=9,Parent=rightPanel})
corner(heroRarity,9)
stroke(heroRarity,2,C.Navy)
local heroDesc = label(rightPanel,{Text=kits[1].desc,Size=13,Color=C.Sub,Font=Enum.Font.FredokaOne,Pos=UDim2.new(0.5,0,0,212),Anchor=Vector2.new(0.5,0),Dim=UDim2.new(0.88,0,0,70),Wrap=true,Z=9,Y=Enum.TextYAlignment.Top})

local equipBtn = mk("TextButton",{Name="EquipBtn",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-18),Size=UDim2.new(0.88,0,0,52),BackgroundColor3=C.Green,BorderSizePixel=0,Text="",Font=Enum.Font.FredokaOne,TextSize=20,TextColor3=C.White,AutoButtonColor=false,ZIndex=9,Parent=rightPanel})
corner(equipBtn,12)
stroke(equipBtn,2.5,C.Navy)
grad(equipBtn,C.GreenHi,C.Green,90)
local equipLbl = label(equipBtn,{Text="EQUIP BLESSING",Size=18,Dim=UDim2.fromScale(1,1),Z=10,Color=C.White,Stroke=1.5})

local function updateDetail(kit)
	selectedKit=kit
	heroIcon.Text=kit.icon
	heroName.Text=kit.name:upper()
	heroRarity.Text=kit.rarity
	local rc=RARITY_C[kit.rarity] or RARITY_C.COMMON
	heroRarity.BackgroundColor3=rc
	heroDesc.Text=kit.desc
	local isOwned=ownedKits[kit.name]==true
	local isEquipped=currentEquippedKit==kit.name
	if not isOwned then
		equipBtn.BackgroundColor3=Color3.fromRGB(165,175,190)
		equipLbl.Text="🔒 LOCKED IN ROLLS"
	elseif isEquipped then
		equipBtn.BackgroundColor3=C.Blue
		equipLbl.Text="✓ EQUIPPED"
	else
		equipBtn.BackgroundColor3=C.Green
		equipLbl.Text="EQUIP BLESSING"
	end
	for _, g in ipairs(equipBtn:GetChildren()) do if g:IsA("UIGradient") then g:Destroy() end end
	grad(equipBtn, equipBtn.BackgroundColor3:Lerp(Color3.new(1,1,1),0.25), equipBtn.BackgroundColor3, 90)
	if kit.name=="Chronos" then
		heroName.TextColor3=C.Gold
		equipBtn.BackgroundColor3=C.Gold
		equipLbl.Text=isOwned and "✓ EQUIPPED" or "🔒 BATTLE PASS"
		for _, g in ipairs(equipBtn:GetChildren()) do if g:IsA("UIGradient") then g:Destroy() end end
		grad(equipBtn,C.GoldHi,C.Gold,90)
	else
		heroName.TextColor3=C.Navy
	end
end

equipBtn.MouseButton1Click:Connect(function()
	if not selectedKit then return end
	if not ownedKits[selectedKit.name] then SoundManager:playSFX("Click",0.5) return end
	if currentEquippedKit==selectedKit.name then return end
	local ev=ReplicatedStorage:FindFirstChild("SelectKit")
	if ev then ev:FireServer(selectedKit.name) SoundManager:playSFX("Equip",0.6) end
	currentEquippedKit=selectedKit.name
	updateDetail(selectedKit)
	populate()
end)

local function makeKitCard(kit, order)
	local isOwned=ownedKits[kit.name]==true
	local isEquipped=currentEquippedKit==kit.name
	local rc=RARITY_C[kit.rarity] or RARITY_C.COMMON
	local card=mk("TextButton",{Name="Card_"..kit.name,Size=UDim2.new(1,0,0,58),BackgroundColor3=isEquipped and C.CardHi or (isOwned and C.White or Color3.fromRGB(240,243,250)),BorderSizePixel=0,Text="",AutoButtonColor=false,LayoutOrder=order,ZIndex=8,Parent=scroll})
	corner(card,12)
	stroke(card,isEquipped and 3 or 2,isEquipped and C.Blue or C.Sky)
	local accent=mk("Frame",{Size=UDim2.new(0,6,1,-12),Position=UDim2.fromOffset(6,6),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=9,Parent=card})
	corner(accent,4)
	label(card,{Text=kit.icon,Size=26,Pos=UDim2.fromOffset(18,0),Dim=UDim2.new(0,44,1,0),Z=9})
	label(card,{Text=kit.name,Size=17,Pos=UDim2.fromOffset(66,8),Dim=UDim2.new(1,-170,0,22),X=Enum.TextXAlignment.Left,Z=9})
	label(card,{Text=kit.rarity..(isEquipped and "  •  EQUIPPED" or (isOwned and "  •  UNLOCKED" or "  •  LOCKED")),Size=11,Color=rc,Pos=UDim2.fromOffset(66,32),Dim=UDim2.new(1,-170,0,16),X=Enum.TextXAlignment.Left,Z=9})
	local pill=mk("Frame",{AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(88,30),BackgroundColor3=isEquipped and C.Blue or (isOwned and C.Green or Color3.fromRGB(178,186,202)),BorderSizePixel=0,ZIndex=9,Parent=card})
	corner(pill,9)
	grad(pill,pill.BackgroundColor3:Lerp(Color3.new(1,1,1),0.25),pill.BackgroundColor3,90)
	label(pill,{Text=isEquipped and "EQUIPPED" or (isOwned and "SELECT" or "LOCKED"),Size=11,Dim=UDim2.fromScale(1,1),Z=10,Color=C.White,Stroke=1.5})
	card.MouseButton1Click:Connect(function() SoundManager:playSFX("Click",0.4) updateDetail(kit) end)
end

function populate()
	for _, c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	for index, kit in ipairs(kits) do makeKitCard(kit, index) end
	if not selectedKit then
		local initial=kits[1]
		for _, k in ipairs(kits) do if k.name==currentEquippedKit then initial=k break end end
		updateDetail(initial)
	else
		updateDetail(selectedKit)
	end
end

local invEvent = ReplicatedStorage:WaitForChild("InventoryUpdate", 5)
if invEvent then
	invEvent.OnClientEvent:Connect(function(action,data)
		if action=="FullKitList" then
			ownedKits={Default=true}
			for kitName in pairs(data) do ownedKits[kitName]=true end
			populate()
		elseif action=="KitAdded" then
			ownedKits[data]=true
			populate()
		end
	end)
end
local requestEv = ReplicatedStorage:FindFirstChild("RequestInventory")
if requestEv then requestEv:FireServer() end
player:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	currentEquippedKit = player:GetAttribute("CurrentKit") or "Default"
	populate()
end)
populate()

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		populate()
		scaleTarget(1)
	end
end)
