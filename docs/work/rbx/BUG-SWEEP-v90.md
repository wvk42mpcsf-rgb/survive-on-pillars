# BUG SWEEP v90 (task af27aed3, Oct 11 2026 ~20:33-20:49Z)
Live: v90 on SOP Test (versionNumber 90). Rollback: republish TEST-v89backup.rbxl.
Checked: every server Script/ModuleScript (all remotes, round loop, water, data/receipts, kits, bots, loot, items, leaderboards), the client scripts added since the last sweep (SeraphWingFlap, FirstTimeHint, AbilityFeel, RollView roll flow, PillarCrumbling, BotChatClient, LoadingScreen), WaitForChild/FindFirstChild nil patterns, client respawn leaks, unused remotes. Compile: 275 scripts, only the 12 Flight fail. luau-analyze lint: 0 real issues.
Fixed: (1) round crash when a player leaves during pillar placement; (2) ghost "alive" player in the lobby = round can only end in a draw; (3) NaN knockback when two fighters overlap.
Evidence: bugfix/harness_v90_round.luau old 3 FAIL / new 0; v43+v58 round harnesses pass; live-tests/v90_smoke.luau 0 errors.
Needs Nguyen's OK: Necromancer charges from lobby resets; Magnet Pull pushes away; (older) movement anti-cheat; Keyboard Warrior keycaps on the server.
Harmless leftovers: unused remotes PurchaseTrail, SpectateEvent, CameraReset, KnockerEvent, SpendRoll.
