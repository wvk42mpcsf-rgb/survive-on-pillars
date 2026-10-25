print("PlaceVersion", game.PlaceVersion)
local s = game.StarterGui.QuestsGUI.QuestsView.Source
print("v54 quests", s:find("QUEST_PALS", 1, true) ~= nil, "xp", s:find("98735241979275", 1, true) ~= nil, "claim remote", s:find("ClaimDailyQuest", 1, true) ~= nil, "disabled", game.StarterGui.QuestsGUI.QuestsView.Disabled)
local hs = game.StarterGui.HUD.HudSkin.Source
print("v53 kept", hs:find("124958364850954", 1, true) ~= nil, hs:find("AmountView", 1, true) ~= nil)
local RS = game:GetService("ReplicatedStorage")
print("SopUI loads", (pcall(require, RS.SopUI)), "remotes", RS:FindFirstChild("DailyQuestUpdate") ~= nil, RS:FindFirstChild("ClaimDailyQuest") ~= nil)
