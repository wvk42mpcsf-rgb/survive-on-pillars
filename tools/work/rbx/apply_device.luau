
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local luau=require("@lune/luau")
local P="/home/user/tab/files/game/surviveonpillars-TEST.rbxl"
local game=roblox.deserializePlace(fs.readFile(P))
local PD="/home/user/tab/work/rbx/patch/"
local byName={}
for _,d in game:GetDescendants() do
  if d:IsA("LuaSourceContainer") then
    local n=d:GetFullName():gsub("[^%w%._-]","_")
    assert(byName[n]==nil, "dup "..n)
    byName[n]=d
  end
end
local count=0
for _,f in fs.readDir(PD) do
  local src=fs.readFile(PD..f)
  assert(pcall(luau.compile, src), "compile "..f)
  local key=f:gsub("%.lua$","")
  if key:sub(1,4)=="NEW." then
    key=key:sub(5)
    if key=="ReplicatedStorage.DeviceProfile" then
      local rs=game:GetService("ReplicatedStorage")
      local m=rs:FindFirstChild("DeviceProfile") or roblox.Instance.new("ModuleScript")
      m.Name="DeviceProfile"; m.Source=src; m.Parent=rs
    elseif key=="StarterPlayer.StarterPlayerScripts.DeviceLayout" then
      local sps=game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
      local m=sps:FindFirstChild("DeviceLayout") or roblox.Instance.new("LocalScript")
      m.Name="DeviceLayout"; m.Source=src; m.Parent=sps
    else error("unknown new "..key) end
    count+=1
  else
    local inst=byName[key]
    assert(inst, "no instance "..key)
    inst.Source=src
    count+=1
  end
end
fs.writeFile(P, roblox.serializePlace(game))
-- verify
local g2=roblox.deserializePlace(fs.readFile(P))
local rs=g2:GetService("ReplicatedStorage")
print("applied",count, "DP", rs:FindFirstChild("DeviceProfile")~=nil, "DL", g2:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("DeviceLayout")~=nil,
  "TabTest", string.find(g2:GetService("StarterGui").BlessingsGUI.Builder.Source,'Tab Test',1,true)~=nil)
