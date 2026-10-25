-- SOPStreaks (ReplicatedStorage ModuleScript) — Tab, lane C, Oct 14 2026. KNOCK STREAKS & BOUNTIES (night/SURPRISE.md).
-- Pure rules shared by StreakServer and StreakClient. Tune everything here.
local S = {}

S.Config = {
	BountyAt = 3,          -- knocks in one life to become the bounty
	BountyBase = 50,       -- cash at BountyAt
	BountyStep = 25,       -- + per extra knock
	BountyMax = 250,
	CalloutFrom = 3,       -- everyone sees "<name> is on a ..." from this streak up
	TagMaxDistance = 250,  -- the bounty tag is visible this far (through walls)
}

-- streak tiers (count -> banner); between tiers the banner shows the count ("4 KNOCKS!")
S.Tiers = {
	[2] = { text = "DOUBLE KNOCK!", color = Color3.fromRGB(255, 212, 59) },
	[3] = { text = "TRIPLE KNOCK!", color = Color3.fromRGB(255, 154, 46) },
	[5] = { text = "RAMPAGE!", color = Color3.fromRGB(242, 66, 60), call = "%s is on a RAMPAGE! (5 knocks)" },
	[7] = { text = "UNSTOPPABLE!", color = Color3.fromRGB(169, 92, 245), call = "%s is UNSTOPPABLE! (7 knocks)" },
	[10] = { text = "GODLIKE!", color = Color3.fromRGB(47, 212, 192), call = "%s is GODLIKE! (10 knocks)" },
}

function S.tier(n)
	local best = nil
	for k, v in pairs(S.Tiers) do
		if n >= k and (not best or k > best.at) then best = { at = k, text = v.text, color = v.color } end
	end
	return best
end

-- what the streaker's own banner says for this count (nil for a single knock)
function S.banner(n)
	if n < 2 then return nil end
	local t = S.Tiers[n]
	if t then return t.text, t.color end
	local b = S.tier(n)
	return string.format("%d KNOCKS!", n), b and b.color or S.Tiers[2].color
end

-- the server-wide callout for this count (nil = nobody else is told)
function S.callout(name, n)
	if n < S.Config.CalloutFrom then return nil end
	if n == S.Config.BountyAt then return string.format("%s got a TRIPLE KNOCK! BOUNTY on their head!", name) end
	local t = S.Tiers[n]
	if t and t.call then return string.format(t.call, name) end
	return nil -- quiet between tiers (no spam)
end

function S.bounty(n)
	local c = S.Config
	if n < c.BountyAt then return 0 end
	return math.min(c.BountyMax, c.BountyBase + c.BountyStep * (n - c.BountyAt))
end

-- the same pass multipliers the game's KO coins use (CoinHandler: Double Coins x2, VIP x1.5)
function S.payout(amount, doubleCoins, vip)
	local r = amount
	if doubleCoins then r *= 2 end
	if vip then r = math.floor(r * 1.5) end
	return r
end

return S
