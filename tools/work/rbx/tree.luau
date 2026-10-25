
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local root=game:GetService("StarterGui"):FindFirstChild(process.args[1])
local maxd=tonumber(process.args[2]) or 4
local function p(i,d)
  local s=string.rep("  ",d)..i.ClassName.." "..i.Name
  pcall(function() s=s.." sz="..tostring(i.Size).." pos="..tostring(i.Position).." ap="..tostring(i.AnchorPoint) end)
  pcall(function() if i:IsA("TextLabel") or i:IsA("TextButton") then s=s.." ts="..i.TextSize.." sc="..tostring(i.TextScaled).." t="..string.sub(i.Text,1,20) end end)
  pcall(function() if i:IsA("UIScale") then s=s.." scale="..i.Scale end end)
  pcall(function() if i:IsA("UIGridLayout") then s=s.." cell="..tostring(i.CellSize) end end)
  pcall(function() if i:IsA("ScrollingFrame") then s=s.." canvas="..tostring(i.CanvasSize).." auto="..tostring(i.AutomaticCanvasSize) end end)
  print(s)
  if d<maxd then for _,c in i:GetChildren() do p(c,d+1) end end
end
p(root,0)
