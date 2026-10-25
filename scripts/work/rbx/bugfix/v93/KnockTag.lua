-- KnockTag — records WHO most recently knocked a player (pushed them off),
-- so RoundSystem can credit eliminations. A knock "expires" after a few seconds.
local KnockTag = {}

KnockTag.WINDOW = 6 -- seconds a knock stays "fresh"

-- knocker = the Player who pushed; target = the character/part being pushed
-- v61 (Tab, Oct 10 2026): a bot can push too (knocker = the bot's Model). Its push is recorded as UserId 0, so the
-- last pusher really is the bot and nobody gets credit (bots earn nothing). LastHitBy (the knocker's character name)
-- lets a bot remember who hit it last.
function KnockTag:tag(targetModel, knocker)
	if not targetModel or not knocker then return end
	local isPlayer = typeof(knocker) == "Instance" and knocker:IsA("Player")
	targetModel:SetAttribute("LastKnocker", isPlayer and knocker.UserId or 0)
	targetModel:SetAttribute("LastKnockTime", os.clock())
	local who = isPlayer and knocker.Character or knocker
	if typeof(who) == "Instance" and who ~= targetModel then
		targetModel:SetAttribute("LastHitBy", who.Name)
		targetModel:SetAttribute("LastHitTime", os.clock())
	end
end

-- Returns the Player who last knocked this model within the window, or nil.
function KnockTag:getLast(targetModel)
	if not targetModel then return nil end
	local uid = targetModel:GetAttribute("LastKnocker")
	local t = targetModel:GetAttribute("LastKnockTime")
	if not uid or not t then return nil end
	if os.clock() - t > KnockTag.WINDOW then return nil end
	if uid == 0 then return nil end
	return game.Players:GetPlayerByUserId(uid)
end

return KnockTag
