# KW v7 STATE (task 1134e107, started 21:25Z Oct 25)
Goal: v6 + Instinct's 7 changes (approved by Nguyen, relayed by the SOP group Tab). Base kw-v6. Length stays ~39 s.
Code: w/kw7/ (copied from kw-v6/w/kw6, renamed kw7*). Render: w/run_render.py. Audio: w/kw7/make_audio6.py (placeholder synth).
- 21:28Z code copied. Timeline unchanged from v6 (no length change; all 7 fit into existing time).
- 21:33Z edits done:
  1 CAPS LOCK key lifts out of the desk keyboard at T_LIFT=T_ANGER+0.1 (socket left empty, glowing), rises + grows with RAGE (RAGE now fills by T_CAPFIST), launches at T_CAPFIST (0.2 s) onto his fist, leads punch 2 (kw7ui.caps_state; kw7scene draw_keyboard socket).
  2 stair keys press down (0.3) and light when a foot lands (kw7.py press7/_sp7/_set_lights).
  3 after landing: slow head tilt (T_LAND+0.25, 0.9 s), folds arms (+1.15 s), one foot-tap at T_SENT-0.04 that presses the pedestal key all the way (kw7.py _ds7/_parts7).
  4 ??? reply much bigger (RUB 96), placed left of his line (190,470); SENT -> READ at T_REPLY+1.25 (=36.16 s). Frozen final frame shows READ + big ???.
  5 last title keycap stays green (kc_R); ring/flash/speed-line centre at the last key now green. Gold only on the LEGENDARY edge.
  6 WPM pinned at 999 / OVERCLOCK from T_OC until the crash (no drop to 000).
  7 ability card redrawn 612x244 at 1:1 (title 56, body 31 bold, passive 21).
- Mockup render running -> w/kw7_video.mp4, audio /tmp/kw7.wav.
- 21:37Z MOCKUP DONE + reported (ask): keyboardwarrior_v7_send.mp4 (7.8 MB, 39.3 s = 37.7 + hold). PORT started: live check, kw7_port.py -> port/.
- 21:40Z live = v507 (md5 7766d45f, v508 404). PORT: 501 plates/84 sheets + final + UI = 167 textures, 305 layers, peak 85. norm -> w/norm (none >1024). Fake-id KW harness 141/0. Reusing 119 Approved v6 ids (byte-identical images: world_00-39, UI); uploading 48 new (world_40-83, final, card, reply, read) via w/up.py -> kw7_ids.json.
- 21:43Z 48 new images Approved (119 reused v6 ids). Real build -> surviveonpillars-kw7.rbxl md5 cae23e4764c52118cd3810d283212143. Smoke 2336/0 (2 changed, 102 locked identical). Harness all-7 955/0, KW 141/0 peak 85. Secrets clean (0 hits in 1168 scripts). lua/ + script_md5 tsv (1164 identical, 2 CHANGED, 2 ADDED).
- 21:49Z cmp: luau vs emulated corr .987 MAE .024; vs mockup corr .978 MAE .025 (lowest on the 2-frame ink boundary at 23.33 s, as v6). port/v7_vs_port.jpg.
- FINAL: surviveonpillars-kw7.rbxl md5 cae23e4764c52118cd3810d283212143, CHANGES.md, lua/, script_md5_v507_vs_kw7.tsv, kw7_ids.json (167 Approved: 119 reused, 48 new), port/ (PORT-NOTES, layers.json, images, audio ogg, emulated preview, v7_vs_port.jpg). NOT PUBLISHED.
  Cleaned: w/up, out_fake, patched_bc, dump json, video-only render, sbs; kw-v6/w norm + out_real + cmp json (kw-v6 rbxl/mp4/lua/ids/port kept).
