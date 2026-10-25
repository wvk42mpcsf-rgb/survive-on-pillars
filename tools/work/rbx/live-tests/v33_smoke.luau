local SSS=game:GetService("ServerScriptService"); local RS=game:GetService("ReplicatedStorage")
print("PlaceVersion", game.PlaceVersion)
local kh=SSS:FindFirstChild("KitHandler")
print("KitHandler reads RollLuck", kh and kh.Source:find('GetAttribute%("RollLuck"%)') ~= nil, kh and kh.Enabled)
local pm=SSS:FindFirstChild("PotionManager") print("PotionManager sets RollLuck", pm and pm.Source:find('SetAttribute%("RollLuck"') ~= nil)
local ok=pcall(require, SSS.DataSaveCore) print("DataSaveCore require", ok)
local ok2=pcall(require,RS.SopUI) print("require SopUI", ok2)
return game.PlaceVersion
