-- WaterImmune — shared water-survival meter used by kits like Swimmer.
-- The meter is a per-round pool of SECONDS. While it lasts, the player survives
-- water (both the base water plane and the rising sudden-death water).
-- It does NOT refill mid-round — leaving the water keeps whatever is left.
-- It resets to full only at the start of a new round.

local WaterImmune = {}

WaterImmune.METER_MAX = 5 -- v67 (Nguyen 3:27 PM Oct 10: 5 s, was 4): seconds of water survival per round
WaterImmune.KITS = { Swimmer = true } -- kits that get the water meter

-- Drain the meter by `dt` seconds. Returns true if the player is spared
-- (they still had meter), false if they've run out and should die.
function WaterImmune:trySurvive(player, dt)
	if not player then return false end
	local remaining = player:GetAttribute("WaterMeter")
	if type(remaining) ~= "number" or remaining <= 0 then
		return false
	end
	player:SetAttribute("WaterMeter", math.max(0, remaining - (dt or 0.3)))
	return true
end

-- Reset the meter for the round based on the player's kit.
function WaterImmune:resetForRound(player, kitName)
	if not player then return end
	if WaterImmune.KITS[kitName] then
		player:SetAttribute("WaterMeter", WaterImmune.METER_MAX)
	else
		player:SetAttribute("WaterMeter", 0)
	end
end

return WaterImmune
