local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local list={}
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local full=d:GetFullName()
    local n=full:gsub("[^%w%._-]","_")
    fs.writeFile("/home/user/tab/work/rbx/laneC/src/"..n..".lua", d.Source)
    table.insert(list, d.ClassName.."\t"..#d.Source.."\t"..full..(d:IsA("BaseScript") and ("\tdis="..tostring(d.Disabled)) or ""))
  end
end
fs.writeFile("/home/user/tab/work/rbx/laneC/scripts.txt", table.concat(list,"\n"))
