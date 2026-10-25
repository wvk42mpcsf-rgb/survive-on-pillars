print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local ok, CU = pcall(require, SSS.CombatUtil)
print("CombatUtil require", ok, ok and #CU.getTargets(nil))
local items = game:GetService("ServerStorage").Items
local src = SSS.ItemHandler.Source
local missing = 0
for _, t in ipairs(items:GetChildren()) do if t:IsA("Tool") and not src:find('"' .. t.Name .. '"', 1, true) then missing += 1 print("MISSING", t.Name) end end
print("items mapped", #items:GetChildren(), "missing", missing)
print("v43 round draw", SSS.RoundSystem.Source:find("DRAW_AFTER_RISE = 30", 1, true) ~= nil, "kit lock", select(2, SSS.KitHandler.Source:gsub('GetAttribute%("InRound"%) then return', '')) )
print("v42 kept", game.StarterPlayer.StarterPlayerScripts:FindFirstChild("BarrierProximity") ~= nil, "v41 kept", SSS.DataManager.Source:find("RESETDATA_OWNER_ID = 681077373", 1, true) ~= nil, "v40 kept", SSS.KitHandler.Source:find("resetPityCounters", 1, true) == nil)
print("TEST_MODE kept", SSS.RoundSystem.Source:find("local TEST_MODE = true", 1, true) ~= nil)
return game.PlaceVersion
