# Night shift findings (task c0456c1a) — candidates, verify before fix
Read so far (server): DevKitGrant, DataSaveCore, DataManager, LeaderboardManager, KitHandler, KitManager(part), InventoryManager, ItemHandler, AntiCheat, CombatUtil, KnockTag, ServerUtil, KitAbilityHandler, RoundSystem.
## Candidates
- F1 PERF LeaderboardManager.safeGetName uncached: 30 GetNameFromUserIdAsync per 30 s per server. Fix: cache by userId.
- F2 PERF RoundSystem water rise fires RoundUIEvent "WaterLevel" every 0.1 s to all clients for ~120 s even when value unchanged. Fix: fire only on change (check client use).
- F3 DATA DataManager: autosave UpdateAsync in flight can land after leave/release save -> overwrite with older snapshot + re-stamp lock. Fix: per-player save serialization (queue) in DataManager (DataSaveCore untouched).
- F4 DATA ProcessReceipt returns PurchaseGranted before save completes (DataSaveNow async). Consider sync save via BindableFunction.
- F5 KitAbilityHandler blink: no wall/barrier raycast (check which kit uses blink).
- F6 DATA (latent) InventoryManager clears playerData on PlayerRemoving; DataManager leave-save reads kits from it. Works only because signals fire LIFO (verified live: 4,3,2,1) and gather is synchronous. Harden: delay clear; save gathers first.
- F7 RETRACTED (os.time date-only defaults hour=12, verified live -> server streak math OK). REAL part: client DailyView/DailyRewardHandler show streak+1 even after a missed day, server gives day 1. WAS: DailyRewardManager.getNextStreak: diffDays = floor((now - lastMidnight)/86400 + 0.5) -> claiming after 12:00 UTC next day = 2 -> STREAK RESETS. Fix: diff between date midnights.
