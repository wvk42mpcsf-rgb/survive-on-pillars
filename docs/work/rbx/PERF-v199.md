# PERF v199 (worker ef0f378f, Oct 12 2026; Nguyen 4:50 PM "Yeah fix those both of them") - the two items PERF-v198 left open

## 1) Respawn hitch
Before: 26 LocalScripts sat loose in StarterGui. Roblox wipes PlayerGui on every respawn (RespawnTime 0.6 s, deaths constant) and
re-clones + re-runs them: 26 scripts / 144 KB of source rebuilt RoundUI, ControlSystem, overlays, re-walked every PlayerGui
descendant (FontEnforcer, UIPolishVide, SoundSystem click hooks) and re-skinned RoundUI (RoundUISkin/RoundPopupSkin) per death.
PlayerCard (32 KB) also re-ran: its script sets ResetOnSpawn=false on its copy but the StarterGui template said true.
After: all 26 live in StarterGui.SOPClientScripts (ScreenGui, ResetOnSpawn=false, PanelHudKeep, no visible children): cloned once at
the first spawn (same moment as before) and never re-run. PlayerCard template ResetOnSpawn=false. Only BlessingsGUI's panel
script (12.5 KB) still re-runs per respawn (it resets per life on purpose: a death closes the panel).
Per-script (work/items/v199/*.lua, apply_v199.luau):
- No change needed (dynamic player.Character lookups or already bind current + CharacterAdded): QuickEmotes, FloatingText,
  ItemPickupEffects, UnderwaterBubbles, DeathMarker, CelebrationParticles, ScreenTransition, ItemUsedEffects, FontEnforcer,
  UIPolishVide, HitMarker, UnderwaterEffect, RoundUILocalScript (its v80 memo carry-over is now simply not needed: popups persist).
- ControlSystem: binds each body/Backpack once (weak table) + player.ChildAdded(Backpack); a respawn closes the help panel and
  drops a held ITEM press (as the restart did). src synced to work/items/src; apply_items writes it into SOPClientScripts now.
- WeaponTrails: re-binds each new Backpack (it bound player.Backpack once per run). Dead char-ChildAdded hook removed.
- WaterSplashEffect: one Heartbeat watcher for the current body (old ones disconnected; would have piled up).
- CameraShake: CharacterAdded ends a shake. WaterRisingEffects: CharacterAdded resets tint/blur/red flash instantly (= fresh copy).
  PillarCrumbling: CharacterAdded stops the local jitter (= fresh copy).
- SoundSystem: SoundManager parks its SFX/Music folders loose in PlayerGui, which a respawn WIPES (the restart used to rebuild
  them; without this fix music + SFX would die after the first death). Folders moved into ScreenGui SOPAudio (RoS=false,
  PanelHudKeep). A respawn still switches to the lobby track (playMusic Lobby 0.3 s).
- DamageNumbers, DamageShake, CombatFXLocalScript, LowHealthWarning: Disabled. They only hooked CharacterAdded from a script that
  started after the character existed, so they never fired (NIGHT-SHIFT-OCT11 kept them off on purpose). Run-once would have
  switched them ON (new effects); kept off so the game looks identical. MobileControls / BarrierAlert stay disabled.
Numbers (emulator, harness_v199_respawn.luau; desktop CPU, not an iPad): StarterGui scripts run per respawn 26 -> 1, source re-run
per respawn 144 KB -> 12.5 KB, emulated StarterGui reset+rerun ~300 ms -> ~105 ms (the rest is BlessingsView + emulator clone cost),
CharacterAdded handlers no longer grow by 12 per death, Heartbeat watchers constant. First join unchanged (60 vs 64 scripts, ~1 s).

## 2) Rising water
Before: RoundSystem.fillWaterTo filled a 724 x 724 x 4 terrain slab per 4-stud step (49 steps over 120 s to y 192): 32,761 voxels
per step (1.61 M per rise, 1.61 M air at the clear), every device re-meshing the whole slab each step.
After: terrain water fills 480 x 480 centred on (200, 0) (outer pillars end 195 studs out; terrain to 240): 14,400 voxels per
step (-56%; 0.71 M per rise + 0.71 M at the clear). Out to the SAME 724 x 724 edge, 4 anchored parts (Workspace.Arena
RisingWaterRing; SmoothPlastic, Terrain.WaterColor, Transparency 0.2, Reflectance 0.25; no collide/touch/query/shadow) whose tops
step with the terrain top at the same moment, bottom tucked 2 studs under the sea. Removed at the round-end clear.
Drown check, kill plane, WaterLevel %, timing (smoothstep 120 s), maxWaterY 195: untouched. Bots/ItemHandler only read Models in
Arena, so the parts are invisible to them. Live server timing (smoke): 0.92 ms -> 0.38 ms per layer FillBlock.
Look: identical inside 240 studs of the centre (everything around the pillars). The outer ring is flat part water (no terrain
waves/shimmer, and no native underwater look if a camera dips into it out there). Diagram files/game/water-v199.png.
harness_v199_water.luau runs the real old/new blocks: same 49 steps, same final top, ring covers exactly 724^2 - 480^2.

## Tests
harness_v96 / v194_aim / v196_touch ALL PASS; v191/v192 tooltip 23/23 (their 311 item count was stale since v197 -> >= 311);
v193 timer 60/0; v195 lobbyhud 6/0; v195 ipad boot: same 19 emulator-only errors as v198; harness_v199_respawn strict ALL PASS;
harness_v199_water ALL PASS; cc fails 12 (baseline). Live smoke live-tests/v199_smoke.luau: logErrors 0, reqFails 0, itemN 326.
## Needs a real iPad
Respawn hitch feel, music/SFX after dying, ITEM button after respawn, and how the outer water ring looks next to the terrain water.
