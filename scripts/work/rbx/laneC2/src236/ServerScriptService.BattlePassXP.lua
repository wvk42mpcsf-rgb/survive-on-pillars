-- BattlePassXP (ServerScriptService Script) - Tab, lane C, Oct 14 2026. Battle pass XP for PLAYING (BATTLE-PASS-SPEC S3).
-- Server only; nothing the client says is read. Listens, never changes the round:
--   round played  +60  when you leave a round (eliminated or round over) after >= 30 s in it AND you moved >= 25 studs or
--                      knocked someone off. AFK (attribute AFKMode) = 0.
--   survival      +1 per 5 s alive in the round after GO! (RoundFrozen false), max 60 per round
--   knock-off     +30 per credited knock-off (PlayerEliminated knocker = you; bots count as victims), max 5 per round
--   first win     +250 on your first win of the UTC day (attribute BP_FirstWinDay, saved by DataManager's BP_* sweep)
--   (the normal +250 per win stays in RoundSystem; daily quests and the XP Potion stay where they are)
-- At the end of each round the player's tally is published as attribute BattlePassRoundXP (not saved) for the "+145 XP" pop.
-- XP goes through ServerUtil:addAttribute(player, "BattlePassXP", n, 0), exactly like RoundSystem's win XP.
-- RoundSystem / WaterDeath / KillPlane are not touched.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))
local BPData = require(RS:WaitForChild("BattlePassData", 10))
local X = BPData.XP

local live = {} -- [player] = { t0, goAt, frozenSince, frozenTotal, dist, lastPos, knocks, knockXP }
-- v236 (Tab, lane A, reviewer fix): knock-off XP is counted per ROUND, not per "still in the round": this tally is reset only
-- when your next round starts, so knocks credited after you fell (last-hitter credit) still count toward the 5-per-round cap.
local roundKnocks = {} -- [player] = credited knock-offs since your last round started

local function addXP(player, n)
	if n <= 0 or player.Parent ~= Players then return end
	if not player:GetAttribute("DataLoaded") then return end -- never grant on top of a profile that is not loaded
	ServerUtil:addAttribute(player, "BattlePassXP", n, 0)
end

local function root(player)
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function startRound(player)
	local now = os.clock()
	roundKnocks[player] = 0
	local r = root(player)
	live[player] = {
		t0 = now, frozen = player:GetAttribute("RoundFrozen") == true, frozenSince = now, frozenTotal = 0,
		dist = 0, lastPos = r and r.Position or nil, knocks = 0, knockXP = 0, xp = 0,
	}
end

local function finishRound(player)
	local s = live[player]
	live[player] = nil
	if not s then return end
	local now = os.clock()
	if s.frozen then s.frozenTotal += now - s.frozenSince end
	local total = s.xp
	if player:GetAttribute("AFKMode") ~= true then
		local inRound = now - s.t0
		local played = inRound - s.frozenTotal
		if inRound >= X.MinRoundSeconds and (s.dist >= X.MinMoveStuds or s.knocks > 0) then
			addXP(player, X.RoundPlayed)
			total += X.RoundPlayed
		end
		local surv = math.min(X.SurvivalCap, math.floor(math.max(0, played) / X.SurvivalEvery))
		if s.dist < X.MinMoveStuds and s.knocks == 0 then surv = 0 end -- standing still the whole round earns nothing
		addXP(player, surv)
		total += surv
	end
	player:SetAttribute("BattlePassRoundXP", total)
end

local function hook(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if player:GetAttribute("InRound") == true then
			if not live[player] then startRound(player) end
		else
			finishRound(player)
		end
	end)
	player:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		local s = live[player]
		if not s then return end
		local f = player:GetAttribute("RoundFrozen") == true
		if f == s.frozen then return end
		local now = os.clock()
		if s.frozen then s.frozenTotal += now - s.frozenSince else s.frozenSince = now end
		s.frozen = f
		local r = root(player)
		s.lastPos = r and r.Position or s.lastPos -- placement teleports don't count as movement
	end)
	if player:GetAttribute("InRound") == true then startRound(player) end
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerRemoving:Connect(function(p) live[p] = nil roundKnocks[p] = nil end) -- leaving mid-round earns nothing for that round

-- movement sampler (cheap: once a second, only players in a round)
task.spawn(function()
	while true do
		task.wait(1)
		for player, s in pairs(live) do
			if not s.frozen then
				local r = root(player)
				if r then
					local p = r.Position
					if s.lastPos then
						local d = (p - s.lastPos).Magnitude
						if d < 60 then s.dist += d end -- a teleport/respawn jump is not "moving"
					end
					s.lastPos = p
				end
			end
		end
	end
end)

-- knock-offs: the same bindable that pays KO coins / Eliminations / quest steps (credited to the v229 last hitter)
task.spawn(function()
	local ev = SSS:WaitForChild("PlayerEliminated", 30)
	if not ev then warn("[BattlePassXP] no PlayerEliminated bindable; knock-off XP off") return end
	ev.Event:Connect(function(victim, knocker)
		if typeof(knocker) ~= "Instance" or not knocker:IsA("Player") or knocker == victim then return end
		local s = live[knocker]
		if s then s.knocks += 1 end
		-- v236: the cap reads the per-round tally, so it also holds for a knocker who already fell (pushed someone, then fell)
		local n = (roundKnocks[knocker] or 0) + 1
		roundKnocks[knocker] = n
		if n > X.KnockOffCapPerRound then return end
		if s then s.xp += X.KnockOff end
		addXP(knocker, X.KnockOff)
	end)
end)

-- first win of the UTC day
task.spawn(function()
	local ev = SSS:WaitForChild("RoundWon", 30)
	if not ev then warn("[BattlePassXP] no RoundWon bindable; first-win XP off") return end
	ev.Event:Connect(function(plr)
		if typeof(plr) ~= "Instance" or not plr:IsA("Player") then return end
		local day = math.floor(os.time() / 86400)
		if plr:GetAttribute("BP_FirstWinDay") == day then return end
		if not plr:GetAttribute("DataLoaded") then return end
		plr:SetAttribute("BP_FirstWinDay", day)
		addXP(plr, X.FirstWinOfDay)
		local s = live[plr]
		if s then s.xp += X.FirstWinOfDay end
	end)
end)
