-- RoundUISkin (Tab, Oct 10 2026, SOP Test v28): the round banner, timer and players-left in the shop's look. LOOK-ONLY, simple.
-- RoundUILocalScript is untouched: it still builds PlayerGui.RoundUI, listens to RoundUIEvent and sets every text and state
-- colour. This script (StarterPlayerScripts) skins each RoundUI it builds (it rebuilds on respawn) ONCE, by name:
-- IntermissionBar (pattern, gloss, a pillar badge, centred navy message, a real drop shadow that follows the banner's own
-- scale), the timer and players-left cards (custom stopwatch / players icons in place of the emoji, gloss), the Skip pill untouched.
-- No per-frame work and no new inputs; KillFeedContainer / popups are left for v29.
-- ROLLBACK: StarterPlayerScripts.RoundUISkin.Disabled = true (applies on the next join / respawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, NAVY, WHITE, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img

-- custom icons uploaded Oct 10 2026 by Tab (files/game/gui_art/asset_ids.json, all Approved)
local ICON = {
	timer = "rbxassetid://76232892884210",
	players = "rbxassetid://72264860250174",
	pillar = "rbxassetid://104401689303931",
}

local function strokeOf(o, mode)
	for _, c in ipairs(o:GetChildren()) do
		if c:IsA("UIStroke") and (mode == nil or c.ApplyStrokeMode == mode) then return c end
	end
	return nil
end
local function noInput(o) pcall(function() o.Active = false end) return o end

local function skinCard(card, icon)
	if not card or card:GetAttribute("SopSkin") then return end
	card:SetAttribute("SopSkin", true)
	noInput(K.gloss(card, 52, 18, 0)) -- z 0: under the card text (z 1)
	-- the emoji icon -> a custom glossy icon on the same (state-coloured) plate
	for _, plate in ipairs(card:GetChildren()) do
		if plate:IsA("Frame") and plate.Size.X.Offset == 38 then
			local c = plate:FindFirstChildOfClass("UICorner")
			if c then c.CornerRadius = UDim.new(0, 14) end
			-- fix: the plate's own blue/green UIGradient multiplied the script's state colour (orange <=25 s, red <=10 s)
			-- into a muddy dark tile; a white->grey shade lets the state colour show as intended
			local pg2 = plate:FindFirstChildOfClass("UIGradient")
			if pg2 then pg2.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 200)) end
			for _, t in ipairs(plate:GetChildren()) do
				if t:IsA("TextLabel") then t.TextTransparency = 1 end
			end
			noInput(K.gloss(plate, 38, 14, plate.ZIndex))
			noInput(img(plate, icon, { Name = "SopIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(34, 34), ZIndex = plate.ZIndex + 2 }))
		end
	end
	for _, t in ipairs(card:GetChildren()) do
		if t:IsA("TextLabel") and (t.Name == "TimerText" or t.Name == "AliveText") then
			local s = strokeOf(t)
			if s then s.Thickness = 3 end
			if t.Name == "AliveText" then t.TextSize = 22 end
		end
	end
end

local function skin(ui)
	if not ui or ui:GetAttribute("SopSkin") then return end
	ui:SetAttribute("SopSkin", true)
	local bar = ui:WaitForChild("IntermissionBar", 5)
	local shadow = ui:FindFirstChild("BannerShadow")
	if bar then
		local header = bar:FindFirstChild("Header")
		local msg = bar:FindFirstChild("MsgText")
				local bscale = bar:FindFirstChildOfClass("UIScale")
		noInput(img(bar, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150),
			ZIndex = bar.ZIndex }))
		local pc = new("UICorner", { CornerRadius = UDim.new(0, 22) }, bar:FindFirstChild("Pattern"))
		if header then
			noInput(K.gloss(header, 36, 16, header.ZIndex))
		end
		if msg then
			msg.TextXAlignment = Enum.TextXAlignment.Center
			msg.TextColor3 = NAVY
			msg.Position = UDim2.new(0, 14, 0, 46)
			local c = msg:FindFirstChildOfClass("UITextSizeConstraint")
			if c then c.MaxTextSize = 26 end
			msg.TextSize = 26
		end
		-- the pillar badge on the banner's top-left corner
		local badge = K.shadowedImg(bar, ICON.pillar, -30, -26, 70, 70, bar.ZIndex + 6, 4, 0.55, "PillarBadge")
		badge.Rotation = -10
		noInput(badge)
		-- a real drop: the shadow takes the banner's size and follows its scale (event-driven, not per frame)
		if shadow then
			shadow.Size = UDim2.fromOffset(480, 140)
			shadow.BackgroundColor3 = hex("0A0A19")
			shadow.BackgroundTransparency = 0.45
			local sc = shadow:FindFirstChildOfClass("UIScale") or new("UIScale", { Name = "SopScale" }, shadow)
			if bscale then
				sc.Scale = bscale.Scale
				bscale:GetPropertyChangedSignal("Scale"):Connect(function() sc.Scale = bscale.Scale end)
			end
			local c = shadow:FindFirstChildOfClass("UICorner")
			if c then c.CornerRadius = UDim.new(0, 24) end
		end
	end
	local ms = ui:FindFirstChild("MatchStatusContainer")
	if ms then
		skinCard(ms:FindFirstChild("TimerCard"), ICON.timer)
		skinCard(ms:FindFirstChild("AliveCard"), ICON.players)
	end
end

local function try(c)
	if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.defer(function() pcall(skin, c) end) end
end
pg.ChildAdded:Connect(try)
local cur = pg:FindFirstChild("RoundUI")
if cur then try(cur) end
