# Kit animation pipeline (SOP) — first used for SLOTH, Oct 18 2026

Everything lives in one per-kit spec; the same numbers drive the preview render AND the Roblox KeyframeSequences, so what Nguyen sees in the preview is what plays in game (checked numerically: Lune-built poses = Python FK to 3 decimals).

## 1. Author (Python, per-joint tracks)
- Work dir (Sloth): /home/user/tab/tasks/38cc10f7-15aa-4f87-a3b7-f8c5d3622a2c/w/
- `animlib.py` — easing set (sine/cubic/quart in-out, `back` overshoot, const), per-joint tracks with their OWN key times (overlap/offset between limbs is free), `shift()` for follow-through lag on loops, `bake()` to 30 fps.
- `sloth_spec.py` — the animations. Joints: root (RootJoint: pitch,yaw,roll + x,y,z studs), head (Neck), ra/la (shoulders), rl/ll (hips).
  Convention (character space, degrees): pitch + = limb swings FORWARD, torso/head tilts BACK; yaw + = turn to the character's LEFT; helpers R()/L() take (pitch, out-from-body, twist) and mirror the left side; T() = torso (pitch,yaw,roll,x,height,z).
  R6 can't bend knees: root height drop for a leg angle θ is 2·(1−cos θ) studs (feet stay on the floor).
- `fk.py` — exact R6 Motor6D math (standard C0/C1). Pose.CFrame for a motor = Q⁻¹·(T(pos)·R)·Q where Q = rotation part of that motor's C0; R = CFrame.fromEulerAnglesYXZ(pitch,yaw,roll).

## 2. Preview (Blender 4.2 headless, Workbench engine)
- `render_bl.py <frames.json> <outdir> BLENDER_WORKBENCH` — imports the kit's 6 part OBJs (avatars3d/<kit>/vN/parts, import with forward -Z / up Y, then apply transforms), sets each part's matrix per frame = B·(Anim·Rest⁻¹)·B⁻¹ (B: Roblox→Blender, character faces +Y in Blender), renders.
- Workbench (texture colour + studio light + shadow + cavity) ≈ 1 s/frame at 720×960 on this box; EEVEE works headless but ≈ 4.5 s/frame; Cycles far slower. Split frames across 3 processes (SKIPEXIST=1 START= STOP=), launch with Popen (no capture), never one blocking call.
- Lying/ground poses read badly from the 3/4-front camera — use a side camera for those segments (seq_hib.json).
- Label frames with PIL (FredokaOne: /home/user/tab/work/shopmock/fonts/FredokaOne.ttf), ffmpeg → preview.mp4 + contact sheet.

## 3. Into the game (as done for Sloth, v322)
- `build_ks.luau <baked.json> <outdir> [place.rbxl ServerStorage.KitRigs.<Kit>]` (Lune) — one KeyframeSequence per animation, a keyframe every 1/30 s (Linear), last keyframe named "End" (the R6 Animate script re-rolls idle variants and repeats on "End"). Pass the place + rig path so the rig's real Motor6D C0 rotations are used (KitRigs.* use standard R6 motors).
- Upload each .rbxm as an Animation through Open Cloud: `TASK=<id> python3 /home/user/tab/work/items/up.py out.json Name=Animation=path.rbxm ...` (content-type model/x-rbxm, creator userId 681077373 = the SOP Test universe owner, so the anims are allowed to play; key by vault handle, never printed). Moderation came back Approved within a minute.
- Wire into ServerStorage.KitRigs.<Kit>.Animate (a copy of the R6 Animate). GOTCHA: Lune can't write or read Animation.AnimationId in the place file ("missing default value"; the write is silently lost on save). So put the ids in the script's `animNames` defaults and REMOVE the idle/walk/run/jump/fall config StringValues from that Animate (the script only falls back to its defaults when the config is absent). Keep the original Animate in ServerStorage.SOPvNNN_Removed.
- The stock R6 Animate only ever plays "walk" (and re-plays it from move() every 0.1 s): to get a run, patch onRunning + move() to pick walk/run by speed (hysteresis) and scale playback with speed (Sloth: walk speed/18, run speed/24.75 since sprint = x22/16).
- Ability anims: a block in the same Animate that watches the player's ability attribute (Sloth: SlothImmune) — play enter (Action priority), freeze it on its last frame and fade the loop in over it, on end play the exit anim; stop everything on Died / character removed; set the legacy motors' DesiredAngle to 0 (PlatformStanding makes the old Animate wobble the limbs).
- Templates: files/game/anim/sloth/apply_v322.luau, Sloth.Animate.v322.lua, test_v322_sloth_anims.luau (place), test_v322_animate_logic.luau (runs the real Animate source against a fake character: right anim per state), v322_cloud_anims.luau (cloud server: KeyframeSequences + tracks load, keyframes = authored poses).
- Cloud (Open Cloud Luau execution) servers do NOT step animations or run LocalScripts: you can prove the assets load and the data is right there, not that they visibly play. A real-client playtest is the last check.
- Ship as a new version per files/game/NIGHT-RULES.md with lane A's pipeN.sh (write apply_vN.luau + extraN.sh from the previous extra, run pipeN.sh N with Popen, wait SUITEDONE, diff extraN.out vs the previous, touch goN → publish PRIVATE → backup → changelog → smoke).

## 4. Feet that don't slide (learned on Sloth v323)
- R6 legs are 2 studs from hip pivot to sole, no knees: one step covers at most 4·sin(swing) studs (24° = 1.6, 46° = 2.9, 50° = 3.1).
  Ground speed = 2 × step ÷ cycle length × playback. Check it BEFORE picking playback: Sloth v322 walk covered 2.2 studs/s at 1.0x vs 18 studs/s real (slid ~14 studs per step).
  A truly slide-free 12 studs/s walk needs ~4 steps/s; for a lazy kit accept ~60–65% coverage at ~2.7 steps/s.
- `stride_v323.py` builds a looping walk/run with: stance foot moving LINEARLY backwards (solved per frame with fk.py, targets centred on the hips,
  not the HRP, because the torso lean moves the hips), the swing leg the mirror of it, root height = whatever keeps the lowest foot corner on y=0,
  and a body roll toward the stance leg (rollA 6–7°) so the swing foot is the higher one (a waddle). GOTCHA: rolling a leg "out" (R()/L() 2nd arg)
  LOWERS that foot (the hip pivot is at the leg's inner top edge); don't use it to lift the swing foot.
- `slip_eval()` = the honest number: mean world speed of the lowest foot's sole while the HRP moves at the real speed, × step time = studs of slip per step.
- `render_slide.py` (side camera following the body over 2-stud stripes + a post every 10 studs) for before/after videos; frames json per part = World·Rest⁻¹.
- Playback in the Animate scales linearly with speed (walk speed/12·2.0, run speed/16.5·1.6) so the slip ratio stays the same when items slow/boost him.

## 5. Lessons from Sloth v324 (Nguyen's phone playtest of v323)
- ITEM HOLD ANIMS FIGHT KIT ANIMS. Every item idle (ItemDefs.Anims R6, Action priority) keys BOTH arms; LBowIdle/LSlingIdle/SpearIdle/BoxIdle/SwordIdle
  also key Torso (and Head) at rest with weight 1. Result in game: torso + head frozen while the legs walk ("head stays in place"), and any kit
  anim at the SAME priority (Action) blends 50/50 with them (Hibernate at 88 deg + item at 0 deg = he reclined ~45 deg). Ability/pose anims that
  must win: Action4. Locomotion while such an item is held: a body-only copy (root+head authored at 2x, Action, weight 1) blends 50/50 with
  the item's zero pose = the normal motion (Sloth.Animate.v324.lua, "FREEZERS"); turned off while an Action2/3 item anim (draw/swing) plays.
- Masks: build_ks_v324.luau writes Pose.Weight 0 (identity) for joints not in the anim's mask (and the HRP placeholder), like Studio exports.
  Use it for upper-body one-shots (Land) so the legs keep walking.
- Run must follow the sprint STATE (player attribute "Sprinting"), not a speed threshold: a phone thumbstick rarely gives full speed.
- Fall: wait ~0.2 s airborne before switching (short step-offs keep walking) and keep the fall pose close to neutral (no splayed legs);
  play a short Land squash only after a real drop (>0.35 s).
- Ground contact with the REAL meshes, not R6 boxes: ground.py (posed OBJ verts, HRP at y=3) -> min_y per frame; lying poses solved so the
  torso back touches y=0; clamp lifts any frame that would go through the floor. Lying pose seen best from a side camera.
- Highlights: a Highlight's FillTransparency < 1 tints over the whole texture and reads as "see-through"; use outline-only for status cues.
- Props for poses (pillow): a hidden Part welded to the HumanoidRootPart (anchored during the ability) at the floor spot, shown by the
  server FX script (replicates), not by the client Animate.

## 6. Lessons from Sloth v325 (Nguyen's phone playtest of v324)
- CHECK THE MESH SPLIT, not just the anims. A "stuck / disconnected leg" was geometry: when the v3 avatar was cut into R6 parts by boxes,
  everything of the right slipper sticking out past the right leg's 1-stud box (2,516 tris, x 0.87-1.05) went into the TORSO mesh, so it
  stayed under the hip while the leg swung. Quick test: verts of Torso.obj below the hip line (y < 2) must be ~0. Fix: split those faces
  into their own mesh (same UVs/texture as the torso), pad its bounding box to the leg's box centre so it imports at the leg's place, weld
  to the leg like Skin_<leg>; re-pad the torso to its old bounds (tiny corner tris) so Size/CFrame stay identical (w/ split.py in task 6b05adfc).
- Mesh upload = an FBX as a Model asset (ec66de93 up.py), download the model (dl.py) and clone its MeshParts; Lune reads MeshContent fine.
- Item-hold body layer: use an EXACT 1x copy of the locomotion's Torso+Head (arms/legs Weight 0) at Action2, not a 2x copy blended 50/50
  at Action (head doubled for holds that don't key the head, surges while the item re-fades its hold, weight-dependent). Step aside for the
  item's own Action2+ anims at once (AnimationPlayed), come back 0.3 s later; re-sync its clock only on a real drift (>0.2 s).
- Turn-in-place shuffles must be off while an item is held (aiming turns the character constantly -> idle/walk flip-flop).
- A Highlight adorns the whole model: a prop that must not glow (pillow) goes outside the character (Workspace folder, weld kept) for the duration.
- Preview with items: render_v325.py + the real item MeshParts (download each mesh, v2 mesh files) placed with the R6 grip
  (RightArm * CF(0,-1,0) * Rx(-90) * Grip^-1; left-hand items via HoldRoot: LeftArm * CF(0,-1,0) * Rx(-90) * Rz(cant)).
