local fs=require("@lune/fs"); local roblox=require("@lune/roblox")
local game=roblox.deserializePlace(fs.readFile("/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
local cu=game:GetService("StarterGui"):FindFirstChild("CrosshairUI")
print("CrosshairUI", cu and cu.ClassName, cu and cu.Enabled)
if cu then for _,d in cu:GetDescendants() do print(" ", d:GetFullName(), d.ClassName, d:IsA("LuaSourceContainer") and tostring(d.Disabled) or (d:IsA("GuiObject") and tostring(d.Visible) or "")) end end
local sp=game:GetService("StarterPlayer")
print("EnableMouseLockOption", sp.EnableMouseLockOption, "CameraMode", sp.CameraMode, "DevComputerMovementMode", sp.DevComputerMovementMode)
for _,d in game:GetDescendants() do
  if d:IsA("TextLabel") or d:IsA("TextButton") then
    if d.Text=="+" or d.Text=="＋" then print("PLUS", d:GetFullName(), d.ClassName) end
  end
  if d:IsA("ImageLabel") or d:IsA("ImageButton") then
    local n=string.lower(d.Name)
    if n:find("cross") or n:find("retic") or n:find("aim") or n:find("cursor") then print("IMG", d:GetFullName(), d.Image) end
  end
  local n=string.lower(d.Name)
  if (n:find("crosshair") or n:find("reticle")) then print("NAME", d:GetFullName(), d.ClassName) end
end
