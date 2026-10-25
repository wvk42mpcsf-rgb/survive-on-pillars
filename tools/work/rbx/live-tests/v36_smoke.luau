print("PlaceVersion", game.PlaceVersion)
local v=game:GetService("StarterGui").RollUI:FindFirstChild("RollView")
print("RollView v36", v and v.Source:find("showLuck") ~= nil, v and v.Enabled)
local SSS=game:GetService("ServerScriptService")
print("server v33/v35", SSS.KitHandler.Source:find("RollLuck") ~= nil, SSS.PotionManager.Source:find("v35") ~= nil)
print("require SopUI", (pcall(require, game:GetService("ReplicatedStorage").SopUI)))
return game.PlaceVersion
