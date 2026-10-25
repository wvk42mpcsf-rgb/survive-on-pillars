-- BattlePassUI v3 — built on the GameUI design system (bold, depth, gloss, shine)
--__UIWRAP__
local __ok, __err = pcall(function()
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Vide = require(RS:WaitForChild("Vide"))
local UI = require(RS:WaitForChild("GameUI", 10))
local C = UI.C

--===== RESTRAINED, HARMONIOUS PALETTE =====
local rgb = Color3.fromRGB
local P = {
	Ink     = rgb(38, 32, 74),
	Sub     = rgb(142, 152, 190),
	BgTop   = rgb(92, 128, 232),
	BgBot   = rgb(146, 114, 226),
	White   = rgb(255, 255, 255),
	Panel   = rgb(250, 251, 255),
	CardBg  = rgb(255, 255, 255),
	Line    = rgb(214, 224, 244),
	LockBg  = rgb(240, 243, 250),
	Track   = rgb(232, 238, 250),
	Gold    = rgb(250, 190, 60),
	GoldSoft= rgb(255, 226, 150),
	Green   = rgb(74, 205, 138),
	GreenHi = rgb(140, 240, 180),
	Blue    = rgb(90, 168, 245),
	Purple  = rgb(162, 128, 245),
	Orange  = rgb(248, 168, 96),
	Pink    = rgb(244, 132, 180),
}

local pl = Players.LocalPlayer
local sc = pl:FindFirstChildOfClass("PlayerGui") and pl.PlayerGui:WaitForChild("BattlePassUI", 10)
if not sc then sc = game:GetService("StarterGui"):WaitForChild("BattlePassUI") end
if not sc:IsA("ScreenGui") then return end
sc.ResetOnSpawn = false
sc.IgnoreGuiInset = true
sc.DisplayOrder = 193
sc.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sc.Enabled = false
for _, c in ipairs(sc:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script")) then c:Destroy() end
end

local BPData = require(RS:WaitForChild("BattlePassData", 10))
local XPL = BPData.XP_PER_LEVEL
local TIERS = BPData.TIERS

local REWARDS = {}
for i = 1, TIERS do
	REWARDS[i] = { prem = BPData.Premium[i], free = BPData.Free[i] or nil }
end

-- reward accent color (used ONLY as a small badge, never a full-card fill)
local function rewardColor(r)
	if r.type=="kit" then
		local m = { COMMON=P.Sub, RARE=P.Blue, EPIC=P.Purple, LEGENDARY=P.Gold, MYTHICAL=P.Pink, CELESTIAL=P.Orange }
		return m[r.rarity or "RARE"] or P.Blue
	end
	if r.type=="potion" then return P.Purple end
	if r.type=="rolls" then return P.Orange end
	if r.type=="cash" then return P.Green end
	return P.Blue
end
local function rewardEmoji(r)
	if r.type=="cash" then return "💰" end
	if r.type=="rolls" then return "🎲" end
	if r.type=="potion" then return "🧪" end
	if r.type=="kit" then return r.kit=="Chronos" and "⏳" or "⭐" end
	return "🎁"
end
local function corner(p,r) return UI.new("UICorner",{CornerRadius=UDim.new(0,r or 12),Parent=p}) end
local function stroke(p,t,col) return UI.new("UIStroke",{Thickness=t or 2,Color=col or P.Line,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,LineJoinMode=Enum.LineJoinMode.Round,Parent=p}) end
local function label(parent, props)
	local l = UI.new("TextLabel", {
		BackgroundTransparency=1, Font=Enum.Font.FredokaOne, Text=props.Text or "",
		TextColor3=props.Color or P.Ink, TextSize=props.Size or 14,
		Size=props.Dim or UDim2.fromScale(1,1), Position=props.Pos or UDim2.new(),
		AnchorPoint=props.Anchor or Vector2.zero, TextXAlignment=props.X or Enum.TextXAlignment.Center,
		TextYAlignment=props.Y or Enum.TextYAlignment.Center, TextWrapped=props.Wrap or false,
		TextScaled=props.Scaled or false, ZIndex=props.Z or 10, Parent=parent,
	})
	if props.Max then UI.new("UITextSizeConstraint",{MaxTextSize=props.Max,MinTextSize=props.Min or 8,Parent=l}) end
	if props.Stroke then UI.textStroke(l, props.Stroke, P.Ink) end
	return l
end

-- window
local backdrop = UI.new("TextButton",{Name="Backdrop",Size=UDim2.fromScale(1,1),BackgroundColor3=P.Ink,BackgroundTransparency=0.55,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=1,Parent=sc})
local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) -- device fit (Tab)
local win = UI.new("Frame",{Name="Main",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(1180,660),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=sc})
UI.corner(win,28); UI.stroke(win,6,P.Ink)
local bg = UI.new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=3,Parent=win})
UI.corner(bg,22); UI.grad(bg,P.BgTop,P.BgBot,90)
local winScale = UI.new("UIScale",{Scale=0.85,Parent=win})
UI.new("UISizeConstraint",{MinSize=Vector2.new(0,0),MaxSize=Vector2.new(1320,780),Parent=win})
local scaleTarget = Vide.source(0.85)
local scaleSp
Vide.root(function() scaleSp = Vide.spring(function() return scaleTarget() end,0.45,0.75); scaleTarget(0.85) end)
-- LW x LH = the current layout's design size (1180x660 everywhere except the phone layout, see applyLayout)
local LW, LH = 1180, 660
local BADGE, BADGE_EMOJI = 150, 76
RunService.Heartbeat:Connect(function() local fit = DP.panelFactor(LW, LH); winScale.Scale = scaleSp() * fit; win.Position = UDim2.new(0.5, 0, 0.5, DP.panelOffsetY(LH, fit, sc)) end)
local function closeUI()
	local sm=RS:FindFirstChild("SoundManager"); if sm then pcall(function() require(sm):playSFX("Click",0.4) end) end
	scaleTarget(0.85); task.delay(0.2,function() sc.Enabled=false end)
end
backdrop.MouseButton1Click:Connect(closeUI)

local titleLbl = label(win,{Text="Battle Pass",Size=40,Color=P.White,Pos=UDim2.fromOffset(30,14),Dim=UDim2.new(0.6,0,0,46),X=Enum.TextXAlignment.Left,Stroke=5})
local closeBtn = UI.new("TextButton",{Name="Close",Size=UDim2.fromOffset(48,48),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-20,0,20),BackgroundColor3=P.White,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=12,Parent=win})
corner(closeBtn,14); stroke(closeBtn,3,P.Line)
label(closeBtn,{Text="X",Size=24,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=15})
UI.hover(closeBtn,1,1.08)
closeBtn.MouseButton1Click:Connect(closeUI)
-- console (Tab, v11): B on a gamepad closes like the X
sc:SetAttribute("DP_CloseHook", true)
sc:GetAttributeChangedSignal("DP_Close"):Connect(closeUI)


-- top row (white cards, soft)
local top = UI.new("Frame",{Position=UDim2.fromOffset(24,72),Size=UDim2.new(1,-48,0,120),BackgroundTransparency=1,ZIndex=5,Parent=win})
local season = UI.new("Frame",{Size=UDim2.fromOffset(340,120),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=6,Parent=top})
corner(season,16); stroke(season,2,P.Line)
local seasonLbl = label(season,{Text="Season 9",Size=26,Color=P.Ink,Pos=UDim2.fromOffset(18,12),Dim=UDim2.new(1,-36,0,30),X=Enum.TextXAlignment.Left})
local remainLbl = label(season,{Text="6 weeks 2 days remaining",Size=13,Color=P.Sub,Pos=UDim2.fromOffset(18,42),Dim=UDim2.new(1,-36,0,18),X=Enum.TextXAlignment.Left})
local xpTrack = UI.new("Frame",{Position=UDim2.fromOffset(18,72),Size=UDim2.new(1,-36,0,30),BackgroundColor3=P.LockBg,BorderSizePixel=0,ZIndex=7,Parent=season})
corner(xpTrack,10)
local xpFill = UI.new("Frame",{Name="Fill",Size=UDim2.fromScale(0,1),BackgroundColor3=P.Green,BorderSizePixel=0,ZIndex=8,Parent=xpTrack})
corner(xpFill,10); UI.grad(xpFill,P.GoldSoft,P.Gold,0)
local xpFillTarget = Vide.source(0)
local xpFillSp
Vide.root(function() xpFillSp = Vide.spring(function() return xpFillTarget() end,0.45,0.8) end)
RunService.Heartbeat:Connect(function() xpFill.Size = UDim2.fromScale(xpFillSp(),1) end)
local xpLbl = label(xpTrack,{Text="Lv. 1  ·  500 / 3000",Size=14,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=9})

local descLbl = label(top,{Text="5 Blessings, 3 Kill Effects, 4 Lobby Gadgets,\n25 Images, 14 Titles!",Size=16,Color=P.White,Pos=UDim2.fromOffset(364,10),Dim=UDim2.fromOffset(320,100),X=Enum.TextXAlignment.Left,Y=Enum.TextYAlignment.Top,Wrap=true,Z=7,Stroke=3})

local btnCol = UI.new("Frame",{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.fromOffset(340,120),BackgroundTransparency=1,ZIndex=6,Parent=top})
local buyBtn = UI.new("TextButton",{Name="BuyBP",Size=UDim2.fromOffset(340,54),Position=UDim2.fromOffset(0,4),BackgroundColor3=P.Green,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=7,Parent=btnCol})
corner(buyBtn,14); stroke(buyBtn,3,P.Ink); UI.grad(buyBtn,P.Green,P.Green:Lerp(P.Ink,0.25),90)
local buyLbl = label(buyBtn,{Text="BUY BATTLE PASS",Size=20,Color=P.White,Dim=UDim2.fromScale(1,1),Z=14,Stroke=3})
UI.hover(buyBtn,1,1.03)
local giftBtn = UI.new("TextButton",{Name="GiftBP",Size=UDim2.fromOffset(340,54),Position=UDim2.fromOffset(0,64),BackgroundColor3=P.Gold,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=7,Parent=btnCol})
corner(giftBtn,14); stroke(giftBtn,3,P.Ink); UI.grad(giftBtn,P.GoldSoft,P.Gold,90)
local giftLbl = label(giftBtn,{Text="GIFT BATTLE PASS",Size=20,Color=P.Ink,Dim=UDim2.fromScale(1,1),Z=14})
UI.hover(giftBtn,1,1.03)

-- body
local body = UI.new("Frame",{Position=UDim2.fromOffset(24,204),Size=UDim2.new(1,-48,1,-224),BackgroundTransparency=1,ZIndex=5,Parent=win})
local trackPanel = UI.new("Frame",{Size=UDim2.new(1,-352,1,0),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=body})
corner(trackPanel,18); stroke(trackPanel,2,P.Line)
local side = UI.new("Frame",{Size=UDim2.new(0,56,1,0),BackgroundColor3=P.Panel,BorderSizePixel=0,ZIndex=6,Parent=trackPanel})
corner(side,18); stroke(side,2,P.Line)
local freeSideLbl = label(side,{Text="FREE\nPASS",Size=13,Color=P.Sub,Pos=UDim2.fromOffset(0,80),Dim=UDim2.new(1,0,0,60)})
local premSideLbl = label(side,{Text="BATTLE\nPASS",Size=13,Color=P.Gold,Pos=UDim2.fromOffset(0,310),Dim=UDim2.new(1,0,0,60)})
local scroll = UI.new("ScrollingFrame",{Name="TierScroll",Position=UDim2.fromOffset(64,12),Size=UDim2.new(1,-76,1,-24),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=5,ScrollBarImageColor3=P.Line,ScrollBarImageTransparency=0.2,ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.fromOffset(TIERS*120+16,0),ZIndex=6,Parent=trackPanel})

local preview = UI.new("Frame",{Name="Preview",Size=UDim2.new(0,328,1,0),AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=5,Parent=body})
corner(preview,18); stroke(preview,2,P.Line)
local prevArt = UI.new("Frame",{Name="Art",Position=UDim2.fromOffset(16,16),Size=UDim2.new(1,-32,0,296),BackgroundColor3=P.Panel,BorderSizePixel=0,ClipsDescendants=true,ZIndex=7,Parent=preview})
corner(prevArt,14); stroke(prevArt,2,P.Line)
local prevName = label(preview,{Text="Select a reward",Size=24,Color=P.Ink,Pos=UDim2.fromOffset(18,318),Dim=UDim2.new(1,-36,0,30),X=Enum.TextXAlignment.Left,Z=7})
local prevSub = label(preview,{Text="Click any tier card to preview",Size=14,Color=P.Sub,Pos=UDim2.fromOffset(18,348),Dim=UDim2.new(1,-36,0,60),X=Enum.TextXAlignment.Left,Y=Enum.TextYAlignment.Top,Wrap=true,Z=7})
local claimBtn = UI.new("TextButton",{Name="ClaimBtn",Size=UDim2.new(1,-32,0,54),AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-16),BackgroundColor3=P.Green,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=8,Parent=preview})
corner(claimBtn,14); stroke(claimBtn,3,P.Ink); UI.grad(claimBtn,P.Green,P.Green:Lerp(P.Ink,0.25),90)
local claimLbl = label(claimBtn,{Text="CLAIM",Size=19,Color=P.White,Dim=UDim2.fromScale(1,1),Z=14,Stroke=3})
UI.hover(claimBtn,1,1.03)

-- tiers
local tiles, chips, selected, claimConn = {}, {}, nil, nil
local cols = {}
local function playerLevel() local xp=pl:GetAttribute("BattlePassXP") or 0; return math.floor(xp/XPL)+1, xp end
local function claimState(track, lv)
	local r = REWARDS[lv] and (track=="Premium" and REWARDS[lv].prem or REWARDS[lv].free)
	if not r then return "empty" end
	if pl:GetAttribute("BP_"..track.."Claimed_"..lv) then return "claimed" end
	local lvl = playerLevel()
	if lvl >= lv and (track=="Free" or pl:GetAttribute("BattlePassPremium")) then return "claimable" end
	return "locked"
end
local function clearArt()
	for _, c in ipairs(prevArt:GetChildren()) do
		if c:IsA("TextLabel") or c:IsA("UIGradient") or c:IsA("Frame") then c:Destroy() end
	end
end
local function setClaimVisual(state, track, lv)
	if claimConn then claimConn:Disconnect() claimConn=nil end
	if state=="claimable" then claimLbl.Text="CLAIM REWARD"
	elseif state=="claimed" then claimLbl.Text="CLAIMED"
	elseif track=="Premium" and not pl:GetAttribute("BattlePassPremium") then claimLbl.Text = (lv==TIERS) and "UNLOCK CHRONOS" or "PURCHASE BATTLE PASS"
	else claimLbl.Text="LOCKED" end
end
local function selectReward(track, lv)
	local r = REWARDS[lv] and (track=="Premium" and REWARDS[lv].prem or REWARDS[lv].free)
	if selected and selected.stroke then selected.stroke.Color = P.Line; selected.stroke.Thickness = 2 end
	for _,t in ipairs(tiles) do if t.track==track and t.lv==lv then selected=t; if t.stroke then t.stroke.Color=P.Gold; t.stroke.Thickness=3 end break end end
	clearArt()
	if not r then
		prevName.Text="Empty Slot"; prevSub.Text="No free reward on Tier "..lv.."."
		setClaimVisual("empty",track,lv); label(prevArt,{Text="—",Size=40,Color=P.Sub,Dim=UDim2.fromScale(1,1),Z=8}); return
	end
	local rc = rewardColor(r)
	-- soft tinted art area + accent badge
	local tint = UI.new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=P.White,BorderSizePixel=0,ZIndex=7,Parent=prevArt})
	corner(tint,14); UI.grad(tint, rc:Lerp(P.White,0.82), rc:Lerp(P.White,0.62), 90)
	local badge = UI.new("Frame",{Size=UDim2.fromOffset(BADGE,BADGE),AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=9,Parent=prevArt})
	corner(badge,24); stroke(badge,3,rc:Lerp(P.Ink,0.25))
	UI.grad(badge, rc:Lerp(P.White,0.12), rc:Lerp(P.Ink,0.22), 90)
	label(badge,{Text=rewardEmoji(r),Size=BADGE_EMOJI,Dim=UDim2.fromScale(1,1),Z=10})
	local bs = UI.new("UIScale",{Scale=0.6,Parent=badge})
	TS:Create(bs, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	prevName.Text = r.name or "Reward"; prevName.TextColor3=P.Ink
	if r.type=="kit" and r.kit=="Chronos" then prevName.Text="CHRONOS"; prevName.TextColor3=P.Gold end
	prevSub.Text = (r.type=="kit" and ((r.rarity or "RARE").." Blessing") or "Reward").."\nRequires Level "..lv..(track=="Premium" and "\nRequires Battle Pass" or "")
	setClaimVisual(claimState(track,lv),track,lv)
	claimConn = claimBtn.MouseButton1Click:Connect(function()
		local now = claimState(track,lv)
		if now=="claimable" and r then
			-- server validates + grants; it sets the claimed flag itself
			local ev=RS:FindFirstChild("BattlePassClaim"); if ev then ev:FireServer(track, lv) end
			local sm=RS:FindFirstChild("SoundManager"); if sm then pcall(function() require(sm):playSFX("Claim",0.5) end) end
			task.delay(0.2, function() selectReward(track,lv) end)
		elseif track=="Premium" and not pl:GetAttribute("BattlePassPremium") then
			-- purchase is server-authoritative; never set premium on the client
			local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
		end
	end)
end
local chipCols = { P.Pink, P.Purple, P.Blue, P.Gold, P.Orange }
for i = 1, TIERS do
	local col = UI.new("Frame",{Name="Tier"..i,Position=UDim2.fromOffset((i-1)*120+6,0),Size=UDim2.fromOffset(112,430),BackgroundTransparency=1,ZIndex=7,Parent=scroll})
	table.insert(cols, col)
	local chip = UI.new("Frame",{Size=UDim2.new(1,0,0,34),BackgroundColor3=chipCols[((i-1)%#chipCols)+1],BorderSizePixel=0,ZIndex=8,Parent=col})
	corner(chip,10)
	UI.grad(chip, chipCols[((i-1)%#chipCols)+1]:Lerp(P.White,0.05), chipCols[((i-1)%#chipCols)+1]:Lerp(P.Ink,0.18), 90)
	label(chip,{Text=tostring(i),Size=18,Color=P.White,Dim=UDim2.fromScale(1,1),Z=12,Stroke=3})
	local function card(y, r)
		local btn = UI.new("TextButton",{Size=UDim2.fromOffset(112,182),Position=UDim2.fromOffset(0,y),BackgroundColor3=P.CardBg,BorderSizePixel=0,Text="",AutoButtonColor=false,ZIndex=8,Parent=col})
		corner(btn,14)
		local st = stroke(btn,2,P.Line)
		local cScale = UI.new("UIScale",{Scale=1,Parent=btn})
		if r then
			local rc = rewardColor(r)
			-- colored accent badge only
			local badge = UI.new("Frame",{Size=UDim2.fromOffset(58,58),AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,16),BackgroundColor3=rc,BorderSizePixel=0,ZIndex=10,Parent=btn})
			corner(badge,16); UI.grad(badge, rc:Lerp(P.White,0.12), rc:Lerp(P.Ink,0.18), 90)
			label(badge,{Text=rewardEmoji(r),Size=32,Dim=UDim2.fromScale(1,1),Z=11})
			label(btn,{Text=r.name or "Reward",Size=12,Color=P.Ink,Pos=UDim2.new(0,6,1,-42),Dim=UDim2.new(1,-12,0,36),Wrap=true,Z=12,Scaled=true,Max=12,Min=8})
		else
			btn.BackgroundColor3 = P.LockBg
			label(btn,{Text="🔒",Size=28,Pos=UDim2.fromScale(0.5,0.42),Anchor=Vector2.new(0.5,0.5),Dim=UDim2.fromOffset(40,40),Z=10})
		end
		UI.hover(btn, 1, 1.03)
		return btn, st, cScale
	end
	local freeCard, freeStroke, freeScale = card(44, REWARDS[i].free)
	local premCard, premStroke, premScale = card(238, REWARDS[i].prem)
	table.insert(tiles, {track="Free", lv=i, stroke=freeStroke, card=freeCard, scale=freeScale})
	table.insert(tiles, {track="Premium", lv=i, stroke=premStroke, card=premCard, scale=premScale})
	table.insert(chips, chip)
	freeCard.MouseButton1Click:Connect(function() selectReward("Free", i) end)
	premCard.MouseButton1Click:Connect(function() selectReward("Premium", i) end)
end

-- ===== LIFE: pulses, chip progress, entrance stagger =====
local pulseConns = {}
local function setPulse(entry, on)
	if on and not pulseConns[entry] then
		if entry.stroke then
			pulseConns[entry] = RunService.Heartbeat:Connect(function()
				local a = (math.sin(os.clock() * 4.5) + 1) * 0.5
				entry.stroke.Color = P.Line:Lerp(P.GoldSoft, a)
				entry.stroke.Thickness = 2 + a * 1.6
			end)
		end
	elseif not on and pulseConns[entry] then
		pulseConns[entry]:Disconnect(); pulseConns[entry] = nil
		if entry.stroke then entry.stroke.Color = P.Line; entry.stroke.Thickness = 2 end
	end
end
local function entranceStagger()
	for idx, entry in ipairs(tiles) do
		local sc2 = entry.scale
		if sc2 then
			sc2.Scale = 0.6
			task.delay((idx - 1) * 0.012, function()
				TS:Create(sc2, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			end)
		end
	end
end

local function refreshStats()
	local lvl, xp = playerLevel()
	xpLbl.Text = "Lv. "..lvl.."  ·  "..(xp % XPL).." / "..XPL
	xpFillTarget(math.clamp((xp % XPL)/XPL, 0, 1))
	if pl:GetAttribute("BattlePassPremium") then buyLbl.Text="OWNED"; buyBtn.BackgroundColor3=P.Blue
	else buyLbl.Text="BUY BATTLE PASS"; buyBtn.BackgroundColor3=P.Green end
	for i, chip in ipairs(chips) do
		local base = chipCols[((i-1)%#chipCols)+1]
		local c = (lvl >= i) and base or base:Lerp(P.Track, 0.6)
		chip.BackgroundColor3 = c
		local g = chip:FindFirstChildOfClass("UIGradient")
		if g then g.Color = ColorSequence.new(c:Lerp(P.White,0.06), c:Lerp(P.Ink,0.18)) end
	end
	for _, entry in ipairs(tiles) do
		setPulse(entry, claimState(entry.track, entry.lv) == "claimable")
	end
end
buyBtn.MouseButton1Click:Connect(function()
	-- server-authoritative purchase (prompts the game pass)
	local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
end)
giftBtn.MouseButton1Click:Connect(function()
	local ev=RS:FindFirstChild("BattlePassPurchase"); if ev then ev:FireServer() end
end)

local dragging, dragStart, canvasStart = false, 0, 0
scroll.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true; dragStart=input.Position.X; canvasStart=scroll.CanvasPosition.X end end)
UIS.InputChanged:Connect(function(input) if not dragging then return end; if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then scroll.CanvasPosition=Vector2.new(math.max(0,canvasStart+(dragStart-input.Position.X)),0) end end)
UIS.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)

-- ===== DEVICE LAYOUT (Tab, v9): phones get their own arrangement instead of shrinking the 1180x660 design.
-- Phone: 1040x426. Header row = title + season/XP card + BUY/GIFT side by side + close; the tier cards are
-- shorter (140) and scroll sideways; the preview column is narrower. Every other device keeps the original
-- design exactly (restoreL puts back every property the phone layout changed). Layout only: no colours/logic.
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
		BADGE, BADGE_EMOJI = 104, 54
		setL(win, {Size = UDim2.fromOffset(LW, LH)})
		setL(titleLbl, {Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(230, 46), TextSize = 34})
		setL(closeBtn, {Size = UDim2.fromOffset(52, 52), Position = UDim2.new(1, -14, 0, 10)})
		setL(top, {Position = UDim2.fromOffset(258, 8), Size = UDim2.new(1, -336, 0, 52)})
		setL(season, {Size = UDim2.fromOffset(330, 52)})
		setL(seasonLbl, {Position = UDim2.fromOffset(12, 4), Size = UDim2.fromOffset(120, 20), TextSize = 17})
		setL(remainLbl, {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(190, 16),
			TextXAlignment = Enum.TextXAlignment.Right, TextSize = 13})
		setL(xpTrack, {Position = UDim2.fromOffset(12, 26), Size = UDim2.new(1, -24, 0, 20)})
		setL(xpLbl, {TextSize = 13})
		setL(descLbl, {Visible = false})
		setL(btnCol, {Size = UDim2.fromOffset(354, 52)})
		setL(buyBtn, {Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(172, 52)})
		setL(giftBtn, {Position = UDim2.fromOffset(182, 0), Size = UDim2.fromOffset(172, 52)})
		setL(buyLbl, {TextSize = 17})
		setL(giftLbl, {TextSize = 17})
		setL(body, {Position = UDim2.fromOffset(24, 68), Size = UDim2.new(1, -48, 1, -80)})
		setL(trackPanel, {Size = UDim2.new(1, -272, 1, 0)})
		setL(freeSideLbl, {Position = UDim2.fromOffset(0, 86)})
		setL(premSideLbl, {Position = UDim2.fromOffset(0, 232)})
		setL(preview, {Size = UDim2.new(0, 260, 1, 0)})
		setL(prevArt, {Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 136)})
		setL(prevName, {Position = UDim2.fromOffset(14, 152), Size = UDim2.new(1, -28, 0, 26), TextSize = 20})
		setL(prevSub, {Position = UDim2.fromOffset(14, 180), Size = UDim2.new(1, -28, 0, 96), TextSize = 13})
		setL(claimBtn, {Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 52)})
		setL(claimLbl, {TextSize = 17})
		for _, col in ipairs(cols) do setL(col, {Size = UDim2.fromOffset(112, 320)}) end
		for _, chip in ipairs(chips) do setL(chip, {Size = UDim2.new(1, 0, 0, 30)}) end
		for _, t in ipairs(tiles) do
			setL(t.card, {Position = UDim2.fromOffset(0, t.track == "Free" and 34 or 180), Size = UDim2.fromOffset(112, 140)})
			for _, d in ipairs(t.card:GetDescendants()) do
				if d:IsA("UITextSizeConstraint") and d.MaxTextSize <= 12 then setL(d, {MaxTextSize = 14, MinTextSize = 10}) end
			end
		end
	else
		LW, LH = 1180, 660
		BADGE, BADGE_EMOJI = 150, 76
	end
	if selected then selectReward(selected.track, selected.lv) end
end
applyLayout()
DP.Changed:Connect(applyLayout)

selectReward("Premium", TIERS)
refreshStats()
pl:GetAttributeChangedSignal("BattlePassXP"):Connect(refreshStats)
pl:GetAttributeChangedSignal("BattlePassPremium"):Connect(refreshStats)
pl.AttributeChanged:Connect(function(name)
	if type(name) == "string" and (string.sub(name,1,3) == "BP_" or name == "BattlePassPremium") then
		refreshStats()
		if selected then selectReward(selected.track, selected.lv) end
	end
end)
sc:GetPropertyChangedSignal("Enabled"):Connect(function() if sc.Enabled then refreshStats(); entranceStagger(); scaleTarget(1) end end)

end)
if not __ok then game.ReplicatedStorage:SetAttribute("UIError", tostring(__err)) end
