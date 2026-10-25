local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 5))

local updateEvent = RS:WaitForChild("DailyQuestUpdate", 5)
local claimEvent = RS:WaitForChild("ClaimDailyQuest", 5)
local PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 30)
local RollSpent = SSS:FindFirstChild("RollSpent")
local RoundWon = SSS:FindFirstChild("RoundWon")

local quests = {
	{id="elim", name="Knock Out", desc="Knock 3 players off pillars", goal=3, rewardCash=150, rewardXP=300, rewardRolls=1},
	{id="roll", name="Roll Master", desc="Use the roll 3 times", goal=3, rewardCash=100, rewardXP=200, rewardRolls=1},
	{id="win", name="Champion", desc="Win 1 round", goal=1, rewardCash=250, rewardXP=500, rewardRolls=2},
}

local DAY_SECONDS = 86400

local function getDay()
	return math.floor(os.time() / DAY_SECONDS)
end

local function ensureDay(player)
	local day = getDay()
	if player:GetAttribute("QuestDay") ~= day then
		for _, q in ipairs(quests) do
			player:SetAttribute("Quest_" .. q.id, 0)
			player:SetAttribute("QuestClaimed_" .. q.id, false)
		end
		player:SetAttribute("QuestDay", day)
	end
end

local function getProgress(player, id)
	ensureDay(player)
	return player:GetAttribute("Quest_" .. id) or 0
end

local function setProgress(player, id, value)
	ensureDay(player)
	player:SetAttribute("Quest_" .. id, value)
end

local function isClaimed(player, id)
	ensureDay(player)
	return player:GetAttribute("QuestClaimed_" .. id) == true
end

local function setClaimed(player, id)
	ensureDay(player)
	player:SetAttribute("QuestClaimed_" .. id, true)
end

local function sendUpdate(player)
	ensureDay(player)
	local payload = {}
	for _, q in ipairs(quests) do
		table.insert(payload, {
			id = q.id,
			name = q.name,
			desc = q.desc,
			progress = getProgress(player, q.id),
			goal = q.goal,
			rewardCash = q.rewardCash,
			rewardXP = q.rewardXP,
			rewardRolls = q.rewardRolls,
			claimed = isClaimed(player, q.id),
		})
	end
	updateEvent:FireClient(player, payload)
end

-- Hook: eliminations
if PlayerEliminated then
	PlayerEliminated.Event:Connect(function(targetPlayer, knockerPlayer)
		if knockerPlayer and knockerPlayer ~= targetPlayer then
			local cur = getProgress(knockerPlayer, "elim")
			if cur < 3 then
				setProgress(knockerPlayer, "elim", cur + 1)
				sendUpdate(knockerPlayer)
			end
		end
	end)
end

-- Hook: rolls spent
if RollSpent then
	RollSpent.Event:Connect(function(player)
		local cur = getProgress(player, "roll")
		if cur < 3 then
			setProgress(player, "roll", cur + 1)
			sendUpdate(player)
		end
	end)
end

-- Hook: wins
if RoundWon then
	RoundWon.Event:Connect(function(player)
		local cur = getProgress(player, "win")
		if cur < 1 then
			setProgress(player, "win", cur + 1)
			sendUpdate(player)
		end
	end)
end

-- Claiming
if claimEvent then
	claimEvent.OnServerEvent:Connect(function(player, id)
		if not AntiCheat:isSane(player) then return end
		if not AntiCheat:rateLimit(player, "ClaimQuest", 4, 5) then return end

		local q = nil
		for _, quest in ipairs(quests) do
			if quest.id == id then q = quest break end
		end
		if not q then return end
		-- v94: a refused claim re-sends the list. After the daily reset (00:00 UTC = 8 PM ET) the panel still showed
		-- yesterday's numbers and a "Claim" button that silently did nothing, because only a new KO / roll / win sent an update.
		if isClaimed(player, id) then sendUpdate(player) return end
		if getProgress(player, id) < q.goal then sendUpdate(player) return end

		setClaimed(player, id)

		-- Give cash, XP, rolls via shared helpers
		ServerUtil:addCoins(player, q.rewardCash)
		ServerUtil:addAttribute(player, "BattlePassXP", q.rewardXP, 0)
		ServerUtil:addAttribute(player, "Rolls", q.rewardRolls, 0)

		sendUpdate(player)
	end)
end

-- Initialize all players
for _, player in ipairs(Players:GetPlayers()) do
	ensureDay(player)
	task.delay(1, function() sendUpdate(player) end)
end
Players.PlayerAdded:Connect(function(player)
	task.delay(1, function() sendUpdate(player) end)
end)

-- v94: push the fresh quests to everyone in the server at the daily reset, so the panel shows 0/3 (and no stale Claim)
-- without waiting for the next KO / roll / win. Same reset rule as before (ensureDay); only players whose data has loaded.
task.spawn(function()
	local lastDay = getDay()
	while true do
		task.wait(20)
		local d = getDay()
		if d ~= lastDay then
			lastDay = d
			for _, p in ipairs(Players:GetPlayers()) do
				if p:GetAttribute("DataLoaded") == true then pcall(sendUpdate, p) end
			end
		end
	end
end)

local DataLoadedEvent = SSS:FindFirstChild("DataLoadedEvent")
if DataLoadedEvent then
	DataLoadedEvent.Event:Connect(function(player)
		ensureDay(player)
		sendUpdate(player)
	end)
end
