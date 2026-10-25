local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
for _,d in game:GetDescendants() do
  if d:IsA("Script") or d:IsA("LocalScript") then
    local ok,rc=pcall(function() return tostring(d.RunContext) end)
    print(d.ClassName, d.Disabled and "DISABLED" or "on", ok and rc or "-", d:GetFullName())
  end
end
