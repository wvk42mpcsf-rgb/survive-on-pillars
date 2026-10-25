# BUGFIX v43+ PLAN (worker task 70aa0737, Oct 10 2026) — fixes BUG-AUDIT-v42.md per Nguyen 10:04 AM "fix all of it"
Start: working file md5 9b0af398e3c2b3b8ee58cc8441183fa9 == TEST-v42backup (verified).
Sources: v42 dump in work/rbx/bugfix/v42src/ (dump.luau <rbxl> <dir>). Patched sources per version in work/rbx/bugfix/vNN/.
Per version: cp TEST.rbxl -> files/game/surviveonpillars-TEST-pre-vNN.rbxl; apply; compile (ccplace.luau); harness; publish; smoke; cp -> TEST-vNNbackup.rbxl.
Publish: cd work/rbx && TASK=70aa0737-7152-4657-ac24-fc4840f6b0d4 PLACE=124238640493920 UNIVERSE=10770059892 FILE=... bash publish.sh
Smoke: TASK=... python3 live-tests/run_luau.py live-tests/vNN_smoke.luau

VERSIONS / STATUS
- v43 (critical): #1 items id->tool map + items/abilities target bots; #2 water kill after rise + DRAW 30 s after rise; #3 block SelectKit/PerformRoll in round. STATUS: PUBLISHED v43
- v44: #4 cooldown refund + "No target!" toast + Judas nearest fallback; #5 one speed system (SpeedService module); #8 shield/fortify/sloth immunity. STATUS: PUBLISHED v44
- v45: #6 roll auto-equip only if rarer; #7 Phoenix from water-kill paths; #13 crown after respawn; #14 necro prune + skeletons fight. STATUS: PUBLISHED v45
- v46: #9 favorite via AvatarEditorService; #10 daily UTC; #11 Free Roll in Daily panel; #12 delete kill streak. STATUS: PUBLISHED v46
- v47: #15 AFK require order; #16 skip vote recount/AFK excluded; #17 item loop nil guard; #18 settings save field; PurchaseTrail inert. STATUS: PUBLISHED v47
Don't touch: TEST_MODE/bot fill, odds, prices, pity, item spawn rate, Chronos weight. Never rename/remove save keys; DataSaveCore intact.

LOG
- v43 PUBLISHED (versionNumber 43). New SSS.CombatUtil (getTargets/inRadius/nearest: InRound players + Workspace.Bots). ItemHandler: ITEM_TOOL id->tool map,
  InRound check, all targeting via CombatUtil (bots too), BounceTrap glow-nil error fixed. KitAbilityHandler: knock/pull/slow/judas hit bots; Judas: aimed
  out-of-range -> nearest in range. KitHandler: SelectKit/PerformRoll ignored while InRound. RoundSystem: drownCheck() also after the rise; DRAW_AFTER_RISE=30
  -> "DRAW! Nobody won this round" (no rewards), countdown on TimerUpdate; Died re-hooked on CharacterAdded. Harness: bugfix/harness_v43.luau 30/30 (v42 fails 16),
  bugfix/harness_v43_round.luau 11/11 (v42 fails 8 = the hang). Mock: bugfix/srvmock.luau; patcher bugfix/apply.luau <spec>. Smoke live-tests/v43_smoke OK.
  Rollback: republish TEST-v42backup.rbxl.
- v44 PUBLISHED (versionNumber 44). CombatUtil: isProtected (ForceField named SOPShield, SlothImmune on model/player), addShield, speed system
  setMod/clearMod/hasMod/hasAnyMod/clearAll/freeze (base captured at first mod; (base+add)*mult, slows min 6, freeze 0 + anchor, noExtend freeze).
  KitAbilityHandler: speed/buff/slow/sloth via mods, Fortify = addShield, all hits skip protected, pcall result false/error -> lastUse restored +
  FireClient(kit, 0, FAIL_MSG). KitAbilityUI: "AbilityFailToast" label above the button. ItemHandler: freeze/boost/shield via CombatUtil, protected
  skipped (incl. Bounce Trap), no-target refund (ItemCooldown 0). WaterDeath: swim + drown as mods. BotAI: freeze/boost/shield via CombatUtil,
  knockback/pull/swap/blackhole skip protected, per-tick WalkSpeed skipped while mods active. KitManager.resetStats -> CombatUtil.clearAll.
  Harness bugfix/harness_v44.luau 36/36 (v43 fails 23). Smoke live-tests/v44_smoke OK. Rollback: republish TEST-v43backup.rbxl.
- v45 PUBLISHED (versionNumber 45). KitHandler: roll equips only if rank > equipped rank (or Default); returns equipped flag. PassiveKits: revive()
  shared + BindableFunction PhoenixRevive; lastGround (FloorMaterial) -> fling back onto the pillar. WaterDeath + RoundSystem drownCheck call tryPhoenix
  before killing. WinnerCrown: re-applied on CharacterAdded within its 8 s. Necromancer: prune dead skeletons; skeletons chase nearest enemy (CombatUtil,
  not owner/skeletons/shielded) within 35, knock 38+14up within 5 studs every 1.5 s, KnockTag credit to owner. Harness bugfix/harness_v45.luau 13/13
  (v44 fails 8) + harness_v43_round.luau v45 13/13 (incl. Phoenix in the rise). Smoke live-tests/v45_smoke OK. Rollback: republish TEST-v44backup.rbxl.
- v46 PUBLISHED (versionNumber 46) [was: IN PROGRESS]: #9 clients (BrainrotUI.RewardsView + LikeForRewardClient) -> AvatarEditorService GetFavorite/PromptSetFavorite(game.PlaceId, Asset)
  + PromptSetFavoriteCompleted; server: strict `== true` (Roblox has NO server-side favorite check; say so). #10 DailyView + HUD DailyRewardHandler:
  os.date("!%Y-%m-%d"), timeUntilMidnight = 86400 - os.time()%86400. #11 Free Roll pill in DailyView bottom bar (fires ClaimDailyRoll; state from
  DailyRollClaimedDate attr; server date is UTC). #12 delete KillStreakSystem (+ any UI). Sources -> bugfix/v46/.
  v46 tests: harness_v46_daily.luau 4 sizes 0 fails (phone smallest 12.6 pt), harness_v46_fav.luau 3/3; render files/game/daily/v46/sbs_phone.jpg.
  KillStreakSystem deleted (no UI existed). Smoke live-tests/v46_smoke OK. Rollback: republish TEST-v45backup.rbxl.
- v47 NEXT: #15 RoundSystem AFK handler requires above; #16 skip vote recount each second (active non-AFK); #17 giveRandomItemToModel nil guard;
  #18 settings save field; PurchaseTrail inert. Base sources: RoundSystem from bugfix/v45, DataManager v42src (has v41), SettingsController v42src.
- v47 PUBLISHED (versionNumber 47). RoundSystem: AntiCheat required before the SettingsUpdate handler; countSkipVotes() each second (present + not AFK;
  AFK votes ignored); giveRandomItemToModel nil guard. DataManager: NEW key settings = {} (whitelist GameVolume, MusicVolume, UIScaleSetting, CameraShake,
  ReducedMotion, LowDetailMode, DisableVisualEffects, DisableGlobalMessages, TradeRequest; validated; kept in a server table, applied as attributes on load).
  SettingsController: after DataLoaded, debounced FireServer(SettingsUpdate, key, value). PurchaseHandler Disabled (PurchaseTrail inert, code kept).
  DataSaveCore byte-identical to v42. Harness harness_v47_settings 8/8 (v42 fails 4), harness_v43_round v47 17/17, harness_v43 final 30/30.
  Smoke live-tests/v47_smoke OK. Rollback: republish TEST-v46backup.rbxl.
ALL DONE (v43-v47). Live = v47.
