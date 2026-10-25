# V50-HUD-PLAN (worker task 05444230; Nguyen 11:28 AM Oct 10: outer HUD redesign + Quests polish)
Start md5 working = TEST-v49backup = 063b468a6244cc78146794d4b5c12b97 (OK).
v50 = HUD grid + Spectate + top-left strip; v51 = Quests panel (colorful cards, wide pills, XP icon); v52 = other outer widgets.
Icons: gpt-image-2.5 via gateway, budget ~$6. Files: files/game/hud/v50/. Contact sheet icons_sheet.jpg -> root FIRST.
## Status
- [x] icons - [x] sheet - [x] uploaded - [x] v50 PUBLISHED 15:44Z (backup TEST-v50backup)  - [ ] v51  - [ ] v52
- 15:37Z icons generated (12, gpt-image-2.5 edit, refs shop/final cat_dice,cash1,cat_star,luck2x; reqs tasks/05444230.../gen/*.json).
  raw files/game/hud/v50/raw, trimmed 512 files/game/hud/v50/icons/. Sheet sent to root. Upload -> files/game/hud/v50/asset_ids.json (log /tmp/v50_upload.log)
- FINDINGS: top strip = HUD.DailyRewardsButton(x214)/IndexButton(266)/Icon(318) 48px y8. "?" = ControlSystem.HelpButton (top-right 1,-20,0,20).
  "22 7.." = HUD.CurrencyContainer (cash box) which DeviceLayout.layoutLobby moves to top-right on phone (1,-60,0,8 @0.55). Collide on his phone.
  HudSkin v16 = StarterGui.HUD.HudSkin (LOOK palette, skinTile). Harness pattern: harness_v16_hud.luau / harness_v27_spectate.luau (lib_harness, L.mountGui).
- 15:43Z all 12 uploaded+Approved: files/game/hud/v50/asset_ids.json (copy files/game/hud/asset_ids.json for the renderer).
- v50 sources bugfix/v50/src/{HudSkin.lua,DeviceLayout.lua} (old: bugfix/v50/*.old.lua). pre-v50 backup saved.
  HudSkin: ICON map, lip, glint, press squish, top tiles (skinTopIcons), RewardsDot restyle. DeviceLayout: layoutTopBar (after layoutLobby).
  harness bugfix/harness_v50_hud.luau <phone|notch|portrait|ipad|pc> <none|api> [0=before]: ALL PASS x10 (15:45Z). Before (portrait) reproduces his overlap.
  NEXT: render sbs, apply (spec bugfix/v50/spec.txt via bugfix/apply.luau), compile, publish, smoke, backup, log.
- STEER 15:46Z (root): landscape grid top row collides with Roblox's top-bar pill (render). Make the grid start below TopbarInset in landscape (DeviceLayout.layoutLobby phone branch top = max(TopInset, TopbarInset.Max.Y)+8). Do in v52, mention in report.
- 15:47Z NGUYEN REJECTED v50 look (root steer). ROLLED BACK: TEST-v49backup republished = Roblox versionNumber 51 (content = v49).
  NEW PLAN: next build = v52 (versionNumber 52) = v49 + (a) old icons/tiles kept, (b) Roll -> single BLACK/WHITE die in the OLD icons' semi-realistic
  bold style (2-3 candidates -> files/game/hud/v51/dice_candidates.jpg to root BEFORE building), (c) layout fixes only: v50 layoutTopBar
  (DeviceLayout) + landscape grid below TopbarInset; top strip keeps OLD icons. NO Quests work (root asking him about "arrow thing").
  v50 sources still in bugfix/v50 (HudSkin v50 NOT to be used). Old HUD art: files/game/hud/src/*.png (roll.png = arrow).
- 15:47Z steer 2: style target = OUR v15 SHOP pass art (files/game/hud-ref-oct10/STYLE_TARGET_shop.jpg); shop v12 art = files/game/shop/v12/ (asset_ids_v12.json:
  hero_earth, vip=ic_vip_trim, autoroll red, fastroll, luck2x...). New set in that style; keep v49 tiles; sheet files/game/hud/v51/icons_sheet.jpg w/ shop icons beside, BEFORE building, wait for approval.
- 15:48Z steer 3: PAUSE (Nguyen "Wait"). No renders/builds/publishes. 3 dice candidates (sophud51-dice_a/b/c, old-icon style refs) were already submitted before pause -> files/ (move to hud/v51/raw).
  Waiting for steer; if none by ~16:03Z, report where stopped. Render spend so far ~ $0.75 (15 x ~$0.05 est).
- 15:47Z steer 4 RESUME icons only: shop-pass style (refs shop/v12 ic_hero_earth, ic_vip, ic_luck2x, ic_fastroll). 10 renders sophud52-* submitted
  (pass, blessings, settings, items, spectate, daily, index, freerolls, roll, roll_b); shop basket = keep existing hud/src/shop.png.
  -> files/game/hud/v52/raw, sheet files/game/hud/v52/icons_sheet.jpg with shop clover+globe in corner. NO build/publish until root approval.
  Planned build (after approval): HudSkin = v49 + icon swap only (old tiles); DeviceLayout = v50 layoutTopBar + landscape grid top below TopbarInset.
- 15:50Z sheet sent to root (hud/v52/icons_sheet.jpg). Uploading v52 icons (prep) -> files/game/hud/v52/asset_ids.json. DeviceLayout v52 src written (bugfix/v52/src: v50 layoutTopBar + phone grid below TopbarInset, fixed double TopInset).
- 15:51Z steer 5: v52 set TOO REALISTIC. Calibrate: 3 icons (sword, die, gear) x2 variants at Shop-basket simplicity (refs hud/src/shop.png + luck2x) -> hud/v52/calib/, sheet hud/v52/calib_sheet.jpg to root. No full set/build until OK. <$0.50.
- 15:54Z calib sheet sent (hud/v52/calib_sheet.jpg). calib icons hud/v52/calib/{sword,die,gear}{1,2}.png (1=2-tone, 2=3-tone); prompt = CSTYLE in tasks/05444230.../gen/c_*.json (refs hud/src/shop.png + shop/v12/ic_luck2x_trim.png).
  WAITING for his pick. Then: render star/backpack/eye/calendar/book/gift at that level (same prompt, T1 or T2), sheet, OK, upload, build v52:
  HudSkin = make_hs52 pattern (v49 HudSkin + ICON swap in skinTile + top icons Image swap), DeviceLayout = bugfix/v52/src/DeviceLayout.lua (ready),
  harness bugfix/harness_v52_hud.luau (ready, untested). Earlier shop-style v52 icons (hud/v52/icons, rejected as too realistic) uploaded to hud/v52/asset_ids.json - DON'T use.
- 15:55Z he rejected both calib rows ('Neither bro neither'). STOP: no renders, no build. Hold for steer ~15 min, else final report. v49 (Roblox v51) live.
- 15:58Z steer 6 RESUME: benchmark = v49 Items backpack (hud/src/items.png) + roll arrow material (hud/src/roll.png) as refs. Regenerate pass(symmetric front), blessings, shop(basket+details), roll(white die black pips, arrow's gloss), settings(perfect round gear), spectate eye. Items KEEP. Same outline weight on all icons + one UIStroke value for all tiles. Sheet hud/v52/icons_sheet2.jpg (mock grid real size next to his current grid). No publish until OK. Budget ~$1.50.
- 16:02Z set2 made (refs hud/src/items.png+roll.png; reqs gen/s2_*.json): raw hud/v52/set2/, finals (trim, pad 0.86, outline normalized to 18px@512 via native_outline+dilate) hud/v52/set2/final/
  (pass, blessings, shop, roll, roll2, settings, items=normalized v49 backpack, eye, binoculars, spyglass). Sheet hud/v52/icons_sheet2.jpg sent. Uploading -> hud/v52/set2/asset_ids.json.
  WAIT for OK + picks Roll A(roll)/B(roll2), Spectate A eye/B binoculars/C spyglass. Then build v52: HudSkin = v49 + icon swap for ALL 7 (incl items normalized) + faceStroke one value;
  top strip: old icons (no new ones requested) ; DeviceLayout = bugfix/v52/src/DeviceLayout.lua.
