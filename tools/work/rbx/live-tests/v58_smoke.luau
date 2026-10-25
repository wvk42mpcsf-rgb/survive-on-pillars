print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("v58", SSS.RoundSystem.Source:find("earlyOut", 1, true) ~= nil, SSS.ItemHandler.Source:find("RoundFrozen", 1, true) ~= nil, SSS.KitAbilityHandler.Source:find("RoundFrozen", 1, true) ~= nil, SSS.DataManager.Source:find("next(releasing)", 1, true) ~= nil, SSS.ShopPurchaseHandler.Source:find("already owns", 1, true) ~= nil)
print("kept", SSS:FindFirstChild("AbilityFX") ~= nil, SSS.KitAbilityHandler.Source:find("castEv", 1, true) ~= nil, "DataSaveCore", SSS:FindFirstChild("DataSaveCore") ~= nil)
