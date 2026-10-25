print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local ok, CU = pcall(require, SSS.CombatUtil)
print("CombatUtil v44", ok, ok and type(CU.setMod) == "function" and type(CU.isProtected) == "function")
-- speed system on a real Humanoid on the live server (no physics needed)
local m = Instance.new("Model"); local h = Instance.new("Humanoid"); h.Parent = m; m.Parent = workspace
h.WalkSpeed = 16
CU.setMod(h, "a", { add = 60 }, nil); CU.setMod(h, "b", { mult = 0.4 }, nil)
local s1 = h.WalkSpeed
CU.clearMod(h, "a"); CU.clearMod(h, "b")
print("live speed math", s1, h.WalkSpeed)
local ff = CU.addShield(m, 5); print("shield protects", CU.isProtected(m)); m:Destroy()
local okB, BotAI = pcall(require, SSS.BotAI); print("BotAI loads", okB)
print("refund", SSS.KitAbilityHandler.Source:find("FAIL_MSG", 1, true) ~= nil, "toast", game.StarterPlayer.StarterPlayerScripts.KitAbilityUI.Source:find("AbilityFailToast", 1, true) ~= nil)
print("v43 kept", SSS.RoundSystem.Source:find("DRAW_AFTER_RISE = 30", 1, true) ~= nil, SSS.ItemHandler.Source:find('Swap = "Swapper"', 1, true) ~= nil, "v41", SSS.DataManager.Source:find("RESETDATA_OWNER_ID = 681077373", 1, true) ~= nil)
return game.PlaceVersion
