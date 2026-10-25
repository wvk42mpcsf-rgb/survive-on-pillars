# NIGHT SHIFT OCT 11 — REPORT (living doc, updated after every version)
Task c0456c1a. Start 04:05Z (12:05 AM ET). Live at start: v72. Place: SOP Test only.

## Versions published
- v73 (04:19Z) save + daily fixes. What/why/evidence: see GUI-OVERHAUL-PLAN v73 line. Rollback: republish TEST-v72backup.

- v74 (11:06Z) perf: water-bar events 1201->141/rise, leaderboard name lookups 300->10 and writes 80->16 per 5 min, air meter writes 401->81 per refill, button animators idle-free. Rollback: republish TEST-v73backup.
- v75 (11:13Z) visual: winner gets a real crown instead of a gold ball (pic: files/game/nightshift/v75-winner-crown-before-after.jpg). Rollback: TEST-v74backup.
- v76 (11:20Z) crown redone after review: upright wedge points, gems on the tips, one gold (pic: files/game/nightshift/v76-winner-crown-before-after.jpg). Rollback: TEST-v74backup (ball).
- v77 (11:24Z) visual/QoL: gold light beam over the centre loot so it can be seen from every pillar (pic: files/game/nightshift/v77-loot-beam-before-after.jpg). Rollback: TEST-v76backup.
- v78 (11:27Z) crown polish: solid points that look the same from every angle, smaller gems seated in the tips (pic: files/game/nightshift/v78-winner-crown-before-after.jpg). Rollback: TEST-v77backup.
- v79 (11:29Z) rollback of v78: back to the v76 crown (cleaner), loot beam kept. Same bytes as TEST-v77backup.

## Exploit pass (done 11:08Z): no new exploit needing a fix. Audited every server remote (UseItem, UseKitAbility, PerformRoll, SelectKit, DailyRoll, UsePotion, ShopPurchase, BattlePassClaim/Purchase, ClaimDailyReward, ClaimDailyQuest, ClaimIndexMilestone, RedeemCode, InviteRewards, LikeReward, SkipVote, SettingsUpdate, Flight VFX remotes): all check DataLoaded, rate limits, server-side prices/rewards, ownership, InRound/RoundFrozen; owner commands locked to uid 681077373. Client-trusted by design (Roblox has no server API): like/favorite reward (500 cash once per account) and Free Rolls invite/like steps (10 rolls per 24 h).

## Mobile/iPad pass (11:28Z): no fix needed for the lobby HUD. The current DeviceLayout + HudSkin were run at 6 sizes (375x667 small phone, 390x844 portrait, 844x390 phone, 932x430 notch phone, 1180x820 iPad, 1920x1080 PC; harness night/harness_mobile_hud.luau). Results: no overlaps between the top strip, cash, help and the icon grid; everything on screen; labels at least 11.7 pt. The one FAIL is an old v53-only asset-id check. Each panel (shop, pass, blessings, items, settings, daily, index, quests, roll) was already checked at phone/iPad/PC by its own harness when it shipped (v15-v29). Small note: the "?" help button is 34x34 on phones (below the 44 pt guideline); it still taps fine.

## Honest note
- The shift stalled 04:24Z-11:02Z: a local test command with no timeout hung for 6.6 h. Nothing was lost; nothing shipped in that window. Every command now runs under a timeout.

## Counts
- perf problems found + fixed (measured): 4
- bugs/exploits found: 4 real (save race, fragile leave order, daily day display, like-reward save) · fixed: 4 · retracted after checking: 1 (daily streak math was fine: Luau date-only os.time = noon)

## Needs Nguyen's OK
- Server-side movement anti-cheat (speed/fly/teleport checks): none exists; adding one risks kicking laggy players, so it's his call.
- Keyboard Warrior keycaps are animated on the server (~200 property changes per frame while air-walking, sent to every player). Moving the animation to each client would cut that to ~0, but it's a rewrite of his effect.

## Save torture (covered in v73): harness_n73_save.luau runs the REAL DataManager + DataSaveCore against a mock DataStore with scripted latency. It covers an autosave in flight + purchase + leave, LIFO and FIFO leave order, sync save after an in-flight autosave, and shutdown with saves in flight. OLD (v72): 7 fails (lost coins/potion, stale lock, kits wiped under FIFO). NEW: 17/17. Live: temp-store DataSaveCore round trip OK.

## Not done (time lost to the stall)
- Live soak with bots on real servers. Luau execution sessions don't run Scripts (no RoundSystem/players), so it needs a custom in-task round driver; not built.

## Next up
- client bug sweep (RoundUILocalScript, SpectateController, KitAbilityUI) for nil/stuck UI states
- live bot soak driver (BotManager + BotAI + ItemHandler run inside an execution task) to count real engine errors per round


## Day shift (task d042c39c, from 11:29Z Oct 11)
- v80 (11:40Z) client bug sweep: stuck water blur/tint/red after dying in the rising water; ELIMINATED popup cut off by the 0.6 s respawn; result card lost for Kangaroo/Tank/Seraph winners; ability tooltip stuck; spectate stuck on "Waiting for round..."; overlay leak. Evidence: harness_v80_round.luau / harness_v80_water.luau (old fails, new passes), live smoke 0 errors. Rollback: TEST-v79backup.
- v81 (11:42Z) "?" help button 44 pt on phones/tablets (was 34). Harness at 6 sizes: no overlaps. Pic: files/game/nightshift/v81-help-button-before-after.jpg. Rollback: TEST-v80backup.
- Bot soak driver (11:45Z): NOT feasible as a live fight soak. Luau execution tasks don't simulate physics (RunService:IsRunning() = false; Run()/StepPhysics need Plugin capability, measured), so bots spawn but never move or fall. What it did check: the real BotManager+BotAI filled 12 pillars and started AI 8 rounds in a row, 96 bots, 0 errors, 0 warnings (live-tests/soak/). A real soak needs a Studio session or real players.
- v82 (11:48Z) visual: ELIMINATED popup shows where you placed ("#4 OF 12", gold "SO CLOSE! #2 OF 12"). Pic: files/game/nightshift/v82-elim-placing-before-after.jpg. Rollback: TEST-v81backup.
- v83 (11:53Z) centre popups on one line (ELIMINATED / WATER IS RISING / SUDDEN DEATH no longer wrap their last emoji onto a 2nd line), placing seated under it. Pic: files/game/nightshift/v83-popup-one-line-before-after.jpg. Rollback: TEST-v82backup.
- v84 (11:54Z) new-player QoL: a "HOW TO PLAY" card (Knock everyone off their pillars! / Last one standing wins! / how to use an item on this device) in the lobby while the round gets ready, only for the first 3 rounds a player plays. Look-only. Pic: files/game/nightshift/v84-how-to-play-hint.jpg. Rollback: TEST-v83backup.

### Day shift summary (ended 11:54Z, Nguyen back at 7:53 AM ET)
Live = v84 on SOP Test. Every version: TEST-pre-vN / TEST-vNbackup in files/game, a line + rollback in GUI-OVERHAUL-PLAN.md, live smoke 0 script errors.
- Client bugs found + fixed (v80): 6 (stuck water blur/tint/red after dying in the rising water; ELIMINATED popup cut at 0.6 s by respawn; result card lost for Kangaroo/Tank/Seraph winners; overlay ScreenGui leak per death; ability tooltip stuck; spectate stuck on "Waiting for round..."). Popup wrap fix (v83).
- Read and found OK: SpectateController camera/cleanup, KitAbilityUI cooldown/meters, SoundSystem/SoundManager re-run (PlayerGui reset removes the old music folder), PanelHud + SopUI close-on-death, RoundUILocalScript state machine.
- Not fixed, dead code (left alone on purpose, since enabling them would ADD effects he's never seen): ScreenTransition and LowHealthWarning parent Frames straight to PlayerGui (no ScreenGui), so they never render. DamageNumbers / DamageShake / CombatFX / WeaponTrails only hook CharacterAdded from a script that starts after the character exists, so they never fire.
- Bot soak: not possible on Roblox's execution servers (no physics). Spawner/AI start verified 8 rounds / 96 bots / 0 errors.

### Next up (for root / next worker)
1. Wait for Nguyen's live test notes on v80-v84 (watch for: water blur after drowning gone; ELIMINATED + placing on one line; winner card with Kangaroo/Tank/Seraph; how-to-play card on a fresh account).
2. Ask him: turn the dead effects on (damage numbers / hit shake / low-health flash / round-start fade), yes or no? Each is one small version.
3. Roll/reveal polish on RollView (no odds change). Needs its own harness; RollView is 1000+ lines.
4. 3D readability (pillar edges / water) needs an in-game screenshot from him first. No 3D renders of the place here.
5. Still on the needs-OK list: server movement anti-cheat; Keyboard Warrior keycap animation moved to the client.
- v85 (Oct 11 ~12:01Z, task 882386d3, Nguyen asked 7:59 AM): crosshair "+" off on all devices via StarterGui.CrosshairUI attribute CrosshairEnabled=false (CrosshairBuilder exits early, normal cursor on PC). Turn back on: set it true. Live smoke 0 errors. Rollback: TEST-v84backup.
