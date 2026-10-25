
local RS=game:GetService("ReplicatedStorage")
print("PlaceVersion", game.PlaceVersion)
local s=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("RoundUISkin")
print("RoundUISkin", s and s.ClassName, s and #s.Source, s and s.Disabled)
local ok,e=pcall(require,RS.SopUI); print("require SopUI", ok, ok and "" or tostring(e))
print("RoundUIEvent", RS:FindFirstChild("RoundUIEvent") and RS.RoundUIEvent.ClassName)
return game.PlaceVersion
