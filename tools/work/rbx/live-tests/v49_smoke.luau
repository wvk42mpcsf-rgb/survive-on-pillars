print("PlaceVersion", game.PlaceVersion)
local RS = game:GetService("ReplicatedStorage")
local s = RS.SopUI.Source
print("SopUI v49", s:find("v49: header icon", 1, true) ~= nil, "loads", (pcall(require, RS.SopUI)))
local SSS = game:GetService("ServerScriptService")
print("v48 intact", SSS:FindFirstChild("InviteRewards") ~= nil, RS:FindFirstChild("InviteRewards") ~= nil, game.StarterGui.BrainrotUI.RewardsView.Source:find("SOP Test v48", 1, true) ~= nil)
print("v47 settings", SSS.DataManager.Source:find("settings", 1, true) ~= nil, "v43 CombatUtil", SSS:FindFirstChild("CombatUtil") ~= nil)
