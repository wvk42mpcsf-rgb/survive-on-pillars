print("PlaceVersion", game.PlaceVersion)
local SG, SSS = game:GetService("StarterGui"), game:GetService("ServerScriptService")
local rui = SG.RollUI
local v, o = rui:FindFirstChild("RollView"), rui:FindFirstChild("RollViewV38")
local kh, dm = SSS.KitHandler.Source, SSS.DataManager.Source
print("KitHandler 50/100/250", kh:find("EPIC_PITY_THRESHOLD = 50", 1, true) ~= nil, kh:find("LEGENDARY_PITY_THRESHOLD = 100", 1, true) ~= nil, kh:find("MYTHIC_PITY_THRESHOLD = 250", 1, true) ~= nil,
  "Legendary counter", kh:find('SetAttribute("LegendaryPityCounter", legendaryPity)', 1, true) ~= nil, "rate limit", kh:find('rateLimit(player, "PerformRoll", 3, 1)', 1, true) ~= nil)
print("DataManager legendaryPityCounter load+save+default", select(2, dm:gsub("legendaryPityCounter", "")) == 3, "DataSaveCore present", SSS:FindFirstChild("DataSaveCore") ~= nil)
print("RollView v39", v and v.Enabled, v and v.Source:find("LegendaryPityCounter", 1, true) ~= nil, v and v.Source:find("hideSelector()", 1, true) ~= nil, v and v.Source:find('SetAttribute("OpenSection", "rolls")', 1, true) ~= nil)
print("RollViewV38 kept disabled", o ~= nil and o.Enabled == false, "V37 disabled", rui:FindFirstChild("RollViewV37") ~= nil and rui.RollViewV37.Enabled == false)
print("ShopView OpenSection", SG.ShopGui.ShopView.Source:find("scrollToDesign", 1, true) ~= nil, "HudSkin cash", SG.HUD.HudSkin.Source:find('"OpenSection", "cash"', 1, true) ~= nil)
print("require SopUI", (pcall(require, game:GetService("ReplicatedStorage").SopUI)))
print("v40 equip no pity reset", kh:find("resetPityCounters", 1, true) == nil, "SelectKit setKit kept", kh:find("KitManager:setKit(player, kitName)", 1, true) ~= nil, "pity writes in KitHandler", select(2, kh:gsub('SetAttribute%("%a+PityCounter"', "")))
return game.PlaceVersion
