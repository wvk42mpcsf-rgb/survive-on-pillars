# Chronos (new Tripo figure) — split + animations (Oct 22, 2026)

Coordinates: Roblox studs, torso centre = origin, +X = his right, +Y up, front = -Z.

## Stage 1 — fix (w/fix.blend, fix.jpg, fix-ghost.jpg)
- Tripo mesh chronos-new.glb (4,997 tris, 1 material, 4K BaseColor + Normal + Metal/Rough) rotated to face front, scaled x6.154 (torso = 2 studs tall),
  torso+legs squashed front-to-back x0.75 (1.48 -> 1.11 studs deep); arms, head, hand and staff untouched. No texture/colour change.
- Hourglass = the approved stage5 one (Halo/HaloGlass/HaloHands), scale 0.857, front face at Z +0.52 (0.04 into the belt), centred on spine, Y -0.95..0.85.
- Defects: welded body is one closed shell, no holes, no flipped normals. 3 microscopic loose triangles near the right eye left as is.

## Stage 2 — split (split/)
Parts: Head, Torso, LeftArm, RightArm, LeftLeg, RightLeg, Staff, HourglassRelic (.fbx + .obj each), Chronos_split_assembled.fbx (all 8 placed).
parts.json = tris, bounds, mesh pivot, SkinWeld C0/C1 to the R6 part, R6 Motor6D C0/C1, Staff Motor6D, Hourglass Weld.
Textures: tex/Chronos_BaseColor_1024.png (all 7 body parts share this atlas; 4K original also there), Normal/Metalness/Roughness 1024 for SurfaceAppearance,
HourglassRelic_atlas.png (gold | glass tint | cyan). Nicer optional Roblox build of the relic: sand as Neon #00F0FF, glass as Glass material.

## Stage 3 — animations (anim/)
KeyframeSequences (R6 joint poses: Torso via RootJoint, Head/Neck, Right/Left Shoulder, Right/Left Hip, plus Pose "Staff" under Right Arm for the
Staff Motor6D): ChIdle 4.0s loop, ChWalk 1.0 loop, ChRun 0.7 loop, ChJump 0.5, ChFall 0.8 loop, ChLand 0.5, ChCast 0.6 (Temporal Stasis windup:
levitate + right hand raised + sharp snap at 0.52s), ChStasisHold 2.0 loop (hover during the freeze), ChRelease 0.5, + ChBodyIdle/Walk/Run (legs+torso only, Action2).
Files: <Name>.json (same format as w/p2 anims_rbx.json: frames[t].poses[Part] = Pose CFrame x,y,z,R00..R22), <Name>.rbxm, ChronosAnims_v2.rbxmx (Folder of all 12).
30 fps keys, Linear easing. If the rig keeps the old Motor6D name "Cane" for the staff, rename Pose "Staff" -> "Cane".
The +6 stud rise in the cast is the ability code's job (the animation only lifts 0.35); preview.mp4 simulates the code rise for viewing.

## Clipping check (vertex test on the split meshes, every keyframe)
- ChIdle: arm-top into torso side max 0.03 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChWalk: arm-top into torso side max 0.03 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChRun: arm-top into torso side max 0.06 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChJump: arm-top into torso side max 0.34 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 4, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChFall: arm-top into torso side max 0.42 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChLand: arm-top into torso side max 0.15 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChCast: arm-top into torso side max 0.32 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 0, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChStasisHold: arm-top into torso side max 0.34 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 2, legs crossing the centre seam: 0, staff through body/head: 0/0
- ChRelease: arm-top into torso side max 0.33 studs (hidden inside the shoulder), arm verts poking out through robe front/back: 1, legs crossing the centre seam: 0, staff through body/head: 0/0
Staff foot vs ground (y=-3.09): idle -3.04..-2.99, walk min -3.08, land min -3.05, run min -2.93 (never more than ~0.0 below).
