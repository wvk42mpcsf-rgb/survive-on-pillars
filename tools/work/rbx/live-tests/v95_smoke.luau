-- v95 live smoke: lobby walls present + invisible + enclose the platform, WaterDeath carries the lobby safety net, v94 marks, modules require, 0 log errors.
local SSS=game:GetService("ServerScriptService"); local SG=game:GetService("StarterGui"); local LS=game:GetService("LogService")
local function has(inst, s) return inst ~= nil and string.find(inst.Source, s, 1, true) ~= nil end
local lobby=workspace:FindFirstChild("LobbyHub"); local f=lobby and lobby:FindFirstChild("LobbyWalls"); local main=lobby and lobby:FindFirstChild("MainPlatform")
local wallsOk = f ~= nil and #f:GetChildren()==4
if wallsOk then for _,w in f:GetChildren() do
  if not (w:IsA("BasePart") and w.Anchored and w.CanCollide and not w.CanQuery and not w.CanTouch and w.Transparency==1 and w.Size.Y>=250) then wallsOk=false end end end
-- engine check: a box cast just outside each platform edge hits the walls (overlap query with CanQuery ignored -> use GetPartBoundsInBox with a filter on the folder)
local edgeHits=0
if wallsOk and main then
  local p,s=main.Position,main.Size
  local op=OverlapParams.new(); op.FilterType=Enum.RaycastFilterType.Include; op.FilterDescendantsInstances={f}
  for _,o in ipairs({Vector3.new(0,0,-(s.Z/2+1)),Vector3.new(0,0,s.Z/2+1),Vector3.new(-(s.X/2+1),0,0),Vector3.new(s.X/2+1,0,0)}) do
    local hits=workspace:GetPartBoundsInBox(CFrame.new(p+o+Vector3.new(0,10,0)),Vector3.new(1,1,1),op)
    if #hits>0 then edgeHits+=1 end
  end
end
local marks = {
  walls95 = wallsOk,
  net95 = has(SSS:FindFirstChild("WaterDeath"), "plr:GetAttribute(\"InRound\") ~= true and not drowning[plr]"),
  quest94 = has(SSS:FindFirstChild("DailyQuestManager"), "if d ~= lastDay then"),
  float94 = has(SG:FindFirstChild("FloatingText"), "SOPFloatingText"),
  solo93 = has(SSS:FindFirstChild("RoundSystem"), "local hadOpponents = #participants >= 2"),
}
local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
local parts = {}
for k,v in pairs(marks) do table.insert(parts, k .. "=" .. tostring(v)) end
table.sort(parts)
return string.format("marks: %s | edge probes hit walls %d/4 | modules %d, require fails %d | log errors %d", table.concat(parts, " "), edgeHits, mods, bad, errs)
