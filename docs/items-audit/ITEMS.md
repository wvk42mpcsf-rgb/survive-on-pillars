# SOP items audit (live v325, read-only) — 18 Oct 2026

Source: `files/game/surviveonpillars-TEST-v325backup.rbxl` (= live v325), dumped with Lune (copy in my task dir). Every MeshPart mesh (271 unique mesh assets, all `version 2.00`) was downloaded and rebuilt in Blender. Scripts read from the v325 source export. **Nothing in the game was changed.**

How to read the numbers: R6 character = 5 studs tall, arm = 2 studs, fist = 1 stud box. "Fist gap" = distance from the grip point (where the hand holds the Handle) to the nearest piece of the item; above ~0.25 the hand visibly holds air. "Held" renders use a plain R6 block rig posed with the item's own idle hold keyframe (Roblox R6 joint maths, Tool.Grip applied). The Sloth's hands are bigger than R6, so on him the gaps/clipping shift a little.

Pictures (all in this folder):
- `items-contact-sheet.jpg`: all 23 models alone, numbered like the table.
- `items-held-sheet.jpg`: each one in hand at its idle pose.
- `worst-items.jpg`: the 6 worst, alone | in hand.
- `clip-v324-4.5s-cyclone-machete.jpg`, `clip-v324-52s-freeze-ray-slab.jpg`, `clip-v324-52s-hotbar.jpg`: stills from his v324 phone clip.

## The big picture (what is wrong across ALL items)

1. **Oversized.** Sword 6.3 studs (taller than a character), Longbow 5.9, Thunder Bat 5.75, Slam Hammer 5.7, Wind Sword 5.4, Launch Pad a 5×5 disc, Turbo Soda can 3.1 studs, Banana Peel 3.3 wide, Black Hole Bomb 3.1. A normal Roblox sword is ~4. There is no size budget.
2. **Grips not on the hand.** 19 of 23 tools use `Tool.Grip = identity`, so where the item sits is decided by how far each model was offset from its invisible `Handle` when it was built. Results: Bubble Wand's own grip is 1.3 studs from the hand, Magma Wrench is built along the wrong axis (hangs straight down), Comet Gauntlet (meant to be worn) floats beside the fist, Slam Hammer / Phoenix Feather / Frost Axe are held by the very tip.
3. **Every item is 8–17 separate MeshParts** (271 mesh assets for 23 items, 374–2,052 triangles each), flat colours, no textures (fits the house art style, but costs draw calls and hotbar-icon time; see INVENTORY-LAG.md).
4. **Leftover hidden parts** from the old models still ride inside 6 tools (invisible, but still cloned into the hotbar icons and replicated): Sword `Sword_blade_C4D0E2`, Slam Hammer `SlamHammer_head_C4D0E2`, Freeze Ray `FreezeRay_barrel_C8E6FA`, Hookshot `Hookshot_barrel_788496`, Swap Blaster `SwapBlaster_barrel_F4F6FA`, Longbow `Longbow_string_FAF8EC`.
5. **Hold animations fight the body (cause of "the animations trip out").** There are **15 different idle holds** (+6 equip, +18 action anims) and **every single one keys the Neck and the torso Root joint**, not just the arms, at Action priority. So whatever the walk/run/kit anim does with the head and torso is overridden the moment you hold anything. (In Roblox a Pose in a keyframe claims that joint; the weight-0 poses some of these carry are, as far as I know, not honoured by the modern Animator, so treat "weight 0 = harmless" as unproven.) That is why the Sloth needed an extra "body layer" in v324/v325 to get his head/torso moving again while holding items, and every future blessing would need the same hack.
6. Animation names are **per item TYPE**, not per item: Sword+Slam Hammer share SwordIdle; Hookshot/Gust Fan/Swap Blaster/Freeze Ray share GunIdle; Phoenix Feather/Launch Pad/Turbo Soda/Banana Peel share HoldIdle; Fireball/Black Hole Bomb share ThrowIdle; the 9 lab items each have their own. 13 anims in ItemDefs are not used by any current item: BatSwing, BowDraw, BowEquip, BowFire, BowIdle, BoxIdle, LSlingDraw, LSlingEquip, LSlingFire, LSlingIdle, Punch, SpearIdle, SpearThrust.

## Top 5 worst (looks × how often it's in your hand)
1. **Sword**: the starter, in every hand every round, and 6.3 studs long; blade in the Sloth's face at idle (v325 preview).
2. **Launch Pad**: 5-stud disc held at the waist through the torso and both legs.
3. **Turbo Soda**: soda can bigger than the head.
4. **Bubble Wand**: grip 1.3 studs off, wand floats next to the hand with the loop at knee height; two pairs of pieces have identical bounds (flicker risk).
5. **Magma Wrench**: built on the wrong axis, hangs straight down to knee height, hand not touching it.
Close behind: Comet Gauntlet (box inside the torso instead of on the forearm), Banana Peel and Black Hole Bomb (huge), Longbow (into the left leg at idle; the item that pokes up / points at the ground in his clips).

Full ranking by badness × use (Starter 20, Common 10, Rare 6, Epic 3; badness 1–5 is my judgement from the renders): Sword 100, Launch Pad 50, Longbow 40, Turbo Soda 40, Banana Peel 40, Fireball 30, Gust Fan 30, Phoenix Feather 18, Freeze Ray 18, Shield 12, Hookshot 12, Magma Wrench 12, Bubble Wand 12, Comet Gauntlet 12, Spring Glove 12, Slam Hammer 9, Black Hole Bomb 9, Shadow Knife 9, Cyclone Machete 9, Swap Blaster 6, Frost Axe 6, Wind Sword 6, Thunder Bat 3.

## Every item

| # | Item | Kind / rarity | Model | Size (studs, X×Y×Z in Handle space) | Animations (ItemDefs names) | Tool.Grip; fist gap (studs) |
|---|---|---|---|---|---|---|
| 1 | **Shield** (`Shield`) | meter / Rare | 13 visible / 14 total, 13 meshes, 2052 tris | 3.7×3.5×1.9 | idle = ShieldIdle, use = ShieldBlock, equip = ShieldEquip | identity; fist gap 0.53 | 
| 2 | **Sword** (`Sword`) | melee / Starter | 15 visible / 17 total, 16 meshes, 1382 tris, hidden: Sword_blade_C4D0E2 | 2.1×6.3×1.1 | idle = SwordIdle, swing = { SwordSlash1, SwordSlash2 }, equip = SwordEquip | identity; fist gap 0.04 | 
| 3 | **Longbow** (`Longbow`) | charge / Common | 15 visible / 18 total, 16 meshes, 1900 tris, hidden: HoldRoot, Longbow_string_FAF8EC | 2.5×5.9×0.9 | idle = LBowIdle, charge = LBowDraw, fire = LBowFire, equip = LBowEquip | identity (left hand via HoldRoot, 15° cant); fist gap 0.12 | 
| 4 | **Fireball** (`Fireball`) | throw / Common | 8 visible / 9 total, 8 meshes, 478 tris | 2.8×2.4×2.7 | idle = ThrowIdle, charge = ThrowCharge, fire = ThrowRelease, equip = ThrowEquip | identity; fist gap 0.19 | 
| 5 | **Slam Hammer** (`SlamHammer`) | melee / Epic | 11 visible / 13 total, 12 meshes, 984 tris, hidden: SlamHammer_head_C4D0E2 | 2.6×5.7×1.5 | idle = SwordIdle, swing = { HammerSlam }, equip = SwordEquip | identity; fist gap 0.04 | 
| 6 | **Hookshot** (`Hookshot`) | charge / Rare | 12 visible / 14 total, 13 meshes, 764 tris, hidden: Hookshot_barrel_788496 | 1.0×1.6×3.5 | idle = GunIdle, charge = GunIdle, fire = GunFire, equip = GunEquip | identity; fist gap 0.24 | 
| 7 | **Phoenix Feather** (`PhoenixFeather`) | meter / Rare | 8 visible / 9 total, 8 meshes, 1354 tris | 1.4×4.2×0.5 | idle = HoldIdle, use = FeatherUse, equip = HoldEquip | identity; fist gap 0.23 | 
| 8 | **Launch Pad** (`LaunchPad`) | place / Common | 9 visible / 10 total, 9 meshes, 944 tris | 5.0×1.1×5.0 | idle = HoldIdle, use = ThrowRelease, equip = HoldEquip | pos (0.00,1.11,0.20), tilted 35° about X; fist gap 0.0 | 
| 9 | **Gust Fan** (`GustFan`) | meter / Common | 14 visible / 15 total, 14 meshes, 1072 tris | 2.2×3.8×0.8 | idle = GunIdle, use = GunIdle, equip = GunEquip | identity; fist gap 0.21 | 
| 10 | **Swap Blaster** (`SwapBlaster`) | target / Epic | 14 visible / 16 total, 15 meshes, 528 tris, hidden: SwapBlaster_barrel_F4F6FA | 1.1×2.0×3.0 | idle = GunIdle, use = GunFire, equip = GunEquip | identity; fist gap 0.41 | 
| 11 | **Turbo Soda** (`TurboSoda`) | self / Common | 10 visible / 11 total, 10 meshes, 624 tris | 1.2×3.1×1.3 | idle = HoldIdle, use = Drink, equip = HoldEquip | pos (0.00,0.00,0.00), tilted 35° about X; fist gap 0.1 | 
| 12 | **Black Hole Bomb** (`BlackHoleBomb`) | throw / Epic | 9 visible / 10 total, 9 meshes, 884 tris | 3.1×2.6×3.0 | idle = ThrowIdle, charge = ThrowCharge, fire = ThrowRelease, equip = ThrowEquip | identity; fist gap 0.2 | 
| 13 | **Banana Peel** (`BananaPeel`) | place / Common | 9 visible / 10 total, 9 meshes, 374 tris | 3.3×1.9×3.2 | idle = HoldIdle, use = ThrowRelease, equip = HoldEquip | pos (0.00,0.35,0.51), tilted 35° about X; fist gap 0.0 | 
| 14 | **Freeze Ray** (`FreezeRay`) | target / Rare | 15 visible / 17 total, 16 meshes, 874 tris, hidden: FreezeRay_barrel_C8E6FA | 1.0×2.3×3.6 | idle = GunIdle, use = GunFire, equip = GunEquip | identity; fist gap 0.31 | 
| 15 | **Thunder Bat** (`ThunderBat`) | lab / Epic | 11 visible / 12 total, 11 meshes, 1600 tris | 1.4×5.8×2.5 | idle = LabBatIdle, equip = LabBatIdle, charge = LabBatCharge, swing = { LabBatSwing } | identity; fist gap 0.06 | 
| 16 | **Frost Axe** (`FrostAxe`) | lab / Rare | 10 visible / 11 total, 10 meshes, 512 tris | 0.7×4.3×1.9 | idle = LabAxeIdle, equip = LabAxeIdle, swing = { LabAxeThrow } | identity; fist gap 0.06 | 
| 17 | **Shadow Knife** (`ShadowKnife`) | lab / Epic | 9 visible / 10 total, 9 meshes, 392 tris | 0.4×2.9×0.6 | idle = LabKnifeIdle, equip = LabKnifeIdle, swing = { LabKnifeStab } | identity; fist gap 0.09 | 
| 18 | **Magma Wrench** (`MagmaWrench`) | lab / Epic | 8 visible / 9 total, 8 meshes, 528 tris | 1.0×1.5×3.9 | idle = LabWrenchIdle, equip = LabWrenchIdle, swing = { LabWrenchSlam } | identity; fist gap 0.39 | 
| 19 | **Cyclone Machete** (`CycloneMachete`) | lab / Epic | 11 visible / 12 total, 11 meshes, 748 tris | 0.6×4.8×1.1 | idle = LabMacheteIdle, equip = LabMacheteIdle, swing = { LabMacheteSpin } | identity; fist gap 0.1 | 
| 20 | **Wind Sword** (`WindSword`) | lab / Rare | 13 visible / 14 total, 13 meshes, 756 tris | 0.8×5.4×1.6 | idle = LabSwordIdle, equip = LabSwordIdle, swing = { LabSwordSlash } | identity; fist gap 0.04 | 
| 21 | **Bubble Wand** (`BubbleWand`) | lab / Epic | 17 visible / 18 total, 17 meshes, 1092 tris | 1.8×2.3×4.8 | idle = LabWandIdle, equip = LabWandIdle, swing = { LabWandCast } | identity; fist gap 0.48 | 
| 22 | **Comet Gauntlet** (`CometGauntlet`) | lab / Epic | 13 visible / 14 total, 13 meshes, 1200 tris | 2.9×1.9×2.6 | idle = LabGauntletIdle, equip = LabGauntletIdle, swing = { LabGauntletLeap }, slam = LabGauntletSlam | identity; fist gap 0.41 | 
| 23 | **Spring Glove** (`SpringGlove`) | lab / Rare | 11 visible / 12 total, 11 meshes, 1346 tris | 1.6×2.0×3.8 | idle = LabGloveIdle, equip = LabGloveIdle, swing = { LabGlovePunch } | identity; fist gap 0.3 | 

### Problems per item (evidence)
1. **Shield**: Big (3.7×3.5 studs, wider than the torso) and held flat out in front of the chest at idle; the hand never touches it (nearest geometry 0.53 studs from the grip point). 13 separate mesh pieces. Reads OK as a shield, but it hides the whole body when held. _Clipping at idle (share of item vertices inside a body part): none._
2. **Sword**: The most-used item (everyone spawns with it) and the biggest one: 6.3 studs long, taller than a 5-stud R6 character. In the v325 Sloth preview the blade sits right in front of his face at idle. Still carries the old hidden blade part (Sword_blade_C4D0E2, invisible) under the new one. 15 visible pieces / 16 meshes for one sword. _Clipping at idle (share of item vertices inside a body part): none._
3. **Longbow**: Left-hand item (HoldRoot welded to the left hand at a 15° cant). 5.9 studs tall: at idle the lower limb crosses the body and goes into the left leg (8% of its vertices inside the leg box, 9% inside the left arm). Old hidden string part still inside. In his v323/v324 clips it is the item that pokes straight up / points at the ground (14 s, 36 s). _Clipping at idle (share of item vertices inside a body part): Torso 1.0%, Left Arm 8.7%, Left Leg 8.4%._
4. **Fireball**: 2.8-stud spiky orb held at the hip; looks more like a pinecone/mine than a fireball. No grip: the orb's centre sits ~1 stud in front of the fist, so the hand holds air beside it. _Clipping at idle (share of item vertices inside a body part): none._
5. **Slam Hammer**: 5.7 studs tall and the hand holds the very end of the handle (the wrapped grip is 1.5 studs above the hand). Shares the SwordIdle hold, so it is held like a sword. Old hidden hammer-head part still inside. _Clipping at idle (share of item vertices inside a body part): none._
6. **Hookshot**: Gun hold (GunIdle). Model is fine-ish; nearest geometry 0.24 studs from the grip, so a small gap at the fist. Old hidden barrel part still inside. _Clipping at idle (share of item vertices inside a body part): none._
7. **Phoenix Feather**: A red zig-zag 'feather' 4.2 studs long that reads as a flame sword. The hand holds the very bottom tip: the grip piece is 1.6 studs up the shaft. _Clipping at idle (share of item vertices inside a body part): none._
8. **Launch Pad**: Worst in hand: a 5×5-stud disc (as wide as a character is tall) held at the waist, cutting through the torso (4% of its vertices inside the torso) and both legs. Uses the generic HoldIdle. _Clipping at idle (share of item vertices inside a body part): Torso 4.0%, Right Leg 0.9%, Left Leg 1.3%._
9. **Gust Fan**: 3.8 studs tall; at idle the open fan sits above his head/in front of the face. One loose piece: Rv_GustFan_hub is not touching any other part (floating). _Clipping at idle (share of item vertices inside a body part): none._
10. **Swap Blaster**: Gun hold. Reasonable model; 0.41-stud gap between fist and grip. Old hidden barrel part still inside. _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 0.5%._
11. **Turbo Soda**: A soda can 3.1 studs tall (60% of the character's height, bigger than the head) held at the hip. Placeholder scale. _Clipping at idle (share of item vertices inside a body part): none._
12. **Black Hole Bomb**: 3-stud cage sphere held at the hip, covering the whole lower torso; centre ~0.7 studs in front of the fist (holds air). _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 0.7%._
13. **Banana Peel**: 3.3 studs wide: a banana peel the size of a torso. 36% of it is inside the fist box (the hand is buried in the peel). _Clipping at idle (share of item vertices inside a body part): none._
14. **Freeze Ray**: Gun hold. In his v324 clip (52 s) it reads as a flat blue slab at the hip, not a ray gun. 0.31-stud gap at the fist. Old hidden barrel part still inside. _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 0.9%._
15. **Thunder Bat**: Lab item, own idle (LabBatIdle). 5.75 studs long; fine in hand on a plain R6. _Clipping at idle (share of item vertices inside a body part): none._
16. **Frost Axe**: Lab item, own idle. Held at the very end of the haft (grip piece 1.6 studs up). Looks OK. _Clipping at idle (share of item vertices inside a body part): none._
17. **Shadow Knife**: Lab item, reverse-grip idle (right arm up 172°). The blade points down into the right leg: 20% of its vertices are inside the leg box at idle. _Clipping at idle (share of item vertices inside a body part): Right Leg 19.7%._
18. **Magma Wrench**: Lab item. Wrong axis: the wrench is modelled along the grip's down axis, so at idle it hangs straight down from the fist to knee height. 0.39-stud gap between fist and model (hand floats beside it). _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 0.9%._
19. **Cyclone Machete**: Lab item. Flat magenta slab blade; in his v324 clip (2–5 s) it stands up behind his arm and reads as a plain pink stick. Fine scale. _Clipping at idle (share of item vertices inside a body part): none._
20. **Wind Sword**: Lab item, 5.4 studs. Fine in hand. _Clipping at idle (share of item vertices inside a body part): none._
21. **Bubble Wand**: Lab item. Misaligned grip: the model's own grip is 1.3 studs away from the hand (nearest geometry 0.48 studs), so the wand floats next to the fist and the bubble loop hangs at knee height. Two pairs of pieces have identical bounds (film/loopglow, loop/loop): likely flicker (z-fighting). _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 1.1%._
22. **Comet Gauntlet**: Lab item meant to be worn, but it is a 2.9-stud box held next to the fist; 10% of it is inside the torso at idle and the hand never touches it (0.41 studs). Needs to sit ON the forearm. _Clipping at idle (share of item vertices inside a body part): Torso 10.4%._
23. **Spring Glove**: Lab item. Glove floats 0.3 studs beside the fist instead of being on it. Otherwise readable. _Clipping at idle (share of item vertices inside a body part): Right Arm(upper) 0.2%._

Not checkable from the file: z-fighting (flicker) only shows in the real renderer; I flagged the two exact-same-bounds pairs (Bubble Wand). "Ugly / placeholder" is my eye on the renders, not a measurement.

## Hold animations

### The 15 idle holds (these are what you see while just holding an item)
Posed = joints the anim claims (overrides walk/run/kit anims there). Moved = biggest rotation on that joint.

| Anim | R6 asset id | Used by | Priority, loop, length | Joints posed | Moved |
|---|---|---|---|---|---|
| SwordIdle | 106947771345217 | Slam Hammer, Sword | Action, loop, 2.4s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 43°, L.Shoulder 7°, Root(torso) 3° |
| LBowIdle | 123584864271717 | Longbow | Action, loop, 2.4s | Neck, L.Shoulder, R.Shoulder, Root(torso) | L.Shoulder 63°, R.Shoulder 8° |
| ThrowIdle | 73917839781222 | Black Hole Bomb, Fireball | Action, loop, 2.6s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 53°, L.Shoulder 6° |
| GunIdle | 86409604307242 | Freeze Ray, Gust Fan, Hookshot, Swap Blaster | Action, loop, 2.8s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 80°, L.Shoulder 10° |
| HoldIdle | 99102198505126 | Banana Peel, Launch Pad, Phoenix Feather, Turbo Soda | Action, loop, 2.6s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 58°, L.Shoulder 5° |
| ShieldIdle | 106660350106837 | Shield | Action, loop, 2.6s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 70°, L.Shoulder 5° |
| LabBatIdle | 83635439612834 | Thunder Bat | Action, loop, 2.4s | Neck, L.Shoulder, R.Shoulder, Root(torso) | L.Shoulder 47°, R.Shoulder 46°, Root(torso) 12°, Neck 11° |
| LabAxeIdle | 89219471618534 | Frost Axe | Action, loop, 2.2s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 47°, L.Shoulder 12°, Root(torso) 3° |
| LabKnifeIdle | 82957710528744 | Shadow Knife | Action, loop, 1.8s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 173°, L.Shoulder 31°, Root(torso) 17°, Neck 13° |
| LabWrenchIdle | 138878629788734 | Magma Wrench | Action, loop, 2.6s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 50°, L.Shoulder 12°, Root(torso) 2° |
| LabSwordIdle | 129254054314297 | Wind Sword | Action, loop, 2.4s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 57°, L.Shoulder 12°, Root(torso) 7°, Neck 6° |
| LabMacheteIdle | 115327758763962 | Cyclone Machete | Action, loop, 2.2s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 51°, L.Shoulder 12°, Root(torso) 7°, Neck 6° |
| LabWandIdle | 128690542808031 | Bubble Wand | Action, loop, 2.6s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 65°, L.Shoulder 14°, Root(torso) 7°, Neck 6° |
| LabGauntletIdle | 95428203383414 | Comet Gauntlet | Action, loop, 1.8s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 81°, L.Shoulder 63°, Root(torso) 12°, Neck 9° |
| LabGloveIdle | 73794377484213 | Spring Glove | Action, loop, 2.8s | Neck, L.Shoulder, R.Shoulder, Root(torso) | R.Shoulder 82°, L.Shoulder 63°, Root(torso) 9°, Neck 7° |

Every idle poses Neck + Root(torso) + both shoulders. None of them touch the legs (so legs are free; the head/torso are not).

### Equip and action anims (one-shots on top of the idle)
| Anim | R6 asset id | Used by (role) | Priority | Moved |
|---|---|---|---|---|
| Drink | 111889892023887 | Turbo Soda (use) | Action3 | R.Shoulder 158°, Neck 31°, L.Shoulder 8° |
| FeatherUse | 85823298184446 | Phoenix Feather (use) | Action3 | R.Shoulder 170°, L.Shoulder 36°, Neck 20° |
| GunEquip | 95659442714361 | Hookshot (equip); Gust Fan (equip); Swap Blaster (equip); Freeze Ray (equip) | Action2 | R.Shoulder 80°, L.Shoulder 10° |
| GunFire | 86895644613558 | Hookshot (fire); Swap Blaster (use); Freeze Ray (use) | Action3 | R.Shoulder 100°, L.Shoulder 10°, Neck 4° |
| HammerSlam | 131566131220537 | Slam Hammer (swing) | Action3 | L.Shoulder 161°, R.Shoulder 160°, Root(torso) 18°, Neck 8° |
| HoldEquip | 116284602648909 | Phoenix Feather (equip); Launch Pad (equip); Turbo Soda (equip); Banana Peel (equip) | Action2 | R.Shoulder 55°, L.Shoulder 5° |
| LBowDraw | 116936649256584 | Longbow (charge) | Action2 | R.Shoulder 169°, L.Shoulder 77°, Neck 60°, Root(torso) 60° |
| LBowEquip | 103897330877436 | Longbow (equip) | Action2 | L.Shoulder 130°, R.Shoulder 8° |
| LBowFire | 108886293338625 | Longbow (fire) | Action3 | R.Shoulder 168°, L.Shoulder 77°, Neck 60°, Root(torso) 60° |
| LabAxeThrow | 80893648294656 | Frost Axe (swing) | Action3 | R.Shoulder 177°, L.Shoulder 75°, Root(torso) 27°, Neck 18° |
| LabBatCharge | 105453346201293 | Thunder Bat (charge) | Action2 | R.Shoulder 180°, L.Shoulder 82°, Root(torso) 48°, Neck 37° |
| LabBatSwing | 111466433028058 | Thunder Bat (swing) | Action3 | R.Shoulder 180°, L.Shoulder 90°, Root(torso) 45°, Neck 35° |
| LabGauntletLeap | 136644127967379 | Comet Gauntlet (swing) | Action3 | R.Shoulder 175°, L.Shoulder 170°, Root(torso) 22°, Neck 14° |
| LabGauntletSlam | 134428393253217 | Comet Gauntlet (slam) | Action4 | R.Shoulder 151°, L.Shoulder 99°, Root(torso) 32°, Neck 18° |
| LabGlovePunch | 122884645686549 | Spring Glove (swing) | Action3 | R.Shoulder 110°, L.Shoulder 63°, Root(torso) 22°, Neck 16° |
| LabKnifeStab | 109889176796481 | Shadow Knife (swing) | Action3 | R.Shoulder 180°, L.Shoulder 57°, Root(torso) 15°, Neck 12° |
| LabMacheteSpin | 102335050254715 | Cyclone Machete (swing) | Action3 | Root(torso) 180°, R.Shoulder 90°, L.Shoulder 90°, Neck 25° |
| LabSwordSlash | 132404485940502 | Wind Sword (swing) | Action3 | R.Shoulder 160°, Root(torso) 38°, L.Shoulder 36°, Neck 25° |
| LabWandCast | 109693751421492 | Bubble Wand (swing) | Action3 | R.Shoulder 161°, L.Shoulder 27°, Root(torso) 16°, Neck 10° |
| LabWrenchSlam | 120652649285973 | Magma Wrench (swing) | Action3 | L.Shoulder 176°, R.Shoulder 164°, Root(torso) 20°, Neck 14° |
| ShieldBlock | 113520980641499 | Shield (use) | Action3 | R.Shoulder 88°, L.Shoulder 30°, Root(torso) 10° |
| ShieldEquip | 103764976381160 | Shield (equip) | Action2 | R.Shoulder 66°, L.Shoulder 5° |
| SwordEquip | 139698509123743 | Sword (equip); Slam Hammer (equip) | Action2 | R.Shoulder 156°, L.Shoulder 5° |
| SwordSlash1 | 133036783858316 | Sword (swing) | Action3 | R.Shoulder 179°, Root(torso) 27°, L.Shoulder 15° |
| SwordSlash2 | 93294264712633 | Sword (swing) | Action3 | R.Shoulder 82°, Root(torso) 27°, L.Shoulder 10° |
| ThrowCharge | 139665218779670 | Fireball (charge); Black Hole Bomb (charge) | Action2 | R.Shoulder 172°, L.Shoulder 70°, Root(torso) 22°, Neck 15° |
| ThrowEquip | 98078565840178 | Fireball (equip); Black Hole Bomb (equip) | Action2 | R.Shoulder 50°, L.Shoulder 6° |
| ThrowRelease | 137534543761710 | Fireball (fire); Launch Pad (use); Black Hole Bomb (fire); Banana Peel (use) | Action3 | R.Shoulder 172°, L.Shoulder 70°, Root(torso) 22°, Neck 15° |

### Who plays them
- `ReplicatedStorage.ItemSystem.ItemAnims` (not locked): loads `Defs.Anims[R6|R15][name]`, caches one track per name per Humanoid, `play(name)` = `track:Play(fade, weight, speed)`.
- `ItemClient` (not locked): equip L666–667 (`equip` then `idle`), charge L601–602 (stops idle, plays charge), fire L511–512 then **re-plays the idle 0.35 s later (L533)**, cancel L742–743, unequip `stopAll` L640.
- `LabItemsClient` L215/232/247, `LabItemsR4Client` L303–304.
- Bots: `ItemHandler.botAnim` L416–437 (locked) reads `Defs.Anims` directly on the server.
- Left-hand bow: `ItemHandler.setLeftHold` L15195–15232 (locked) welds the bow's `HoldRoot` to the left hand with `C0 = CFrame.new(gripPos) * Angles(-90°,0,0) * Angles(0,0,cant)`; `ItemClient.updateLeftHold` L875+ draws the nocked arrow.
- Each kit's own Animate script also plays the stock `toolnone` at Idle priority (e.g. `KitRigs.Sloth.Animate` L486–489) plus, on the Sloth only, the v325 body layer (L795–870).
