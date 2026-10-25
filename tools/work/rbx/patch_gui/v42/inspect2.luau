local function g(o,k) local ok,v=pcall(function() return o[k] end) return ok and tostring(v) or "?" end
local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local arena=game.Workspace.Arena
local b=arena.ArenaBarrier
for _,w in {b.Wall_N,b.Ceiling} do
  local sg=w.BarrierSigns
  print(w.Name,"canvas",sg.CanvasSize)
  local cls={}
  local tset={}
  for _,c in sg:GetChildren() do cls[c.ClassName]=(cls[c.ClassName] or 0)+1
    if c:IsA("ImageLabel") then local k=g(c,"Image").." T="..g(c,"ImageTransparency").." col="..g(c,"ImageColor3").." bgT="..g(c,"BackgroundTransparency") tset[k]=(tset[k] or 0)+1 end
    if c:IsA("UIGridLayout") then print(" grid",c.CellSize,c.CellPadding) end
  end
  for k,v in cls do print(" ",k,v) end
  for k,v in tset do print(" ",v,k) end
  for _,d in w.BarrierFlash:GetDescendants() do print(" flash",d.Name,d.ClassName,g(d,"BackgroundTransparency"),g(d,"BackgroundColor3"),g(d,"Size")) end
end
for _,m in arena:GetChildren() do
  if m:IsA("Model") then local cf,sz=m:GetBoundingBox() print(m.Name,"center",cf.Position,"size",sz) end
end
for _,d in game:GetDescendants() do
  local n=d.Name:lower()
  if (n:find("barrier") or n:find("boundar") or n:find("border") or n:find("killzone")) and not d:IsDescendantOf(b) then print("OTHER",d:GetFullName(),d.ClassName) end
  if d:IsA("BillboardGui") and d.AlwaysOnTop then print("BBG-AOT",d:GetFullName(),d.MaxDistance) end
end
local ba=game.StarterGui:FindFirstChild("BarrierAlert") print("BarrierAlert",ba and ba.ClassName, ba and ba.Disabled, "SG ResetOnSpawn n/a")
for _,s in game:GetDescendants() do if s:IsA("LuaSourceContainer") and (s.Source:find("ArenaBarrier") or s.Source:find("BarrierSigns") or s.Source:find("BarrierFlash")) then print("TOUCHES",s:GetFullName(),s.ClassName) end end
