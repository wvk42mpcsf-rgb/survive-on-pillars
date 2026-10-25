
local RS=game:GetService("ReplicatedStorage"); local SG=game:GetService("StarterGui")
print("PlaceVersion", game.PlaceVersion)
for _,c in SG:FindFirstChild("RollUI"):GetChildren() do print(c.ClassName,c.Name,c:IsA("LuaSourceContainer") and (c.Disabled and "disabled" or "enabled") or "", #c.Source) end
local ok,e=pcall(require,RS.SopUI); print("require SopUI", ok, ok and "" or tostring(e))
local ok2,p=pcall(require,RS.ShopProducts); print("ShopProducts", ok2, ok2 and p.GamePasses and p.GamePasses.FastRollPass and p.GamePasses.FastRollPass.gamepassId, ok2 and p.GamePasses and p.GamePasses.AutoRoll and p.GamePasses.AutoRoll.gamepassId)
return game.PlaceVersion
