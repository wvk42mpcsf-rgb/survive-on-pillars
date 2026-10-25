print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
print("crown", SSS.WinnerCrown.Source:find("CROWN_PARTS", 1, true) ~= nil, "v74 kept", SSS.RoundSystem.Source:find("lastWaterPct", 1, true) ~= nil, "v73 kept", SSS.DataManager.Source:find("saveBusy", 1, true) ~= nil)
task.wait(2)
print("script errors", #errs)
return #errs
