print("PlaceVersion", game.PlaceVersion)
local hs = game.StarterGui.HUD.HudSkin.Source
print("v52e HudSkin", hs:find("V52E_ICONS", 1, true) ~= nil, hs:find("107674802909112", 1, true) ~= nil)
local n = 0
for _, k in {"91493040497513","77770882627706","137204074799741","99048006767034","83563198114553","79547273167241","107674802909112"} do if hs:find(k, 1, true) then n += 1 end end
print("v52e icon ids in skin", n)
local RS = game:GetService("ReplicatedStorage")
print("SopUI loads", (pcall(require, RS.SopUI)), "v48 intact", game:GetService("ServerScriptService"):FindFirstChild("InviteRewards") ~= nil)
print("grid panels", #game.StarterGui.HUD.Icons:GetChildren())
