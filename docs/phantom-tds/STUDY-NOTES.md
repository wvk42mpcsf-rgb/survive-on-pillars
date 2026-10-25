# Phantom TDS rebuild — study notes (Oct 21, 2026, ~03:15Z)
All 3 videos Nguyen sent, downloaded with yt-dlp; full auto-transcripts + key-frame sheets (every 8–20 s) in files/game/phantom-tds/study/ (sheet_*.jpg, *.txt). What I took from each, and how I'm applying it.

## 1. Clonemace — "How to 3D Model Roblox Characters (Blender Tutorial)" (6YlWYGVo7KI, 5:41)
Steps
- Start in Studio: Avatar → Rig Builder → R6 block rig, move snap 1 stud, delete everything but torso + limbs, put an R15 (rounded cylinder) HEAD on the R6 body, rig at 0,0,0, export OBJ. That rounded head on an R6 body is the TDS-skin look.
- In Blender TRACE the rig instead of using the exported mesh (exported faces are messy): cube → torso (2x2x1), legs/arms 1x2x1 (his key sequence: G Z 1, S Y 0.5, Shift-D copies, G X ±0.5/±1.5, G Z 2).
- Head: a cylinder scaled to the head, extrude + scale rings in edit mode to round it, Shade Smooth + Auto Smooth.
- Select the whole body in edit mode → Ctrl+B bevel every edge (soft chamfer = the clean TDS read). Nudge edges after.
- Work ONE component at a time (H to hide others). 4 components: torso, legs, arms, head. He starts with the arms.
- Delete one arm, origin to 3D cursor, MIRROR modifier → the other side for free. Torso: cut in half + mirror with CLIPPING on.
- Loop cuts to get faces, then "Extrude Faces Along Normals" + move/scale/rotate them = armor plates, cuffs, layered bands (frames 3:12–3:32: arm built as stacked bevelled slabs, each slightly wider than the arm, with chamfered edges + a shoulder pad flap).
- Bevel to round things, I = inset (panels/holes/gem seats), K = knife for odd shapes, Ctrl+Shift+B vertex bevel for eye holes.
- Head masks/hair-like shells: model from a PLANE in top view, trace, mirror, F to fill gaps, extrude up while scaling, proportional editing to fix, then SOLIDIFY modifier for thickness.
Applying to Phantom
- Body = traced R6 blocks with ~0.06 bevel (3 segments) + the rounded R15-style head; every accessory is its own bevelled solid that sits PROUD of the block (extrude-along-normals look): bracers = stacked bevelled slabs with a raised plate and an inset gem; boots = slab cuff + toe cap + knee plate; belt = band with a raised diamond buckle; tunic trim = raised strips.
- Left/right built once and mirrored (x → −x), torso symmetric except the brooch.
- Hair / hood / cape = shell geometry made from traced profiles + solidify (his "mask" method), not blobs.

## 2. Taser — "Create your own 3D avatar in Blender and Rig/Animate it in Roblox Studio" (VdvVgb0bj5M, 26:23)
Steps
- Studio: Rig Builder → R6 block rig, Export Selection as OBJ → import into Blender (it lands where the rig was; keep it at 0,0,0).
- Model each new part directly ON the imported limbs (he made a cube head/helmet, arm/leg pieces) so sizes and pivots match Roblox. Name objects to match the body parts.
- Materials/colours per part, then export each part (FBX/OBJ) and import into Studio with the 3D Importer; the pieces arrive as MeshParts.
- In Studio: line each MeshPart up with its R6 limb, make the original limb invisible (Transparency 1), and WELD each mesh to its limb (WeldConstraint/Weld; part0 = limb). Then the standard Motor6Ds (Neck, Shoulders, Hips, RootJoint) drive everything.
- Animation Editor (Avatar → Animation Editor) on the rig: keyframes on the R6 joints at the timeline, loop for idle/walk, set priority, publish to Roblox → asset id → put the id in an Animation object / Animate script.
Applying to Phantom
- Exactly our pipeline: 6 mesh skins on hidden R6 boxes (Skin_* + SkinWeld, Weld not WeldConstraint — Lune weld bug), the cloak on its own Motor6D so animations can swing it.
- Animations keyed only on the R6 joints (+ the Cape motor), built as KeyframeSequences in Lune, uploaded as Animation assets, ids put in KitRigs.Phantom.Animate.

## 3. Cyress — "How To Render Roblox Characters In Blender" (kpALOtLhX-Q, 17:21)
Steps
- Load the character into Blender (rig/starter rig), pose it with the armature for a dynamic pose.
- Camera: frame the character, 50–85 mm lens feel; a backdrop (floor/curved plane) or transparent film.
- Lights: an AREA light key from the front-side, a second area/rim from behind on the other side (orange outline circles in his frames ~12:20–13:00), soft strength; bump the key until the face reads.
- Render engine Cycles (he switches from EEVEE at 13:20), viewport denoising on, Filter Size ~1.5 px, Film → Transparent for a clean PNG cut-out, Color management (Filmic/AgX) so colours don't blow out.
- Final: Render → Save image as PNG; then put it on a background in an editor.
Applying to Phantom
- Renders = Cycles CPU, 2 area lights (key front-left warm-white, rim back-right icy blue) + soft fill, transparent film composited on a dark navy gradient, AgX/Filmic "Standard", slight 3/4 pose, contact shadow. Same light rig for the turntable/anim preview.

## Lessons from my own past builds (memory) that still hold
- Rejected before: v337 hid the hair inside the hood (the picture has the hood DOWN and long flowing silver→icy hair to the waist), blobby image-to-3D parts, flat back. The back must be as designed as the front.
- Hair Nguyen liked: many clumps with carved strand texture, not smooth blobs, not spikes.
- Textures ≤1024 per part, backface culling on, Weld (not WeldConstraint) in Lune, set TextureContent (not TextureID), check signed volume/normals per shell.
