# PHANTOM - TDS-style rebuild (overnight Oct 20-21, 2026) - v382 CANDIDATE, NOT PUBLISHED

## What is here
- `phantom-tds.blend` - the full build (8 parts: Head, Hair, Torso, LeftArm, RightArm, LeftLeg, RightLeg, Cape), triangulated + UV'd.
- `export/phantom-tds.fbx` (the exact meshes that were uploaded), `export/tex_<part>.png` (baked 1024 textures), `export/roblox-asset-ids.json`.
- `renders/` - front, 3/4, back, side, face close-up (hi-res) + `phantom-vs-ref.jpg` (side-by-side with the reference).
- `phantom-tds-anims.mp4` - every animation in order with labels; `phantom-anim-sheet.jpg` - key poses.
- `surviveonpillars-TEST-v382-candidate.rbxl` - v381 + this Phantom (made with `w/apply_v382.luau`), smoke-tested, NOT published.
- `STUDY-NOTES.md` - notes from Nguyen's 3 YouTube tutorials (done before modeling).

## The build (how it follows the tutorials)
Traced on the R6 block rig (2/1/1 head box, 2x2x1 torso, 1x2x1 limbs), every piece a bevelled block or a lofted strand,
mirror for the right side, shade-smooth on the soft parts, flat on armour, colours baked to one texture per part (TDS skins are flat-lit with soft AO).
- Hair: carved silver cap with strand grooves, curtain bangs from a centre part, side sweeps over the ears, 17 long mane locks to the waist
  + 11 under-layer locks + face-framing locks; white at the roots fading to icy blue tips. The long hair is its own part on a NEW Motor6D "Hair"
  (pivot at the back of the head) so it sways/lags in every animation.
- Face: big cyan anime eyes with lashes + highlights, small mouth, pale blue skin (decal baked onto a front planar UV island at 2x density).
- Cloak: hood laid down as a capelet with a V opening + cowl, silver ring/disc/crescent-moon brooch, rounded tattered shoulder mantles,
  long tattered back cape on its own Motor6D "Cape" (the v337 joint, kept) - flame-like torn hem, holes, wraps forward at the bottom.
- Tunic: navy with the swirl pattern, silver V trim, dark belt raised to the waist with a diamond buckle, tabards.
- Arms: navy sleeves, silver bracers with blue gems, big dark gloves, icy chain loops + a dangle.
- Legs: navy swirl pants, knee-high silver boots with gem knee plates, straps, heels.
- Tri counts (all under 20k per part): Head 17640, Hair 17480, Torso 9204, LeftArm 13108, RightArm 13108, LeftLeg 1600, RightLeg 1600, Cape 16716.

## Animations (all unique to her, R6 joints + Hair + Cape motors, built as KeyframeSequences, 20 fps keys)
- Idle - ghostly hover: floats a hand above the floor, slow bob, the cloak and hair breathe a beat late.
- Idle - look back: eerie glance over her shoulder (anticipation dip, overshoot, hair swings across).
- Idle - spectral twirl: rises and spins 360 with the arms opening and the cape fanning out.
- Walk - glide: hovering forward lean, arms trailing, cape streaming.  Sprint - phantom dash: low dash, arms swept back.
- Jump (spring-up with overshoot), Fall (arms out, cloak billowing up), Land (soft touchdown dip + cloak swish), Land-while-moving (upper body only).
- Phase blessing - reappear: when "Phased" clears she appears curled in the cloak and bursts open (arms flung wide, cape flare, rise, settle).
- Body copies (torso/head/cloak/hair only, Action2) so held items never freeze her body (same system as v337).

## v382 candidate (what changed vs v381) - NOT PUBLISHED
- ServerStorage.KitRigs.Phantom: the 7 old skin meshes + old cloak motor replaced by the 8 new parts (Welds to the hidden R6 boxes,
  Cape + Hair Motor6Ds), textures set, attribute PhantomVersion=v382. Her Animate script: same code, only the 13 animation ids swapped
  (+ Phase length 1.25 s). Old rig kept whole in ServerStorage.SOPv382_Removed.Phantom_v381 (undo).
- Gameplay untouched: Humanoid, speed, jump, Phase numbers, hitboxes (the hidden R6 boxes) are the same.
- Smoke test (`w/smoke_v382.luau`): 238 pass / 0 fail - every joint resolves, every skin sits where the build put it facing front,
  textures + meshes set, physics flags, Humanoid unchanged, 13 new ids in / 13 old out, every other script byte-identical to v381
  (43 locked-script instances checked: RoundSystem, WaterDeath, WaterImmune, WaterFX, Shop, DataSaveCore, DataManager, Battle Pass...).
- Asset ids: model 86191961441301; textures Head 130642546680690, Hair 85244626933015, Torso 136089120884212, LeftArm 118219554468739, RightArm 131958860831103, LeftLeg 138309963184523, RightLeg 137185117860531, Cape 103126026590097;
  animations PhIdle 91064119040941, PhIdleLook 115112447422964, PhIdleTwirl 127619325792020, PhWalk 70908218838804, PhRun 82928386546689, PhJump 110879089969941, PhFall 110420463688621, PhLand 119216446077730, PhLandMove 122634229570508, PhPhase 82705669972514, PhBodyWalk 78355383405337, PhBodyRun 83331515387611, PhBodyIdle 97463191389948. All moderation: Approved.

## Honest - what is still off vs the picture
- Proportions: R6 legs are fixed at 2 studs, so she is shorter-legged and blockier than the drawing (I slimmed the arms/legs/torso and
  put her head back to normal size, which helped a lot, but she can't get the drawing's long legs without breaking the rig).
- Hair: reads clean and layered now, but the top/sides are smoother and more "helmet-like" than the drawing's soft centre-parted fringe,
  and a couple of locks cross at the back.
- The drawing's hood frames the hair from behind; mine lies flatter on the shoulders.
- Not tested in a live server (that needs a publish). Everything is checked offline: positions, joints, scripts, ids. First thing to check in
  Studio/Play: equip Phantom, watch the hair/cape joints and the Phase reappear.


## v2 POLISH PASS (worker e3733321, Oct 21 ~2:30-3:45 AM ET) - still the v382 candidate, NOT PUBLISHED
Root reviewed v1 vs her picture; changed in v2 (hair kept exactly as it was):
- Face: new face texture - eyes ~40% bigger (about 1/3 of the face), cyan gradient iris (dark teal top -> bright cyan bottom), big white highlight
  + small sparkle, thick black upper lash with an outward flick, thin dark brows, small smile, faint blush.
- Front TABARD: long pointed flap below the belt (to mid-thigh) with a raised silver rim and a big light-blue scroll/swirl design.
- Swirls on chest/arms/pants: new denser, thicker, lighter swirl pattern (was thin and sparse).
- Bracers: forearm-length gauntlets, darker grey-silver body with flared bevelled rims, bright bevelled layered plates front and back,
  big blue diamond gems (+ side gem); grey gloves.
- Boots: darker grey-silver, extra silver cuff, big layered bevelled knee plates with big blue gems.
- Hood: thick navy hood-collar bunched round the neck/shoulders (opens in a V at the front); clear silver CRESCENT-MOON brooch with a small blue gem.
- Chains: brighter icy glow.
- Files: renders/phantom-vs-ref-v2.jpg, renders/phantom-face-vs-ref-v2.jpg, renders/phantom-front|q34|back|side|face.png (v1 renders in renders/v1/),
  phantom-tds-anims.mp4 (re-rendered with the v2 mesh; v1 video in v1/), phantom-anim-sheet.jpg (v2).
- New asset ids (all Approved): model 88027858822929; textures Head 103621724689144, Hair 124002271276298, Torso 77118477857273, LeftArm 118070958959037, RightArm 79224406068839, LeftLeg 124628609805276, RightLeg 80979101209441, Cape 94436988792396.
  Animations unchanged (same 13 ids as above).
- Tri counts: Head 17640, Hair 17480, Torso 18820, LeftArm 13972, RightArm 13972, LeftLeg 1992, RightLeg 1992, Cape 16716 (all < 20k).
- Chain rebuilt and smoke-tested: v382 238/0 -> v383 211/0 -> v384 213/0 -> v385 227/0 -> v386 242/0.

## Honest - still off vs the picture after v2
- Proportions: R6 legs are fixed at 2 studs, so she is shorter-legged/blockier than the drawing.
- Hair: clean layered clumps, but stiffer than the drawing's soft wavy locks; the top is smoother than the drawing's centre-parted fringe.
- Hood: hers is a thick collar around the neck; in the drawing the hood also frames her head from behind (mine would fight the swaying hair).
- Her hands are mostly hidden by the chains/bracers from the front (the drawing shows big dark hands).
- The tabard is on the torso, so in fast walk/run frames the legs swing slightly into it (normal for R6 skins).
