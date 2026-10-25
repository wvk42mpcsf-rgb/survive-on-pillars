
local HttpService = game:GetService("HttpService")
local LogService = game:GetService("LogService")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local out = { errors = {}, warns = {} }
local conn = LogService.MessageOut:Connect(function(msg, typ)
  if typ == Enum.MessageType.MessageError then if #out.errors < 25 then table.insert(out.errors, string.sub(msg, 1, 220)) end
  elseif typ == Enum.MessageType.MessageWarning then if #out.warns < 25 then table.insert(out.warns, string.sub(msg, 1, 160)) end end
end)
local okBM, BM = pcall(function() return require(SSS:WaitForChild("BotManager", 10)) end)
local okBB, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 10)) end)
out.bm = okBM and true or tostring(BM)
if not okBM then return HttpService:JSONEncode(out) end
local bots = BM:fillEmptyPillars({})
out.bots = #bots
local names = {}
for _, b in bots do table.insert(names, b.Name) end
out.botNames = table.concat(names, ",")
task.wait(1)
BM:startBots()
local pool = SS.Items:GetChildren()
local given, givenNames = 0, {}
local function giveAll()
  for _, b in BM:getBots() do
    if b.Parent then
      local t = pool[math.random(1, #pool)]:Clone()
      local bp = okBB and BB.get(b, true)
      if bp then t.Parent = bp given += 1 givenNames[t.Name] = true end
    end
  end
end
local y0 = {}
for _, b in BM:getBots() do local r = b:FindFirstChild("HumanoidRootPart") if r then y0[b] = r.Position.Y end end
for i = 1, 9 do giveAll() task.wait(10) end
local left, alive, equipped = 0, 0, 0
for _, b in BM:getBots() do
  if b.Parent then
    local r = b:FindFirstChild("HumanoidRootPart")
    if r and y0[b] and r.Position.Y > y0[b] - 15 then alive += 1 end
    local bp = okBB and BB.get(b, false)
    if bp then left += #bp:GetChildren() end
    if b:FindFirstChildOfClass("Tool") then equipped += 1 end
  end
end
out.usesTotal = SSS:GetAttribute("BotUsesTotal") out.equipsTotal = SSS:GetAttribute("BotEquipsTotal")
local per = {} for _, b in BM:getBots() do table.insert(per, tostring(b:GetAttribute("BotUses") or 0)) end out.perBotUses = table.concat(per, ",")
local dn = {} for _, b in BM:getBots() do local h = b:FindFirstChildOfClass("Humanoid") table.insert(dn, h and h.DisplayName or "?") end out.displayNames = table.concat(dn, ",")
out.given, out.leftInBackpacks, out.alive, out.equippedNow = given, left, alive, equipped
local gn = 0 for _ in givenNames do gn += 1 end
out.distinctGiven = gn
conn:Disconnect()
return HttpService:JSONEncode(out)
