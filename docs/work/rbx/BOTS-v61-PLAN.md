# BOTS v61-v63 PLAN (task 6ce08dc2) — Nguyen 1:43 PM Oct 10: full bot overhaul
v61 brain+items (remove yellow balls, same items/use paths, no kits, beginner human); v62 avatars+names; v63 chat.
Start: v60 live; working == v60backup verified 17:44Z. Fresh dump /tmp/bots/src60. Work dir bugfix/v61/{old,src}, spec bugfix/v61/spec.txt.
Tools: cd work/rbx; ./lune run bugfix/dump.luau <rbxl> <dir>; ./lune run bugfix/apply.luau <spec>; ccplace.luau compile; live-tests/run_luau.py smoke.
## Status
- 17:44Z started, reading BotAI/BotManager
- 17:57Z v61 built: sources bugfix/v61/src (BotAI rewrite, ItemHandler.performItem + BotUseItem, KnockTag bot knocker=0 + LastHitBy, ItemCap.countModel, RoundSystem/CenterLoot bot items -> NEW BotBackpack module (ServerStorage.BotBackpacks), BotManager no spawn tool + SetNetworkOwner nil + clear backpacks). Harness bugfix/harness_v61.luau new 33/0 fails, old 7 fails; v60 harness on v61 0 fails; compile only 12 Flight. Model 1v1: avg player wins 81%.
- 18:00Z v61 PUBLISHED (61), live smoke OK, TEST-v61backup saved, logged. Next: report, then v62 avatars+names
- 18:58Z LOST ~55 min: avatar.roblox.com fetch got rate-limited (only 11/900 in 57 min). Don't bulk-fetch avatar API from this box; use thumbnails/catalog or batch endpoints instead.
- STEER 2:29 PM (Nguyen played v61): bots never visibly pull out items; need to fight more (attack bots+players), stay beatable. Avatars: varied, discreet, R15 OK. Names: messy varied real-looking, no single vibe.
- NOW: v61b brain fix (equip visible + aggression) as its own version FIRST; then v62 avatars+names.
- 19:00Z brain fix published as Roblox v62 (sources bugfix/v61b; BotAI only: hold items out, engage 60-85%, thoughts 1.4-5 s, ranges = server ranges, grapple x2, debug attrs BotEquips/BotUses + SSS BotEquipsTotal/BotUsesTotal). Avatars+names now = v63, chat = v64. Pre file TEST-pre-v62.
- 19:02Z v62 live check OK (14 uses/30s, tool in hand 85/90). backup saved, logged. Next: report, then v63 avatars+names (DON'T bulk-hit avatar.roblox.com per user)
- 19:08Z v63 (avatars+names) built: bugfix/v63 (NEW BotNames, BotAvatars [runtime GetHumanoidDescriptionFromUserId, 2075 donor ids, mix 3 donors], BotManager, SpectateController). harness_v63 10/10. Live pre-test of avatar module: 30 descs in 27 s, 11/11 models built.
- 19:11Z v63 PUBLISHED (63), smoke OK, backup, logged. Next: report; then v64 chat.
- 19:15Z v64 chat PUBLISHED (64), smoke OK, backup, logged. ALL DELIVERABLES DONE. Next: final report.
