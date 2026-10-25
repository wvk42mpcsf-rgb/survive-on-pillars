# KW v6 STATE (task 540c332a, started 20:44Z Oct 25)
Goal: apply Instinct's brief to v5 (fixes 1-4, 6-10, additions 11-18). Fix 5 SKIPPED: grey R6 dummy only (Nguyen 4:42 PM "Do gray dummy only rn").
Code: w/kw6/ (copied from kw-v5/w/kw5, renamed kw6*).
- 20:50Z copied code, editing timeline.
- 20:57Z timeline (kw6data): lit open + RGB ripple 0-1.15, kill 0.5, taunts 0.4 s apart 0.9-3.3 w/ push-in, 9 stickers 2.3-4.0, INPUT 4.93, rant -> 8.39, OVERCLOCK hold 8.43-9.48,
  CAPS 12.53 (stickers scatter), ENTER 14.0, crash 14.07, BSOD 14.6, ANGER 16.2, wind-up shake 17.3 (3 fr), P1 17.7, CAPS key on fist 18.15, HELD 18.8, P2 19.3, BOOM 20.1 (fist thru),
  SMASH 23.27, LEAK 24.73 (orbit letters back), PULL 26.23, FORM 27.0, GOLD keycap 28.37, REV 29.03, walk down keycap stairs 29.38-30.78, UI 30.93, SAY 32.53, SENT 34.16, ??? 34.91, END 37.67 (+1.6 hold).
  UI peak 84 ops/frame (v5 ~89). Full render running (w/kw6_video.mp4), audio /tmp/kw6.wav (own synth, make_audio6.py).
- 21:03Z MOCKUP DONE + reported (ask): keyboardwarrior_v6_send.mp4 (7.8 MB, 39.3 s = 37.7 + hold), video-only w/kw6_video.mp4, tile w/cmp/v6_tile.jpg. Brief: all items except 5 (dummy kept).
- 21:05Z PORT started: live check, kw6_port.py -> port/.
- 21:07Z live = v507 (md5 7766d45f, v508 404). PORT: 500 plates/84 sheets + final + UI = 167 textures, 305 layers, peak 85. normalize -> w/norm (167, none >1024). Fake-id KW harness run. Uploading 167 images (w/up.py -> kw6_ids.json, prefix kw6_). Emulated preview rendering.
- 21:12Z all 167 images Approved. Real build -> surviveonpillars-kw6.rbxl md5 cc4f7ed524456b1b16d7de04f70a089c. Smoke 2336/0 (2 changed, 102 locked identical). Harness all-7 955/0, KW 141/0 peak 85. Secrets clean (0 hits in 1168 scripts). lua/ + script_md5 tsv (1164 identical, 2 CHANGED, 2 ADDED). cmp running.
- 21:18Z cmp: luau vs emulated corr .986 MAE .024; vs mockup corr .980 MAE .025 (lowest samples on 2-frame ink/flash boundaries, as v5). port/v6_vs_port.jpg.
- FINAL: surviveonpillars-kw6.rbxl md5 cc4f7ed524456b1b16d7de04f70a089c, CHANGES.md, lua/, script_md5_v507_vs_kw6.tsv, kw6_ids.json (167 Approved), port/ (PORT-NOTES, layers.json, images, audio ogg, emulated preview, v6_vs_port.jpg). NOT PUBLISHED.
  Cleaned: w/up, out_fake, patched_bc, dump json, video-only render; kw-v5/w video+norm+out_real, kw-v4/w norm+out_real+dump. Kept kw-v3/w (base_live, base_bc, kw3 code) and kw-v4/w/fonts (kw6 imports them).
