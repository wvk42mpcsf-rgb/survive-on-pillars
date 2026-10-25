
local fs=require("@lune/fs") local roblox=require("@lune/roblox")
local function dump(f) for _,root in roblox.deserializeModel(fs.readFile(f)) do
  local list=root:GetDescendants() table.insert(list,root)
  for _,d in list do if d:IsA("MeshPart") then print(f,d.Name,tostring(d.MeshContent),tostring(d.InitialSize),tostring(d.CFrame.Position)) end end end end
dump("in464.rbxm") dump("/home/user/tab/files/game/infinity-tds/singularity/w/in389.rbxm")
