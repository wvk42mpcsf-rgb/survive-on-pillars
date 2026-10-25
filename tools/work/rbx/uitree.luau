local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local game=roblox.deserializePlace(fs.readFile(process.args[3] or "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local path=process.args[1]; local maxd=tonumber(process.args[2] or "9")
local o=game:GetService("StarterGui")
for part in path:gmatch("[^%.]+") do o=o:FindFirstChild(part) end
local function g(i,p) local ok,v=pcall(function() return i[p] end) if ok then return v end return nil end
local function ud(u) if not u then return "?" end return string.format("{%.3g,%d,%.3g,%d}",u.X.Scale,u.X.Offset,u.Y.Scale,u.Y.Offset) end
local function c3(c) if not c then return "?" end return string.format("#%02x%02x%02x",math.floor(c.R*255+.5),math.floor(c.G*255+.5),math.floor(c.B*255+.5)) end
local function walk(i,d)
  if d>maxd then return end
  local s=string.rep(" ",d)..i.ClassName.." "..i.Name
  if i:IsA("GuiObject") then local ap=g(i,"AnchorPoint") s..=" S"..ud(g(i,"Size")).." P"..ud(g(i,"Position"))..((ap and (ap.X~=0 or ap.Y~=0)) and (" A"..ap.X..","..ap.Y) or "").." bg"..c3(g(i,"BackgroundColor3")).."/"..string.format("%.2g",g(i,"BackgroundTransparency") or -1).." z"..tostring(g(i,"ZIndex"))..(g(i,"Visible")==false and " HIDDEN" or "") end
  if i:IsA("ImageLabel") or i:IsA("ImageButton") then s..=" img="..tostring(g(i,"Image")).." it="..string.format("%.2g",g(i,"ImageTransparency") or -1) end
  if i:IsA("TextLabel") or i:IsA("TextButton") or i:IsA("TextBox") then s..=" text='"..tostring(g(i,"Text")):sub(1,40).."' font="..tostring(g(i,"Font")):gsub("Enum.Font.","").." ts="..tostring(g(i,"TextSize"))..(g(i,"TextScaled") and " scaled" or "").." col="..c3(g(i,"TextColor3")) end
  if i:IsA("UIStroke") then s..=" th="..tostring(g(i,"Thickness")).." col="..c3(g(i,"Color")) end
  if i:IsA("UICorner") then s..=" r="..tostring(g(i,"CornerRadius")) end
  if i:IsA("UIGradient") then s..=" grad rot="..tostring(g(i,"Rotation")) end
  if i:IsA("LuaSourceContainer") then s..=" #"..#i.Source end
  local attrs={} for k,v in i:GetAttributes() do table.insert(attrs,k.."="..tostring(v)) end
  if #attrs>0 then s..=" @{"..table.concat(attrs,",").."}" end
  print(s)
  for _,c in i:GetChildren() do walk(c,d+1) end
end
walk(o,0)
