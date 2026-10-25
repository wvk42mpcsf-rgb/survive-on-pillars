print("PlaceVersion", game.PlaceVersion)
local SSS = game:GetService("ServerScriptService")
local BN = require(SSS.BotNames)
print("pool", BN.size, SSS.BotManager.Source:find("BotNames.next()", 1, true) ~= nil, SSS:FindFirstChild("DataSaveCore") ~= nil)
local names, seen, dup, bad = {}, {}, 0, 0
for i = 1, 300 do
  local u, dn = BN.next()
  if seen[u:lower()] then dup += 1 end
  seen[u:lower()] = true
  if not BN.valid(u) then bad += 1 end
  if i <= 15 then table.insert(names, u .. "/" .. dn) end
end
print("dup", dup, "bad", bad)
print("names", table.concat(names, " "))
