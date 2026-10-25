-- RewardsView (Tab, Oct 10 2026, SOP Test v24): the face-with-+ panel (BrainrotUI: favorite-for-reward) in the shop's look, on SopUI,
-- plus an "Invite Friends!" card (Roblox's own invite prompt, SocialService:PromptGameInvite; free, nothing is bought).
-- LOOK-ONLY for the reward: the old BrainrotUI.LikeFrame is kept (hidden; StarterPlayerScripts.LikeForRewardClient still binds to its
-- ClaimButton) and this view runs the same client flow: PromptFavorite / IsFavorited for LikeForRewardClient's GAME_ID, then
-- LikeRewardRemotes.LikeRewardRequest:FireServer(liked), and shows LikeRewardResponse's answer. The server decides and pays
-- (LikeForRewardServer: 500 Cash once per player). The old frame's "FREE BRAINROT! CAPI TACO $150/S" art was a template leftover;
-- this panel shows the real reward.
-- ROLLBACK: BrainrotUI.RewardsView.Disabled = true (the LikeFrame shows again).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local SocialService = game:GetService("SocialService")

local K = require(RS:WaitForChild("SopUI"))
local player = Players.LocalPlayer
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
local legacy = gui:FindFirstChild("LikeFrame")
if legacy then legacy.Visible = false end
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, img, new = K.otext, K.frame, K.corner, K.stroke, K.img, K.new

local GAME_ID = 71329827356964 -- LikeForRewardClient.CLIENT_CONFIG.GAME_ID
local REWARD_TEXT = "+500" -- LikeForRewardServer.SERVER_CONFIG.REWARD_AMOUNT (cash)

local ctx = K.panel(gui, { W = 960, H = 560, phoneH = 370, title = "Free Rewards!", icon = ART.ic_invite, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 78, displayOrder = math.max(gui.DisplayOrder, 192) })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 560) - 10
local TOPY = PHONE and 48 or 60
local BH = DH - TOPY - 18

-- hero: the reward + Claim!
local HW = 380
local hero = ctx.card(panel, 20, TOPY, HW, BH, "gold", { name = "RewardCard", hero = true })
local fw = HW - 8
local icS = PHONE and 110 or 180
local cy = PHONE and 84 or 140
ctx.art(hero, fw / 2, cy, icS * 1.9, 0.55, icS * 1.4, { fw / 2 - icS / 2, cy - icS / 2, icS, icS }, ART.cash3 or ART.cash2 or K.Icon.cash)
otext(hero.face, { name = "RewardAmount", text = REWARD_TEXT, x = 0, y = cy + icS / 2 - (PHONE and 8 or 4), w = fw, h = PHONE and 44 or 64, size = PHONE and 40 or 60, sw = 13, sh = 5, z = 10 })
otext(hero.face, { name = "RewardWhat", text = "Cash, free!", x = 0, y = cy + icS / 2 + (PHONE and 32 or 56), w = fw, h = 30, size = PHONE and 20 or 26, sw = 7, sh = 3, z = 10 })
local pillH = PHONE and 56 or 74
local claimPill = ctx.pill(hero.face, 24, BH - 8 - pillH - 14, fw - 48, pillH, "Claim!", { pal = "lime", size = PHONE and 26 or 34, name = "Claim", noCascade = true, pulse = true, z = 12 })

-- right: the steps + invite
local RX = 20 + HW + 16
local RW = 950 - RX - 4
local STEPS = {
	{ t = "Favorite the game!", s = "Tap the star when asked", icon = ART.ic_star, pal = "purple" },
	{ t = "Like the game!", s = "Thumbs up on the game page", icon = ART.ic_check, pal = "sky" },
	{ t = "Join the community!", s = "More free stuff there", icon = ART.ic_profile, pal = "mint" },
}
local SH = math.floor((BH - 3 * 12 - (PHONE and 74 or 108)) / 3)
for i, st in ipairs(STEPS) do
	local c = ctx.card(panel, RX, TOPY + (i - 1) * (SH + 12), RW, SH, st.pal, { name = "Step" .. i, noShine = true })
	local s = math.min(SH - 16, 64)
	img(c.face, st.icon or "", { Name = "StepIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, -2), Size = UDim2.fromOffset(s, s), ZIndex = 10 })
	otext(c.face, { name = "StepTitle", text = st.t, x = s + 22, y = PHONE and math.floor((SH - 8 - 26) / 2) or 6, w = RW - s - 40, h = PHONE and 26 or 34, size = PHONE and 20 or 26, sw = 7, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
	if not PHONE then
		otext(c.face, { name = "StepSub", text = st.s, x = s + 22, y = 40, w = RW - s - 40, h = 22, size = 17, sw = 5, sh = 2, z = 10, alignX = Enum.TextXAlignment.Left })
	end
end
local IH = PHONE and 74 or 108
local inv = ctx.card(panel, RX, TOPY + BH - IH, RW, IH, "pink", { name = "InviteCard" })
local iS = PHONE and 60 or 92
img(inv.face, ART.ic_invite or "", { Name = "InviteIcon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, -2), Size = UDim2.fromOffset(iS, iS), ZIndex = 10 })
otext(inv.face, { name = "InviteTitle", text = "Invite Friends!", x = iS + 16, y = 0, w = RW - iS - 180, h = IH - 8, size = PHONE and 22 or 30, sw = 8, sh = 3, z = 10, alignX = Enum.TextXAlignment.Left })
local invPill = ctx.pill(inv.face, RW - 8 - 140 - 12, math.floor((IH - 8 - (PHONE and 50 or 64)) / 2), 140, PHONE and 50 or 64, "Invite!", { pal = "lime", size = PHONE and 22 or 28, name = "Invite", noCascade = true, z = 12 })

-- ===== the favorite-for-reward flow (LikeForRewardClient's, same remotes) =====
local remotes = RS:WaitForChild("LikeRewardRemotes", 10)
local requestRemote = remotes and remotes:WaitForChild("LikeRewardRequest", 10)
local responseRemote = remotes and remotes:WaitForChild("LikeRewardResponse", 10)
local checking, claimed = false, false
local function setClaim(text, pal) claimPill.set(text) if pal then ctx.setPal(claimPill, pal) end end
-- v46 (Tab, Oct 10 2026): SetCore("PromptFavorite") / GetCore("IsFavorited") aren't real Roblox calls (no prompt ever showed,
-- and it always said "like the game first"). Use AvatarEditorService, on this place's own id (works on Test and the main game).
local AvatarEditorService = game:GetService("AvatarEditorService")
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
claimPill.btn.Activated:Connect(function()
	if claimed then ctx.toast("You already got this reward!", NAVY) return end
	if checking or not requestRemote then return end
	checking = true
	setClaim("Checking...")
	task.spawn(function()
		local liked = promptFavorite()
		requestRemote:FireServer(liked == true)
		task.delay(15, function() if checking then checking = false setClaim("Try again!") end end)
	end)
end)
if responseRemote then
	responseRemote.OnClientEvent:Connect(function(status, rewardType, rewardAmount)
		checking = false
		if status == "success" then
			claimed = true
			setClaim("Claimed!", "grey")
			K.sfx("Claim", 0.6)
			ctx.toast("+" .. tostring(rewardAmount or 0) .. " Cash! Thanks for the favorite!", hex("1FAA50"))
		elseif status == "already_claimed" then
			claimed = true
			setClaim("Claimed!", "grey")
		elseif status == "not_liked" then
			setClaim("Claim!")
			ctx.toast("Favorite the game first, then tap Claim!", NAVY)
		elseif status == "cooldown" then
			setClaim("Claim!")
			ctx.toast("One sec, try again in a moment!", NAVY)
		else
			setClaim("Claim!")
			ctx.toast("That didn't work, try again!", NAVY)
		end
	end)
end

-- ===== invite friends (Roblox's own prompt) =====
invPill.btn.Activated:Connect(function()
	task.spawn(function()
		local okCan, can = pcall(function() return SocialService:CanSendGameInviteAsync(player) end)
		if okCan and can then
			pcall(function() SocialService:PromptGameInvite(player) end)
		else
			ctx.toast("Invites aren't available on this device", NAVY)
		end
	end)
end)

ctx.opts.onOpen = function() if legacy then legacy.Visible = false end end
ctx.ready()
