# V53 top-left strip + cash box (task 2bbbbf72) started 16:28Z
Goal: even outlines of calendar/book/smiley (v52e method), no-overlap layout strip+?+cash (TopbarInset), cash pill restyle. before/after hud/v53/before_after.jpg -> root FIRST. No publish till OK.
Start from TEST-v52backup. Ref screenshot files/game/hud-ref-oct10/topleft_v52.jpg
- 16:32Z v53 src: bugfix/v53/src/{HudSkin.lua (V53_TOP placeholders V53_DAILY/INDEX/FACE, AmountView 22.7K, badge), DeviceLayout.lua (v52/src + ? centred)}. harness bugfix/harness_v53_hud.luau <dev> api [0] (env V53_* ids) ALL PASS 5 devices. icons hud/v53/icons/{daily,index,face}.png (ink recolor; thickness was already ~20px@420 = grid). render: render_v52e.py dump out /tmp/v53_fakemap.json
- 16:32Z STEER: book+smiley keep; CALENDAR needs gloss/shading like book (PIL edit). before/after needs close-up row: cal old|cal new|book|smiley.
- 16:34Z calendar gloss done (PIL make_cal2 -> hud/v53/icons/daily.png). before_after.jpg (portrait+landscape+closeups+cash) SENT to root. WAIT FOR OK.
  STEP B: upload hud/v53/icons/{daily,index,face}.png -> hud/v53/asset_ids.json; final HudSkin = v53/src/HudSkin.lua with V53_DAILY/INDEX/FACE replaced by real ids; spec REPLACE HudSkin + DeviceLayout (old = v52e/src/HudSkin.lua? NO: old = current rbxl source, see v52e/spec.txt pattern; DeviceLayout old = v50/DeviceLayout.old.lua); harness with env V53_*=real ids.
- 16:40Z APPROVED. Doing step B (check portrait grid/spectate on small phone first). THEN v54 = Quests tab (see root steer 16:39Z: per-quest colours, wide pills, XP icon from existing art first, before/after to root first).
- 16:42Z v53 PUBLISHED (versionNumber 53), smoke OK, TEST-v53backup, logged. NEXT: v54 Quests.
## V54 QUESTS TAB (steer 16:39Z) — plan
His words 12:39: "do your magic on the quests thing, the same way you did the shop". Ref files/game/hud-ref-oct10/quests_panel.jpg. Style = live Shop (PSX gradient cards + sunburst, white Fredoka thick black outline, lime CTA, red-pink X, shared header).
- each quest its own colour (orange/pink/green); done = same colour dimmed + big check (not grey); reward row = bigger, wider, even pills; XP icon (existing art first, else ONE icon from shop refs).
- look-only (QuestsView logic untouched), same position/open-close, CLAIM = lime CTA. before/after files/game/quests/v54/before_after.jpg -> root FIRST, wait OK.
- process: pre-v54 from v53backup, compile, harness, publish, smoke, v54backup, rollback = TEST-v53backup.
- 16:45Z v54 src bugfix/v54/src/QuestsView.lua (old v54/QuestsView.old.lua), harness bugfix/harness_v54_quests.luau <dev> [0=before] ALL PASS portrait/phone/ipad/pc. XP icon = existing v50 XP badge 98735241979275 (Approved). before_after files/game/quests/v54/before_after.jpg SENT. WAIT OK. Spec: REPLACE StarterGui.QuestsGUI.QuestsView.
- 16:57Z v54 PUBLISHED (versionNumber 54), smoke OK, TEST-v54backup saved, logged. TASK DONE.
