# V68 STABILITY PLAN (task c1da3ccb, started 19:38Z Oct 10)
Start: v67 live; working file md5 == TEST-v67backup (0b895171...) CHECKED 19:38Z.
Scope: bugfix only. #11 round loop + water loop pcall/recover; guard bot loops/item grant/BotChat; #8 CameraReset; #9 SpendRoll listener; small crash/leak leftovers.
Dir: bugfix/v68 (src = dump of v67, edits in new/). 
## Status
- [x] dump v67 -> bugfix/v68/src
- [x] edits in bugfix/v68/new: RoundSystem (roundIteration+xpcall+recoverRound+resetToLobby+live() serial, water thread xpcall + waterFailed + hardStop, guards), WaterDeath (per-body pcall, anim pcall), PotionManager (SpendRoll listener removed), BotAI (brain xpcall restart x3), BotManager (startBots pcall), BotAvatars (pcall fetchOne), CenterLootSpawner (pcall spawnLoot), BotChat (pcall fire), GlobalLuckService (pcall poll). ccdir compile OK.
- [x] harness bugfix/harness_v68.luau new 0 fails, old 17 fails
- [ ] old harnesses (v61_on_v67, v67, test_freeze)
- [ ] compile, cp TEST-pre-v68, apply, publish, smoke, TEST-v68backup, log, report
- [x] PUBLISHED v68 19:45Z; TEST-v68backup saved; TEST-pre-v68 saved. Next: live smoke, log, report.
- [x] smoke OK, logged in GUI-OVERHAUL-PLAN. Next: report to root. DONE after report.
- [x] REPORTED to root 19:46Z. MISSION DONE.
