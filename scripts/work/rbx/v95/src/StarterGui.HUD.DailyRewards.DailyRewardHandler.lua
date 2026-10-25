-- Daily Rewards client handler: live countdown, exit button, claim button
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local panel = script.Parent
local nextReward = panel:FindFirstChild("NextReward")
local exitBtn = panel:FindFirstChild("Exit")
local claimBtn = panel:FindFirstChild("ClaimAll")

local claimEvent = ReplicatedStorage:WaitForChild("ClaimDailyReward", 5)
local player = Players.LocalPlayer

-- ===== Countdown to midnight =====
local function timeUntilMidnight()
	-- v46: the server resets at midnight UTC, so count down to UTC midnight (was the phone's local midnight)
	return 86400 - (os.time() % 86400)
end

local function formatHMS(sec)
	sec = math.max(0, math.floor(sec))
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	local s = sec % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function streakSuffix()
	local streak = player:GetAttribute("DailyRewardStreak") or 0
	local today = os.date("!%Y-%m-%d")
	local last = player:GetAttribute("DailyRewardLastClaimDate")
	local claimedToday = last == today
	-- v73: a missed day resets the server's streak to day 1, so show day 1
	if not claimedToday and type(last) == "string" and last ~= "" and last ~= os.date("!%Y-%m-%d", os.time() - 86400) then streak = 0 end
	local shown = claimedToday and streak or (streak + 1)
	local dayInCycle = ((math.max(shown, 1) - 1) % 7) + 1
	return "  ·  Day " .. dayInCycle .. "/7 (Streak " .. math.max(shown, 1) .. ")"
end

if nextReward then
	task.spawn(function()
		while nextReward.Parent do
			local remaining = timeUntilMidnight()
			local claimedToday = player:GetAttribute("DailyRewardLastClaimDate") == os.date("!%Y-%m-%d")
			if claimedToday then
				nextReward.Text = "Next Reward: " .. formatHMS(remaining) .. streakSuffix()
			else
				nextReward.Text = "DAILY REWARD READY!" .. streakSuffix()
			end
			task.wait(1)
		end
	end)
end

-- ===== Exit button =====
if exitBtn then
	exitBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)
end

-- ===== Claim button =====
if claimBtn then
	claimBtn.MouseButton1Click:Connect(function()
		if not player then return end
		if claimEvent then
			claimEvent:FireServer()
			claimBtn.Text = "..."
			-- reset no matter what the server answers (or if it silently rejects)
			task.delay(2, function()
				if claimBtn.Text == "..." then claimBtn.Text = "CLAIM" end
			end)
		end
	end)
end

if claimEvent then
	claimEvent.OnClientEvent:Connect(function(action, dayIndex, rewardLabel, streak)
		if action == "Claimed" then
			if nextReward then
				nextReward.Text = "CLAIMED DAY " .. tostring(dayIndex) .. ": " .. tostring(rewardLabel)
					.. "  ·  Streak " .. tostring(streak or 0)
			end
			if claimBtn then
				claimBtn.Text = "CLAIMED!"
				task.delay(2, function() claimBtn.Text = "CLAIM" end)
			end
		end
	end)
end