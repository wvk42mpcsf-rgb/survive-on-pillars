print("PlaceVersion", game.PlaceVersion)
local hs = game.StarterGui.HUD.HudSkin.Source
local n = 0
for _, k in {"124958364850954","80431905233488","92176218057196"} do if hs:find(k, 1, true) then n += 1 end end
print("v53 top ids in skin", n, "AmountView", hs:find("AmountView", 1, true) ~= nil, "v52e grid ids kept", hs:find("107674802909112", 1, true) ~= nil)
local dl = game.StarterPlayer.StarterPlayerScripts.DeviceLayout.Source
print("DeviceLayout layoutTopBar", dl:find("layoutTopBar", 1, true) ~= nil, "help centred", dl:find("v53: the", 1, true) ~= nil)
local RS = game:GetService("ReplicatedStorage")
print("SopUI loads", (pcall(require, RS.SopUI)), "InviteRewards", game:GetService("ServerScriptService"):FindFirstChild("InviteRewards") ~= nil)
print("cash updater", game.StarterGui.HUD:FindFirstChild("CurrencyUpdater", true) ~= nil, "grid panels", #game.StarterGui.HUD.Icons:GetChildren())
