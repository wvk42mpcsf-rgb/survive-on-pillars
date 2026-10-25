# GitHub / web ideas to make SOP itself better — Oct 20, 2026 (research pass 2)

Scope: open-source things that improve the GAME (feel, VFX, animation, combat, UI, sound, structure) — testing tools are in tooling-research-oct20.md.
Method: every GitHub link below was fetched (repo page HTTP 200) and its LICENSE file read raw on Oct 20 ~22:10Z. Stars not shown (GitHub API was rate-limited from this box). "UNVERIFIED" = claim not checked by reading code.
Licence rule: MIT / Apache / CC0 / BSD only. Excluded for licence: anything GPL, MPL, custom, or with no LICENSE file (listed at the bottom so nobody re-adds them).

What SOP ALREADY HAS (from SOP-TEST-CHANGELOG — so these are NOT gaps): hit-stop per item weight (ItemFeel), FOV punch + slow-mo on the final elimination, centre popups with stamp/shake, kill feed, kill cam, spectate film strip, WinScreenV2, footsteps (stone/wood), victory music, landing squash on some anims, weapon trails, item aura particles, calm-water rework (v313; water is LOCKED and he said it was "too much").
Real gaps found: NO ragdoll anywhere; no server-side remote/rate checks mentioned (0 hits for sanity/validate); no spring-physics UI motion lib; music doesn't build with the water; weekly/daily leaderboards absent (lobby has 3 all-time boards).

How anything here gets in WITHOUT Studio: every pick is plain Luau ModuleScripts. Lune can create ModuleScript/Script instances and set .Source from the raw GitHub files, then our normal gate → publish. Gotchas: (1) Wally-style packages `require` siblings (e.g. Packages.Signal) — copy the deps too and rewrite require paths; (2) Rojo `default.project.json` tells you where each folder goes; (3) keep each library in ReplicatedStorage.SOPLibs.<Name> with its LICENSE text in a StringValue (MIT requires keeping the notice).

## RANKED TOP 10 (payoff for SOP ÷ effort)

1. RAGDOLL ON KNOCK-OFF — LeoStormer/ragdoll-system
   https://github.com/LeoStormer/ragdoll-system — MIT. Works out of the box for R6 + R15 players; NPCs get it by adding the CollectionService tag "Ragdoll" (our bots). Deps: sleitnick Signal + Trove (both MIT, small).
   SOP payoff: getting smacked off a pillar currently = character flies stiff. A 0.5–1.0 s ragdoll during big knockbacks (Slam Hammer, Tank belly flop, Thunder Bat) and on the fall into water makes every hit look like it LANDED. Biggest "feels like a real game" upgrade on this list.
   Effort: medium (~1 h). Drop in via Lune; trigger from the knockback code path (ItemHandler/KitAbilityHandler — not on the locked list; WaterDeath IS locked so trigger before, not inside it). Must test with blessing morphs (custom R6 meshes) — UNVERIFIED that morph parts follow the ragdoll sockets. Alt: Quenty/NevermoreEngine src/ragdoll (MIT, but pulls the whole Nevermore loader — heavier). Brawldude2/RagdollService (MIT, R6/R15) README empty — UNVERIFIED API.

2. SPRING MOTION EVERYWHERE — Fraktality/spr
   https://github.com/Fraktality/spr — MIT. ONE file (spr.lua). `spr.target(obj, damping, frequency, {Position=..., Size=...})` on any property.
   SOP payoff: hotbar slot bounce on pickup, item receive card overshoot, cash counter pop, blessing panel open, held-item sway, pillar wobble when hit. Replaces linear TweenService feel with springy, interruptible motion (re-targeting mid-animation never snaps).
   Effort: low (15 min to add; each use is 1 line). Alt: littensy/ripple (MIT, motion lib) or michaeldougal/AnimNation (MIT, springs+tweens+splines).

3. CC0 SOUND + THE "AUDIO SPRITE" TRICK — Kenney audio packs
   https://kenney.nl/assets/impact-sounds , https://kenney.nl/assets/interface-sounds , https://kenney.nl/assets/digital-audio — pages state CC0 (checked). Also https://opengameart.org/content/cc0-sound-effects (CC0). Freesound has a CC0 filter (per-file licence; check each).
   KEY FACT (Roblox creator-docs, read today): Open Cloud audio uploads (mp3/ogg/wav/flac, ≤7 min) are capped at 10 uploads/month without ID verification (100 with). Trick: pack 20–40 short SFX into ONE ogg with silence gaps and play slices with Sound.PlaybackRegionsEnabled + PlaybackRegion — one upload = a whole item/blessing sound kit.
   SOP payoff: distinct hit/pickup/ability/UI sounds per item and blessing (right now many share Roblox library sounds), consistent loudness.
   Effort: low–medium (ffmpeg on our box builds the sheet + a Luau table of offsets; we already have SoundManager).

4. CC0 PARTICLE TEXTURES FOR VFX — Kenney Particle Pack + Smoke Particles
   https://kenney.nl/assets/particle-pack , https://kenney.nl/assets/smoke-particles — CC0 (checked). ~80 + ~100 PNG sprites (flares, sparks, smoke puffs, magic, stars, circles).
   SOP payoff: proper textures for splashes, explosion puffs, per-blessing auras (Seraph glow, Phantom wisps, Tank dust ring on belly flop, Kangaroo landing dust), item pickups. We've been bitten twice by "texture id was a PLACE id" (WaterFX spray, WeaponTrails) — our own uploaded images end that.
   Effort: low. Upload PNGs as Decal/Image via Open Cloud (we already upload meshes/images), swap Texture on existing ParticleEmitters outside locked scripts.

5. LIGHTNING / ENERGY EFFECTS — SamyBlue/Lightning-Beams
   https://github.com/SamyBlue/Lightning-Beams — MIT. Layered Perlin-noise lightning, along Bezier curves, colour sequences, "Sparks" + "Explosion" sub-modules, can travel like a projectile.
   SOP payoff: Thunder Bat chain lightning (currently "lightning + shockwave ring + chain"), Seraph aura crackle, Freeze Ray beam, Swap Blaster zap, any "charged" ability. Looks far more premium than a straight Beam.
   Effort: low–medium (client-only module; fire it from the existing effect remotes). Alt: evaera/EvLightning (MIT, older).

6. BLENDER R6 ANIMATION SKILL (for us) — dillydog580/animate-roblox-characters
   https://github.com/dillydog580/animate-roblox-characters — MIT. An agent skill that builds stylized R6/R15 animations in Blender on an authentic Roblox rig: pose planning, keyframes, graph-editor polish, foot-lock + loop checks, .rbxanim/FBX export, rendered GIF preview.
   SOP payoff: better per-blessing anims (Kangaroo hop/landing squash, Tank belly-flop wind-up, Swimmer stroke, Seraph hover) with built-in foot-lock/loop audits — exactly the checks our anim lane does by hand.
   Effort: medium. It expects Blender 4.5 + a Blender MCP server; we run Blender 4.2.3 headless (`-b --python`), so we'd port its checklists/scripts rather than install it as-is (UNVERIFIED how much is MCP-only). Read-only use of its method is free today.

7. CAMERA SHAKE ON IMPACTS — Sleitnick/RbxCameraShaker (or RbxUtil "Shake")
   https://github.com/Sleitnick/RbxCameraShaker — MIT (port of Unity's EZ Camera Shake, presets: Bump, Explosion, Earthquake...). https://github.com/Sleitnick/RbxUtil — MIT, its Shake module is the newer version (docs: sleitnick.github.io/RbxUtil/api/Shake).
   SOP payoff: short distance-scaled shake when a Tank belly flop / Slam Hammer / explosion lands near you, a low rumble while pillars crumble. We have UI-popup shake + FOV punch, but (as far as the changelog shows) no world-impact camera shake. Respect the existing Reduced Motion setting.
   Effort: low (client module, ~30 min).

8. WEEKLY / DAILY GLOBAL LEADERBOARDS — arxk/Leaderboard
   https://github.com/arxkdev/Leaderboard (redirects to arxk/Leaderboard) — MIT. All-time / monthly / weekly / daily boards via OrderedDataStores, handles the rollover + sharding.
   SOP payoff: "Top Wins THIS WEEK" resets so new players can actually reach the board — a reason to come back without a daily reward (he rejected daily roll / earnable potions; this is neither). Lobby already has 3 boards to restyle.
   Effort: medium. Uses its OWN OrderedDataStores — never touches DataSaveCore/DataManager (locked). Needs a hook where a win/knock-off is counted (read-only from round events).

9. SERVER-SIDE ANTI-EXPLOIT BASICS — guide + remote wrapper
   https://github.com/0xmortuex/roblox-anticheat-the-hard-way — MIT, line-by-line guide to a server-side anticheat. https://github.com/littensy/remo — MIT remote library (typed remotes, easier to validate). https://github.com/onefishit/anticheat-luau — MIT (UNVERIFIED quality).
   SOP payoff: server checks on item-use remotes (does the player hold that item, cooldown, distance to target), per-remote rate limits, sane-speed/teleport checks. We already had one client-trust exploit (LikeForReward). Protects the round result + bots from exploiters once the game is public.
   Effort: medium, and RISKY: movement checks must whitelist blessing moves (Kangaroo super jump, Seraph fly, Phantom, Swimmer) and item launches (Launch Pad, Comet Gauntlet, Gust Fan) or real players get flagged. Start with remote validation + rate limits only (no movement kicks). Never touch Shop/purchase logic.

10. MELEE HITBOX THAT MATCHES THE SWING — TeamSwordphin/ShapecastHitbox or RedTrioVirus/HitboxClass
   https://github.com/TeamSwordphin/ShapecastHitbox — MIT, successor to RaycastHitbox (README install section says "To do"; no deps). https://github.com/RedTrioVirus/HitboxClass — MIT, OOP hitboxes with client-side option + velocity prediction (needs Signal). Old: Swordphin/raycastHitboxRbxl (MIT, deprecated by its author).
   SOP payoff: Sword / Slam Hammer / Wind Sword / Cyclone Machete hits follow the actual blade path; fewer "that should've hit" moments on laggy phones.
   Effort: high-ish. It changes hit detection = gameplay feel; needs bot retuning + full item gate. Do after 1–8.

## OTHER VERIFIED OPTIONS (worth knowing, lower priority)
- Roblox official TEMPLATES (creator-docs, CC-BY docs / code MIT via LICENSE-CODE): https://github.com/Roblox/creator-docs/blob/main/content/en-us/resources/templates.md — Platformer template (double jump, dash, roll, long jump, moving platforms; placeId 18636963376) = reference for Kangaroo/Swimmer movement feel; Laser Tag template (simple extensible round system; placeId 17823019220) = reference for round flow. They're uncopylocked Roblox places, not GitHub code: opening them needs Studio (Nguyen could), or an authenticated asset download from our box — UNVERIFIED that our Open Cloud key can fetch another universe's place.
- EgoMoose/raycast-helper — MIT, ray + shape casts with complex filtering (useful helper if we write our own hitbox/aim).
- 1ForeverHD/ZonePlus — MIT, enter/leave zones (lobby areas, "danger zone" near the rising water line for a warning vignette — trigger only, not touching WaterDeath).
- Bytebit-Org/roblox-TouchScreenJoysticks — MIT, multiple custom touch joysticks/buttons; we already have tested touch layouts, so only if he wants a second joystick (e.g. aim stick on phone).
- rduoDevs/CameraService — MIT, custom camera modes (shoulder, top-down, cinematic). We have kill cam + spectate; could power an intermission "fly-over of the arena" shot.
- EgoMoose/patch-roblox-cameramodule — MIT, exposes the default camera module API at runtime (handy for camera shake/offset without replacing the whole camera).
- IITPP-Roblox/LocalTween — MIT, server asks clients to tween (smooth pillar/platform motion without server-tween stutter).
- EgoMoose/tween-promise — MIT, chain tweens without callback mess.
- tiagoodevs/roblox-musicloader — MIT, simple music loader. Better idea, our own: 2–3 music layers (calm / rising / sudden death) crossfaded by water height + players left. Needs ≤3 audio uploads (see the 10/month cap). CC0 music: OpenGameArt CC0 tag.
- dphfox/Fusion + loneka/onyx-ui (MIT) / Roblox/signals (MIT) — declarative UI. Don't migrate mid-project; our GUI is hand-built and tested on 8 devices.
- Quenty/NevermoreEngine — MIT, huge (src/ragdoll, src/spring, src/ik exist). Great reference code; too heavy to adopt wholesale.
- evaera/Aurora — MIT but DEPRECATED; status-effect ("aura") stacking design is a good reference for blessing buffs/debuffs (freeze, slow, shield).
- RAMPAGELLC/ProceduralAnimator — MIT, animates model build/explode effects (pillar crumble / items shattering). README calls itself "crappy" — reference only.
- ffrostfall/optimized-gerstner-waves — MIT, multithreaded Gerstner wave math. PARKED: water scripts are locked and he asked for calmer water (v313).
- Mqxsyy/Lumina — MIT node-based particle system; author says "heavily work in progress, not for production". Skip.
- TemujinCalidius/SurvivorCore — MIT survival framework (hunger/crafting type, pre-release v0.10). Different genre; skip.
- Roblox/Old-Open-Source-Levels — MIT, 2007–2008 classic places (Rocket Fight, Castle Warfare…). Nostalgia, not polish reference.
- Curated lists to mine later: https://github.com/awesome-roblox/awesome-roblox (CC0), https://github.com/loominatrx/useful-roblox-resources (no licence file; it's a list, links only).

## IDEAS THAT NEED NO LIBRARY (from what these repos do)
- Hit-confirm "knock power" pop: SOP is knockback, not HP, so classic damage numbers don't fit — a small "+24" push number or a white flash + spring scale on the victim does the same job.
- Water-line warning: as water nears your pillar top, edge vignette + heartbeat SFX (client-only, reads water height; no locked script changed).
- Intermission arena fly-over with a spring camera (CameraService or 30 lines of our own).
- Landing dust + spring squash on EVERY blessing landing (Kenney smoke sprites + spr), not just Kangaroo.

## EXCLUDED FOR LICENCE (don't re-add)
- MaximumADHD/Character-Realism and fewkz/character-realism — MPL-2.0 (head-look + material footsteps; we have footsteps anyway).
- Steadyon/TweenServiceV2 — GPL. Staticaliza/Staticaliza-Blender-Animation-Tools — GPL.
- 1ForeverHD/TopbarPlus — custom licence (attribution required); not MIT.
- No LICENSE file (all-rights-reserved by default): DentyTxR/HitMarkers (damage numbers), KomponentAB/stepFX, omrezkeypie/JellyMesh (soft-body mesh), MonzterDev/Roblox-Game-Template, Dekkonot/crossroads-rojo, sorrelhub/shprotect-ac, TaseenA09/Dynamic-Walk-Animations (R6 footing), Ethan76167/fe2-timelines (Flood Escape 2 — closest genre, but no licence), QwinkleTee/Qwinkles-Particles-2 (plugin binaries).
- Sonniss GDC bundles — royalty-free licence, not CC0 (fine legally for games, but outside the rule given).
- Not found: EtiTheSpirit/FastCastRedux (404 today; FastCast lives on via devforum/FastCast2 — not checked).
