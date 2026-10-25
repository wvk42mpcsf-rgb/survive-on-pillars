print("PlaceVersion", game.PlaceVersion)
local SG = game:GetService("StarterGui")
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
print("oneline", SG.RoundUILocalScript.Source:find("fitPopupText", 1, true) ~= nil, "placing", SG.RoundUILocalScript.Source:find("PopupSubText", 1, true) ~= nil, "v80 kept", SG.RoundUILocalScript.Source:find("SOP_RoundMemo", 1, true) ~= nil, "v81 kept", SG.ControlSystem.Source:find("HELP_SIZE", 1, true) ~= nil)
task.wait(2)
print("script errors", #errs)
return #errs
