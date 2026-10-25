# BUILDERMAN - TDS-style avatar (overnight Oct 21, 2026) - v384 CANDIDATE, NOT PUBLISHED

Third easy blessing (blocky worker look = clean bevelled R6 pieces). Made from his concept (files/game/avatars3d/builderman/concept.png),
every piece hand-modelled in Blender.

## What is here
- `builderman-tds.blend` (6 parts: Head incl. hard hat, Torso, LeftArm, RightArm, LeftLeg, RightLeg), `export/` (fbx, textures, asset ids).
- `renders/` front, 3/4, back, side, face + `builderman-vs-concept.jpg`; `builderman-tds-anims.mp4`; `builderman-anim-sheet.jpg`.
- `surviveonpillars-TEST-v384-candidate.rbxl` = v383 candidate (Phantom + Hot Potato) + Builderman. NOT published.

## The build
- Head: rounded block head, friendly black eyes, thick brows, big open grin; full brown beard (painted around the mouth + a 3D jaw/chin shell),
  mustache, sideburns, brown hair under the hat; yellow hard hat (dome, brim with a longer front bill, centre ridge, front badge).
- Torso: grey tee, orange hi-vis vest (open front with zips, reflective silver stripes front and back, shoulder straps), brown tool belt with
  silver buckle, hammer in a pouch on his right, tape measure + wrench pouch on his left.
- Arms: grey sleeves, bare forearms, tan suede work gloves with cuffs and a thumb.  Legs: blue denim with stitched seams + cuffs, brown work boots.
- Tri counts: Head 4828, Torso 3424, LeftArm 1184, RightArm 1184, LeftLeg 1028, RightLeg 1028.

## Animations (his own)
- Idle - hands on hips, chest out, proud nod.  Idle - wipes his brow, then straightens the hard hat with both hands.  Idle - big stretch + shoulder roll.
- Walk - confident stride.  Sprint - hustle with one hand holding his hat on.  Jump, Fall (balancing, hat held), heavy Land, Land-while-moving.
- Fortify blessing: crouch + right-foot stomp, arms slam into a block, then thrown out braced while the shield holds. Plays when the server's
  Fortify shield (ForceField "SOPShield" with SOPShieldTimed) appears on him.
- Body copies (torso/head, Action2) so held items never freeze him.

## v384 candidate (vs v383) - NOT PUBLISHED
- Adds ServerStorage.KitRigs.Builderman. Humanoid on the JumpHeight path like a normal body, so his jump/speed are what he has today.
- Smoke test (`w/smoke_v384.luau`): 213 pass / 0 fail (joints, positions, textures, flags, all 3 new-style Animates compile, no Phantom/Hot Potato
  ids in his Animate, every script outside the new rig identical to v383, locked scripts identical to v381, census exact).
- Asset ids: model 130102555570511; textures Head 100960137347085, Torso 110845959800202, LeftArm 77032028215075, RightArm 106287228364691, LeftLeg 75467655945686, RightLeg 71977327026321;
  animations BmIdle 124734280051199, BmIdleHat 115100289400614, BmIdleStretch 77685681958152, BmWalk 95451709117733, BmRun 104904618201391, BmJump 91225341476891, BmFall 97157082535741, BmLand 116548220963301, BmLandMove 106550847542524, BmFortify 121437728185938, BmBodyWalk 137220982231515, BmBodyRun 117478734403780, BmBodyIdle 77881932517394. All Approved.

## Honest - what is still off vs the concept
- His beard is neater/smaller than the concept's bushy one, and the grin is a little smaller.
- R6 has no elbows, so "hands on hips" and the Fortify "flex" are arm angles, not bent arms.
- A Bubble item (also a timed SOPShield) would make him do the brace too - harmless, looks like bracing for the bubble.
- Not tested live (needs a publish).
