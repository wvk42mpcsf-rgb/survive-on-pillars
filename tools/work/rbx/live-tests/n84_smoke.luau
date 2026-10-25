print("PlaceVersion", game.PlaceVersion)
local SG, SPS = game:GetService("StarterGui"), game:GetService("StarterPlayer").StarterPlayerScripts
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
local h = SPS:FindFirstChild("FirstTimeHint")
print("hint", h ~= nil and h:IsA("LocalScript") and not h.Disabled, "v83 kept", SG.RoundUILocalScript.Source:find("fitPopupText", 1, true) ~= nil, "v81 kept", SG.ControlSystem.Source:find("HELP_SIZE", 1, true) ~= nil)
task.wait(2)
print("script errors", #errs)
return #errs
