print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("v59", SSS.ItemHandler.Source:find("table.clear(lastUse)", 1, true) ~= nil, SSS.RoundSystem.Source:find("dropped with Backspace", 1, true) ~= nil, SSS.CenterLootSpawner.Source:find("handle.Anchored = true", 1, true) ~= nil, SSS.KitManager.Source:find("playerKits[p] = nil", 1, true) ~= nil, SSS.WaterDeath.Source:find("underwater[p] = nil", 1, true) ~= nil)
print("kept", SSS.RoundSystem.Source:find("earlyOut", 1, true) ~= nil, SSS:FindFirstChild("AbilityFX") ~= nil, "DataSaveCore", SSS:FindFirstChild("DataSaveCore") ~= nil)
