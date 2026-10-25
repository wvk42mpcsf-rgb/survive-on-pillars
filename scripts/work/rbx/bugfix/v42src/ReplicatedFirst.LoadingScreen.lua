-- V25 - SUN RAYS PERFECTLY CENTERED & EVENLY ALIGNED
local ReplicatedFirst = game:GetService("ReplicatedFirst")
ReplicatedFirst:RemoveDefaultLoadingScreen()
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then return end
local pg = player:WaitForChild("PlayerGui",10)
if not pg then return end
for _,v in ipairs(player:GetChildren()) do if v.Name=="LoadingScreenActive" then v:Destroy() end end
for _,v in ipairs(pg:GetChildren()) do if v.Name=="LoadingScreen" then v:Destroy() end end
local flag=Instance.new("BoolValue") flag.Name="LoadingScreenActive" flag.Value=true flag.Parent=player
local gui=Instance.new("ScreenGui") gui.Name="LoadingScreen" gui.IgnoreGuiInset=true gui.DisplayOrder=999999 gui.ResetOnSpawn=false gui.Parent=pg
local function corner(p,r) local c=Instance.new("UICorner") c.CornerRadius=UDim.new(0,r) c.Parent=p return c end
local BG=Instance.new("Frame") BG.Size=UDim2.new(1,0,1,0) BG.BackgroundColor3=Color3.fromRGB(60,183,255) BG.BorderSizePixel=0 BG.BackgroundTransparency=1 BG.Parent=gui
TweenService:Create(BG, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency=0}):Play()
local SunHolder=Instance.new("Frame") SunHolder.AnchorPoint=Vector2.new(1,0) SunHolder.Position=UDim2.new(0.97,0,0.03,0) SunHolder.Size=UDim2.new(0.22,0,0.22,0) SunHolder.BackgroundTransparency=1 SunHolder.ZIndex=5 SunHolder.Parent=BG SunHolder.ClipsDescendants=false
local ar=Instance.new("UIAspectRatioConstraint") ar.AspectRatio=1 ar.Parent=SunHolder
local raysHolder=Instance.new("Frame") raysHolder.Name="Rays" raysHolder.Size=UDim2.new(1,0,1,0) raysHolder.Position=UDim2.new(0.5,0,0.5,0) raysHolder.AnchorPoint=Vector2.new(0.5,0.5) raysHolder.BackgroundTransparency=1 raysHolder.ZIndex=1 raysHolder.Parent=SunHolder
for i=0,11 do
 local rotCont=Instance.new("Frame")
 rotCont.Name="RayContainer_"..i
 rotCont.Size=UDim2.new(1,0,1,0)
 rotCont.Position=UDim2.new(0.5,0,0.5,0)
 rotCont.AnchorPoint=Vector2.new(0.5,0.5)
 rotCont.Rotation=i*30
 rotCont.BackgroundTransparency=1
 rotCont.Parent=raysHolder
 local ray=Instance.new("Frame")
 ray.Name="Ray_"..i
 ray.AnchorPoint=Vector2.new(0.5,0)
 ray.Position=UDim2.new(0.5,0,0.78,0)
 ray.Size=UDim2.new(0,10,0,70)
 ray.BackgroundColor3=Color3.fromRGB(255,232,70)
 ray.BorderSizePixel=0
 ray.ZIndex=1
 ray.Parent=rotCont
 corner(ray,5)
 local grad=Instance.new("UIGradient") grad.Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(0.75,0.2),NumberSequenceKeypoint.new(1,1)} grad.Rotation=90 grad.Parent=ray
end
for i=0,11 do
 local rotCont=Instance.new("Frame")
 rotCont.Size=UDim2.new(1,0,1,0)
 rotCont.Position=UDim2.new(0.5,0,0.5,0)
 rotCont.AnchorPoint=Vector2.new(0.5,0.5)
 rotCont.Rotation=i*30 + 15
 rotCont.BackgroundTransparency=1
 rotCont.Parent=raysHolder
 local ray=Instance.new("Frame")
 ray.AnchorPoint=Vector2.new(0.5,0)
 ray.Position=UDim2.new(0.5,0,0.78,0)
 ray.Size=UDim2.new(0,5,0,42)
 ray.BackgroundColor3=Color3.fromRGB(255,235,100)
 ray.BorderSizePixel=0
 ray.ZIndex=1
 ray.Parent=rotCont
 corner(ray,3)
 local grad=Instance.new("UIGradient") grad.Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(1,1)} grad.Rotation=90 grad.Parent=ray
end
local sunBorder=Instance.new("Frame") sunBorder.AnchorPoint=Vector2.new(0.5,0.5) sunBorder.Position=UDim2.new(0.5,0,0.5,0) sunBorder.Size=UDim2.new(0.52,0,0.52,0) sunBorder.BackgroundColor3=Color3.fromRGB(255,255,255) sunBorder.ZIndex=3 sunBorder.Parent=SunHolder corner(sunBorder,999)
local SunCore=Instance.new("Frame") SunCore.AnchorPoint=Vector2.new(0.5,0.5) SunCore.Position=UDim2.new(0.5,0,0.5,0) SunCore.Size=UDim2.new(0.40,0,0.40,0) SunCore.BackgroundColor3=Color3.fromRGB(255,210,0) SunCore.ZIndex=4 SunCore.Parent=SunHolder corner(SunCore,999)
local coreGrad=Instance.new("UIGradient") coreGrad.Color=ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(255,245,140)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255,215,40)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255,165,0))} coreGrad.Rotation=90 coreGrad.Parent=SunCore
local hi=Instance.new("Frame") hi.Position=UDim2.new(0.20,0,0.15,0) hi.Size=UDim2.new(0.30,0,0.30,0) hi.BackgroundColor3=Color3.fromRGB(255,255,255) hi.BackgroundTransparency=0.22 hi.ZIndex=5 hi.Parent=SunCore corner(hi,999)
local function makeRefCloud(x,y,w,h,delay)
 local cont=Instance.new("Frame") cont.Position=UDim2.new(x,0,y,0) cont.Size=UDim2.new(w,0,h,0) cont.BackgroundTransparency=1 cont.ZIndex=4 cont.Parent=BG cont.ClipsDescendants=false
 task.spawn(function()
  task.wait(delay)
  for _,v in ipairs(cont:GetChildren()) do if v.Name~="shadow" then v.BackgroundTransparency=1 end end
  local order={} for _,v in ipairs(cont:GetChildren()) do if v.Name~="shadow" then table.insert(order,v) end end
  for _,p in ipairs(order) do TweenService:Create(p, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {BackgroundTransparency=0}):Play() task.wait(0.02) end
 end)
 local function shadowPuff(px,py,sx,sy) local f=Instance.new("Frame") f.Name="shadow" f.Position=UDim2.new(px,0,py+0.08,0) f.Size=UDim2.new(sx,0,sy,0) f.BackgroundColor3=Color3.fromRGB(40,140,200) f.BackgroundTransparency=0.78 f.ZIndex=3 f.Parent=cont corner(f,999) return f end
 local function whitePuff(px,py,sx,sy) local f=Instance.new("Frame") f.Position=UDim2.new(px,0,py,0) f.Size=UDim2.new(sx,0,sy,0) f.BackgroundColor3=Color3.fromRGB(255,255,255) f.BorderSizePixel=0 f.ZIndex=4 f.BackgroundTransparency=1 f.Parent=cont corner(f,999) return f end
 local function grayPuff(px,py,sx,sy) local f=Instance.new("Frame") f.Position=UDim2.new(px,0,py,0) f.Size=UDim2.new(sx,0,sy,0) f.BackgroundColor3=Color3.fromRGB(214,232,242) f.BorderSizePixel=0 f.ZIndex=5 f.BackgroundTransparency=1 f.Parent=cont corner(f,999) return f end
 local function swoosh(px,py,sx,sy,rot) local f=Instance.new("Frame") f.Position=UDim2.new(px,0,py,0) f.Size=UDim2.new(sx,0,sy,0) f.BackgroundColor3=Color3.fromRGB(255,255,255) f.ZIndex=6 f.BackgroundTransparency=1 f.Parent=cont corner(f,999) f.Rotation=rot or 0 return f end
 shadowPuff(0.05,0.45,0.30,0.42) shadowPuff(0.28,0.55,0.32,0.38) shadowPuff(0.55,0.50,0.34,0.42) shadowPuff(0.10,0.30,0.32,0.45) shadowPuff(0.35,0.20,0.40,0.52)
 whitePuff(0.00,0.18,0.32,0.58) whitePuff(0.16,0.02,0.44,0.78) whitePuff(0.44,0.10,0.40,0.64) whitePuff(0.68,0.18,0.34,0.56) whitePuff(0.04,0.38,0.26,0.40) whitePuff(0.24,0.00,0.20,0.35) whitePuff(0.58,0.04,0.22,0.38)
 grayPuff(0.04,0.52,0.30,0.46) grayPuff(0.24,0.60,0.32,0.40) grayPuff(0.48,0.58,0.34,0.42) grayPuff(0.70,0.52,0.28,0.40) grayPuff(0.00,0.60,0.22,0.32) grayPuff(0.80,0.60,0.20,0.28)
 swoosh(0.12,0.55,0.22,0.14,-12) swoosh(0.38,0.62,0.20,0.12,8) swoosh(0.60,0.60,0.18,0.12,-8) swoosh(0.78,0.58,0.14,0.10,12)
 return cont
end
makeRefCloud(0.03,0.04,0.36,0.18,0.05)
makeRefCloud(0.52,0.16,0.42,0.20,0.15)
makeRefCloud(0.07,0.38,0.58,0.26,0.25)
makeRefCloud(0.04,0.71,0.34,0.16,0.35)
makeRefCloud(0.60,0.72,0.32,0.16,0.40)
makeRefCloud(0.35,0.02,0.12,0.06,0.18)
makeRefCloud(0.78,0.42,0.10,0.05,0.30)
local CenterArea=Instance.new("Frame") CenterArea.AnchorPoint=Vector2.new(0.5,0.5) CenterArea.Position=UDim2.new(0.5,0,0.36,0) CenterArea.Size=UDim2.new(0.92,0,0.58,0) CenterArea.BackgroundTransparency=1 CenterArea.ZIndex=15 CenterArea.Parent=BG
local caAr=Instance.new("UIAspectRatioConstraint") caAr.AspectRatio=2.2 caAr.Parent=CenterArea
local Logo=Instance.new("ImageLabel") Logo.BackgroundTransparency=1 Logo.Image="rbxassetid://117946955723894" Logo.ScaleType=Enum.ScaleType.Fit Logo.AnchorPoint=Vector2.new(0.5,0.5) Logo.Position=UDim2.new(0.5,0,0.5,0) Logo.Size=UDim2.new(1.28,0,1.28,0) Logo.ZIndex=15 Logo.ImageTransparency=1 Logo.Parent=CenterArea
TweenService:Create(Logo, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {ImageTransparency=0}):Play()
TweenService:Create(CenterArea, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Position=UDim2.new(0.5,0,0.34,0)}):Play()
local Water=Instance.new("Frame") Water.Size=UDim2.new(1,0,0.44,0) Water.Position=UDim2.new(0,0,0.56,0) Water.BackgroundColor3=Color3.fromRGB(0,160,230) Water.BorderSizePixel=0 Water.ZIndex=6 Water.BackgroundTransparency=1 Water.ClipsDescendants=false Water.Parent=BG
TweenService:Create(Water, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency=0}):Play()
local waterGrad=Instance.new("UIGradient") waterGrad.Color=ColorSequence.new{
 ColorSequenceKeypoint.new(0, Color3.fromRGB(20,185,245)),
 ColorSequenceKeypoint.new(0.18, Color3.fromRGB(0,150,220)),
 ColorSequenceKeypoint.new(0.45, Color3.fromRGB(0,115,185)),
 ColorSequenceKeypoint.new(1, Color3.fromRGB(0,70,125)),
} waterGrad.Rotation=90 waterGrad.Parent=Water
local foamContainer=Instance.new("Frame") foamContainer.Size=UDim2.new(1,0,0.32,0) foamContainer.Position=UDim2.new(0,0,-0.16,0) foamContainer.BackgroundTransparency=1 foamContainer.ZIndex=8 foamContainer.Parent=Water
for i=0,18 do
 local x=i*0.055
 local y=math.sin(i*0.8)*0.15+0.25+(i%3)*0.08
 local s=0.09+(i%4)*0.02
 local f=Instance.new("Frame") f.Position=UDim2.new(x,0,y,0) f.Size=UDim2.new(s,0,0.55,0) f.BackgroundColor3=Color3.fromRGB(255,255,255) f.Parent=foamContainer corner(f,999)
 local inner=Instance.new("Frame") inner.Size=UDim2.new(0.7,0,0.35,0) inner.Position=UDim2.new(0.15,0,0.60,0) inner.BackgroundColor3=Color3.fromRGB(180,230,255) inner.BackgroundTransparency=0.5 inner.Parent=f corner(inner,999)
end
local leftSplash=Instance.new("Frame") leftSplash.Position=UDim2.new(-0.04,0,-0.12,0) leftSplash.Size=UDim2.new(0.18,0,0.48,0) leftSplash.BackgroundColor3=Color3.fromRGB(255,255,255) leftSplash.ZIndex=8 leftSplash.Parent=Water corner(leftSplash,40)
local rightSplash=Instance.new("Frame") rightSplash.Position=UDim2.new(0.86,0,-0.14,0) rightSplash.Size=UDim2.new(0.18,0,0.52,0) rightSplash.BackgroundColor3=Color3.fromRGB(255,255,255) rightSplash.ZIndex=8 rightSplash.Parent=Water corner(rightSplash,40)
local BarRoot=Instance.new("Frame") BarRoot.AnchorPoint=Vector2.new(0.5,0.5) BarRoot.Position=UDim2.new(0.5,0,0.86,0) BarRoot.Size=UDim2.new(0.56,0,0.058,0) BarRoot.BackgroundTransparency=1 BarRoot.ZIndex=20 BarRoot.Parent=BG
local barAr=Instance.new("UIAspectRatioConstraint") barAr.AspectRatio=12 barAr.DominantAxis=Enum.DominantAxis.Width barAr.Parent=BarRoot
local BarOuter=Instance.new("Frame") BarOuter.Size=UDim2.new(1,0,1,0) BarOuter.BackgroundColor3=Color3.fromRGB(168,92,26) BarOuter.BorderSizePixel=0 BarOuter.ZIndex=20 BarOuter.BackgroundTransparency=1 BarOuter.Parent=BarRoot corner(BarOuter,12)
TweenService:Create(BarOuter, TweenInfo.new(0.4), {BackgroundTransparency=0}):Play()
local outerStroke=Instance.new("UIStroke") outerStroke.Color=Color3.fromRGB(48,20,4) outerStroke.Thickness=4 outerStroke.Transparency=1 outerStroke.Parent=BarOuter
TweenService:Create(outerStroke, TweenInfo.new(0.4), {Transparency=0}):Play()
for _,p in ipairs({0.25,0.5,0.75}) do local line=Instance.new("Frame") line.Size=UDim2.new(0,3,1,0) line.Position=UDim2.new(p,0,0,0) line.BackgroundColor3=Color3.fromRGB(48,20,4) line.BackgroundTransparency=0.25 line.ZIndex=22 line.BorderSizePixel=0 line.Parent=BarOuter end
local Inner=Instance.new("Frame") Inner.Size=UDim2.new(0.94,0,0.60,0) Inner.Position=UDim2.new(0.03,0,0.20,0) Inner.BackgroundColor3=Color3.fromRGB(102,58,18) Inner.BorderSizePixel=0 Inner.ZIndex=21 Inner.Parent=BarOuter corner(Inner,9)
local Track=Instance.new("Frame") Track.Size=UDim2.new(0.985,0,0.82,0) Track.Position=UDim2.new(0.0075,0,0.09,0) Track.BackgroundColor3=Color3.fromRGB(255,238,190) Track.BorderSizePixel=0 Track.ZIndex=22 Track.Parent=Inner corner(Track,999) Track.ClipsDescendants=true
local Fill=Instance.new("Frame") Fill.Size=UDim2.new(0,0,1,0) Fill.BackgroundColor3=Color3.fromRGB(0,228,255) Fill.BorderSizePixel=0 Fill.ZIndex=23 Fill.Parent=Track corner(Fill,999)
local LoadText=Instance.new("TextLabel") LoadText.AnchorPoint=Vector2.new(0.5,0) LoadText.Position=UDim2.new(0.5,0,1.08,0) LoadText.Size=UDim2.new(1.1,0,0.62,0) LoadText.BackgroundTransparency=1 LoadText.Text="LOADING... 0%" LoadText.TextColor3=Color3.fromRGB(255,255,255) LoadText.Font=Enum.Font.FredokaOne LoadText.TextScaled=true LoadText.TextTransparency=1 LoadText.TextStrokeColor3=Color3.fromRGB(0,0,0) LoadText.TextStrokeTransparency=1 LoadText.ZIndex=25 LoadText.Parent=BarRoot
TweenService:Create(LoadText, TweenInfo.new(0.4), {TextTransparency=0, TextStrokeTransparency=0}):Play()
local Tips={"Tip: Stay on your pillar to survive!","Tip: Watch out for disappearing pillars!","Tip: Use Shift to sprint faster!","Tip: Jump at the last second to survive!","Tip: Don't fall in the water!"} local TipText=Instance.new("TextLabel") TipText.AnchorPoint=Vector2.new(0.5,0) TipText.Position=UDim2.new(0.5,0,1.75,0) TipText.Size=UDim2.new(1.2,0,0.44,0) TipText.BackgroundTransparency=1 TipText.Text=Tips[1] TipText.TextColor3=Color3.fromRGB(255,255,255) TipText.Font=Enum.Font.FredokaOne TipText.TextScaled=true TipText.TextTransparency=1 TipText.TextStrokeColor3=Color3.fromRGB(0,0,0) TipText.TextStrokeTransparency=1 TipText.ZIndex=25 TipText.Parent=BarRoot
TweenService:Create(TipText, TweenInfo.new(0.5), {TextTransparency=0, TextStrokeTransparency=0}):Play()
local active=true
local progress=Instance.new("NumberValue") progress.Value=0
local tweenInfo=TweenInfo.new(4.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
local tween=TweenService:Create(progress, tweenInfo, {Value=100})
progress.Changed:Connect(function() local v=math.floor(progress.Value) LoadText.Text="LOADING... "..v.."%" Fill.Size=UDim2.new(v/100,0,1,0) end)
tween:Play()
tween.Completed:Connect(function() if not active then return end active=false local fadeOut=TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In) TweenService:Create(BG, fadeOut, {BackgroundTransparency=1}):Play() TweenService:Create(Water, fadeOut, {BackgroundTransparency=1}):Play() TweenService:Create(Logo, fadeOut, {ImageTransparency=1}):Play() TweenService:Create(BarOuter, fadeOut, {BackgroundTransparency=1}):Play() TweenService:Create(outerStroke, fadeOut, {Transparency=1}):Play() TweenService:Create(LoadText, fadeOut, {TextTransparency=1, TextStrokeTransparency=1}):Play() TweenService:Create(TipText, fadeOut, {TextTransparency=1, TextStrokeTransparency=1}):Play() task.wait(0.65) if flag then flag.Value=false end gui:Destroy() end)
task.spawn(function() local idx=1 while active and gui.Parent do task.wait(2.1) if not active then break end local out=TweenService:Create(TipText, TweenInfo.new(0.15), {TextTransparency=1, TextStrokeTransparency=1}) out:Play() out.Completed:Wait() TipText.Text=Tips[idx%#Tips+1] idx=idx+1 local inn=TweenService:Create(TipText, TweenInfo.new(0.15), {TextTransparency=0, TextStrokeTransparency=0}) inn:Play() end end)
task.delay(10, function() if gui.Parent then active=false if flag then flag.Value=false end gui:Destroy() end end)
