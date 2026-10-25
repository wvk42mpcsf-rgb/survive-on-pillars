print("PlaceVersion", game.PlaceVersion)
local SSS=game:GetService("ServerScriptService")
print("PotionManager v35", SSS.PotionManager.Source:find('effect == "luck" and player:GetAttribute%("RollLuck"%) ~= nil') ~= nil, SSS.PotionManager.Enabled)
local v=game:GetService("StarterGui").InventoryGUI:FindFirstChild("ItemsView")
print("ItemsView v35", v and v.Source:find("already has a luck potion") ~= nil, v and v.Enabled)
print("KitHandler RollLuck", SSS.KitHandler.Source:find("RollLuck") ~= nil)
return game.PlaceVersion
