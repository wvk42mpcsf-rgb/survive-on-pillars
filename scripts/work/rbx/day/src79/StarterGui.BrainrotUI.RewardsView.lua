-- RewardsView (Tab, Oct 10 2026, SOP Test v48): the "Free Rolls!" panel (was Free Rewards, v24/v46).
-- Top to bottom: INVITE FRIENDS (hero) / LIKE THE GAME, FAVORITE THE GAME, JOIN THE GROUP / CLAIM 10 ROLLS + the 24 h timer.
-- Server: ServerScriptService.InviteRewards (RS.InviteRewards remote). It owns the 24 h clock and the +10, and checks the group.
-- Steps (attributes, saved once per account): InviteStep_Invite / _Like / _Favorite; InviteStep_Group (server, live);
-- InviteRollsLastClaim (server os.time()). The group step is "COMING SOON" while ShopConfig.GroupId == 0 and doesn't count.
-- v48 folds the old favorite-for-500-Cash claim into the favorite step (no separate Cash claim here any more; LikeForRewardServer
-- is untouched and still once per account). The daily +1 Free Roll (DailyView, v46) moved here as the 10-roll claim.
-- ROLLBACK: republish TEST-v47backup.rbxl.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local AvatarEditorService = game:GetService("AvatarEditorService")

local K = require(RS:WaitForChild("SopUI"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then legacy.Visible = false end
local ART = K.Art
local hex, NAVY = K.hex, K.NAVY
local otext, frame, corner, stroke, img, new = K.otext, K.frame, K.corner, K.stroke, K.img, K.new
local IC_PLAYERS = "rbxassetid://72264860250174"
local IC_TIMER = "rbxassetid://76232892884210"
local REWARD = 10
local COOLDOWN = 24 * 60 * 60

local remote = RS:WaitForChild("InviteRewards", 10)
local function groupId()
	local ok, cfg = pcall(function() return require(RS:WaitForChild("ShopConfig", 5)) end)
	local id = ok and type(cfg) == "table" and tonumber(cfg.GroupId) or 0
	return (id and id > 0) and math.floor(id) or 0
end
local GROUP = groupId()
local function serverNow()
	local ok, t = pcall(function() return workspace:GetServerTimeNow() end)
	return (ok and type(t) == "number") and t or os.time()
end
local function hms(s)
	s = math.max(0, math.floor(s))
	return string.format("%02d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
end

local ctx = K.panel(gui, { W = 960, H = 560, phoneH = 370, title = "Free Rolls!", icon = ART.ic_invite, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 78, displayOrder = math.max(gui.DisplayOrder, 192) })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 560) - 10
local TOPY = PHONE and 48 or 60
local BH = DH - TOPY - 18
local X0, FULLW = 20, 926
local GAP = PHONE and 10 or 12
local INV_H = PHONE and 82 or 128
local BAR_H = PHONE and 72 or 120
local ST_H = BH - INV_H - BAR_H - 2 * GAP

local function badge(c, w, pos)
	-- the green check on a done step (top-right of the invite card; on the icon's corner for a step)
	local s = PHONE and 34 or 46
	local b = frame(c.face, { Name = "DoneBadge", Position = pos or UDim2.fromOffset(w - 8 - s - 8, 6), Size = UDim2.fromOffset(s, s),
		BackgroundColor3 = hex("2FB53A"), ZIndex = 24, Visible = false })
	corner(b, s)
	stroke(b, 3)
	img(b, ART.ic_check or "", { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8), ZIndex = 25 })
	return b
end

-- ===== 1. INVITE FRIENDS (hero, top) =====
local inv = ctx.card(panel, X0, TOPY, FULLW, INV_H, "gold", { name = "InviteCard", hero = true })
local ifw = FULLW - 8
local iS = PHONE and 66 or 104
ctx.art(inv, 14 + iS / 2, (INV_H - 8) / 2, iS * 1.8, 0.5, iS * 1.3, { 14, (INV_H - 8 - iS) / 2, iS, iS }, ART.ic_invite)
local invPW, invPH = PHONE and 190 or 230, PHONE and 58 or 80
local invTX = 14 + iS + 14
local invTW = ifw - invTX - invPW - 30
otext(inv.face, { name = "InviteTitle", text = "INVITE FRIENDS", x = invTX, y = PHONE and 6 or 14, w = invTW, h = PHONE and 38 or 54, size = PHONE and 32 or 46,
	sw = 10, sh = 4, z = 10, alignX = Enum.TextXAlignment.Left })
otext(inv.face, { name = "InviteSub", text = "Send an invite to a friend!", x = invTX, y = PHONE and 44 or 70, w = invTW, h = PHONE and 24 or 32,
	size = PHONE and 18 or 24, sw = 6, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
local invPill = ctx.pill(inv.face, ifw - invPW - 16 - (PHONE and 34 or 46), math.floor((INV_H - 8 - invPH) / 2), invPW, invPH, "Invite!",
	{ pal = "pink", size = PHONE and 26 or 32, name = "Invite", noCascade = true, z = 12 })
local invBadge = badge(inv, FULLW)

-- ===== 2-4. the three steps (left to right) =====
local SW = math.floor((FULLW - 2 * GAP) / 3)
local SY = TOPY + INV_H + GAP
local steps = {}
local STEPS = {
	{ key = "like", attr = "InviteStep_Like", t = "LIKE THE GAME", s = "Tap the thumbs up!", btn = "Like!", pal = "sky", icon = ART.ic_check },
	{ key = "favorite", attr = "InviteStep_Favorite", t = "FAVORITE THE GAME", s = "Tap the star!", btn = "Favorite!", pal = "purple", icon = ART.ic_star },
	{ key = "group", attr = "InviteStep_Group", t = "JOIN THE GROUP", s = "Join our group!", btn = "Join!", pal = "mint", icon = IC_PLAYERS },
}
for i, st in ipairs(STEPS) do
	local x = X0 + (i - 1) * (SW + GAP)
	local c = ctx.card(panel, x, SY, SW, ST_H, st.pal, { name = "Step" .. i, noShine = true })
	local fw, fh = SW - 8, ST_H - 8
	local _, setT = otext(c.face, { name = "StepTitle", text = st.t, x = 8, y = PHONE and 4 or 10, w = fw - 16, h = PHONE and 28 or 36,
		size = PHONE and 20 or 24, sw = 7, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
	local subY = PHONE and 30 or 48
	local _, setS = otext(c.face, { name = "StepSub", text = st.s, x = 8, y = subY, w = fw - 16, h = PHONE and 20 or 26,
		size = PHONE and 17 or 19, sw = 5, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
	local pH = PHONE and 46 or 66
	local pY = fh - pH - (PHONE and 6 or 14)
	local icS = math.min(PHONE and 46 or 74, pY + pH - subY - 24)
	local icon = img(c.face, st.icon or "", { Name = "StepIcon", Position = UDim2.fromOffset(10, pY + pH - icS), Size = UDim2.fromOffset(icS, icS), ZIndex = 10 })
	local pX = 10 + icS + 10
	local pill = ctx.pill(c.face, pX, pY, fw - pX - 10, pH, st.btn, { pal = "gold", size = PHONE and 20 or 26, name = "StepBtn", noCascade = true, z = 12 })
	local bs = PHONE and 34 or 46
	steps[st.key] = { card = c, pill = pill, badge = badge(c, SW, UDim2.fromOffset(10 + icS - bs * 0.55, pY + pH - icS - bs * 0.35)), setT = setT, setS = setS, icon = icon, def = st }
end
-- the "Like" icon: a thumbs up (emoji) instead of the check, so the check only ever means "done"
do
	local s = steps.like
	s.icon.ImageTransparency = 1
	local l = new("TextLabel", { Name = "Thumb", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "👍", TextSize = math.floor(s.icon.Size.X.Offset * 0.85),
		Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), ZIndex = 11 }, s.icon)
end
local groupOn = GROUP ~= 0
if not groupOn then
	local g = steps.group
	ctx.setPal(g.card, "grey")
	g.setT("JOIN THE GROUP")
	g.setS("")
	ctx.setPal(g.pill, "dark")
	g.pill.set("SOON")
	g.icon.Image = ART.ic_lock or ""
	local rib = frame(g.card.face, { Name = "ComingSoon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, PHONE and 44 or 64),
		Size = UDim2.new(1.3, 0, 0, PHONE and 26 or 34), Rotation = -8, BackgroundColor3 = hex("F2423C"), ZIndex = 26 })
	stroke(rib, 3)
	otext(rib, { name = "SoonText", text = "COMING SOON", x = 0, y = 0, w = math.floor((SW - 8) * 1.3), h = PHONE and 26 or 34,
		size = PHONE and 18 or 24, sw = 6, sh = 2, z = 27 })
end

-- ===== the claim bar (bottom) =====
local BY = SY + ST_H + GAP
local bar = ctx.card(panel, X0, BY, FULLW, BAR_H, "dark", { name = "ClaimBar", noShine = true })
local bfw, bfh = FULLW - 8, BAR_H - 8
local cPW = PHONE and 340 or 420
local cPH = bfh - (PHONE and 12 or 20)
local tS = PHONE and 44 or 72
img(bar.face, IC_TIMER, { Name = "TimerIcon", Position = UDim2.fromOffset(12, (bfh - tS) / 2), Size = UDim2.fromOffset(tS, tS), ZIndex = 10 })
local bTX = 12 + tS + 12
local bTW = bfw - bTX - cPW - 26
local _, setStatus = otext(bar.face, { name = "StatusText", text = "", x = bTX, y = PHONE and 4 or 12, w = bTW, h = PHONE and 34 or 50, size = PHONE and 24 or 34,
	sw = 8, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
local _, setProg = otext(bar.face, { name = "ProgressText", text = "", x = bTX, y = PHONE and 36 or 62, w = bTW, h = PHONE and 26 or 36, size = PHONE and 18 or 24,
	sw = 6, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left, color = K.GOLD })
local claimPill = ctx.pill(bar.face, bfw - cPW - 12, math.floor((bfh - cPH) / 2), cPW, cPH, "Do all the steps!",
	{ pal = "grey", size = PHONE and 24 or 32, name = "ClaimRolls", noCascade = true, z = 12 })
local claimPulse = new("UIScale", { Name = "ReadyPulse", Scale = 1 }, claimPill.pop)

-- ===== state =====
local function stepDone(key)
	if key == "group" then return groupOn and player:GetAttribute("InviteStep_Group") == true end
	return player:GetAttribute(steps[key] and steps[key].def.attr or "InviteStep_Invite") == true
end
local function inviteDone() return player:GetAttribute("InviteStep_Invite") == true end
local function activeCount()
	local n, done = 3, 0
	if groupOn then n += 1 end
	if inviteDone() then done += 1 end
	for _, k in ipairs({ "like", "favorite", "group" }) do
		if (k ~= "group" or groupOn) and stepDone(k) then done += 1 end
	end
	return done, n
end
local function timeLeft()
	local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
	if last <= 0 then return 0 end
	return math.max(0, last + COOLDOWN - serverNow())
end
local pending = {}
local claiming = false
local lastState
local function refresh()
	invBadge.Visible = inviteDone()
	invPill.set(inviteDone() and "Invite more!" or "Invite!")
	for _, k in ipairs({ "like", "favorite", "group" }) do
		local s = steps[k]
		if k ~= "group" or groupOn then
			local d = stepDone(k)
			s.badge.Visible = d
			if not pending[k] then
				ctx.setPal(s.pill, d and "grey" or "gold")
				s.pill.set(d and "Done!" or s.def.btn)
			end
		end
	end
	local done, n = activeCount()
	local left = timeLeft()
	local state
	if left > 0 then
		state = "wait"
		setStatus("Claimed!")
		setProg("10 more every 24 hours")
		claimPill.set("Next in " .. hms(left))
	elseif done < n then
		state = "locked"
		setStatus("10 FREE rolls!")
		setProg(string.format("Do ALL steps: %d/%d done", done, n))
		claimPill.set("Do all the steps!")
	else
		state = "ready"
		setStatus("Ready to claim!")
		setProg("All steps done!")
		if not claiming then claimPill.set("CLAIM 10 ROLLS") end
	end
	if state ~= lastState then
		lastState = state
		ctx.setPal(claimPill, state == "ready" and "lime" or "grey")
		claimPulse.Scale = 1
	end
	-- HUD dot on the Free Rolls button: the 10 rolls are up for grabs (24 h passed)
	local hud = player:FindFirstChildOfClass("PlayerGui") and player:FindFirstChildOfClass("PlayerGui"):FindFirstChild("HUD")
	local btn = hud and hud:FindFirstChild("Icon")
	if btn and btn:IsA("GuiObject") then
		local dot = btn:FindFirstChild("RewardsDot")
		if not dot then
			dot = new("Frame", { Name = "RewardsDot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16),
				Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = hex("F2423C"), ZIndex = (btn.ZIndex or 1) + 5 }, btn)
			new("UIAspectRatioConstraint", { AspectRatio = 1 }, dot)
			corner(dot, 999)
			stroke(dot, 2.5)
			new("TextLabel", { Name = "Bang", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "!", TextScaled = true,
				Font = K.FONT, TextColor3 = Color3.new(1, 1, 1), ZIndex = (btn.ZIndex or 1) + 6 }, dot)
		end
		dot.Visible = left <= 0
	end
	return state
end

local function fireStep(key)
	if remote then remote:FireServer("step", key) end
end
-- invite: Roblox's own prompt; done when the prompt closes with someone invited
local inviteOpenedAt
SocialService.GameInvitePromptClosed:Connect(function(sender, recipientIds)
	if sender ~= player then return end
	local sent = type(recipientIds) == "table" and #recipientIds > 0
	-- some platforms report an empty list even after sending; a prompt kept open a few seconds counts too (honor system)
	local engaged = inviteOpenedAt ~= nil and (os.clock() - inviteOpenedAt) >= 4
	inviteOpenedAt = nil
	if sent or engaged then
		if not inviteDone() then fireStep("invite") ctx.toast("Invite sent! Step done!", hex("1FAA50")) end
	elseif not inviteDone() then
		ctx.toast("Invite a friend to finish this step!", NAVY)
	end
end)
invPill.btn.Activated:Connect(function()
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			inviteOpenedAt = os.clock()
			local ok = pcall(function() SocialService:PromptGameInvite(player) end)
			if not ok then inviteOpenedAt = nil ctx.toast("Invites aren't available right now", NAVY) end
		else
			ctx.toast("Invites aren't available on this device", NAVY)
		end
	end)
end)
-- like: no Roblox API can check a like, so it's a hint + honor system
steps.like.pill.btn.Activated:Connect(function()
	if stepDone("like") or pending.like then return end
	pending.like = true
	steps.like.pill.set("...")
	ctx.toast("Tap 👍 on the game page!", NAVY)
	task.delay(2.5, function()
		pending.like = nil
		fireStep("like")
		task.delay(0.6, refresh)
	end)
end)
-- favorite: Roblox's real favorite prompt (v46 flow)
local function isFavorited()
	local ok, fav = pcall(function() return AvatarEditorService:GetFavorite(game.PlaceId, Enum.AvatarItemType.Asset) end)
	return ok and fav == true
end
local function promptFavorite()
	if isFavorited() then return true end
	local done, result = false, nil
	local conn = AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(r) done = true result = r end)
	local ok = pcall(function() AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true) end)
	if not ok then conn:Disconnect() return false end
	local t0 = os.clock()
	while not done and os.clock() - t0 < 30 do task.wait(0.1) end
	conn:Disconnect()
	task.wait(0.5)
	return isFavorited() or result == Enum.AvatarPromptResult.Success
end
steps.favorite.pill.btn.Activated:Connect(function()
	if stepDone("favorite") or pending.favorite then return end
	pending.favorite = true
	steps.favorite.pill.set("...")
	task.spawn(function()
		local fav = promptFavorite()
		pending.favorite = nil
		if fav then fireStep("favorite") ctx.toast("Thanks for the favorite! Step done!", hex("1FAA50"))
		else ctx.toast("Tap the star to favorite the game!", NAVY) end
		task.delay(0.6, refresh)
		refresh()
	end)
end)
-- group: server-checked (IsInGroup); "COMING SOON" while ShopConfig.GroupId == 0
steps.group.pill.btn.Activated:Connect(function()
	if not groupOn then ctx.toast("The group is coming soon!", NAVY) return end
	if stepDone("group") or pending.group then return end
	pending.group = true
	steps.group.pill.set("...")
	task.spawn(function()
		local ok = pcall(function() return game:GetService("GroupService"):PromptJoinAsync(GROUP) end)
		if not ok then ctx.toast("Join the group from the game page!", NAVY) end
		if remote then remote:FireServer("group") end
		task.wait(2)
		pending.group = nil
		refresh()
		if not stepDone("group") and ok then ctx.toast("Join the group to finish this step!", NAVY) end
	end)
end)
-- claim
claimPill.btn.Activated:Connect(function()
	local st = refresh()
	if st == "wait" then ctx.toast("Next 10 rolls in " .. hms(timeLeft()) .. "!", NAVY) return end
	if st == "locked" then ctx.toast("Do ALL the steps to get your 10 rolls!", NAVY) return end
	if claiming or not remote then return end
	claiming = true
	claimPill.set("...")
	remote:FireServer("claim")
	task.delay(5, function() if claiming then claiming = false refresh() end end)
end)
if remote then
	remote.OnClientEvent:Connect(function(status, a)
		claiming = false
		if status == "claimed" then
			K.sfx("Claim", 0.6)
			ctx.toast("+" .. tostring(a or REWARD) .. " Rolls! Spend them in Roll!", hex("1FAA50"))
		elseif status == "wait" then
			ctx.toast("Next 10 rolls in " .. hms(tonumber(a) or 0) .. "!", NAVY)
		elseif status == "steps" then
			ctx.toast("Do ALL the steps to get your 10 rolls!", NAVY)
		else
			ctx.toast("That didn't work, try again!", NAVY)
		end
		refresh()
	end)
end
for _, a in ipairs({ "InviteStep_Invite", "InviteStep_Like", "InviteStep_Favorite", "InviteStep_Group", "InviteRollsLastClaim" }) do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end

local function onOpen()
	if legacy then legacy.Visible = false end
	refresh()
	task.spawn(function()
		if not stepDone("favorite") and isFavorited() then fireStep("favorite") end
		if groupOn and not stepDone("group") and remote then remote:FireServer("group") end
	end)
end
ctx.opts.onOpen = onOpen
refresh()
-- 1 Hz: the countdown, the HUD dot, and a gentle pulse on CLAIM 10 ROLLS when it's ready
task.spawn(function()
	local up = false
	while gui.Parent do
		refresh()
		if lastState == "ready" and gui.Enabled and not K.reduced() then
			up = not up
			K.tween(claimPulse, 0.5, { Scale = up and 1.05 or 1 })
		elseif claimPulse.Scale ~= 1 then
			claimPulse.Scale = 1
		end
		task.wait(1)
	end
end)
ctx.ready()
