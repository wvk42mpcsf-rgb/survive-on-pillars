print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")
local BA = require(SSS.BotAvatars); local BN = require(SSS.BotNames)
print("modules", BA.POOL_SIZE, SSS.BotManager.Source:find("BotAvatars.next()", 1, true) ~= nil, SSS:FindFirstChild("DataSaveCore") ~= nil)
BA.startFiller()
local t0 = os.clock()
while BA.cacheCount() < 30 and os.clock() - t0 < 60 do task.wait(1) end
local made, names = 0, {}
for i = 1, 11 do
  local d = BA.next()
  if d then local ok = pcall(function() Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15):Destroy() end) if ok then made += 1 end end
  local u, dn = BN.next(); table.insert(names, u .. "/" .. dn)
end
print("built", made, "of 11 in", math.floor(os.clock() - t0), "s")
print("names", table.concat(names, " "))
