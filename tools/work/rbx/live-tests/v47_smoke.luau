print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local rs = SSS.RoundSystem.Source
print("afk order", rs:find("local AntiCheat", 1, true) < rs:find("settingsUpdate.OnServerEvent", 1, true), "skip recount", rs:find("countSkipVotes", 1, true) ~= nil, "nil guard", rs:find("if not model then return end -- v47", 1, true) ~= nil)
local dm = SSS.DataManager.Source
print("settings field", dm:find("settings = {}, -- v47", 1, true) ~= nil, "store name kept", dm:find("SurviveOnPillars_PlayerData_v1", 1, true) ~= nil, "v41 lock", dm:find("RESETDATA_OWNER_ID = 681077373", 1, true) ~= nil)
print("PurchaseHandler disabled", SSS.PurchaseHandler.Disabled)
print("client save", game.StarterGui.SettingsGUI.SettingsController.Source:find("v47: settings are saved", 1, true) ~= nil)
print("core intact", SSS.DataSaveCore ~= nil, "killstreak gone", SSS:FindFirstChild("KillStreakSystem") == nil, "TEST_MODE", rs:find("local TEST_MODE = true", 1, true) ~= nil)
local okC = pcall(require, SSS.DataSaveCore); print("DataSaveCore loads", okC)
return game.PlaceVersion
