-- RoundPopupSkin (Tab, Oct 10 2026, SOP Test v29): RoundUI's popups in the shop's look. LOOK-ONLY, simple.
-- RoundUILocalScript is untouched (it builds PlayerGui.RoundUI again on every respawn); this skins each build once, by name:
--  * kill feed: each KillToast gets a custom skull / water-drop icon in place of the emoji (item toasts keep their gift emoji), and a gloss on its badge
--  * water bar: a water-drop icon on top of the bar
--  * winner modal: the shop's pattern, a gloss on the header, a trophy in place of the crown emoji, a trophy on VICTORY and
--    the Battle Pass ticket on PASS XP (both used the same placeholder icon before)
--  * FIX (display only): the winner modal is shown to EVERY player, and the reward cards (+1 WIN, +100 coins, +250 XP) showed
--    for everyone, even the players who lost. Now the cards only show for the winner, with the coins they actually get
--    (100, x2 with Double Coins, x1.5 with VIP, the same math as RoundSystem); everyone else sees "Better luck next round!".
-- ROLLBACK: StarterPlayerScripts.RoundPopupSkin.Disabled = true (applies on the next join / respawn).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local okK, K = pcall(function() return require(RS:WaitForChild("SopUI", 10)) end)
if not okK or not K then return end
local ART, INK, NAVY, WHITE, FONT, hex = K.Art, K.INK, K.NAVY, K.WHITE, K.FONT, K.hex
local frame, corner, stroke, new, img = K.frame, K.corner, K.stroke, K.new, K.img

-- custom icons uploaded Oct 10 2026 by Tab (files/game/gui_art/asset_ids.json, all Approved)
local ICON = {
	skull = "rbxassetid://96511182559515",
	water = "rbxassetid://135125776524771",
	trophy = "rbxassetid://77333775658942",
	pass = ART.ic_pass,
}
local function noInput(o) pcall(function() o.Active = false end) return o end

local function skinToast(t)
	if not (t:IsA("Frame") and t.Name == "KillToast") or t:GetAttribute("SopSkin") then return end
	t:SetAttribute("SopSkin", true)
	local badge, label
	for _, c in ipairs(t:GetChildren()) do
		if c:IsA("Frame") and c.Size.X.Offset == 34 then badge = c end
		if c:IsA("TextLabel") then label = c end
	end
	if badge then
		local emoji
		for _, c in ipairs(badge:GetChildren()) do if c:IsA("TextLabel") then emoji = c end end
		local msg = label and label.Text or ""
		local isGift = string.find(msg, "🎁", 1, true) ~= nil
		if emoji and not isGift then
			local isWater = emoji.Text == "🌊"
			emoji.TextTransparency = 1
			noInput(img(badge, isWater and ICON.water or ICON.skull, { Name = "SopIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(30, 30), ZIndex = badge.ZIndex + 2 }))
		end
		noInput(K.gloss(badge, 34, 10, badge.ZIndex))
	end
	if label then
		local c = label:FindFirstChildOfClass("UITextSizeConstraint")
		if c then c.MaxTextSize = 17 c.MinTextSize = 11 end
	end
end

local function rewardValueLabel(card)
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("TextLabel") and string.sub(c.Text, 1, 1) == "+" then return c end
	end
	return nil
end
local function cardIcon(card)
	for _, c in ipairs(card:GetChildren()) do
		if c:IsA("ImageLabel") and c.Size.X.Offset == 48 then return c end
	end
	return nil
end

local function skinWinner(ui)
	local modal = ui:FindFirstChild("WinnerModal")
	if not modal then return end
	local pat = img(modal, ART.pattern, { Name = "Pattern", Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(150, 150), ZIndex = modal.ZIndex })
	noInput(pat)
	new("UICorner", { CornerRadius = UDim.new(0, 24) }, pat)
	local header = modal:FindFirstChild("Header")
	if header then noInput(K.gloss(header, 76, 18, header.ZIndex)) end
	local show = modal:FindFirstChild("Showcase")
	if show then
		for _, c in ipairs(show:GetChildren()) do
			if c:IsA("TextLabel") and c.Text == "👑" then
				c.TextTransparency = 1
				local w = K.shadowedImg(show, ICON.trophy, c.Position.X.Offset, c.Position.Y.Offset, 80, 80, c.ZIndex + 1, 4, 0.6, "SopTrophy")
				w.Rotation = -8
				noInput(w)
			end
		end
	end
	local row = modal:FindFirstChild("RewardsRow")
	local vic = row and row:FindFirstChild("Reward_VICTORY")
	local xp = row and row:FindFirstChild("Reward_PASS XP")
	local coins = row and row:FindFirstChild("Reward_COINS")
	if vic and cardIcon(vic) then cardIcon(vic).Image = ICON.trophy end
	if xp and cardIcon(xp) and ICON.pass then cardIcon(xp).Image = ICON.pass end
	-- "Better luck next round!" in the rewards row's place for everyone who didn't win
	local lose
	if row then
		lose = new("TextLabel", { Name = "SopNextTime", BackgroundTransparency = 1, Font = FONT, Text = "Better luck next round!",
			TextColor3 = WHITE, TextSize = 34, Position = row.Position, Size = row.Size, ZIndex = row.ZIndex + 2, Visible = false }, modal)
		new("UIStroke", { Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round }, lose)
	end
	local nameL = show and show:FindFirstChild("WinnerName")
	local function onShow()
		if not (modal.Visible and row and nameL) then return end
		local txt = nameL.Text or ""
		local mine = string.sub(txt, 1, #player.Name + 4) == player.Name .. " won"
		row.Visible = mine
		if lose then lose.Visible = not mine end
		if mine and coins then
			local n = 100
			if player:GetAttribute("Pass_DoubleCoins") then n *= 2 end
			if player:GetAttribute("Pass_VIPPass") then n = math.floor(n * 1.5) end
			local v = rewardValueLabel(coins)
			if v then v.Text = "+" .. n end
		end
	end
	modal:GetPropertyChangedSignal("Visible"):Connect(onShow)
	if nameL then nameL:GetPropertyChangedSignal("Text"):Connect(onShow) end
end

local function skin(ui)
	if not ui or ui:GetAttribute("SopPopupSkin") then return end
	ui:SetAttribute("SopPopupSkin", true)
	local feed = ui:WaitForChild("KillFeedContainer", 5)
	if feed then
		for _, c in ipairs(feed:GetChildren()) do skinToast(c) end
		feed.ChildAdded:Connect(function(c) task.defer(function() pcall(skinToast, c) end) end)
	end
	local wb = ui:FindFirstChild("WaterLevelBar")
	if wb then
		local w = K.shadowedImg(wb, ICON.water, 23 - 28, -44, 56, 56, wb.ZIndex + 4, 3, 0.55, "SopWaterIcon")
		noInput(w)
	end
	pcall(skinWinner, ui)
end

local function try(c)
	if c.Name == "RoundUI" and c:IsA("ScreenGui") then task.defer(function() pcall(skin, c) end) end
end
-- v80 (Tab): note every round result for RoundUILocalScript. That script is rebuilt on respawn, and a Kangaroo / Tank /
-- Seraph winner is respawned the moment the round ends, sometimes before the old build ran its own "Winner" handler.
-- The new build reads this note and shows the result card it would otherwise have lost.
task.spawn(function()
	local ev = RS:WaitForChild("RoundUIEvent", 30)
	if not ev then return end
	ev.OnClientEvent:Connect(function(action, text)
		if action ~= "Winner" then return end
		local m = shared.SOP_RoundMemo
		if type(m) ~= "table" then m = {} shared.SOP_RoundMemo = m end
		m.evWinnerAt = os.clock()
		m.evWinnerText = text
	end)
end)
pg.ChildAdded:Connect(try)
local cur = pg:FindFirstChild("RoundUI")
if cur then try(cur) end
