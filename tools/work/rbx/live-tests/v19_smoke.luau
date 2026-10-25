
local RS=game:GetService("ReplicatedStorage"); local SG=game:GetService("StarterGui")
print("PlaceVersion", game.PlaceVersion)
local bp=SG:FindFirstChild("InventoryGUI")
for _,c in bp:GetChildren() do print(c.ClassName,c.Name,c:IsA("LuaSourceContainer") and (c.Disabled and "disabled" or "enabled") or "") end
print("SopUI", RS:FindFirstChild("SopUI")~=nil, "FX", RS.SopUI:FindFirstChild("FX")~=nil)
local ok,e=pcall(require,RS.SopUI); print("require SopUI", ok, ok and "" or tostring(e))
local ok2,d=pcall(require,RS.BattlePassData); print("BattlePassData", ok2, ok2 and d.TIERS, ok2 and d.XP_PER_LEVEL)
return game.PlaceVersion
