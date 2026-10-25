# V65 NAMES PLAN (task 742c0ab0) — Nguyen 3:09 PM Oct 10: "names like actual Roblox users"
Root decision: NO real usernames on bots. Learn real distribution, generate lookalikes, drop any that exist as real accounts.
Start: v64 live; working == v64backup verified 19:10Z (md5 fc69be86...).
Name module today: ServerScriptService.BotNames (bugfix/v63/src), API next()->(user,display), valid(n), reset(). BotManager calls BotNames.next().
Work dir: bugfix/v65/{old,src}, data in work/rbx/names65/ (sample.jsonl = username,displayName only).
## Steps
1 collect sample (users.roblox.com/v1/users POST batches of donor ids + random ids; groups members) -> names65/sample.jsonl
2 model (char n-gram) + display-name rules -> gen.py; eyeball test
3 pool 3000 -> drop existing via v1/usernames/users -> names65/pool.json
4 BotNames.lua = pool ModuleScript; harness_v65; compile; publish; smoke; backup; log
## Status
- 19:11Z started
- 19:15Z sample 10,794 real names (names65/sample.jsonl; groups members + v63 donor ids). Model: char 4-gram (backoff minctx3) trained on clean valid names, resampled to real (len, trailing-digit-run, underscore) joint dist; display: 49.4% same, 0.4% case, 3.6% letter-chunk of user, rest 3-gram on real 'other' displays. Blind test 26/40 (near chance).
- 19:18Z existence check running (~25% of candidates exist -> dropped). Module template in kernel; harness bugfix/harness_v65.luau written.
- 19:23Z v65 PUBLISHED (65), smoke OK, backup saved, logged. DONE; final report sent.
- 19:24Z v66 = v65 + filter fix (no bot/npc in names) PUBLISHED, smoke OK, TEST-v65backup overwritten with v66 build.
