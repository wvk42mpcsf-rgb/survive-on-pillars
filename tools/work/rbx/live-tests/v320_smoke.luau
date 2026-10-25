-- v320 live smoke (v319 base): block v320 (SOPAfterFlood lobby-view placement). (was) v319 live smoke (v318 base): block v319 (DeviceLayout controller hints vs 7-slot hotbar). (was) v318 live smoke (v317 base): block v318 (SOPActionHUD 7-slot reserve). (was) v317 live smoke (v316 base): block v317 (cosmetic switches). (was) v316 live smoke (v315 base): block v316 (BackpackUI 7 hotbar slots). (was) v315 live smoke (v314 base): block v315 (SOPAfterFlood rainbow). (was) v314 live smoke (v313 base): block v314 (SOPSeaLife: gulls + leaping fish).
-- v313 live smoke (v312 base): block v313 (calmer water: WaterFX wave cap + 14 surges, WaterSurfaceFX, WaterRisingEffects edge glow, UnderwaterEffect, SOPAudio rumble).
-- v312 live smoke (v311 base): block v312 (BackpackUI picture-gated slots, KillCam banner).
-- v311 live smoke (v310 base): audit fixes block v311 (pillar ROUND STARTING box, SUDDEN DEATH sting in-round only, Seraph-only Flight, TextScaler prints gone, pickup burst WaitForChild, 20 scripts moved to SOPv311_Removed). Older blocks: v289 charHL false as before (CharacterHighlight was always disabled; now moved).
-- v308 live smoke (v307 base): real-app HUD follow-up block v308 (red x1, counts inside, icon silhouette, compact box, mesh stand-in, lobby HUD kept hidden on a kit swap).
-- v307 live smoke (v306 base): REAL-APP HUD FIX PASS block v307 (v306 block: usesSmallNoBox / iconUpperLeft / niCompact false by design now: v307 changed those exact values).
-- v306 live smoke (v305 base): BedWars hotbar (v306c): "x19" text in the slot corner, icon upper-left, ammo bar off (ItemsV2Client), compact NEXT ITEM above the hotbar.
-- v305 live smoke (v304 base): podium reskin to v304c with our 17 uploaded images (no blessing text), ROUND STARTING box hides at FIGHT!/3-2-1, SPECTATE beside the spectate panel while spectating (v303 block: podiumTop3 still true; v304 block unchanged).
-- v304 live smoke (v303 base): own pillar marker on the pillar TOP the moment you land (polls; delayed teleport / streaming) + rim, until GO+3 s; SUDDEN DEATH!/FIGHT!/3-2-1-GO popups only in-round (v303 block: markerOutlineOnly false by design, SHOW_FOR gone).
-- v303 live smoke (v302 base): own pillar marker (StarterPlayerScripts.OwnPillarMarker) + round-end podium (StarterPlayerScripts.RoundPodium), both new client-only LocalScripts.
-- v302 live smoke (v301 base): lobby strip / dead player water % on their own round-live flag (fall deaths), strip hidden while spectating, WATER IS RISING only in-round, HUD rolls box fresh label, Spectate name fallback.
-- v301 live smoke (v300 base): Blessings chips right-aligned out of the hidden-chat corner, SPECTATE bottom-centre, chat fit counts its tabs row, lobby strip above/beside SPECTATE, water % during the rise, WATER bar above the chat.
-- v300 live smoke (v299 base): spectate alive list + Persistent fighters/pillars, chat UI off under panels, chat fit, MatteSkins back, Tab Test gone, kill-feed merge, lobby strip. (v299 block: matteGone/matteKept are expected false/true by design now.)
-- v299 live smoke (v298 base): real-client bug fixes (spectate ReplicationFocus, chat off under panels + PC chat bottom-left, HUD rolls repaint, pill off in lobby, kill feed below player list, NEXT ITEM -0s, Kangaroo/Tank MatteSkin moved).
-- v296 live smoke (v295 base): KillCam YOU FELL shot for morph kits looks at the fall; SpectateController streams the arena + watched fighter on phones.
-- v295 live smoke (v294 base): loading screen redesign, starter pick phone polish, SOPPerfGuard deferred-signal fix + error-report fixes, bug lab (spectate touch, phone ability labels, water FX fighters only).
-- v294 live smoke (v293 base): first-join starter blessing pick (StarterPickServer/Core, StarterPickLayout Flash ON, StarterPickClient waits for SOPLoadingDone) + FirstItemTip moved to ServerStorage.SOPv294_Removed.
-- v293 live smoke (v292 base): new custom loading screen (ReplicatedFirst.SOPLoadingScreen, old V25 placeholder moved to ServerStorage.SOPv293_Removed).
-- v290 live smoke (v289 base): win/lose music (SoundSystem Victory track for the winner only, after the win sting; SOPAudio crowd staggered + quieter; SoundManager stopMusic guard).
-- v289 live smoke (v288 base): bug sweep (ItemFeel kick undo + max 6 blinks + one impact set per 0.06 s, SOPKitSoundFeel nudge undo, CharacterHighlight no held-tool Highlight).
-- v288 live smoke (v287 base): kit sounds for all 17 kits (SOPKitSoundDefs + SOPKitSoundFeel on the v287 SOP_SFX group) + SOPAudioExtras (toast tone, stone/wood footsteps) + victory music (SoundManager Victory track, SoundSystem hold).
-- v287 live smoke (v286 base): HIT FEEL on the 23 items (ItemSystem.ItemFeel) + whole-game sound (SOPAudio mix, SOPAudioDirector, SoundManager/RoundUI/RollView/LabFX/ItemClient hooks).
-- v286 live smoke (v285 base): ammo bar (SOPAmmoCore, ItemsV2Client/BackpackUI/SOPActionHUD) + melee rule (ItemDefs uses 0 for Wind Sword/Cyclone/Spring Glove, LabItemsServer bat+knife spend every swing, no-ammo badges).
-- v285 live smoke (v284 base): Hookshot rework (ItemSystem.HookshotFX, Assets.GrappleClaw rev3 claw, ProjectileFX/ItemClient hooks) + generic hit burst palette284.
-- v284 live smoke (v283 base): item FX match the rev3 look (RevampFX/LabFX/LabItemsR4Client/ProjectileFX/ItemClient, tool FX colours, thrown Black Hole Bomb rev3, arrow).
-- v283 live smoke (v282 base): bots + lab weapons (BotAI), thrown Frost Axe rev3 (LabAssets.FrostAxeThrown, LabItemsClient).
-- v281 live smoke (v280 base): items polish (Shield emblem, new Sword/Longbow, Phoenix v2, gun grips, placed glow).
-- v280 live smoke (v279 base): Nguyen's 3 approved fixes (DataManager rollLuck, Flight freeze, KitManager jump height).
-- v276 live smoke (v275 base): whole-game bug sweep batch 1 (DailyRewardManager, DailyView, BlessingsView, Flight, PotionsClient).
-- v270 live smoke (v269 base): water surface FX. Earlier: v269 live smoke (v268 base): bug sweep (SettingsController shadows/effects restore, ItemsV2Client respawn reset, CameraShake exact name).
-- v268 live smoke (v267 base): lane B full item revamp (all 14 items).
-- v267 live smoke (v266 base): lane B revamp batch 1 (Sword, Slam Hammer, Longbow, Fireball, Freeze Ray look: models, anims, RevampFX).
-- v266 live smoke (v265 base): Settings 4 tabs + 8 saved options + Button/Hotbar Size + Shift Lock Button.
-- v265 live smoke (v264 base): lane B lab items (6 weapons) + no NEW ITEM! timer flash.
-- v264 live smoke (v263 base): panel audit fixes (WinScreen XP chip + draw empty state, Settings/Daily/Blessings phone spacing).
-- v263 live smoke (v262 base): Roll screen respacing (SopUI ctx.fillHeight, one spacing table, phone header band).
-- v262 live smoke (v261 base): plain white roll box (SopUI pattern opt-in), Roll! hero centred, Buy = + on Rolls box.
-- v261 live smoke (v260 base): Roll screen back in the Shop box (white, 5 px ink, 29 corner, drop), re-laid, popup/result/banner white boxes.
-- v260 live smoke (v259 base): Roll machine panel see-through (no fill/pattern/border/drop).
-- v259 live smoke (v258 base): Roll screen has no backdrop (RollView STAGE_OFF, stage transparent).
-- v258 live smoke (v257 base): no sprint / shift lock in the lobby (SOPSprint AllowInLobby=false, SprintClient lobby guard + MouseLock off, HUD lobby shift-off).
-- v257 live smoke (v256 base): shift lock padlock image + before-camera + any touch, cluster gaps 26/20 incl ring/badge, quests hidden in-round.
-- v256 live smoke (v255 base): text only, Celestial luck-only sentence removed from Odds popup footer + ResultDesc.
-- v255 live smoke (v254 base): odds 60/24/12/3/0.9/0.1, no Epic pity, Legendary 100 / Mythic 250 exact tier, potions exact tier.
-- v254 live smoke (v253 base): item never steals the hand, card on hover/hold, mobile shift lock, control cluster arc.
-- v253 live smoke (v252 base): quests calm, jump-style action buttons, solid lobby tiles.
-- v252 live smoke (v251 base): UI sounds (PanelOpen/PanelClose, playUI, click dedup), UI Sounds setting (saved), HudFeel v252 reward pop.
-- v238 live smoke (v237 base): ItemsV2 14-item rebuild + MeterItem, Daily Rewards v2, RoundUI skips old item toast.
-- v237 live smoke (v236 base): GUI batch 2 (kill-feed slash, zzz/ghost glyphs, blessing icon, star removed, emotes Z/C/V/B, popup skin, spectate film strip, kill cam burst) + BP PremiumGamePassId 2036528368.
-- v236 live smoke (v235 base): reviewer fixes (bounty only from real players + 3-min pair rule, streak banners centred, knock XP cap, Seraph lobby toast, quiet survivor bounty reset).
-- v235 live smoke (v234 base): GUI batch 1 (PlayerCard trading card, RoundUI no emoji, QuickEmotes bubbles, Index card tag, BP view ASCII separators).
-- v234 live smoke (v233 base): knock streaks + bounty (SOPStreaks, StreakServer, StreakClient).
-- v233 live smoke (v232 base): Battle Pass Season 1 (lane C backend + new view + BPPreviewSetup), updated HUD/Sprint.
-- v232 live smoke (v231 base): Sprint + mobile Action HUD modules, ControlSystem/KitAbilityUI patched.
-- v231 live smoke (v230 base): smarter bots (BotAI v231 loads, new API, personalities).
-- v230 live smoke (v229 base): bug sweep (WeaponTrails id, PillarCrumbling restore, BackpackUI guard, Rainbow task.wait, backup Clouds off).
-- v229 live smoke (v228 base): kill credit = last hitter, no time limit (KnockTag, KillCam, KnockoffFX, kill feed).
-- v228 live smoke (v227 base): layered realistic splash (WaterFX v228 splash + KnockoffFX hook), new textures + heavy splash sound load.
-- v227 live smoke (built on the v224 smoke)
-- v224 live smoke (v223 base): shop owned state, like reward off, Free Rolls 2 steps, FirstItemTip, dead intermission id, SS junk.
-- v223 live smoke (v222 base): all generated scenery out of Workspace (SOPv222_Scenery -> ServerStorage.SOPv223_RemovedScenery).
-- v221 live smoke (v220 base): SOPv221_Scenery = 14 custom generated MeshParts (Persistent, non-collidable, outside the arena); v218+v214 scenery moved to ServerStorage.SOPv221_OldScenery.
-- v218 live smoke (v217 base): tone-down (Brightness 2, Exp -.2, Bloom .08/18/2.4, CC 0/.15/.3), water 10,126,150 R.4, SOPv221_Scenery ring (Persistent, non-collidable, outside the arena).
-- v217 live smoke (v216 base): BedWars look: no Atmosphere/DOF, ShadowMap shadows on (softness .2), Brightness 2.6, Exp 0, CC .02/.1/.3 white, Bloom .15/18/2.2, SunRays .03/.25, Sky unchanged (72835926026092).
-- v213 live smoke (v212 base): scene look pass: Sky SunnyTropicalIsles (72835926026092 faces), Atmosphere .22/.2/.6/.2, Clouds .45/.3, SunRays .08, 23 non-collidable distant scenery parts; originals in SOPv213_Original.
-- v212 live smoke (v211 base): glare pass: exposure -.25, bloom .3/24/1.8, CC 0/.16/.32, atmosphere .22/.1, water R .65; pillars v210; rise code untouched.
-- v211 live smoke (v210 base): water only: 14,140,170 T.27 R.85 wave .4/12, underwater v211 colours; pillars/lighting v210; rise code untouched.
-- v210 live smoke (v209 base): Shop-GUI vibe: water 28,190,215, CC/Bloom/Atmosphere/ambient retune, 48 pillar parts recoloured (originals in SOPv210_Original); rise code untouched.
-- v209 live smoke (v208 base): bright Caribbean water 12,166,190 + Atmosphere Decay/Haze tweak, underwater v209 colours; WaterFX v208 unchanged; rise code untouched.
-- v208 live smoke (v207 base): realistic water (terrain deep teal, WaterFX v208 whitewater/white spray, underwater v208 colours; rise code untouched).
-- v207 live smoke (v206 base): + water port (terrain look, WaterFX client script, splash stub, v19 colours; rise code untouched).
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
local okB, eB = pcall(function() -- v238 smoke: block guarded (old-item checks die with ItemsV2)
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
end) if not okB then out.blockErr = (out.blockErr or "") .. string.sub(tostring(eB), 1, 140) .. " | " end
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
    local srcT=items:FindFirstChild(pair[1]); if not srcT then res[pair[1]]="absent (ItemsV2)" continue end
    local tool=srcT:Clone()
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
local okB, eB = pcall(function() -- v238 smoke: block guarded (old-item checks die with ItemsV2)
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
end) if not okB then out.blockErr = (out.blockErr or "") .. string.sub(tostring(eB), 1, 140) .. " | " end

-- v200: SELF-AFFECT (items catch their owner: placed traps after 1 s grace + step-out-once, chasers' boom, blasts away from you)
local okB, eB = pcall(function() -- v238 smoke: block guarded (old-item checks die with ItemsV2)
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
end) if not okB then out.blockErr = (out.blockErr or "") .. string.sub(tostring(eB), 1, 140) .. " | " end

-- v201: TNT fuse 5 s + server-made 5-4-3-2-1 billboard (white, red on 3-2-1), client pop + the game's Beep
local okB, eB = pcall(function() -- v238 smoke: block guarded (old-item checks die with ItemsV2)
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
end) if not okB then out.blockErr = (out.blockErr or "") .. string.sub(tostring(eB), 1, 140) .. " | " end

-- v202: Kangaroo/Tank kit avatar polish: new meshes/textures + matte SurfaceAppearance + RenderFidelity Precise
local okB, eB = pcall(function() -- v238 smoke: block guarded (old-item checks die with ItemsV2)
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
end) if not okB then out.blockErr = (out.blockErr or "") .. string.sub(tostring(eB), 1, 140) .. " | " end
-- v207 water port: water look + client WaterFX present; rising-water code, kill plane, drown check unchanged
pcall(function()
  local T = workspace.Terrain
  local w = {}
  w.color = tostring(T.WaterColor); w.tr = T.WaterTransparency; w.refl = T.WaterReflectance; w.wave = T.WaterWaveSize; w.speed = T.WaterWaveSpeed
  w.lookOK = T.WaterColor == Color3.fromRGB(14,140,170) and math.abs(T.WaterTransparency-0.27)<1e-3 and math.abs(T.WaterReflectance-0.55)<1e-3 and math.abs(T.WaterWaveSize-0.4)<1e-3 and T.WaterWaveSpeed == 12
  local bx211 = game:GetService("StarterGui").SOPClientScripts; w.v211cols = string.find(bx211.UnderwaterEffect.Source, "80, 182, 208", 1, true) ~= nil and string.find(bx211.UnderwaterBubbles.Source, "215, 240, 248", 1, true) ~= nil; w.v211record = game:GetService("ServerStorage"):FindFirstChild("SOPv211_WaterV210") ~= nil
  local r = Region3.new(Vector3.new(192, -160, -8), Vector3.new(208, 260, 8)):ExpandToGrid(4)
  local mat = T:ReadVoxels(r, 4)
  local sz = mat.Size; local cx = math.floor(sz.X/2)+1; local cz = math.floor(sz.Z/2)+1; local top = -160
  for y = 1, sz.Y do if mat[cx][y][cz] == Enum.Material.Water then top = -160 + y*4 end end
  w.seaTop = top
  local kp = workspace.Arena.WaterController.KillPlane
  w.killPlane = tostring(kp.Position) .. " " .. tostring(kp.Size) .. " cc=" .. tostring(kp.CanCollide)
  local rs = SSS.RoundSystem.Source
  w.riseCode = string.find(rs, "local riseDuration = 120", 1, true) ~= nil and string.find(rs, "local maxWaterY = 195", 1, true) ~= nil and string.find(rs, "local progress = rawProgress * rawProgress * (3 - 2 * rawProgress)", 1, true) ~= nil and string.find(rs, 'roundEvent:FireAllClients("WaterRising", "WATER IS RISING!")', 1, true) ~= nil
  w.rsLen = #rs; w.wdLen = #SSS.WaterDeath.Source
  local fx = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("WaterFX")
  w.waterFX = fx ~= nil and fx:IsA("LocalScript") and not fx.Disabled and string.find(fx.Source, "87004824439030", 1, true) ~= nil and string.find(fx.Source, "SOP Test v208", 1, true) ~= nil and string.find(fx.Source, "77383191380333", 1, true) == nil
  local box = game:GetService("StarterGui").SOPClientScripts
  w.splashStub = string.find(box.WaterSplashEffect.Source, "SOP Test v207", 1, true) ~= nil
  w.v208cols = string.find(box.UnderwaterEffect.Source, "105, 200, 205", 1, true) ~= nil and string.find(box.UnderwaterEffect.Source, "tint.TintColor = Color3.fromRGB(110, 165, 180)", 1, true) == nil and string.find(box.UnderwaterBubbles.Source, "220, 245, 245", 1, true) ~= nil
  local nsh = 0 for _, m in workspace.Arena:GetChildren() do if m:IsA("Model") and m:FindFirstChild("shaft_geom", true) then nsh += 1 end end
  w.pillars = nsh
  w.v207record = game:GetService("ServerStorage"):FindFirstChild("SOPv208_WaterV207") ~= nil
  w.v208record = game:GetService("ServerStorage"):FindFirstChild("SOPv209_WaterV208") ~= nil
  local At = game:GetService("Lighting"):FindFirstChild("Atmosphere"); w.atmos = At ~= nil and At.Decay == Color3.fromRGB(100,165,222) and At.Color == Color3.fromRGB(165,208,245) and math.abs(At.Haze-0.3)<1e-3 and math.abs(At.Density-0.18)<1e-3 and math.abs(At.Offset-0.3)<1e-3 and math.abs(At.Glare-0.3)<1e-3; local Lz=game:GetService("Lighting"); local skz=Lz:FindFirstChildOfClass("Sky"); w.sky213 = skz~=nil and skz.Name=="SOPv213_SunnyTropicalIsles" and skz.SkyboxFt=="rbxassetid://18351376800" and #Lz:GetChildren()>0; local clz=workspace.Terrain:FindFirstChildOfClass("Clouds"); w.clouds213 = clz~=nil and math.abs(clz.Cover-0.45)<1e-3 and math.abs(clz.Density-0.3)<1e-3; local scz=workspace:FindFirstChild("SOPv214_Scenery"); local okz=scz~=nil and #scz:GetChildren()==65 and workspace:FindFirstChild("SOPv213_Scenery")==nil; local up=0; if scz then for _,p in scz:GetChildren() do if p.CanCollide or p.CanTouch or p.CanQuery or not p.Anchored then okz=false end; if p:IsA("Part") and p.Shape==Enum.PartType.Cylinder and math.abs(p.CFrame.RightVector.Y)>0.99 then up+=1 end; local d=Vector3.new(p.Position.X-200,0,p.Position.Z).Magnitude; if d<850 then okz=false end end end; w.scenery214=okz; w.uprightCyl=up; local o214=game:GetService("ServerStorage"):FindFirstChild("SOPv214_Original"); w.v214record = o214~=nil and o214:FindFirstChild("Atmosphere")~=nil and o214:FindFirstChild("Props")~=nil and o214:FindFirstChild("SOPv213_Scenery")~=nil and #o214.SOPv213_Scenery:GetChildren()==23; local Lq=game:GetService("Lighting"); local dof=Lq:FindFirstChild("SOPv214_DistanceDOF"); w.dof214 = dof~=nil and dof:IsA("DepthOfFieldEffect") and math.abs(dof.FarIntensity-0.05)<1e-3 and dof.NearIntensity==0 and Lq.ColorShift_Top==Color3.fromRGB(255,234,204) and Lq.OutdoorAmbient==Color3.fromRGB(166,178,196); w.polishOff = game:GetService("ServerScriptService").VisualPolish.Enabled==false and workspace:FindFirstChild("PolishClouds")==nil; local o213=game:GetService("ServerStorage"):FindFirstChild("SOPv213_Original"); w.v213record = o213~=nil and o213:FindFirstChild("SunlessBlueSky")~=nil and o213:FindFirstChild("Atmosphere")~=nil and o213:FindFirstChild("Clouds")~=nil and game:GetService("ServerStorage"):FindFirstChild("SOPv213_Looks")~=nil and #game:GetService("ServerStorage").SOPv213_Looks:GetChildren()==3; local CCx=game:GetService("Lighting"):FindFirstChild("MainColor"); w.cc212 = CCx~=nil and math.abs(CCx.Saturation-0.32)<1e-3 and math.abs(CCx.Contrast-0.16)<1e-3 and math.abs(CCx.Brightness)<1e-3; local Lx=game:GetService("Lighting"); local Bx=Lx:FindFirstChild("Bloom"); w.light212 = math.abs(Lx.ExposureCompensation+0.25)<1e-3 and Bx~=nil and math.abs(Bx.Intensity-0.3)<1e-3 and math.abs(Bx.Threshold-1.8)<1e-3 and Bx.Size==24; w.v212record = game:GetService("ServerStorage"):FindFirstChild("SOPv212_LightingV211") ~= nil; local o210=game:GetService("ServerStorage"):FindFirstChild("SOPv210_Original"); w.v210record = o210~=nil and #o210.PillarColors:GetChildren()==48; local p1=workspace.Arena.Outer1.shaft.shaft_geom; w.pillar210 = p1.Color==Color3.fromRGB(242,66,60)
  out.v208water = w
end)
local EXP={["MiddlePillar.PlatformCover"]={"SmoothPlastic","FFFFFF",0.10000000149011612},
["MiddlePillar.abacus.abacus_geom"]={"SmoothPlastic","FFFFFF",0.10000000149011612},
["MiddlePillar.capital.capital_geom"]={"SmoothPlastic","FFFFFF",0.10000000149011612},
["MiddlePillar.shaft.shaft_geom"]={"SmoothPlastic","FFFFFF",0.10000000149011612},
["Outer1.PlatformCover"]={"SmoothPlastic","F2423C",0},
["Outer1.abacus.abacus_geom"]={"SmoothPlastic","F2423C",0},
["Outer1.capital.capital_geom"]={"SmoothPlastic","F2423C",0},
["Outer1.shaft.shaft_geom"]={"SmoothPlastic","F2423C",0},
["Outer10.PlatformCover"]={"SmoothPlastic","2196F3",0},
["Outer10.abacus.abacus_geom"]={"SmoothPlastic","2196F3",0},
["Outer10.capital.capital_geom"]={"SmoothPlastic","2196F3",0},
["Outer10.shaft.shaft_geom"]={"SmoothPlastic","2196F3",0},
["Outer11.PlatformCover"]={"SmoothPlastic","AC54F0",0},
["Outer11.abacus.abacus_geom"]={"SmoothPlastic","AC54F0",0},
["Outer11.capital.capital_geom"]={"SmoothPlastic","AC54F0",0},
["Outer11.shaft.shaft_geom"]={"SmoothPlastic","AC54F0",0},
["Outer12.PlatformCover"]={"SmoothPlastic","FF48B2",0},
["Outer12.abacus.abacus_geom"]={"SmoothPlastic","FF48B2",0},
["Outer12.capital.capital_geom"]={"SmoothPlastic","FF48B2",0},
["Outer12.shaft.shaft_geom"]={"SmoothPlastic","FF48B2",0},
["Outer2.PlatformCover"]={"SmoothPlastic","FFBE1E",0},
["Outer2.abacus.abacus_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer2.capital.capital_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer2.shaft.shaft_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer3.PlatformCover"]={"SmoothPlastic","16D48A",0},
["Outer3.abacus.abacus_geom"]={"SmoothPlastic","16D48A",0},
["Outer3.capital.capital_geom"]={"SmoothPlastic","16D48A",0},
["Outer3.shaft.shaft_geom"]={"SmoothPlastic","16D48A",0},
["Outer4.PlatformCover"]={"SmoothPlastic","2196F3",0},
["Outer4.abacus.abacus_geom"]={"SmoothPlastic","2196F3",0},
["Outer4.capital.capital_geom"]={"SmoothPlastic","2196F3",0},
["Outer4.shaft.shaft_geom"]={"SmoothPlastic","2196F3",0},
["Outer5.PlatformCover"]={"SmoothPlastic","AC54F0",0},
["Outer5.abacus.abacus_geom"]={"SmoothPlastic","AC54F0",0},
["Outer5.capital.capital_geom"]={"SmoothPlastic","AC54F0",0},
["Outer5.shaft.shaft_geom"]={"SmoothPlastic","AC54F0",0},
["Outer6.PlatformCover"]={"SmoothPlastic","FF48B2",0},
["Outer6.abacus.abacus_geom"]={"SmoothPlastic","FF48B2",0},
["Outer6.capital.capital_geom"]={"SmoothPlastic","FF48B2",0},
["Outer6.shaft.shaft_geom"]={"SmoothPlastic","FF48B2",0},
["Outer7.PlatformCover"]={"SmoothPlastic","F2423C",0},
["Outer7.abacus.abacus_geom"]={"SmoothPlastic","F2423C",0},
["Outer7.capital.capital_geom"]={"SmoothPlastic","F2423C",0},
["Outer7.shaft.shaft_geom"]={"SmoothPlastic","F2423C",0},
["Outer8.PlatformCover"]={"SmoothPlastic","FFBE1E",0},
["Outer8.abacus.abacus_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer8.capital.capital_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer8.shaft.shaft_geom"]={"SmoothPlastic","FFBE1E",0},
["Outer9.PlatformCover"]={"SmoothPlastic","16D48A",0},
["Outer9.abacus.abacus_geom"]={"SmoothPlastic","16D48A",0},
["Outer9.capital.capital_geom"]={"SmoothPlastic","16D48A",0},
["Outer9.shaft.shaft_geom"]={"SmoothPlastic","16D48A",0},}
pcall(function()
  local v={}
  local MS=game:GetService("MaterialService")
  v.variantGone = MS:FindFirstChild("SOPv215_PolishedStone")==nil and #MS:GetChildren()==0
  v.recordGone = game:GetService("ServerStorage"):FindFirstChild("SOPv215_Original")==nil
  local n,bad,badList=0,0,{}
  for _,pil in workspace.Arena:GetChildren() do
    if string.match(pil.Name,"^Outer%d+$") or pil.Name=="MiddlePillar" then
      for _,d in pil:GetDescendants() do
        if (d:IsA("MeshPart") and string.match(d.Name,"_geom$")) or (d:IsA("Part") and d.Name=="PlatformCover") then
          n+=1
          local rel=string.gsub(d:GetFullName(),"^Workspace%.Arena%.","")
          local e=EXP[rel]
          if e==nil or d.MaterialVariant~="" or d.Material.Name~=e[1] or string.upper(d.Color:ToHex())~=e[2] or math.abs(d.Reflectance-e[3])>1e-6 then bad+=1; table.insert(badList,rel) end
        end
      end
    end
  end
  v.pillarParts=n; v.pillarBad=bad; v.badList=badList
  local pp=workspace.Arena.Outer1.PlatformCover.CurrentPhysicalProperties; v.phys={pp.Density,pp.Friction,pp.Elasticity}
  local ls=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SOPv215_AmbientAudio"); v.audioScript = ls~=nil and ls:IsA("LocalScript") and ls.Enabled
  out.v216=v
end)
pcall(function()
  local v={}; local L=game:GetService("Lighting"); local SS=game:GetService("ServerStorage")
  v.noAtmos = L:FindFirstChildOfClass("Atmosphere")==nil
  v.noDOF = L:FindFirstChildOfClass("DepthOfFieldEffect")==nil
  v.shadows=L.GlobalShadows; v.soft=L.ShadowSoftness; v.bright=L.Brightness; v.exp=L.ExposureCompensation
  v.oa = L.OutdoorAmbient:ToHex(); v.cst = L.ColorShift_Top:ToHex()
  local cc=L:FindFirstChild("MainColor"); v.cc = cc and {cc.Brightness,cc.Contrast,cc.Saturation,cc.TintColor:ToHex()}
  local b=L:FindFirstChild("Bloom"); v.bloom = b and {b.Intensity,b.Size,b.Threshold}
  local r=L:FindFirstChild("SunRays"); v.rays = r and {r.Intensity,r.Spread}
  local sky=L:FindFirstChildOfClass("Sky"); v.sky = sky and sky.Name.." "..sky.SkyboxFt
  local o=SS:FindFirstChild("SOPv217_LightingOriginal"); v.record = o~=nil and o:FindFirstChildOfClass("Atmosphere")~=nil and o:FindFirstChildOfClass("DepthOfFieldEffect")~=nil and o:FindFirstChild("Props")~=nil
  local CP=game:GetService("ContentProvider"); local st={}; local insts={}
  for _,k in {"Bk","Dn","Ft","Lf","Rt","Up"} do local d=Instance.new("Decal"); d.Texture=sky["Skybox"..k]; table.insert(insts,d) end
  CP:PreloadAsync(insts,function(c,s) if s~=Enum.AssetFetchStatus.Success then table.insert(st,c..":"..tostring(s)) end end)
  v.skyFail = #st; v.skyFailList=st
  local ls=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SOPv215_AmbientAudio"); v.audioScript = ls~=nil and ls.Enabled
  v.scenery = workspace:FindFirstChild("SOPv214_Scenery") and #workspace.SOPv214_Scenery:GetChildren()
  out.v217=v
end)
pcall(function()
  local v={}; local L=game:GetService("Lighting"); local SS=game:GetService("ServerStorage"); local T=workspace.Terrain
  v.bright=L.Brightness; v.exp=L.ExposureCompensation; v.shadows=L.GlobalShadows; v.oa=L.OutdoorAmbient:ToHex()
  local cc=L:FindFirstChild("MainColor"); v.cc = cc and {cc.Brightness,cc.Contrast,cc.Saturation,cc.TintColor:ToHex()}
  local b=L:FindFirstChild("Bloom"); v.bloom = b and {b.Intensity,b.Size,b.Threshold}
  v.noAtmos = L:FindFirstChildOfClass("Atmosphere")==nil; v.noDOF = L:FindFirstChildOfClass("DepthOfFieldEffect")==nil
  v.water = {T.WaterColor:ToHex(), T.WaterReflectance, T.WaterTransparency, T.WaterWaveSize, T.WaterWaveSpeed}
  local o=SS:FindFirstChild("SOPv218_LightingV217"); v.record = o~=nil and o:FindFirstChild("Props")~=nil and o.Props:GetAttribute("Brightness")
  local M=workspace:FindFirstChild("SOPv222_Scenery")
  v.scenery = M~=nil; v.persistent = M and tostring(M.ModelStreamingMode)
  local n,bad,minSep,maxTop=0,0,1e9,-1e9
  local barrier=workspace.Arena.ArenaBarrier
  if M then for _,d in M:GetDescendants() do if d:IsA("BasePart") then n+=1
    if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then bad+=1 end
    local p=d.Position; local r=d.Size.Magnitude/2
    minSep=math.min(minSep, math.max(math.abs(p.X-200),math.abs(p.Z-0))-r); maxTop=math.max(maxTop,p.Y+r)
  end end end
  v.parts=n; v.collidableOrQueryable=bad; v.minClearanceFromCentre=minSep; v.maxTop=maxTop
  -- a downward ray onto every pillar top and the arena centre must not hit scenery (CanQuery false) and the barrier box stays clear
  local rp=RaycastParams.new(); local hits=0
  for x=-200,600,50 do for z=-400,400,50 do local r=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-500,0),rp); if r and M and r.Instance:IsDescendantOf(M) then hits+=1 end end end
  v.rayHitsScenery=hits
  local bmin,bmax
  for _,w in barrier:GetDescendants() do if w:IsA("BasePart") then local p,h=w.Position,w.Size/2
    bmin = bmin and Vector3.new(math.min(bmin.X,p.X-h.X),0,math.min(bmin.Z,p.Z-h.Z)) or Vector3.new(p.X-h.X,0,p.Z-h.Z)
    bmax = bmax and Vector3.new(math.max(bmax.X,p.X+h.X),0,math.max(bmax.Z,p.Z+h.Z)) or Vector3.new(p.X+h.X,0,p.Z+h.Z) end end
  local inside=0
  if M and bmin then for _,d in M:GetDescendants() do if d:IsA("BasePart") then local p=d.Position; local r=d.Size.Magnitude/2
    if p.X+r>bmin.X and p.X-r<bmax.X and p.Z+r>bmin.Z and p.Z-r<bmax.Z then inside+=1 end end end end
  v.barrierBox = bmin and {bmin.X,bmin.Z,bmax.X,bmax.Z}; v.partsOverlappingBarrierBox=inside
  v.v214Scenery = workspace:FindFirstChild("SOPv214_Scenery") and #workspace.SOPv214_Scenery:GetChildren()
  out.v218=v
end)


pcall(function()
  local v={}; local SS=game:GetService("ServerStorage")
  local left={}
  for _,c in workspace:GetChildren() do if string.find(c.Name,"Scenery") then table.insert(left,c.Name) end end
  v.sceneryInWorkspace=left
  local mp=0; for _,d in workspace:GetDescendants() do if d:IsA("MeshPart") and d:GetAttribute("SOP222_tris") then mp+=1 end end
  v.generatedMeshPartsInWorkspace=mp
  local r=SS:FindFirstChild("SOPv223_RemovedScenery"); v.stored = r and r:FindFirstChild("SOPv222_Scenery") and #r.SOPv222_Scenery:GetChildren()
  local r2=SS:FindFirstChild("SOPv222_Removed"); v.v221Stored = r2 and r2:FindFirstChild("SOPv221_Scenery") and #r2.SOPv221_Scenery:GetChildren()
  local sig={}; local nb=0
  for _,w in workspace.Arena.ArenaBarrier:GetDescendants() do nb+=1
    if w:IsA("BasePart") then table.insert(sig, string.format("%s|%s|%s|%.3f|%s|%s|%s|%s", w:GetFullName(), tostring(w.Position), tostring(w.Size), w.Transparency, tostring(w.CanCollide), tostring(w.CanTouch), tostring(w.CanQuery), w.Color:ToHex()))
    else table.insert(sig, w:GetFullName().."|"..w.ClassName) end end
  table.sort(sig); v.barrierDesc=nb
  local h=0; local s=table.concat(sig,"\n"); for k=1,#s do h=(h*31+string.byte(s,k))%2147483647 end; v.barrierHash=h
  v.lobbyKids = workspace:FindFirstChild("LobbyHub") and #workspace.LobbyHub:GetDescendants()
  v.arenaKids = #workspace.Arena:GetDescendants()
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v223=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local okc,cfg=pcall(function() return require(RS.ShopConfig) end); v.previewIgnoreOwnership = okc and cfg.PreviewIgnoreOwnership
  local ls=SSS:FindFirstChild("LikeForRewardServer"); local lc=SPS:FindFirstChild("LikeForRewardClient")
  v.likeServerEnabled = ls and ls.Enabled; v.likeClientEnabled = lc and lc.Enabled; v.likeRemotes = RS:FindFirstChild("LikeRewardRemotes")~=nil
  local ir=SSS:FindFirstChild("InviteRewards"); v.inviteNoLike = ir and ir.Enabled and not string.find(ir.Source,'like = "InviteStep_Like"',1,true)
  local rv=game:GetService("StarterGui").BrainrotUI:FindFirstChild("RewardsView"); v.rewardsNoLike = rv and not string.find(rv.Source,"steps.like",1,true) and string.find(rv.Source,"(FULLW - GAP) / 2",1,true)~=nil
  v.inviteRemote = RS:FindFirstChild("InviteRewards")~=nil
  local tip=SPS:FindFirstChild("FirstItemTip"); v.tip = tip~=nil and tip.Enabled and #tip.Source
  local okm,SM=pcall(function() return require(RS.SoundManager) end)
  v.tracks = okm and SM.Tracks and {SM.Tracks.Lobby, SM.Tracks.Battle, SM.Tracks.Victory, tostring(SM.Tracks.Intermission)}
  -- does each audio the round actually plays load here? (music + the win sounds)
  local CP=game:GetService("ContentProvider"); local res={}
  local list={ {"Lobby",okm and SM.Tracks.Lobby}, {"Battle",okm and SM.Tracks.Battle}, {"VictoryTrack",okm and SM.Tracks.Victory}, {"VictorySFX",okm and SM.SFX.Victory},
    {"WinnerFanfare", SS:FindFirstChild("WinnerFanfare") and SS.WinnerFanfare.SoundId}, {"DeadIntermission","rbxassetid://132319769870114"} }
  for _,e in list do
    local snd=Instance.new("Sound"); snd.SoundId=e[2] or ""; snd.Parent=workspace
    local st="?"; pcall(function() CP:PreloadAsync({snd},function(_,s) st=tostring(s) end) end)
    local t0=os.clock(); while not snd.IsLoaded and os.clock()-t0<4 do task.wait(0.1) end
    res[e[1]]={e[2], st, snd.IsLoaded, math.floor(snd.TimeLength*10)/10}
    snd:Destroy()
  end
  v.audio=res
  local junk={}; for _,n in {"RollUI_Builder_Backup_Manual_20260801_171619","RollButton_Backup","SuperSword","KangarooV6","KangarooR6v5","KangarooNew","TankV1"} do if SS:FindFirstChild(n) then table.insert(junk,n) end end
  v.junkLeft=junk; v.ssKids=#SS:GetChildren(); v.keptRollbacks = SS:FindFirstChild("SOPv221_OldScenery")~=nil and SS:FindFirstChild("SOPv222_Removed")~=nil and SS:FindFirstChild("SOPv223_RemovedScenery")~=nil
  v.kitRigs = SS:FindFirstChild("KitRigs") and #SS.KitRigs:GetChildren()
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  local likeReady=false; for _,m in LS:GetLogHistory() do if string.find(m.message,"[LikeReward] Server ready",1,true) then likeReady=true end end; v.likeServerRan=likeReady
  out.v224=v
end)


pcall(function()
  local v={}; local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local k=SPS:FindFirstChild("KnockoffFX"); v.knockFX = k~=nil and k:IsA("LocalScript") and k.Enabled and #k.Source
  v.killCam = SPS:FindFirstChild("KillCam")~=nil and SPS.KillCam.Enabled
  v.waterFX = SPS:FindFirstChild("WaterFX")~=nil and string.find(SPS.WaterFX.Source,"_G.SOPWaterSplash = splash",1,true)~=nil
  local wc=workspace:FindFirstChild("Arena") and workspace.Arena:FindFirstChild("WaterController"); v.killPlanePath = wc~=nil and wc:FindFirstChild("KillPlane")~=nil
  local ctl=game:GetService("StarterGui").SOPClientScripts:FindFirstChild("ControlSystem")
  v.helpGone = ctl~=nil and ctl.Enabled and string.find(ctl.Source,"HelpButton",1,true)==nil and string.find(ctl.Source,"KeyCode.F1",1,true)==nil
  v.itemButtonKept = ctl~=nil and string.find(ctl.Source,"TouchItemButton",1,true)~=nil
  local rm=game:GetService("ServerStorage"):FindFirstChild("SOPv227_Removed"); v.helpKept = rm~=nil and rm:FindFirstChild("ControlSystem_v226")~=nil and rm.ControlSystem_v226.Disabled
  local CP=game:GetService("ContentProvider"); local res={}
  for _,e in {{"Splash","rbxassetid://126105529228330"},{"Whoosh","rbxassetid://9126229255"},{"KO","rbxassetid://79476956608476"}} do
    local snd=Instance.new("Sound"); snd.SoundId=e[2]; snd.Parent=workspace
    pcall(function() CP:PreloadAsync({snd}) end)
    local t0=os.clock(); while not snd.IsLoaded and os.clock()-t0<4 do task.wait(0.1) end
    res[e[1]]={snd.IsLoaded, math.floor(snd.TimeLength*10)/10}; snd:Destroy()
  end
  v.sfx=res
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v227=v
end)

pcall(function()
  local v={}; local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local w=SPS:FindFirstChild("WaterFX"); local k=SPS:FindFirstChild("KnockoffFX")
  v.waterFX228 = w~=nil and w.Enabled and string.find(w.Source,"SOP Test v228",1,true)~=nil and string.find(w.Source,"_G.SOPWaterSplash = splash",1,true)~=nil and string.find(w.Source,"rbxassetid://242203531",1,true)==nil
  v.knock228 = k~=nil and k.Enabled and string.find(k.Source,"_G.SOPSplashScale",1,true)~=nil and string.find(k.Source,"KnockRing",1,true)==nil
  v.killCam = SPS:FindFirstChild("KillCam")~=nil and SPS.KillCam.Enabled
  local CP=game:GetService("ContentProvider"); local tex={}
  for _,e in {{"crown_fb","rbxassetid://95077985098678"},{"spray_fb","rbxassetid://74946196921889"},{"droplet","rbxassetid://102205518711597"},{"foamring","rbxassetid://99331804061302"},{"ripple","rbxassetid://108341852418180"},{"mist","rbxassetid://258128463"},{"whitewater","rbxassetid://87004824439030"}} do
    local d=Instance.new("Decal"); d.Texture=e[2]
    local st="?"; pcall(function() CP:PreloadAsync({d},function(_,s) st=tostring(s) end) end)
    tex[e[1]]=st; d:Destroy()
  end
  v.tex=tex
  local res={}
  for _,e in {{"Heavy","rbxassetid://9120585252"},{"Light","rbxassetid://126105529228330"}} do
    local snd=Instance.new("Sound"); snd.SoundId=e[2]; snd.Parent=workspace
    pcall(function() CP:PreloadAsync({snd}) end)
    local t0=os.clock(); while not snd.IsLoaded and os.clock()-t0<5 do task.wait(0.1) end
    res[e[1]]={snd.IsLoaded, math.floor(snd.TimeLength*10)/10}; snd:Destroy()
  end
  v.sfx=res
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v228=v
end)


pcall(function()
  local v={}; local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local kc=SPS:FindFirstChild("KillCam"); local kf=SPS:FindFirstChild("KnockoffFX")
  local ru=game:GetService("StarterGui").SOPClientScripts:FindFirstChild("RoundUILocalScript")
  v.killCam229 = kc~=nil and kc.Enabled and string.find(kc.Source,"v229",1,true)~=nil and string.find(kc.Source,"HIT_WINDOW = math.huge",1,true)~=nil
  v.knock229 = kf~=nil and kf.Enabled and string.find(kf.Source,"groundBelow",1,true)~=nil
  v.feed229 = ru~=nil and string.find(ru.Source,"v229Feed.rewrite",1,true)~=nil
  local okK, KT = pcall(function() return require(SSS.KnockTag) end)
  v.ktLoads = okK
  if okK then
    v.window = tostring(KT.WINDOW); v.legacy = KT.LEGACY_WINDOW
    local m=Instance.new("Model"); m.Name="SmokeVictim"
    m:SetAttribute("LastKnocker", 999999999); m:SetAttribute("LastKnockTime", os.clock()-600)
    local okG,g=pcall(function() return KT:getLast(m) end); v.goneHitterSafe = okG and g==nil
    local bot=Instance.new("Model"); bot.Name="SmokeBot"
    KT:tag(m, bot); v.botTag = m:GetAttribute("LastHitBy")=="SmokeBot" and KT:getLast(m)==nil
    KT:tag(m, m); v.selfIgnored = m:GetAttribute("LastHitBy")=="SmokeBot"
    KT:clear(m); v.cleared = m:GetAttribute("LastHitBy")==nil and m:GetAttribute("LastKnocker")==nil
    m:Destroy(); bot:Destroy()
  end
  local ih=SSS:FindFirstChild("ItemHandler"); v.karma6 = ih~=nil and string.find(ih.Source,"KnockTag:getLast(char, KnockTag.LEGACY_WINDOW or 6)",1,true)~=nil
  v.trampTag = ih~=nil and string.find(ih.Source,"bounced by an enemy's trampoline",1,true)~=nil
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v229=v
end)


pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local wt=SG.SOPClientScripts:FindFirstChild("WeaponTrails")
  v.trail230 = wt~=nil and string.find(wt.Source,"v230",1,true)~=nil and string.find(wt.Source,"10636239103\"",1,true)==nil
  local pc=SG.SOPClientScripts:FindFirstChild("PillarCrumbling"); v.pillar230 = pc~=nil and string.find(pc.Source,"v230",1,true)~=nil
  local bp=game:GetService("StarterPlayer").StarterCharacterScripts:FindFirstChild("BackpackUI"); v.bp230 = bp~=nil and string.find(bp.Source,"v230: an old copy",1,true)~=nil
  local okR,rh=pcall(function() return SG.HUD.DailyRewards.Day7.Info.RainbowAnimated.Handler end); v.rainbow230 = okR and string.find(rh.Source,"task.wait()",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv213_Original"); local c=bk and bk:FindFirstChild("Clouds")
  v.backupCloudsOff = c~=nil and ((c:IsA("Clouds") and c.Enabled==false) or (c:IsA("Configuration") and c:GetAttribute("Enabled")==false)) -- v297: the backup is a value record now
  v.liveClouds = workspace.Terrain:FindFirstChildOfClass("Clouds")~=nil and workspace.Terrain:FindFirstChildOfClass("Clouds").Enabled
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v230=v
end)


pcall(function()
  local v={}; local ba=SSS:FindFirstChild("BotAI")
  v.src231 = ba~=nil and string.find(ba.Source,"v231",1,true)~=nil
  local ok,B=pcall(function() return require(ba) end); v.loads=ok
  if ok then
    v.api = type(B.pickTarget)=="function" and type(B.approachPoint)=="function" and B._targetOf~=nil
    local p=B.makePersonality(Random.new(5)); v.pers = p.reactMin~=nil and p.reactMax>p.reactMin and p.zoneOut~=nil and p.hopChance~=nil
    v.empty = B.pickTarget(Instance.new("Model"), Vector3.zero, {}, nil, nil)==nil
  else v.err=tostring(B) end
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v231=v
end)

pcall(function()
  local v={}; local RS=game:GetService("ReplicatedStorage"); local SP=game:GetService("StarterPlayer"); local SG=game:GetService("StarterGui")
  local sps=SP:FindFirstChild("StarterPlayerScripts")
  v.inst = RS:FindFirstChild("SOPIcons")~=nil and RS:FindFirstChild("SOPSprint")~=nil and RS:FindFirstChild("SOPActionHUDCore")~=nil
    and SSS:FindFirstChild("SprintServer")~=nil and sps:FindFirstChild("SprintClient")~=nil and sps:FindFirstChild("SOPActionHUD")~=nil
  local ok1,I=pcall(require,RS.SOPIcons); v.icons = ok1 and I.id("act_sword")==108889973791888 and I.get("act_sprint_on")~="" ; if not ok1 then v.e1=tostring(I) end
  local nIds=0; if ok1 then for _ in pairs(I.IDS) do nIds+=1 end end; v.nIds=nIds
  local ok2,Sp=pcall(require,RS.SOPSprint); v.sprint = ok2 and type(Sp)=="table" and Sp.Config~=nil; if not ok2 then v.e2=tostring(Sp) end
  local ok3,C=pcall(require,RS.SOPActionHUDCore); v.core = ok3 and type(C.actionFor)=="function"; if not ok3 then v.e3=tostring(C) end
  if ok3 then local t=Instance.new("Tool"); t.Name="Wooden Sword"; local okA,a=pcall(C.actionFor,t,nil); v.swordIcon=okA and a or tostring(a) end
  local cs=SG.SOPClientScripts:FindFirstChild("ControlSystem"); v.csPatched = cs~=nil and string.find(cs.Source,"[lane C] SOPActionHUD",1,true)~=nil
  local ka=sps:FindFirstChild("KitAbilityUI"); v.kaPatched = ka~=nil and string.find(ka.Source,"_G.SOPKitAbility",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv232_Removed"); v.backup = bk~=nil and #bk:GetChildren()==2
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v232=v
end)

pcall(function()
  local v={}; local RS=game:GetService("ReplicatedStorage"); local SG=game:GetService("StarterGui")
  local ok,BP=pcall(require,RS.BattlePassData); v.data=ok
  if ok then
    v.tiers=BP.TIERS; v.reach25=BP:xpToReach(25); v.lvl=BP:levelFromXP(1100); v.gp=BP.PremiumGamePassId
    local nf=0; for t=1,25 do if BP.Free[t] then nf+=1 end end; v.nFree=nf; v.prem25=BP.Premium[25] and BP.Premium[25].kit; v.free25=BP.Free[25] and BP.Free[25].id
  else v.e=tostring(BP) end
  v.xpScript = SSS:FindFirstChild("BattlePassXP")~=nil and SSS:FindFirstChild("BPPreviewSetup")~=nil
  local cs=SSS:FindFirstChild("BattlePassClaimServer"); v.claimAll = cs~=nil and string.find(cs.Source,"BattlePassClaimAll",1,true)~=nil
  local bv=SG.BattlePassUI:FindFirstChild("BattlePassView"); v.view = bv~=nil and string.find(bv.Source,"BattlePassView v233",1,true)~=nil and not bv.Disabled
  local lg=SG.BattlePassUI:FindFirstChild("BuilderV5Legacy"); v.legacyOff = lg==nil or lg.Disabled
  local iv=SG.IndexGUI:FindFirstChild("IndexView"); v.indexPatched = iv~=nil and string.find(iv.Source,"levelFromXP",1,true)~=nil
  v.rig = game:GetService("ServerStorage"):FindFirstChild("KitRigs")~=nil and game:GetService("ServerStorage").KitRigs:FindFirstChild("Seraph")~=nil
  local hud=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SOPActionHUD"); v.hudMeter = hud~=nil and string.find(hud.Source,"meter items",1,true)~=nil
  local ss=SSS:FindFirstChild("SprintServer"); v.sprintBlocked = ss~=nil and string.find(ss.Source,"SprintBlocked",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv233_Removed"); v.backup = bk~=nil and #bk:GetChildren()==6
  -- run the preview setup logic directly (place Scripts don't run on this server)
  local okP,eP=pcall(function()
    local src=game:GetService("ServerStorage").KitRigs.Seraph:Clone()
    local n=0 for _,d in src:GetDescendants() do if d:IsA("BasePart") then n+=1 end end
    local cf,sz=src:GetBoundingBox(); v.seraphParts=n; v.seraphSize=string.format("%.1f,%.1f,%.1f",sz.X,sz.Y,sz.Z)
    src:Destroy()
  end); if not okP then v.ePrev=tostring(eP) end
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v233=v
end)

pcall(function()
  local v={}; local RS=game:GetService("ReplicatedStorage")
  v.inst = RS:FindFirstChild("SOPStreaks")~=nil and SSS:FindFirstChild("StreakServer")~=nil and game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("StreakClient")~=nil
  local ok,S=pcall(require,RS.SOPStreaks); v.loads=ok; if not ok then v.e=tostring(S) else
    v.cfg = type(S)=="table" and S.Config~=nil
    local okB,b=pcall(S.banner,3); v.banner3 = okB and (type(b)=="table" and tostring(b.text or b[1]) or tostring(b)) or ("err "..tostring(b)); local okP,p=pcall(S.bounty,3); v.bounty3=okP and p or tostring(p)
  end
  local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v234=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local function src(o) return o and o.Source or "" end
  local pcg=SG:FindFirstChild("PlayerCard"); local pcs=nil; if pcg then for _,d in pcg:GetDescendants() do if d:IsA("LocalScript") then pcs=d end end end
  v.card = string.find(src(pcs),"PlayerCard v235",1,true)~=nil
  local sc=SG:FindFirstChild("SOPClientScripts")
  v.round = sc~=nil and string.find(src(sc:FindFirstChild("RoundUILocalScript")),"v235 (Tab, lane A)",1,true)~=nil
  v.emotes = sc~=nil and string.find(src(sc:FindFirstChild("QuickEmotes")),"QuickEmotes v235",1,true)~=nil
  v.index = string.find(src(SG.IndexGUI:FindFirstChild("IndexView")),"holo trading card",1,true)~=nil
  local bv=SG.BattlePassUI:FindFirstChild("BattlePassView"); v.bpAscii = bv~=nil and string.find(bv.Source,"\\u{B7}",1,true)~=nil
  local bad=0
  for _,o in {pcs, sc and sc:FindFirstChild("RoundUILocalScript"), sc and sc:FindFirstChild("QuickEmotes"), SG.IndexGUI:FindFirstChild("IndexView"), bv} do
    local s=src(o); for i=1,#s do if string.byte(s,i)>127 then bad+=1 break end end
  end
  v.nonAsciiSources=bad
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv235_Removed"); v.backup = bk~=nil and #bk:GetChildren()==7
  local okI,I=pcall(require,game:GetService("ReplicatedStorage").SOPIcons); v.icons = okI and I.get("emo_wave")~="" and I.get("hud_crown")~=""
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v235=v
end)

pcall(function()
  local v={}; local SSS2=game:GetService("ServerScriptService"); local SG=game:GetService("StarterGui")
  local ss=SSS2:FindFirstChild("StreakServer"); v.streak = ss~=nil and string.find(ss.Source,"BountyKnocks",1,true)~=nil and string.find(ss.Source,"PAIR_COOLDOWN",1,true)~=nil
  local sc=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("StreakClient"); v.centre = sc~=nil and string.find(sc.Source,"root.AnchorPoint = Vector2.new(0.5, 0.5)",1,true)~=nil
  local bx=SSS2:FindFirstChild("BattlePassXP"); v.xpcap = bx~=nil and string.find(bx.Source,"roundKnocks",1,true)~=nil
  local bv=SG.BattlePassUI:FindFirstChild("BattlePassView"); v.toast = bv~=nil and select(2,string.gsub(bv.Source,"in the lobby!",""))==2
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv236_Removed"); v.backup = bk~=nil and #bk:GetChildren()==4
  local ok,S=pcall(require,game:GetService("ReplicatedStorage").SOPStreaks); v.rules = ok and S.bounty(3)==50
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v236=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local hs=SG.HUD:FindFirstChild("HudSkin"); local s=hs and hs.Source or ""
  v.hud = string.find(s,"SkinRollCue",1,true)~=nil and string.find(s,"SkinRollNudge",1,true)==nil and string.find(s,"SkinFaceColor",1,true)~=nil and string.find(s,"PipCore",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv248_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v248=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local hs=SG.HUD:FindFirstChild("HudSkin"); local s=hs and hs.Source or ""
  v.hud = string.find(s,"PipBang",1,true)~=nil and string.find(s,"PipNum",1,true)==nil and string.find(s,"SkinAlertCue",1,true)~=nil and string.find(s,"SkinFaceColor",1,true)~=nil and string.find(s,"SkinRollNudge",1,true)==nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv249_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v249=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui"); local SSS=game:GetService("ServerScriptService"); local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local function src(p) local o=p return o and o.Source or "" end
  v.loot = string.find(src(SSS:FindFirstChild("CenterLootSpawner")),"FindFirstChildOfClass(\"Backpack\")",1,true)~=nil
  v.sprint = string.find(src(SSS:FindFirstChild("SprintServer")),"guarded like the Heartbeat path",1,true)~=nil
  v.popup = string.find(src(SPS:FindFirstChild("CenterPopupV2")),'["FINAL 2!"]',1,true)~=nil
  v.round = string.find(src(SG.SOPClientScripts:FindFirstChild("RoundUILocalScript")),"v251Final",1,true)~=nil
  v.bless = SG.BlessingsGUI.ResetOnSpawn==false
  v.hudSeenServer = SSS:FindFirstChild("HudSeenServer")~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv251_Removed"); v.backup = bk~=nil and #bk:GetChildren()==5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v251=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui"); local SSS=game:GetService("ServerScriptService"); local SPS=game:GetService("StarterPlayer").StarterPlayerScripts; local RS=game:GetService("ReplicatedStorage")
  local function src(p) local o=p return o and o.Source or "" end
  v.sm = string.find(src(RS:FindFirstChild("SoundManager")),"PanelClose = \"rbxassetid://15675081158\"",1,true)~=nil
  local okSM,SM=pcall(require,RS:FindFirstChild("SoundManager")); v.smReq = okSM and SM.SFX.PanelOpen=="rbxassetid://15675012262" and type(SM.playUI)=="function"
  v.panelhud = string.find(src(RS:FindFirstChild("PanelHud")),"panelSfx(owner, \"PanelOpen\")",1,true)~=nil
  v.sopui = string.find(src(RS:FindFirstChild("SopUI")),"SoundManager:playUI(n, v)",1,true)~=nil
  v.dm = string.find(src(SSS:FindFirstChild("DataManager")),"UISounds = { \"boolean\" }",1,true)~=nil
  v.settings = string.find(src(SG.SettingsGUI:FindFirstChild("SettingsView")),"\"UI Sounds\", \"UISounds\"",1,true)~=nil
  v.ctrl = string.find(src(SG.SettingsGUI:FindFirstChild("SettingsController")),"\"TradeRequest\", \"UISounds\" }",1,true)~=nil
  v.feel = string.find(src(SPS:FindFirstChild("HudFeel")),"HudFeel v252",1,true)~=nil
  v.soundsys = string.find(src(SG.SOPClientScripts:FindFirstChild("SoundSystem")),"SOPUISounds",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv252_Removed"); v.backup = bk~=nil and #bk:GetChildren()==8
  -- the two new sound ids load on the live server
  local CP=game:GetService("ContentProvider"); local s1=Instance.new("Sound"); s1.SoundId="rbxassetid://15675012262"; s1.Parent=workspace; local s2=Instance.new("Sound"); s2.SoundId="rbxassetid://15675081158"; s2.Parent=workspace
  pcall(function() CP:PreloadAsync({s1,s2}) end); local t0=os.clock() while os.clock()-t0<6 and not (s1.IsLoaded and s2.IsLoaded) do task.wait(0.2) end
  v.sndOpen = s1.IsLoaded and s1.TimeLength>0.2 and s1.TimeLength<1; v.sndClose = s2.IsLoaded and s2.TimeLength>0.1 and s2.TimeLength<1; s1:Destroy() s2:Destroy()
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v252=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui"); local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local function src(p) return p and p.Source or "" end
  local qv = src(SG.QuestsGUI:FindFirstChild("QuestsView"))
  v.quests = string.find(qv,"QuestsOpen",1,true)~=nil and string.find(qv,"\"Tick\"",1,true)==nil and string.find(qv,"FFF8E7",1,true)~=nil
  v.action = string.find(src(SPS:FindFirstChild("SOPActionHUD")),"underQuests",1,true)~=nil
  v.tiles = string.find(src(SG.HUD:FindFirstChild("HudSkin")),"SkinFaceColor\", Rotation = 90, Color = seq3(cols), Enabled = false",1,true)~=nil
  v.meter = string.find(src(SPS:FindFirstChild("MeterItemClient")),"jump-button look",1,true)~=nil
  v.items = string.find(src(SPS:FindFirstChild("ItemsV2Client")),"jump-button look",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv253_Removed"); v.backup = bk~=nil and #bk:GetChildren()==5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v253=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui"); local SPS=game:GetService("StarterPlayer").StarterPlayerScripts
  local SCS=game:GetService("StarterPlayer").StarterCharacterScripts
  local function src(p) return p and p.Source or "" end
  v.hand = string.find(src(SSS:FindFirstChild("ItemsV2Server")),"A NEW ITEM NEVER STEALS YOUR HAND",1,true)~=nil and string.find(src(SSS:FindFirstChild("ItemsV2Server")),"ItemsV2.skipHand[clone] = true",1,true)~=nil -- (source check: this execution server does not run game scripts, DistributedGameTime stays 0)
  v.card = string.find(src(SPS:FindFirstChild("ItemsV2Client")),"_G.SOPItemCard = {",1,true)~=nil
  v.hold = string.find(src(SCS:FindFirstChild("BackpackUI")),"local HOLD_T = 0.35",1,true)~=nil
  v.lock = string.find(src(SPS:FindFirstChild("SOPActionHUD")),"ShiftLockButton",1,true)~=nil
  local okC, Core = pcall(function() return require(RS.SOPActionHUDCore) end)
  if okC then
    local L = Core.layout(Vector2.new(1024,768), {Left=0,Top=0,Right=0,Bottom=20}, Vector2.new(854,538), Vector2.new(120,120), nil)
    v.coreFits = L.fits and L.shiftlock~=nil and math.abs(L.gapPx-18)<0.01
  end
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv254_Removed"); v.backup = bk~=nil and #bk:GetChildren()==5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v254=v
end)


pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local function src(p) return p and p.Source or "" end
  local kh=src(SSS:FindFirstChild("KitHandler"))
  v.noEpicPity = string.find(kh,"EPIC_PITY_THRESHOLD",1,true)==nil and string.find(kh,'SetAttribute("EpicPityCounter"',1,true)==nil
  v.pityExact = string.find(kh,"local LEGENDARY_PITY_THRESHOLD = 100",1,true)~=nil and string.find(kh,"local MYTHIC_PITY_THRESHOLD = 250",1,true)~=nil and string.find(kh,"RARITY_RANK[k.rarity] == rank",1,true)~=nil
  v.odds = string.find(kh,'{name = "Seraph", rarity = "CELESTIAL", weight = 0.05}',1,true)~=nil and string.find(kh,'{name = "Kangaroo", rarity = "COMMON", weight = 20}',1,true)~=nil
  local ru=SG:FindFirstChild("RollUI"); local rv=src(ru and ru:FindFirstChild("RollView"))
  v.rollUI = string.find(rv,'attr = "EpicPityCounter"',1,true)==nil and string.find(rv,"Mythical at 250. Celestial: luck only.",1,true)~=nil
  v.potion = string.find(src(SSS:FindFirstChild("PotionManager")),"guaranteed MYTHICAL.",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv255_Removed"); v.backup = bk~=nil and #bk:GetChildren()==11
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v255=v
end)


pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local ru=SG:FindFirstChild("RollUI"); local rv=(ru and ru:FindFirstChild("RollView")) and ru.RollView.Source or ""
  v.footer = string.find(rv,'"Pity: Legendary at 100 rolls, Mythical at 250."',1,true)~=nil
  v.noLuckOnly = string.find(rv,"Celestial: luck only.",1,true)==nil and string.find(rv,"Celestial is pure luck.",1,true)==nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv256_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v256=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui"); local SP=game:GetService("StarterPlayer"); local RS=game:GetService("ReplicatedStorage")
  local hud=SP:FindFirstChild("StarterPlayerScripts") and SP.StarterPlayerScripts:FindFirstChild("SOPActionHUD"); local hs=hud and hud.Source or ""
  v.padlockImage = string.find(hs,"rbxassetid://79371348434073",1,true)~=nil and string.find(hs,"rbxassetid://92909842768347",1,true)~=nil
  v.beforeCamera = string.find(hs,"RenderPriority.Camera.Value - 1",1,true)~=nil
  v.anyTouch = string.find(hs,"UIS.KeyboardEnabled",1,true)==nil
  local core=RS:FindFirstChild("SOPActionHUDCore"); local cs=core and core.Source or ""
  v.gaps = string.find(cs,"GapTablet = 26, GapPhone = 20",1,true)~=nil
  local okC, C = pcall(require, core); v.coreLoads = okC and type(C)=="table" and type(C.layout)=="function"
  if v.coreLoads then
    local o=C.layout(Vector2.new(1080,810),{Left=0,Top=0,Right=0,Bottom=20},Vector2.new(910,580),Vector2.new(120,120),nil)
    v.ipadMinGap = math.floor((o.minGap or 0)*10)/10; v.ipadFits = o.fits
    local p=C.layout(Vector2.new(852,393),{Left=59,Top=0,Right=59,Bottom=21},Vector2.new(852-95-59,393-90-21),Vector2.new(70,70),nil)
    v.phoneMinGap = math.floor((p.minGap or 0)*10)/10; v.phoneFits = p.fits
  end
  local qg=SG:FindFirstChild("QuestsGUI"); local qv=qg and qg:FindFirstChild("QuestsView"); local qs=qv and qv.Source or ""
  v.questsRoundHide = string.find(qs,"RoundHidden",1,true)~=nil and string.find(qs,'GetAttributeChangedSignal("InRound")',1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv257_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v257=v
end)

pcall(function()
  local v={}; local SP=game:GetService("StarterPlayer"); local RS=game:GetService("ReplicatedStorage")
  local okS, S = pcall(require, RS:FindFirstChild("SOPSprint")); v.sprintLobbyOff = okS and S.Config.AllowInLobby == false
  local hud=SP.StarterPlayerScripts:FindFirstChild("SOPActionHUD"); local hs=hud and hud.Source or ""
  v.hudLobbyShiftOff = string.find(hs,"lobbyShiftOff",1,true)~=nil
  local sc=SP.StarterPlayerScripts:FindFirstChild("SprintClient"); local ss=sc and sc.Source or ""
  v.clientLobbyGuard = string.find(ss,"if on and inLobby() then return end",1,true)~=nil and string.find(ss,"DevEnableMouseLock",1,true)~=nil
  v.mouseLockOption = SP.EnableMouseLockOption
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv258_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v258=v
end)

pcall(function()
  local v={}; local rv=game:GetService("StarterGui"):FindFirstChild("RollUI") and game:GetService("StarterGui").RollUI:FindFirstChild("RollView"); local rs=rv and rv.Source or ""
  v.stageOff = string.find(rs,"local STAGE_OFF = true",1,true)~=nil and string.find(rs,"stage.BackgroundTransparency = 1",1,true)~=nil
  v.rollViewEnabled = rv~=nil and not rv.Disabled
  local Lg=game:GetService("Lighting"); local nb=0; for _,e in Lg:GetChildren() do if (e.ClassName=="BlurEffect" or e.ClassName=="DepthOfFieldEffect") and e.Enabled then nb+=1 end end; v.enabledBlur=nb
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv259_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v259=v
end)

pcall(function()
  local v={}; local rv=game:GetService("StarterGui"):FindFirstChild("RollUI") and game:GetService("StarterGui").RollUI:FindFirstChild("RollView"); local rs=rv and rv.Source or ""
  v.panelClear = string.find(rs,"panel.BackgroundTransparency = 1",1,true)~=nil and string.find(rs,'d.Name == "Pattern"',1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv260_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v260=v
end)
pcall(function()
  local v={}; local rv=game:GetService("StarterGui"):FindFirstChild("RollUI") and game:GetService("StarterGui").RollUI:FindFirstChild("RollView"); local rs=rv and rv.Source or ""
  v.shopBox = string.find(rs,"v261: REVERTED",1,true)~=nil and string.find(rs,"panel.BackgroundTransparency = 1",1,true)==nil and string.find(rs,"Buy | Fast | Roll! | Auto",1,true)~=nil and rv.Enabled
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv261_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v261=v
end)

pcall(function()
  local v={}; local rv=game:GetService("StarterGui"):FindFirstChild("RollUI") and game:GetService("StarterGui").RollUI:FindFirstChild("RollView"); local rs=rv and rv.Source or ""
  local su=game:GetService("ReplicatedStorage"):FindFirstChild("SopUI"); local ss=su and su.Source or ""
  v.hero = string.find(rs,"v262: Roll! dead centre",1,true)~=nil and string.find(rs,'name = "BuyPlus"',1,true)~=nil and string.find(rs,"buyP.btn.Activated",1,true)~=nil and rv.Enabled
  v.sopuiOptIn = string.find(ss,"if opts.pattern then",1,true)~=nil
  local sh=game:GetService("StarterGui"):FindFirstChild("ShopGui"); v.shopPattern = sh and sh:FindFirstChild("ShopView") and string.find(sh.ShopView.Source,'Name = "Pattern"',1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv262_Removed"); v.backup = bk~=nil and #bk:GetChildren()==2
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v262=v
end)

pcall(function()
  local v={}; local rv=game:GetService("StarterGui"):FindFirstChild("RollUI") and game:GetService("StarterGui").RollUI:FindFirstChild("RollView"); local rs=rv and rv.Source or ""
  local su=game:GetService("ReplicatedStorage"):FindFirstChild("SopUI"); local ss=su and su.Source or ""
  v.respaced = string.find(rs,"v263 (Nguyen 10:49 PM",1,true)~=nil and string.find(rs,"ctx.fillHeight(PHONE0 and 380 or 756",1,true)~=nil and rv.Enabled
  v.fillHeight = string.find(ss,"function ctx.fillHeight(minH, maxH)",1,true)~=nil and string.find(ss,"if opts.pattern then",1,true)~=nil
  local sh=game:GetService("StarterGui"):FindFirstChild("ShopGui"); v.shopPattern = sh and sh:FindFirstChild("ShopView") and string.find(sh.ShopView.Source,'Name = "Pattern"',1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv263_Removed"); v.backup = bk~=nil and #bk:GetChildren()==2
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v263=v
end)

pcall(function()
  local v={}; local SG=game:GetService("StarterGui")
  local function src(p) return p and p.Source or "" end
  local ws=src(game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("WinScreenV2"))
  local st=src(SG:FindFirstChild("SettingsGUI") and SG.SettingsGUI:FindFirstChild("SettingsView"))
  local dv=src(SG:FindFirstChild("DailyRewardsGUI") and SG.DailyRewardsGUI:FindFirstChild("DailyView"))
  local bv=src(SG:FindFirstChild("BlessingsGUI") and SG.BlessingsGUI:FindFirstChild("BlessingsView"))
  v.win = string.find(ws,"v264",1,true)~=nil
  v.settings = string.find(st,"v264 (lane A",1,true)~=nil
  v.daily = string.find(dv,"v264",1,true)~=nil
  v.blessings = string.find(bv,"narrower so it clears the rarity pill",1,true)~=nil
  local bk=game:GetService("ServerStorage"):FindFirstChild("SOPv264_Removed"); v.backup = bk~=nil and #bk:GetChildren()==4
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v264=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer")
  local items=SS:FindFirstChild("Items"); local n=0
  for _,nm in {"Thunder Bat","Frost Axe","Shadow Knife","Magma Wrench","Wind Sword","Cyclone Machete"} do local t=items and items:FindFirstChild(nm); if t and t:GetAttribute("LabItem")==true then n+=1 end end
  v.labTools=n
  v.labServer=game:GetService("ServerScriptService"):FindFirstChild("LabItemsServer")~=nil
  v.labClient=SP.StarterPlayerScripts:FindFirstChild("LabItemsClient")~=nil
  local rs=game:GetService("ReplicatedStorage"); v.labFX=rs:FindFirstChild("LabItemsFX")~=nil and rs.ItemSystem:FindFirstChild("LabFX")~=nil
  local fit=SP.StarterPlayerScripts:FindFirstChild("FirstItemTip"); v.firstTipOff = (fit==nil) or fit.Disabled==true
  local bp=SP:FindFirstChild("StarterCharacterScripts") and SP.StarterCharacterScripts:FindFirstChild("BackpackUI"); local bs=bp and bp.Source or ""
  v.noNewItemFlash = string.find(bs,"v265 (Nguyen: getting an item shows NOTHING)",1,true)~=nil and string.find(bs,"popFull and -100 or now",1,true)==nil
  v.defsBlock = string.find(rs.ItemSystem.ItemDefs.Source,"[ItemsLab]",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv265_Removed"); v.backup = bk~=nil and #bk:GetChildren()>=4
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v265=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local rs=game:GetService("ReplicatedStorage")
  local sg=game:GetService("StarterGui"):FindFirstChild("SettingsGUI")
  local vs=sg and sg:FindFirstChild("SettingsView",true); local cs=sg and sg:FindFirstChild("SettingsController",true)
  v.view4tabs = vs~=nil and string.find(vs.Source,'Controls = pages[3]',1,true)~=nil and string.find(vs.Source,'"ShowStats"',1,true)~=nil
  v.controller = cs~=nil and string.find(cs.Source,'SOPStats',1,true)~=nil and string.find(cs.Source,'"ShiftLockButton" } -- v266',1,true)~=nil
  local dm=game:GetService("ServerScriptService"):FindFirstChild("DataManager"); v.dmKeys = dm~=nil and string.find(dm.Source,'SFXVolume = { "number", 0, 1 }',1,true)~=nil
  local core=rs:FindFirstChild("SOPActionHUDCore"); v.core = core~=nil and string.find(core.Source,'v266: Big tries',1,true)~=nil
  local sm=rs:FindFirstChild("SoundManager"); v.soundMgr = sm~=nil and string.find(sm.Source,'v266',1,true)~=nil
  local dl=SP.StarterPlayerScripts:FindFirstChild("DeviceLayout"); v.deviceLayout = dl~=nil and string.find(dl.Source,'HotbarSize',1,true)~=nil
  local bk=SS:FindFirstChild("SOPv266_Removed"); v.backup = bk~=nil and #bk:GetChildren()==7
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v266=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local rs=game:GetService("ReplicatedStorage")
  local sps=SP:FindFirstChild("StarterPlayerScripts"); local fx=sps and sps:FindFirstChild("RevampFX"); v.revampFX = fx~=nil and fx:IsA("LocalScript")
  local isys=rs:FindFirstChild("ItemSystem"); local defs=isys and isys:FindFirstChild("ItemDefs")
  v.defsBlock = defs~=nil and string.find(defs.Source,"[ItemRevamp]",1,true)~=nil and string.find(defs.Source,"[/ItemRevamp]",1,true)~=nil
  local okD,D=pcall(require,defs); v.defsRequire = okD and type(D)=="table"
  local glow=0; for _,d in game:GetDescendants() do if d.Name=="RevampGlow" and not (SS:FindFirstChild("SOPv267_Removed") and d:IsDescendantOf(SS.SOPv267_Removed)) then glow+=1 end end; v.glowCount=glow; v.glowOk = glow>=5
  local bk=SS:FindFirstChild("SOPv267_Removed"); v.backup = bk~=nil and bk:FindFirstChild("RevampOriginals")~=nil and #bk.RevampOriginals:GetChildren()>=5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v267=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local rs=game:GetService("ReplicatedStorage")
  local sps=SP:FindFirstChild("StarterPlayerScripts"); local fx=sps and sps:FindFirstChild("RevampFX"); v.revampFX = fx~=nil and fx:IsA("LocalScript")
  local isys=rs:FindFirstChild("ItemSystem"); local defs=isys and isys:FindFirstChild("ItemDefs")
  v.defsBlock = defs~=nil and string.find(defs.Source,"[ItemRevamp]",1,true)~=nil and string.find(defs.Source,"[/ItemRevamp]",1,true)~=nil
  local okD,D=pcall(require,defs); v.defsRequire = okD and type(D)=="table"
  local glow=0; for _,d in game:GetDescendants() do if d.Name=="RevampGlow" and not (SS:FindFirstChild("SOPv268_Removed") and d:IsDescendantOf(SS.SOPv268_Removed)) then glow+=1 end end; v.glowCount=glow; v.glowOk = glow>=14
  local bk=SS:FindFirstChild("SOPv268_Removed"); v.backup = bk~=nil and bk:FindFirstChild("RevampOriginals")~=nil and #bk.RevampOriginals:GetChildren()>=14
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v268=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer")
  local sg=game:GetService("StarterGui"); local set=sg:FindFirstChild("SettingsGUI"); local cs=set and set:FindFirstChild("SettingsController",true)
  v.settingsFix = cs~=nil and string.find(cs.Source,"v268 (bug sweep): the place's own GlobalShadows",1,true)~=nil and string.find(cs.Source,"v268 (bug sweep): Low Detail and Visual Effects Off",1,true)~=nil
  local ic=SP.StarterPlayerScripts:FindFirstChild("ItemsV2Client"); v.itemsFix = ic~=nil and string.find(ic.Source,"v268 (bug sweep): a new life starts clean",1,true)~=nil
  local sc=sg:FindFirstChild("SOPClientScripts"); local sh=sc and sc:FindFirstChild("CameraShake"); v.shakeFix = sh~=nil and string.find(sh.Source,"v268 (bug sweep): exact name",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv269_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v269=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer")
  local w=SP.StarterPlayerScripts:FindFirstChild("WaterSurfaceFX"); v.waterFX = w~=nil and w:IsA("LocalScript") and #w.Source>1000
  v.waterFXDisabled = w and w.Disabled or false
  v.backup = SS:FindFirstChild("SOPv270_Removed")~=nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v270=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local RS=game:GetService("ReplicatedStorage"); local sg=game:GetService("StarterGui")
  local sm=RS:FindFirstChild("SoundManager"); v.sound = sm~=nil and string.find(sm.Source,"reapLater",1,true)~=nil and string.find(sm.Source,"pendingMusicId",1,true)~=nil
  local k=SP.StarterPlayerScripts:FindFirstChild("KnockoffFX"); local sc=SP.StarterPlayerScripts:FindFirstChild("SprintClient")
  v.fov = k~=nil and sc~=nil and string.find(k.Source,"SOPSprintFovKick",1,true)~=nil and string.find(sc.Source,"SOPSprintFovKick",1,true)~=nil
  local sp=sg:FindFirstChild("SpectateGUI"); local spc=sp and sp:FindFirstChild("SpectateController",true); v.spectate = spc~=nil and string.find(spc.Source,"v271: the panel may have been closed",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv271_Removed"); v.backup = bk~=nil and #bk:GetChildren()==4
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v271=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer")
  local bp=SP.StarterCharacterScripts:FindFirstChild("BackpackUI"); v.hotbar = bp~=nil and string.find(bp.Source,"EquipRing",1,true)~=nil and string.find(bp.Source,"SweepR",1,true)~=nil
  local dl=SP.StarterPlayerScripts:FindFirstChild("DeviceLayout"); v.layout = dl~=nil and string.find(dl.Source,"v272: +8",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv272_Removed"); v.backup = bk~=nil and #bk:GetChildren()==2
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v272=v
end)
pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local sg=game:GetService("StarterGui")
  local bp=SP.StarterCharacterScripts:FindFirstChild("BackpackUI"); v.hotbar = bp~=nil and string.find(bp.Source,"v274 (bug sweep)",1,true)~=nil
  local ws=SP.StarterPlayerScripts:FindFirstChild("WaterSurfaceFX"); v.water = ws~=nil and string.find(ws.Source,"v274 (bug sweep)",1,true)~=nil
  local s=sg:FindFirstChild("SettingsGUI"); local sc=s and s:FindFirstChild("SettingsController",true); v.settings = sc~=nil and string.find(sc.Source,"v274 (bug sweep)",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv273_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v273=v
end)
pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local sg=game:GetService("StarterGui")
  local s=sg:FindFirstChild("SettingsGUI"); local sc=s and s:FindFirstChild("SettingsController",true)
  v.settings = sc~=nil and string.find(sc.Source,"forget it, so the next cycle",1,true)~=nil and string.find(sc.Source,"SoundService.Volume = v",1,true)==nil
  local bk=SS:FindFirstChild("SOPv275_Removed"); v.backup = bk~=nil and #bk:GetChildren()==1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v275=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local sg=game:GetService("StarterGui"); local SP=game:GetService("StarterPlayer"); local SSS=game:GetService("ServerScriptService")
  local function has(inst) return inst~=nil and string.find(inst.Source,"v276",1,true)~=nil end
  v.daily = has(SSS:FindFirstChild("DailyRewardManager"))
  local d=sg:FindFirstChild("DailyRewardsGUI"); v.dailyView = has(d and d:FindFirstChild("DailyView"))
  local b=sg:FindFirstChild("BlessingsGUI"); v.blessings = has(b and b:FindFirstChild("BlessingsView"))
  v.flight = has(SP.StarterCharacterScripts:FindFirstChild("Flight"))
  local i=sg:FindFirstChild("InventoryGUI"); v.potions = has(i and i:FindFirstChild("PotionsClient"))
  local bk=SS:FindFirstChild("SOPv276_Removed"); v.backup = bk~=nil and #bk:GetChildren()==5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v276=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local sg=game:GetService("StarterGui"); local SP=game:GetService("StarterPlayer"); local SSS=game:GetService("ServerScriptService")
  local function has(inst) return inst~=nil and string.find(inst.Source,"v277",1,true)~=nil end
  local s=sg:FindFirstChild("SpectateGUI"); v.spectate = has(s and s:FindFirstChild("SpectateController"))
  local h=sg:FindFirstChild("HUD"); v.lobbyHud = has(h and h:FindFirstChild("LobbyHUDVisibility"))
  v.kitUI = has(SP.StarterPlayerScripts:FindFirstChild("KitAbilityUI"))
  v.win = has(SP.StarterPlayerScripts:FindFirstChild("WinScreenV2"))
  v.botAI = has(SSS:FindFirstChild("BotAI")); v.botChat = has(SSS:FindFirstChild("BotChat"))
  local bk=SS:FindFirstChild("SOPv277_Removed"); v.backup = bk~=nil and #bk:GetChildren()==6
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v277=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local sg=game:GetService("StarterGui"); local SP=game:GetService("StarterPlayer"); local SSS=game:GetService("ServerScriptService")
  local function has(inst) return inst~=nil and string.find(inst.Source,"v278",1,true)~=nil end
  local c=sg:FindFirstChild("SOPClientScripts"); v.sound = has(c and c:FindFirstChild("SoundSystem"))
  local ig=sg:FindFirstChild("IndexGUI"); v.index = has(ig and ig:FindFirstChild("IndexView"))
  v.itemsV2 = has(SP.StarterPlayerScripts:FindFirstChild("ItemsV2Client"))
  v.combat = has(SSS:FindFirstChild("CombatUtil")); v.meter = has(SSS:FindFirstChild("MeterItemServer"))
  local bk=SS:FindFirstChild("SOPv278_Removed"); v.backup = bk~=nil and #bk:GetChildren()==5
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v278=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local sg=game:GetService("StarterGui"); local SP=game:GetService("StarterPlayer")
  local function has(inst) return inst~=nil and string.find(inst.Source,"v279",1,true)~=nil end
  local ig=sg:FindFirstChild("InventoryGUI"); v.items = has(ig and ig:FindFirstChild("ItemsView"))
  v.meter = has(SP.StarterPlayerScripts:FindFirstChild("MeterItemClient")); v.impact = has(SP.StarterPlayerScripts:FindFirstChild("ImpactFX"))
  local bk=SS:FindFirstChild("SOPv279_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v279=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SSS=game:GetService("ServerScriptService"); local SP=game:GetService("StarterPlayer")
  local function has(inst) return inst~=nil and string.find(inst.Source,"v280",1,true)~=nil end
  v.dataManager = has(SSS:FindFirstChild("DataManager")); v.kitManager = has(SSS:FindFirstChild("KitManager"))
  v.flight = has(SP.StarterCharacterScripts:FindFirstChild("Flight"))
  local dm=SSS:FindFirstChild("DataManager"); v.rollLuckKey = dm~=nil and string.find(dm.Source,"rollLuck = validRollLuck",1,true)~=nil
  v.jumpByHeight = SP.CharacterUseJumpPower==false and math.abs(SP.CharacterJumpHeight-7.2)<0.01
  local bk=SS:FindFirstChild("SOPv280_Removed"); v.backup = bk~=nil and #bk:GetChildren()==3
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v280=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer")
  local items=SS:FindFirstChild("Items")
  local function has(tool,pat) local t=items and items:FindFirstChild(tool) if not t then return false end for _,p in t:GetChildren() do if p:IsA("BasePart") and string.find(p.Name,pat,1,true) then return true end end return false end
  v.shieldEmblem = has("Shield","Rv_Shield_emblem_1EC8D2") and has("Shield","Rv_Shield_pillar_F4F6FA")
  v.sword = has("Sword","Rv_Sword_core_2DF5E0"); v.longbow = has("Longbow","Rv_Longbow_ring_FFC531"); v.phoenix = has("Phoenix Feather","Rv_PhoenixFeather_vaneOuter_FF4A26")
  local nT=0 for _,t in items:GetChildren() do if t:IsA("Tool") then nT+=1 end end v.tools23 = nT==23
  local fr=items:FindFirstChild("Freeze Ray"); local g=fr and fr:FindFirstChild("Rv_FreezeRay_grip_1E2A44"); v.gunGrip = g~=nil and math.abs(fr.Handle.CFrame:ToObjectSpace(g.CFrame).Position.Z)<0.15
  local rf=SP.StarterPlayerScripts:FindFirstChild("RevampFX"); v.revampFX = rf~=nil and string.find(rf.Source,"RevampPlacedGlow",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv281_Removed"); v.backup = bk~=nil and bk:FindFirstChild("ItemsPolishOriginals")~=nil and #bk.ItemsPolishOriginals:GetChildren()==7
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v281=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local RS=game:GetService("ReplicatedStorage")
  local items=SS:FindFirstChild("Items")
  local nT,n3,nNew,bad=0,0,0,0
  for _,t in items:GetChildren() do if t:IsA("Tool") then nT+=1 if t:GetAttribute("Revamp")==3 then n3+=1 end
    for _,p in t:GetChildren() do if p:IsA("BasePart") and p:GetAttribute("RevampPart") then nNew+=1 if p.CanCollide or p.CanTouch or not p.Massless then bad+=1 end end end end end
  v.tools23 = nT==23; v.rev3all = n3==23; v.newParts = nNew; v.partsSafe = bad==0
  local hs=items:FindFirstChild("Hookshot"); v.hookClaw = hs~=nil and hs:FindFirstChild("Hookshot_clawbase_C4D0E2",true)~=nil
  local lb=items:FindFirstChild("Longbow"); local lg=lb and lb:FindFirstChild("Rv_Longbow_grip_1F6B3A"); local w=lg and lg:FindFirstChildOfClass("WeldConstraint"); v.bowOnHoldRoot = w~=nil and w.Part0==lb:FindFirstChild("HoldRoot")
  local sh=items:FindFirstChild("Slam Hammer"); local a=sh and sh:FindFirstChild("RevampTrailA",true); v.hammerTrail = a~=nil and math.abs(a.Position.X-1.04)<0.01
  local la=RS.ItemSystem:FindFirstChild("LabAssets"); v.gloveTpl = la~=nil and la:FindFirstChild("SpringGloveHead")~=nil
  local bk=SS:FindFirstChild("SOPv282_Removed"); v.backup = bk~=nil and bk:FindFirstChild("ItemsRev3Originals")~=nil and #bk.ItemsRev3Originals:GetChildren()==24
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v282=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local RS=game:GetService("ReplicatedStorage"); local SSS=game:GetService("ServerScriptService")
  local la=RS.ItemSystem:FindFirstChild("LabAssets"); local r=la and la:FindFirstChild("FrostAxeThrown"); local old=la and la:FindFirstChild("FrostAxe")
  v.axeTpl = r~=nil and r:IsA("BasePart") and r.Transparency==1 and not r.CanCollide and not r.CanTouch and not r.CanQuery
  v.axeRootSize = r~=nil and old~=nil and (r.Size-old.Size).Magnitude<1e-3
  local n,w=0,0 if r then for _,q in r:GetChildren() do if q:IsA("BasePart") then n+=1 local c=q:FindFirstChildOfClass("WeldConstraint") if c and c.Part0==r and c.Part1==q and not q.CanCollide and not q.CanTouch then w+=1 end end end end
  v.axeParts = n; v.axeWelded = n==10 and w==10
  local lic=game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("LabItemsClient"); v.clientUsesTpl = lic~=nil and string.find(lic.Source,"FrostAxeThrown",1,true)~=nil
  local bm=SSS:FindFirstChild("BotAI"); v.botAI = bm~=nil and string.find(bm.Source,"labAnim",1,true)~=nil
  local ok,B=pcall(require,bm); local nl=0
  if ok and B and B.ITEMS then for _,tn in {"Bubble Wand","Comet Gauntlet","Spring Glove","Thunder Bat","Frost Axe","Shadow Knife","Magma Wrench","Wind Sword","Cyclone Machete"} do local i=B.ITEMS[tn] if i and i.use=="melee" and (i.range or 0)>0 then nl+=1 end end end
  v.botKnowsLab9 = nl==9
  local items=SS:FindFirstChild("Items"); local n3=0 for _,t in items:GetChildren() do if t:IsA("Tool") and t:GetAttribute("Revamp")==3 then n3+=1 end end v.rev3still23 = n3==23
  local bk=SS:FindFirstChild("SOPv283_Removed"); v.backup = bk~=nil and bk:FindFirstChild("BotAI_v282")~=nil and bk:FindFirstChild("LabItemsClient_v282")~=nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v283=v
end)


pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local RS=game:GetService("ReplicatedStorage"); local SP=game:GetService("StarterPlayer")
  local items=SS:FindFirstChild("Items")
  local function rgb(c) return math.floor(c.R*255+0.5)..","..math.floor(c.G*255+0.5)..","..math.floor(c.B*255+0.5) end
  local sw=items:FindFirstChild("Sword"); local st=sw and sw:FindFirstChild("SlashTrail",true); local sg=sw and sw:FindFirstChild("RevampGlow",true)
  v.swordTrailGold = st~=nil and rgb(st.Color.Keypoints[#st.Color.Keypoints].Value)=="255,179,26"
  v.swordNoIdleGlow = sg~=nil and sg.Brightness==0
  local bh=items:FindFirstChild("Black Hole Bomb"); local bg=bh and bh:FindFirstChild("RevampGlow",true)
  v.bombGlowCyan = bg~=nil and rgb(bg.Color)=="43,240,255" and bg.Brightness>0.5
  local gb=RS.ItemSystem.Assets:FindFirstChild("GravityBomb")
  local np,neon=0,0 if gb then for _,p in gb:GetDescendants() do if p:IsA("BasePart") and p.Transparency<1 then np+=1 if p.Material==Enum.Material.Neon then neon+=1 end end end end
  v.thrownBombRev3 = gb~=nil and gb:IsA("Model") and gb.PrimaryPart~=nil and gb:GetAttribute("Rev3")==true and np>=8 and neon>=2
  v.arrowGreen = RS.ItemSystem.Assets.Arrow.Arrow_FletchRed.Color.G > RS.ItemSystem.Assets.Arrow.Arrow_FletchRed.Color.R
  local rv=SP.StarterPlayerScripts:FindFirstChild("RevampFX"); v.revampRev3 = rv~=nil and string.find(rv.Source,"local REV3 = {",1,true)~=nil
  local lf=RS.ItemSystem:FindFirstChild("LabFX"); v.labGlowGate = lf~=nil and string.find(lf.Source,"FX.GLOW = {",1,true)~=nil
  local pf=RS.ItemSystem:FindFirstChild("ProjectileFX"); v.projRev3 = pf~=nil and string.find(pf.Source,"ProjectileFX.REV3",1,true)~=nil
  local ic=SP.StarterPlayerScripts:FindFirstChild("ItemClient"); v.wellCyan = ic~=nil and string.find(ic.Source,"halo.Color = Color3.fromRGB(43, 240, 255)",1,true)~=nil
  local bk=SS:FindFirstChild("SOPv284_Removed"); v.backup = bk~=nil and bk:FindFirstChild("RevampFX_v283")~=nil and bk:FindFirstChild("GravityBomb_pre284")~=nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v284=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local RS=game:GetService("ReplicatedStorage"); local SP=game:GetService("StarterPlayer")
  local hf=RS.ItemSystem:FindFirstChild("HookshotFX"); v.hookFX = hf~=nil and hf:IsA("ModuleScript")
  local okR, HF = pcall(require, hf); v.hookFXloads = okR and type(HF)=="table" and HF.ID=="Hookshot" and HF.VERSION==285
  local g=RS.ItemSystem.Assets:FindFirstChild("GrappleClaw"); local r=g and g.PrimaryPart
  local np,welded=0,0 if g then for _,p in g:GetDescendants() do if p:IsA("BasePart") and p~=r then np+=1 local w=p:FindFirstChildOfClass("WeldConstraint") if w and w.Part0==r and p.Massless and not p.CanCollide then welded+=1 end end end end
  v.clawRev3 = r~=nil and r.Name=="GrappleClaw_Root" and r.Transparency==1 and not r.CanCollide and math.abs(r.Size.Z-0.8408661)<1e-3 and np>=4 and welded==np
  local pf=RS.ItemSystem:FindFirstChild("ProjectileFX"); v.projHook = pf~=nil and string.find(pf.Source,"hf.onFinish",1,true)~=nil
  local ic=SP.StarterPlayerScripts:FindFirstChild("ItemClient"); v.icHook = ic~=nil and string.find(ic.Source,"pcall(HookFX.onGrapple",1,true)~=nil
  v.burstPalette = ic~=nil and string.find(ic.Source,"burst(pos, burstColor(itemId, def), 8, 12, 0.35)",1,true)~=nil
  local hs=SS.Items:FindFirstChild("Hookshot"); v.hookToolSame = hs~=nil and hs:GetAttribute("MaxUses")==3 and Defs and Defs.Items.Hookshot.cooldown==1.2 and Defs.Items.Hookshot.proj.radius==0.6 and Defs.Items.Hookshot.proj.pullSpeed==80
  local bk=SS:FindFirstChild("SOPv285_Removed"); v.backup = bk~=nil and bk:FindFirstChild("ItemClient_v284")~=nil and bk:FindFirstChild("ProjectileFX_v284")~=nil and bk:FindFirstChild("GrappleClaw_pre285")~=nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v285=v
end)

pcall(function()
  local v={}; local SS=game:GetService("ServerStorage"); local RS=game:GetService("ReplicatedStorage"); local SP=game:GetService("StarterPlayer"); local SSS=game:GetService("ServerScriptService")
  local am=RS:FindFirstChild("SOPAmmoCore"); local okA, AC = pcall(require, am)
  v.ammoCore = okA and type(AC)=="table" and type(AC.state)=="function" and AC.state(1,6)=="low" and AC.state(0,6)=="empty" and type(AC.cooldownOnly)=="function"
  v.cdRule = okA and Defs and AC.cooldownOnly(Defs.Items.WindSword) and AC.cooldownOnly(Defs.Items.Sword) and not AC.cooldownOnly(Defs.Items.ThunderBat) and not AC.cooldownOnly(Defs.Items.Shield)
  v.defsSplit = Defs~=nil and Defs.Items.WindSword.uses==0 and Defs.Items.CycloneMachete.uses==0 and Defs.Items.SpringGlove.uses==0 and Defs.Items.Sword.uses==0
    and Defs.Items.ThunderBat.uses==6 and Defs.Items.ShadowKnife.uses==4 and Defs.Items.SlamHammer.uses==3 and Defs.Items.SlamHammer.consumeOnSwing==true
  v.cooldownsSame = Defs~=nil and Defs.Items.WindSword.lab.cooldown==0.9 and Defs.Items.CycloneMachete.lab.cooldown==1.6 and Defs.Items.SpringGlove.lab.cooldown==1.1 and Defs.Items.Sword.cooldown==0.6 and Defs.Items.ThunderBat.lab.knockMax==56
  local tplOk=true for _,nm in {"Wind Sword","Cyclone Machete","Spring Glove"} do local t=SS.Items:FindFirstChild(nm) if not (t and t:GetAttribute("Uses")==nil and t:GetAttribute("MaxUses")==nil) then tplOk=false end end
  v.templatesNoUses = tplOk
  local tb=SS.Items:FindFirstChild("Thunder Bat"); v.batKeepsUses = tb~=nil and tb:GetAttribute("MaxUses")==6
  local ls=SSS:FindFirstChild("LabItemsServer"); v.labServer = ls~=nil and string.find(ls.Source,"consume(tool, def, T.impact + 0.5)",1,true)~=nil and string.find(ls.Source,"consume(tool, def, T.dashTime + 0.3)",1,true)~=nil
  v.labLive = _G.SOPLabItems~=nil and type(_G.SOPLabItems.consume)=="function"
  local iv=SP.StarterPlayerScripts:FindFirstChild("ItemsV2Client"); v.clientBar = iv~=nil and string.find(iv.Source,"function C.setCooldownBar(id)",1,true)~=nil and string.find(iv.Source,"local AmmoFallback",1,true)~=nil
  local hc=RS:FindFirstChild("SOPActionHUDCore"); v.hudBadge = hc~=nil and string.find(hc.Source,"v286: no-ammo items",1,true)~=nil
  local bp=SP.StarterCharacterScripts:FindFirstChild("BackpackUI"); v.slotBadge = bp~=nil and string.find(bp.Source,"and not noAmmoItem(slot.Tool)",1,true)~=nil
  local ih=SSS:FindFirstChild("ItemHandler"); v.itemHandlerLen = ih and #ih.Source or -1
  local bk=SS:FindFirstChild("SOPv286_Removed"); v.backup = bk~=nil and bk:FindFirstChild("ItemDefs_v285")~=nil and bk:FindFirstChild("LabItemsServer_v285")~=nil and bk:FindFirstChild("ItemsV2Client_pre_ammo286")~=nil and bk:FindFirstChild("ItemsV2Client_pre_melee286")~=nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,m in LS:GetLogHistory() do if m.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(m.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v286=v
end)

pcall(function() -- v287: HIT FEEL (ItemSystem.ItemFeel) + whole-game sound (SOPAudio, SOPAudioDirector, SoundService mix)
  local v = {}
  local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local RS2=game:GetService("ReplicatedStorage"); local SSS2=game:GetService("ServerScriptService")
  local fm = RS2.ItemSystem:FindFirstChild("ItemFeel")
  local okF, F = pcall(require, fm)
  v.feelLoads = okF and type(F)=="table"
  if v.feelLoads then
    local miss = {} for _,t in SS.Items:GetChildren() do local id=t:GetAttribute("ItemId") if id and not F.HIT[id] then table.insert(miss,id) end end
    v.feelMissing = table.concat(miss,",")
    v.hammerFreezeMs = math.floor(F.plan("SlamHammer").freeze*1000+0.5)
    v.swordFreezeMs = math.floor(F.plan("Sword").freeze*1000+0.5)
    v.reducedMotionFreeze = F.plan("SlamHammer",true,{ReducedMotion=true}).freeze
  end
  local okA, A = pcall(require, RS2:FindFirstChild("SOPAudio"))
  v.audioLoads = okA and type(A)=="table" and type(A.round)=="function"
  local m = game:GetService("SoundService"):FindFirstChild("SOPMaster")
  v.master = m~=nil and m:FindFirstChildOfClass("CompressorSoundEffect")~=nil
  local gs = {} if m then for _,g in m:GetChildren() do if g:IsA("SoundGroup") then table.insert(gs, g.Name.."="..tostring(g.Volume)) end end end
  table.sort(gs) v.groups = table.concat(gs,",")
  local d = SP.StarterPlayerScripts:FindFirstChild("SOPAudioDirector"); v.director = d~=nil and d:IsA("LocalScript") and not d.Disabled
  local okS, SM = pcall(require, RS2.SoundManager); v.soundManager = okS and type(SM.VARY)=="table"
  local ic = SP.StarterPlayerScripts.ItemClient.Source; v.itemClientFeel = string.find(ic,"pcall(Feel.hit, itemId, model, pos, attackerId, power",1,true)~=nil
  local lc = SP.StarterPlayerScripts.LabItemsClient.Source; v.labFeel = string.find(lc,"pcall(Feel.hit, id, model, p, ownerId, power, big",1,true)~=nil
  local bk = SS:FindFirstChild("SOPv287_Removed"); v.backup = bk~=nil and bk:FindFirstChild("ItemClient_v286")~=nil and bk:FindFirstChild("SoundManager_v286")~=nil
  local ih=SSS2:FindFirstChild("ItemHandler"); v.itemHandlerLen = ih and #ih.Source or -1
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v287=v
end)

pcall(function() -- v288: kit sound pack (SOPKitSoundDefs/SOPKitSoundFeel on SOP_SFX) + SOPAudioExtras (toasts, footsteps) + victory music
  local v = {}
  local SS=game:GetService("ServerStorage"); local SP=game:GetService("StarterPlayer"); local RS2=game:GetService("ReplicatedStorage")
  local okD, D = pcall(require, RS2:FindFirstChild("SOPKitSoundDefs"))
  v.kitDefsLoads = okD and type(D)=="table"
  if v.kitDefsLoads then v.kitSuppress = D.SUPPRESS and #D.SUPPRESS or -1; v.kitPitch = D.PITCH_VAR end
  local f = SP.StarterPlayerScripts:FindFirstChild("SOPKitSoundFeel"); v.kitFeel = f~=nil and f:IsA("LocalScript") and not f.Disabled
  v.kitRoutesSOP = f~=nil and string.find(f.Source, 'SOPA.group, "SFX"', 1, true)~=nil
  v.noStraySFX = game:GetService("SoundService"):FindFirstChild("SFX")==nil
  local e = SP.StarterPlayerScripts:FindFirstChild("SOPAudioExtras"); v.extras = e~=nil and e:IsA("LocalScript") and not e.Disabled
  local okS, SM = pcall(require, RS2.SoundManager); v.victoryTrack = okS and SM.Tracks and SM.Tracks.Victory or "?"
  v.victoryNotLobby = okS and SM.Tracks and SM.Tracks.Victory ~= SM.Tracks.Lobby
  local ss = game:GetService("StarterGui").SOPClientScripts.SoundSystem.Source; v.victoryHold = string.find(ss, "local VICTORY_HOLD = 9.5", 1, true)~=nil
  local bk = SS:FindFirstChild("SOPv288_Removed"); v.backup = bk~=nil and bk:FindFirstChild("SoundSystem_v287")~=nil and bk:FindFirstChild("SoundManager_v287")~=nil
  -- the new ids actually load on the live server
  local CP=game:GetService("ContentProvider"); local snds={}
  for _,id in {133325104274958, 121617932377026, 1837762472, 17208372272} do local s=Instance.new("Sound"); s.SoundId="rbxassetid://"..id; s.Parent=workspace; table.insert(snds,s) end
  pcall(function() CP:PreloadAsync(snds) end)
  local t0=os.clock() while os.clock()-t0<6 do local all=true for _,s in snds do if not s.IsLoaded then all=false end end if all then break end task.wait(0.25) end
  local nl=0 for _,s in snds do if s.IsLoaded then nl+=1 end s:Destroy() end; v.newIdsLoaded = nl.."/"..#snds
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v288=v
end)

pcall(function()
  local v = {}
  local SP = game:GetService("StarterPlayer"); local RS2 = game:GetService("ReplicatedStorage"); local SS = game:GetService("ServerStorage")
  local feel = RS2.ItemSystem:FindFirstChild("ItemFeel")
  v.feelUndo = feel ~= nil and string.find(feel.Source, '"SOPHitFeelUndo", Enum.RenderPriority.Camera.Value - 1', 1, true) ~= nil
  v.feelMax6 = feel ~= nil and string.find(feel.Source, "local MAXFLASH = 6", 1, true) ~= nil
  v.feelHitGap = feel ~= nil and string.find(feel.Source, "Feel.HIT_GAP = 0.06", 1, true) ~= nil
  local okF, F = pcall(require, feel); v.feelLoads = okF and type(F) == "table" and type(F.undoKick) == "function"
  local kf = SP.StarterPlayerScripts:FindFirstChild("SOPKitSoundFeel")
  v.kitUndo = kf ~= nil and not kf.Disabled and string.find(kf.Source, '"SOPKitFeelUndo"', 1, true) ~= nil
  local ch = SP.StarterPlayerScripts:FindFirstChild("CharacterHighlight")
  v.charHL = ch ~= nil and not ch.Disabled and string.find(ch.Source, 'model.Parent:FindFirstChildOfClass("Humanoid") then return end', 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv289_Removed")
  v.backup = bk ~= nil and bk:FindFirstChild("ItemFeel_v288") ~= nil and bk:FindFirstChild("SOPKitSoundFeel_v288") ~= nil and bk:FindFirstChild("CharacterHighlight_v288") ~= nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v289=v
end)

pcall(function() -- v290: win/lose music (SoundSystem winner-only Victory after the sting, SOPAudio staggered crowd, SoundManager stop guard)
  local v = {}
  local RS2 = game:GetService("ReplicatedStorage"); local SS = game:GetService("ServerStorage")
  local ss = game:GetService("StarterGui").SOPClientScripts.SoundSystem.Source
  v.winnerOnly = string.find(ss, "startVictory(iWon(data))", 1, true) ~= nil and string.find(ss, "if won then", 1, true) ~= nil
  v.vicDelay = string.find(ss, "local VIC_DELAY = 1.2", 1, true) ~= nil
  v.hold95 = string.find(ss, "local VICTORY_HOLD = 9.5", 1, true) ~= nil
  local okA, A = pcall(require, RS2.SOPAudio); v.sopaLoads = okA and type(A) == "table" and type(A.iWon) == "function"
  v.cheerDelay = okA and A.CHEER_DELAY or -1; v.cheerVol = okA and A.CHEER_VOL or -1
  local okS, SM = pcall(require, RS2.SoundManager); v.smLoads = okS and type(SM) == "table" and type(SM.stopMusic) == "function"
  v.stopGuard = string.find(RS2.SoundManager.Source, "if gen == musicGen then currentMusic:Stop() end", 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv290_Removed")
  v.backup = bk ~= nil and bk:FindFirstChild("SoundSystem_v289") ~= nil and bk:FindFirstChild("SOPAudio_v289") ~= nil and bk:FindFirstChild("SoundManager_v289") ~= nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v290=v
end)

pcall(function() -- v291: perf pass (SOPPerfGuard particle cap, Day 7 rainbow 20 Hz, CastShadow off on tiny item/leaderboard parts)
  local v = {}
  local SP = game:GetService("StarterPlayer")
  local g = SP.StarterPlayerScripts:FindFirstChild("SOPPerfGuard")
  v.guard = g ~= nil and g:IsA("LocalScript") and not g.Disabled and string.find(g.Source, "SavedQualityLevel", 1, true) ~= nil and string.find(g.Source, "local MULT, CAP = 0.4, 60", 1, true) ~= nil
  local h, hn = nil, 0 -- (two children named Info under Day7, so find the handler by its source, as the apply script does)
  for _, d in game:GetService("StarterGui"):GetDescendants() do if d:IsA("LuaSourceContainer") and string.find(d.Source, "Color3.fromHSV(v2 - (i - 1) / 6", 1, true) then h = d hn += 1 end end
  v.rainbow20 = hn == 1 and string.find(h.Source, "while task.wait(0.05) do", 1, true) ~= nil and string.find(h.Source, "while task.wait() do", 1, true) == nil
  local function small(root) local c = 0 for _, d in root:GetDescendants() do if d:IsA("BasePart") and d.CastShadow then local sz = d.Size if math.max(sz.X, sz.Y, sz.Z) < 4 then c += 1 end end end return c end
  v.smallShadows = small(game:GetService("ServerStorage").Items) + small(game:GetService("ReplicatedStorage").ItemSystem) + small(workspace.LeaderboardHub)
  local L = game:GetService("Lighting"); v.globalShadows = L.GlobalShadows
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v291=v
end)

local ok292, err292 = pcall(function() -- v292: bug fix pack (bug lab 15 patches in 10 client scripts + 0.35 s tap guard on 8 HUD panel buttons)
  local v = {}
  local SG = game:GetService("StarterGui"); local SP = game:GetService("StarterPlayer"); local SS = game:GetService("ServerStorage")
  v.joinerMusic = string.find(SG.SOPClientScripts.SoundSystem.Source, 'SoundManager:playMusic(roundLive() and "Battle" or "Lobby", 1)', 1, true) ~= nil
  local want = { "StarterGui.HUD.Icons.IconPanel.Icon.OpenShop", "StarterGui.HUD.Icons.IconPanel.Icon.OpenRoll", "StarterGui.HUD.Icons.IconPanel.Icon.OpenBattlePass", "StarterGui.HUD.Icons.IconPanel.Icon.OpenClasses", "StarterGui.HUD.Icons.IconPanel.InventoryIcon.OpenInventory", "StarterGui.HUD.Icons.IconPanel.SettingsIcon.OpenSettings", "StarterGui.HUD.IndexButton.OpenIndex", "StarterGui.HUD.Icons.SpectateIconPanel.OpenSpectate", "StarterGui.HUD.Icon.OpenBrainrot" }
  local got = 0 -- several HUD children share the name "Icon", so find each script by its full name (as the apply did)
  for _, d in SG:GetDescendants() do
    if d:IsA("LuaSourceContainer") and table.find(want, d:GetFullName()) and string.find(d.Source, "now - lastTap < 0.35", 1, true) then got += 1 end
  end
  v.tapGuards = got; v.tapGuardsOK = got == #want
  v.placedGlow = string.find(SP.StarterPlayerScripts.RevampFX.Source, "local function watchPlaced(m, c)", 1, true) ~= nil
  v.potionText = string.find(SG.InventoryGUI.ItemsView.Source, "LEGENDARY+", 1, true) == nil
  v.phantom = string.find(SP.StarterPlayerScripts.AbilityFeel.Source, 'char:GetAttributeChangedSignal("Phased"):Connect(upd)', 1, true) ~= nil
  v.botSteps = string.find(SP.StarterPlayerScripts.SOPAudioExtras.Source, 'm:GetAttribute("IsBot") == true', 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv292_Removed"); v.backupCount = bk and #bk:GetChildren() or 0
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v292=v
end)
if not ok292 then out.v292err = tostring(err292) end


local ok293, err293 = pcall(function() -- v293: new custom loading screen (ReplicatedFirst.SOPLoadingScreen; old V25 placeholder kept Disabled in ServerStorage.SOPv293_Removed)
  local v = {}
  local RF = game:GetService("ReplicatedFirst"); local SS = game:GetService("ServerStorage")
  local new = RF:FindFirstChild("SOPLoadingScreen")
  v.newScript = new ~= nil and new:IsA("LocalScript") and not new.Disabled
  v.oldGone = RF:FindFirstChild("LoadingScreen") == nil
  local bk = SS:FindFirstChild("SOPv293_Removed"); local old = bk and bk:FindFirstChild("LoadingScreen")
  v.oldKept = old ~= nil and old.Disabled == true
  local okS, src = pcall(function() return new.Source end)
  if okS and type(src) == "string" and #src > 0 then
    v.removeDefault = string.find(src, "RemoveDefaultLoadingScreen", 1, true) ~= nil
    v.cap15 = string.find(src, "local MAX_TIME = 15", 1, true) ~= nil
    v.skip6 = string.find(src, "local SKIP_AFTER = 6", 1, true) ~= nil
  else v.sourceReadable = false end
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v293=v
end)
if not ok293 then out.v293err = tostring(err293) end

local ok294, err294 = pcall(function() -- v294: first-join starter blessing pick (Flash ON, waits for SOPLoadingDone) + FirstItemTip retired
  local v = {}
  local SSS = game:GetService("ServerScriptService"); local RS = game:GetService("ReplicatedStorage"); local SS = game:GetService("ServerStorage")
  local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
  local srv = SSS:FindFirstChild("StarterPickServer")
  v.server = srv ~= nil and srv:IsA("Script") and not srv.Disabled and srv:FindFirstChild("StarterPickCore") ~= nil
  local lay = RS:FindFirstChild("StarterPickLayout")
  local okL, Lm = pcall(function() return require(lay) end)
  v.layoutLoads = okL
  v.flashOn = okL and Lm.STARTER_FLASH_READY == true and #Lm.CARDS == 3 and Lm.CARDS[1].name == "Flash"
  v.firstLine = okL and Lm.FIRST_ROUND_LINE == "Last one on a pillar wins!"
  local cl = SPS:FindFirstChild("StarterPickClient")
  v.client = cl ~= nil and cl:IsA("LocalScript") and not cl.Disabled
  local okS, src = pcall(function() return cl.Source end)
  if okS and type(src) == "string" and #src > 0 then
    v.waitsLoading = string.find(src, 'GetAttributeChangedSignal("SOPLoadingDone")', 1, true) ~= nil and string.find(src, "local LOAD_WAIT_MAX = 16", 1, true) ~= nil
  else v.sourceReadable = false end
  v.remote = RS:FindFirstChild("StarterPick") ~= nil and RS.StarterPick:IsA("RemoteFunction")
  v.tipGone = SPS:FindFirstChild("FirstItemTip") == nil
  local bk = SS:FindFirstChild("SOPv294_Removed"); local tip = bk and bk:FindFirstChild("FirstItemTip")
  v.tipKept = tip ~= nil and tip.Disabled == true
  v.loadingScreen = game:GetService("ReplicatedFirst"):FindFirstChild("SOPLoadingScreen") ~= nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v294=v
end)
if not ok294 then out.v294err = tostring(err294) end

local ok295, err295 = pcall(function() -- v295: big phone batch: loading screen redesign, starter pick phone polish, real-error-report fixes, bug lab fixes
  local v = {}
  local RS = game:GetService("ReplicatedStorage"); local SS = game:GetService("ServerStorage"); local SG = game:GetService("StarterGui")
  local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
  local function src(i) local ok, s = pcall(function() return i and i.Source end) return ok and type(s) == "string" and s or "" end
  local ls = game:GetService("ReplicatedFirst"):FindFirstChild("SOPLoadingScreen")
  local s = src(ls)
  v.loading295 = string.find(s, "(v295,", 1, true) ~= nil and string.find(s, "local MAX_TIME = 12", 1, true) ~= nil and string.find(s, "sizeCheck", 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv295_Removed")
  v.backupA = bk and #bk:GetChildren() or 0
  local bkB = SS:FindFirstChild("SOPv295B_Removed")
  v.backupB = bkB and #bkB:GetChildren() or 0
  local okL, Lm = pcall(function() return require(RS.StarterPickLayout) end)
  local r = okL and Lm.compute(844, 390, 58)
  v.starterSide = r and r.side == true and r.cards[1].h >= 200
  v.starterSelected = string.find(src(SPS:FindFirstChild("StarterPickClient")), '"SELECTED"', 1, true) ~= nil
  local pg = src(SPS:FindFirstChild("SOPPerfGuard"))
  v.perfEcho = string.find(pg, "same(r, t.wrote)", 1, true) ~= nil and string.find(pg, "local writing", 1, true) == nil
  local sc = src(SG.SettingsGUI:FindFirstChild("SettingsController"))
  v.settingsNoRate = sc ~= "" and string.find(sc, "__origRate_PQ", 1, true) == nil and string.find(sc, "SavedQualityLevel =", 1, true) == nil
  v.noShapeRadius = string.find(src(SPS:FindFirstChild("ItemClient")), "\n%s*pe%.ShapeRadius") == nil -- (the v295 comment mentions it)
  v.noMouseLockWrite = string.find(src(SPS:FindFirstChild("SprintClient")), "DevEnableMouseLock =", 1, true) == nil
  v.spectateTouch = string.find(src(SG.SpectateGUI:FindFirstChild("SpectateController")), "camTouches", 1, true) ~= nil
  v.waterFighters = string.find(src(SG.SOPClientScripts:FindFirstChild("WaterRisingEffects")), "v295 (bug lab)", 1, true) ~= nil
  -- the engine itself: a ParticleEmitter has no ShapeRadius (the removed line really threw)
  local pe = Instance.new("ParticleEmitter")
  v.shapeRadiusThrows = not pcall(function() pe.ShapeRadius = 1 end)
  pe:Destroy()
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v295=v
end)
if not ok295 then out.v295err = tostring(err295) end

local ok296, err296 = pcall(function() -- v296: KillCam fell shot for morph kits + Spectate streams the arena / watched fighter
  local v = {}
  local SS = game:GetService("ServerStorage"); local SG = game:GetService("StarterGui")
  local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
  local function src(i) local ok, s = pcall(function() return i and i.Source end) return ok and type(s) == "string" and s or "" end
  local kc = src(SPS:FindFirstChild("KillCam"))
  v.killcamFell = string.find(kc, "myFallPos", 1, true) ~= nil and string.find(kc, "FELL_MEMORY = 4", 1, true) ~= nil
  local sp = src(SG.SpectateGUI:FindFirstChild("SpectateController"))
  v.spectateStream = string.find(sp, "RequestStreamAroundAsync", 1, true) ~= nil and string.find(sp, "LOADING ARENA...", 1, true) ~= nil
  v.spectateTouchKept = string.find(sp, "camTouches", 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv296_Removed")
  v.backups = bk and #bk:GetChildren() or 0
  v.streaming = workspace.StreamingEnabled
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v296=v
end)
if not ok296 then out.v296err = tostring(err296) end

local ok297, err297 = pcall(function() -- v297: no stray Clouds -> the engine no longer warns twice at every server start
  local v = {}
  local LS = game:GetService("LogService")
  local cw = 0
  for _, mm in LS:GetLogHistory() do if string.find(mm.message, "Cloud instance", 1, true) then cw += 1 end end
  v.noCloudWarnings = cw == 0
  v.cloudWarnings = cw
  local n, outside = 0, 0
  for _, d in game:GetDescendants() do if d:IsA("Clouds") then n += 1 if d.Parent ~= workspace.Terrain then outside += 1 end end end
  v.oneClouds = n == 1 and outside == 0
  local lc = workspace.Terrain:FindFirstChildOfClass("Clouds")
  v.liveClouds = lc ~= nil and lc.Enabled and math.abs(lc.Cover - 0.45) < 1e-3 and math.abs(lc.Density - 0.3) < 1e-3
  local r = game:GetService("ServerStorage").SOPv213_Original:FindFirstChild("Clouds")
  v.record = r ~= nil and r:IsA("Configuration") and r:GetAttribute("WasClass") == "Clouds" and math.abs((r:GetAttribute("Cover") or 0) - 0.55) < 1e-3
  v.removedNote = game:GetService("ServerStorage"):FindFirstChild("SOPv297_Removed") ~= nil
  local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v297 = v
end)
if not ok297 then out.v297err = tostring(err297) end

local ok298, err298 = pcall(function() -- v298: Sloth's Hibernate ends with the body that cast it
  local v = {}
  local SS = game:GetService("ServerStorage")
  local kah = game:GetService("ServerScriptService"):FindFirstChild("KitAbilityHandler")
  local s = ""
  pcall(function() s = kah.Source end)
  v.handlerOn = kah ~= nil and kah:IsA("Script") and not kah.Disabled
  v.slothFix = string.find(s, "v298 (bug sweep)", 1, true) ~= nil and string.find(s, "hum.Died:Connect(release)", 1, true) ~= nil and string.find(s, "char.Destroying:Connect(release)", 1, true) ~= nil
  v.durationKept = string.find(s, "task.delay(dur, release)", 1, true) ~= nil
  local bk = SS:FindFirstChild("SOPv298_Removed")
  local old = bk and bk:FindFirstChild("ServerScriptService.KitAbilityHandler")
  v.backup = old ~= nil and old.Disabled == true and #bk:GetChildren() == 1
  local sloth = require(game:GetService("ReplicatedStorage").KitAbilities).Sloth
  v.slothDef = sloth ~= nil and sloth.duration == 6 and sloth.cooldown == 25
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v298 = v
end)
if not ok298 then out.v298err = tostring(err298) end

local ok299, err299 = pcall(function() -- v299: real-client bug fixes
  local v = {}
  local SS = game:GetService("ServerStorage")
  local RS = game:GetService("ReplicatedStorage")
  local sf = game:GetService("ServerScriptService"):FindFirstChild("SpectateFocus")
  v.focusScript = sf ~= nil and sf:IsA("Script") and not sf.Disabled
  v.focusRemote = RS:FindFirstChild("SpectateFocusEvent") ~= nil and RS.SpectateFocusEvent:IsA("RemoteEvent")
  local cp = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("ChatPlacement")
  v.chatPlacement = cp ~= nil and cp:IsA("LocalScript") and not cp.Disabled
  local left = 0
  for _, kn in {"Kangaroo", "Tank"} do for _, d in SS.KitRigs[kn]:GetDescendants() do if d:IsA("SurfaceAppearance") then left += 1 end end end
  v.matteGone = left == 0
  local bk = SS:FindFirstChild("SOPv299_Removed")
  v.matteKept = bk ~= nil and bk:FindFirstChild("MatteSkin_Kangaroo_Tank") ~= nil and #bk.MatteSkin_Kangaroo_Tank:GetChildren() == 13
  v.backups = bk ~= nil and #bk:GetChildren() == 7 -- 6 script backups + the MatteSkin folder
  local function src(path) local o = game for _, p in string.split(path, ".") do o = o and (o == game and game:GetService(p) or o:FindFirstChild(p)) end return o and o.Source or "" end
  v.spectateClient = string.find(src("StarterGui.SpectateGUI.SpectateController"), "SpectateFocusEvent", 1, true) ~= nil
  v.panelChat = string.find(src("ReplicatedStorage.PanelHud"), "ChatWindowConfiguration", 1, true) ~= nil
  v.rollsRepaint = string.find(src("StarterGui.HUD.HudSkin"), "local function repaint()", 1, true) ~= nil
  v.pill = string.find(src("StarterGui.SOPClientScripts.RoundUILocalScript"), "v299StatusWanted", 1, true) ~= nil
  v.minus0 = string.find(src("StarterPlayer.StarterCharacterScripts.BackpackUI"), "tostring(math.max(0, sec) + 0)", 1, true) ~= nil
  v.feed = string.find(src("StarterPlayer.StarterPlayerScripts.DeviceLayout"), "the kill feed sat on Roblox's player list", 1, true) ~= nil
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v299 = v
end)
if not ok299 then out.v299err = tostring(err299) end


local ok300, err300 = pcall(function() -- v300: fixes from the real-client retest of v299
  local v = {}
  local SS = game:GetService("ServerStorage")
  local RS = game:GetService("ReplicatedStorage")
  local function src(path) local o = game for _, p in string.split(path, ".") do o = o and (o == game and game:GetService(p) or o:FindFirstChild(p)) end return o and o.Source or "" end
  local n = 0
  for _, kn in {"Kangaroo", "Tank"} do for _, d in SS.KitRigs[kn]:GetDescendants() do if d:IsA("SurfaceAppearance") and d.Name == "MatteSkin" then n += 1 end end end
  v.matteBack = n == 13
  local per = 0
  for _, c in workspace.Arena:GetChildren() do if c:IsA("Model") and (string.match(c.Name, "^Outer%d+$") or c.Name == "MiddlePillar") and c.ModelStreamingMode == Enum.ModelStreamingMode.Persistent then per += 1 end end
  v.pillarsPersistent = per == 13
  local bk = SS:FindFirstChild("SOPv300_Removed")
  v.backups = bk ~= nil and #bk:GetChildren() == 7
  v.tabTestGone = not string.find(src("StarterGui.BlessingsGUI.BlessingsView"), 'name="Tab Test"', 1, true)
  v.spectateKeys = string.find(src("StarterGui.SpectateGUI.SpectateController"), "serverAliveTargets", 1, true) ~= nil
  v.panelCoreChat = string.find(src("ReplicatedStorage.PanelHud"), "CoreGuiType.Chat", 1, true) ~= nil
  v.chatFit = string.find(src("StarterPlayer.StarterPlayerScripts.ChatPlacement"), "ChatPlacement.decide", 1, true) ~= nil
  v.feedMerge = string.find(src("StarterGui.SOPClientScripts.RoundUILocalScript"), "v300Feed.merge", 1, true) ~= nil
  v.strip = string.find(src("StarterGui.SOPClientScripts.RoundUILocalScript"), "V300RoundStrip", 1, true) ~= nil
  -- the running server script: the alive list attribute exists after its first publish, bots (if any) are Persistent
  task.wait(1.5)
  local ev = RS:FindFirstChild("SpectateFocusEvent")
  local raw = ev and ev:GetAttribute("Alive")
  v.aliveAttr = type(raw) == "string"
  v.aliveCount = type(raw) == "string" and (raw == "" and 0 or #string.split(raw, "\n")) or -1
  local bots, botsPer = 0, 0
  local bf = workspace:FindFirstChild("Bots")
  if bf then for _, b in bf:GetChildren() do if b:IsA("Model") then bots += 1 if b.ModelStreamingMode == Enum.ModelStreamingMode.Persistent then botsPer += 1 end end end end
  v.bots = bots
  v.botsPersistent = botsPer == bots
  local LS=game:GetService("LogService"); local errs=0; local el={}; for _,mm in LS:GetLogHistory() do if mm.messageType==Enum.MessageType.MessageError then errs+=1 table.insert(el,string.sub(mm.message,1,200)) end end; v.logErrors=errs; v.errList=el
  out.v300 = v
end)
if not ok300 then out.v300err = tostring(err300) end


local ok301, err301 = pcall(function() -- v301: fixes from the real-client retest of v300 (look/layout only)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local function src(path)
    local parts = string.split(path, ".")
    local cur = game:GetService(parts[1])
    for i = 2, #parts do cur = cur and cur:FindFirstChild(parts[i]) end
    return cur and cur.Source or ""
  end
  local bk = SS:FindFirstChild("SOPv301_Removed")
  v.backups = bk ~= nil and #bk:GetChildren() == 4
  v.chipsRight = string.find(src("StarterGui.BlessingsGUI.BlessingsView"), "CHIP_END - rowW", 1, true) ~= nil
  v.spectBottom = string.find(src("StarterPlayer.StarterPlayerScripts.DeviceLayout"), "v301SpectateSpot", 1, true) ~= nil
  v.waterAboveChat = string.find(src("StarterPlayer.StarterPlayerScripts.DeviceLayout"), "v301ChatTop", 1, true) ~= nil
  v.chatTabs = string.find(src("StarterPlayer.StarterPlayerScripts.ChatPlacement"), "ChatPlacement.TABS", 1, true) ~= nil
  v.stripBottom = string.find(src("StarterGui.SOPClientScripts.RoundUILocalScript"), "v301SpectRect", 1, true) ~= nil
  v.waterTimer = string.find(src("StarterGui.SOPClientScripts.RoundUILocalScript"), "v301WaterTimer", 1, true) ~= nil
  v.v300Kept = SS:FindFirstChild("SOPv300_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v301 = v
end)
if not ok301 then out.v301err = tostring(err301) end


local ok302, err302 = pcall(function() -- v302: fixes from the real-client retest of v301 (client HUD only)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local function src(path)
    local parts = string.split(path, ".")
    local cur = game:GetService(parts[1])
    for i = 2, #parts do cur = cur and cur:FindFirstChild(parts[i]) end
    return cur and cur.Source or ""
  end
  local bk = SS:FindFirstChild("SOPv302_Removed")
  v.backups = bk ~= nil and #bk:GetChildren() == 3
  local ru = src("StarterGui.SOPClientScripts.RoundUILocalScript")
  v.roundLiveFlag = string.find(ru, "v302RoundLive", 1, true) ~= nil
  v.stripNoSpectate = string.find(ru, "not v302Spectating()", 1, true) ~= nil
  v.risingInRoundOnly = string.find(ru, 'if player:GetAttribute("InRound") == true then\n\t\t\ttriggerCenterPopup("WATER IS RISING!"', 1, true) ~= nil
  v.rollsFresh = string.find(src("StarterGui.HUD.HudSkin"), "SOPRollsShown", 1, true) ~= nil
  v.spectName = string.find(src("StarterGui.SpectateGUI.SpectateController"), "v302Name", 1, true) ~= nil
  v.v301Kept = SS:FindFirstChild("SOPv301_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v302 = v
end)
if not ok302 then out.v302err = tostring(err302) end


local ok303, err303 = pcall(function() -- v303: own pillar marker (3 s outline + YOU) + round-end podium (new client LocalScripts only)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
  local mk = SPS and SPS:FindFirstChild("OwnPillarMarker")
  local pd = SPS and SPS:FindFirstChild("RoundPodium")
  v.marker = mk ~= nil and mk:IsA("LocalScript") and not mk.Disabled
  v.markerOutlineOnly = mk ~= nil and string.find(mk.Source, "hl.FillTransparency = 1", 1, true) ~= nil and string.find(mk.Source, "SHOW_FOR = 3", 1, true) ~= nil
  v.podium = pd ~= nil and pd:IsA("LocalScript") and not pd.Disabled
  v.podiumTop3 = pd ~= nil and string.find(pd.Source, "won the round!", 1, true) ~= nil and string.find(pd.Source, "was eliminated!", 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv303_Removed") ~= nil
  v.v302Kept = SS:FindFirstChild("SOPv302_Removed") ~= nil
  local arena = workspace:FindFirstChild("Arena")
  local outers, hl = 0, 0
  if arena then for _, m in arena:GetChildren() do if string.match(m.Name, "^Outer%d+$") then outers += 1 end end
    for _, d in arena:GetDescendants() do if d:IsA("Highlight") then hl += 1 end end end
  v.outers = outers
  v.serverHighlightsOnPillars = hl -- 0: the marker exists on clients only
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v303 = v
end)
if not ok303 then out.v303err = tostring(err303) end

local ok304, err304 = pcall(function() -- v304: own pillar marker on the pillar TOP when you land (+ rim), round-phase popups only in-round
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
  local mk = SPS and SPS:FindFirstChild("OwnPillarMarker")
  local sc = game:GetService("StarterGui"):FindFirstChild("SOPClientScripts")
  local ru = sc and sc:FindFirstChild("RoundUILocalScript")
  v.marker = mk ~= nil and mk:IsA("LocalScript") and not mk.Disabled
  v.markerV304 = mk ~= nil and string.find(mk.Source, "v304", 1, true) ~= nil and string.find(mk.Source, "local function arm()", 1, true) ~= nil and string.find(mk.Source, "SOPOwnPillarRim", 1, true) ~= nil
  v.markerNoCoverAdornee = mk ~= nil and string.find(mk.Source, "FindFirstChild(\"PlatformCover\")", 1, true) == nil
  v.roundUI = ru ~= nil and not ru.Disabled
  local src = ru and ru.Source or ""
  v.suddenDeathGated = string.find(src, 'if player:GetAttribute("InRound") == true then\n\t\t\ttriggerCenterPopup("SUDDEN DEATH!"', 1, true) ~= nil
  v.fightGated = string.find(src, 'if player:GetAttribute("InRound") == true then -- v304: only for players in the round\n\t\t\ttriggerCenterPopup("FIGHT!"', 1, true) ~= nil
  v.countdownGated = string.find(src, "v304: round-phase popups only for players in the round", 1, true) ~= nil
  v.waterRisingGateKept = string.find(src, 'if player:GetAttribute("InRound") == true then\n\t\t\ttriggerCenterPopup("WATER IS RISING!"', 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv304_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv303_Removed") ~= nil and SS:FindFirstChild("SOPv302_Removed") ~= nil
  v.podiumKept = SPS and SPS:FindFirstChild("RoundPodium") ~= nil
  -- live engine geometry: where is each pillar's top, and does a ray down from where RoundSystem drops you hit that pillar?
  local arena = workspace:FindFirstChild("Arena")
  local outers, rayHits, coverIsFoot, hl = 0, 0, 0, 0
  local sample = nil
  if arena then
    for _, m in arena:GetChildren() do
      if m:IsA("Model") and string.match(m.Name, "^Outer%d+$") then
        outers += 1
        local cf, size = m:GetBoundingBox()
        local topY = cf.Position.Y + size.Y / 2
        local drop = Vector3.new(cf.Position.X + 3, topY + 5, cf.Position.Z - 2)
        local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Include rp.FilterDescendantsInstances = { arena }
        local hit = workspace:Raycast(drop, Vector3.new(0, -30, 0), rp)
        if hit and hit.Instance:IsDescendantOf(m) then rayHits += 1 end
        local cover = m:FindFirstChild("PlatformCover")
        if cover and topY - cover.Position.Y > 100 then coverIsFoot += 1 end
        if not sample then sample = { name = m.Name, topY = math.floor(topY), coverY = cover and math.floor(cover.Position.Y), hit = hit and hit.Instance:GetFullName() } end
      end
    end
    for _, d in arena:GetDescendants() do if d:IsA("Highlight") or d.Name == "SOPOwnPillarRim" then hl += 1 end end
  end
  v.outers = outers
  v.rayFromDropHitsOwnPillar = rayHits
  v.platformCoverIsFoot = coverIsFoot
  v.sample = sample
  v.serverMarkers = hl -- 0: the marker exists on clients only
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v304 = v
end)
if not ok304 then out.v304err = tostring(err304) end

local ok305, err305 = pcall(function() -- v305: podium reskin (v304c art, uploaded images), ROUND STARTING box hides at 3-2-1, SPECTATE beside the spectate panel
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
  local pd = SPS and SPS:FindFirstChild("RoundPodium")
  local dl = SPS and SPS:FindFirstChild("DeviceLayout")
  local sc = game:GetService("StarterGui"):FindFirstChild("SOPClientScripts")
  local ru = sc and sc:FindFirstChild("RoundUILocalScript")
  local src = pd and pd.Source or ""
  v.podium = pd ~= nil and pd:IsA("LocalScript") and not pd.Disabled
  local ids = { "124851814093255", "72423792933753", "112513446096369", "116066103827506", "97870889496164", "129330497820367", "101244435110283",
    "129975861562355", "95238397959630", "92982065119944", "90662263931026", "87097729711496", "95135830001582", "83432644493479",
    "126169643648445", "94324040760416", "104129504727623" }
  local inSrc = 0
  for _, id in ids do if string.find(src, "rbxassetid://" .. id, 1, true) then inSrc += 1 end end
  v.artIdsInPodium = inSrc
  v.noBlessingLabel = string.find(src, 'Name = "Blessing"', 1, true) == nil
  v.podiumLogicKept = string.find(src, "won the round!", 1, true) ~= nil and string.find(src, "was eliminated!", 1, true) ~= nil and string.find(src, "local SHOW_FOR = 8", 1, true) ~= nil
  -- the uploaded images exist and are images owned by the game's owner
  local MPS = game:GetService("MarketplaceService")
  local okInfo, bad = 0, {}
  for _, id in ids do
    local ok, info = pcall(function() return MPS:GetProductInfo(tonumber(id), Enum.InfoType.Asset) end)
    if ok and info and info.AssetTypeId == 1 then okInfo += 1 else table.insert(bad, id .. ":" .. tostring(ok and info and info.AssetTypeId or info)) end
  end
  v.imagesLive = okInfo
  v.imagesBad = bad
  local rsrc = ru and ru.Source or ""
  v.bannerHidesAt321 = string.find(rsrc, 'showBanner(false) -- v305', 1, true) ~= nil and string.find(rsrc, 'if not fighting then showBanner(false) end -- v305', 1, true) ~= nil
  v.v304GatesKept = string.find(rsrc, "v304: round-phase popups only for players in the round", 1, true) ~= nil
  local dsrc = dl and dl.Source or ""
  v.spectateBesidePanel = string.find(dsrc, "SOPv305Scale", 1, true) ~= nil and string.find(dsrc, "v305HookSpectate", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv305_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv304_Removed") ~= nil
  v.markerV304Kept = SPS and SPS:FindFirstChild("OwnPillarMarker") ~= nil and string.find(SPS.OwnPillarMarker.Source, "local function arm()", 1, true) ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v305 = v
end)
if not ok305 then out.v305err = tostring(err305) end

local ok306, err306 = pcall(function() -- v306c: BedWars hotbar: "x19" text in the slot corner (no box, red x1), icon upper-left, ammo bar off, compact NEXT ITEM above the hotbar
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SCS = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
  local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
  local bp = SCS and SCS:FindFirstChild("BackpackUI")
  local v2 = SPS and SPS:FindFirstChild("ItemsV2Client")
  local src = bp and bp.Source or ""
  local v2src = v2 and v2.Source or ""
  v.backpackUI = bp ~= nil and bp:IsA("LocalScript") and not bp.Disabled
  v.itemsV2 = v2 ~= nil and v2:IsA("LocalScript") and not v2.Disabled
  v.usesX = string.find(src, 'local txt = "x" .. tostring(math.max(0, math.floor(u)))', 1, true) ~= nil and string.find(src, "slot.Uses.TextColor3 = last and CORAL or WHITE", 1, true) ~= nil
  v.usesSmallNoBox = string.find(src, "local USES_TEXT = 16", 1, true) ~= nil
  v.iconUpperLeft = string.find(src, "local THUMB_FRAC, THUMB_C = 0.76, 0.39", 1, true) ~= nil
  v.niCompact = string.find(src, "local NI_W, NI_H = 154, 34", 1, true) ~= nil and string.find(src, 'Text = "NEXT ITEM"', 1, true) ~= nil
  v.noAmmoRuleKept = string.find(src, "and not noAmmoItem(slot.Tool)", 1, true) ~= nil
  v.noNamePill = string.find(src, "SelectedName", 1, true) == nil and string.find(src, 'Name = "ItemName"', 1, true) == nil
  v.ammoBarOff = string.find(v2src, "local SHOW_AMMO_BAR = false", 1, true) ~= nil and string.find(v2src, "pips.Visible = SHOW_AMMO_BAR", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv306_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv305_Removed") ~= nil
  v.podiumV305Kept = SPS and SPS:FindFirstChild("RoundPodium") ~= nil and string.find(SPS.RoundPodium.Source, "rbxassetid://95238397959630", 1, true) ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v306 = v
end)
if not ok306 then out.v306err = tostring(err306) end

local ok307, err307 = pcall(function() -- v307 REAL-APP HUD FIX PASS
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SCS = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
  local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
  local SG = game:GetService("StarterGui")
  local bp = SCS and SCS:FindFirstChild("BackpackUI")
  local src = bp and bp.Source or ""
  v.backpackUI = bp ~= nil and bp:IsA("LocalScript") and not bp.Disabled
  v.niOneLine = string.find(src, 'local line = full and "BAG FULL" or ("NEXT ITEM " .. secTxt .. "s")', 1, true) ~= nil and string.find(src, "local NI_TEXT = 17", 1, true) ~= nil
  v.niWhiteBox = string.find(src, "local niStroke = stroke(niPill, 3, BLACK, 0)", 1, true) ~= nil
  v.niCap6 = string.find(src, "local NI_MAX_ITEMS = 6", 1, true) ~= nil and string.find(src, 'not t:GetAttribute("SOPStarter")', 1, true) ~= nil
  v.usesBig = string.find(src, "local USES_TEXT = 20", 1, true) ~= nil and string.find(src, "local USES_STROKE = 2.5", 1, true) ~= nil
  v.thumbFit = string.find(src, "local THUMB_FILL = 0.97", 1, true) ~= nil and string.find(src, "SOPThumbFrame", 1, true) ~= nil
  v.thumbRedraw = string.find(src, "local sig = thumbSig(tool)", 1, true) ~= nil
  v.toggleCorner = string.find(src, "function placeToggle()", 1, true) ~= nil
  local opm = SPS and SPS:FindFirstChild("OwnPillarMarker")
  v.youTagSafe = opm ~= nil and string.find(opm.Source, "keepOutOfTopBar", 1, true) ~= nil
  local hud = SG:FindFirstChild("HUD")
  local lhv = hud and hud:FindFirstChild("LobbyHUDVisibility")
  v.lobbyHudOnPillar = lhv ~= nil and string.find(lhv.Source, 'player:GetAttributeChangedSignal("InRound"):Connect', 1, true) ~= nil
  local cp = SPS and SPS:FindFirstChild("ChatPlacement")
  v.chatOffHotbar = cp ~= nil and string.find(cp.Source, "function ChatPlacement.hotbar(pg)", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv307_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv306_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v307 = v
end)
if not ok307 then out.v307err = tostring(err307) end

local ok308, err308 = pcall(function() -- v308 real-app HUD follow-up
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SCS = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
  local SG = game:GetService("StarterGui")
  local bp = SCS and SCS:FindFirstChild("BackpackUI")
  local src = bp and bp.Source or ""
  v.backpackUI = bp ~= nil and bp:IsA("LocalScript") and not bp.Disabled
  v.redX1 = string.find(src, 'local show = type(u) == "number" and (type(mx) ~= "number" or mx >= 1) and not noAmmoItem(slot.Tool)', 1, true) ~= nil
  v.countInside = string.find(src, "Position = UDim2.new(1, -USES_INSET_X, 1, -USES_INSET_Y)", 1, true) ~= nil
  v.iconShadow = string.find(src, 'Name = "ThumbShadow"', 1, true) ~= nil and string.find(src, "local function drawSlotIcon(slot, tool)", 1, true) ~= nil
  v.compactBox = string.find(src, "local THUMB_FRAC_COMPACT, THUMB_C_COMPACT = 0.86, 0.43", 1, true) ~= nil
  v.meshStandIn = string.find(src, 'Name = "IconFallback"', 1, true) ~= nil and string.find(src, "local function meshState(tool)", 1, true) ~= nil
  local hud = SG:FindFirstChild("HUD")
  local lhv = hud and hud:FindFirstChild("LobbyHUDVisibility")
  local ls = lhv and lhv.Source or ""
  v.kitSwapKeepsHidden = string.find(ls, "local function playingOnPillar(char)", 1, true) ~= nil and string.find(ls, "preRoundGuard = function()", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv308_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv307_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v308 = v
end)
if not ok308 then out.v308err = tostring(err308) end


local ok309, err309 = pcall(function() -- v309 tiny real-app icon polish
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SCS = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
  local bp = SCS and SCS:FindFirstChild("BackpackUI")
  local src = bp and bp.Source or ""
  v.backpackUI = bp ~= nil and bp:IsA("LocalScript") and not bp.Disabled
  v.cover = string.find(src, 'Name = "IconCover"', 1, true) ~= nil and string.find(src, "local function setCover(slot, on)", 1, true) ~= nil
  v.standInAtOnce = string.find(src, "local function startStandIn(slot, tool)", 1, true) ~= nil
  v.initialTile = string.find(src, 'Name = "IconTile"', 1, true) ~= nil
  v.texturesCount = string.find(src, "local function thumbAssetIds(tool)", 1, true) ~= nil
  v.sameAngle = string.find(src, 'sharedTable("SOPThumbBase")', 1, true) ~= nil
  v.niFullSize = string.find(src, "niScale.Scale = s * (1 + bump + tick)", 1, true) ~= nil
  v.redX1Kept = string.find(src, 'local show = type(u) == "number" and (type(mx) ~= "number" or mx >= 1) and not noAmmoItem(slot.Tool)', 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv309_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv308_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v309 = v
end)
if not ok309 then out.v309err = tostring(err309) end


local ok310, err310 = pcall(function() -- v310 hotbar never blank
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SCS = game:GetService("StarterPlayer"):FindFirstChild("StarterCharacterScripts")
  local bp = SCS and SCS:FindFirstChild("BackpackUI")
  local src = bp and bp.Source or ""
  v.backpackUI = bp ~= nil and bp:IsA("LocalScript") and not bp.Disabled
  local n = 0
  for _ in string.gmatch(src, "\n\t%a+ = \"rbxassetid://%d+\",") do n += 1 end
  v.itemPics = n
  local items = SS:FindFirstChild("Items")
  local miss = {}
  if items then for _, t in items:GetChildren() do
    local id = t:GetAttribute("ItemId")
    if t:IsA("Tool") and (type(id) ~= "string" or not string.find(src, "\n\t" .. id .. " = \"rbxassetid://", 1, true)) then table.insert(miss, t.Name) end
  end end
  v.everyItemHasPicture = #miss == 0
  v.missing = miss
  v.lobbyPreload = string.find(src, 'sharedTable("SOPV310Preload")', 1, true) ~= nil
  v.crossfade = string.find(src, "local function setLayer2D(slot, a)", 1, true) ~= nil and string.find(src, "local STANDIN_MIN_S = 1.0", 1, true) ~= nil
  v.dupHold = string.find(src, "pendingDup[liveTool] = pendingDup[liveTool] or now", 1, true) ~= nil
  v.countNeedsPicture = string.find(src, "show = show and slotHasPicture(slot)", 1, true) ~= nil
  v.highlightSameUpdate = string.find(src, "if applyEquipped then applyEquipped(slot, slot._eqTool ~= tool) end", 1, true) ~= nil
  v.oldHudKept = string.find(src, "dropOldHuds() -- v310", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv310_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv309_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v310 = v
end)
if not ok310 then out.v310err = tostring(err310) end



local ok311, err311 = pcall(function() -- v311 audit fixes
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SG = game:GetService("StarterGui")
  local SP = game:GetService("StarterPlayer")
  local sc = SG:FindFirstChild("SOPClientScripts")
  local ru = sc and sc:FindFirstChild("RoundUILocalScript")
  local rs = ru and ru.Source or ""
  v.bannerOnPillar = string.find(rs, "showBanner(false) -- v311: already on your pillar", 1, true) ~= nil and string.find(rs, 'player:GetAttribute("InRound") == true and not fighting and bannerFrame.Visible then showBanner(false) end', 1, true) ~= nil
  v.suddenStingInRound = string.find(rs, "-- v311: the sting only for players in the round", 1, true) ~= nil
  v.floatingTextGone = sc ~= nil and sc:FindFirstChild("FloatingText") == nil
  v.screenTransitionGone = sc ~= nil and sc:FindFirstChild("ScreenTransition") == nil
  local fl = SP.StarterCharacterScripts:FindFirstChild("Flight")
  v.flightSeraphOnly = fl ~= nil and not fl.Disabled and string.find(fl.Source, 'LP:GetAttribute("CurrentKit") ~= "Seraph"', 1, true) ~= nil
  local ui = SG:FindFirstChild("UITextScaler"); local ts = ui and ui:FindFirstChild("TextScaler")
  v.textScalerQuiet = ts ~= nil and not ts.Disabled and string.find(ts.Source, "print(", 1, true) == nil
  local ip = sc and sc:FindFirstChild("ItemPickupEffects")
  v.pickupWaits = ip ~= nil and string.find(ip.Source, 'RS:WaitForChild("RoundUIEvent", 10)', 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv311_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  local liveLeft = {}
  for _, p in { {SG, "RollUI", "RollViewV36"}, {SG, "RollUI", "BuilderLegacy"}, {SG, "QuestsGUI", "BuilderLegacy"}, {SP.StarterPlayerScripts, nil, "CharacterHighlight"}, {sc, nil, "MobileControls"}, {game:GetService("ReplicatedStorage"), nil, "ThemeModule"}, {game:GetService("ReplicatedStorage"), nil, "KitAvatarRigger"} } do
    local par = p[2] and p[1]:FindFirstChild(p[2]) or p[1]
    if par and par:FindFirstChild(p[3]) then table.insert(liveLeft, p[3]) end
  end
  v.movedOut = #liveLeft == 0
  v.liveLeft = liveLeft
  v.olderKept = SS:FindFirstChild("SOPv310_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v311 = v
end)
if not ok311 then out.v311err = tostring(err311) end



local ok312, err312 = pcall(function() -- v312 quick hotbar + KillCam banner
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SP = game:GetService("StarterPlayer")
  local bp = SP.StarterCharacterScripts:FindFirstChild("BackpackUI")
  local b = bp and bp.Source or ""
  v.bpEnabled = bp ~= nil and not bp.Disabled
  v.picFail3s = string.find(b, "local PIC_FAIL_S = 3.0", 1, true) ~= nil
  v.pendingUntilPic = string.find(b, "slot._pending = true -- v312", 1, true) ~= nil
  v.swordFirst = string.find(b, "ContentProvider:PreloadAsync({ ITEM_PICS.Sword }, cb)", 1, true) ~= nil
  v.slamStay2D = string.find(b, "local STAY_2D = { SlamHammer = true }", 1, true) ~= nil
  v.slotsFollowTool = string.find(b, "-- v312: a slot follows its tool", 1, true) ~= nil
  v.tooltipFollowsPlace = string.find(b, "local hoveredSlot, hoverIdx = tooltipSlot, nil", 1, true) ~= nil
  local kc = SP.StarterPlayerScripts:FindFirstChild("KillCam")
  local k = kc and kc.Source or ""
  v.killcamEnabled = kc ~= nil and not kc.Disabled
  v.killcamWatchdog = string.find(k, "local bannerUntil = -1e9", 1, true) ~= nil
  v.killcamCountdown = string.find(k, "-- v312: ANY countdown hides it", 1, true) ~= nil
  local f = SS:FindFirstChild("SOPv312_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv311_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v312 = v
end)
if not ok312 then out.v312err = tostring(err312) end


local ok313, err313 = pcall(function() -- v313 calmer water (visual/audio only)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local SP = game:GetService("StarterPlayer")
  local sc = game:GetService("StarterGui"):FindFirstChild("SOPClientScripts")
  local wfx = SP.StarterPlayerScripts:FindFirstChild("WaterFX")
  local w = wfx and wfx.Source or ""
  v.wfxEnabled = wfx ~= nil and not wfx.Disabled
  v.waveCap = string.find(w, "local CALM_WAVE_SIZE, CALM_WAVE_SPEED = 0.22, 8", 1, true) ~= nil
  v.surge14 = string.find(w, "for k = 1, 14 do -- v313", 1, true) ~= nil
  local wsf = SP.StarterPlayerScripts:FindFirstChild("WaterSurfaceFX")
  v.surfaceCalm = wsf ~= nil and not wsf.Disabled and string.find(wsf.Source, "local RING_PERIOD = 4.6", 1, true) ~= nil
  local wre = sc and sc:FindFirstChild("WaterRisingEffects")
  v.riseSoft = wre ~= nil and string.find(wre.Source, "blur.Size = t * 1.5", 1, true) ~= nil and string.find(wre.Source, "EdgeOnly", 1, true) ~= nil
  local uw = sc and sc:FindFirstChild("UnderwaterEffect")
  v.underwater6 = uw ~= nil and string.find(uw.Source, "blur.Size = 6", 1, true) ~= nil
  local au = game:GetService("ReplicatedStorage"):FindFirstChild("SOPAudio")
  v.rumble03 = au ~= nil and string.find(au.Source, 'A.play("Rumble", { kind = "Round", vol = 0.3', 1, true) ~= nil
  local SSS = game:GetService("ServerScriptService")
  v.serverWaterThere = SSS:FindFirstChild("RoundSystem") ~= nil and SSS:FindFirstChild("WaterDeath") ~= nil and SSS:FindFirstChild("WaterImmune") ~= nil
  v.terrainServer = { workspace.Terrain.WaterWaveSize, workspace.Terrain.WaterWaveSpeed }
  local f = SS:FindFirstChild("SOPv313_Removed")
  v.flag = f ~= nil
  v.backups = f and #f:GetChildren() or 0
  v.olderKept = SS:FindFirstChild("SOPv312_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v313 = v
end)
if not ok313 then out.v313err = tostring(err313) end


local ok314, err314 = pcall(function() -- v314 ambient sea life (new client LocalScript)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local sps = game:GetService("StarterPlayer").StarterPlayerScripts
  local s = sps:FindFirstChild("SOPSeaLife")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.gulls = s ~= nil and string.find(s.Source, 'for i = 1, 3 do', 1, true) ~= nil
  v.fish = s ~= nil and string.find(s.Source, 'local function maybeLeap(now)', 1, true) ~= nil
  v.quietSplash = s ~= nil and string.find(s.Source, '{ sound = false, heavy = false }', 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv314_Removed") ~= nil
  v.v313kept = SS:FindFirstChild("SOPv313_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v314 = v
end)
if not ok314 then out.v314err = tostring(err314) end


local ok315, err315 = pcall(function() -- v315 rainbow after the flood (new client LocalScript)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local sps = game:GetService("StarterPlayer").StarterPlayerScripts
  local s = sps:FindFirstChild("SOPAfterFlood")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.bands = s ~= nil and string.find(s.Source, 'for i, col in ipairs(BANDS) do', 1, true) ~= nil
  v.onlyAfterFlood = s ~= nil and string.find(s.Source, 'if floodThisRound then show() end', 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv315_Removed") ~= nil
  v.sealifeKept = sps:FindFirstChild("SOPSeaLife") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v315 = v
end)
if not ok315 then out.v315err = tostring(err315) end


local ok316, err316 = pcall(function() -- v316 bag-full fix (BackpackUI 7 hotbar slots)
  local v = {}
  local SS = game:GetService("ServerStorage")
  local s = game:GetService("StarterPlayer").StarterCharacterScripts:FindFirstChild("BackpackUI")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.sevenSlots = s ~= nil and string.find(s.Source, 'MaxHotbarSlots = 7,', 1, true) ~= nil
  v.key7 = s ~= nil and string.find(s.Source, '[Enum.KeyCode.Seven] = 7', 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv316_Removed") ~= nil and SS.SOPv316_Removed:FindFirstChild("StarterPlayer.StarterCharacterScripts.BackpackUI") ~= nil
  local ic = game:GetService("ServerScriptService"):FindFirstChild("ItemCap")
  v.capStill6 = ic ~= nil and string.find(ic.Source, 'local ItemCap = { MAX = 6, TOAST_GAP = 15 }', 1, true) ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v316 = v
end)
if not ok316 then out.v316err = tostring(err316) end


local ok317, err317 = pcall(function() -- v317 cosmetic switches
  local v = {}
  local SS = game:GetService("ServerStorage")
  local RS = game:GetService("ReplicatedStorage")
  local t = game:GetService("ServerScriptService"):FindFirstChild("SOPCosmeticToggles")
  v.exists = t ~= nil and t:IsA("Script") and not t.Disabled
  v.attrs = RS:GetAttribute("SOP_CalmWater") == true and RS:GetAttribute("SOP_SeaLife") == true and RS:GetAttribute("SOP_AfterFlood") == true
  v.appliedAllOn = RS:GetAttribute("SOP_TogglesApplied") -- "all on" if the server ran it (a cloud exec server may not run place scripts)
  v.nothingParked = SS:FindFirstChild("SOPToggledOff") == nil
  local sps = game:GetService("StarterPlayer").StarterPlayerScripts
  v.cosmeticsEnabled = sps:FindFirstChild("SOPSeaLife") ~= nil and not sps.SOPSeaLife.Disabled and sps:FindFirstChild("SOPAfterFlood") ~= nil and not sps.SOPAfterFlood.Disabled
  v.flag = SS:FindFirstChild("SOPv317_Removed") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v317 = v
end)
if not ok317 then out.v317err = tostring(err317) end


local ok318, err318 = pcall(function() -- v318 phone cluster reserves the 7-slot hotbar
  local v = {}
  local SS = game:GetService("ServerStorage")
  local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SOPActionHUD")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.reserve7 = s ~= nil and string.find(s.Source, 'local HOTBAR_SLOTS, HOTBAR_SLOT, HOTBAR_PAD = 7, 76, 14', 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv318_Removed") ~= nil and SS.SOPv318_Removed:FindFirstChild("StarterPlayer.StarterPlayerScripts.SOPActionHUD") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v318 = v
end)
if not ok318 then out.v318err = tostring(err318) end


local ok319, err319 = pcall(function() -- v319 controller hints keep clear of the 7-slot hotbar
  local v = {}
  local SS = game:GetService("ServerStorage")
  local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("DeviceLayout")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.clear7 = s ~= nil and string.find(s.Source, 'local barLeft = vpX / 2 - (7 * 76 + 6 * 14) * hsc / 2', 1, true) ~= nil and string.find(s.Source, 'if room >= 190 then', 1, true) ~= nil
  v.flag = SS:FindFirstChild("SOPv319_Removed") ~= nil and SS.SOPv319_Removed:FindFirstChild("StarterPlayer.StarterPlayerScripts.DeviceLayout") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v319 = v
end)
if not ok319 then out.v319err = tostring(err319) end


local ok320, err320 = pcall(function() -- v320 rainbow faces the lobby view
  local v = {}
  local SS = game:GetService("ServerStorage")
  local s = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("SOPAfterFlood")
  v.exists = s ~= nil and s:IsA("LocalScript") and not s.Disabled
  v.lobbyView = s ~= nil and string.find(s.Source, 'local VIEW_DIST = 598', 1, true) ~= nil and string.find(s.Source, 'local SPAN = 736', 1, true) ~= nil
  local hub = workspace:FindFirstChild("LobbyHub"); local sp = hub and hub:FindFirstChild("LobbySpawn")
  v.spawnThere = sp ~= nil and sp:IsA("BasePart")
  v.flag = SS:FindFirstChild("SOPv320_Removed") ~= nil and SS.SOPv320_Removed:FindFirstChild("StarterPlayer.StarterPlayerScripts.SOPAfterFlood") ~= nil
  local LS = game:GetService("LogService"); local errs = 0; local el = {}
  for _, mm in LS:GetLogHistory() do if mm.messageType == Enum.MessageType.MessageError then errs += 1 table.insert(el, string.sub(mm.message, 1, 200)) end end
  v.logErrors = errs
  v.logErrorList = el
  out.v320 = v
end)
if not ok320 then out.v320err = tostring(err320) end

return HttpService:JSONEncode(out)
