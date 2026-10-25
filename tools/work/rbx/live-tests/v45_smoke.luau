print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("roll equip rule", SSS.KitHandler.Source:find("rank > currentRank", 1, true) ~= nil)
print("phoenix hooks", SSS.PassiveKits.Source:find("PhoenixRevive", 1, true) ~= nil, SSS.WaterDeath.Source:find("tryPhoenix(plr)", 1, true) ~= nil, SSS.RoundSystem.Source:find("tryPhoenix(p.player)", 1, true) ~= nil)
print("crown", SSS.WinnerCrown.Source:find("CharacterAdded", 1, true) ~= nil, "necro", SSS.Necromancer.Source:find("HIT_COOLDOWN", 1, true) ~= nil)
print("v44 kept", SSS.KitAbilityHandler.Source:find("FAIL_MSG", 1, true) ~= nil, "v43 kept", SSS.RoundSystem.Source:find("DRAW_AFTER_RISE = 30", 1, true) ~= nil)
local okC = pcall(require, SSS.CombatUtil); print("CombatUtil loads", okC)
return game.PlaceVersion
