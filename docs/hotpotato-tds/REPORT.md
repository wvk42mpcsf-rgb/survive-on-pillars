# HOT POTATO - TDS-style avatar (overnight Oct 21, 2026) - v383 CANDIDATE, NOT PUBLISHED

Picked as the next "easy blessing" after Phantom: simple bold shapes (potato head, hoodie, mitts, shorts, sneakers) that suit hand-built R6 pieces.
Made from his concept picture (files/game/avatars3d/hot_potato/concept.png), every piece hand-modelled in Blender (no image-to-3D, no catalog items).

## What is here
- `hotpotato-tds.blend` - full build (7 parts: Head, Fuse, Torso, LeftArm, RightArm, LeftLeg, RightLeg).
- `export/hotpotato-tds.fbx`, `export/tex_<part>.png`, `export/roblox-asset-ids.json`.
- `renders/` - front, 3/4, back, side, face (hi-res) + `hotpotato-vs-concept.jpg`.
- `hotpotato-tds-anims.mp4` (every animation, labelled) + `hotpotato-anim-sheet.jpg`.
- `surviveonpillars-TEST-v383-candidate.rbxl` = v382 candidate (Phantom) + Hot Potato. NOT published.

## The build
- Head: lumpy potato (bigger at the bottom, potato "eyes" and soot), split open at the top with fluffy mash + a melting butter pat;
  worried face - big brown eyes, worried brows, gritted-teeth grimace, sweat drops, soot smudges (baked on a 2x front UV island).
- Fuse: twisted two-tone rope from the top of his head with a chunky spark star - its own part on a new Motor6D "Fuse" so it wiggles.
- Hoodie: orange with flames licking up from the hem and cuffs (red/orange/yellow), soot spots, kangaroo pocket, big flame emblem,
  rib hem, collar, hood lying behind the neck, drawstrings with aglets.
- Arms: flame sleeves, puffy quilted red oven mitts with a thumb, dark cuffs and hanging loops.
- Legs: charcoal cargo shorts with pockets, potato shins, red sneakers with white toe caps, soles, laces and heel tabs.
- Tri counts: Head 8020, Fuse 2228, Torso 2184, LeftArm 1680, RightArm 1680, LeftLeg 1832, RightLeg 1832.

## Animations (his own, R6 joints + the Fuse joint)
- Idle - nervous: bounces on his toes, mitts up by his chest, darting glances left/right (snappy with overshoot), the fuse never stops wiggling.
- Idle - hot hands: flaps his mitts like they are burning, then blows on them.
- Idle - the fuse is lit!: startle hop, looks up, frantically pats the fuse, sags with relief.
- Walk - hurried waddle (elbows out, bob, side sway).  Sprint - panicked "AAAH" dash, mitts flailing over his head, fuse streaming.
- Jump (spring up, arms up), Fall (arms windmilling, legs kicking), Land (squash + fuse whip), Land-while-moving (upper body).
- Heat Wave blessing: coils up hugging the heat in (shaking), then BURSTS - arms flung wide, head back, a hop, fuse whips - and settles.
  It plays when the server's Heat Wave cast effect appears under him (same "AbilityFX part near the caster" trick SOPKitSoundFeel uses).
- Body copies (torso/head/fuse, Action2) so held items never freeze him.

## v383 candidate (vs v382) - NOT PUBLISHED
- Adds ServerStorage.KitRigs["Hot Potato"] (KitMorph already morphs any kit that has a rig). Nothing else changes.
- His Humanoid uses the same JumpHeight path as a normal body (like the Phantom rig), so KitManager gives him the same jump he has today
  (a JumpPower rig like Tank's would have lowered it). Speed, Heat Wave numbers, hitboxes: unchanged.
- Smoke test (`w/smoke_v383.luau`): 211 pass / 0 fail - all joints resolve, skins where the build put them facing front, textures/meshes,
  physics flags, both Animates compile, 13 new ids in and no Phantom ids, every script outside the new rig identical to v382, locked scripts
  identical to v381, instance census = exactly the new rig + the undo note.
- Asset ids: model 131137980947355; textures Head 132823927361901, Fuse 129136965611106, Torso 93947764093882, LeftArm 106466712224042, RightArm 102581311220029, LeftLeg 77271299387965, RightLeg 101680628384633;
  animations HpIdle 104936529461301, HpIdleHot 133278963336406, HpIdleFuse 133330854143413, HpWalk 114740746919165, HpRun 108969374173352, HpJump 129244818983308, HpFall 72146651993497, HpLand 90230794764840, HpLandMove 78059427557277, HpHeatWave 115422381299948, HpBodyWalk 107508744928694, HpBodyRun 92465495531474, HpBodyIdle 91330836397257. All Approved.

## Honest - what is still off vs the concept
- The concept's head is a bit taller/rounder and the mash on top spills over more; mine is neater.
- Flames: the concept has a few big flame shapes; mine are a repeating flame band (reads as fire, but less hand-drawn).
- Shins are plain potato blocks; the concept's legs are a little longer (R6 legs are fixed).
- The Heat Wave burst is triggered from the cast effect, so on a laggy server it can start a split second after the knockback.
- Not tested live (needs a publish). Check first in Play: equip Hot Potato, use Heat Wave, watch the fuse joint.
