
-- harness_v42_barrier.luau: runs BarrierProximity.lua against mocked instances (lune datatypes for math)
local fs=require("@lune/fs"); local luau=require("@lune/luau"); local R=require("@lune/roblox")
local Vector3,CFrame,UDim2,Color3=R.Vector3,R.CFrame,R.UDim2,R.Color3
local fails=0
local function check(c,m) if c then print("PASS",m) else fails+=1 print("FAIL",m) end end
local function Signal() local s={fns={}} function s:Connect(f) table.insert(self.fns,f) local c={} function c.Disconnect() for i,g in ipairs(s.fns) do if g==f then table.remove(s.fns,i) break end end end return c end function s:Fire(...) for _,f in ipairs(table.clone(self.fns)) do f(...) end end return s end
local tags={} local tagAdded, tagRemoved = Signal(), Signal()
local BASE={BasePart=true,Part=true}
local function new(class,name)
  local o={ClassName=class,Name=name or class,_kids={},_attr={},ChildAdded=Signal(),ChildRemoved=Signal(),AncestryChanged=Signal(),DescendantAdded=Signal()}
  local mt={}
  function o:IsA(c) return c==class or (c=="BasePart" and BASE[class]) or (c=="GuiObject" and (class=="Frame" or class=="ImageLabel")) or (c=="SurfaceGui" and class=="SurfaceGui") end
  function o:GetChildren() local t={} for _,k in ipairs(rawget(o,"_kids")) do table.insert(t,k) end return t end
  function o:GetDescendants() local t={} local function r(x) for _,k in ipairs(rawget(x,"_kids")) do table.insert(t,k) r(k) end end r(o) return t end
  function o:FindFirstChild(n) for _,k in ipairs(rawget(o,"_kids")) do if k.Name==n then return k end end end
  function o:FindFirstChildOfClass(c) for _,k in ipairs(rawget(o,"_kids")) do if k.ClassName==c then return k end end end
  function o:IsDescendantOf(a) local p=rawget(o,"_parent") while p do if p==a then return true end p=rawget(p,"_parent") end return false end
  function o:GetAttribute(k) return rawget(o,"_attr")[k] end
  function o:SetAttribute(k,v) rawget(o,"_attr")[k]=v end
  function o:Destroy() o.Parent=nil end
  mt.__index=function(t,k) if k=="Parent" then return rawget(t,"_parent") end for _,c in ipairs(rawget(t,"_kids")) do if c.Name==k then return c end end return nil end
  mt.__newindex=function(t,k,v)
    if k=="Parent" then
      local old=rawget(t,"_parent")
      if old==v then return end
      if old then local ks=rawget(old,"_kids") for i,x in ipairs(ks) do if x==t then table.remove(ks,i) break end end old.ChildRemoved:Fire(t) end
      rawset(t,"_parent",v)
      if v then table.insert(rawget(v,"_kids"),t) v.ChildAdded:Fire(t) local a=v while a do a.DescendantAdded:Fire(t) a=rawget(a,"_parent") end end
      t.AncestryChanged:Fire(t,v)
    else rawset(t,k,v) end
  end
  return setmetatable(o,mt)
end
local workspace=new("Workspace","Workspace")
workspace.CurrentCamera={CFrame=CFrame.new(0,0,0)}
local function wall(name,pos,size,folder)
  local p=new("Part",name) p.CFrame=CFrame.new(pos) p.Size=size p.Transparency=1 p.CanCollide=true
  local s=new("SurfaceGui","BarrierSigns") s.Enabled=true s.Parent=p
  local f=new("SurfaceGui","BarrierFlash") f.Enabled=true f.Parent=p
  if folder then p.Parent=folder end
  return p
end
local arena=new("Folder","Arena") arena.Parent=workspace
local bar=new("Folder","ArenaBarrier")
-- like the real map: only 2 walls streamed in at script start
local W={N=wall("Wall_N",Vector3.new(200,223,-355),Vector3.new(710,454,2)), S=wall("Wall_S",Vector3.new(200,223,355),Vector3.new(710,454,2)),
 E=wall("Wall_E",Vector3.new(555,223,0),Vector3.new(2,454,710)), Wst=wall("Wall_W",Vector3.new(-155,223,0),Vector3.new(2,454,710)), C=wall("Ceiling",Vector3.new(200,450,0),Vector3.new(710,2,710))}
W.N.Parent=bar W.S.Parent=bar bar.Parent=arena
local root=new("Part","HumanoidRootPart") root.Position=Vector3.new(200,150,0)
local hum=new("Humanoid","Humanoid") hum.Health=100
local char=new("Model","Char") root.Parent=char hum.Parent=char
local plr={Character=char}
local hb=Signal()
local CS={HasTag=function(_,i,t) return tags[i]==t end, GetTagged=function(_,t) local r={} for i,v in pairs(tags) do if v==t then table.insert(r,i) end end return r end,
  GetInstanceAddedSignal=function() return tagAdded end, GetInstanceRemovedSignal=function() return tagRemoved end}
local services={Players={LocalPlayer=plr},RunService={Heartbeat=hb},CollectionService=CS}
local script=new("LocalScript","BarrierProximity")
script:SetAttribute("FullDist",6) script:SetAttribute("FadeDist",12)
local env=setmetatable({game={GetService=function(_,n) return services[n] end},workspace=workspace,script=script,
  Instance={new=function(c) return new(c) end},Vector3=Vector3,CFrame=CFrame,UDim2=UDim2,Color3=Color3,
  Enum={NormalId={Front="Front"},SurfaceGuiSizingMode={PixelsPerStud="PPS"},ScaleType={Fit="Fit"}}},{__index=_G})
local fn=luau.load(fs.readFile("/home/user/tab/work/rbx/patch_gui/v42/BarrierProximity.lua"),{debugName="BarrierProximity",environment=env,injectGlobals=true})
fn()
local holder=workspace:FindFirstChild("BarrierWarnings_Local")
local function step(sec) local t=0 while t<sec do hb:Fire(1/60) t+=1/60 end end
local function patches() local n=0 local mx=0 for _,p in ipairs(holder:GetChildren()) do n+=1 local sg=p:FindFirstChild("Warning") for _,bg in ipairs(sg:GetChildren()) do local img=bg:GetChildren()[1] mx=math.max(mx,1-img.ImageTransparency) end end return n,mx end
local function at(v) root.Position=v step(0.6) return patches() end

check(W.N.BarrierSigns.Enabled==false and W.N.BarrierFlash.Enabled==false, "streamed-in walls: original big icon guis switched off")
check(W.N.CanCollide==true and W.N.Size==Vector3.new(710,454,2), "walls physically unchanged")
local n,op=at(Vector3.new(200,150,0)) check(n==0, "centre of map (355 studs from walls): nothing visible")
n,op=at(Vector3.new(200,150,-300)) check(n==0, "55 studs from N wall: nothing (old script showed ALL walls at <90)")
n,op=at(Vector3.new(200,150,-340.5)) check(n==0, "13.5 studs from N wall: nothing")
n,op=at(Vector3.new(200,150,-345)) print("  9 studs -> opacity",op) check(n==1 and op>0.05 and op<0.8, "9 studs: patch fading in, partial")
n,op=at(Vector3.new(200,150,-350)) print("  4 studs -> opacity",op) check(n==1 and op>0.85, "4 studs: fully visible")
local p=holder:GetChildren()[1]
check(math.abs(p.CFrame.Position.X-200)<0.01 and math.abs(p.CFrame.Position.Y-150)<0.01 and p.CFrame.Position.Z>-354.1, "patch centred on the closest point, on the INSIDE face")
print("  look",p.CFrame.LookVector,p.CFrame.Position) check(p.CFrame.LookVector.Z>0.99, "patch faces into the arena")
-- run along the wall: patch follows
n,op=at(Vector3.new(400,150,-350)) p=holder:GetChildren()[1] check(math.abs(p.CFrame.Position.X-400)<0.01, "patch follows the player along the wall (not wall centre)")
n,op=at(Vector3.new(200,150,0)) check(n==0, "walk back to middle: hidden again")
-- wall streaming in mid-round (E wall not present at start)
n,op=at(Vector3.new(551,150,0)) check(n==0, "E wall not streamed yet: nothing (and no error)")
W.E.Parent=bar step(0.2)
check(W.E.BarrierSigns.Enabled==false, "E wall streams in mid-round: its big icons switched off")
n,op=at(Vector3.new(551,150,0)) p=holder:GetChildren()[1] check(n==1 and op>0.85 and p.CFrame.LookVector.X<-0.99, "E wall streamed in: patch shows when 3 studs away, facing inward")
-- stream out while showing
W.E.Parent=nil step(0.3) check(#holder:GetChildren()==0, "E wall streams out: its patch removed, no error")
-- a barrier cloned in per round with the tag (outside the folder)
local extra=wall("RoundBarrier",Vector3.new(200,150,100),Vector3.new(50,50,2)) tags[extra]="SOP_Barrier" extra.Parent=workspace tagAdded:Fire(extra)
n,op=at(Vector3.new(200,150,96)) check(n==1 and op>0.85 and extra.BarrierSigns.Enabled==false, "tagged barrier added mid-round: handled")
extra.Parent=nil tagRemoved:Fire(extra) step(0.3) check(#holder:GetChildren()==0, "tagged barrier removed: cleaned up")
-- corner: two patches
W.Wst.Parent=bar step(0.1)
n,op=at(Vector3.new(-150,150,-350)) check(n==2, "corner: both nearby walls warn")
-- ceiling (flight)
W.C.Parent=bar step(0.1)
n,op=at(Vector3.new(200,446,0)) p=holder:GetChildren()[1] check(n==1 and p.CFrame.LookVector.Y<-0.99, "ceiling: patch on the underside when flying up to it")
-- lobby is above the ceiling at Y480
n,op=at(Vector3.new(200,483,0)) check(n==0, "lobby (Y483, above the ceiling): nothing")
-- death hides
n,op=at(Vector3.new(200,150,-350)) check(n==1,"back at wall") hum.Health=0 step(0.6) check(#holder:GetChildren()==0, "dead: hidden")
hum.Health=100
-- tuning via attributes
script:SetAttribute("FadeDist",30) script:SetAttribute("FullDist",20)
n,op=at(Vector3.new(200,150,-336)) check(n==1 and op>0.85, "attributes retune live (Full 20 -> fully visible at 18 studs)")
-- perf: work per heartbeat when far
script:SetAttribute("FadeDist",12) script:SetAttribute("FullDist",6)
at(Vector3.new(200,150,0))
print(fails==0 and "ALL PASS" or ("FAILS "..fails))
