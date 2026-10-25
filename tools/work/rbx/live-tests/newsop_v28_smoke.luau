-- NEWSOP v16 live smoke (+richer colours on the 13 new items, Coconut back to its original model)
-- NEWSOP v15 live smoke (+7 more item models: Shovel, Throwing Axe, Shuriken, Beach Ball, Watermelon, Coconut, Water Balloon; sea-palette pickup pop)
-- NEWSOP v14 live smoke (+7 more rebuilt item models + icons: Trident, Anchor, Hammer, Magnet, Dynamite, Pickaxe, Rubber Duck)
-- NEWSOP v13 live smoke (+NEXT ITEM pill in the round-1 mockup look, old Dark-Tech player card disabled)
-- NEWSOP v12 live smoke (+SopUI clover drift in every panel, NEXT ITEM pill gap, kill feed steps aside on the result card)
-- NEWSOP v11 live smoke (+richer item textures, lobby leaderboard posts as ruin columns)
-- NEWSOP v10 live smoke (+8 more item models + icons)
-- NEWSOP v9 live smoke (+GUI declutter: FloatingText off, no FIGHT!/WATER RISING duplicate popups, no item toast, item name card restyle)
-- NEWSOP v8 live smoke (+hotbar in shop language, item categories, 21 items retired)
-- NEWSOP v7 live smoke (+foam follows water, base moss, TNT countdown margin)
-- NEWSOP v6 live smoke (+hotbar icons/slots)
-- NEWSOP v5 live smoke (+8 more items, shaft seams)
-- NEWSOP v4 live smoke (+Sword/TNT art)
-- NEWSOP v3 live smoke (+water/lighting/foam)
-- NEWSOP v2 live smoke (pillar art) on New SOP new test; base v206 smoke
-- v206 live smoke (v205 base): Kangaroo leg meshes (back slit welded) + all 7 Kangaroo textures (joey cheeks, belly bottom, leg seam, despeckle, gutter fill).
-- v205 live smoke (v204 base): Skin_Joey now welded to Skin_Torso (was Torso -> rotated 180 onto the back); joey orientation check added.
-- v204 live smoke (v203 base): Kangaroo Head/Legs textures, Torso mesh+texture, NEW Skin_Joey (own mesh+texture, welded to Torso).
-- v203 live smoke (v202 base): Kangaroo Torso skin swapped for the tail fix (new mesh 86349088757250 + texture 135980743914031).
-- v202 live smoke (v201 base): + Kangaroo/Tank kit skins: new mesh/texture ids, matte SurfaceAppearance, Precise fidelity, welds follow.
-- v201 live smoke (v200 base): + TNT fuse 5 s + countdown billboard tree + beep asset.
-- v200 live smoke (v199 base): + self-affect flags/helpers (CombatUtil.selfEx etc.), BotAI hazard avoidance.
-- v199 live smoke (v198 base): + StarterGui client scripts in SOPClientScripts (run once), rising water core 480 + ring.
-- v198 live smoke (v197 base): + perf pass (item mesh hulls dropped, barrier guis emptied, underwater 10 Hz).
-- v197 live smoke (v196 base): + the 15 new items (AH2+AI).
-- v196 live smoke (v195 base): + touch aim (AimInput) + client error log.
-- v194 live smoke (v193 base) (v119 base) (item overhaul): items + modules + anims load + held-item geometry + a real bow shot / sword swing between two dummies.
local RS=game:GetService("ReplicatedStorage"); local SS=game:GetService("ServerStorage"); local SSS=game:GetService("ServerScriptService")
local Players=game:GetService("Players"); local LS=game:GetService("LogService"); local HttpService=game:GetService("HttpService")
local out={}
local IS=RS:FindFirstChild("ItemSystem")
local Defs=IS and require(IS.ItemDefs)
local items=SS:FindFirstChild("Items")
local names={}
for _,t in items:GetChildren() do table.insert(names, t.Name.."("..tostring(t:GetAttribute("ItemId"))..","..tostring(t:GetAttribute("Uses"))..","..#t:GetChildren()..")") end
table.sort(names)
out.items=table.concat(names," ")
out.previewsGone = RS:FindFirstChild("ItemPreviews")==nil
out.dropOff = (function() for _,t in items:GetChildren() do if t.CanBeDropped then return false end end return true end)()
out.ctrl = string.find(game:GetService("StarterGui").SOPClientScripts.ControlSystem.Source, "_G.SOPItemInput", 1, true) ~= nil
out.arrowAsset = IS and IS:FindFirstChild("Assets") and IS.Assets:FindFirstChild("Arrow")~=nil
out.shortN = (function() local n=0 for _ in (Defs and Defs.ShortDesc or {}) do n+=1 end return n end)() -- v192 tooltip short lines
out.tipW = string.find(game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source, "local TIP_W = 156", 1, true) ~= nil
-- v193 next-item timer: server sets SOPNextItemAt per give cycle (paced loop), BackpackUI pill reads it
do
  local rsSrc = SSS.RoundSystem.Source
  local bpSrc = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source
  out.niServer = string.find(rsSrc, "setNextItemAt(aliveParticipants, nextAt)", 1, true) ~= nil and string.find(rsSrc, "clearNextItemAt() -- v193: round over", 1, true) ~= nil and string.find(rsSrc, "local ITEM_INTERVAL = 10", 1, true) ~= nil
  out.niClient = string.find(bpSrc, 'Name = "NextItemTimer"', 1, true) ~= nil and string.find(bpSrc, 'local NI_ATTR = "SOPNextItemAt"', 1, true) ~= nil
  local f = Instance.new("Folder")
  local t = workspace:GetServerTimeNow() + 10
  local ok = pcall(function() f:SetAttribute("SOPNextItemAt", t) end)
  out.niAttr = ok and math.abs((f:GetAttribute("SOPNextItemAt") or 0) - t) < 1e-3
  f:SetAttribute("SOPNextItemAt", nil)
  out.niAttrClear = f:GetAttribute("SOPNextItemAt") == nil
  out.serverTime = workspace:GetServerTimeNow()
  f:Destroy()
end
-- every animation loads in this place
local function rig(kind)
  local d=Instance.new("HumanoidDescription")
  local m=Players:CreateHumanoidModelFromDescription(d, kind)
  m.Parent=workspace
  return m
end
local animOk, animBad = 0, {}
local geo={}
for _,kind in {Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6} do
  local okR, m = pcall(rig, kind)
  if not okR then out["rig"..tostring(kind)]=tostring(m) continue end
  local rk = kind==Enum.HumanoidRigType.R6 and "R6" or "R15"
  m:PivotTo(CFrame.new(0, 600, 0))
  m.HumanoidRootPart.Anchored=true
  local hum=m:FindFirstChildOfClass("Humanoid"); local an=hum:FindFirstChildOfClass("Animator") or Instance.new("Animator",hum)
  local tracks={}
  for name,id in Defs.Anims[rk] do
    local a=Instance.new("Animation"); a.AnimationId=id
    local ok,tr=pcall(function() return an:LoadAnimation(a) end)
    if ok and tr then
      local t0=os.clock(); while tr.Length==0 and os.clock()-t0<3 do task.wait(0.05) end
      if tr.Length>0 then animOk+=1 tracks[name]=tr else table.insert(animBad, rk..":"..name) end
    else table.insert(animBad, rk..":"..name.."!") end
  end
  local j={}
  for _,d in m:GetDescendants() do
    if d:IsA("Motor6D") then j[d.Name]={p0=d.Part0.Name,p1=d.Part1.Name,c0={d.C0:GetComponents()},c1={d.C1:GetComponents()}} end
    if d:IsA("Attachment") and d.Name=="RightGripAttachment" then j.RightGripAttachment={parent=d.Parent.Name,cf={d.CFrame:GetComponents()}} end
  end
  local sizes={} for _,p in m:GetChildren() do if p:IsA("BasePart") then sizes[p.Name]={p.Size.X,p.Size.Y,p.Size.Z} end end
  geo[rk]={joints=j,sizes=sizes}
  m:Destroy()
end
out.anims=animOk; out.animBad=table.concat(animBad," ")

-- v101: left-hand bow geometry in the real engine (scripts don't run in this session, so the weld is made here the same way ItemHandler does)
local lh={}
for _,kind in {Enum.HumanoidRigType.R15, Enum.HumanoidRigType.R6} do
  local rk = kind==Enum.HumanoidRigType.R6 and "R6" or "R15"
  local okR, m = pcall(rig, kind)
  if not okR then lh[rk]=tostring(m) continue end
  m:PivotTo(CFrame.new(0, 600, 0)); m.HumanoidRootPart.Anchored=true
  local hum=m:FindFirstChildOfClass("Humanoid"); local an=hum:FindFirstChildOfClass("Animator") or Instance.new("Animator",hum)
  local res={}
  for _,pair in {{"Bow","LBowDraw"},{"Slingshot","LSlingDraw"}} do
    local tool=items:FindFirstChild(pair[1]):Clone()
    local root=tool:FindFirstChild("HoldRoot"); local hw=root and root:FindFirstChild("HandleHold")
    res[pair[1].."_parts"]= (root and hw and root:FindFirstChild("Nock") and root:FindFirstChild("String1") and tool:GetAttribute("LeftHold")) and true or false
    tool.Parent=m
    local hand=m:FindFirstChild("LeftHand") or m:FindFirstChild("Left Arm")
    local att=hand:FindFirstChild("LeftGripAttachment")
    local d=Defs.Items[pair[1]]
    local lw=Instance.new("Weld"); lw.Name="LeftHold"; lw.Part0=hand; lw.Part1=root
    lw.C0=CFrame.new(att and att.Position or Vector3.new(0,-1,0))*CFrame.Angles(-math.pi/2,0,0)*CFrame.Angles(0,0,math.rad(d.leftHold.cant)); lw.Parent=root
    hw.Enabled=false
    local a=Instance.new("Animation"); a.AnimationId=Defs.Anims[rk][pair[2]]
    local tr=an:LoadAnimation(a); tr:Play(0)
    task.wait(1.0)
    local rel=m.HumanoidRootPart.CFrame:PointToObjectSpace(root.Position)
    local rh=(m:FindFirstChild("RightHand") or m:FindFirstChild("Right Arm"))
    local rga=rh:FindFirstChild("RightGripAttachment")
    local relH=m.HumanoidRootPart.CFrame:PointToObjectSpace(rga and rga.WorldPosition or rh.Position)
    local fr=m.HumanoidRootPart.CFrame:VectorToObjectSpace(root.CFrame.LookVector)
    res[pair[1]]=string.format("grip %.2f %.2f %.2f | rhand %.2f %.2f %.2f | front %.2f %.2f %.2f | playing %s t=%.2f", rel.X,rel.Y,rel.Z, relH.X,relH.Y,relH.Z, fr.X,fr.Y,fr.Z, tostring(tr.IsPlaying), tr.TimePosition)
    tr:Stop(0); tool:Destroy()
  end
  lh[rk]=res
  m:Destroy()
end
out.leftHold=lh

-- v107: projectile visual pivots (must sit on the item origin / balance point, not studs away)
local piv={}
for _,mdl in IS.Assets:GetChildren() do
  if mdl:IsA("Model") and mdl.PrimaryPart then
    local d=(mdl:GetPivot().Position - mdl.PrimaryPart.Position).Magnitude
    piv[mdl.Name]=math.floor(d*100)/100
  end
end
out.pivots=piv
-- v107 sounds
local CP=game:GetService("ContentProvider")
local snd={}
for _,n in {"Squeak","Boing","Reel","Chain","Bubbles","BubblePop","Wind","GravHum","Zap","Thunder","Whip","Splat","Shrink","Drum"} do
  local s=Instance.new("Sound"); s.SoundId=Defs.Sounds[n].id; s.Parent=workspace
  local st="?"
  CP:PreloadAsync({s}, function(_,status) st=tostring(status) end)
  snd[n]=st.." "..string.format("%.2f", s.TimeLength)
  s:Destroy()
end
out.sounds107=snd
out.v111 = {}
for _,tn in {"Grappling Hook","Gravity Bomb","Bubble Wand","Wind Fan","Magnet","Portal Pads","Lightning Staff","Mirror Shield","Lasso","Shrink Ray","Glue Bomb","Thunder Drum","Balloons","Decoy","Cannon","Trampoline","Freeze Ray","Honey Pot","Cloud Jar","Hourglass","Wrecking Ball","Pogo Stick","Rocket Boots","Pinata","Bee Hive","Anvil","Jack-in-the-Box","Slippery Potion","Magic Carpet","Tornado","Megaphone","Kite","Ink Bottle","Ghost Potion","Bowling Ball","Hot Potato","Jetpack","Umbrella","Snow Globe","Bubblegum","Yo-Yo","Gravity Remote","Mystery Box","Boombox","Caltrops","Sticky Hand","Teleport Remote","Super Mushroom","Whistle","Lantern","Buzzsaw","Spring Shoes","Bolas","Drill","Cream Pie","Leaf Blower"} do
  local t=SS.Items:FindFirstChild(tn)
  out.v111[tn]= t and (tostring(t:GetAttribute("ItemId")).."/"..tostring(t:GetAttribute("Uses")).."/"..#t:GetChildren()) or "MISSING"
end
out.v111.grappleTip = SS.Items:FindFirstChild("Grappling Hook") and SS.Items["Grappling Hook"].Handle:FindFirstChild("RodTip") ~= nil
out.v111.spinWeld = SS.Items:FindFirstChild("Wind Fan") and SS.Items["Wind Fan"]:FindFirstChild("SpinWeld", true) ~= nil
out.v111.assets = (IS.Assets:FindFirstChild("GrappleClaw") and IS.Assets:FindFirstChild("GravityBomb") and IS.Assets:FindFirstChild("Bubble") and IS.Assets:FindFirstChild("PortalPad") and IS.Assets:FindFirstChild("LassoLoop") and IS.Assets:FindFirstChild("GlueBomb") and IS.Assets:FindFirstChild("GluePuddle") and IS.Assets:FindFirstChild("CannonBall") and IS.Assets:FindFirstChild("HoneyBlob") and IS.Assets:FindFirstChild("CloudPlatform") and IS.Assets:FindFirstChild("InkBlob") and IS.Assets:FindFirstChild("HotPotato") and IS.Assets:FindFirstChild("BowlingBall") and IS.Assets:FindFirstChild("SnowGlobe") and IS.Assets:FindFirstChild("GumBubble") and IS.Assets:FindFirstChild("Jetpack") and IS.Assets:FindFirstChild("YoYo") and IS.Assets:FindFirstChild("Caltrop") and IS.Assets:FindFirstChild("StickyHandTip") and IS.Assets:FindFirstChild("BeaconPad") and IS.Assets:FindFirstChild("SawBlade") and IS.Assets:FindFirstChild("Bolas") and IS.Assets:FindFirstChild("PieSplat")) ~= nil
out.rodTip = SS.Items:FindFirstChild("Fishing Rod") and SS.Items["Fishing Rod"].Handle:FindFirstChild("RodTip") ~= nil
local B=require(IS.Ballistics)
out.boomBack=(B.boomerangPos(Vector3.new(0,10,0), Vector3.new(0,0,-54), 6, B.boomerangTime(54)) - Vector3.new(0,10,0)).Magnitude

local mods, bad = 0, 0
for _,d in ipairs(SSS:GetDescendants()) do
  if d:IsA("ModuleScript") then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end
end
for _,n in {"ItemDefs","Ballistics","ItemAnims"} do local d=IS:FindFirstChild(n) if d then mods+=1 local ok,e=pcall(require,d) if not ok then bad+=1 print("REQFAIL",d:GetFullName(),tostring(e)) end end end
out.mods=mods; out.reqFails=bad
local errs = 0
for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 print("ERR",m.message) end end
out.logErrors=errs
out.geo=geo
-- v194 aim overhaul
pcall(function()
  local B=require(IS.Ballistics)
  local n=0 for _ in (Defs.Ballistics or {}) do n+=1 end
  out.balN=n
  local bp=Defs.Items.Bow.proj
  out.bowG=bp.gravity; out.bowAssist=bp.assist; out.rocketG=Defs.Items.RocketLauncher.proj.gravity
  local o,tgt=Vector3.new(0,10,0),Vector3.new(0,10,-60)
  local sp=B.speedFor(bp,0.12); local dir=B.aimDir(bp,o,tgt,sp)
  local best=math.huge for i=0,1200 do local p=B.position(o,dir*sp,bp.gravity,i/400) best=math.min(best,(p-tgt).Magnitude) end
  out.bowTapMiss=best
  local g0=B.solve(o,tgt,100,0); out.solveG0=g0 and g0.Z==g0.Z
  out.aimSrc=string.find(IS.AimController.Source,"Ballistics.aimDir(def.proj, origin, target, speed",1,true)~=nil
  local ic=game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source
  out.noReticle=string.find(ic,"dot.Visible = false",1,true)~=nil and string.find(ic,"setMouseIcon(not centred)",1,true)==nil
  out.crosshairUIOff=game:GetService("StarterGui").CrosshairUI:GetAttribute("CrosshairEnabled")==false
  out.botDir=string.find(SSS.BotAI.Source,"Ballistics.botDir(def.proj",1,true)~=nil
end)
-- v196 touch aim + client error log
pcall(function()
  out.aimInput = IS:FindFirstChild("AimInput")~=nil and (pcall(require, IS.AimInput))
  local ic=game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source
  out.touchWired = string.find(ic,"aimInput = AimInput.new({",1,true)~=nil and string.find(ic,"if not touchOwned() then onDown() end",1,true)~=nil
  out.acOverride = string.find(IS.AimController.Source,"function AimController.setOverride",1,true)~=nil
  out.reporter = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("ClientErrorReporter")~=nil and RS:FindFirstChild("ClientErrorReport")~=nil
  local L = require(SSS.ClientErrorLog)
  local fake = { UserId = -196, Name = "SmokeTest" }
  local kept = 0
  for i=1,25 do if L.add(fake, "smoke error "..i..string.rep("x",400), "trace", "Smoke", "touch") then kept += 1 end end
  out.errLogKept = kept
  local last = L.recent(1)[1]
  out.errLogTrunc = last and #last.msg == 300
  out.errLogN = #L.buffer
  out.errGlobal = _G.SOPClientErrors ~= nil
end)
do -- v197: the 15 new items are in the pool with defs, short lines, ballistics for the 2 throws
  local miss = {}
  for _,id in {"Quill","Mitten","Sprinkler","Stapler","Frog","Tent","Corn","Shark","Ukulele","Tumbleweed","Lunchbox","Hairbrush","Panda","Radio","Owl"} do
    local t = items:FindFirstChild(id)
    if not t or not (Defs and Defs.Items[id]) or not Defs.ShortDesc[id] then table.insert(miss, id) end
  end
  out.v197miss = table.concat(miss, ",")
  out.v197ball = Defs and Defs.Ballistics.Stapler ~= nil and Defs.Ballistics.Corn ~= nil and Defs.Items.Stapler.proj.gravity == 0 and Defs.Items.Corn.proj.gravity == 65
  out.itemN = #items:GetChildren()
  out.v197assets = IS.Assets:FindFirstChild("Owl") ~= nil and IS.Assets:FindFirstChild("Corn") ~= nil
end
do -- v198 perf checks (live)
  local boxN, other, pcd = 0, 0, 0
  for _,root in {IS.Assets, items} do
    for _,d in root:GetDescendants() do
      if d:IsA("MeshPart") then
        if d.CollisionFidelity == Enum.CollisionFidelity.Box then boxN += 1 else other += 1 end
      end
    end
  end
  out.v198box = boxN out.v198notBox = other
  -- a cloned asset still renders (has its mesh) and scales
  local a = IS.Assets:FindFirstChild("Owl")
  local okC, info = pcall(function()
    local m = a:Clone() m.Parent = workspace m:ScaleTo(5)
    local mp = m:FindFirstChildWhichIsA("MeshPart", true)
    local r = tostring(mp.MeshContent.Uri or mp.MeshId) .. " size " .. tostring(mp.Size)
    m:Destroy() return r
  end)
  out.v198clone = okC and info or ("ERR " .. tostring(info))
  local signs, kids = 0, 0
  for _,d in workspace.Arena:GetDescendants() do if d:IsA("SurfaceGui") and (d.Name == "BarrierSigns" or d.Name == "BarrierFlash") then signs += 1 kids += #d:GetChildren() if d.Enabled then kids += 1000 end end end
  out.v198signs = signs .. " guis, " .. kids .. " children/enabled"
  out.v198under = string.find(game:GetService("StarterGui").SOPClientScripts.UnderwaterEffect.Source, "RunService.Heartbeat:Connect", 1, true) ~= nil
  out.wsDesc = #workspace:GetDescendants()
end
-- v199: respawn layout + rising water on a real server
do
  local SGs = game:GetService("StarterGui")
  local loose = 0 for _,c in SGs:GetChildren() do if c:IsA("LuaSourceContainer") then loose += 1 end end
  local box = SGs:FindFirstChild("SOPClientScripts")
  local en, dis = 0, 0
  if box then for _,s in box:GetChildren() do if s:IsA("LocalScript") then if s.Disabled then dis += 1 else en += 1 end end end end
  out.v199layout = ("loose %d, box %s RoS=%s keep=%s, %d enabled + %d disabled, PlayerCard RoS=%s"):format(loose, tostring(box ~= nil),
    tostring(box and box.ResetOnSpawn), tostring(box and box:GetAttribute("PanelHudKeep")), en, dis, tostring(SGs.PlayerCard.ResetOnSpawn))
  local rsSrc = SSS.RoundSystem.Source
  out.v199roundSrc = string.find(rsSrc, "local RISE_CORE = 480", 1, true) ~= nil and string.find(rsSrc, "Vector3.new(RISE_CORE, 4, RISE_CORE), Enum.Material.Water", 1, true) ~= nil and string.find(rsSrc, "local ITEM_INTERVAL = 10", 1, true) ~= nil
  -- time real terrain writes on this server: one 4-stud layer, old 724 slab vs new 480 core (+ ring part move), 5 layers each, cleared after
  local T = workspace.Terrain
  local function timeFill(size, y0)
    local t0 = os.clock()
    for k = 0, 4 do T:FillBlock(CFrame.new(200, y0 + k * 4 + 2, 0), Vector3.new(size, 4, size), Enum.Material.Water) end
    local dt = (os.clock() - t0) * 1000 / 5
    local okR, mat = pcall(function() return T:ReadVoxels(Region3.new(Vector3.new(-40, y0, -240), Vector3.new(-36, y0 + 4, -236)):ExpandToGrid(4), 4) end)
    local corner = okR and tostring(mat[1][1][1]) or "?"
    local okR2, mat2 = pcall(function() return T:ReadVoxels(Region3.new(Vector3.new(500, y0, 300), Vector3.new(504, y0 + 4, 304)):ExpandToGrid(4), 4) end)
    local outer = okR2 and tostring(mat2[1][1][1]) or "?"
    T:FillBlock(CFrame.new(200, y0 + 10, 0), Vector3.new(size, 20, size), Enum.Material.Air)
    return dt, corner, outer
  end
  local okW, a, ac, ao = pcall(timeFill, 724, 300)
  local okW2, b, bc, bo = pcall(timeFill, 480, 340)
  out.v199water = okW and okW2 and ("per layer: 724 slab %.2f ms (core corner %s, outer %s) vs 480 core %.2f ms (core corner %s, outer %s)"):format(a, ac, ao, b, bc, bo) or ("ERR " .. tostring(a) .. tostring(b))
end

-- v200: SELF-AFFECT (items catch their owner: placed traps after 1 s grace + step-out-once, chasers' boom, blasts away from you)
do
  local cnt = { grace = 0, hunter = 0, blast = 0 }
  local onItems = 0
  for id, v in pairs(Defs.SelfAffect or {}) do cnt[v] = (cnt[v] or 0) + 1 if Defs.Items[id] and Defs.Items[id].selfAffect == v then onItems += 1 end end
  local nItems = 0 for _ in pairs(Defs.Items) do nItems += 1 end
  out.v200flags = ("items %d, grace %d, hunter %d, blast %d, copied onto items %d, E Ukulele=%s Hammer=%s PaintBucket=%s, Bow=%s"):format(nItems, cnt.grace, cnt.hunter, cnt.blast, onItems,
    tostring(Defs.Items.Ukulele.selfAffect), tostring(Defs.Items.Hammer.selfAffect), tostring(Defs.Items.PaintBucket.selfAffect), tostring(Defs.Items.Bow.selfAffect))
  local CU = require(SSS.CombatUtil)
  local okT, res = pcall(function()
    local m = Instance.new("Model") m.Name = "SelfTestOwner"
    local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Anchored = true r.CanCollide = false r.Position = Vector3.new(0, 700, 0) r.Parent = m
    m.Parent = workspace
    local e = { owner = m, def = Defs.Items.BearTrap, t0 = os.clock(), pos = Vector3.new(0, 697, 0) }
    local a = CU.selfEx(e) == m                      -- in the grace
    e.t0 = os.clock() - 2
    local b = CU.selfEx(e) == m                      -- grace over, never stepped out
    r.Position = Vector3.new(20, 700, 0)
    local c = CU.selfEx(e) == nil                    -- stepped out = armed for the owner
    r.Position = Vector3.new(0, 700, 0)
    local d = CU.selfEx(e) == nil                    -- stays armed when they come back
    local u = { owner = m, def = Defs.Items.Ukulele, t0 = 0, pos = Vector3.zero }
    local f = CU.selfEx(u) == m                      -- an unflagged item: owner always left out (as before)
    local g = CU.blastEx({ def = Defs.Items.Fireball, shooter = m, t0 = os.clock() - 1 }) == nil and CU.blastEx({ def = Defs.Items.Bow, shooter = m, t0 = 0 }) == m
    local h = CU.selfBlast(Defs.Items.Dynamite, m) == nil and CU.selfBlast(Defs.Items.Hammer, m) == m
    local k = CU.isSelfKnock(m, m) == true and CU.isSelfKnock(m, nil) == false
    -- (ownHazards is added to CombatUtil by the ItemHandler script; this execution context has its own require cache, so check the source)
    local hz = string.find(SSS.ItemHandler.Source, "function CombatUtil.ownHazards(model)", 1, true) ~= nil
    m:Destroy()
    return table.concat({ tostring(a), tostring(b), tostring(c), tostring(d), tostring(f), tostring(g), tostring(h), tostring(k), tostring(hz) }, ",")
  end)
  out.v200selfEx = okT and res or ("ERR " .. tostring(res))
  local okB, BotAI = pcall(require, SSS.BotAI)
  out.v200bot = okB and (type(BotAI.avoidPath) == "function" and type(BotAI.escapeOwn) == "function" and BotAI.makePersonality().clumsy ~= nil
    and BotAI.ITEMS["Gravity Bomb"] and BotAI.ITEMS["Gravity Bomb"].min) or ("ERR " .. tostring(BotAI))
  out.v200src = string.find(SSS.ItemHandler.Source, "CombatUtil.selfEx(e)", 1, true) ~= nil and string.find(SSS.ItemHandler.Source, "no credit, no tag", 1, true) ~= nil
    and string.find(game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source, "model ~= player.Character then -- v200", 1, true) ~= nil
end

-- v201: TNT fuse 5 s + server-made 5-4-3-2-1 billboard (white, red on 3-2-1), client pop + the game's Beep
do
  local p = Defs.Items.TNT.place
  out.v201fuse = ("TNT fuse %s, radius %s, max %s, min %s; ClockBomb %s Radio %s Pinata %s"):format(tostring(p.fuse), tostring(p.blastRadius), tostring(p.blastMax), tostring(p.blastMin),
    tostring(Defs.Items.ClockBomb.place.fuse), tostring(Defs.Items.Radio.place and Defs.Items.Radio.place.build or Defs.Items.Radio.place and Defs.Items.Radio.place.fuse), tostring(Defs.Items.Pinata.place.fuse))
  out.v201desc = Defs.Items.TNT.desc
  local ih = SSS.ItemHandler.Source
  local ic = game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source
  out.v201src = string.find(ih, "function ItemHandler.tntCountdown(m, spot, fuse)", 1, true) ~= nil and string.find(ih, "ItemHandler.tntCountdownSet(bb, left)", 1, true) ~= nil
    and string.find(ic, 'if itemId == "TNT" and model then -- v201', 1, true) ~= nil
  local okB, res = pcall(function() -- the same instance tree the server builds, made here to prove every property/enum exists live
    local host = Instance.new("Part") host.Name = "SOPFuseCountdownHost" host.Size = Vector3.new(0.2, 0.2, 0.2) host.Transparency = 1
    host.Anchored = true host.CanCollide = false host.CanQuery = false host.CanTouch = false host.CastShadow = false host.Massless = true
    host.CFrame = CFrame.new(0, 720, 0) host.Parent = workspace
    local bb = Instance.new("BillboardGui") bb.Name = "SOPFuseCountdown" bb.Adornee = host bb.AlwaysOnTop = true bb.LightInfluence = 0 bb.ResetOnSpawn = false
    bb.MaxDistance = 160 bb.Size = UDim2.new(3.2, 46, 3.2, 46) bb.ClipsDescendants = false
    local lbl = Instance.new("TextLabel") lbl.Name = "Num" lbl.BackgroundTransparency = 1 lbl.AnchorPoint = Vector2.new(0.5, 0.5) lbl.Position = UDim2.fromScale(0.5, 0.5)
    lbl.Size = UDim2.fromScale(1, 1) lbl.Font = Enum.Font.FredokaOne lbl.TextScaled = true lbl.TextStrokeTransparency = 1 lbl.Parent = bb
    local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(28, 16, 12) st.Thickness = 4 st.LineJoinMode = Enum.LineJoinMode.Round st.Parent = lbl
    local sc = Instance.new("UIScale") sc.Name = "Pop" sc.Parent = lbl
    bb.Parent = host
    lbl.Text = "3" lbl.TextColor3 = Color3.fromRGB(255, 52, 52) bb:SetAttribute("Left", 3)
    local ok = host:FindFirstChild("SOPFuseCountdown") == bb and bb.AlwaysOnTop and lbl.Text == "3" and bb:GetAttribute("Left") == 3
    host:Destroy()
    return ok and not bb:IsDescendantOf(game)
  end)
  out.v201billboard = okB and res or ("ERR " .. tostring(res))
  local okP, info = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(7743999789) end)
  out.v201beep = okP and (tostring(info.AssetTypeId) .. " " .. tostring(info.Name)) or ("ERR " .. tostring(info))
end

-- v202: Kangaroo/Tank kit avatar polish: new meshes/textures + matte SurfaceAppearance + RenderFidelity Precise
do
  local KR = SS:FindFirstChild("KitRigs")
  local expect = {Kangaroo={["Head"]={"92641075267132","88218493692793"},["Torso"]={"72165425182952","101048914930351"},["Joey"]={"109682079670070","121558523625536"},["Left Arm"]={"113946246476859","128312107140824"},["Right Arm"]={"91697903888721","112921486665598"},["Left Leg"]={"87174332351977","124437100578208"},["Right Leg"]={"131372372749169","88700424035357"}},Tank={["Head"]={"70582121973318","102087536816683"},["Torso"]={"92245174067486","116885372833615"},["Left Arm"]={"114460106729554","106683681918123"},["Right Arm"]={"95189025423857","111757629392819"},["Left Leg"]={"112151886951701","91245573965645"},["Right Leg"]={"75104398587032","72011260786444"}}}
  local res = {}
  local okAll = true
  for rigName, parts in expect do
    local rig = KR and KR:FindFirstChild(rigName)
    for pname, e in parts do
      local p = rig and rig:FindFirstChild("Skin_" .. pname)
      local r = {}
      if not p then r.missing = true okAll = false else
        r.mesh = p.MeshId == "rbxassetid://" .. e[1]
        r.tex = p.TextureID == "rbxassetid://" .. e[2]
        local sa = p:FindFirstChildOfClass("SurfaceAppearance")
        r.sa = sa ~= nil
        r.fid = p.RenderFidelity == Enum.RenderFidelity.Precise
        r.mat = p.Material == Enum.Material.Plastic
        local w = p:FindFirstChildOfClass("WeldConstraint")
        r.weld = w ~= nil and w.Part0 == p and w.Part1 == rig:FindFirstChild(pname == "Joey" and "Skin_Torso" or pname)
        for k, v in r do if v ~= true then okAll = false end end
      end
      res[rigName .. "." .. pname] = r
    end
  end
  out.v202parts = okAll
  if not okAll then out.v202detail = res end
  -- clone each rig, move it, and check every skin follows its R6 part (weld offsets intact)
  local okC, cres = pcall(function()
    local s = {}
    for _, rigName in {"Kangaroo", "Tank"} do
      local c = KR[rigName]:Clone()
      c.Parent = workspace
      c:PivotTo(CFrame.new(40, 760, 40) * CFrame.Angles(0, 1.1, 0))
      task.wait(0.2)
      local maxd = 0
      for _, pn in {"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"} do
        local d = (c["Skin_" .. pn].Position - c[pn].Position).Magnitude
        if d > maxd then maxd = d end
      end
      if c:FindFirstChild("Skin_Joey") then
        local d = (c.Skin_Joey.Position - c.Torso.Position).Magnitude
        if d > maxd then maxd = d end
        local rel = c.Skin_Torso.CFrame:ToObjectSpace(c.Skin_Joey.CFrame)
        s.joeyRelRotErr = math.floor((1 - rel.LookVector:Dot(Vector3.new(0,0,-1))) * 1000 + 0.5) / 1000
        s.joeyFrontOfTorso = c.Torso.CFrame:PointToObjectSpace(c.Skin_Joey.CFrame:PointToWorldSpace(Vector3.new(0.035, 0.286, 1.057))).Z < -0.5 -- joey mesh centroid (mesh-local, measured from the mesh asset) must sit on the Torso's front (-Z)
      end
      s[rigName] = math.floor(maxd * 1000 + 0.5) / 1000
      c:Destroy()
    end
    return s
  end)
  out.v202follow = okC and cres or ("ERR " .. tostring(cres))
end

-- NEWSOP v2: pillar art checks (visual-only layer, collision untouched)
do
  local okP, pres = pcall(function()
    local s = {}
    local art = workspace:FindFirstChild("PillarArt")
    s.artFolder = art ~= nil
    local n, sa, bad = 0, 0, 0
    if art then for _, d in art:GetDescendants() do if d:IsA("MeshPart") then n += 1
      if d:FindFirstChildOfClass("SurfaceAppearance") then sa += 1 end
      if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then bad += 1 end
    end end end
    s.artParts, s.artSA, s.artBad = n, sa, bad
    local hid, coll, pillars = 0, 0, 0
    local tops = {}
    for _, m in workspace.Arena:GetChildren() do
      if m:IsA("Model") and (m.Name:match("^Outer%d+$") or m.Name == "MiddlePillar") then
        pillars += 1
        for _, d in m:GetDescendants() do if d:IsA("BasePart") and (d.Name == "capital_geom" or d.Name == "shaft_geom" or d.Name == "abacus_geom" or d.Name == "PlatformCover") then
          if d.Transparency == 1 then hid += 1 end
          if d.CanCollide then coll += 1 end
        end end
        local cf, size = m:GetBoundingBox()
        tops[m.Name] = math.floor((cf.Position.Y + size.Y / 2) * 100 + 0.5) / 100 .. "/" .. math.floor(size.X * 100 + 0.5) / 100
      end
    end
    s.pillars, s.oldHidden, s.oldCollide = pillars, hid, coll
    s.top_Outer1 = tops.Outer1; s.top_Outer5 = tops.Outer5; s.top_Middle = tops.MiddlePillar
    -- a ray straight down onto Outer1 still lands on the (invisible) collision top, not on the art
    local o1 = workspace.Arena.Outer1
    local cf = o1:GetBoundingBox()
    local hit = workspace:Raycast(Vector3.new(cf.Position.X, 300, cf.Position.Z), Vector3.new(0, -400, 0))
    s.rayHit = hit and (hit.Instance.Name .. " y=" .. math.floor(hit.Position.Y * 100 + 0.5) / 100) or "none"
    return s
  end)
  out.newsopPillars = okP and pres or ("ERR " .. tostring(pres))
end

do
  local okW, wres = pcall(function()
    local T = workspace.Terrain; local L = game:GetService("Lighting")
    local s = {}
    s.water = string.format("%d,%d,%d t%.2f r%.2f w%.2f", T.WaterColor.R*255+0.5, T.WaterColor.G*255+0.5, T.WaterColor.B*255+0.5, T.WaterTransparency, T.WaterReflectance, T.WaterWaveSize)
    s.light = string.format("b%.2f haze%.2f sat%.2f", L.Brightness, L.Atmosphere.Haze, L.MainColor.Saturation)
    local n, ok = 0, 0
    for _, m in workspace.PillarArt:GetChildren() do local f = m:FindFirstChild("Foam") if f then n += 1 local d = f:FindFirstChild("FoamRing") if d and d:IsA("Decal") and string.find(d.Texture, "77383191380333") then ok += 1 end end end
    s.foam = n .. "/" .. ok
    s.presets = game:GetService("ServerStorage"):FindFirstChild("NEWSOP_LightingPresets") ~= nil
    return s
  end)
  out.newsopWater = okW and wres or ("ERR " .. tostring(wres))
end

do
  local okI, ires = pcall(function()
    local s = {}
    for n, k in {Sword="Sword", TNT="TNT", Shield="Shield", ["Energy Drink"]="EnergyDrink", ["Frying Pan"]="FryingPan", ["Rocket Launcher"]="RocketLauncher", ["Baseball Bat"]="BaseballBat", Boomerang="Boomerang", ["Cream Pie"]="Pie", ["Bear Trap"]="BearTrap"} do
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.3)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      local vis = 0
      for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
      s[n] = string.format("art %s weld %s err %.3f visible %d tex %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art and art.TextureID ~= ""))
      t:Destroy()
    end
    return s
  end)
  out.newsopItems = okI and ires or ("ERR " .. tostring(ires))
end

do
  local okC, cres = pcall(function()
    local src = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source
    local n = 0
    for _, t in game:GetService("ServerStorage").Items:GetChildren() do if t:GetAttribute("SOPIcon") then n += 1 end end
    return { iconSrc = string.find(src, 'tool:GetAttribute("SOPIcon")', 1, true) ~= nil, gradient = string.find(src, "lit-from-above slot", 1, true) ~= nil, toolsWithIcon = n }
  end)
  out.newsopIcons = okC and cres or ("ERR " .. tostring(cres))
end

do
  local okF, fres = pcall(function()
    local ff = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("FoamFollow")
    local ih = game:GetService("ServerScriptService").ItemHandler.Source
    local bases = 0
    for _, m in workspace.PillarArt:GetChildren() do if m:FindFirstChild("PBase") and string.find(tostring(m.PBase.TextureID), "rbxassetid") then bases += 1 end end
    return { foamFollow = ff ~= nil and ff:IsA("LocalScript"), tntMargin = string.find(ih, "UDim2.fromScale(0.78, 0.78)", 1, true) ~= nil, bases = bases }
  end)
  out.newsopV7 = okF and fres or ("ERR " .. tostring(fres))
end

do
  local okR, rres = pcall(function()
    local SSv = game:GetService("ServerStorage")
    local pool, cat, ret = 0, 0, 0
    for _, t in SSv.Items:GetChildren() do if t:IsA("Tool") then pool += 1 if t:GetAttribute("SOPCat") then cat += 1 end end end
    local rf = SSv:FindFirstChild("NEWSOP_RetiredItems")
    if rf then for _, t in rf:GetChildren() do if t:IsA("Tool") then ret += 1 end end end
    local src = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source
    -- the round's own pool (RoundSystem reads ServerStorage.Items at load): a give from a fresh copy of the pool never returns a retired item
    local bad = 0
    local names = {} for _, t in SSv.Items:GetChildren() do names[t.Name] = true end
    if rf then for _, t in rf:GetChildren() do if names[t.Name] then bad += 1 end end end
    return { pool = pool, withCat = cat, retired = ret, retiredInPool = bad, inkSlots = string.find(src, "local CAT_COL", 1, true) ~= nil }
  end)
  out.newsopV8 = okR and rres or ("ERR " .. tostring(rres))
end

do
  local okG, gres = pcall(function()
    local SOP = game:GetService("StarterGui").SOPClientScripts
    local ru = SOP.RoundUILocalScript.Source
    local ic = game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source
    return { floatingOff = SOP.FloatingText.Disabled == true, noFight = string.find(ru, 'FIGHT! ⚔️"', 1, true) == nil,
      noWaterPopup = string.find(ru, 'WATER IS RISING! 🌊", Color3', 1, true) == nil, noItemToast = string.find(ru, 'addKillFeedToast("🎁 "', 1, true) == nil,
      hintInk = string.find(ic, "hintInk.Transparency = 0", 1, true) ~= nil }
  end)
  out.newsopV9 = okG and gres or ("ERR " .. tostring(gres))
end

do
  local okI2, ires2 = pcall(function()
    local s = {}
    for n, k in {["Golden Apple"]="GoldenApple", ["Banana Peel"]="BananaPeel", Snowball="Snowball", ["Knockback Stick"]="KnockbackStick", ["Teleport Pearl"]="TeleportPearl", ["Boxing Glove"]="BoxingGlove", Slingshot="Slingshot", Feather="Feather"} do
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(80, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.3)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      s[n] = string.format("art %s weld %s err %.3f icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, tostring(t:GetAttribute("SOPIcon") ~= nil))
      t:Destroy()
    end
    return s
  end)
  out.newsopV10 = okI2 and ires2 or ("ERR " .. tostring(ires2))
end

do
  local okL, lres = pcall(function()
    local art = workspace:FindFirstChild("LobbyArt")
    local n = art and #art:GetChildren() or 0
    local hidden = 0
    for _, lb in workspace.LeaderboardHub:GetChildren() do for _, p in lb:GetChildren() do if p:IsA("BasePart") and p.Name == "Shaft" and p.Transparency == 1 then hidden += 1 end end end
    local rich = 0
    for _, t in game:GetService("ServerStorage").Items:GetChildren() do for _, d in t:GetChildren() do if d:IsA("MeshPart") and d.Name:match("_Art$") then rich += 1 end end end
    return { lobbyArt = n, shaftsHidden = hidden, artItems = rich }
  end)
  out.newsopV11 = okL and lres or ("ERR " .. tostring(lres))
end

do
  local okV, vres = pcall(function()
    local RS = game:GetService("ReplicatedStorage")
    local sp = game:GetService("StarterPlayer")
    return { drift = string.find(RS.SopUI.FX.Source, "function FX:drift", 1, true) ~= nil and string.find(RS.SopUI.Source, "fx:drift(driftLayer", 1, true) ~= nil,
      niGap = string.find(sp.StarterCharacterScripts.BackpackUI.Source, "local NI_GAP = 14", 1, true) ~= nil,
      feedSteps = string.find(sp.StarterPlayerScripts.RoundPopupSkin.Source, "feed.Visible = not modal.Visible", 1, true) ~= nil,
      shopFXuntouched = string.find(game:GetService("StarterGui").ShopGui.ShopFX.Source, "drift", 1, true) == nil }
  end)
  out.newsopV12 = okV and vres or ("ERR " .. tostring(vres))
end

do
  local okV, vres = pcall(function()
    local bp = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source
    local pc = game:GetService("StarterGui"):FindFirstChild("PlayerCard")
    local pcs = pc and pc:FindFirstChildWhichIsA("LocalScript")
    return { niLook = string.find(bp, 'Name = "SecChip"', 1, true) ~= nil and string.find(bp, "local NI_W, NI_H = 190, 40", 1, true) ~= nil,
      playerCardOff = pc ~= nil and pc.Enabled == false and pcs ~= nil and pcs.Disabled == true }
  end)
  out.newsopV13 = okV and vres or ("ERR " .. tostring(vres))
end

do
  local okI3, ires3 = pcall(function()
    local s = {}
    for n, k in {Trident="Trident", Anchor="Anchor", Hammer="Hammer", Magnet="Magnet", Dynamite="Dynamite", Pickaxe="Pickaxe", ["Rubber Duck"]="RubberDuck"} do
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(80, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.3)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      s[n] = string.format("art %s weld %s err %.3f icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, tostring(t:GetAttribute("SOPIcon") ~= nil))
      t:Destroy()
    end
    return s
  end)
  out.newsopV14 = okI3 and ires3 or ("ERR " .. tostring(ires3))
end

do
  local okI4, ires4 = pcall(function()
    local s = {}
    for n, k in {Shovel="Shovel", ["Throwing Axe"]="ThrowingAxe", Shuriken="Shuriken", ["Beach Ball"]="BeachBall", Watermelon="Watermelon", ["Water Balloon"]="WaterBalloon"} do
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(80, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.3)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      s[n] = string.format("art %s weld %s err %.3f icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, tostring(t:GetAttribute("SOPIcon") ~= nil))
      t:Destroy()
    end
    return s
  end)
  out.newsopV15 = okI4 and ires4 or ("ERR " .. tostring(ires4))
end
out.pickupSea = string.find(game:GetService("StarterGui").SOPClientScripts.ItemPickupEffects.Source, "seaRipple(char.HumanoidRootPart.Position)", 1, true) ~= nil

do
  local okP, pres = pcall(function()
    local items = game:GetService("ServerStorage").Items
    local c = items.Coconut
    local shown = 0 for _, d in c:GetDescendants() do if d:IsA("BasePart") and d.Name:match("^Coconut_") and d.Transparency == 0 then shown += 1 end end
    local rich = 0
    for _, k in {"Trident","Anchor","Hammer","Magnet","Dynamite","Pickaxe"} do local a = items[k]:FindFirstChild(k .. "_Art") if a and a:FindFirstChildOfClass("SurfaceAppearance") and a:FindFirstChildOfClass("SurfaceAppearance").ColorMapContent == a.TextureContent then rich += 1 end end
    return { coconutArt = c:FindFirstChild("Coconut_Art") ~= nil, coconutOldShown = shown, coconutIcon = c:GetAttribute("SOPIcon"), texOK = rich }
  end)
  out.newsopV16 = okP and pres or ("ERR " .. tostring(pres))
end

out.newsopV17 = (function()
  local s = game:GetService("StarterPlayer").StarterPlayerScripts.RoundPopupSkin.Source
  return { winnerShopTitle = string.find(s, "SopTitleIcon", 1, true) ~= nil, drift = string.find(s, "SopDriftClip", 1, true) ~= nil }
end)()


out.newsopV18 = (function()
  local s = game:GetService("StarterGui").RollUI.RollView.Source
  return { dayBg = string.find(s, "127634131042915", 1, true) ~= nil, drift = string.find(s, "CloverDrift", 1, true) ~= nil, disabled = game:GetService("StarterGui").RollUI.RollView.Disabled }
end)()


out.newsopV19 = (function()
  local c = game:GetService("StarterGui").SOPClientScripts
  return { splash = string.find(c.WaterSplashEffect.Source, "NEWSOP v19", 1, true) ~= nil, under = string.find(c.UnderwaterEffect.Source, "NEWSOP v19", 1, true) ~= nil, bubbles = string.find(c.UnderwaterBubbles.Source, "NEWSOP v19", 1, true) ~= nil }
end)()


out.newsopV20 = (function()
  local ss = game:GetService("ServerStorage")
  local inPool = 0
  for _, n in {"Candle","Salt Shaker","Harmonica","Snorkel","Microphone","Popsicle","Flute"} do if ss.Items:FindFirstChild(n) then inPool += 1 end end
  return { pool = #ss.Items:GetChildren(), retired = #ss.NEWSOP_RetiredItems:GetChildren(), wave2InPool = inPool }
end)()


out.newsopV21 = (function()
  local s = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI.Source
  return { tooltipWhite = string.find(s, "NEWSOP v21 (Tab): the shop's white card", 1, true) ~= nil }
end)()


out.newsopV22 = (function()
  local s = game:GetService("ServerScriptService").BotAI.Source
  local _, n = string.gsub(s, "NEWSOP v22", "")
  local ok, BA = pcall(function() return require(game:GetService("ServerScriptService").BotAI) end)
  return { lateBind = n, requires = ok, items = ok and (function() local c = 0 for _ in BA.ITEMS do c += 1 end return c end)() or tostring(BA) }
end)()

out.newsopV23 = (function()
  local s = {}
  for n, k in {Bow="Bow", Spear="Spear", ["Ice Wand"]="IceWand", ["Fishing Rod"]="FishingRod", ["Lightning Staff"]="LightningStaff", ["Smoke Bomb"]="SmokeBomb"} do
    local ok, r = pcall(function()
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.2)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      local vis = 0
      for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
      local res = string.format("art %s weld %s err %.3f visible %d tex %s icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art and art.TextureID ~= ""), tostring(t:GetAttribute("SOPIcon")))
      t:Destroy()
      return res
    end)
    s[n] = ok and r or ("ERR " .. tostring(r))
  end
  return s
end)()

out.newsopV24 = (function()
  local s = {}
  for n, k in {["Wind Fan"]="WindFan", ["Gravity Bomb"]="GravityBomb", Swapper="Swapper"} do
    local ok, r = pcall(function()
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.2)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      local vis = 0
      for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
      local res = string.format("art %s weld %s err %.3f visible %d tex %s icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art and art.TextureID ~= ""), tostring(t:GetAttribute("SOPIcon")))
      t:Destroy()
      return res
    end)
    s[n] = ok and r or ("ERR " .. tostring(r))
  end
  return s
end)()


out.newsopV25 = (function()
  local s = {}
  for n, k in {["Freeze Ray"]="FreezeRay", ["Golf Club"]="GolfClub", Umbrella="Umbrella"} do
    local ok, r = pcall(function()
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.2)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      local vis = 0
      for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
      local res = string.format("art %s weld %s err %.3f visible %d tex %s icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art and art.TextureID ~= ""), tostring(t:GetAttribute("SOPIcon")))
      t:Destroy()
      return res
    end)
    s[n] = ok and r or ("ERR " .. tostring(r))
  end
  return s
end)()


out.newsopV26 = (function()
  local s = {}
  for n, k in {["Glue Bomb"]="GlueBomb", ["Chili Pepper"]="ChiliPepper"} do
    local ok, r = pcall(function()
      local t = game:GetService("ServerStorage").Items[n]:Clone()
      local art = t:FindFirstChild(k .. "_Art")
      local w = art and art:FindFirstChild("ArtWeld")
      t.Parent = workspace
      t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
      task.wait(0.2)
      local rel = t.Handle.CFrame:ToObjectSpace(art.CFrame)
      local err = (rel.Position - w.C0.Position).Magnitude
      local vis = 0
      for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
      local res = string.format("art %s weld %s err %.3f visible %d tex %s icon %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art and art.TextureID ~= ""), tostring(t:GetAttribute("SOPIcon")))
      t:Destroy()
      return res
    end)
    s[n] = ok and r or ("ERR " .. tostring(r))
  end
  return s
end)()



out.newsopV27 = (function()
  local s = {}
  local A = game:GetService("ReplicatedStorage").ItemSystem.Assets
  local ok_, bad_ = 0, {}
  for _, n in {"ThrowingAxe","Shuriken","Trident","Boomerang","Pie","WaterBalloon","Snowball","BeachBall","Watermelon","SmokeBomb","GravityBomb","GlueBomb"} do
    local m = A:FindFirstChild(n)
    local art = m and m:FindFirstChild("SOPArt")
    local vis = 0
    if m then for _, d in m:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end end
    if art and vis == 1 and art.TextureID ~= "" and m.PrimaryPart then ok_ += 1 else table.insert(bad_, n) end
  end
  s.ok = ok_; s.bad = table.concat(bad_, ",")
  return s
end)()

out.newsopV28 = (function()
  local s = {}
  local A = game:GetService("ReplicatedStorage").ItemSystem.Assets
  local r = A:FindFirstChild("RocketProjectile"); local ra = r and r:FindFirstChild("SOPArt")
  local rv = 0; if r then for _, d in r:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then rv += 1 end end end
  s.rocket = string.format("art %s vis %d tex %s pp %s", tostring(ra ~= nil), rv, tostring(ra and ra.TextureID ~= ""), tostring(r and r.PrimaryPart and r.PrimaryPart.Name))
  local p = A:FindFirstChild("TeleportPearl"); local pa = p and p:FindFirstChild("SOPArt")
  local pv = 0; if p then for _, d in p:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then pv += 1 end end end
  s.pearlTpl = string.format("art %s vis %d (art+swirl=2) mesh %s", tostring(pa ~= nil), pv, tostring(pa and pa.MeshId))
  local ok, res = pcall(function()
    local t = game:GetService("ServerStorage").Items["Teleport Pearl"]:Clone()
    local art = t:FindFirstChild("TeleportPearl_Art"); local w = art and art:FindFirstChild("ArtWeld")
    t.Parent = workspace
    t.Handle.CFrame = CFrame.new(60, 700, 60) * CFrame.Angles(0.4, 1.2, 0.3)
    task.wait(0.2)
    local err = (t.Handle.CFrame:ToObjectSpace(art.CFrame).Position - w.C0.Position).Magnitude
    local vis = 0; for _, d in t:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then vis += 1 end end
    local o = string.format("art %s weld %s err %.3f visible %d mesh %s old %s", tostring(art ~= nil), tostring(w and w.Part0 == t.Handle), err, vis, tostring(art.MeshId), tostring(t:FindFirstChild("TeleportPearl_ArtOld") and t.TeleportPearl_ArtOld.Transparency))
    t:Destroy(); return o
  end)
  s.pearlTool = ok and res or ("ERR " .. tostring(res))
  return s
end)()

return HttpService:JSONEncode(out)
