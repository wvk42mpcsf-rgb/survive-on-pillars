local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local function ud(u) return string.format("{%.3g,%d,%.3g,%d}",u.X.Scale,u.X.Offset,u.Y.Scale,u.Y.Offset) end
local function walk(i,d)
  if d>7 then return end
  local s=string.rep("  ",d)..i.ClassName.." "..i.Name
  if i:IsA("GuiObject") then s..=" S"..ud(i.Size).." P"..ud(i.Position).." A"..string.format("%.2g,%.2g",i.AnchorPoint.X,i.AnchorPoint.Y)..(i.Visible and "" or " hidden") end
  if i:IsA("ScreenGui") then for _,pn in {"IgnoreGuiInset","Enabled","DisplayOrder","ScreenInsets","ResetOnSpawn","ZIndexBehavior"} do local ok,v=pcall(function() return i[pn] end); s..=" "..pn.."="..(ok and tostring(v) or "?") end end
  if i:IsA("UIScale") then s..=" scale="..i.Scale end
  print(s)
  local kids=i:GetChildren()
  local n=0
  for _,c in kids do
    n+=1
    if n>(d==0 and 200 or 25) then print(string.rep("  ",d+1).."... "..(#kids-25).." more") break end
    walk(c,d+1)
  end
end
walk(game:GetService("StarterGui"),0)
