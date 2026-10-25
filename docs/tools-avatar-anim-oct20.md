# SOP tools pass 3 — avatar + animation + recording tools (Oct 20, 2026)

Asked for: real tools and websites that make avatars and animations faster and better, plus better screen recording. All checks were done live on Oct 20. **[V]** means I read the vendor's own page or API schema. **[U]** means unverified (from a search snippet or my own knowledge). I spent $0, signed up for nothing and logged into nothing.

**The big finding: we don't need any new accounts.** Tab's fal access already reaches Meshy, Tripo, Rodin, Hunyuan3D v3, Trellis 2, Hunyuan Part, OmniPart, Meshy rigging + its 697-clip animation library, Tripo rigging and Hunyuan Motion (text-to-motion). I confirmed every endpoint below exists on fal and read its input schema.

Prices come from each fal model page's own metadata. The exact unit (per generation vs per second) is [U] unless the page states it in words.

---
## 1. AVATAR / 3D

| Tool (fal id) | What it does that matters for SOP | Price | Here? |
|---|---|---|---|
| **Hunyuan3D v3** `fal-ai/hunyuan3d-v3/image-to-3d` (already used) | **Multi-view input**: `input_image_url` + `left_image_url`, `right_image_url`, `back_image_url` [V]. Right now we feed one front picture, so the model *guesses* the back of the hips and legs. Front/side/back concept views (made with the image model from the same design) should remove most of that guessing. Also `generate_type: LowPoly` with `polygon_type: quadrilateral` [V], and `Geometry` (untextured) for fast shape checks. | $0.375/gen [V page text] | yes (API) |
| **Meshy 6** `fal-ai/meshy/v6/image-to-3d` | `model_type: smart-topology` = "Meshy-T2 for clean, natively **separated parts**" [V schema text]. Also `lowpoly`, `topology: quad`, `target_polycount`, `symmetry_mode: on`, `pose_mode: a-pose/t-pose`, plus optional `enable_rigging` + `enable_animation` in the same call [V]. Separated parts and forced symmetry go straight at our seam and leg problems. | unit 0.8 → ~$0.80/gen [U unit] | yes |
| **Tripo H3.1** `fal-ai/tripo3d/h3.1/image-to-3d` | `quad: true` returns a quad FBX [V]. `face_limit` sets the face budget, and `geometry_quality: detailed` is available. | page metadata 0.01/unit [U real cost] | yes |
| **Rodin v2 (Hyper3D)** `fal-ai/hyper3d/rodin/v2` | `quality_mesh_option` 4K/8K/18K/50K **Quad** [V], `TAPose` (forces T/A-pose) [V], `geometry_file_format: fbx` [V]. 4K Quad is close to the Roblox part budget out of the box. | unit 0.4 [U], some add-ons "cost triple" [V] | yes |
| **Trellis 2** `fal-ai/trellis-2` | Our current fallback. | $0.25 at 512p [V] | yes |
| **Hunyuan Part** `fal-ai/hunyuan-part` | **Splits an existing mesh** into parts from a 3D click point (`point_prompt_x/y/z`). It returns 3 candidate masks with IoU scores [V]. Test it on a finished body: click the left thigh and get the left-leg piece, instead of hand-cutting in Blender. Experimental. | $0.04 [V meta] | yes |
| **OmniPart** `fal-ai/omnipart` | Part-aware image-to-3D. It outputs the mesh **already in segments** (zip of parts), and `parts: "0,1;3,4"` merges segments [V]. Could produce head/torso/arms/legs as separate meshes. Experimental. | $0.20 [V meta] | yes |
| SAM 3D Body `fal-ai/sam-3/3d-body` | Photo → 3D human body. Meant for realistic people, so low payoff for chunky blessings. | $0.02 [V] | yes |
| Tripo rig `fal-ai/tripo3d/rig` | Auto-rig with `rig_type` biped / **quadruped** / avian…, and `spec: mixamo` gives Mixamo-named bones [V]. | $0.30/rig [V] | yes |
| Meshy rig `fal-ai/meshy/rigging` | Auto-rig a humanoid GLB → rigged FBX/GLB plus basic walk/run [V]. | $0.20, +$0.12 per animation clip [V] | yes |
| Meshy direct API (Remesh, UV Unwrap, Auto Split) | Meshy's own API also has Remesh (5 cr), UV Unwrap (5 cr) and **Auto Split** (10 cr) [V docs.meshy.ai/en/api/pricing]. It would need a Meshy account + key, which isn't registered here. Their `lowpoly` model retires Oct 30, 2026 [V]. | paid plan | needs sign-up |
| Mixamo (mixamo.com) | Free auto-rig + huge mocap library [U: free with an Adobe ID]. Browser only and needs an Adobe login, so I didn't use it. Meshy's 697-clip library on fal covers the same need. | free | login needed |
| AccuRIG (Reallusion) | Free auto-rigger, desktop Windows app [V page]. | free | no |
| Kaedim / CSM / Sloyd / Luma Genie | Not on our vendor list. Kaedim = paid human-assisted; Sloyd = parametric props [U]. | — | no |
| **Blockbench** (web.blockbench.net) | Free open-source blocky modeler, runs in a browser [U license GPL]. Good for Nguyen sketching a blessing shape by hand. For us it's a GUI with no API, and our Blender pipeline already does the same job. | free | browser GUI only |
| Roblox **Avatar Auto Setup** (Studio) | Rigs, cages and skins a model into an avatar in minutes [V docs], but it's **R15 only** (devforum thread asks for R6 support [U]). Studio only. | free | no (Studio) |
| Roblox/roblox-blender-plugin (GitHub, MIT) | Blender → Roblox upload over Open Cloud [V search]. We already upload over Open Cloud, so it's nice to know but not needed. | free | yes |

**Avatar recipe I'd try first (≈$1–2 a character):**
1. The image model makes front + side + back views of the same concept.
2. Run Hunyuan3D v3 multi-view **and** Meshy 6 `smart-topology` + `symmetry_mode:on` + `a-pose` side by side.
3. Pick the cleaner one. Use Hunyuan Part to propose the 6 cuts, then tidy in Blender.

The point is fewer hand-made seams on legs and hips.

---
## 2. ANIMATION

**Moon Animator 2**: confirmed a **Roblox Studio plugin**. The Creator Store lists it at "$19.99, on sale 33% off" [V search snippet of store page]. It can't run on our box because there's no Studio here. No web version exists.

| Tool | What it does | Cost | Here? |
|---|---|---|---|
| **Meshy animation library** (via `fal-ai/meshy/rigging` with `animation_action_ids`, or Meshy 6 `enable_animation`) | 697 mocap presets (id 0 = Idle) [V schema text: range 0–696], applied to a rigged humanoid and returned as FBX/GLB. Real motion-capture timing: jumps, landings, flops, punches, flying poses. Then we retarget onto R6 (below). | $0.20 rig + $0.12/clip [V] | yes |
| **Hunyuan Motion (text-to-motion)** `fal-ai/hunyuan-motion` | Prompt in ("big belly flop dive onto the ground", "kangaroo double hop"), **FBX** out, 0.5–12 s [V schema]. Good for custom blessing moves that no library clip has. | unit 0.08 [U unit] | yes |
| **Our own Blender R6 retarget script** | The glue. See the method below. | free, ~1–2 h to write | yes |
| Cautioned "RBXMonkey" Blender-Animations-Plugin (GitHub, **GPL-3**) | Blender addon + free Studio plugin, with live sync Blender ↔ Studio, rbxl/rbxm import, easing kept [V README]. The Blender half runs here. The Studio half is for **Nguyen's PC**: he could open our Blender animations in Studio and tweak them. Its devforum companion is a free "R6 IK+FK Blender rig v2.5" [V search]. | free | half |
| Roblox Studio Animation Editor + **Animation Capture (body from video)** | Free and built into Studio. You upload a video of yourself → keyframes [V docs/animation/capture]. Whether it supports R6 is [U] (the docs only describe "an entire character"). | free | no (Studio, Nguyen's PC) |
| MegMo Animator (Studio) | Converts R15 animations/emotes to R6 inside Studio [U YouTube]. | ? | no |
| Cascadeur | Has a Linux build [V download page], but the **free tier exports `.casc` only** [V plans page], so no FBX out. It's also a GUI app that needs OpenGL. | Indie paid | no |
| DeepMotion Animate 3D | Video → mocap in a browser. Free credits are earned by labeling data; freemium allowance is small [V/U]. Needs an account. | small free | sign-up |
| Rokoko Vision / Create | Video → mocap in a browser, 30 s/month free [V search of rokoko.com]. Text-to-motion too. Needs an account. | free 30 s/mo | sign-up |
| Plask, Move.ai | Similar video mocap, accounts needed, free tiers unverified [U]. | — | sign-up |

**How to put humanoid motion onto R6 (6 rigid parts), in Blender headless:**
- Map the parts: Torso ← chest/spine (keeps root translation, so hops keep their height), Head ← head bone, each Arm ← **shoulder→hand vector**, each Leg ← **hip→ankle vector**.
- Use the vectors, not the upper-arm/thigh rotation. R6 limbs can't bend, so the direction from joint to end of limb is what the eye reads.
- Convert to Motor6D-local rotations (Shoulder/Hip/Neck/RootJoint).
- Then make it look pro:
  - multiply rotation angles ×1.2–1.5 so the poses are stronger
  - decimate to keyframes on the extremes (contact / anticipation / peak / overshoot)
  - add one overshoot frame past each peak, with easing
- Export through our existing KeyframeSequence path. Open Cloud also takes Animation uploads as .rbxm [V usage-assets doc, "files edited outside Studio might not upload"].

**Ranking for stronger blessing animations soon:** (1) Meshy library + retarget script, (2) Hunyuan Motion for custom moves, (3) Nguyen tweaking in Studio via RBXMonkey or Moon. Everything else needs accounts or Studio.

---
## 3. RECORDING / CAPTURE (Sober on Linux, no GPU)

Current script: x11grab 1280x720 at 10–30 fps, libx264 veryfast **crf 27**, then cropped to 960x720 and **squashed to 800x600 at crf 28**. Two lossy passes plus the downscale make the clips soft.

Concrete upgrades (all ffmpeg, already on the box):
1. **Record near-lossless**: `-c:v libx264 -preset ultrafast -crf 16 -tune zerolatency` (ultrafast costs the least CPU, so Sober gets more of it). Only compress once, at the end.
2. **Deliver 1280x720 crf 20, `-preset slow`**. Skip the 800x600 squash, because a phone screen shows 720p detail fine.
3. **Zoom crops**: `crop` + `scale=…:flags=lanczos` on the character box, giving a 2x close-up next to the full frame (`hstack`). Before/after comparisons can use `hstack`/`vstack` of two clips, labeled with drawtext.
4. **Auto-highlight**: `select='gt(scene,0.25)'` or a motion-energy pass (`-vf "select=gt(scene\,0.2),metadata=print"`) to find the hop/flop moment and cut ±2 s around it automatically.
5. **Smoothness**: `minterpolate=fps=60:mi_mode=mci` on short clips. It turns a 15–20 fps no-GPU capture into smooth slow-mo (fine for previews; label it "interpolated").
6. **GIFs**: ffmpeg `palettegen` + `paletteuse=dither=sierra2_4a` (built in). Or gifski (imageoptim/gifski, tiny binary [V GitHub]), which gives the best-looking GIFs. An MP4 preview usually looks better on iMessage anyway.
7. OBS: on Linux without a GPU, OBS is the same x264 encoder with more overhead. wf-recorder is Wayland only and our display is X11 (:99). So neither helps; ffmpeg x11grab is already the right tool.
8. The faster route is still the "viewer/turntable" idea (tooling-research-oct20.md). Nguyen passed on it for now, so it's just noted here.

---
## 4. What Nguyen could do on his own PC (Studio)
- Moon Animator 2 ($19.99 on sale [V snippet]), or the free built-in Animation Editor, to polish a blessing animation by eye. Pair it with the free RBXMonkey plugin to pull our Blender animations in and send tweaks back.
- Animation Capture: film himself doing the move, upload the video in Studio → keyframes (R6 support [U]).
- Studio's own play-test recording/screens of a blessing, if he wants a quick look before I test.
