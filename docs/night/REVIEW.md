# SOP Test v250 — review + bug-fix pass (lane A, Oct 14 2026)

Scope: every enabled server Script/ModuleScript and the lobby/round client scripts of the live v249 place
(Shop internals, RoundSystem, ItemHandler hit/knock code, water and Flight packages read only where they touch remotes).
Method: every RemoteEvent/RemoteFunction handler read line by line; every DataStore/Marketplace/Badge/MemoryStore call checked
for pcall; per-player tables vs PlayerRemoving; connections made per round / per respawn; panel open/close paths; camera hand-back.
Disabled legacy scripts (…Legacy, RollViewV36-38, VisualPolish, LikeForReward*, PurchaseHandler, SpectatorHandler) skipped.

## Fixed in v250

| Sev | File:line (v249) | Bug | Fix |
|---|---|---|---|
| MED | ServerScriptService.KitHandler:46 | Equipping **Hot Potato, Web Shooter or Keyboard Warrior** threw `Attribute names must only use alphanumeric characters…` in the server Output every time (proven in Lune), so their "times used" in the Index never went up. | Key is `KitUseCount_` + name with non-alphanumerics -> `_` (one-word names keep the exact same key, so saved counts are unchanged). IndexView reads the same key. Also `kitName` must be a string. |
| MED | ServerScriptService.BattlePassClaimServer:162 | The Premium Battle Pass ownership re-check ran 5 s after join. If the save loaded later (session-lock wait up to 20 s, DataStore retries), DataManager then set `BattlePassPremium` from the save, so a buyer whose purchase save never landed lost Premium for that session. | The re-check now waits for `DataLoaded` (up to 120 s), then checks. |
| MED | StarterGui.RollUI.RollView:1019 | Any error inside the reel/reveal left `busy = true`, so the Roll button stayed on "Rolling..." until rejoin (RollUI does not reset on spawn). | The show runs in a pcall; `busy` always resets and auto-roll stops on an error. The server roll itself is unchanged. |
| LOW | ServerScriptService.CodesServer:27 | An error inside the handler left `busy[player]` set ("One sec..." forever); the code was marked used only after granting. | Mark used FIRST, then grant; handler wrapped in pcall that always clears busy. |
| LOW | ServerScriptService.BadgeManager:35 | A failed `AwardBadge` web call was never retried that session (cache marked before the call). | Un-mark on failure. |
| LOW | ServerScriptService.DailyRewardManager:103 | A failed grant rolled back the claim date but left the streak +1. | Streak rolled back too. |

## Polish (task 3): the "!" for Blessings / Items now survives a rejoin — DONE
- NEW optional save keys `hudSeenKits` / `hudSeenPotions` (strings). DataManager only reads them if they are strings and only
  writes them when set. Nothing else in the save changed; DataSaveCore untouched.
- NEW Script `ServerScriptService.HudSeenServer` (remote `HudSeen`): the client only says which panel it opened
  ("blessings" | "items"); the server builds the snapshot from ITS OWN data (InventoryManager kits / Potion_ attributes).
  isSane + rate limit 8/10 s; junk args ignored.
- HudSkin: at load it uses the saved snapshot if there is one; otherwise exactly the v249 behaviour, and that baseline is saved once.
- Lune proof (v250/harness_v250_save.luau, the REAL DataManager + DataSaveCore on a mocked store): a full save written by the
  v249 DataManager loads in v250 and re-saves IDENTICAL (deep compare, no new keys); the new keys round-trip; wrong-typed values
  are ignored. The original save-fix checks give the same results as on v249 (same 3 known harness-mock fails).

## Looked at and fine (no change)
- All other remote handlers: BattlePass claim/claim-all/purchase, ClaimDailyQuest, ClaimIndexMilestone, RequestInventory,
  InviteRewards, PerformRoll, UseKitAbility (NaN-guarded grapple), MeterItem, UsePotion, SOPSprint, ItemAction, SettingsUpdate,
  ClientErrorReport, Flight VFX remotes: type-checked, rate-limited, DataLoaded-gated, server-authoritative.
- DataManager / DataSaveCore: UpdateAsync + retries + session lock; failed load never saves defaults; BindToClose waits.
- LeaderboardManager, GlobalLuckService, InviteRewards group check: every web call in pcall.
- Per-player tables cleared on leave (AntiCheat, BP busy, Codes, Daily, Streak pairs, Sprint, KitAbility, Meter tools).
- Round loops (CenterLoot) exit on Intermission; WinnerCrown disconnects after 8 s; panels close on death / round start;
  win screen auto-closes after 7 s; kill cam always hands the camera back (timer + lost-target + round events).

## Noted, NOT fixed (low, or off-limits)
- LOW StarterGui.BlessingsGUI has ResetOnSpawn = true (every other panel is false): it is rebuilt on each respawn. Harmless today
  (closes on death anyway); left alone because BlessingsView may rely on the fresh build.
- LOW ServerScriptService.SprintServer:129 the remote path calls tick() without the pcall the Heartbeat path uses (an error would
  only drop that one request).
- LOW ServerScriptService.CenterLootSpawner:166 `player.Backpack` indexed directly in the orb's Touched handler; could throw in the
  instant a player respawns. Next pass: FindFirstChildOfClass("Backpack").
- OFF-LIMITS RoundSystem: a player who joins mid-round gets no round state until the next TimerUpdate (about 1 s). Not touched.

## Undo
Republish surviveonpillars-TEST-v249backup.rbxl, or restore the 9 originals from ServerStorage.SOPv250_Removed and delete
ServerScriptService.HudSeenServer (saves written meanwhile only gained the two optional keys, which v249 ignores).

## v251 follow-up
The three LOW items above (BlessingsGUI ResetOnSpawn, CenterLootSpawner Backpack, SprintServer remote pcall) are FIXED in v251. RoundSystem mid-round joiner gap still untouched (off-limits).
