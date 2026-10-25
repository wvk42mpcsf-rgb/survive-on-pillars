# INFINITY - TDS-style avatar (overnight Oct 21, 2026) - v385 CANDIDATE, NOT PUBLISHED

Built by the overnight workers (model + animations by worker ae454cc1, textures/stack/renders finished by worker e3733321), same method as Phantom:
hand-modelled bevelled R6 blocks in Blender from his concept (files/game/avatars3d/infinity/concept.png), one baked texture per part.

## Files to look at
- renders/infinity-vs-concept.jpg - concept vs front / 3/4 / back
- renders/infinity-front.png, infinity-q34.png, infinity-back.png, infinity-side.png, infinity-face.png (hi-res)
- infinity-tds-anims.mp4 - every animation in order with labels; infinity-anim-sheet.jpg - key poses
- infinity-tds.blend, export/ (fbx, tex_*.png, roblox-asset-ids.json)
- surviveonpillars-TEST-v385-candidate.rbxl - v384 (Phantom v2 + Hot Potato + Builderman) + Infinity. NOT published.

## The look
Galaxy-suit hero: white helmet with a dark visor and a glowing infinity sign, ear pods, swept fins, crest; galaxy suit (purple nebula + stars)
with neon-violet glow lines and a glowing infinity emblem, white collar yoke and hip plates; big white shoulder pads, white cuffs, dark hands;
galaxy legs with glow lines, knee guards, white boots. Polish this run: brighter neon glow lines + soft glow halo, stars on the galaxy cloth.

## Animations (unique to him, R6 joints)
Power-stance idle (cosmic charge pulse, head scanning), conjures and crushes an orb, power check (looks at his hand, makes a fist),
armoured stride, superhero dash, fist-up launch jump, fall, superhero landing, land-while-moving, and the VOID PULL blessing animation
(reach out, grab, yank it back with a twist) - plays when the server's Void Pull cast effect appears on him. Body copies for held items.

## v385 candidate (vs v384) - NOT PUBLISHED
- Adds ServerStorage.KitRigs.Infinity (hidden R6 boxes, same Humanoid/JumpHeight path as the other kit rigs, so his speed/jump/Void Pull are unchanged).
- Smoke test smoke_v385.luau: 227 pass / 0 fail (every joint resolves, skins placed + facing front, ids in, no other script changed vs v384,
  locked scripts byte-identical to v381).
- Asset ids (all Approved): model 90099910466848; textures Head 129495114277419, Torso 138294605556599, LeftArm 139585803145494, RightArm 100813385427118, LeftLeg 87462988029279, RightLeg 135597448361200; animations InIdle 118083339176491, InIdleOrb 134241357210847, InIdleHand 102645929167970, InWalk 99773431695934, InRun 136467642664174, InJump 104976207080306, InFall 86768305952822, InLand 97981623946395, InLandMove 85752536712716, InVoidPull 89127978971562, InBodyWalk 71393021952513, InBodyRun 134392591128194, InBodyIdle 90640577439963.
- Tri counts: Head 3968, Torso 2568, LeftArm 1148, RightArm 1148, LeftLeg 1104, RightLeg 1104.

## Honest - what is still off vs the concept
- The concept's galaxy is a bluer, brighter spiral nebula; mine is a purple cloudy nebula with stars.
- The glow lines are baked colour (Roblox meshes don't glow), so they read as bright violet, not light-emitting.
- Visor sign is pink/white on dark, less glowing than the concept's.
- Not play-tested in a live server (needs a publish). First check in Play: equip Infinity, cast Void Pull, watch the pull animation.
