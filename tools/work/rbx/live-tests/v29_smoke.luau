
local RS=game:GetService("ReplicatedStorage")
print("PlaceVersion", game.PlaceVersion)
for _,n in {"RoundUISkin","RoundPopupSkin"} do local s=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild(n) print(n, s and #s.Source, s and s.Disabled) end
local ok,e=pcall(require,RS.SopUI); print("require SopUI", ok, ok and "" or tostring(e))
return game.PlaceVersion
