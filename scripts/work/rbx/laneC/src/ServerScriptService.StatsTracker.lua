local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")

local elimEvent = SSS:WaitForChild("PlayerEliminated", 30)
if not elimEvent then
	warn("[StatsTracker] PlayerEliminated never appeared - stats will not track")
	return
end

elimEvent.Event:Connect(function(targetPlayer, knockerPlayer)
	if targetPlayer and targetPlayer:IsA("Player") then
		targetPlayer:SetAttribute("Deaths", (targetPlayer:GetAttribute("Deaths") or 0) + 1)
	end
	if knockerPlayer and knockerPlayer:IsA("Player") and knockerPlayer ~= targetPlayer then
		knockerPlayer:SetAttribute("Eliminations", (knockerPlayer:GetAttribute("Eliminations") or 0) + 1)
	end
end)

print("[StatsTracker] Ready.")
