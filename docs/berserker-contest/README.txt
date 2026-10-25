BERSERKER — Survive On Pillars (contest build, hand-built in Blender, Oct 24 2026)

FILES
- berserker.fbx            Roblox-ready: 6 R6 body-part meshes (Head, Torso, Left Arm, Right Arm, Left Leg, Right Leg)
                           + 3 ember glow meshes (Head_Glow, Left Arm_Glow, Right Arm_Glow). One material per mesh,
                           flat colours from a 64x64 palette texture (embedded; also berserker_palette.png).
                           Same axis/scale convention as the in-game Infinity/Kangaroo exports (forward Z, up Y, 1 unit = 1 stud).
- berserker_rigged.fbx     Same model as one skinned rig (bones at the R6 joints: Neck, L/R Shoulder, L/R Hip) with R6_Walk + R6_Run.
- berserker.glb            Rigged, multi-material, emissive ember, walk + run animations (opens in any glTF viewer).
- berserker.blend          Source: model, rig, actions.
- berserker_parts.json     Per-part tri counts, Roblox size in studs, and bbox-centre offset from the standard R6 part centre.
- berserker_r6_setup.luau  Command-bar script: places the imported MeshParts and builds the 5 standard R6 Motor6Ds with
                           C0/C1 corrected for those offsets, sets the glow pieces to Neon ember and welds them. NOT yet run in Studio.
- front/side/back.png, hero_34.png, berserker_sheet.jpg, fit_vs_dummy.jpg (Nguyen's Dummy.obj as blue wireframe over the model), turntable.mp4, walkrun.mp4, berserker_send.mp4

PALETTE (exactly 4 + peach skin): charcoal #34303A, crimson #C4232F, gunmetal #717B88, ember #FF6A12 (only emissive:
mask eyes + fist cracks). Skin (chin/biceps) peach #F2B48C.

FIT
- Built on the standard R6 layout (Torso 2x2x1 at centre, Head on the Neck at torso top, arms at +/-1.5, legs at +/-0.5).
- Arm pieces never cross |x| 1.035 studs from the torso centre, legs never cross the centre line, horns stay inside |x| 1.0,
  so default R6 walk/run (+/-1 rad swings), arms-forward and the R6 jump pose (arms straight up) do not collide
  (checked with mesh-intersection tests in Blender). Only overlap: the top of each leg sweeping into the belt, exactly like the
  default R6 legs do — hidden inside the torso.
- Note: oversized pieces make each MeshPart bigger than 1x2x1 etc., so Roblox centres it on its bounding box; the json offsets /
  luau script restore the standard joint pivots.

- berserker.blend also holds Nguyen's Dummy.obj (collection R6_Dummy_Reference, hidden), recentred on the torso: its 6 parts sit exactly on the build's R6 centres (head 1.2 cube at +1.5, arms 1x2x1 at +/-1.5, legs at +/-0.5/-2).
