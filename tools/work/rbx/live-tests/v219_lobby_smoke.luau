
-- lobby smoke (SOP Test lobby rebuild): structure preserved, decor present + safe, a dummy spawns on the plaza, walks, is teleported to a pillar top and back.
local out={}
local ws=workspace; local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService"); local Players=game:GetService("Players")
local LS=game:GetService("LogService")
local hub=ws:FindFirstChild("LobbyHub")
out.hub = hub~=nil
local sp=hub and hub:FindFirstChild("LobbySpawn"); local main=hub and hub:FindFirstChild("MainPlatform")
out.spawn = sp and tostring(sp.Position) or "MISSING"
out.spawnSize = sp and tostring(sp.Size)
out.main = main and (tostring(main.Position).." "..tostring(main.Size).." tr="..main.Transparency.." col="..tostring(main.Color)) or "MISSING"
local walls=hub and hub:FindFirstChild("LobbyWalls")
out.walls = walls and #walls:GetChildren() or 0
local wl={} if walls then for _,w in walls:GetChildren() do table.insert(wl, w.Name..":"..tostring(w.Position)..":"..tostring(w.Size)..":cc="..tostring(w.CanCollide)) end end table.sort(wl); out.wallList=table.concat(wl," | ")
local lb=ws:FindFirstChild("LeaderboardHub")
local lbn={} if lb then for _,m in lb:GetChildren() do local d=m:FindFirstChild("DisplayBoard"); table.insert(lbn, m.Name..(d and (":"..tostring(d.Position)..":gui="..tostring(d:FindFirstChildOfClass("SurfaceGui")~=nil)) or ":NODISPLAY")) end end table.sort(lbn)
out.leaderboards=table.concat(lbn," | ")
local dec=ws:FindFirstChild("LobbyDecor")
out.decor = dec~=nil
local n,nColl,unanch,low,minY,emit=0,0,0,0,1e9,0
if dec then for _,d in dec:GetDescendants() do
  if d:IsA("BasePart") then n+=1; if d.CanCollide then nColl+=1 end; if not d.Anchored then unanch+=1 end
    local y=d.Position.Y - d.Size.Magnitude/2; if y<minY then minY=y end end
  if d:IsA("ParticleEmitter") then emit+=1 end
end end
out.decorParts=n; out.decorCollide=nColl; out.decorUnanchored=unanch; out.decorMinYApprox=minY; out.emitters=emit
-- clear zone around the spawn (where teleportToLobby / WaterDeath put players: spawn + 3)
local op=OverlapParams.new(); op.FilterType=Enum.RaycastFilterType.Exclude; op.FilterDescendantsInstances={sp}
local blockers={}
for _,p in ws:GetPartBoundsInRadius(sp.Position+Vector3.new(0,3,0), 8, op) do if p.CanCollide and p~=main then table.insert(blockers,p:GetFullName()) end end
out.spawnBlockers=#blockers; out.spawnBlockerNames=table.concat(blockers,",")
-- floor directly under the spawn
local rp=RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances={sp}
local hit=ws:Raycast(sp.Position+Vector3.new(0,3,0), Vector3.new(0,-20,0), rp)
out.floorUnderSpawn = hit and (hit.Instance:GetFullName().." y="..string.format("%.2f",hit.Position.Y)) or "NONE"
-- walk lanes from the spawn: shapecast a 2x5x1 box 40 studs N/S/E/W at waist height (only lobby geometry counts)
local lanes={}
for name,dir in {N=Vector3.new(0,0,-1),S=Vector3.new(0,0,1),E=Vector3.new(1,0,0),W=Vector3.new(-1,0,0)} do
  local r=ws:Blockcast(CFrame.new(sp.Position+Vector3.new(0,3,0)), Vector3.new(2,4,2), dir*40, rp)
  lanes[name]= r and string.format("%s@%.1f",r.Instance.Name,r.Distance) or "clear40"
end
out.lanes=lanes
-- a real character: spawn at LobbySpawn+3 like the game does, let physics settle, walk, teleport to a pillar top, back to the lobby
local ok,err=pcall(function()
  local d=Instance.new("HumanoidDescription")
  local m=Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
  m.Name="SmokeDummy"; m.Parent=ws
  local root=m.HumanoidRootPart; local hum=m:FindFirstChildOfClass("Humanoid")
  root.CFrame=CFrame.new(sp.CFrame.Position+Vector3.new(0,3,0))
  local t0=os.clock(); while os.clock()-t0<2.5 do task.wait(0.1) end
  out.physicsRuns = (root.Position.Y < sp.Position.Y+2.9) or (root.AssemblyLinearVelocity.Magnitude>0.01)
  out.spawnRest = string.format("%.2f,%.2f,%.2f state=%s floor=%s", root.Position.X, root.Position.Y, root.Position.Z, tostring(hum:GetState()), tostring(hum.FloorMaterial))
  local start=root.Position
  hum:MoveTo(start+Vector3.new(0,0,-24))
  local t1=os.clock(); while os.clock()-t1<4 do task.wait(0.1) end
  out.walk = string.format("moved %.1f studs, y=%.2f", (root.Position-start).Magnitude, root.Position.Y)
  -- round teleport: RoundSystem puts players on a pillar top by setting the root CFrame (not lobby dependent)
  local mp=ws.Arena:FindFirstChild("MiddlePillar")
  local topY=-1e9; for _,p in mp:GetDescendants() do if p:IsA("BasePart") then topY=math.max(topY,p.Position.Y+p.Size.Y/2) end end
  root.CFrame=CFrame.new(200, topY+3, 0)
  local t2=os.clock(); while os.clock()-t2<1.5 do task.wait(0.1) end
  out.roundTeleport = string.format("y=%.2f (pillar top %.2f) under=%s", root.Position.Y, topY, tostring((function() local h=ws:Raycast(root.Position, Vector3.new(0,-10,0)) return h and h.Instance:GetFullName() end)()))
  -- back to the lobby exactly the way teleportToLobby does it
  root.CFrame=CFrame.new(sp.CFrame.Position+Vector3.new(0,3,0))
  local t3=os.clock(); while os.clock()-t3<1.5 do task.wait(0.1) end
  out.backToLobby = string.format("y=%.2f", root.Position.Y)
  m:Destroy()
end)
out.dummyErr = ok and "" or tostring(err)

-- walking proof without a physics step: PathfindingService paths from the spawn to every part of the plaza
local PFS=game:GetService("PathfindingService")
local targets={leaderboards=Vector3.new(200,482,-48), fountainSide=Vector3.new(200,482,16), southGate=Vector3.new(200,482,50), eastTerrace=Vector3.new(253,485,0), westTerrace=Vector3.new(147,485,0), neCorner=Vector3.new(244,482,-46), swCorner=Vector3.new(152,482,46)}
local paths={}
for name,t in targets do
  local okp,res=pcall(function()
    local path=PFS:CreatePath({AgentRadius=1.5, AgentHeight=5, AgentCanJump=false, WaypointSpacing=4})
    path:ComputeAsync(sp.Position+Vector3.new(0,1,0), t)
    local wps=path.Status==Enum.PathStatus.Success and path:GetWaypoints() or {}
    local last=wps[#wps]
    return tostring(path.Status).." wps="..#wps..(last and string.format(" end=%.0f,%.1f,%.0f",last.Position.X,last.Position.Y,last.Position.Z) or "")
  end)
  paths[name]= okp and res or ("ERR "..tostring(res))
end
out.paths=paths
local okS,errS=pcall(function() ws:StepPhysics(0.1) end); out.stepPhysics = okS and "ok" or tostring(errS):sub(1,80)

-- the scripts that reference the lobby still find what they look for (static: source strings unchanged + names resolve)
out.rsLobby = string.find(SSS.RoundSystem.Source, 'lobby:FindFirstChild("LobbySpawn")', 1, true)~=nil
out.wdLobby = string.find(SSS.WaterDeath.Source, 'Workspace.LobbyHub:FindFirstChild("LobbySpawn")', 1, true)~=nil
out.lbMgr = string.find(SSS.LeaderboardManager.Source, 'workspace:WaitForChild("LeaderboardHub", 30)', 1, true)~=nil
out.original = game:GetService("ServerStorage"):FindFirstChild("SOPv219_LobbyOriginal")~=nil
local errs=0; local lines={}
for _,e in LS:GetLogHistory() do if e.messageType==Enum.MessageType.MessageError then errs+=1; if #lines<8 then table.insert(lines,e.message:sub(1,200)) end end end
out.logErrors=errs; out.logErrorLines=table.concat(lines," || ")
return game:GetService("HttpService"):JSONEncode(out)
