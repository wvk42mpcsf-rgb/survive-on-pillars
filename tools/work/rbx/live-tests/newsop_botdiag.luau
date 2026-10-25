
local HttpService = game:GetService("HttpService")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local out = { hasBUI_atStart = SSS:FindFirstChild("BotUseItem") ~= nil, t0 = time(), errors = {} }
game:GetService("LogService").MessageOut:Connect(function(msg, typ) if typ == Enum.MessageType.MessageError and #out.errors < 15 then table.insert(out.errors, string.sub(msg, 1, 200)) end end)
local BM = require(SSS:WaitForChild("BotManager", 10))
local BB = require(SSS:WaitForChild("BotBackpack", 10))
local bots = BM:fillEmptyPillars({})
out.bots = #bots
out.botsParent = bots[1] and bots[1].Parent and bots[1].Parent.Name
task.wait(1)
BM:startBots()
for _, b in BM:getBots() do
  local bp = BB.get(b, true)
  for _, n in {"Bow", "Energy Drink", "Sword", "Rocket Launcher"} do local t = SS.Items:FindFirstChild(n) if t then t:Clone().Parent = bp end end
end
task.wait(4)
local b1 = BM:getBots()[1]
local okI, res = pcall(function() return SSS.BotUseItem:Invoke(b1, "EnergyDrink", { phase = "use" }) end)
out.directInvoke = tostring(okI) .. " " .. tostring(res)
out.b1style = b1:GetAttribute("BotStyle")
out.b1running = b1:GetAttribute("BotAIRunning")
task.wait(40)
local per = {} for _, b in BM:getBots() do table.insert(per, tostring(b:GetAttribute("BotUses") or 0) .. "/" .. tostring(b:GetAttribute("BotEquips") or 0)) end
out.perBotUsesEquips = table.concat(per, ",")
out.usesTotal = SSS:GetAttribute("BotUsesTotal")
return HttpService:JSONEncode(out)
