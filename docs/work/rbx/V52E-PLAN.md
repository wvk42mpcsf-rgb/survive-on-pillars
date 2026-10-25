# V52E easy fix (task 01cf0aac) — started 16:04Z
Goal: keep v49 icons, even out icon outlines (PIL), one tile border value, Roll = die cut from shop art. Before/after -> files/game/hud/v52e/before_after.jpg -> root. NO publish until OK.
- 16:05Z TEST.rbxl md5 == v49backup (063b468a). v49 HudSkin = bugfix/v52/HudSkin.old.lua (faceStroke 3.5 INK on all tiles already). harness: bugfix/harness_v50_hud.luau (arg3=0 -> rbxl HudSkin), render_lib2.render(dump,png)
- 16:08Z icons normalized: files/game/hud/v52e/icons/{pass,blessings,shop,settings,items,spectate,roll_die}.png. Outline target 2.1pt at display size, colour INK (21,19,31).
  measured before (px@420 canvas): pass12 sword11 shop20 gear23(eroded to ~20) items10 eye19 ; die = shop/v12/ic_roll1_v4b_trim.png (the shop's own 1-roll die) padded to 0.92 like roll.png, outline 12->23.
  Tile borders: v49 HudSkin faceStroke already 3.5 INK on all 7 tiles + Spectate (measured 8px/side on his screenshot) -> no code change needed except icon ids.
  before_after.jpg sent to root. render: work/rbx/render_v52e.py <dump> <out> [fakemap]. WAIT FOR OK.
  STEP B: upload 7 pngs (upload_images.py), HudSkin = v49 + set Image ids for the 7 buttons (by panel label / SpectateIconPanel), harness, publish, smoke, TEST-v52backup, log.
- 16:17Z steer: he likes it. Tweaks before publish: (1) spectate eye: clean centered iris+pupil+shine (PIL); (2) gear perfectly round/even (PIL redraw); (3) basket 2-3 small details. -> before_after2.jpg with closeups. No publish till OK.
- 16:21Z tweaks done: icons/{shop (3 slots/face + handle wrap), spectate (iris/pupil redrawn centered (211,214) + 1 shine), settings (procedural 8-tooth round gear, make_gear)}.png. before_after2.jpg sent. WAIT FOR OK, then STEP B (apply_v52e.luau ready: old id->new id map json).
- 16:22Z APPROVED (settings = first-easy-fix evened original gear, re-saved). STEP B running: upload -> files/game/hud/v52e/asset_ids.json
- 16:26Z uploaded+Approved (hud/v52e/asset_ids.json, map bugfix/v52e_map.json). Lune can't read Image -> swap at runtime in HudSkin (bugfix/v52e/src/HudSkin.lua, V52E_ICONS). harness bugfix/harness_v52e_hud.luau: phone/notch/ipad/pc ALL PASS; portrait = pre-existing v49 top-bar overlap only. pre-v52 backup saved. NEXT apply spec, compile, publish.
- 16:28Z DONE: published v52, smoke OK, TEST-v52backup saved, logged in GUI-OVERHAUL-PLAN. Report sent.
