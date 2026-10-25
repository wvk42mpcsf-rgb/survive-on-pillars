print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local RS = game:GetService("ReplicatedStorage")
local ok, IC = pcall(require, SSS:WaitForChild("ItemCap", 5))
print("itemcap", ok, ok and IC.MAX)
print("v60", SSS.KitAbilityHandler.Source:find("judasSpot", 1, true) ~= nil, SSS.ShopPurchaseHandler.Source:find('if item.type == "pass" then return end', 1, true) ~= nil,
  SSS.RoundSystem.Source:find("v60Credited", 1, true) ~= nil, SSS.CenterLootSpawner.Source:find("ItemCap.isFull", 1, true) ~= nil, RS.ShopService.Source:find("Shop.buyPass(legacyItemId)", 1, true) ~= nil)
print("kept", SSS.RoundSystem.Source:find("earlyOut", 1, true) ~= nil, SSS:FindFirstChild("AbilityFX") ~= nil, "DataSaveCore", SSS:FindFirstChild("DataSaveCore") ~= nil, "SpectatorDisabled", SSS.SpectatorHandler.Disabled)
