# FLASH - TDS-style avatar (overnight Oct 21, 2026, worker e3733321) - v387 CANDIDATE, NOT PUBLISHED

Hand-modelled bevelled R6 blocks in Blender (same method as Phantom / Builderman / Keyboard Warrior), from her concept (files/game/avatars3d/flash/concept.png).

## Files to look at
- renders/flash-vs-concept.jpg - concept vs front / 3/4 / back
- renders/flash-front.png, -q34.png, -back.png, -side.png, -face.png (hi-res)
- flash-tds-anims.mp4 - every animation in order with labels; flash-anim-sheet.jpg - key poses
- flash-tds.blend, export/ (fbx, tex_*.png, roblox-asset-ids.json)
- surviveonpillars-TEST-v387-candidate.rbxl - v386 + Flash = THE LATEST STACKED CANDIDATE (all six avatars). NOT published.

## The look
Spiky golden hair (10 crown spikes + 8 bangs) with a big lightning-bolt ponytail, golden anime eyes, grin; navy track jacket with a white zip,
yellow lightning bolts (chest, back, sleeves, side stripes), thick yellow scarf with two tails flying back; bolt sleeves, white cuffs, black
fingerless gloves; navy track pants with bolts; yellow sneakers with white toe caps and soles.

## Animations (all unique to her - none shared with the other blessings)
- Idle - can't stand still: quick bounce on her toes, weight shifting, glancing around.
- Idle - sprinter's lunge stretch, right leg then left.
- Idle - checks her wrist, taps her foot, thumbs-up.
- Walk - bouncy power-walk.  Sprint - speedster: big forward lean, arms pumping huge.  Jump - hurdle leap.
- Fall - cartoon air-run, legs cycling.  Land - drops into a sprinter's crouch and pops up.  Land-while-moving.
- DASH (her blessing): snaps into a sprinter's set position, then BURSTS - huge lean, arms flung back. Plays when the server's Dash cast
  effect appears on her (same look-only AbilityFX recognition as the Hot Potato / Infinity; Dash itself untouched).
- Body copies (no arms) so held items never freeze her.

## v387 candidate (vs v386) - NOT PUBLISHED
- Adds ServerStorage.KitRigs.Flash (hidden R6 boxes, same Humanoid/JumpHeight path as the other kit rigs: her speed, jump and Dash are unchanged).
- Smoke test smoke_v387.luau: 256 pass / 0 fail (joints resolve, skins placed + facing front, 13 ids in, every Animate compiles, Dash trigger in and
  no other blessing's trigger, no other script changed vs v386, locked scripts byte-identical to v381, Infinity still v385, KW still v386).
- Asset ids (all Approved): model 76941484046927; textures Head 106904419830711, Torso 111589560488048, LeftArm 137538982391208, RightArm 135048908915840, LeftLeg 104103394594249, RightLeg 140512896809855; animations FlIdle 95369232388872, FlIdleWatch 76987771405265, FlWalk 108916426942200, FlRun 115020055368736, FlJump 93466426105543, FlFall 129196014396227, FlLand 80858078767832, FlLandMove 115916392195144, FlDash 132042110650894, FlBodyWalk 74193901982987, FlBodyRun 83658035767729, FlBodyIdle 86806847280496, FlIdleStretch 73469424369859.
- Tri counts: Head 2820, Torso 2468, LeftArm 1460, RightArm 1460, LeftLeg 1408, RightLeg 1408.

## Honest - what is still off vs the concept
- The concept's hair is longer and fuller with white streaks; mine is shorter golden spikes.
- Concept sneakers are mostly white; mine are yellow with white caps/soles.
- Built in one pass at the end of the night (about an hour) - less polish than Phantom. Not play-tested in a live server.
  First check in Play: equip Flash, press Dash, watch the burst.
