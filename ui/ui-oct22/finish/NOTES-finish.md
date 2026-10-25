# SOP Test UI finish (v394 candidate), Oct 22 2026, finish lane (task c1a57e42)

Nguyen 8:05 AM Oct 22: "I want the shop white ngl but the rest of the stuff look better while black ... organize a lot of stuff if possible."
So: SHOP STAYS WHITE (ShopGui untouched, byte-identical to live), every other menu dark and consistent.

- Base: ui-oct22/surviveonpillars-TEST-v393-menus-candidate.rbxl (= live v391 + v392 Settings redo + v393 Roll/Blessings/Potions DarkSkin)
- Candidate: ui-oct22/finish/surviveonpillars-TEST-v394-finish-candidate.rbxl
- Rebuild: cd /home/user/tab/work/rbx && ./lune run ../../files/game/ui-oct22/finish/w/apply_v394.luau <v393.rbxl> <out.rbxl>

## What changed
One look-only LocalScript, DarkSkin v394 (finish/w/DarkSkin.lua), the SAME file in 7 menus:
- Updated (were v393): RollUI (Roll), BlessingsGUI (Blessings), InventoryGUI (Potions).
- Added: QuestsGUI (Quests drawer), DailyRewardsGUI (Daily Rewards), IndexGUI (Index), BattlePassUI (Battle Pass).
- No existing script edited. BattlePassView and RollView are locked (pass prompts) and stay byte-identical; the skin sits beside them.
- Rollback per menu: delete that menu's DarkSkin (it goes back to white). Whole rollback: republish v391.

v394 additions over v393 DarkSkin:
- Works on the Quests drawer too (root "Container", not a K.panel "Main").
- Plates the view repaints later (claimed days, done quests, greyed pills) go dark too; ones it paints a colour show the colour.
- Border strokes stay 2-4 even when the view sets them thicker later (Daily "today" ring was 5). Exception: Roll's gold landing ring keeps its pop (it's an effect, not a border).
- White edge fades (Battle Pass track ends) fade into the dark panel instead of showing white strips.
- Tidy: the Quests drawer's cream paper rolls + tab become the same dark plate as the other menus (gold roll-end caps stay as trim). Nguyen had already asked on Oct 14 to drop the paper effect.
- Organize check: title + X + panel centring are the shared kit's (K.panel) on every K.panel menu and pass the centring checks on 7 screens; plate corners clamp to 14, borders 2-4, same dark gradient + stripe backing + top glow on every dark panel. HUD button grid looked tidy (2x3 grid, even spacing), so HUD is NOT changed (byte-identical to live).
- Not changed: text, numbers, odds, pity, prices, rewards, what any button does, layout sizes/positions, fonts.

## Tests
- Smoke (finish/w/smoke_v394.luau, live v391 vs v393 vs v394): see finish/w/smoke.out.
- GUI harness (finish/w/harness_v394.luau, real candidate file in the emulator), 8 menus x 7 screens (pc, laptop, ipad, iphone15, se, android, console): finish/w/gui_v394.txt, outputs dumps/h_a_*.out.
  Known failures that are NOT from this change (identical on live v391):
  - Quests "scroll: rolls + ruled body + ruler ticks": stale check, the ruled lines were removed in v253 at Nguyen's ask.
  - Battle Pass "no non-ASCII text": the middle dot in "GLIDE · slow your fall" (text inside locked BattlePassView).
  - Battle Pass on phones (se/iphone15/android, and 6 labels on iPad): panel scales to 0.53-0.59 and 43-45 labels render under 8.5 px. Same on live v391; it's BattlePassView's layout (locked), and DarkSkin is look-only.
- Mock-ups: finish/compare-finish.jpg (before/after per menu, desktop + iPhone, plus all 8 dark menus side by side). MOCK-UPS, not game screenshots.

## Published
- 12:29Z Oct 22: Roblox version 392 (= this v394 candidate, md5 80fb5acea34634778810857cc81a88e7). Pre-check: live latest was version 391, byte-identical to local (md5 5bff7c53); version 392 downloaded back byte-identical; universe PRIVATE before and after.
- Rollback: surviveonpillars-TEST-pre-v394.rbxl (= version 391). Backup of new live: surviveonpillars-TEST-v392backup.rbxl. surviveonpillars-TEST.rbxl = version 392. Changelog entry added.

## Real client (Sober, alt SOP_Tester8), 12:35-12:50Z
- finish/real/{settings,roll,blessings,potions,quests,daily,index,battlepass,shop}.png + real-grid.jpg. Every dark menu opened and rendered dark, the Shop white; nothing broken, no missing panels. Nothing was claimed/bought/rolled (no alt data changed by this lane).
- Small things seen: Battle Pass track shows a sliver of the previous tier card at its left end (the old white edge fade used to hide it; it's dark now). The Quests drawer + tab hide during a live round by design (v257), so it was captured in the lobby.
