local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST-v236backup.rbxl"))
local list={}
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local full=d:GetFullName()
    if not full:find("^ServerStorage%.SOPv") then
      local n=full:gsub("[^%w%._-]","_")
      fs.writeFile("/home/user/tab/work/rbx/laneC2/src236/"..n..".lua", d.Source)
      table.insert(list, d.ClassName.."\t"..#d.Source.."\t"..full)
    end
  end
end
fs.writeFile("/home/user/tab/work/rbx/laneC2/scripts236.txt", table.concat(list,"\n"))
-- items folder summary
local SS=game:GetService("ServerStorage")
local out={}
local items=SS:FindFirstChild("Items")
for _,t in (items and items:GetChildren() or {}) do
  local nparts=0
  for _,p in t:GetDescendants() do if p:IsA("BasePart") then nparts+=1 end end
  local attrs={} for k,v in t:GetAttributes() do table.insert(attrs,k.."="..tostring(v)) end
  table.insert(out, t.ClassName.."\t"..t.Name.."\tparts="..nparts.."\t"..table.concat(attrs,","))
end
fs.writeFile("/home/user/tab/work/rbx/laneC2/items236.txt", table.concat(out,"\n"))
local sp=game:GetService("StarterPack")
local o2={} for _,c in sp:GetChildren() do table.insert(o2,c.ClassName.." "..c.Name) end
print("StarterPack:", table.concat(o2,", "))
print("items", #out)
local function tree(inst, depth, acc)
  for _,c in inst:GetChildren() do table.insert(acc, string.rep("  ",depth)..c.ClassName.." "..c.Name) if depth<3 then tree(c,depth+1,acc) end end
end
for _,name in {"Sword","Bow","Shield"} do local t=items and items:FindFirstChild(name) if t then local acc={} tree(t,0,acc) print(name, "\n"..table.concat(acc,"\n")) for k,v in t:GetAttributes() do print(" attr",k,v) end end end
for _,n in {"ItemSystem"} do local f=game:GetService("ReplicatedStorage"):FindFirstChild(n) if f then local acc={} tree(f,0,acc) print(table.concat(acc,"\n")) end end
