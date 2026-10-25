-- StreakServer (ServerScriptService Script) - Tab, lane C, Oct 14 2026. KNOCK STREAKS & BOUNTIES (night/SURPRISE.md).
-- Only LISTENS to the game's PlayerEliminated event (victimPlayer|nil, knockerPlayer, botModel), already credited to the
-- last hitter (v229). Knockback, hit detection, cooldowns and kill credit are not touched.
-- Player attributes: KnockStreak (this life), Bounty (cash on your head, 0 = none). RemoteEvent SOPStreakEvent tells
-- clients: ("streak", player, count) - ("callout", text) - ("bounty", player, value) - ("claimed", hunter, victim, cash)
-- - ("lost", victim, value).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local Rules = require(RS:WaitForChild("SOPStreaks"))
local ServerUtil = require(SSS:WaitForChild("ServerUtil", 10))

local ev = RS:FindFirstChild("SOPStreakEvent")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "SOPStreakEvent"
	ev.Parent = RS
end

local GOLD = Color3.fromRGB(255, 212, 59)
local INK = Color3.fromRGB(21, 19, 31)

local function removeTag(plr)
	local ch = plr.Character
	local old = ch and ch:FindFirstChild("SOPBountyTag")
	if old then old:Destroy() end
end

local function setTag(plr, value)
	local ch = plr.Character
	local head = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
	if not head then return end
	local bb = ch:FindFirstChild("SOPBountyTag")
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "SOPBountyTag"
		bb.Size = UDim2.fromOffset(150, 42)
		bb.StudsOffset = Vector3.new(0, 3.4, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = Rules.Config.TagMaxDistance
		bb.LightInfluence = 0
		local pill = Instance.new("TextLabel")
		pill.Name = "Pill"
		pill.Size = UDim2.fromScale(1, 1)
		pill.BackgroundColor3 = GOLD
		pill.Font = Enum.Font.FredokaOne
		pill.TextScaled = true
		pill.TextColor3 = INK
		local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0.5, 0) c.Parent = pill
		local s = Instance.new("UIStroke") s.Thickness = 3 s.Color = INK s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border s.Parent = pill
		local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 10) pad.PaddingRight = UDim.new(0, 10) pad.Parent = pill
		pill.Parent = bb
		bb.Parent = ch
	end
	bb.Adornee = head
	bb.Pill.Text = "BOUNTY " .. tostring(value)
end

-- v236 (Tab, lane A, reviewer fix): the BOUNTY only grows from knocking REAL players off (BountyKnocks); bot knocks still
-- count for the streak banners. And a hunter who knocked the same victim within the last 3 minutes gets no bounty cash and
-- no bounty step from them, so two friends (or a main + alt) can't trade bounties back and forth.
local PAIR_COOLDOWN = 180
local lastPair = {} -- ["hunterId:victimId"] = os.clock() of the last credited knock
local function recentPair(hunter, victim)
	local k = tostring(hunter.UserId) .. ":" .. tostring(victim.UserId)
	local t = lastPair[k]
	return t ~= nil and (os.clock() - t) < PAIR_COOLDOWN, k
end
Players.PlayerRemoving:Connect(function(plr)
	local id = tostring(plr.UserId)
	for k in pairs(lastPair) do
		local a, b = string.match(k, "^(%-?%d+):(%-?%d+)$")
		if a == id or b == id then lastPair[k] = nil end
	end
end)

local function reset(plr, why)
	local had = plr:GetAttribute("Bounty") or 0
	plr:SetAttribute("KnockStreak", 0)
	plr:SetAttribute("BountyKnocks", 0)
	plr:SetAttribute("Bounty", 0)
	removeTag(plr)
	return had
end

local function hook(plr)
	plr:SetAttribute("KnockStreak", 0)
	plr:SetAttribute("BountyKnocks", 0)
	plr:SetAttribute("Bounty", 0)
	plr:GetAttributeChangedSignal("InRound"):Connect(function()
		-- into a round = fresh start; out of the round with a bounty and nobody credited = it washes away
		if plr:GetAttribute("InRound") == true then
			reset(plr)
		else
			-- v236: every elimination fires PlayerEliminated (knocker or not), and onEliminated already pays or announces the
			-- lost bounty. Getting here with a bounty left means you SURVIVED (round winner, draw, round end) or left, so it
			-- just clears quietly (no "bounty lost" callout for the winner). The short delay lets a claim land first.
			task.delay(0.25, function()
				if plr.Parent and plr:GetAttribute("InRound") ~= true then reset(plr) end
			end)
		end
	end)
	plr.CharacterAdded:Connect(function()
		-- a kit morph can swap the body mid-round: keep the streak, move the tag; otherwise a new body = a new life
		local b = plr:GetAttribute("Bounty") or 0
		if plr:GetAttribute("InRound") == true then
			if b > 0 then task.defer(setTag, plr, b) end
		else
			reset(plr)
		end
	end)
end
Players.PlayerAdded:Connect(hook)
for _, p in ipairs(Players:GetPlayers()) do hook(p) end

local function onEliminated(victim, knocker, botModel)
	local victimIsPlayer = typeof(victim) == "Instance" and victim:IsA("Player")
	local traded = false
	-- the victim's streak ends; a bounty on them goes to whoever knocked them off
	if victimIsPlayer then
		local bounty = victim:GetAttribute("Bounty") or 0
		local hunter = (typeof(knocker) == "Instance" and knocker:IsA("Player") and knocker ~= victim) and knocker or nil
		reset(victim)
		local pairKey = nil
		if hunter then traded, pairKey = recentPair(hunter, victim) end
		if bounty > 0 then
			if hunter and traded then
				ev:FireAllClients("lost", victim, bounty) -- v236: same hunter + victim within 3 min = no cash
			elseif hunter then
				local cash = Rules.payout(bounty, hunter:GetAttribute("Pass_DoubleCoins") == true, hunter:GetAttribute("Pass_VIPPass") == true)
				pcall(function() ServerUtil:addCoins(hunter, cash) end)
				ev:FireAllClients("claimed", hunter, victim, cash)
			else
				ev:FireAllClients("lost", victim, bounty)
			end
		end
		if pairKey then lastPair[pairKey] = os.clock() end
	end
	-- the knocker's streak grows (only while they are still in the round; never for knocking yourself)
	if typeof(knocker) ~= "Instance" or not knocker:IsA("Player") or knocker == victim then return end
	if not victimIsPlayer and botModel == nil then return end
	if knocker:GetAttribute("InRound") ~= true then return end
	local n = (knocker:GetAttribute("KnockStreak") or 0) + 1
	knocker:SetAttribute("KnockStreak", n)
	if n >= 2 then ev:FireClient(knocker, "streak", knocker, n) end
	-- v236: bounty steps only from real players, and not from the same victim twice within 3 minutes
	if victimIsPlayer and not traded then
		knocker:SetAttribute("BountyKnocks", (knocker:GetAttribute("BountyKnocks") or 0) + 1)
	end
	local b = Rules.bounty(knocker:GetAttribute("BountyKnocks") or 0)
	local nm = knocker.DisplayName or knocker.Name
	local text = Rules.callout(nm, n)
	if text and n == Rules.Config.BountyAt and b <= 0 then text = string.format("%s got a TRIPLE KNOCK!", nm) end
	if text then ev:FireAllClients("callout", text, knocker, n) end
	if b > 0 and b ~= (knocker:GetAttribute("Bounty") or 0) then
		knocker:SetAttribute("Bounty", b)
		setTag(knocker, b)
		ev:FireAllClients("bounty", knocker, b)
	end
end

task.spawn(function()
	local pe = SSS:WaitForChild("PlayerEliminated", 30)
	if not pe then warn("[StreakServer] no PlayerEliminated event; streaks off") return end
	pe.Event:Connect(onEliminated)
end)
