-- ShopController v22 - full rebuild: premium header, owned state, glowing cards
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local TweenService = game:GetService('TweenService')
local MarketplaceService = game:GetService('MarketplaceService')
local SoundManager = require(ReplicatedStorage:WaitForChild('SoundManager', 5))
local shopRemote = ReplicatedStorage:WaitForChild('ShopPurchase', 5)
local UI = require(ReplicatedStorage:WaitForChild('GameUI', 10))
local ShopProducts = require(ReplicatedStorage:WaitForChild('ShopProducts', 10))
local Vide = require(ReplicatedStorage:WaitForChild('Vide'))
local ROBUX = ShopProducts.GamePasses
local DEV = ShopProducts.Products
local ROBUX_ICON='rbxassetid://104482518836699'
local SHOP_ICON='rbxassetid://114395480108146'
local CASH_ICON='rbxassetid://106254793390209'
local ROLL_ICON='rbxassetid://85069773014362'
local rgb=Color3.fromRGB
local P={Ink=rgb(38,32,74),Deep=rgb(24,18,48),Sub=rgb(150,158,196),BgTop=rgb(96,132,240),BgBot=rgb(150,110,228),White=rgb(255,255,255),CardBg=rgb(255,255,255),Line=rgb(214,224,244),Gold=rgb(250,190,60),GoldHi=rgb(255,226,150),Green=rgb(74,205,138),GreenHi=rgb(140,240,180),Blue=rgb(90,168,245),Purple=rgb(162,128,245),Orange=rgb(248,168,96),Pink=rgb(244,132,180),Red=rgb(238,96,110),RedHi=rgb(255,150,160)}
local player=Players.LocalPlayer
local gui=script.Parent
if not gui:IsA('ScreenGui') then return end
gui.Enabled=false gui.ResetOnSpawn=false gui.IgnoreGuiInset=true
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling gui.DisplayOrder=191
for _,c in ipairs(gui:GetChildren()) do if not (c:IsA('LocalScript') or c:IsA('Script')) then c:Destroy() end end
local function label(parent,props)
	local l=UI.new('TextLabel',{BackgroundTransparency=1,Font=Enum.Font.FredokaOne,Text=props.Text or '',TextColor3=props.Color or P.Ink,TextSize=props.Size or 14,Size=props.Dim or UDim2.fromScale(1,1),Position=props.Pos or UDim2.new(),AnchorPoint=props.Anchor or Vector2.zero,TextXAlignment=props.X or Enum.TextXAlignment.Center,TextYAlignment=props.Y or Enum.TextYAlignment.Center,TextWrapped=props.Wrap or false,TextScaled=props.Scaled or false,ZIndex=props.Z or 10,Parent=parent})
	if props.Max then UI.new('UITextSizeConstraint',{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then UI.textStroke(l,props.Stroke,props.StrokeColor or P.Ink) end
	return l
end
local function image(parent,asset,props)
	return UI.new('ImageLabel',{BackgroundTransparency=1,Image=asset,ImageColor3=props.Color or P.White,Size=props.Dim or UDim2.fromOffset(28,28),Position=props.Pos or UDim2.new(),AnchorPoint=props.Anchor or Vector2.zero,ScaleType=Enum.ScaleType.Fit,ZIndex=props.Z or 10,Parent=parent})
end
local function corner(p,r) return UI.new('UICorner',{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return UI.new('UIStroke',{Thickness=t or 2,Color=col or P.Line,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local backdrop=UI.new('TextButton',{Name='Backdrop',Size=UDim2.fromScale(1,1),BackgroundColor3=P.Deep,BackgroundTransparency=0.5,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=1,Parent=gui})
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local main=UI.new('Frame',{Name='Main',AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(980,660),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=gui})
UI.corner(main,30) UI.stroke(main,6,P.Ink)
local bg=UI.new('Frame',{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=main})
UI.corner(bg,24) UI.grad(bg,P.BgTop,P.BgBot,90)
local mainScale=UI.new('UIScale',{Scale=0.85,Parent=main})
UI.new('UISizeConstraint',{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1180,820),Parent=main})
local scaleTarget=Vide.source(0.85)
local scaleSp
Vide.root(function() scaleSp=Vide.spring(function() return scaleTarget() end,0.45,0.75) scaleTarget(0.85) end)
RunService.Heartbeat:Connect(function() local fit,PH,PW=DP.panelFit(980,660,340) main.Size=UDim2.fromOffset(PW,PH) mainScale.Scale=scaleSp()*fit main.Position=UDim2.new(0.5,0,0.5,DP.panelOffsetY(PH, fit, gui)) end) -- phone: shorter panel, bigger text (Tab)
local function hide() SoundManager:playSFX('Click',0.4) scaleTarget(0.85) task.delay(0.2,function() gui.Enabled=false end) end
backdrop.MouseButton1Click:Connect(hide)
local header=UI.new('Frame',{Name='Header',Size=UDim2.new(1,-28,0,96),Position=UDim2.fromOffset(14,14),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=main})
corner(header,20) UI.grad(header,P.Ink,rgb(60,40,110),90) stroke(header,3,rgb(90,70,150))
image(header,SHOP_ICON,{Dim=UDim2.fromOffset(64,64),Pos=UDim2.fromOffset(16,16),Z=9})
label(header,{Text='SHOP',Size=36,Color=P.White,Pos=UDim2.fromOffset(92,16),Dim=UDim2.fromOffset(400,40),X=Enum.TextXAlignment.Left,Z=8,Stroke=4})
label(header,{Text='passes - cash - rolls',Size=14,Color=P.GoldHi,Pos=UDim2.fromOffset(94,58),Dim=UDim2.fromOffset(400,20),X=Enum.TextXAlignment.Left,Z=8,Stroke=2})
local closeBtn=UI.new('TextButton',{Name='Close',Size=UDim2.fromOffset(46,46),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-16,0.5,0),BackgroundColor3=P.Red,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=12,Parent=header})
corner(closeBtn,12) stroke(closeBtn,3,P.Ink) UI.grad(closeBtn,P.RedHi,P.Red,90)
label(closeBtn,{Text='X',Size=22,Color=P.White,Dim=UDim2.fromScale(1,1),Z=15,Stroke=2})
UI.hover(closeBtn,1,1.08)
closeBtn.MouseButton1Click:Connect(hide)
-- console (Tab, v11): DeviceLayout fires DP_Close when B is pressed, so B gets the same animated close as the X
gui:SetAttribute("DP_CloseHook", true)
gui:GetAttributeChangedSignal("DP_Close"):Connect(hide)

local pills=UI.new('Frame',{Name='Pills',AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-72,0.5,0),Size=UDim2.fromOffset(280,50),BackgroundTransparency=1,ZIndex=9,Parent=header})
UI.new('UIListLayout',{FillDirection=Enum.FillDirection.Horizontal,HorizontalAlignment=Enum.HorizontalAlignment.Right,VerticalAlignment=Enum.VerticalAlignment.Center,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,10),Parent=pills})
local function currencyPill(order,icon,txt)
	local pill=UI.new('Frame',{Size=UDim2.fromOffset(132,48),BackgroundColor3=P.White,BorderSizePixel=0,LayoutOrder=order,ZIndex=10,Parent=pills})
	corner(pill,12) stroke(pill,2.5,P.Ink)
	image(pill,icon,{Dim=UDim2.fromOffset(28,28),Pos=UDim2.fromOffset(9,10),Z=12})
	return label(pill,{Text=txt,Size=20,Color=P.Ink,Pos=UDim2.fromOffset(42,0),Dim=UDim2.new(1,-50,1,0),X=Enum.TextXAlignment.Left,Z=12})
end
local cashText=currencyPill(1,CASH_ICON,'0')
local rollsText=currencyPill(2,ROLL_ICON,'0')
local scroll=UI.new('ScrollingFrame',{Name='Products',Position=UDim2.fromOffset(20,122),Size=UDim2.new(1,-40,1,-136),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=6,ScrollBarImageColor3=P.Line,ScrollBarImageTransparency=0.2,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=6,Parent=main})
UI.new('UIListLayout',{FillDirection=Enum.FillDirection.Vertical,SortOrder=Enum.SortOrder.LayoutOrder,Padding=UDim.new(0,14),Parent=scroll})
UI.new('UIPadding',{PaddingTop=UDim.new(0,4),PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8),PaddingBottom=UDim.new(0,18),Parent=scroll})
local function headerRow(title,order)
	local row=UI.new('Frame',{Size=UDim2.new(1,0,0,40),BackgroundTransparency=1,LayoutOrder=order,ZIndex=9,Parent=scroll})
	label(row,{Text=title,Size=26,Color=P.White,Dim=UDim2.fromScale(1,1),Stroke=5})
	local line=UI.new('Frame',{Size=UDim2.new(0.18,0,0,3),AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,2),BackgroundColor3=P.Gold,BorderSizePixel=0,ZIndex=9,Parent=row})
	corner(line,2)
end
local ownedAttr=function(id) return player:GetAttribute('Pass_'..id)==true end
local function priceBtn(parent,props)
	local b=UI.new('TextButton',{Size=props.dim,Position=props.pos,BackgroundColor3=props.color,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=12,Parent=parent})
	corner(b,12) stroke(b,3,P.Ink)
	if props.grad then UI.grad(b,props.grad[1],props.grad[2],90) end
	if props.icon then image(b,props.icon,{Dim=UDim2.fromOffset(22,22),Pos=UDim2.fromOffset(12,(props.dim.Y.Offset-22)/2),Z=14}) end
	label(b,{Text=props.text,Size=18,Color=P.White,Pos=UDim2.fromOffset(props.icon and 40 or 0,0),Dim=UDim2.new(1,props.icon and -46 or 0,1,0),X=props.icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center,Z=14,Stroke=3})
	UI.hover(b,1,1.04)
	return b
end
local PASSES={
	{id='VIPPass',name='VIP PASS',desc='+50% Coins, Golden Tag & Crown!',emoji='👑',cashPrice=1000,color=P.Gold,robux=ROBUX.VIPPass},
	{id='DoubleCoins',name='2X COINS',desc='Permanently double all coin earnings!',emoji='💰',cashPrice=800,color=P.Pink,robux=ROBUX.DoubleCoins},
	{id='SuperLuck',name='SUPER LUCK',desc='Permanent +50% Mythic & Celestial rolls!',emoji='🍀',cashPrice=1200,color=P.Purple,robux=ROBUX.SuperLuck},
	{id='FastRoll',name='FAST ROLL',desc='Unlock FAST ROLL & AUTO ROLL!',emoji='⚡',cashPrice=900,color=P.Blue,robux=ROBUX.FastRoll},
}
headerRow('Permanent Passes',1)
local passGrid=UI.new('Frame',{Name='PassGrid',Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=2,ZIndex=8,Parent=scroll})
UI.new('UIGridLayout',{CellSize=UDim2.new(0.235,-12,0,300),CellPadding=UDim2.new(0.02,0,0,16),SortOrder=Enum.SortOrder.LayoutOrder,Parent=passGrid})
local passCards={}
for i,d in ipairs(PASSES) do
	local card=UI.new('Frame',{Name='Pass'..i,Size=UDim2.new(),BackgroundColor3=P.CardBg,BorderSizePixel=0,ZIndex=8,Parent=passGrid})
	card.LayoutOrder=i
	corner(card,18) stroke(card,2.5,P.Ink)
	local band=UI.new('Frame',{Size=UDim2.new(1,0,0,74),BackgroundColor3=d.color,BorderSizePixel=0,ZIndex=9,Parent=card})
	corner(band,18) UI.grad(band,d.color:Lerp(P.White,0.15),d.color:Lerp(P.Ink,0.15),90)
	local bandFix=UI.new('Frame',{Size=UDim2.new(1,0,0.5,0),Position=UDim2.new(0,0,1,0),BackgroundColor3=d.color,BorderSizePixel=0,ZIndex=9,Parent=band})
	label(band,{Text=d.emoji,Size=32,Dim=UDim2.fromScale(1,1),Z=11,Stroke=3})
	label(card,{Text=d.name,Size=20,Color=P.Ink,Pos=UDim2.fromOffset(0,84),Dim=UDim2.new(1,0,0,26),Z=11})
	label(card,{Text=d.desc,Size=11,Color=P.Sub,Pos=UDim2.fromOffset(14,112),Dim=UDim2.new(1,-28,0,46),Y=Enum.TextYAlignment.Top,Wrap=true,Z=11})
	local row=UI.new('Frame',{Position=UDim2.new(0,0,1,-62),Size=UDim2.new(1,0,0,54),BackgroundTransparency=1,ZIndex=11,Parent=card})
	local cashBtn=priceBtn(row,{dim=UDim2.new(0.5,-16,0,54),pos=UDim2.new(0,10,0,0),color=P.Green,grad={P.GreenHi,P.Green},icon=CASH_ICON,text=tostring(d.cashPrice)})
	cashBtn.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) if shopRemote then shopRemote:FireServer(d.id) end end)
	local robuxBtn=priceBtn(row,{dim=UDim2.new(0.5,-16,0,54),pos=UDim2.new(0.5,4,0,0),color=P.Ink,icon=ROBUX_ICON,text=tostring(d.robux.price)})
	robuxBtn.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) if d.robux.gamepassId>0 then pcall(function() MarketplaceService:PromptGamePassPurchase(player,d.robux.gamepassId) end) end end)
	local ownedOverlay=UI.new('Frame',{Name='Owned',Size=UDim2.fromScale(1,1),BackgroundColor3=P.Green,BorderSizePixel=0,ZIndex=20,Visible=false,Parent=card})
	corner(ownedOverlay,18)
	label(ownedOverlay,{Text='OWNED',Size=22,Color=P.White,Dim=UDim2.fromScale(1,1),Z=21,Stroke=4})
	passCards[i]={def=d,card=card,overlay=ownedOverlay}
end
local function packSection(title,order,defs,iconAsset,tint)
	headerRow(title,order)
	local grid=UI.new('Frame',{Name=title..'Grid',Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1,LayoutOrder=order+1,ZIndex=8,Parent=scroll})
	UI.new('UIGridLayout',{CellSize=UDim2.new(0.235,-10,0,182),CellPadding=UDim2.new(0.02,0,0,14),SortOrder=Enum.SortOrder.LayoutOrder,Parent=grid})
	for i,p in ipairs(defs) do
		local tile=UI.new('TextButton',{Name='Tile'..i,Size=UDim2.new(),BackgroundColor3=P.CardBg,BorderSizePixel=0,Text='',AutoButtonColor=false,ZIndex=8,Parent=grid})
		tile.LayoutOrder=i
		corner(tile,16) stroke(tile,2.5,P.Ink)
		tile.BackgroundColor3=tint:Lerp(P.White,0.88) local top=UI.new('Frame',{Size=UDim2.new(1,0,0.42,0),BackgroundColor3=tint,BorderSizePixel=0,ZIndex=9,Parent=tile})
		corner(top,16) UI.grad(top,tint:Lerp(P.White,0.15),tint:Lerp(P.Ink,0.15),90)
		local fix=UI.new('Frame',{Size=UDim2.new(1,0,0.5,0),Position=UDim2.new(0,0,1,0),BackgroundColor3=tint,BorderSizePixel=0,ZIndex=9,Parent=top})
		image(tile,iconAsset,{Dim=UDim2.fromOffset(40,40),Pos=UDim2.fromOffset(0,10),Anchor=Vector2.new(0.5,0),Z=13})
		label(tile,{Text='+'..p.amount,Size=24,Color=P.White,Pos=UDim2.fromOffset(0,10),Dim=UDim2.new(1,0,0,40),Z=14,Stroke=3})
		local row=UI.new('Frame',{AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,1,-48),Size=UDim2.fromOffset(140,36),BackgroundColor3=P.Ink,BorderSizePixel=0,ZIndex=14,Parent=tile})
		corner(row,10) UI.grad(row,rgb(60,46,100),P.Ink,90)
		image(row,ROBUX_ICON,{Dim=UDim2.fromOffset(20,20),Pos=UDim2.fromOffset(10,8),Z=15})
		label(row,{Text=tostring(p.price),Size=17,Color=P.White,Pos=UDim2.fromOffset(38,0),Dim=UDim2.new(1,-44,1,0),X=Enum.TextXAlignment.Left,Z=15})
		UI.hover(tile,1,1.04)
		tile.MouseButton1Click:Connect(function() SoundManager:playSFX('Click',0.5) if p.productId>0 then pcall(function() MarketplaceService:PromptProductPurchase(player,p.productId) end) end end)
	end
end
local CASH_PACKS={
	{amount='500',price=DEV.Cash500.price,productId=DEV.Cash500.productId},
	{amount='2,000',price=DEV.Cash2000.price,productId=DEV.Cash2000.productId},
	{amount='5,000',price=DEV.Cash5000.price,productId=DEV.Cash5000.productId},
	{amount='15,000',price=DEV.Cash15000.price,productId=DEV.Cash15000.productId},
}
local ROLL_PACKS={
	{amount='25',price=DEV.Rolls25.price,productId=DEV.Rolls25.productId},
	{amount='100',price=DEV.Rolls100.price,productId=DEV.Rolls100.productId},
	{amount='250',price=DEV.Rolls250.price,productId=DEV.Rolls250.productId},
	{amount='600',price=DEV.Rolls600.price,productId=DEV.Rolls600.productId},
}
packSection('Cash Packs',3,CASH_PACKS,CASH_ICON,P.Green)
packSection('Roll Packs',5,ROLL_PACKS,ROLL_ICON,P.Orange)
local function refreshOwned()
	for _,entry in ipairs(passCards) do entry.overlay.Visible=ownedAttr(entry.def.id) end
end
for _,entry in ipairs(passCards) do
	player:GetAttributeChangedSignal('Pass_'..entry.def.id):Connect(refreshOwned)
end
refreshOwned()
local toast=UI.new('Frame',{Name='Toast',Size=UDim2.fromOffset(360,56),AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-24),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=60,Parent=main})
corner(toast,14) stroke(toast,2.5,P.Ink)
toast.Visible=false
local toastLabel=label(toast,{Text='',Size=18,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=61})
local token=0
local function showToast(text,col)
	token=token+1 local my=token
	toastLabel.Text=text toastLabel.TextColor3=col or P.Ink
	toast.Visible=true
	task.delay(2.2,function() if my==token then toast.Visible=false end end)
end
if shopRemote then
	shopRemote.OnClientEvent:Connect(function(status,id,nm)
		if status=='PurchaseSuccess' then showToast('Purchased '..tostring(nm or id)..'!',P.Green) refreshOwned()
		elseif status=='InsufficientFunds' then showToast('Not enough cash!',P.Red) end
	end)
end
local function updateCurrency()
	local ls=player:FindFirstChild('leaderstats')
	local v=ls and (ls:FindFirstChild('Coins') or ls:FindFirstChild('Cash'))
	if v then cashText.Text=string.format('%d',v.Value) end
	rollsText.Text=string.format('%d',player:GetAttribute('Rolls') or 0)
end
task.spawn(function()
	local ls=player:WaitForChild('leaderstats',10)
	local v=ls and (ls:FindFirstChild('Coins') or ls:FindFirstChild('Cash'))
	if v then v.Changed:Connect(updateCurrency) end
	player:GetAttributeChangedSignal('Rolls'):Connect(updateCurrency)
	updateCurrency()
end)
gui:GetPropertyChangedSignal('Enabled'):Connect(function() if gui.Enabled then updateCurrency() refreshOwned() scaleTarget(1) end end)
