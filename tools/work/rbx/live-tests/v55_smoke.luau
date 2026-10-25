print("PlaceVersion", game.PlaceVersion)
local SP = game.StarterPlayer.StarterPlayerScripts
local ru = game.StarterGui.RoundUILocalScript.Source
print("v55 roundui", ru:find("winnerShownAt", 1, true) ~= nil, ru:find("popupSeq", 1, true) ~= nil, ru:find("ELIMINATED", 1, true) ~= nil)
print("v55 feel", SP:FindFirstChild("AbilityFeel") ~= nil, SP:FindFirstChild("HudFeel") ~= nil, SP.KitAbilityUI.Source:find("1 / f", 1, true) ~= nil)
print("v54 kept", game.StarterGui.QuestsGUI.QuestsView.Source:find("QUEST_PALS", 1, true) ~= nil)
local RS = game:GetService("ReplicatedStorage")
print("SopUI loads", (pcall(require, RS.SopUI)), "RoundUIEvent", RS:FindFirstChild("RoundUIEvent") ~= nil, "UseKitAbility", RS:FindFirstChild("UseKitAbility") ~= nil)
