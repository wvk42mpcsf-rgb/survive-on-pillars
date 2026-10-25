print("PlaceVersion", game.PlaceVersion)
local rui=game:GetService("StarterGui").RollUI
local v=rui:FindFirstChild("RollView")
local o=rui:FindFirstChild("RollViewV37")
print("RollView v38", v and v.Source:find("v38: centre on the TRUE screen centre") ~= nil, v and v.Enabled,
  "DUR 3.0/2.0", v and v.Source:find("normal = 3.0, fast = 2.0") ~= nil, "OddsPop", v and v.Source:find("OddsCatch") ~= nil, "buildReel", v and v.Source:find("buildReel") ~= nil)
print("RollViewV37 kept disabled", o ~= nil and o.Enabled == false, "V36 disabled", rui:FindFirstChild("RollViewV36") ~= nil and rui.RollViewV36.Enabled == false)
print("PerformRoll rate limit unchanged", game:GetService("ServerScriptService").KitHandler.Source:find('rateLimit%(player, "PerformRoll", 3, 1%)') ~= nil)
print("require SopUI", (pcall(require, game:GetService("ReplicatedStorage").SopUI)))
return game.PlaceVersion
