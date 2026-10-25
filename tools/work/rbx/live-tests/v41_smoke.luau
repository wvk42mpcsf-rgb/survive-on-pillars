print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local dm = SSS.DataManager.Source
print("v41 resetdata lock", dm:find("RESETDATA_OWNER_ID = 681077373", 1, true) ~= nil, dm:find("player.UserId ~= RESETDATA_OWNER_ID", 1, true) ~= nil)
print("DataSaveCore present", SSS:FindFirstChild("DataSaveCore") ~= nil, "legendaryPityCounter x3", select(2, dm:gsub("legendaryPityCounter", "")) == 3)
print("v40 kept", SSS.KitHandler.Source:find("resetPityCounters", 1, true) == nil)
return game.PlaceVersion
