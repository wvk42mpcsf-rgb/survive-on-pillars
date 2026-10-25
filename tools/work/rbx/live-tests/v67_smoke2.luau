task.wait(3)
local SSS = game:GetService("ServerScriptService")
local nec = SSS:FindFirstChild("Necromancer")
local ks = {} for _, c in ipairs(nec:GetChildren()) do table.insert(ks, c.Name) end
print("necChildren", table.concat(ks, ","), "disabled", nec.Disabled, "class", nec.ClassName)
print("BotUseItem", SSS:FindFirstChild("BotUseItem") ~= nil, "UseKitAbility", game.ReplicatedStorage:FindFirstChild("UseKitAbility") ~= nil)
