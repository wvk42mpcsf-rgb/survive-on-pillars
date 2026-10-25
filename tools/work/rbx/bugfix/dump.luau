local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[1]))
local out=process.args[2]
local idx={}
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local n=d:GetFullName():gsub("[^%w%._-]","_")
    fs.writeFile(out.."/"..n..".lua", d.Source)
    table.insert(idx, d.ClassName.."\t"..tostring(d:IsA("Script") or d:IsA("LocalScript") and d.Disabled).."\t"..d:GetFullName())
  end
end
fs.writeFile(out.."/_index.tsv", table.concat(idx,"\n"))
print(#idx)
