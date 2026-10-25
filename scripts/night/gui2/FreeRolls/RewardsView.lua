-- RewardsView v2 (Tab, gui2 lane, Oct 14 2026): FULL redesign of the "Free Rolls!" panel.
-- Look: the left half is a big GIFT: a gold hero card wrapped in a red ribbon cross with the invite art on rays where the
-- ribbons meet, "INVITE FRIENDS", and a pink Invite! pill; three dice sit on the gift and hop in turn (the signature).
-- Right: the step cards (FAVORITE THE GAME with the star, JOIN THE GROUP with the group icon) each with a GO / DONE chip,
-- a step tracker ("STEPS 1/2" with ribbon segments), and the prize card: "10 FREE ROLLS" on spinning rays, the timer chip
-- and the CLAIM pill (lime + pulsing when ready). Claiming bursts a fistful of dice out of the prize card.
-- Same logic as v48/v224 (kept line for line below the layout): InviteRewards remote ("step", key) / ("group") / ("claim")
-- and its answers; InviteStep_Invite / _Favorite / _Group, InviteRollsLastClaim (server clock, 24 h); Roblox's own invite,
-- favorite and group prompts; "COMING SOON" while ShopConfig.GroupId == 0; the red dot on the HUD Free Rolls button.
-- No DataStore code. Custom icons only. ROLLBACK: put the previous RewardsView back (ServerStorage.SOPvNNN_Removed).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local function svc(n) local ok, s = pcall(function() return game:GetService(n) end) return ok and s or nil end
local SocialService = svc("SocialService")
local AvatarEditorService = svc("AvatarEditorService")
local TweenService = game:GetService("TweenService")

local K = require(RS:WaitForChild("SopUI"))
local DP = require(RS:WaitForChild("DeviceProfile"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then
	legacy.Visible = false
	-- the hidden legacy frame still carries Roblox emoji glyphs; blank them so none can ever show
	for _, d in ipairs(legacy:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
			for _, cp in utf8.codes(d.Text) do if cp > 127 then d.Text = "" break end end
		end
	end
end
local ART = K.Art
local hex, NAVY, WHITE = K.hex, K.NAVY, K.WHITE
local INK = hex("15131F")
local otext, frame, corner, stroke, img, new, ptext = K.otext, K.frame, K.corner, K.stroke, K.img, K.new, K.ptext
local ICON = {
	cur_roll = "rbxassetid://132034209438504",
	cur_roll2 = "rbxassetid://133169358013720",
	cur_roll3 = "rbxassetid://116623951073670",
	ui_star_fav = "rbxassetid://83348063130072",
	ui_group = "rbxassetid://96989933570121",
	ui_lock = "rbxassetid://73745952581785",
	ui_check = "rbxassetid://130526356070677",
	hud_timer = "rbxassetid://80031726661097",
}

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

local PHONE = DP.IsPhone
local W = PHONE and 900 or 980
local H = PHONE and 396 or 580
local ctx = K.panel(gui, { W = W, H = H, phoneH = H, title = "Free Rolls!", icon = ART.ic_invite, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 78, displayOrder = math.max(gui.DisplayOrder, 192) })
local panel = ctx.panel
local IW, IH = W - 10, H - 10

-- looping motion while open
local loops = {}
local function loop(obj, prop, from, to, t, style, rev, delay, startAt)
	table.insert(loops, { obj = obj, prop = prop, from = from, to = to, t = t, style = style or Enum.EasingStyle.Linear, rev = rev or false, delay = delay or 0, startAt = startAt or 0 })
end
local loopToken = 0
local function stopLoops() loopToken += 1 for _, l in ipairs(loops) do if l.tw then l.tw:Cancel() l.tw = nil end l.obj[l.prop] = l.from end end
local function startLoops()
	stopLoops()
	if K.reduced() then return end
	local my = loopToken
	for _, l in ipairs(loops) do
		l.obj[l.prop] = l.from
		local function go()
			if my ~= loopToken then return end
			l.tw = TweenService:Create(l.obj, TweenInfo.new(l.t, l.style, Enum.EasingDirection.Out, -1, l.rev, l.delay), { [l.prop] = l.to })
			l.tw:Play()
		end
		if l.startAt > 0 then task.delay(l.startAt, go) else go() end
	end
end

local function doneBadge(parent, x, y, s, z)
	local b = frame(parent, { Name = "DoneBadge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(s, s),
		BackgroundColor3 = WHITE, ZIndex = z or 30, Visible = false })
	corner(b, s / 2) stroke(b, 3)
	K.grad(b, "green")
	img(b, ICON.ui_check, { Name = "Check", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = (z or 30) + 1 })
	return b
end

-- ===== 1. the GIFT: INVITE FRIENDS hero (left) =====
local GX, GY = PHONE and 20 or 24, PHONE and 50 or 60
local GW = PHONE and 340 or 420
local GH = IH - GY - (PHONE and 12 or 20)
local inv = ctx.card(panel, GX, GY, GW, GH, "gold", { name = "InviteCard", hero = true })
local gfw, gfh = GW - 8, GH - 8
-- ribbon cross (red bands, ink edges) under the art
local RB = PHONE and 40 or 54
local vband = frame(inv.face, { Name = "RibbonV", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -4), Size = UDim2.new(0, RB, 1, 8), BackgroundColor3 = WHITE, ZIndex = 3 })
stroke(vband, 3) K.grad(vband, "red", 0)
local hcy = math.floor(gfh * (PHONE and 0.50 or 0.48))
local hband = frame(inv.face, { Name = "RibbonH", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0, hcy), Size = UDim2.new(1, 8, 0, RB), BackgroundColor3 = WHITE, ZIndex = 3 })
stroke(hband, 3) K.grad(hband, "red")
-- bow: two loops + knot on top of the cross
local bow = frame(inv.face.Parent, { Name = "Bow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(GW / 2, 2), Size = UDim2.fromOffset(PHONE and 120 or 150, PHONE and 52 or 64), ZIndex = 40 })
for _, side in ipairs({ -1, 1 }) do
	local lp = frame(bow, { Name = "Loop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * (PHONE and 30 or 38), 0.5, 0), Size = UDim2.fromOffset(PHONE and 58 or 72, PHONE and 38 or 46),
		Rotation = side * 18, BackgroundColor3 = WHITE, ZIndex = 40 })
	corner(lp, 20) stroke(lp, 4) K.grad(lp, "red")
	local hole = frame(lp, { Name = "Hole", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.34), BackgroundColor3 = hex("C8172E"), ZIndex = 41 })
	corner(hole, 10)
end
local knot = frame(bow, { Name = "Knot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PHONE and 30 or 36, PHONE and 30 or 36), BackgroundColor3 = WHITE, ZIndex = 42 })
corner(knot, 10) stroke(knot, 4) K.grad(knot, "red")
loop(bow, "Rotation", -4, 4, 1.2, Enum.EasingStyle.Sine, true)
-- the invite art where the ribbons meet
local artS = PHONE and 92 or 132
ctx.art(inv, gfw / 2, hcy, artS * 1.9, 0.55, artS * 1.4, { gfw / 2 - artS / 2, hcy - artS / 2, artS, artS }, ART.ic_invite)
otext(inv.face, { name = "InviteTitle", text = "INVITE FRIENDS", x = 0, y = PHONE and 26 or 38, w = gfw, h = PHONE and 34 or 50, size = PHONE and 30 or 44, sw = 10, sh = 4, z = 12 })
otext(inv.face, { name = "InviteSub", text = "Send an invite to a friend!", x = 0, y = hcy + artS / 2 + (PHONE and 4 or 10), w = gfw, h = PHONE and 22 or 30, size = PHONE and 17 or 23, sw = 6, sh = 2, z = 12 })
local invPW, invPH = PHONE and 200 or 250, PHONE and 52 or 70
local invPill = ctx.pill(inv.face, math.floor((gfw - invPW) / 2), gfh - invPH - (PHONE and 10 or 18), invPW, invPH, "Invite!",
	{ pal = "pink", size = PHONE and 24 or 30, name = "Invite", noCascade = true, z = 14 })
local invBadge = doneBadge(inv.face.Parent, GW - 26, 26, PHONE and 38 or 50, 45)
-- signature: three dice on the gift, hopping in turn (hop 10 px + squash on landing, every 3 s)
local DS = PHONE and 34 or 46
local dicePos = { { 0.11, 0.905 }, { 0.89, 0.905 }, { 0.84, 0.34 } }
local dice = {}
for i, p in ipairs(dicePos) do
	local holder = frame(inv.face, { Name = "Die" .. i, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(p[1], 0, p[2], DS / 2), Size = UDim2.fromOffset(DS, DS), ZIndex = 16 })
	local sh = frame(holder, { Name = "Shadow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.new(0.8, 0, 0, 7), BackgroundColor3 = hex("0A0A19"), BackgroundTransparency = 0.7, ZIndex = 16 })
	corner(sh, 4)
	local die = img(holder, i == 2 and ICON.cur_roll2 or ICON.cur_roll, { Name = "Dice", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 1), Rotation = (i - 2) * 12, ZIndex = 17 })
	loop(die, "Position", UDim2.fromScale(0.5, 1), UDim2.new(0.5, 0, 1, -10), 0.16, Enum.EasingStyle.Quad, true, 2.68, (i - 1) * 0.5)
	local sq = new("UIScale", { Scale = 1 }, holder)
	loop(sq, "Scale", 1, 1.08, 0.16, Enum.EasingStyle.Quad, true, 2.68, (i - 1) * 0.5)
	dice[i] = holder
end

-- ===== 2. the steps (right, stacked) =====
local RX = GX + GW + (PHONE and 16 or 20)
local RW = IW - RX - (PHONE and 20 or 24)
local SH_ = PHONE and 80 or 112
local SG = PHONE and 10 or 14
local steps = {}
local STEPS = {
	{ key = "favorite", attr = "InviteStep_Favorite", t = "FAVORITE THE GAME", s = "Tap the star!", btn = "GO!", pal = "purple", icon = ICON.ui_star_fav },
	{ key = "group", attr = "InviteStep_Group", t = "JOIN THE GROUP", s = "Join our group!", btn = "GO!", pal = "green", icon = ICON.ui_group },
}
for i, st in ipairs(STEPS) do
	local y = GY + (i - 1) * (SH_ + SG)
	local c = ctx.card(panel, RX, y, RW, SH_, st.pal, { name = "Step" .. i })
	local fw, fh = RW - 8, SH_ - 8
	local cs = fh - (PHONE and 16 or 22)
	local chip = frame(c.face, { Name = "IconChip", Position = UDim2.fromOffset(PHONE and 8 or 12, math.floor((fh - cs) / 2)), Size = UDim2.fromOffset(cs, cs), BackgroundColor3 = WHITE, ZIndex = 10 })
	corner(chip, cs / 2) stroke(chip, 3)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("E9ECF5")) }, chip)
	local icon = img(chip, st.icon, { Name = "StepIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), ZIndex = 11 })
	local tx = (PHONE and 8 or 12) + cs + (PHONE and 10 or 14)
	local pW, pH = PHONE and 92 or 118, PHONE and 44 or 56
	local _, setT = otext(c.face, { name = "StepTitle", text = st.t, x = tx, y = PHONE and 8 or 16, w = fw - tx - pW - 18, h = PHONE and 28 or 36, size = PHONE and 19 or 23, sw = 7, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
	local _, setS = otext(c.face, { name = "StepSub", text = st.s, x = tx, y = PHONE and 38 or 54, w = fw - tx - pW - 18, h = PHONE and 22 or 28, size = PHONE and 16 or 20, sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left })
	local pill = ctx.pill(c.face, fw - pW - (PHONE and 8 or 12), math.floor((fh - pH) / 2), pW, pH, st.btn, { pal = "gold", size = PHONE and 20 or 24, name = "StepBtn", noCascade = true, z = 14 })
	local badge = doneBadge(c.face.Parent, (PHONE and 8 or 12) + cs, math.floor((SH_ - cs) / 2) + cs - 2, PHONE and 30 or 38, 45)
	steps[st.key] = { card = c, pill = pill, badge = badge, setT = setT, setS = setS, icon = icon, def = st }
	for w_ in string.gmatch(st.t, "%S+") do end
	-- long titles fit the space left of the pill
	local lbl = c.face:FindFirstChild("StepTitle")
	if lbl then local tw = K.textW(lbl.Text, lbl.TextSize) if tw > lbl.Size.X.Offset * 0.92 then local ns = math.floor(lbl.TextSize * lbl.Size.X.Offset * 0.92 / tw)
		lbl.TextSize = ns local dr = c.face:FindFirstChild("StepTitleDrop") if dr then dr.TextSize = ns end end end
end
local groupOn = GROUP ~= 0
if not groupOn then
	local g = steps.group
	ctx.setPal(g.card, "grey")
	g.setS("")
	ctx.setPal(g.pill, "dark")
	g.pill.set("SOON")
	g.icon.Image = ICON.ui_lock
	local rib = frame(g.card.face, { Name = "ComingSoon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.45, 0, 1, PHONE and -18 or -22),
		Size = UDim2.new(0, PHONE and 200 or 220, 0, PHONE and 24 or 30), Rotation = -6, BackgroundColor3 = WHITE, ZIndex = 26 })
	corner(rib, 8) stroke(rib, 3) K.grad(rib, "red")
	otext(rib, { name = "SoonText", text = "COMING SOON", x = 0, y = 0, w = PHONE and 200 or 220, h = PHONE and 24 or 30, size = PHONE and 16 or 20, sw = 5, sh = 2, z = 27 })
end

-- ===== 3. the prize card: 10 FREE ROLLS + tracker + timer + CLAIM =====
local PY = GY + 2 * (SH_ + SG)
local PH_ = IH - PY - (PHONE and 12 or 20)
local bar = ctx.card(panel, RX, PY, RW, PH_, "dark", { name = "ClaimBar", hero = true })
local bfw, bfh = RW - 8, PH_ - 8
local prS = PHONE and 70 or 104
ctx.art(bar, 14 + prS / 2, PHONE and 46 or 66, prS * 1.9, 0.5, prS * 1.4, { 14, (PHONE and 46 or 66) - prS / 2, prS, prS }, ICON.cur_roll3, { raySpeed = 7 })
local ptx = 14 + prS + 12
local _, setStatus = otext(bar.face, { name = "StatusText", text = "", x = ptx, y = PHONE and 8 or 14, w = bfw - ptx - 10, h = PHONE and 32 or 46, size = PHONE and 26 or 38, sw = 8, sh = 3, z = 12, alignX = Enum.TextXAlignment.Left })
local _, setProg = otext(bar.face, { name = "ProgressText", text = "", x = ptx, y = PHONE and 40 or 62, w = bfw - ptx - 10, h = PHONE and 22 or 30, size = PHONE and 16 or 22, sw = 5, sh = 2, z = 12, alignX = Enum.TextXAlignment.Left, color = K.GOLD })
-- step tracker: ribbon segments (one per step)
local segs = {}
local function buildSegs(n)
	for _, s in ipairs(segs) do s:Destroy() end
	segs = {}
	local tw = bfw - ptx - 14
	local sw = math.floor((tw - (n - 1) * 6) / n)
	for i = 1, n do
		local sg = frame(bar.face, { Name = "Seg" .. i, Position = UDim2.fromOffset(ptx + (i - 1) * (sw + 6), PHONE and 66 or 98), Size = UDim2.fromOffset(sw, PHONE and 12 or 16), BackgroundColor3 = WHITE, ZIndex = 12 })
		corner(sg, 6) stroke(sg, 2.5)
		new("UIGradient", { Name = "G", Rotation = 90, Color = K.seq(K.cols3("grey"), { 0, 0.55, 1 }) }, sg)
		segs[i] = sg
	end
end
local cPH = PHONE and 50 or 70
local cPW = PHONE and 250 or 230
local claimPill = ctx.pill(bar.face, bfw - cPW - (PHONE and 8 or 14), bfh - cPH - (PHONE and 8 or 14), cPW, cPH, "Do all the steps!",
	{ pal = "grey", size = PHONE and 22 or 24, name = "ClaimRolls", noCascade = true, z = 14 })
local claimPulse = new("UIScale", { Name = "ReadyPulse", Scale = 1 }, claimPill.pop)
local chipX = PHONE and 30 or 40
local tChipW = bfw - cPW - (PHONE and 8 or 14) - 12 - chipX
local tChip = frame(bar.face, { Name = "TimerChip", Position = UDim2.fromOffset(chipX, bfh - cPH - (PHONE and 8 or 14) + (PHONE and 6 or 10)), Size = UDim2.fromOffset(tChipW, cPH - (PHONE and 12 or 20)), BackgroundColor3 = WHITE, ZIndex = 12 })
corner(tChip, 14) stroke(tChip, 3)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(WHITE, hex("F3F5FA")) }, tChip)
img(tChip, ICON.hud_timer, { Name = "TimerIcon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(PHONE and 40 or 50, PHONE and 40 or 50), ZIndex = 14 })
local timerText = ptext(tChip, { name = "TimerText", text = "24H", x = PHONE and 22 or 28, y = 0, w = tChipW - (PHONE and 26 or 32), h = cPH - (PHONE and 12 or 20), size = PHONE and 16 or 17, color = NAVY, z = 13 })
local function setTimer(t) timerText.Text = t end

-- ===== state =====
local function stepDone(key)
	if key == "group" then return groupOn and player:GetAttribute("InviteStep_Group") == true end
	return player:GetAttribute(steps[key] and steps[key].def.attr or "InviteStep_Invite") == true
end
local function inviteDone() return player:GetAttribute("InviteStep_Invite") == true end
local function activeCount()
	local n, done = 2, 0 -- invite + favorite (+ group when it exists)
	if groupOn then n += 1 end
	if inviteDone() then done += 1 end
	for _, k in ipairs({ "favorite", "group" }) do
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
	for _, k in ipairs({ "favorite", "group" }) do
		local s = steps[k]
		if k ~= "group" or groupOn then
			local d = stepDone(k)
			s.badge.Visible = d
			if not pending[k] then
				ctx.setPal(s.pill, d and "grey" or "gold")
				s.pill.set(d and "DONE" or s.def.btn)
			end
		end
	end
	local done, n = activeCount()
	local left = timeLeft()
	local state
	if #segs ~= n then buildSegs(n) end
	for i, sg in ipairs(segs) do
		local gg = sg:FindFirstChild("G")
		if gg then gg.Color = K.seq(K.cols3(i <= done and "gold" or "grey"), { 0, 0.55, 1 }) end
	end
	if left > 0 then
		state = "wait"
		setStatus("CLAIMED!")
		setProg("10 more every 24 hours")
		setTimer("NEXT IN " .. hms(left))
		claimPill.set("Come back soon!")
	elseif done < n then
		state = "locked"
		setStatus("10 FREE ROLLS")
		setProg(string.format("STEPS %d/%d DONE", done, n))
		setTimer("EVERY 24 HOURS")
		claimPill.set("Do all the steps!")
	else
		state = "ready"
		setStatus("10 FREE ROLLS")
		setProg("ALL STEPS DONE!")
		setTimer("READY NOW!")
		if not claiming then claimPill.set("CLAIM 10 ROLLS!") end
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
local function onInviteClosed(sender, recipientIds)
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
end
if SocialService then pcall(function() SocialService.GameInvitePromptClosed:Connect(onInviteClosed) end) end
invPill.btn.Activated:Connect(function()
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService and SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			inviteOpenedAt = os.clock()
			local ok = pcall(function() SocialService:PromptGameInvite(player) end)
			if not ok then inviteOpenedAt = nil ctx.toast("Invites aren't available right now", NAVY) end
		else
			ctx.toast("Invites aren't available on this device", NAVY)
		end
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
	local okC, conn = pcall(function() return AvatarEditorService.PromptSetFavoriteCompleted:Connect(function(r) done = true result = r end) end)
	if not okC or not conn then return false end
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
			if not K.reduced() then
				-- dice burst out of the prize card
				local ap, as = bar.slot.AbsolutePosition, bar.slot.AbsoluteSize
				ctx.fx:burst(ctx.overlay, ICON.cur_roll, ap + Vector2.new(as.X * 0.2, as.Y * 0.4), ctx.fitScale.Scale, 12)
				ctx.fx:burst(ctx.overlay, ART.fx_sparkle, ap + Vector2.new(as.X * 0.2, as.Y * 0.4), ctx.fitScale.Scale)
			end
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
ctx.opts.onOpen = function() onOpen() startLoops() end
ctx.opts.onClose = function() stopLoops() end
player:GetAttributeChangedSignal("ReducedMotion"):Connect(function() if gui.Enabled then startLoops() end end)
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
