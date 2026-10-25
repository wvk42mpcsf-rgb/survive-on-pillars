-- AntiCheat: central server-side validation and rate limiting.
-- All gameplay RemoteEvents/RemoteFunctions should validate through this module.

local Players = game:GetService("Players")

local AntiCheat = {}

-- ===== TUNABLE CONFIG =====
-- These are deliberately LENIENT so that normal players (and laggy ones) are
-- never punished. Auto-punishment never happens — the worst case is that an
-- abusive request is ignored for a moment.
AntiCheat.Config = {
	WINDOW = 10,             -- default sliding window (seconds)
	abuseMultiplier = 3,     -- must exceed limit by this much before brief suppression kicks in
	suppressTime = 2,        -- seconds a sustained abuser is briefly ignored (self-healing)
	violationDecay = 20,     -- seconds without a flag before a player's tally starts dropping
}

-- Rate limit storage: [userId][action] = {count = n, reset = timestamp, suppressUntil = t}
local rateStore = {}

local WINDOW = AntiCheat.Config.WINDOW

-- Basic cooldown/rate limiter.
-- Returns true if the action is allowed, false if it should be rejected.
function AntiCheat:rateLimit(player, action, maxUses, window)
	assert(typeof(player) == "Instance" and player:IsA("Player"), "rateLimit requires a Player")
	assert(typeof(action) == "string", "action must be a string")
	assert(typeof(maxUses) == "number", "maxUses must be a number")
	window = window or WINDOW

	local userId = player.UserId
	if not rateStore[userId] then rateStore[userId] = {} end
	local store = rateStore[userId]

	local now = os.clock()
	local entry = store[action]
	if not entry then
		entry = { count = 0, reset = now + window }
		store[action] = entry
	end

	-- If the player is in a short suppression window (only ever set for sustained
	-- abuse, see below), quietly ignore them until it passes.
	if entry.suppressUntil and now < entry.suppressUntil then
		return false
	end

	if now >= entry.reset then
		entry.count = 0
		entry.reset = now + window
	end

	entry.count += 1
	if entry.count > maxUses then
		-- Normal overflow (just a bit over the limit) -> simply reject this call.
		-- Only if they are hammering WAY past the limit do we briefly suppress them.
		if entry.count > maxUses * (AntiCheat.Config.abuseMultiplier or 3) then
			entry.suppressUntil = now + (AntiCheat.Config.suppressTime or 2)
		end
		return false
	end

	return true
end

-- Get character/root with validation.
function AntiCheat:getAliveCharacter(player)
	if not player or not player:IsA("Player") then return nil end
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end

-- Check if player owns a specific tool in character or backpack.
function AntiCheat:ownsTool(player, toolName)
	local char = player.Character
	local backpack = player:FindFirstChild("Backpack")
	for _, container in ipairs({char, backpack}) do
		if container then
			for _, obj in ipairs(container:GetChildren()) do
				if obj:IsA("Tool") and (obj.Name == toolName or obj.ToolTip == toolName) then
					return true
				end
			end
		end
	end
	return false
end

-- Basic sanity: reject if player is not in a valid state.
function AntiCheat:isSane(player)
	if not player or not player:IsA("Player") then return false end
	if not player:GetAttribute("DataLoaded") then return false end
	return true
end

-- Return v if it is a finite number within [min, max], otherwise return nil.
-- Handy for validating any numeric value that arrives from a remote.
function AntiCheat:validNumber(v, min, max)
	if type(v) ~= "number" then return nil end
	if v ~= v or v == math.huge or v == -math.huge then return nil end -- NaN / inf
	if min and v < min then return nil end
	if max and v > max then return nil end
	return v
end

-- Lightweight per-player violation tally (for logging / future moderation).
-- Does NOT auto-punish; it just records so you can inspect suspicious players.
-- Tally decays over time so an innocent player who trips something once doesn't
-- carry a permanent mark.
local violations = {}
function AntiCheat:flag(player, reason)
	if not player or not player:IsA("Player") then return end
	local uid = player.UserId
	local now = os.clock()
	local rec = violations[uid]
	if not rec or (now - rec.time) > AntiCheat.Config.violationDecay then
		rec = { count = 0, time = now }
	end
	rec.count += 1
	rec.time = now
	violations[uid] = rec
	warn(string.format("[AntiCheat] %s flagged (%s) — recent total %d", player.Name, tostring(reason), rec.count))
end

-- Safely ignore a request. Handlers can `return AntiCheat:sink()` for clarity.
function AntiCheat:sink()
	return nil
end

-- Cleanup: without this the rate/violation tables grow forever (one entry per
-- player who ever joined). Keeps the server lean over long sessions.
Players.PlayerRemoving:Connect(function(player)
	rateStore[player.UserId] = nil
	violations[player.UserId] = nil
end)

-- Call this at the top of remote handlers:
-- if not AntiCheat:isSane(player) then return end
-- if not AntiCheat:rateLimit(player, "UseItem", 5, 1) then return end

return AntiCheat
