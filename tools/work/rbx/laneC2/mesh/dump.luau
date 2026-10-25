local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process"); local serde=require("@lune/serde")
local out={}
for i=1,#process.args do
  local id=process.args[i]:match("([^/]+)%.rbxm$")
  out[id]={}
  for _,r in roblox.deserializeModel(fs.readFile(process.args[i])) do
    for _,d in r:GetDescendants() do if d:IsA("MeshPart") then
      local rv=d.CFrame.RightVector; local lv=d.CFrame.LookVector
      table.insert(out[id],{name=d.Name, is={d.InitialSize.X,d.InitialSize.Y,d.InitialSize.Z}, p={d.CFrame.Position.X,d.CFrame.Position.Y,d.CFrame.Position.Z}, rv={rv.X,rv.Y,rv.Z}, lv={lv.X,lv.Y,lv.Z}, uri=d.MeshContent.Uri, cls=#d:GetChildren()})
    end end
  end
end
fs.writeFile("/home/user/tab/work/rbx/laneC2/mesh/import.json", serde.encode("json",out))
print("ok")
