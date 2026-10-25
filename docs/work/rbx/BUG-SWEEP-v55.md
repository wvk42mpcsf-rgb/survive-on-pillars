# BUG SWEEP v55: server, round loop, shared modules, remotes
Survive On Pillars (SOP Test). Read-only sweep of the v53 script dump (/tmp/sweep/src53), with place facts read from TEST-v54backup.rbxl.
Helper 0370106e for sweep worker f61c99ba, Oct 10 2026. No .rbxl edited, nothing published.

How this was checked: I read the server scripts and ran Lune against the place file. Facts from the place file: Workspace.SignalBehavior = **Deferred**; which remotes exist; which scripts are Disabled (SpectatorHandler, PurchaseHandler and VisualPolish are disabled, along with all the *Legacy / RollViewV36-38 client scripts); every item Tool has RequiresHandle = true and an unanchored Handle. One offline Lune test: /tmp/sweep2/test_freeze.luau (it runs the real CombatUtil module). There is no Roblox client here, so "player sees" lines come from reading the code.
Line numbers refer to the v53 dump. v54 and v55 changed only client UI, so the server lines should still match. Re-grep before editing.

Severity scale: CRITICAL = ruins a round or loses data. MEDIUM = visible wrong result. MINOR = cosmetic, leak or dead code.

---------------------------------------------------------------------
## A. BUGS (by priority)

### 1. CRITICAL: items and abilities work before "GO!", and a speed effect used then can leave a player stuck at speed 0 for the whole round. CONFIRMED (code + offline test)
Where:
- RoundSystem.lua:325 sets InRound = true, and :341 hands out the first item. Then come the bot fill (:348, which yields because CreateHumanoidModelFromDescription waits on the network), the freeze at :365-376 (`hum.WalkSpeed = 0; hum.JumpPower = 0`, written straight to the humanoid) and "3-2-1" at :379-389.
- ItemHandler.lua:148 and KitAbilityHandler.lua:254 only check InRound, so every item and ability already works during the bot fill and the countdown.
- CombatUtil.setMod saves the humanoid's speed at the moment a modifier starts as its "base". During the countdown that base is 0. RoundSystem :394-395 then writes the original speed back directly, and when the modifier ends, recompute() restores the saved base of 0 / 0.
- Offline test (/tmp/sweep2/test_freeze.luau, real CombatUtil source): Speed Boost used during the countdown gives WalkSpeed 40 while "frozen". When it ends 1 s after GO, the player is left at **WalkSpeed 0 / JumpPower 0**. The fix version passes.
What players see:
(a) Someone taps Speed Boost (or Flash's dash) on "3" or "2": they can run during the countdown, then freeze in place right after GO, unable to move or jump until they die.
(b) Freeze Gun fired at another player on "1" leaves that player stuck at 0 after GO. This works as griefing.
(c) Wind Blower, Bomb or Black Hole can knock people off their pillars before "FIGHT!" starts, while the bots are still loading.
Minimal fix (no balance change; nothing is usable before GO, which is what the countdown already means):
- RoundSystem.lua:325
  OLD: `player:SetAttribute("InRound", true)`
  NEW: `player:SetAttribute("InRound", true)` followed by `player:SetAttribute("RoundFrozen", true)`
- RoundSystem.lua, right after :390 `roundEvent:FireAllClients("Countdown", "GO!")`
  NEW: `for _, pl in ipairs(Players:GetPlayers()) do pl:SetAttribute("RoundFrozen", nil) end`
- RoundSystem.lua:729 (round-end reset loop)
  NEW: also `player:SetAttribute("RoundFrozen", nil)` (safety net)
- ItemHandler.lua:148
  OLD: `if not player:GetAttribute("InRound") then return end`
  NEW: `if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end`
- KitAbilityHandler.lua:254: same change as ItemHandler.
- Optional, more robust (v57): make the round freeze a CombatUtil modifier, so it can never fight the speed system.
  At :371-373: `CombatUtil.setMod(hum, "round_freeze", {freeze = true, noJump = true}, nil)` for players (bots unchanged).
  At :394-395: `CombatUtil.clearMod(data.humanoid, "round_freeze")` instead of writing origSpeed/origJump.
  This also needs `local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5))` at the top. The test shows the speed returns correctly to 22/58.

### 2. MEDIUM: a player who leaves or resets during the round start becomes a ghost "alive" participant, so the real survivor gets a DRAW instead of the win. CONFIRMED in code
Where: RoundSystem.lua builds aliveParticipants at :408, but the Died hooks (:619-629), CharacterAdded hooks (:632-645) and the PlayerRemoving hook (:647-654) are only connected **after** the countdown. That leaves a window of about 4-10 s (bot fill + 3-2-1 + 1 s) in which:
- A leaver is never removed. Their Character is nil, so drownCheck skips them (:487-488) and Died never fires.
- A player who presses Reset never gets their death counted. They respawn in the lobby with InRound still true (no reset-button block exists in any script).
The round loop `while #aliveParticipants > 1 and not drawDeclared` (:675) then can't finish with one survivor. It runs through the full 60 s + 120 s rise + 30 s and ends as "DRAW! Nobody won this round". The real last survivor loses the win, the 100 coins, the 250 BP XP and the "Champion" quest.
What players see: "I was the last one alive and it said DRAW."
Minimal fix (the safest version is a 3-line prune, with no reordering):
- RoundSystem.lua:675
  OLD: `while #aliveParticipants > 1 and not drawDeclared do task.wait(0.5) end`
  NEW:
  ```
  while #aliveParticipants > 1 and not drawDeclared do
      for _, p in ipairs(table.clone(aliveParticipants)) do
          if p.kind == "player" and (p.player.Parent == nil or not p.player:GetAttribute("InRound")
              or not p.player.Character or not p.player.Character:FindFirstChildOfClass("Humanoid")
              or p.player.Character:FindFirstChildOfClass("Humanoid").Health <= 0) then
              removeParticipant(p, p.player.Parent and "" or "left")
          end
      end
      task.wait(0.5)
  end
  ```
- Also catch the reset-during-countdown case. In the death hook at :624 the player is still InRound, so the prune above won't catch them if their new lobby body is alive. Add one cheap check: also remove a player participant whose `p.model` is not `p.player.Character` while no morph is in progress, or (simpler) connect the PlayerRemoving block (:647-654) and the Died loop (:617-629) **before** the freeze at :354. The cleanest way is to move `local aliveParticipants = ...` (:408-409) and the whole block :580-654 up to just after :352. Nothing in those lines depends on code between :352 and :580.
  Recommended: do the move (v56) and keep the prune as a safety net.

### 3. MEDIUM: data saves in flight can be cut off at server shutdown (DataManager BindToClose). CONFIRMED in code
Where: DataManager.lua:500-514. BindToClose only counts players who are `not SaveReleased`. On shutdown Roblox fires PlayerRemoving first. That handler (:456-462) marks SaveReleased and starts the final save in a task. BindToClose then sees `pending == 0` and returns at once, so the server can close while those saves are still running.
What players see: after a server shutdown or update, the last minute of progress is lost (coins, rolls, kits since the last autosave). Their next join can also wait on the session lock.
Minimal fix (DataSaveCore untouched, keys untouched). DataManager.lua:513
  OLD: `while pending > 0 and os.clock() - t0 < 25 do task.wait(0.1) end`
  NEW: `while (pending > 0 or next(releasing) ~= nil) and os.clock() - t0 < 25 do task.wait(0.1) end`
  (`releasing` is the existing table at :386. It is set by the leave handler and cleared when the save finishes, and it is already in scope.)

### 4. MEDIUM (suspected, depends on timing): kit players can move during "3-2-1" when no bot is spawned. CONFIRMED order in code; runtime not observed
Where: SignalBehavior is Deferred (read from the place file). KitManager.watchInRound starts KitMorph.equip on the InRound change, so the morph runs at RoundSystem's **first yield** after :325. Normally that yield is the bot fill (CreateHumanoidModelFromDescription), so the morph finishes before the freeze, which is fine. If no bot is built through that yielding path (pillars all full, or the description call fails and falls back to templates), nothing yields until the countdown's `task.wait(1)`. The morph then swaps in a new body that was never frozen and has had applyKit re-run, so kit players walk freely during 3-2-1 while Default players stay frozen.
Minimal fix. RoundSystem.lua, right after the participant loop (after :345, before :347):
  NEW: `task.wait(0.25) -- let the deferred InRound handlers (kit morph) finish before freezing`

### 5. MINOR: an item's cooldown carries into the next round (and its table is never cleared). CONFIRMED in code
Where: ItemHandler.lua:34 keeps `lastUse[UserId][itemName]` forever. A Shield used at the end of round N is still on cooldown (up to 12 s) at the start of round N+1, but the client was never told, so the first presses do nothing.
Fix: at the end of ItemHandler add
  ```
  local RSE = SSS:FindFirstChild("RoundStateEvent")
  if RSE then RSE.Event:Connect(function(s) if s == "RoundStart" then lastUse = {} end end) end
  Players.PlayerRemoving:Connect(function(p) lastUse[p.UserId] = nil end)
  ```

### 6. MINOR: dropped tools stay in the world across rounds. CONFIRMED in code + place file
Where: Wind Blower, Speed Boost, Freeze Gun, Swapper, Shield, Grapple Hook and Magnet Pull have CanBeDropped = true (place file), so Backspace drops them into Workspace. clearPlayerItems (RoundSystem :101-105) only clears the Backpack and Character, so a dropped tool on a pillar or in the lobby stays forever and anyone can pick it up later, including in the lobby, where using it does nothing.
Fix (cleanup only). RoundSystem.lua, after :734 (the end-of-round loop):
  NEW: `for _, c in ipairs(Workspace:GetChildren()) do if c:IsA("Tool") then c:Destroy() end end`
  (Setting `clone.CanBeDropped = false` in giveRandomItemToModel would also work, but it changes what players can do with items, so it needs Nguyen's OK.)

### 7. MINOR: the centre loot item falls out of its golden orb. CONFIRMED in code + place file
Where: CenterLootSpawner.lua:113-116 parents the cloned Tool into an anchored, non-colliding orb, but the Tool's Handle is unanchored (place file). The item drops onto the pillar under the orb, or off its edge, while the orb floats empty. The claim still works because the tool gets reparented.
Fix: after `item.Parent = orb` add `local h = item:FindFirstChild("Handle") if h then h.Anchored = true h.CFrame = orb.CFrame end`. In the Touched handler, before `item.Parent = player.Backpack`, add `if h then h.Anchored = false end`. (Declare `h` outside the `if item` block.)

### 8. MINOR: the CameraReset remote is fired every round but no client listens. CONFIRMED (grep + place file)
Where: RoundSystem.lua:342 fires `cameraReset:FireClient(player)`. RS.CameraReset exists, but no client script connects to it, so Roblox queues the events and eventually prints "invocation queue exhausted" warnings. KitMorphCamera already re-aims the camera after a morph.
Fix: delete the :342 line, or leave it. It is harmless apart from the warnings.

### 9. MINOR: the legacy SpendRoll listener can silently erase a waiting luck potion. CONFIRMED in code
Where: PotionManager.lua:95-104 clears RollLuck 1 s after any SpendRoll fire. No client fires SpendRoll any more (PerformRoll clears RollLuck itself, KitHandler :140). But any client can still fire it, and it wipes their own Celestial/Mythic potion if they do. The listener also only attaches when KitHandler happened to create the remote first.
Fix: delete PotionManager.lua:95-104. KitHandler keeps the remote object for rollback.

### 10. MINOR: small leaks. CONFIRMED in code, no player impact in short servers
- KitManager.lua:2 `playerKits[player]` is never cleared on PlayerRemoving. Add `Players.PlayerRemoving:Connect(function(p) playerKits[p] = nil end)`.
- WaterDeath.lua:34-35 `underwater` / `drowning` are keyed by Player and never cleared. Add the same PlayerRemoving cleanup.
- RoundSystem :359-360 sets MaxHealth = 1e9 on player bodies and never resets it. Kit players get a fresh body on unmorph; Default-kit players keep 1e9 in the lobby. Nothing deals HP damage (BotAI's damage() is unused), so this is harmless. Leave it.

### 11. ROBUSTNESS (suspected): one runtime error stops rounds (or water deaths) for the rest of the server
RoundSystem's round loop (:237-739) and WaterDeath's loop (:60-168) are bare `while true` loops that call several modules (applyKit, resetForRound, fillEmptyPillars, addWins, resetStats, LoadAnimation) without pcall. I found no concrete error path, but if any one of them throws, that server is stuck in intermission (or nobody drowns) until it restarts.
Fix (v57, low risk): wrap the external calls in pcall where they are made, e.g. `pcall(function() KitManager:applyKit(player) end)` at :336, the same at :339, :348 (`local okB, bots = pcall(BotManager.fillEmptyPillars, BotManager, activeRealPlayers); bots = okB and bots or {}`), :402, :693-698, :723 and :735. For WaterDeath, wrap the body of the `for _, model` loop in `pcall(function() ... end)`.

### 12. DESIGN QUESTIONS (not bugs; needs Nguyen's OK)
- Knocking a **bot** off counts for nothing: no Eliminations stat, no +50 coins, no "Knock Out" quest progress. KnockTag only tags Players, and RoundSystem :594-603 never fires PlayerEliminated for bots. In a bot-filled test server, the daily "Knock 3 players off pillars" quest can't be finished solo. Counting bot KOs would change progression and economy, so it needs his OK.
- Items are never used up. A new one every 5 s piles up to about 36 per round (already noted in the v42 audit). His call.
- ProcessReceipt (LeaderboardManager :57-129) returns PurchaseGranted before the save actually finishes (DataSaveNow is async). If a server crashes within a few seconds of a Robux purchase, that purchase could be lost. Fixing it means awaiting a save from DataManager, which touches the save path. Not a minimal fix; flag only.

---------------------------------------------------------------------
## B. EXPLOITS (a client giving itself value)
Server-validated and OK (checked): PerformRoll (server picks the kit, takes the roll, enforces pity, blocks mid-round), BattlePassClaim (tier/level/premium/double-claim checks, reward read from BattlePassData), ClaimDailyQuest, ClaimDailyReward (date + in-flight lock), ClaimIndexMilestone, RedeemCode (DataLoaded, once per code, busy lock), UsePotion (count check, one luck potion at a time), ProcessReceipt (single handler, DataLoaded/SaveBlocked gates), SelectKit (ownership + not in round). All go through AntiCheat:isSane, which requires DataLoaded. Every DataStore, MemoryStore and web call on the server is wrapped in pcall.

E1. MEDIUM: Robux passes can be bought for **coins** through the legacy ShopPurchase remote. CONFIRMED in code
ShopPurchaseHandler.lua + ShopCatalog.lua still sell VIP Pass (1000 coins), 2X Coins (800), Super Luck (1200) and Fast Roll (900) as type "pass". The new shop only offers these for Robux, and only the unused ShopViewLegacy calls buyWithCash, but any exploit client can fire `ShopPurchase("VIPPass")` and get the pass for coins. There is also no "already owned" check, so a repeat buy charges again.
Safe part now (v56): ShopPurchaseHandler.lua after :18 `if not item then return end` add
  `if item.type == "pass" and player:GetAttribute("Pass_" .. item.pass) == true then return end`
Needs Nguyen's OK: close the coin route for passes, i.e. `if item.type == "pass" then return end`, or remove the 4 pass rows from ShopCatalog. (25 Rolls / 100 Rolls for coins would stay.)

E2. INFO (platform limit, intended): InviteRewards "step" (InviteRewards.lua, "step" branch) and LikeForRewardServer (`clientReportsLiked`) trust the client. Roblox has no server API for likes, favorites or sent invites. Worst case: 10 free rolls every 24 h, and 500 cash once per account. Keep as is.

E3. Covered by bug 1: pre-GO item and ability use, which lets a player knock or freeze others before the fight.

---------------------------------------------------------------------
## C. REMOTE MAP (created / fired / listened)
OK, matched both ways: RoundUIEvent (place file; fired by RoundSystem and WaterDeath, many client listeners), SkipVote, SettingsUpdate (RoundSystem + DataManager both listen, by design: AFK + saved settings), UseItem, ItemCooldown, ItemUsed (ItemHandler creates them), UseKitAbility, GrappleStart (KitAbilityHandler), KitMorphCamera, SelectKit, PerformRoll (RemoteFunction), ClaimDailyReward, ClaimDailyQuest, DailyQuestUpdate, UsePotion, PotionUpdate, RequestInventory, InventoryUpdate, BattlePassClaim, BattlePassPurchase, ClaimIndexMilestone, InviteRewards, LikeRewardRemotes/LikeRewardRequest+Response, RedeemCode (RemoteFunction), ShopPurchase, ShopRewardGranted.
Bindables, OK: RoundStateEvent, PlayerEliminated, RoundWon, RollSpent, DataLoadedEvent, DataSaveNow, PassiveKits.PhoenixRevive, PotionManager.AddPotion.
Mismatches:
- CameraReset: fired by the server, no client listener (bug 8).
- SpectateEvent: in the place, SpectatorHandler is DISABLED, no client listener. Dead; spectate is client-side. Leave it.
- PurchaseTrail: in the place, PurchaseHandler is DISABLED, nothing fires it. Dead. Leave it.
- SpendRoll: created by KitHandler, no client fires it, but PotionManager still listens and clears luck (bug 9).
- ClaimDailyRoll: the listener returns immediately (DAILY_ROLL_ENABLED = false, v48) and its only client (RollViewV36) is disabled. Fine.
- RoundUIEvent message "TimerWarning": fired every second for the last 10 s (RoundSystem :523, :573), but no client handles it. Wasted traffic only. Leave it, or let a client use it for the "last 10 s" pulse animation.

---------------------------------------------------------------------
## SAFE FIX BATCHES
None of these change damage, cooldowns, odds, prices, pity, spawn rate or save keys, and DataSaveCore is untouched. The sweep worker already published v55, so these are the next three.

v56: round fairness + save safety (highest impact, about 25 lines)
  1. Bug 1: RoundFrozen attribute (RoundSystem :325, after :390, :729; ItemHandler :148; KitAbilityHandler :254)
  2. Bug 2: move the death / leave / char hooks before the freeze, plus the prune in the :675 loop
  3. Bug 3: BindToClose also waits on `releasing` (DataManager :513)
  4. Bug 4: `task.wait(0.25)` after the participant loop
  5. E1 safe part: owned-pass guard in ShopPurchaseHandler
  Test: srvmock round harness (harness_v43_round.luau pattern). Cases: leave during the countdown gives a winner, not a draw; item used before GO is refused; freeze then GO restores speed. Re-run /tmp/sweep2/test_freeze.luau.

v57: cleanup + robustness
  6. Bug 5: clear item cooldowns per round and on leave
  7. Bug 6: sweep dropped Tools at round end
  8. Bug 11: pcall around the module calls in the round loop and the WaterDeath loop body
  9. Optional: round freeze as a CombatUtil modifier (bug 1, robust version)

v58: polish / dead code
  10. Bug 7: anchor the centre-loot Handle inside the orb
  11. Bug 8: drop the CameraReset fire
  12. Bug 9: remove the SpendRoll listener in PotionManager
  13. Bug 10: PlayerRemoving cleanups (KitManager, WaterDeath)

Needs Nguyen's OK (not in any batch): close the coin route for Robux passes (E1), count bot knockouts toward Eliminations / quest / coins, make items single-use or cap the pile, CanBeDropped = false on items.
