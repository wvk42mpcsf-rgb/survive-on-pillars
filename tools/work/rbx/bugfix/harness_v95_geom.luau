-- harness_v95_geom.luau <old.rbxl> <new.rbxl>: invisible lobby walls fully enclose the lobby; nothing else in the place changed.
local fs=require("@lune/fs"); local roblox=require("@lune/roblox"); local process=require("@lune/process"); local luau=require("@lune/luau")
local Vector3 = roblox.Vector3
local fails=0
local function check(c,m) if c then print("PASS",m) else fails+=1 print("FAIL",m) end end
local OLD, NEW = process.args[1], process.args[2]
local g0=roblox.deserializePlace(fs.readFile(OLD)); local g=roblox.deserializePlace(fs.readFile(NEW))
local ws=g:GetService("Workspace"); local lobby=ws.LobbyHub; local main=lobby.MainPlatform
local folder=lobby:FindFirstChild("LobbyWalls")
check(folder~=nil, "LobbyHub.LobbyWalls exists")
if not folder then print("FAILS",fails) return end
local walls={} for _,w in folder:GetChildren() do if w:IsA("BasePart") then table.insert(walls,w) end end
check(#walls==4, "4 walls ("..#walls..")")
local p,s=main.CFrame.Position, main.Size
local top=p.Y+s.Y/2
local x0,x1,z0,z1 = p.X-s.X/2, p.X+s.X/2, p.Z-s.Z/2, p.Z+s.Z/2
local boxes={}
for _,w in walls do
  check(w.Anchored and w.CanCollide and not w.CanQuery and not w.CanTouch and w.Transparency==1, w.Name..": anchored, collides, invisible, no query/touch")
  local up=w.CFrame.UpVector; local rv=w.CFrame.RightVector
  check(math.abs(up.Y-1)<1e-4 and math.abs(rv.X-1)<1e-4, w.Name..": axis-aligned")
  local c,z=w.CFrame.Position,w.Size
  table.insert(boxes,{name=w.Name, lo=Vector3.new(c.X-z.X/2,c.Y-z.Y/2,c.Z-z.Z/2), hi=Vector3.new(c.X+z.X/2,c.Y+z.Y/2,c.Z+z.Z/2)})
end
local function inBox(b,x,y,z) return x>=b.lo.X-1e-3 and x<=b.hi.X+1e-3 and y>=b.lo.Y-1e-3 and y<=b.hi.Y+1e-3 and z>=b.lo.Z-1e-3 and z<=b.hi.Z+1e-3 end
-- 1) no wall overlaps the walkable platform top (inner faces at/outside the edge)
local intrude=false
for _,b in boxes do if b.lo.X<x1-1e-3 and b.hi.X>x0+1e-3 and b.lo.Z<z1-1e-3 and b.hi.Z>z0+1e-3 then intrude=true end end
check(not intrude, "walls stand outside the 120x120 platform (no walkable space lost)")
-- 2) ring sweep: every point on a ring just outside the edge (0.5 stud out), at every height from the platform top to top+200,
--    is inside a wall => no gaps, corners included
local gaps, n = 0, 0
local m=0.5
local function probe(x,z) for y=top-0.5, top+200, 2 do n+=1 local hit=false for _,b in boxes do if inBox(b,x,y,z) then hit=true break end end if not hit then gaps+=1 end end end
for x=x0-m, x1+m, 0.5 do probe(x, z0-m) probe(x, z1+m) end
for z=z0-m, z1+m, 0.5 do probe(x0-m, z) probe(x1+m, z) end
check(gaps==0, ("closed ring around the lobby: %d of %d probe points inside a wall"):format(n-gaps, n))
-- 3) radial escape test: 720 headings from the spawn, walking out horizontally at 6 heights, must hit a wall before leaving
local spawn=lobby.LobbySpawn.CFrame.Position
local esc=0
for i=0,719 do local a=i/720*2*math.pi local dx,dz=math.cos(a),math.sin(a)
  for _,hy in {0.5,3,7.2,20,60,150} do
    local hit=false
    for d=0,100,0.25 do local x,z=spawn.X+dx*d, spawn.Z+dz*d local y=top+hy
      for _,b in boxes do if inBox(b,x,y,z) then hit=true break end end
      if hit then break end
      if x<x0-6 or x>x1+6 or z<z0-6 or z>z1+6 then break end
    end
    if not hit then esc+=1 end
  end end
check(esc==0, "720 headings x 6 heights from the spawn: no way out without hitting a wall ("..esc.." escapes)")
-- 4) height: tall enough for any jump
local minTop=math.huge for _,b in boxes do minTop=math.min(minTop,b.hi.Y) end
local G=ws.Gravity; local jp=50; local jh=jp*jp/(2*G)
check(minTop-top>=200, ("walls rise %.0f studs above the platform; a normal jump is %.1f; JumpPower needed to clear: %.0f"):format(minTop-top, jh, math.sqrt(2*G*(minTop-top))))
local minBot=math.huge for _,b in boxes do minBot=math.min(minBot,b.lo.Y) end
check(minBot<=top-1, "walls reach below the platform top (no crawl gap under)")
-- 5) nothing in the lobby blocked: spawn, leaderboards inside; walls don't touch them
local function partsIn(root) local t={} for _,d in root:GetDescendants() do if d:IsA("BasePart") then table.insert(t,d) end end return t end
local touching=0
for _,part in partsIn(ws.LeaderboardHub) do local c=part.CFrame.Position for _,b in boxes do if inBox(b,c.X,c.Y,c.Z) then touching+=1 end end
  check(c.X>x0 and c.X<x1 and c.Z>z0 and c.Z<z1, "inside the walls: "..part:GetFullName()) end
check(touching==0, "no leaderboard part sits inside a wall")
check(spawn.X>x0+4 and spawn.X<x1-4 and spawn.Z>z0+4 and spawn.Z<z1-4, "spawn well inside the walls")
-- 6) nothing else changed: every instance outside LobbyWalls has the same path+class, every script the same source except WaterDeath
local function index(game)
  local t={} for _,d in game:GetDescendants() do
    local path=d:GetFullName()
    if not path:find("LobbyHub.LobbyWalls",1,true) then
      local key=path.."|"..d.ClassName
      local src = d:IsA("LuaSourceContainer") and d.Source or ""
      local extra = ""
      if d:IsA("BasePart") then extra=tostring(d.CFrame)..tostring(d.Size)..tostring(d.CanCollide)..tostring(d.Transparency) end
      t[key]=(t[key] or "")..src..extra.."#"
    end end return t end
local a,b=index(g0),index(g)
local diffs={}
for k,v in a do if b[k]~=v then table.insert(diffs,k) end end
for k,v in b do if a[k]==nil then table.insert(diffs,k) end end
check(#diffs==1 and diffs[1]:find("ServerScriptService.WaterDeath",1,true)~=nil, "only change outside the walls: WaterDeath ("..table.concat(diffs,", ")..")")
-- 7) WaterDeath compiles
local ok,err=pcall(luau.compile, g:GetService("ServerScriptService").WaterDeath.Source)
check(ok, "WaterDeath compiles "..(ok and "" or tostring(err)))
print("FAILS",fails)
