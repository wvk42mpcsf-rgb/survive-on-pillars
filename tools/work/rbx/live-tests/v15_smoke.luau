print("PlaceVersion", game.PlaceVersion)
local RS = game:GetService("ReplicatedStorage")
local ok, ph = pcall(require, RS.PanelHud)
print("PanelHud require", ok, ok and type(ph.new) or ph)
local ok2, cfg = pcall(require, RS.ShopConfig)
print("ShopConfig", ok2, ok2 and tostring(cfg.UsePanelHud), ok2 and tostring(cfg.PreviewIgnoreOwnership))
local sg = game:GetService("StarterGui")
print("ShopView src has v15:", sg.ShopGui.ShopView.Source:find("ShopView v15") ~= nil, "LobbyHUD fix:", sg.HUD.LobbyHUDVisibility.Source:find("PERSISTENT") ~= nil)
return game.PlaceVersion
