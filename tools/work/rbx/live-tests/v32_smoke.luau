
local SSS=game:GetService("ServerScriptService"); local RS=game:GetService("ReplicatedStorage")
print("PlaceVersion", game.PlaceVersion)
print("receipt guard", SSS.LeaderboardManager.Source:find("SaveBlocked") ~= nil)
local s=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("KitAbilitySkin") print("KitAbilitySkin", s and #s.Source)
local ok=pcall(require, SSS.DataSaveCore) print("DataSaveCore require", ok)
local ok2,e=pcall(require,RS.SopUI); print("require SopUI", ok2)
return game.PlaceVersion
