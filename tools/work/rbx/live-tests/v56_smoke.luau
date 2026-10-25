print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("v56 phantom", SSS.KitAbilityHandler.Source:find("Phased", 1, true) ~= nil, "bots", SSS.BotAI.Source:find("Phased", 1, true) ~= nil, "necro", SSS.Necromancer.Source:find("takes their skeletons", 1, true) ~= nil)
local ka = game.StarterPlayer.StarterPlayerScripts.KitAbilityUI.Source
print("v56 client", ka:find("aimedUserId", 1, true) ~= nil, ka:find("TouchTap", 1, true) ~= nil, ka:find("startGlide", 1, true) ~= nil, game.StarterGui.HitMarker.Source:find("HitFlashGui", 1, true) ~= nil)
print("v55 kept", game.StarterPlayer.StarterPlayerScripts:FindFirstChild("AbilityFeel") ~= nil, game.StarterGui.RoundUILocalScript.Source:find("popupSeq", 1, true) ~= nil)
print("sloth text", game.ReplicatedStorage.BlessingCatalog.Source:find("move for 6s", 1, true) ~= nil, "DataSaveCore", SSS:FindFirstChild("DataSaveCore") ~= nil)
