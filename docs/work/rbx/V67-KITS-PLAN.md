# V67 KITS PLAN (task 5259a0f8) — Nguyen 3:27 PM Oct 10: "Yeah do Tank, then swimmer should be 5 sexojds and #5 too"
Exactly 3 changes: Tank 0.65x knockback (all sources, helper) + desc; Swimmer water 4s->5s + text; Necro charge on bot KO (last-pusher credit).
Start: v66 live; working == v65backup md5 b9be439d verified 19:28Z. TEST-pre-v67 saved.
Work dir bugfix/v67/{old,src}, fresh dump /tmp/src66.
## Status
- 19:28Z started
- 19:32Z edits applied (spec bugfix/v67/spec.txt, 15 REPLACE). Necro: matched REAL player rule (every death -> +1 to every in-round Necro), via Necromancer.BotEliminated BindableEvent fired once per bot from RoundSystem bot branch
- 19:33Z compile: only 12 Flight. harness_v67 new 19/19 PASS (old fails 10). harness_v61_on_v67 33/33 (1v1 player wins 66%). NEXT: publish
- 19:34Z PUBLISHED Roblox version 67. TEST-v67backup saved. NEXT: live smoke
- 19:36Z smoke OK (module level), logged in GUI-OVERHAUL-PLAN. DONE; report sent.
