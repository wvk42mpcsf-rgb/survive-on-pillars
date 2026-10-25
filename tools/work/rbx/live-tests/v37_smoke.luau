print("PlaceVersion", game.PlaceVersion)
local rui=game:GetService("StarterGui").RollUI
local v=rui:FindFirstChild("RollView")
local o=rui:FindFirstChild("RollViewV36")
print("RollView v37", v and v.Source:find("RollView v37") ~= nil, v and v.Enabled, "noFree", v and v.Source:find("FreePill") == nil)
print("RollViewV36 kept disabled", o ~= nil and o.Enabled == false)
local ok, m = pcall(function() return game:GetService("AssetService") end)
print("ClaimDailyRoll server code still there", game:GetService("ServerScriptService"):FindFirstChild("KitHandler").Source:find("ClaimDailyRoll") ~= nil)
print("require SopUI", (pcall(require, game:GetService("ReplicatedStorage").SopUI)))
return game.PlaceVersion
