# SOP Test code sweep, Oct 20 (8:45-9:05 PM ET), on live v380

Code only. No playtesting, no recording. Nothing was changed: no v381, v380 stays live (undo not needed; v380backup is the current file).

## What I checked
- All 28 server remotes (the messages a player's game sends the server): every one has the sanity check, a rate limit and type checks. Blessing use, item use, Tank Belly Flop aim (bad/NaN aim refused), grapple range, equip (refused mid-round, must own it), claims (mark first, then pay). No exploit found.
- Ran a Luau linter over all ~300 live scripts (old removed copies skipped). 4,500 warnings, all style or harmless. The few worth a look, checked by hand:
  - ItemsV2Client.lua:320 writes a stray global `cdParts` before its local is declared (line 386). Harmless: the cooldown bar is rebuilt every time and that bar is hidden anyway.
  - CandyTheme.lua:59-63 lists the Gear/Gift icons twice with the same ids. Harmless.
  - ItemsView.lua:150/284 "duplicate" useId is a forward declaration. Works.
  - ShopService.lua:108/114 odd `ok and nil or ...` return. Locked shop code, harmless, not touched.
- Player leaving: every server script that keeps per-player tables clears them on leave, except PurchaseHandler.lua:13 (a tiny per-player list kept until the server closes). Locked purchase code, harmless, not touched.
- Spectate when the watched player dies/leaves: handled (switches target or shows NO PLAYERS IN ARENA).
- Existing test suites (from the v380 gate): rise/splash/kill all pass, waterfx at its usual 3, harnesses at their usual counts.

## Items rule (verified)
- Live giving is RoundSystem: 1 random item at GO, then 1 every 10 s, picked evenly from the 25 tools in ServerStorage.Items (I counted 25 unique) = 4% each. No item rarities in what players get.
- ItemsV2Server.lua:68-90 still has an old rarity-weighted picker (Common 10 / Rare 6 / Epic 3) but nothing calls it (dead code). Bots that hold nothing at GO get an even pick (line 222). Left alone.

## Kill streaks: YES, live
- ServerScriptService.StreakServer (enabled) + StarterPlayerScripts.StreakClient (enabled), rules in ReplicatedStorage.SOPStreaks: DOUBLE KNOCK (2), TRIPLE KNOCK + BOUNTY (3), RAMPAGE (5), GODLIKE (10), bounty tag over the head and bounty cash to whoever knocks a bounty player off. Not touched by the sweep. → REMOVED in v381 (Oct 21 01:04Z, Nguyen's 8:59 PM ask): moved to ServerStorage.SOPv381_Removed, undo = v380backup.

## Other note
- KitAbilityHandler.lua:598: a blessing that fails (no target, out of range) gives its cooldown back (v44). If the rejected "cooldown refund" meant this, it is still live. Not touched.

## Bugs fixed
- None. I found no real player-breaking bug with a small safe fix in the time box, so nothing was published.
