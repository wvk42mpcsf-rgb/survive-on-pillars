print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local errs = {}
game:GetService("ScriptContext").Error:Connect(function(m, tb, s) table.insert(errs, (s and s:GetFullName() or "?") .. ": " .. tostring(m)) end)
local function has(n, pat) local s = SSS:FindFirstChild(n) return s ~= nil and s.Source:find(pat, 1, true) ~= nil end
print("round", has("RoundSystem", "xpcall(roundIteration"), has("RoundSystem", "recoverRound"), "camFire", has("RoundSystem", "cameraReset:FireClient"))
print("water", has("WaterDeath", "v68: tick error"), "spendRollListener", has("PotionManager", "OnServerEvent:Connect(function(player)\n\t\ttask.wait(1)"), has("PotionManager", "v68: the old SpendRoll"))
print("bots", has("BotAI", "brain error"), has("BotManager", "bot start failed"), has("CenterLootSpawner", "pcall(spawnLoot)"))
print("DataSaveCore", SSS:FindFirstChild("DataSaveCore") ~= nil, "SpendRollRemote", game.ReplicatedStorage:FindFirstChild("SpendRoll") ~= nil)
task.wait(10)
print("scriptErrors", #errs)
for i = 1, math.min(#errs, 5) do print("ERR", errs[i]:sub(1, 200)) end
