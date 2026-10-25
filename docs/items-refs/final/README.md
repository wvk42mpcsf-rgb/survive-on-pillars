# All 23 SOP items, remade (render, not in game) — 19 Oct 2026
Route: concept picture (stylized prompt) -> Hunyuan3D v3 image-to-3D (textured, 100k faces) -> Blender 4.2: join, drop loose bits, decimate to 4k tris, smooth by angle 50 deg, 1024 texture -> oriented/scaled in Roblox Tool Handle space.
Coordinates: Roblox Handle space, 1 unit = 1 stud, +Y up, -Z forward (out of the fist along the arm), grip point at the origin, Tool.Grip = identity (Longbow: left-hand HoldRoot frame as today).
Each folder: <Item>.obj/.mtl/_tex.png (exact), <Item>.fbx (texture embedded), <Item>.blend (packed), <Item>_concept.png, parts.json.
Pictures: ../batchA.jpg, ../batchB.jpg, ../batchC.jpg.

| Item | kind | size X x Y x Z (studs) | tris | import notes |
|---|---|---|---|---|
| Shield | shield | 2.34 x 2.80 x 0.46 | 4000 | Shield face toward -Z (away from the player), back face at z=-0.5 in front of the fist; centre grip. |
| Sword | long | 0.38 x 3.90 x 1.48 | 4000 |  |
| Longbow | bow | 0.87 x 3.75 x 0.27 | 4000 | LEFT-HAND item: keep Handle + HoldRoot + HandleHold weld as today; geometry is in the same Handle frame as batch1 (grip wrap centred at (0,0,0.16), limbs along Y, tips curve to -X). Keep the invisible Longbow_string part (0.05x3.6x0.05) at (-0.64,0,0.16) with Nock (centre) and StringTipA/B (+-1.8 on Y); the new bow's limb tips were scaled to sit at about x=-0.64, y=+-1.8 so the string effect lines up. Mesh has NO modelled string (the game's string effect draws it). |
| Fireball | compact | 1.12 x 1.35 x 1.08 | 3998 |  |
| Slam Hammer | long | 1.41 x 3.60 x 2.56 | 4000 |  |
| Hookshot | gun | 1.04 x 1.70 x 2.40 | 3998 |  |
| Phoenix Feather | long | 1.25 x 2.80 x 0.18 | 4000 |  |
| Launch Pad | flat | 1.70 x 0.56 x 1.70 | 4000 | Held copy ~1.7 studs wide. Placed/thrown copy: scale this same mesh up (v329 uses ~7.5 studs wide for the placed pad) — uniform scale, pad top is +Y. |
| Gust Fan | long | 2.59 x 2.40 x 0.23 | 4000 |  |
| Swap Blaster | gun | 0.62 x 2.06 x 2.40 | 3999 |  |
| Turbo Soda | compact | 0.70 x 1.35 x 0.66 | 4000 | Can upright, centred on the grip; lightning-bolt side faces +X (outward from the right hand). Old Tool.Grip was tilted 35 deg — with this mesh use identity. |
| Black Hole Bomb | compact | 1.34 x 1.40 x 1.25 | 4000 |  |
| Banana Peel | flat | 1.29 x 0.93 x 1.30 | 4000 | Held copy 1.3 studs. Placed/thrown slip trap: scale this same mesh up (v329 uses ~5 studs wide) — uniform scale, base at y=0. |
| Freeze Ray | gun | 0.78 x 1.85 x 2.60 | 4000 |  |
| Thunder Bat | long | 0.89 x 3.60 x 0.88 | 4000 |  |
| Frost Axe | long | 0.56 x 3.20 x 1.79 | 4000 |  |
| Shadow Knife | long | 0.15 x 2.00 x 0.57 | 4000 |  |
| Magma Wrench | long | 0.54 x 3.00 x 1.11 | 4000 |  |
| Cyclone Machete | long | 0.26 x 3.40 x 0.67 | 4000 |  |
| Wind Sword | long | 0.22 x 3.80 x 0.92 | 4000 |  |
| Bubble Wand | long | 1.19 x 2.60 x 0.45 | 4000 |  |
| Comet Gauntlet | worn | 1.42 x 1.47 x 2.00 | 3999 | WORN item: centred on the fist, knuckles toward -Z (out along the arm), cuff toward +Z (up the forearm). Check on the Sloth's bigger hands; may need Grip offset per rig. |
| Spring Glove | gun | 0.96 x 1.79 x 2.80 | 4000 | Gun-style launcher: barrel/glove along -Z, grip at origin. |

Import notes: every item is ONE MeshPart + one texture. Remove the old hidden leftovers (Sword_blade_C4D0E2, SlamHammer_head_C4D0E2, FreezeRay_barrel_C8E6FA, Hookshot_barrel_788496, SwapBlaster_barrel_F4F6FA) and every old visible part. Launch Pad, Turbo Soda and Banana Peel had a tilted Tool.Grip — use identity with these meshes. Effects attachments (muzzles, fire points) need re-placing on the new shapes: muzzle of guns ~ at min Z, sword/bat tips ~ at max Y.
