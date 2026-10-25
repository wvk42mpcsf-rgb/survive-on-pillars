-- KnockTag — records WHO most recently knocked a player (pushed them off),
-- so RoundSystem can credit eliminations. A knock "expires" after a few seconds.
local KnockTag = {}

KnockTag.WINDOW = 6 -- seconds a knock stays "fresh"

-- knocker = the Player who pushed; target = the character/part being pushed
function KnockTag:tag(targetModel, knocker)
	if not targetModel or not knocker then return end
	targetModel:SetAttribute("LastKnocker", knocker.UserId)
	targetModel:SetAttribute("LastKnockTime", os.clock())
end

-- Returns the Player who last knocked this model within the window, or nil.
function KnockTag:getLast(targetModel)
	if not targetModel then return nil end
	local uid = targetModel:GetAttribute("LastKnocker")
	local t = targetModel:GetAttribute("LastKnockTime")
	if not uid or not t then return nil end
	if os.clock() - t > KnockTag.WINDOW then return nil end
	return game.Players:GetPlayerByUserId(uid)
end

return KnockTag
