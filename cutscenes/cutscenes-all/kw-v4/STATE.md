# KW v4 STATE (task fced2654, started 18:51Z Oct 25)
Plot (approved by Nguyen 2:44 PM): POV desk -> troll spam -> types "1v1 me kid" -> PC crashes on ENTER -> punch 1 small crack, punch 2 huge web
-> glass explodes, shards fly at the lens and STICK on the cutscene screen -> green light leaks through the cracks -> the stuck shards implode
into keycaps that slam into KEYBOARD WARRIOR -> v3-style reveal (real R6 dummy, god rays, CAPS crown) and the unsent message finally sends: "1v1 me kid." + SENT.
Code: w/kw4/ (kw4data timeline, kw4scene POV desk world (3D, monitor plane perpendicular to the view axis so chat UI maps by an exact 2D similarity),
kw4world world composite, kw4ui ScreenGui ops (same ops drive the mockup and the port), kw4 frame (reveal world = v3 kw3.world), make_audio4.py).
Arms: the real Dummy.obj arm meshes (Dummy2/Dummy3), POV. No heads.
Fonts: Rubik (Google Fonts OFL, downloaded to w/fonts) for chat/crash screen; v3 JetBrains Mono / Silkscreen for reveal.
Key times: flood ends 8.59, typed 12.86, crash 14.73, P1 18.88, P2 20.58, boom 21.38, leak 24.63, pull 26.08, title 27.96, reveal 28.91, end 34.89.
- 19:11Z first full mockup render running.
- 19:21Z MOCKUP DONE + reported (ask): keyboardwarrior_v4_send.mp4 (8.4 MB, 36.5 s = 34.8 + frozen hold), keyboardwarrior_v4.mp4 (full, with audio). Video-only render w/kw4_video2.mp4. Audio w/kw4/make_audio4.py -> /tmp/kw4.wav (own synth).
  Fixes during review: arm near-plane clip (clip arm length so back end depth >= 0.62), arm occlusion of emissive (mask), flashes keyed on REAL time (not the frozen impact time), keycaps slam by scale at their slot (no vertical drop overlap).
- 19:24Z live checked: latest md5 7766d45f (= v507), v508 does not exist. Port base = kw-v3/w/base_live.rbxl (v507) + apply (same result as kw3.rbxl with the KW modules swapped).
- 19:25Z PORT: kw4_port.py -> port/ (82 plate sheets + final + 50 UI = 133 textures, 173 layers, peak 31 layers). normalize.py -> w/norm. Uploading 133 images (w/up.py -> kw4_ids.json, prefix kw4_).
  NEXT: cs2d_build2.py w/norm KeyboardWarrior kw4_ kw4_ids.json w/out_real task=... gen=kw4_port.py+cs2d_build2.py src=kw-v4 nativehold=60 ; apply (apply_kw3.luau copy) base_live -> surviveonpillars-kw4.rbxl ver 508 modules KeyboardWarrior,KeyboardWarriorData1 ;
  smoke.luau base vs patched; test_cs2d_v497.luau all 7; dump2+cmp vs emulated + mockup; secrets scan; CHANGES.md; lua/.
- 19:33Z found: glyph atlases rendered whole in CS2D (cell-0 / kind) -> atlases now kind=sheet + blank cell 0, re-uploaded 2 atlases (old 2 ids unused).
- 19:38Z found: CS2D drops 1-frame segments -> title flash made 2 frames.
- 19:40Z FINAL: surviveonpillars-kw4.rbxl md5 3c45c031ea2d7a1cd4fd50ee9d4c44a0. Smoke 2336/0, harness all-7 955/0 (KW 141/0), cmp corr .987 vs emulated / .984 vs mockup, secrets clean.
  CHANGES.md, lua/, script_md5_v507_vs_kw4.tsv, port/ written. NOT PUBLISHED.
