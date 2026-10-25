
local LogService=game:GetService("LogService")
local logs={}
LogService.MessageOut:Connect(function(m,t) if t~=Enum.MessageType.MessageOutput then table.insert(logs,{tostring(t),m}) end end)
local roots={game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage"), game:GetService("ReplicatedFirst")}
local mods={}
for _,r in ipairs(roots) do for _,d in ipairs(r:GetDescendants()) do if d:IsA("ModuleScript") then table.insert(mods,d) end end end
local scripts={}
for _,s in ipairs(game:GetDescendants()) do if s:IsA("Script") or s:IsA("LocalScript") then table.insert(scripts, s) end end
print("ModuleScripts (RS/SSS/SS/RF):", #mods, " Scripts+LocalScripts in place:", #scripts)
local okc, fail, hang = 0, 0, 0
for _,m in ipairs(mods) do
  local done, ok, err = false, nil, nil
  task.spawn(function() ok, err = pcall(require, m); done=true end)
  local t0=os.clock()
  while not done and os.clock()-t0<4 do task.wait(0.05) end
  if not done then hang+=1; print("YIELDS>4s", m:GetFullName())
  elseif ok then okc+=1
  else fail+=1; print("REQUIRE ERROR", m:GetFullName(), tostring(err)) end
end
print(string.format("require results: %d ok, %d errored, %d still yielding after 4s", okc, fail, hang))
task.wait(1)
print("warnings/errors emitted while loading:", #logs)
for i,l in ipairs(logs) do if i<=80 then print("  ", l[1], l[2]) end end
