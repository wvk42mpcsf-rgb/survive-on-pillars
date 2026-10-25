print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
print("markers", SSS.BotAI.Source:find("BotUseItem", 1, true) ~= nil, SSS.BotAI.Source:find("basicShoot", 1, true) == nil,
  SSS.ItemHandler.Source:find("performItem", 1, true) ~= nil, SSS:FindFirstChild("BotBackpack") ~= nil, SSS:FindFirstChild("DataSaveCore") ~= nil)
print("BotUseItem exists (scripts running)", SSS:FindFirstChild("BotUseItem") ~= nil)
local ok, BotAI = pcall(require, SSS.BotAI)
print("require BotAI", ok, ok and "" or tostring(BotAI))
if ok then
  local pl = BotAI.getPillars()
  print("pillars", #pl)
  local good, bad = 0, 0
  for _, p in ipairs(pl) do
    if BotAI._groundBelow(Vector3.new(p.cx, p.top + 3, p.cz)) then good += 1 end
    if BotAI._groundBelow(Vector3.new(p.cx + p.hx + 6, p.top + 3, p.cz)) then bad += 1 end
  end
  print("ground at centres", good, "ground past rims", bad)
  local p1 = pl[1]
  if p1 then
    local sp = BotAI.safePoint(p1, 6, p1.top + 3)
    print("safePoint edgeDist", math.floor(BotAI.edgeDist(p1, sp) * 10) / 10, "half", p1.hx, p1.hz, "top", p1.top)
  end
  local pers = BotAI.makePersonality()
  print("personality", pers.style, pers.skill)
end
local ok2, IC = pcall(require, SSS.ItemCap)
print("itemcap", ok2, ok2 and IC.MAX, ok2 and IC.countModel ~= nil)
