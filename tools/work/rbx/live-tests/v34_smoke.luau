print("PlaceVersion", game.PlaceVersion)
local v=game:GetService("StarterGui").InventoryGUI:FindFirstChild("ItemsView")
print("ItemsView v34", v and v.Source:find("Daily Rewards %+ Pass!") ~= nil, v and not v.Source:find("in rounds!"), v and v.Enabled)
print("KitHandler RollLuck", game:GetService("ServerScriptService").KitHandler.Source:find("RollLuck") ~= nil)
print("require SopUI", (pcall(require, game:GetService("ReplicatedStorage").SopUI)))
return game.PlaceVersion
