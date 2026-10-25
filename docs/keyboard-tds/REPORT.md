# KEYBOARD WARRIOR - TDS-style avatar (overnight Oct 21, 2026, worker e3733321) - v386 CANDIDATE, NOT PUBLISHED

Hand-modelled bevelled R6 blocks in Blender (same method as Phantom/Builderman: traced R6 boxes, everything Ctrl+B-style bevelled,
details as proud extruded slabs, mirrored arms/legs, one baked texture per part), from his concept (files/game/avatars3d/keyboard_warrior/concept.png).

## Files to look at
- renders/keyboardwarrior-vs-concept.jpg - concept vs front / 3/4 / back
- renders/keyboardwarrior-front.png, -q34.png, -back.png, -side.png, -face.png (hi-res)
- keyboardwarrior-tds-anims.mp4 - every animation in order with labels; keyboardwarrior-anim-sheet.jpg - key poses
- keyboardwarrior-tds.blend, export/ (fbx, tex_*.png, roblox-asset-ids.json)
- surviveonpillars-TEST-v386-candidate.rbxl - v385 + Keyboard Warrior. NOT published.

## The look
Spiky black hair with neon-green tips (18 modelled spikes + 6 bangs), determined green anime eyes, angry brows, big grin; black gaming headset
with neon ear rings and a mic boom; black hoodie with neon-green circuit lines, hood, drawstrings with neon tips, kangaroo pocket, diagonal chest
strap with a buckle; a big mechanical keyboard slung on his back (40+ keycaps, glowing neon underlight, a few neon keys), poking up over his
left shoulder; circuit sleeves with neon cuffs, fingerless gloves with neon knuckles; circuit cargo pants with pockets; black sneakers with neon soles.

## Animations (all unique to him - none shared with the other blessings; R6 joints, KeyframeSequences, 20 fps keys)
- Idle - bouncing on his toes to the beat in his headset, head bob.
- Idle - air-typing furiously, then winds up and SLAMS the ENTER key.
- Idle - presses the headset to his ear, nods along, fist pump.
- Walk - loose swagger with a shoulder roll.  Sprint - "speed-typer": leans in and keeps typing on the go.
- Jump - tucked 360 spin.  Fall - still typing on the way down.  Land - skids in, arms flung out for balance, wobbles.  Land-while-moving.
- AIR-TYPE (his blessing): hops, both fists come down on a giant ENTER key, then steps out typing. Plays when his air-walk switches on
  (the AirWalk server script sets the player attribute AirWalking = true; the Animate only listens - nothing gameplay-side changed).
- Body copies (no arms) so held items never freeze him.

## v386 candidate (vs v385) - NOT PUBLISHED
- Adds ServerStorage.KitRigs["Keyboard Warrior"] (hidden R6 boxes, same Humanoid/JumpHeight path as the other kit rigs: his speed, jump and air-walk are unchanged).
- Smoke test smoke_v386.luau: 242 pass / 0 fail (joints resolve, skins placed + facing front, 13 ids in, every Animate compiles, no other script
  changed vs v385, locked scripts byte-identical to v381).
- Asset ids (all Approved): model 112984944428766; textures Head 111088454946858, Torso 140230214758413, LeftArm 89765373770341, RightArm 105668597432769, LeftLeg 109645511509436, RightLeg 140221888284504; animations KwIdle 72236230401009, KwIdleType 106615314458170, KwIdleHeadset 129879958568706, KwWalk 131660098870981, KwFall 124327079510491, KwLandMove 87173279930348, KwAirType 98061406455575, KwBodyWalk 124521582436160, KwBodyIdle 86036983629238, KwJump 112663088296377, KwLand 131572372221092, KwBodyRun 139577909548239, KwRun 85903849712277.
- Tri counts: Head 4340, Torso 6464, LeftArm 1056, RightArm 1056, LeftLeg 1116, RightLeg 1116.

## Honest - what is still off vs the concept
- The concept shows the keyboard big over his shoulder from the front; mine sits diagonally on his back and only the top corner shows over the shoulder
  (kept clear of the head so it never clips when he looks around).
- His gloves are fingerless with skin fingers (concept: darker full gloves).
- Circuit lines are baked colour (Roblox meshes don't glow).
- Not play-tested in a live server (needs a publish). First check in Play: equip Keyboard Warrior, fall off a pillar so air-walk switches on, watch the air-type burst.
