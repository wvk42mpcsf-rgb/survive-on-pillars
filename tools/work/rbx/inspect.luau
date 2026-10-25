
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-ORIGINAL-oct9.rbxl"))
local counts={}
local nscripts=0
for _,svc in game:GetChildren() do
  local n=#svc:GetDescendants()
  if n>0 then print(svc.ClassName, n) end
end
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then nscripts+=1; print("  ",d.ClassName, d:GetFullName(), #d.Source) end
end
print("scripts",nscripts)
