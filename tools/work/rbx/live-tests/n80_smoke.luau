print("PlaceVersion", game.PlaceVersion)
local SG, SPS = game:GetService("StarterGui"), game:GetService("StarterPlayer").StarterPlayerScripts
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
print("water", SG.WaterRisingEffects.Source:find("v80", 1, true) ~= nil, "items", SG.ItemUsedEffects.Source:find("v80", 1, true) ~= nil,
 "roundui", SG.RoundUILocalScript.Source:find("SOP_RoundMemo", 1, true) ~= nil, "skin", SPS.RoundPopupSkin.Source:find("evWinnerAt", 1, true) ~= nil,
 "kit", SPS.KitAbilityUI.Source:find("ttSeq", 1, true) ~= nil, "spec", SG.SpectateGUI.SpectateController.Source:find("v80", 1, true) ~= nil,
 "beam kept", game:GetService("ServerScriptService").CenterLootSpawner.Source:find("LootBeam", 1, true) ~= nil)
task.wait(2)
print("script errors", #errs)
return #errs
