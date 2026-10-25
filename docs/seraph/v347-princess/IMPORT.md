# Seraph v347 Celestial Princess — import notes (RENDERS ONLY so far; nothing uploaded or published)
Built 2026-10-19 by worker 8c9ee854. All meshes are in world rest pose (Blender Z-up, front=+Y; studs). FBX exported axis_forward=Z, axis_up=Y like the v346 pipeline (export_c.py), so the S347_* meshes line up with the R6 rest pose: Torso centre (0,3,0) Roblox.
Total tris 21804 (every mesh under 6k).
- S347_Head: part=Head, texture=head.png, tris=1600
- S347_Hair: part=Head, texture=hair.png, tris=5984
- S347_Tiara: part=Head, texture=gold.png, tris=340
- S347_TiaraGem: part=Head, texture=(colour/Neon), tris=80
- S347_Halo: part=Head, texture=(colour/Neon), tris=480
- S347_Torso: part=Torso, texture=torso.png, tris=1128
- S347_Dress: part=Torso, texture=tier.png, tris=3000
- S347_DressGold: part=Torso, texture=gold.png, tris=1568
- S347_ChestGem: part=Torso, texture=(colour/Neon), tris=80
- S347_RightArm: part=Right Arm, texture=arm.png, tris=480
- S347_LeftArm: part=Left Arm, texture=arm.png, tris=480
- S347_SleeveR: part=Right Arm, texture=sleeve.png, tris=612
- S347_SleeveL: part=Left Arm, texture=sleeve.png, tris=612
- S347_RightLeg: part=Right Leg, texture=leg.png, tris=288
- S347_LeftLeg: part=Left Leg, texture=leg.png, tris=288
- S347_WingR: part=Torso, texture=feather.png, tris=2392
- S347_WingL: part=Torso, texture=feather.png, tris=2392

Import plan (later, after Nguyen OKs the render):
1. Upload each S347_* mesh + its PNG in tex/ (up.py pattern). The 6 body parts (Head, Torso, Left/Right Arm, Left/Right Leg) replace the current Seraph body MeshParts and keep the same names/joints.
2. Accessories become MeshParts welded (WeldConstraint or Weld, Massless, CanCollide/CanQuery/CanTouch false) to their part: Hair/Tiara/TiaraGem/Halo -> Head; Dress/DressGold/ChestGem -> Torso; SleeveR/L -> Right/Left Arm.
3. Dress: set DoubleSided = true (the ruffle tiers are single-sheet; the inside shows from below). Legs never poke out in any walk/sprint/jump/flight/idle frame (checked against the anim frames: min clearance ~0.08 studs at the hem, mid-stride frame 352).
4. Wings: WingR/WingL on the existing Torso.WingR/WingL Motor6Ds (flap anims keep working). Their mesh rest = spread wing with the pivot at (+-0.55, 0.92 behind, 3.55) Blender = Roblox Vector3(+-0.55, 0.55, 0.92) from torso centre -> set the motors' C0 to that pivot (the old pivot was +-0.18/0.60; these sit wider so her hair shows between the wings).
5. Halo: Material Neon, Color (255,200,70); plain Weld 'HaloWeld' to Head, Massless (the v346 non-buggy fix). Tilted 16 deg front-up.
6. TiaraGem / ChestGem: Material Glass or Neon, Color (140,215,255).
7. Glow/sparkle (in game, render mocks it): ParticleEmitter on each wing: Texture = a 4-point star sparkle, Color gold (255,215,110), LightEmission 1, Size 0.15->0, Lifetime 0.8-1.5, Rate ~12, Speed 0.3-0.8, SpreadAngle 180, Transparency 0->1. Wings material SmoothPlastic, Color white; optional faint PointLight (warm, Brightness 0.6, Range 8) on the halo.
8. Long hair is on the Head; if head-turn anims make the back hair clip into the wings, split the hair below the neck onto the Torso.
