
local RS=game:GetService("ReplicatedStorage"); local SG=game:GetService("StarterGui")
print("PlaceVersion", game.PlaceVersion)
for _,c in SG.SpectateGUI:GetChildren() do print(c.ClassName,c.Name,c:IsA("LuaSourceContainer") and (c.Disabled and "disabled" or "enabled") or "") end
print("RollView len", #SG.RollUI.RollView.Source, SG.RollUI.RollView.Source:find("v26b") ~= nil)
local ok,e=pcall(require,RS.SopUI); print("require SopUI", ok, ok and "" or tostring(e))
return game.PlaceVersion
