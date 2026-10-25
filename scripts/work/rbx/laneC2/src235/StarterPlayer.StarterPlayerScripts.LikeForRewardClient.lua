-- v224 (Tab, Oct 13 2026): DISABLED. It paid 500 Cash on the client's word (exploitable) and rewarding likes breaks Roblox's rules.
-- The Free Rolls panel never showed its LikeFrame since v48. Re-enable only with a server-verifiable condition.
--!strict
-- LIKE FOR REWARD - CLIENT
-- Instead of building a floating button, this client waits for the ClaimButton
-- inside StarterGui.BrainrotUI.LikeFrame to be clicked (that's the imported UI).

local CLIENT_CONFIG = {
	GAME_ID = 71329827356964,
	REMOTE_REQUEST_NAME = "LikeRewardRequest",
	REMOTE_RESPONSE_NAME = "LikeRewardResponse",
	AUTO_PROMPT_FAVORITE = true,
	DEBUG = false,
}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local remotesFolder = ReplicatedStorage:WaitForChild("LikeRewardRemotes", 30)
if not remotesFolder then warn("[LikeReward Client] remotes folder missing"); return end
local requestRemote = remotesFolder:WaitForChild(CLIENT_CONFIG.REMOTE_REQUEST_NAME, 10)
local responseRemote = remotesFolder:WaitForChild(CLIENT_CONFIG.REMOTE_RESPONSE_NAME, 10)
if not requestRemote or not responseRemote then warn("[LikeReward Client] remotes missing"); return end

-- Find the ClaimButton inside the imported BrainrotUI.LikeFrame
local brainrotUI = playerGui:WaitForChild("BrainrotUI", 10)
if not brainrotUI then warn("[LikeReward Client] BrainrotUI missing"); return end
local likeFrame = brainrotUI:WaitForChild("LikeFrame", 10)
if not likeFrame then warn("[LikeReward Client] LikeFrame missing"); return end
local claimBtn = likeFrame:WaitForChild("ClaimButton", 10)
if not claimBtn then warn("[LikeReward Client] ClaimButton missing"); return end

local isChecking = false
local isClaimed = false

local function setLabel(text)
	local lbl = claimBtn:FindFirstChildOfClass("TextLabel")
	if lbl then
		lbl.Text = text
	elseif claimBtn:IsA("TextButton") then
		claimBtn.Text = text
	end
end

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

claimBtn.MouseButton1Click:Connect(function()
	if isClaimed or isChecking then return end
	isChecking = true
	setLabel("Checking...")

	local playerLiked = false
	if CLIENT_CONFIG.AUTO_PROMPT_FAVORITE then
		playerLiked = promptFavorite()
	else
		playerLiked = isFavorited() -- v46: never claim without a real favorite
	end

	requestRemote:FireServer(playerLiked)

	task.delay(15, function()
		if isChecking then
			isChecking = false
			setLabel("Try again")
		end
	end)
end)

responseRemote.OnClientEvent:Connect(function(status, rewardType, rewardAmount)
	isChecking = false
	if status == "success" then
		isClaimed = true
		local amt = rewardAmount or 0
		setLabel("CLAIMED +" .. tostring(amt))
	elseif status == "already_claimed" then
		isClaimed = true
		setLabel("ALREADY CLAIMED")
	elseif status == "not_liked" then
		setLabel("LIKE THE GAME FIRST")
		task.delay(3, function() if not isClaimed then setLabel("CLAIM") end end)
	elseif status == "cooldown" then
		setLabel("WAIT...")
		task.delay(3, function() if not isClaimed then setLabel("CLAIM") end end)
	elseif status == "grant_failed" or status == "error" then
		setLabel("ERROR")
		task.delay(3, function() if not isClaimed then setLabel("CLAIM") end end)
	end
end)

if CLIENT_CONFIG.DEBUG then print("[LikeReward Client] Loaded, waiting on ClaimButton click.") end