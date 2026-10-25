print("PlaceVersion", game.PlaceVersion)
local b = workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("ArenaBarrier")
local CS = game:GetService("CollectionService")
local parts, tagged, solid, guisOff, vis = 0, 0, 0, 0, 0
for _, p in ipairs(b:GetChildren()) do if p:IsA("BasePart") then parts += 1
  if CS:HasTag(p, "SOP_Barrier") then tagged += 1 end
  if p.CanCollide and p.Anchored then solid += 1 end
  local sg = p:FindFirstChild("BarrierSigns"); if sg and not sg.Enabled then guisOff += 1 end
  if sg then for _, c in ipairs(sg:GetChildren()) do if c:IsA("ImageLabel") and c.ImageTransparency < 1 then vis += 1 end end end
end end
print("barrier parts", parts, "tagged", tagged, "solid", solid, "signs off", guisOff, "visible icons", vis)
local ls = game.StarterPlayer.StarterPlayerScripts:FindFirstChild("BarrierProximity")
print("BarrierProximity", ls ~= nil, ls and ls:GetAttribute("FullDist"), ls and ls:GetAttribute("FadeDist"), "old disabled", game.StarterGui.BarrierAlert.Disabled)
local SSS = game:GetService("ServerScriptService")
print("v41 kept", SSS.DataManager.Source:find("RESETDATA_OWNER_ID = 681077373", 1, true) ~= nil, "v40 kept", SSS.KitHandler.Source:find("resetPityCounters", 1, true) == nil)
return game.PlaceVersion
