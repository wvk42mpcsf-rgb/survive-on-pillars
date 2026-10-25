-- KitAbilitySkin (Tab, Oct 10 2026, SOP Test v32): the in-round ability button in the shop's look. LOOK-ONLY.
-- KitAbilityUI is untouched (same button, Q binding, click, cooldown, tooltip, meters). This only restyles its AbilityBtn once:
-- the equipped blessing's own custom icon (the v18 art) in place of the emoji, sunburst rays, gloss, a dark "Q" key cap and
-- a shade gradient that keeps the script's state colours (e.g. Keyboard Warrior's teal air-walk highlight).
-- Kits without custom art keep their emoji. ROLLBACK: StarterPlayerScripts.KitAbilitySkin.Disabled = true.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, WHITE = K.Art, K.INK, K.WHITE
local BL_ART = {
	["Kangaroo"] = "rbxassetid://73990236728009", ["Flash"] = "rbxassetid://108111471479047", ["Tank"] = "rbxassetid://77696773306977",
	["Swimmer"] = "rbxassetid://103102187349169", ["Hot Potato"] = "rbxassetid://75586836165427", ["Sloth"] = "rbxassetid://91648709855906",
	["Phantom"] = "rbxassetid://102891831496924", ["Web Shooter"] = "rbxassetid://78860406099451", ["Builderman"] = "rbxassetid://74179753088028",
	["Keyboard Warrior"] = "rbxassetid://108163722850253", ["Phoenix"] = "rbxassetid://81883157035746", ["Judas"] = "rbxassetid://101033657750349",
	["Berserker"] = "rbxassetid://121230811761338", ["Infinity"] = "rbxassetid://124327545099983", ["Necromancer"] = "rbxassetid://103610917447037",
	["Seraph"] = "rbxassetid://102557917513927", ["Chronos"] = "rbxassetid://104361814825420",
}

local gui = pg:WaitForChild("KitAbilityUI", 30)
local btn = gui and gui:WaitForChild("AbilityBtn", 10)
if not btn or btn:GetAttribute("SopSkin") then return end
btn:SetAttribute("SopSkin", true)

local emoji, keyLbl
for _, c in ipairs(btn:GetChildren()) do
	if c:IsA("TextLabel") then
		if c.Text == "Q" then keyLbl = c elseif not emoji then emoji = c end
	end
end
local st = btn:FindFirstChildOfClass("UIStroke")
if st then st.Thickness = 4 st.LineJoinMode = Enum.LineJoinMode.Round end
-- a shade (white -> grey) so the script's BackgroundColor3 states still read
if not btn:FindFirstChildOfClass("UIGradient") then
	K.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 195)) }, btn)
end
local rays = K.img(btn, ART.rays_card, { Name = "SopRays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1.6, 1.6), ImageTransparency = 0.55, ScaleType = Enum.ScaleType.Stretch, ZIndex = 10 })
rays.Active = false
local clip = K.frame(btn, { Name = "SopClip", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 10 })
K.corner(clip, 16)
rays.Parent = clip
local gl = K.gloss(btn, 68, 16, 10)
gl.Active = false
local art = K.img(btn, "", { Name = "BlessingArt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52),
	Size = UDim2.fromScale(0.86, 0.86), ZIndex = 11 })
art.Active = false
if keyLbl then
	-- a dark key cap behind the existing white "Q" label (the label itself only changes colour/size/place)
	local cap = K.frame(btn, { Name = "SopKeyCap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(24, 24), BackgroundColor3 = INK, ZIndex = 14 })
	cap.BackgroundTransparency = 0
	cap.Active = false
	K.corner(cap, 8)
	K.stroke(cap, 2.5, WHITE)
	keyLbl.AnchorPoint = Vector2.new(0.5, 0.5)
	keyLbl.Position = UDim2.new(1, -4, 0, 3)
	keyLbl.Size = UDim2.fromOffset(24, 24)
	keyLbl.TextColor3 = WHITE
	keyLbl.TextSize = 16
	keyLbl.ZIndex = 15
end

local function refresh()
	local kit = player:GetAttribute("CurrentKit") or "Default"
	local a = BL_ART[kit]
	art.Image = a or ""
	art.Visible = a ~= nil
	if emoji then emoji.TextTransparency = a and 1 or 0 end
end
player:GetAttributeChangedSignal("CurrentKit"):Connect(refresh)
if emoji then emoji:GetPropertyChangedSignal("Text"):Connect(refresh) end
refresh()
