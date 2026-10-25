print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
print("beam", SSS.CenterLootSpawner.Source:find("LootBeam", 1, true) ~= nil, "crown76", SSS.WinnerCrown.Source:find("Point1a", 1, true) ~= nil, "v74 kept", SSS.RoundSystem.Source:find("lastWaterPct", 1, true) ~= nil, "v73 kept", SSS.DataManager.Source:find("saveBusy", 1, true) ~= nil)
task.wait(2)
print("script errors", #errs)
return #errs
