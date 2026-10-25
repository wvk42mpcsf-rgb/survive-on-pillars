-- KnockTag — records WHO most recently knocked a player (pushed them off),
-- so RoundSystem can credit eliminations.
-- v229 (Tab, Oct 13 2026; Nguyen 9:45 PM: "the last person to hit you and if you fall off it's their kill no matter what"):
-- the last hitter no longer expires. It stays on the body for the whole life; a new hit from someone else overwrites it.
-- It is cleared when the life ends (a respawn is a fresh body with no record), when a player is placed into a new round
-- (InRound -> true) and when the round resets to the lobby (RoundStateEvent "Intermission"), so one life's hitter never
-- carries into the next. Self-hits never tag (the callers and ItemHandler's v200 wrapper drop them; who ~= targetModel below).
local Players = game:GetService("Players")
local KnockTag = {}

KnockTag.WINDOW = math.huge -- v229: no time limit (was 6 s)
KnockTag.LEGACY_WINDOW = 6 -- the old 6 s, kept for item effects that target "whoever knocked you recently" (Karma Bell)

local ATTRS = { "LastKnocker", "LastKnockTime", "LastHitBy", "LastHitTime" }

-- knocker = the Player who pushed; target = the character/part being pushed
-- v61 (Tab, Oct 10 2026): a bot can push too (knocker = the bot's Model). Its push is recorded as UserId 0, so the
-- last pusher really is the bot and nobody gets credit (bots earn nothing). LastHitBy (the knocker's character name)
-- lets a bot remember who hit it last.
function KnockTag:tag(targetModel, knocker)
	if not targetModel or not knocker then return end
	local isPlayer = typeof(knocker) == "Instance" and knocker:IsA("Player")
	local who = isPlayer and knocker.Character or knocker
	if who == targetModel then return end -- v229: never a self-hit (your own body can't be your own last hitter)
	targetModel:SetAttribute("LastKnocker", isPlayer and knocker.UserId or 0)
	targetModel:SetAttribute("LastKnockTime", os.clock())
	if typeof(who) == "Instance" and who ~= targetModel then
		targetModel:SetAttribute("LastHitBy", who.Name)
		targetModel:SetAttribute("LastHitTime", os.clock())
	end
end

-- Returns the Player who last knocked this model (this life; v229: no time limit unless a window is given), or nil.
-- nil when the last hitter was a bot (bots earn nothing) or has left the server.
function KnockTag:getLast(targetModel, window)
	if not targetModel then return nil end
	local uid = targetModel:GetAttribute("LastKnocker")
	local t = targetModel:GetAttribute("LastKnockTime")
	if not uid or not t then return nil end
	if os.clock() - t > (window or KnockTag.WINDOW) then return nil end
	if uid == 0 then return nil end
	return Players:GetPlayerByUserId(uid)
end

-- v229: wipe a body's hit record (a new life / a new round)
function KnockTag:clear(targetModel)
	if typeof(targetModel) ~= "Instance" then return end
	for _, a in ipairs(ATTRS) do
		if targetModel:GetAttribute(a) ~= nil then targetModel:SetAttribute(a, nil) end
	end
end

-- v229: per-life reset hooks (attribution only; nothing here moves, hurts or times anything)
do
	local function hookPlayer(plr)
		plr:GetAttributeChangedSignal("InRound"):Connect(function()
			if plr:GetAttribute("InRound") == true then pcall(KnockTag.clear, KnockTag, plr.Character) end -- placed into a new round
		end)
	end
	Players.PlayerAdded:Connect(hookPlayer)
	for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
	task.spawn(function()
		local ev = script.Parent and script.Parent:WaitForChild("RoundStateEvent", 60)
		if not (ev and ev:IsA("BindableEvent")) then return end
		ev.Event:Connect(function(state)
			if state ~= "Intermission" then return end -- the round reset to the lobby
			for _, plr in ipairs(Players:GetPlayers()) do pcall(KnockTag.clear, KnockTag, plr.Character) end
			local bots = workspace:FindFirstChild("Bots")
			if bots then for _, b in ipairs(bots:GetChildren()) do pcall(KnockTag.clear, KnockTag, b) end end
		end)
	end)
end

return KnockTag
