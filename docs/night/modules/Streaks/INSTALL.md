# SURPRISE: KNOCK STREAKS & BOUNTIES — install (lane C, Oct 14 2026)
Design + why: night/SURPRISE.md. Mockup (NOT a Roblox screenshot): preview-streaks.png.
Back-to-back knock-offs in one life: DOUBLE KNOCK! (2), TRIPLE KNOCK! (3), RAMPAGE! (5), UNSTOPPABLE! (7), GODLIKE! (10)
slam banners on your screen; at 3 you become the BOUNTY (gold "BOUNTY 50" tag over your head, seen through walls,
+25 per extra knock, max 250), and the server hears about it. Knock the bounty holder off = you get the cash (with the
same Double Coins / VIP multipliers as KO coins). Falls with nobody credited = the bounty washes away. Bots count as victims
only (can't hold or claim bounties).

## Files -> where they go (all NEW, nothing replaced, no edits to existing scripts)
| File | Instance | Class |
|---|---|---|
| SOPStreaks.lua | ReplicatedStorage.SOPStreaks | ModuleScript (rules + Config: tune or zero the cash here) |
| StreakServer.lua | ServerScriptService.StreakServer | Script (creates RemoteEvent ReplicatedStorage.SOPStreakEvent) |
| StreakClient.lua | StarterPlayer.StarterPlayerScripts.StreakClient | LocalScript (banner + news chip) |

## Depends on (unchanged)
ServerScriptService.PlayerEliminated (BindableEvent RoundSystem fires: (victimPlayer, knocker) and (nil, knocker, botModel),
credited to the v229 last hitter), ServerScriptService.ServerUtil (addCoins), player attributes InRound, Pass_DoubleCoins,
Pass_VIPPass. It only listens: knockback force, hit detection, cooldowns, kill credit and RoundSystem are untouched.
New player attributes: KnockStreak, Bounty (not saved; per life). The news chip sits under the round timer (y 104 design px,
scaled by DeviceProfile.HudScale); lane A may move it to wherever the revamped RoundUI puts its callouts.

## Tests (Lune)
```
cd /home/user/tab/files/game/night/modules
/home/user/tab/work/rbx/lune run Streaks/tests/test_streaks.luau   # 26 checks
```
Rules (banners, bounty values, callouts only at 3/5/7/10, pass multipliers); bot + player knocks count; 2 -> banner,
3 -> bounty 50 + tag + "you're the BOUNTY"; 5 -> RAMPAGE + 100 + server callout; claim pays 200 with Double Coins exactly
once and is never also "washed away"; a bounty that falls uncredited washes away and pays nobody; self-knocks never count;
a credit after you're out doesn't start a streak; a mid-round body swap (kit morph) keeps the streak and moves the tag;
each round starts clean; no warnings.

## Not play-tested
Banner timing/size on real devices and the bounty tag over real avatars were checked by code + mockup only. No sound yet
(add the game's own "reward" sounds from SoundManager on the banner if Nguyen likes it). Undo: delete the 3 instances.
