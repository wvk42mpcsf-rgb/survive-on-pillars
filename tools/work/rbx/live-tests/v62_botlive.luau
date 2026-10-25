print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")
local Players = game:GetService("Players")
-- stand-in for ItemHandler's BotUseItem (scripts don't run in this session): count calls
local calls = {}
local bf = SSS:FindFirstChild("BotUseItem") or Instance.new("BindableFunction")
bf.Name = "BotUseItem"; bf.Parent = SSS
bf.OnInvoke = function(m, id) table.insert(calls, m.Name .. ":" .. id) return true end
local BotAI = require(SSS.BotAI)
local BB = require(SSS.BotBackpack)
local CU = require(SSS.CombatUtil)
local bots = workspace:FindFirstChild("Bots") or Instance.new("Folder"); bots.Name = "Bots"; bots.Parent = workspace
local pl = BotAI.getPillars()
local made = {}
for i = 1, 3 do
  local p = pl[i]
  local ok, m = pcall(function() return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) end)
  if not ok then print("create failed", m) return end
  m.Name = "Bot_" .. i; m:SetAttribute("IsBot", true); m:SetAttribute("Frozen", false)
  m.Parent = bots
  m:PivotTo(CFrame.new(p.cx, p.top + 4, p.cz))
  local bp = BB.get(m, true)
  for _, n in ipairs({ "Black Hole", "Freeze Gun", "Bomb Launcher", "Magnet Pull" }) do
    local t = SS.Items:FindFirstChild(n); if t then t:Clone().Parent = bp end
  end
  table.insert(made, m)
end
print("targets visible to bot 1", #CU.getTargets(made[1]))
for _, m in ipairs(made) do BotAI.start(m) end
local inHandSeen = 0
local start = os.clock()
local moved = {}
local p0 = {}
for _, m in ipairs(made) do p0[m] = m.HumanoidRootPart.Position end
while os.clock() - start < 30 do
  task.wait(1)
  for _, m in ipairs(made) do
    local t = m:FindFirstChildOfClass("Tool")
    if t then
      local grip = false
      for _, d in ipairs(m:GetDescendants()) do if d.Name == "RightGrip" then grip = true end end
      if grip then inHandSeen += 1 end
    end
  end
end
for _, m in ipairs(made) do
  local r = m.HumanoidRootPart.Position
  print(m.Name, "equips", m:GetAttribute("BotEquips"), "uses", m:GetAttribute("BotUses"), "style", m:GetAttribute("BotStyle"),
    "moved", math.floor((r - p0[m]).Magnitude), "edge", math.floor(BotAI.edgeDist(BotAI.pillarAt(r), r) * 10) / 10, "y", math.floor(r.Y))
end
print("server totals equips", SSS:GetAttribute("BotEquipsTotal"), "uses", SSS:GetAttribute("BotUsesTotal"), "tool-in-hand (gripped) samples", inHandSeen, "of", 30 * #made)
print("calls", table.concat(calls, " "))
