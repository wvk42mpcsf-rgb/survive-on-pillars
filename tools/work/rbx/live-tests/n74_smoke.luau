print("PlaceVersion", game.PlaceVersion)
local SSS, SG = game:GetService("ServerScriptService"), game:GetService("StarterGui")
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m) table.insert(errs, tostring(m)) end)
local function has(inst, pat) return inst ~= nil and inst.Source:find(pat, 1, true) ~= nil end
print("LB cache", has(SSS.LeaderboardManager, "nameCache[userId] = name"), "water", has(SSS.RoundSystem, "ctx.lastWaterPct"), "air", has(SSS.AirWalk, "setMeter(player"))
print("anim", has(SG.HUD.Icons.HUDIconAnimator, "Vide.effect"), has(SG.SettingsGUI.ButtonAnimator, "Vide.effect"), "v73 kept", has(SSS.DataManager, "saveBusy"))
local okA, AW = pcall(require, SSS.AirWalk)
print("require AirWalk", okA, okA and AW.METER_MAX)
task.wait(2)
print("script errors", #errs)
return #errs
