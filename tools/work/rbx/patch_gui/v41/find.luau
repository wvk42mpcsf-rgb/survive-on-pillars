local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
for _, d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local s = d.Source
    local low = string.lower(s)
    if string.find(low, "resetdata", 1, true) or string.find(low, "/reset", 1, true) or string.find(low, "wipe", 1, true) then
      print(d:GetFullName(), d.ClassName, #s)
      local n = 0
      for line in string.gmatch(s, "[^\n]*") do n += 1
        local l = string.lower(line)
        if string.find(l, "reset", 1, true) or string.find(l, "chatted", 1, true) or string.find(l, "wipe",1,true) then print("  ", n, string.sub(line,1,140)) end
      end
    end
  end
  if d.ClassName == "TextChatCommand" then print("TCC", d:GetFullName(), d.PrimaryAlias, d.SecondaryAlias) end
end
