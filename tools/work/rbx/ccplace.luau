-- compile every script in the working place; prints FAIL lines + counts
local fs=require("@lune/fs"); local luau=require("@lune/luau"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1] or "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local n,bad=0,0
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then n+=1
    local ok,err=pcall(luau.compile,d.Source)
    if not ok then bad+=1 print("FAIL",d:GetFullName(),string.sub(tostring(err),1,100)) end
  end
end
print("scripts",n,"fail",bad)
