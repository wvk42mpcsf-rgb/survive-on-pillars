-- apply_v95.luau <in.rbxl> <out.rbxl>: invisible lobby walls + WaterDeath lobby safety net
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process")
local Vector3, CFrame, Instance = roblox.Vector3, roblox.CFrame, roblox.Instance
local IN, OUT = process.args[1], process.args[2]
local game=roblox.deserializePlace(fs.readFile(IN))
local ws=game:GetService("Workspace")
local lobby=ws.LobbyHub; local main=lobby.MainPlatform
assert(not lobby:FindFirstChild("LobbyWalls"), "already applied")
local p, s = main.CFrame.Position, main.Size
local T, H = 4, 250                    -- wall thickness, height above the platform top
local top, bottom = p.Y + s.Y/2, p.Y - s.Y/2
local hx, hz = s.X/2, s.Z/2
local yLo, yHi = bottom, top + H
local cy, sy = (yLo+yHi)/2, yHi-yLo
local folder=Instance.new("Folder"); folder.Name="LobbyWalls"
local function wall(name, cx, cz, sx, sz)
  local w=Instance.new("Part"); w.Name=name
  w.Anchored=true; w.CanCollide=true; w.CanQuery=false; w.CanTouch=false; w.CastShadow=false; w.Locked=true
  w.Transparency=1; w.Material=roblox.Enum.Material.SmoothPlastic
  w.Size=Vector3.new(sx, sy, sz); w.CFrame=CFrame.new(cx, cy, cz)
  w:SetAttribute("v95", "invisible lobby edge wall")
  w.Parent=folder
end
-- inner faces flush with the platform edge; N/S run past the corners so the 4 walls overlap there
wall("Wall_N", p.X, p.Z - hz - T/2, s.X + 2*T, T)
wall("Wall_S", p.X, p.Z + hz + T/2, s.X + 2*T, T)
wall("Wall_W", p.X - hx - T/2, p.Z, T, s.Z + 2*T)
wall("Wall_E", p.X + hx + T/2, p.Z, T, s.Z + 2*T)
folder.Parent=lobby
-- WaterDeath
local wd=game:GetService("ServerScriptService").WaterDeath
assert(wd.Source==fs.readFile("bugfix/v95/WaterDeath.old.lua"), "WaterDeath differs from v94")
wd.Source=fs.readFile("bugfix/v95/WaterDeath.new.lua")
fs.writeFile(OUT, roblox.serializePlace(game))
print("ok", top, yHi)
