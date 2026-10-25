
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local n=d:GetFullName():gsub("[^%w%._-]","_")
    fs.writeFile("/home/user/tab/work/rbx/src_v12/"..n..".lua", d.Source)
  end
end
