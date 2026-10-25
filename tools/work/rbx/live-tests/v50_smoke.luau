print("PlaceVersion", game.PlaceVersion)
local hs = game.StarterGui.HUD.HudSkin.Source
print("HudSkin v50", hs:find("v50 (Tab, Oct 10 2026", 1, true) ~= nil, "icons", select(2, hs:gsub("rbxassetid://", "")))
local dl = game.StarterPlayer.StarterPlayerScripts.DeviceLayout.Source
print("DeviceLayout v50", dl:find("layoutTopBar, layoutStaticPanels", 1, true) ~= nil)
local AS = game:GetService("AssetService")
local ok, n = pcall(function() local c = 0 for _, id in {107299369731494, 79221936159454, 78019206923837, 92923148239778} do local im = AS:CreateEditableImageAsync(Content.fromAssetId(id)) if im then c += 1 end end return c end)
print("images load", ok, n)
local RS = game:GetService("ReplicatedStorage")
print("v49 SopUI", RS.SopUI.Source:find("v49: header icon", 1, true) ~= nil, "v48", game:GetService("ServerScriptService"):FindFirstChild("InviteRewards") ~= nil)
