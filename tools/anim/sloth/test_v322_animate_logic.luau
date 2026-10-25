
-- test_v322_animate_logic.luau <Animate.lua> : runs the REAL Sloth Animate source against a mock Humanoid/Animator and checks
-- which animation plays in each state (walk/run/idle/jump/fall, Hibernate -> sleep -> wake, death clean-up). Tab, Oct 18 2026.
local fs=require("@lune/fs"); local luau=require("@lune/luau"); local process=require("@lune/process")
local SRC=fs.readFile(process.args[1])
local ID={idle1="rbxassetid://83767823334500", yawn="rbxassetid://134295316681303", walk="rbxassetid://77775897266770", run="rbxassetid://125189323684212",
  jump="rbxassetid://72184833406885", fall="rbxassetid://120775396007435", hib="rbxassetid://129317238963175", sleep="rbxassetid://120009372939016", wake="rbxassetid://119054173372302"}
local NAME={} for k,v in ID do NAME[v]=k end
local pass,fail=0,0
local function check(ok,msg) if ok then pass+=1 print("PASS "..msg) else fail+=1 print("FAIL "..msg) end end
-- scheduler
local now=0; local queue={}
local function schedule(t,f,...) table.insert(queue,{t=t,f=f,args=table.pack(...)}) end
local function Signal()
  local s={conns={}}
  local function connect(self,f) local c={f=f,on=true}; table.insert(self.conns,c); return {Disconnect=function() c.on=false end, disconnect=function() c.on=false end} end
  s.Connect=connect; s.connect=connect
  s.Once=function(self,f) local c; c=connect(self,function(...) c.Disconnect() f(...) end) return c end
  s.Fire=function(self,...) for _,c in table.clone(self.conns) do if c.on then c.f(...) end end end
  return s
end
local tracks={}
local function Track(anim)
  local t={Animation=anim, id=anim.AnimationId, playing=false, speed=1, Looped=false, Priority="Core", KeyframeReached=Signal(), Stopped=Signal(), plays=0}
  function t:Play(fade) self.playing=true self.plays+=1 self.speed=1 self.startedAt=now end
  function t:Stop(fade) if self.playing then self.playing=false self.Stopped:Fire() end end
  function t:AdjustSpeed(s) self.speed=s end
  function t:Destroy() self.destroyed=true end
  table.insert(tracks,t); return t
end
local function playing() local out={} for _,t in tracks do if t.playing and not t.destroyed then table.insert(out,NAME[t.id] or t.id) end end table.sort(out) return table.concat(out,",") end
local function playingTrack(name) for _,t in tracks do if t.playing and NAME[t.id]==name then return t end end end
-- fake instances (the v322 rig's Animate has only climb/sit/toolnone configs; idle/walk/run/jump/fall come from the source)
local function Obj(props) local o=props or {} o.ChildAdded=o.ChildAdded or Signal(); o.ChildRemoved=o.ChildRemoved or Signal(); o.Changed=Signal(); o.AncestryChanged=Signal(); o.children=o.children or {}
  function o:FindFirstChild(n) for _,c in self.children do if c.Name==n then return c end end return nil end
  function o:WaitForChild(n) return assert(self:FindFirstChild(n),"WaitForChild "..n) end
  function o:GetChildren() return self.children end
  function o:IsA(c) return self.ClassName==c end
  function o:FindFirstChildOfClass(c) for _,x in self.children do if x.ClassName==c then return x end end return nil end
  return o end
local function Anim(name,id,w) local a=Obj({Name=name,ClassName="Animation",AnimationId=id}) if w then table.insert(a.children,Obj({Name="Weight",ClassName="NumberValue",Value=w})) end return a end
local function Cfg(name,anims) return Obj({Name=name,ClassName="StringValue",children=anims}) end
local script=Obj({Name="Animate",ClassName="LocalScript",children={
  Cfg("climb",{Anim("ClimbAnim","")}), Cfg("sit",{Anim("SitAnim","")}),
  Cfg("toolnone",{Anim("ToolNoneAnim","")}), Obj({Name="PlayEmote",ClassName="BindableFunction"}) }})
local motors={} local function Motor(n) local m=Obj({Name=n,ClassName="Motor6D",angle=0}) function m:SetDesiredAngle(a) self.angle=a end motors[n]=m return m end
local torso=Obj({Name="Torso",ClassName="Part",children={Motor("Right Shoulder"),Motor("Left Shoulder"),Motor("Right Hip"),Motor("Left Hip"),Motor("Neck")}})
local animator=Obj({Name="Animator",ClassName="Animator"}) function animator:GetPlayingAnimationTracks() return {} end
local hum=Obj({Name="Humanoid",ClassName="Humanoid",Health=100,children={animator}})
for _,e in {"Died","Running","Jumping","Climbing","GettingUp","FreeFalling","FallingDown","Seated","PlatformStanding","Swimming"} do hum[e]=Signal() end
function hum:LoadAnimation(a) return Track(a) end
local figure=Obj({Name="Player1",ClassName="Model",children={torso,hum}}) figure.Parent={}
function figure:GetScale() return 1 end
local attrs={}; local attrSig={}
local plr={Name="P1", Chatted=Signal()}
function plr:GetAttribute(k) return attrs[k] end
function plr:GetAttributeChangedSignal(k) attrSig[k]=attrSig[k] or Signal() return attrSig[k] end
local function setAttr(k,v) attrs[k]=v if attrSig[k] then attrSig[k]:Fire() end end
local Players={LocalPlayer=plr} function Players:GetPlayerFromCharacter(c) if c==figure then return plr end end
local game={} function game:GetService(n) if n=="Players" then return Players end error("service "..n) end
local Instance={new=function(c) if c=="Animation" then return Anim("Animation","") end error("Instance.new "..c) end}
local Enum={AnimationPriority={Core="Core",Idle="Idle",Movement="Movement",Action="Action"}}
local env={script=script, game=game, Instance=Instance, Enum=Enum, workspace={}, UserSettings=function() error("no UserSettings in test") end,
  print=print, warn=warn, pairs=pairs, ipairs=ipairs, math=math, string=string, table=table, pcall=pcall, type=type, typeof=type, tostring=tostring, tonumber=tonumber, next=next, error=error, select=select,
  task={delay=function(t,f,...) schedule(now+t,f,...) end, defer=function(f,...) schedule(now,f,...) end, wait=function(t) return coroutine.yield(t or 0) end, spawn=function(f,...) schedule(now,f,...) end},
  wait=function(t) local dt=coroutine.yield(t or 0.03) return dt, now end}
-- run script in coroutine; its main loop yields via wait
local fn=luau.load(SRC,{debugName="SlothAnimate",environment=env})
-- Figure is script.Parent
script.Parent=figure
local co=coroutine.create(fn)
local wakeAt=0
local function resume(...) local ok,d=coroutine.resume(co,...) if not ok then error("script error: "..tostring(d)) end if coroutine.status(co)~="dead" then wakeAt=now+(d or 0.03) end end
resume()
local function run(dt)
  local tend=now+dt
  while true do
    table.sort(queue,function(a,b) return a.t<b.t end)
    local nextT=math.min(wakeAt, queue[1] and queue[1].t or math.huge)
    if nextT>tend then break end
    now=nextT
    if queue[1] and queue[1].t<=now then local q=table.remove(queue,1) q.f(table.unpack(q.args,1,q.args.n))
    elseif coroutine.status(co)=="suspended" and wakeAt<=now then resume(0.1) end
  end
  now=tend
end
-- simulate the natural end of a non-looped track / loop boundary: fire "End" keyframe for the current core track
local function fireEnd(name) local t=playingTrack(name) if t then t.KeyframeReached:Fire("End") end end
run(0.2)
check(playing()=="idle1" or playing()=="yawn","starts in idle ("..playing()..")")
hum.Running:Fire(18); run(0.3)
check(playing()=="walk","walking at 18 -> walk ("..playing()..")")
check(math.abs(playingTrack("walk").speed-1)<1e-6,"walk playback 1.0x at Sloth WalkSpeed 18")
hum.Running:Fire(9); run(0.2); check(math.abs(playingTrack("walk").speed-0.5)<1e-6,"slowed to 9 -> walk plays 0.5x")
hum.Running:Fire(24.75); run(0.3)
check(playing()=="run","sprinting at 24.75 -> run ("..playing()..")")
check(math.abs(playingTrack("run").speed-1)<1e-6,"run playback 1.0x at sprint speed")
hum.Running:Fire(21); run(0.3); check(playing()=="run","21 studs/s stays run (no flicker band)")
hum.Running:Fire(19); run(0.3); check(playing()=="walk","19 studs/s -> back to walk")
hum.Running:Fire(0); run(0.4); check(playing()=="idle1" or playing()=="yawn","stopped -> idle ("..playing()..")")
-- idle variants: re-roll on each End
local yawns=0
for i=1,200 do local cur=playingTrack("idle1") or playingTrack("yawn") fireEnd(NAME[cur.id]) run(0.01) if playingTrack("yawn") then yawns+=1 end end
check(yawns>15 and yawns<70,"lazy yawn shows up now and then from idle ("..yawns.."/200 idle loops, expected ~40)")
hum.Jumping:Fire(); run(0.05); check(playing()=="jump","jump -> jump anim")
hum.FreeFalling:Fire(true); run(0.6); check(playing()=="fall","free fall after the jump -> fall anim ("..playing()..")")
hum.Running:Fire(0); run(0.4)
-- Hibernate
setAttr("SlothImmune",true); hum.PlatformStanding:Fire(true); run(0.3)
check(playingTrack("hib")~=nil,"Hibernate trigger (SlothImmune true) -> hibernate anim plays ("..playing()..")")
check(playingTrack("hib") and playingTrack("hib").Priority=="Action","hibernate is Action priority (over idle/walk)")
check(playingTrack("idle1")==nil and playingTrack("yawn")==nil and playingTrack("walk")==nil,"core anims stopped while lying down")
run(1.5)
check(playingTrack("sleep")~=nil and playingTrack("sleep").Looped==true,"after the flop -> sleep loop plays ("..playing()..")")
run(0.8)
check(playingTrack("hib")==nil,"hibernate track handed over to the sleep loop")
check(math.abs(motors["Right Shoulder"].angle)<1e-9 and math.abs(motors["Left Hip"].angle)<1e-9,"no legacy limb wobble while asleep")
run(3)
setAttr("SlothImmune",false); hum.Running:Fire(0); run(0.3)
check(playingTrack("wake")~=nil and playingTrack("sleep")==nil,"Hibernate ends -> groggy wake plays, sleep stopped ("..playing()..")")
run(1.5); check(playingTrack("wake")==nil,"wake finishes and hands back to idle ("..playing()..")")
check(playingTrack("idle1")~=nil or playingTrack("yawn")~=nil,"idle again after waking")
-- Hibernate again, then die mid-sleep: no wake on a dead body
setAttr("SlothImmune",true); hum.PlatformStanding:Fire(true); run(2.5)
check(playingTrack("sleep")~=nil,"second Hibernate -> sleep again")
hum.Health=0; hum.Died:Fire(); run(0.1); setAttr("SlothImmune",false); run(0.5)
check(playingTrack("wake")==nil and playingTrack("sleep")==nil and playingTrack("hib")==nil,"died while asleep -> sloth anims stopped, no wake on the dead body ("..playing()..")")
print("RESULT "..pass.." pass "..fail.." fail")
