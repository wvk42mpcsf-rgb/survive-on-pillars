# SOP v42 BUG AUDIT (read-only) — Tab, Oct 10 2026, worker fcbd0398
File audited: files/game/surviveonpillars-TEST.rbxl, md5 9b0af398e3c2b3b8ee58cc8441183fa9 (= surviveonpillars-TEST-v42backup.rbxl). NOT modified, nothing published.
Method: dumped all 261 scripts (/tmp/audit42/src, index.tsv with class/Disabled), mapped every remote (created vs fired vs listened), compiled
everything with Lune (only the Flight scripts fail, see notes), read every server script in ServerScriptService + the client UIs/handlers they talk to,
checked the map (pillar tops max Y 143.4, lobby spawn Y 482, water rise to 195), and ran the REAL AntiCheat:ownsTool against the real item tools
(/tmp/audit42/own.luau). No Roblox client here: "confirmed in code" = the code path is certain; "suspected" = depends on physics/engine behaviour.
Already-fixed things (v15–v42) and the overnight suggestions are not re-reported except where still open (marked "flagged overnight").

## CRITICAL
1. ROUND ITEMS DO NOTHING (10 of 11). CONFIRMED (real function run).
   ServerScriptService.ItemHandler L130 `if not AntiCheat:ownsTool(player, itemName) then return end`; AntiCheat.ownsTool L85 matches
   Tool.Name or Tool.ToolTip against the fired id. Tools are named "Wind Blower", "Freeze Gun", "Swapper"... and fire "WindBlower",
   "FreezeGun", "Swap"...; ToolTips are "Use Wind Blower!" etc. Result: ownsTool=false for all but Shield, so the server drops every use
   (no effect, no cooldown, no FX). Bots use their own BotAI item code, so bots' items DO hit players while players' items don't.
   Present since at least src9 (original). FIX: give ownsTool a server-side id->tool-name map (WindBlower="Wind Blower", Swap="Swapper",
   Pull="Magnet Pull", Grapple="Grapple Hook", ...) or set each Tool's attribute ItemId and match that. Gameplay: turns items on (big feel change).
2. A ROUND CAN NEVER END. CONFIRMED in code (the hang itself needs 2+ survivors).
   RoundSystem L458-530: 60 s timer, then the water rises for 120 s; the drown check lives INSIDE the rise loop, so after the rise finishes
   nothing kills anyone in the risen water (WaterDeath only checks the fixed Y -1). L610 `while #aliveParticipants > 1 do task.wait(0.5) end`
   has no time cap. Anyone above Y 196 at the last tick (Seraph flight is unlimited; a Kangaroo super-jump from a 143-stud pillar reaches ~220;
   Keyboard Warrior air-walk; Swimmer meter) survives, then can swim in the 195 water forever. Two of them = the server is stuck in that
   round until one leaves. FIX: keep the water kill running after the rise + a hard cap (e.g. 30 s after the rise -> Draw, or most elims wins).
   Gameplay: the end-of-round rule is his call.

## MEDIUM
3. EXPLOIT: KIT SWAP MID-ROUND (CAN FREEZE THE ROUND). CONFIRMED in code, exploit-only (the UI hides Blessings/Roll in rounds).
   KitHandler SelectKit L39-47 and PerformRoll L175-215 never check InRound. KitManager:setKit -> KitMorph.equip mid-round replaces
   player.Character (Kangaroo/Tank rigs) and switches the ability. RoundSystem hooked Died on the OLD body (L570-580), so that player is never
   eliminated -> same hang as #2. FIX: server ignores SelectKit/PerformRoll while InRound (or queues the equip for round end); RoundSystem
   re-hooks Died on CharacterAdded for participants.
4. ABILITY COOLDOWN BURNS WHEN THE ABILITY FAILS. CONFIRMED (flagged overnight #9, still open).
   KitAbilityHandler L333 sets lastUse before running; L335 `local ok = pcall(fn, ...)` keeps only pcall's success, never fn's false.
   Judas with nobody in 60 studs, Judas aimed at someone >60 studs (L238-259: a chosen target out of range fails instead of falling back to the
   nearest), Necromancer with 0 charges / at the 10-skeleton cap, an invalid grapple: nothing happens, full cooldown shown.
   FIX: `local ok, res = pcall(...)`; if not ok or res == false, restore lastUse, FireClient(kit, 0) + "no target" toast; Judas falls back to nearest.
5. SPEED EFFECTS OVERWRITE EACH OTHER (permanent speed / permanent freeze). CONFIRMED in code.
   Each effect saves WalkSpeed and writes it back later: KitAbilityHandler doSpeed L66-70, doBuff L78-83, doSlow L183-187; ItemHandler Freeze
   L177-183, SpeedBoost L185-190; WaterDeath swim boost L77-78/151. Flash/Berserker dash (16->76) then a Chronos slow within the dash: slow saves
   76, dash restores 16, slow restores 76 -> 76 speed for the rest of the round. Once items work (#1): two Freeze Guns on one player -> second
   saves 0 and restores 0 = can't move for the round; Freeze also un-anchors a hibernating Sloth after 2 s.
   FIX: one speed helper: base speed from the kit + timed modifiers (attributes), WalkSpeed recomputed on every change. No balance change.
6. EVERY ROLL EQUIPS THE KIT YOU JUST ROLLED. CONFIRMED in code.
   KitHandler PerformRoll L209 `KitManager:setKit(player, kit.name)` -> CurrentKit changes on every roll, so a Common replaces an equipped
   Celestial without a word (RollView only shows the result). FIX (his call): auto-equip only if the rolled kit is rarer than the equipped one
   (or never, and show an Equip button on the result).
7. PHOENIX'S REVIVE ALMOST NEVER FIRES. SUSPECTED (physics timing).
   PassiveKits L6/L31 revives only below Y -3. WaterDeath L70 catches you at Y < 1 and its drown loop L113-125 pins you at the Y where you
   were caught (+-0.5) for 3 s, so a swimming/slow-falling Phoenix never reaches -3; during the rise, RoundSystem kills at water+1, far above -3.
   FIX: call the Phoenix revive from WaterDeath's and RoundSystem's kill paths (if Phoenix and unused -> revive instead of drown).
8. BUILDERMAN "FORTIFY" AND THE SHIELD ITEM PROTECT FROM NOTHING. CONFIRMED in code.
   doShield L117-125 / ItemHandler Shield L245-251 add a ForceField; FFs only block damage, and this game eliminates by knockback + water.
   No knockback/pull/swap/freeze/judas code checks ForceField. Sloth's SlothImmune attribute (L205) is set but never read anywhere.
   FIX: knock/pull/swap/freeze/judas skip targets with a ForceField or SlothImmune. Gameplay: makes those two actually work.
9. FAVORITE REWARD CAN'T BE CLAIMED BY REAL PLAYERS. SUSPECTED (strong; can't run Roblox).
   LikeForRewardClient + BrainrotUI.RewardsView L79-96 call StarterGui:SetCore("PromptFavorite") / GetCore("IsFavorited"). Those aren't
   Roblox core keys, so both pcalls fail: no favorite prompt, liked=false, server answers "not_liked" -> "LIKE THE GAME FIRST" forever.
   Meanwhile an exploiter can fire true (flagged overnight #5). Also GAME_ID 71329827356964 is hard-coded (Test place is 124238640493920).
   FIX: AvatarEditorService:PromptSetFavorite(game.PlaceId, Enum.AvatarItemType.Asset, true) + PromptSetFavoriteCompleted.
10. DAILY REWARDS TIMER/CLAIM WRONG IN THE EVENING (US). CONFIRMED in code (Roblox: server os.date = UTC, client os.date = local time).
   Server DailyRewardManager L50/L90 resets at midnight UTC (8 PM ET). DailyRewardsGUI.DailyView L33-44 and HUD.DailyRewards.DailyRewardHandler
   L16/L30/L41 use the client's local date + count down to LOCAL midnight. After 8 PM ET: the panel shows the wrong day/claimed state, and
   L146 "Come back in ..." blocks the claim client-side until local midnight (the reverse in Asia). FIX: client uses os.date("!%Y-%m-%d")
   and counts down to UTC midnight (or the server sends the next reset time). No gameplay change.
11. DAILY FREE ROLL UNREACHABLE (known since v37, waiting on his call). KitHandler ClaimDailyRoll L227-252 works, no UI fires it.
   FIX: a "Free roll!" card in Daily Rewards, or delete the remote.

## MINOR
12. KILL STREAKS NEVER HAPPEN. CONFIRMED. KillStreakSystem: onPlayerDied is empty and checkStreak is never called. Fix: count on
    PlayerEliminated (knocker) and pay +10/streak, or delete the script (paying adds coins = his call).
13. WINNER CROWN VANISHES INSTANTLY FOR KANGAROO/TANK WINNERS. CONFIRMED. WinnerCrown welds to the round body; RoundSystem L658 sets
    InRound=false right after RoundWon -> KitMorph.unequip -> LoadCharacter destroys it. Fix: crown after the respawn (CharacterAdded) or delay.
14. NECROMANCER: skeletons only follow you holding an item (Necromancer L76-93, no attack), and destroyed skeletons stay in data.models, so
    after 10 raises in a round Raise Dead silently fails (+ #4 burns the cooldown). Fix: prune dead ones; whether they fight = his call.
15. AFK TOGGLE HAS NO ANTI-SPAM. CONFIRMED. RoundSystem L26-28 uses AntiCheat before `local AntiCheat` is declared (L47), so it's always nil
    there. Harmless; fix: move the requires above the handler.
16. SKIP VOTE CAN'T PASS IF SOMEONE LEAVES/GOES AFK DURING THE COUNTDOWN (RoundSystem L246-268 counts against the pre-countdown list; AFK
    players can vote). Fix: recount active players each second.
17. ITEM LOOP CAN DIE FOR THE REST OF A ROUND. CONFIRMED path, rare. giveRandomItemToModel(nil) (L70-87, called at L601) indexes nil if a
    participant has no character at that moment; the error kills the spawn loop. Fix: nil-check.
18. SETTINGS RESET EVERY JOIN. CONFIRMED. SettingsController L424-429 keeps volume/camera shake/UI scale/reduced motion as client-only
    attributes; nothing saves them. Fix: send them through SettingsUpdate and save one new "settings" field (save change -> his OK).

## NOT BUGS, JUST NOTES
- Flight (12 scripts): used at runtime (StarterCharacterScripts.Flight = Seraph's flight, gated client-side on CurrentKit == "Seraph", no time
  limit). Lune fails them only because they use the newer `const` keyword its bundled Luau doesn't know. If Seraph flight works in Studio, Roblox
  accepts it. Not a bug; unlimited flight feeds #2.
- TEST_MODE = true (RoundSystem L34) still on (flagged overnight #8). Bots always fill all 12 pillars, so solo players farm wins vs bots
  (100 coins + 250 BP XP each).
- Player abilities (knock/pull/slow/judas) and items only target Players, never bots.
- A new random item every 5 s stacks up to ~36 per round (design?).
- Chronos is the Battle Pass reward ("Battle Pass!" in Blessings) but is ALSO in the roll pool (weight 0.3). Intended?
- PurchaseTrail remote (PurchaseHandler): nothing fires it; it would take coins and grant nothing (purchases kept in memory only). Dead code.
- Still open from overnight: PremiumGamePassId=0 ("Soon!"), PlayerCard unreachable, potion sources, RollLuck not saved, Like reward trusts client.
- Performance: nothing heavy. The 6 ButtonAnimator/HUDIconAnimator scripts keep one Heartbeat per button forever (tiny); BackpackUI's
  RenderStepped dies with each character. No per-frame instance scans left after v42.
- No infinite WaitForChild on names that don't exist; client/server remote names all match (except the intended dead ones above).
