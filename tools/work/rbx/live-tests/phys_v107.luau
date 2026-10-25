
local Players=game:GetService("Players"); local RunService=game:GetService("RunService"); local Debris=game:GetService("Debris")
local HttpService=game:GetService("HttpService")
local out={}
local base=Instance.new("Part"); base.Anchored=true; base.Size=Vector3.new(2048,4,400); base.CFrame=CFrame.new(0,3000,0); base.Parent=workspace
local cases={
 {n="sword",p=40,l=0.45},{n="bow",p=56,l=0.32},{n="bat",p=54,l=0.55},{n="kbstick",p=64,l=0.5},{n="snow",p=30,l=0.4},
 {n="hammer",p=40,l=0.7},{n="spear",p=46,l=0.35},{n="glove",p=48,l=0.3},{n="chick24_11",p=24,l=1.1},{n="chick28_1",p=28,l=1.0},
 {n="pull38",p=38,l=0.5},{n="pull32",p=32,l=0.5},{n="boom32",p=32,l=0.35},{n="boom28",p=28,l=0.35},
 {n="pad",pad={up=66,upT=0.18,fwd=56,fwdT=0.8}},{n="pad2",pad={up=60,upT=0.18,fwd=50,fwdT=0.7}},
}
local rigs={}
for i,c in cases do
  local ok,m=pcall(function() return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) end)
  if not ok then out.err=tostring(m) break end
  m.Parent=workspace
  local x=-900+i*110
  m:PivotTo(CFrame.new(x,3005,150)*CFrame.Angles(0,0,0))
  rigs[i]={m=m,c=c,x=x}
end
task.wait(1.5)
for i,r in rigs do
  local root=r.m.HumanoidRootPart
  r.start=root.Position
  local c=r.c
  if c.pad then
    local a=Instance.new("BodyVelocity"); a.MaxForce=Vector3.new(0,1e5,0); a.Velocity=Vector3.new(0,c.pad.up,0); a.P=3000; a.Parent=root; Debris:AddItem(a,c.pad.upT)
    local b=Instance.new("BodyVelocity"); b.MaxForce=Vector3.new(1e5,0,1e5); b.Velocity=Vector3.new(0,0,-c.pad.fwd); b.P=3000; b.Parent=root; Debris:AddItem(b,c.pad.fwdT)
  else
    local bv=Instance.new("BodyVelocity"); bv.MaxForce=Vector3.new(1e5,1e5,1e5); bv.P=3000
    bv.Velocity=Vector3.new(0,0,-c.p)+Vector3.new(0,c.p*c.l,0); bv.Parent=root; Debris:AddItem(bv,0.4)
  end
  r.t0=os.clock(); r.maxY=root.Position.Y
end
local t0=os.clock()
while os.clock()-t0<6 do
  RunService.Heartbeat:Wait()
  for i,r in rigs do
    if not r.done then
      local root=r.m.HumanoidRootPart; local hum=r.m.Humanoid
      r.maxY=math.max(r.maxY, root.Position.Y)
      if os.clock()-r.t0>0.45 and hum.FloorMaterial~=Enum.Material.Air then
        r.done=true; local d=root.Position-r.start
        out[r.c.n]=string.format("dist %.1f up %.1f air %.2f vland %.1f", Vector3.new(d.X,0,d.Z).Magnitude, r.maxY-r.start.Y, os.clock()-r.t0, root.AssemblyLinearVelocity.Magnitude)
      end
    end
  end
end
for i,r in rigs do if not r.done then out[r.c.n]="nolanding y="..tostring(r.m.HumanoidRootPart.Position.Y-r.start.Y) end r.m:Destroy() end
base:Destroy()
return HttpService:JSONEncode(out)
