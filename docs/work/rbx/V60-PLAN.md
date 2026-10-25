# V60 PLAN (task 3891a096) — Nguyen approved 1:23 PM Oct 10
A) Judas always behind target, standable spot (raycast, shrink offset, ±30/±60), face target back
B) Close ShopPurchase coin route for 4 gamepasses (VIP/2X/SuperLuck/FastRoll)
C) Bot KOs count: elims, KO coins, Knock-3 quest (+similar), once only; bots earn nothing
D) Item cap 20 (determine what ~36 counts first)
Start: v59 live, working == v59backup (verified 17:24Z)
## Status
- [ ] read docs
- [x] read code (fresh dump /tmp/sweep/src59). Sources in bugfix/v60/{old,src}, spec bugfix/v60/spec.txt
DESIGN: A) KitAbilityHandler.doJudas: candidates angles {0,±30,±60} x dists {3.5,3,2.5,2,1.5}, then sides {±90,±120,±150,180}; raycast down, ground within 3 of target ground, no wall between; face target; none -> return false,"No safe spot!" (handler uses 2nd return as fail msg)
 B) ShopPurchaseHandler: item.type=="pass" -> return (no charge/grant). ShopService.buyWithCash: GamePasses key -> Shop.buyPass (Robux prompt)
 C) RoundSystem.removeParticipant bot branch: knocker=KnockTag:getLast(p.model); PlayerEliminated:Fire(nil, knocker, model) once (p.v60Credited). Listeners (CoinHandler 50, StatsTracker elims, DailyQuest elim) already handle nil target. SpectatorHandler (disabled) guarded.
 D) ~36 = items HELD per participant (5s grant to character, never used up). NEW SSS.ItemCap module MAX=20 (count Tools in Backpack+Character; pickup watcher drops extras back, CanTouch off 3s; toast "BackpackFull" throttled 15s). RoundSystem grant + CenterLootSpawner check cap. RoundUILocalScript shows toast.
- 17:32Z sources written (bugfix/v60/src), harness bugfix/harness_v60.luau: new 0 fails, old 14 fails
- 17:33Z v60 PUBLISHED (versionNumber 60). Next: smoke, backup, log, report
- 17:35Z smoke OK, TEST-v60backup saved, logged. Next: report to root
- 17:36Z REPORTED to root. TASK DONE.
