-- BadgeManager: server-authoritative Roblox badge awards for milestones.
-- Only awards the badges configured below. Safe: pcall-guarded, idempotent,
-- and never awards a badge twice within a session.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")

local BadgeManager = {}

-- CONFIG: set real badge IDs here (create them on the Creator Dashboard).
-- 0 = disabled; the code will not attempt to award that badge.
BadgeManager.CONFIG = {
	-- Awarded the first time a player obtains a CELESTIAL rarity blessing.
	CelestialBlessing = 0,
}

-- Session cache: [userId] = { [badgeId] = true }. Cleared on leave.
local awardedCache = {}

local function getCache(player)
	local c = awardedCache[player.UserId]
	if not c then c = {}; awardedCache[player.UserId] = c end
	return c
end

-- Award a badge by CONFIG key. Returns true only if AwardBadge was called
-- and did not error. BadgeService treats an already-owned badge as success,
-- so this is safe to call repeatedly.
function BadgeManager:award(player, key)
	if not player or not player.Parent then return false end
	local badgeId = self.CONFIG[key]
	if not badgeId or badgeId <= 0 then return false end

	local cache = getCache(player)
	if cache[badgeId] then return false end
	cache[badgeId] = true -- mark BEFORE the async calls so a double-fire can't double-award

	-- Skip the network call if they already own it.
	local okOwns, owns = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, badgeId)
	end)
	if okOwns and owns then return false end

	local ok = pcall(function()
		BadgeService:AwardBadge(player.UserId, badgeId)
	end)
	if ok then
		print("[BadgeManager] awarded '" .. key .. "' to " .. player.Name)
	end
	return ok
end

Players.PlayerRemoving:Connect(function(player)
	awardedCache[player.UserId] = nil
end)

return BadgeManager