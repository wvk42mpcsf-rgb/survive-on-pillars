local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
for i=1,#process.args do
  for _,r in roblox.deserializeModel(fs.readFile(process.args[i])) do
    print("ROOT", process.args[i]:match("[^/]+$"), r.ClassName, r.Name)
    local all={r}; for _,d in r:GetDescendants() do table.insert(all,d) end
    for _,d in all do if d:IsA("BasePart") then
      local uri = (pcall(function() return d.MeshContent.Uri end)) and d.MeshContent.Uri or "?"
      print(" ", d.ClassName, d.Name, "IS", d.InitialSize, "S", d.Size, "P", d.CFrame.Position, "R", d.CFrame.LookVector, uri)
    elseif d ~= r then print("  ~", d.ClassName, d.Name) end end
  end
end
