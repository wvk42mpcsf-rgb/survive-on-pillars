# SOP bug hunt — Oct 24, 2026 (live v484)

**What was checked:** the live game, downloaded fresh from Roblox (v484, md5 8f1f85e30c13be0829fa28a8b8349004, same as our last publish). There are 1,097 scripts in the place. 727 of them are old copies in the SOPvNNN_Removed backup folders and never run. The other **370 scripts (5.9 MB of code), which actually run, were all checked**, locked ones included. Read only: nothing was changed or published.

**How:**
1. Every script was compiled with the latest official Luau compiler. Result: **0 syntax errors**.
2. Every script was linted with luau-analyze. All 28,856 warnings were sorted by type. Almost all of them are "unknown global Vector3/game/..." noise, because the checker doesn't know Roblox. The real lint types (duplicate keys, duplicate functions, misleading and/or, unreachable code, globals used as locals) were each read by hand.
3. Searches for: deprecated `wait/spawn/delay/tick`, `WaitForChild` with no timeout on the server, `.Character.X` and `FindFirstChild(...).X` chains with no nil check, `while` loops with no yield, and string paths (WaitForChild/FindFirstChild names) that don't match any object in the place.
4. Every one of the **49 RemoteEvent/RemoteFunction handlers** on the server was read for trust in what the client sends, rate limits, and checks for whether the save has loaded. All the DataStore code was read too (DataManager, DataSaveCore, StarterPick, GlobalLuck, Leaderboards).
5. The newer cutscene code (SOPBlessingCutscenes / SOPRollCutscene and their server halves) and KitMorph were read for round-start and respawn races.

**Honest headline:** the code is in good shape. Earlier sweeps already hardened it: every server remote checks its inputs and is rate-limited, saves go through UpdateAsync with retries, a session lock and BindToClose, and the reward claims all mark the claim first and then grant. **I found no crash, money/roll exploit, or data-loss bug.** What's left is 2 low-risk exploits, 4 gameplay issues (1 already known, 2 are "before you go public" heads-ups) and 5 small cleanups. Nothing was play-tested; "verified" below means verified by reading or running the code.

Totals: crash 0 · data-loss 0 · exploit 2 (both low) · gameplay 4 · minor/cleanup 5

---

## EXPLOIT (low risk)

### E1. Free Rolls panel trusts the client for "Invite" and "Favorite"
- **Where:** ServerScriptService.InviteRewards, lines 18 and 73-75
```lua
local CLIENT_STEPS = { invite = "InviteStep_Invite", favorite = "InviteStep_Favorite" }
...
if action == "step" then
    local attr = type(arg) == "string" and CLIENT_STEPS[arg]
    if attr and player:GetAttribute(attr) ~= true then player:SetAttribute(attr, true) end
```
- **What goes wrong:** an exploiter can fire `InviteRewards("step","invite")` and `("step","favorite")` without inviting or favoriting anyone, then claim 10 Rolls every 24 h. Roblox gives the server no way to check invites or favorites, so this was a known trade-off when it was built. Because of the 24 h cooldown, the most anyone gets is 10 rolls a day.
- **Also (suspected, check Roblox's rules):** in v224 we removed the "Like" step because rewarding likes breaks Roblox's rules. Rewarding **favorites** may fall under the same rule. Worth a look before the game goes public.
- **Fix:** accept it as is (low value), or make the steps "Join the Group" only, since the server can verify that.
- **Confidence:** verified (code read).

### E2. Grapple doesn't check that it hits something real
- **Where:** ServerScriptService.KitAbilityHandler, lines 691-698 and doGrapple at 418-428
```lua
-- grapple target must be a real surface the player can actually see within range
if def.kind == "grapple" then
    if typeof(targetPos) ~= "Vector3" then return end
    ...
    if (targetPos - root.Position).Magnitude > (def.range or 160) + 5 then return end
```
- **What goes wrong:** the comment says "a real surface", but the code only checks the distance. A hacked client can send a point in empty air up to 160 studs away and swing to it, which is a cheap way to fly or reach a pillar. Normal players can't do this. The swing already runs on the player's own client, so the extra risk is small.
- **Fix:** raycast from the player to `targetPos` on the server (ignoring the player) and refuse the grapple unless it hits a part within about 2 studs of the point.
- **Confidence:** verified that the check is missing. The impact is my estimate.

---

## GAMEPLAY

### G1. (KNOWN) Dying or respawning cuts a blessing cutscene short
- **Where:** StarterPlayerScripts.SOPBlessingCutscenes, lines 723-728, and StarterPlayerScripts.SOPRollCutscene (Infinity), lines 936-942
```lua
local function bindDeath(char)
    local h = char and (char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5))
    if h and not st.done then table.insert(st.conns, h.Died:Connect(function() abort(st) end)) end
end
```
- **What goes wrong:** any death during the scene (falling off the lobby, a reset) ends it on the spot. The scene doesn't need your body to play.
- **Fix:** while the player is not in a round, ignore Died and let the scene finish. Keep the abort only for a round start.
- **Confidence:** verified in the code; this is the bug Nguyen already knows about.

### G2. Rolling during the 15 s countdown gets your cutscene cut off
- **Where:** same files, lines 718-722 (SOPBlessingCutscenes) and 931-935 (SOPRollCutscene). The roll is only blocked once you're in the round: ServerScriptService.KitHandler, line 167.
```lua
table.insert(st.conns, player:GetAttributeChangedSignal("InRound"):Connect(function()
    if player:GetAttribute("InRound") then abort(st) end
end))
...
if rev then ... if a == "RoundStart" then abort(st) end ...
```
- **What goes wrong:** the intermission is 15 s and the Legendary+ scenes run about 15-25 s. If you roll a Judas, Chronos, Infinity and so on during "Starting in 10...", the round starts mid-scene. The scene snaps off, you get teleported and you miss the reveal. To the player this looks like the same bug as G1.
- **Fix:** grey out the Roll button during the countdown ("Roll after the round!"), or hold a player who is watching a cutscene out of the round until it ends (bigger change).
- **Confidence:** verified by reading the code (the countdown timing and the abort rules). Not play-tested.

### G3. (Before going public) TEST_MODE is still on
- **Where:** ServerScriptService.RoundSystem, line 38
```lua
local TEST_MODE = true
local MIN_PLAYERS = TEST_MODE and 1 or 2
```
- **What goes wrong:** rounds start with 1 real player plus bots. That's right for testing, but it needs to be `false` (or deliberately kept) before release.
- **Fix:** flip it when the game goes public.
- **Confidence:** verified.

### G4. (Before going public) The dev auto-grant writes to Nguyen's real save
- **Where:** ServerScriptService.DevKitGrant, lines 5-11 and 35-57
```lua
local DEV_USER_IDS = { [681077373] = true } -- KryptonationYT
local DEV_ROLLS = 1000
... every 3 s: Rolls topped up to 1000, every kit added
```
- **What goes wrong:** Nguyen's main account always has every blessing and 1000 rolls, and that gets saved. He can claim every Index milestone, he'll sit at the top of the "most rolls" leaderboard (LeaderboardManager writes totalRolls), and he never sees the game the way a new player does (pity, "NEW!" stamps).
- **Fix:** disable this script, or do it on the test alt only, before release.
- **Confidence:** verified.

---

## MINOR / CLEANUP (nobody sees these today)

### C1. Typo'd variable in the item ammo bar (stray global)
- **Where:** StarterPlayerScripts.ItemsV2Client, line 320 (`cdParts = nil`), but `local cdParts` is only declared at line 386, after this function.
- **What goes wrong:** line 320 makes a new global instead of resetting the real variable, so the "rebuild when leaving the cooldown bar" reset doesn't happen. Nothing shows today because the ammo bar is hidden (SHOW_AMMO_BAR off) and the mode check protects it.
- **Fix:** move `local cdParts = nil` above `function C.setPips`.
- **Confidence:** verified (lint, then read by hand).

### C2. Two copies of `isChronos` in TemporalStasis
- **Where:** StarterPlayerScripts.TemporalStasis, lines 153 and 1555
- **What goes wrong:** the first (old, halo-only) copy is never called, because both callers are below line 1555. It's dead code that could confuse a later edit.
- **Fix:** delete lines 153-155.
- **Confidence:** verified.

### C3. Shop buy always reports "prompt_failed"
- **Where:** ReplicatedStorage.ShopService, lines 108 and 114
```lua
return ok, ok and nil or "prompt_failed"
```
- **What goes wrong:** `ok and nil or X` always gives X. A successful prompt returns `true, "prompt_failed"`. It's harmless today because ShopView only checks `ok`.
- **Fix:** `if ok then return true end return false, "prompt_failed"`
- **Confidence:** verified.

### C4. Duplicate keys in CandyTheme
- **Where:** ReplicatedStorage.CandyTheme, lines 59-63: `Gear` and `Gift` appear 3 times each, with two entries on one line.
- **What goes wrong:** nothing (same values, and the legacy theme is off). It's leftover junk from a paste.
- **Fix:** keep one of each.
- **Confidence:** verified.

### C5. WaterSurfaceFX looks for objects that don't exist
- **Where:** StarterPlayerScripts.WaterSurfaceFX, line 83: `RS:FindFirstChild("RoundValues") or RS:FindFirstChild("GameValues")`
- **What goes wrong:** neither exists in the place, so this fallback never runs. The KillPlane path does the real work, so there's no visible effect.
- **Fix:** delete the block (lines 81-90).
- **Confidence:** verified (searched every object name in the place).

---

## Checked and clean (no bug found)
- **Syntax:** all 370 live scripts compile. The `const` keyword (Flight) is fine on the current Luau.
- **Deprecated APIs:** the only `wait()`, `:connect()` and similar calls are inside Roblox's own stock Animate scripts in the kit rigs. Our code uses `task.*` everywhere.
- **Server WaitForChild with no timeout:** only startup requires of modules that exist. No WaitForChild/FindFirstChild path in any live script points at a name that's missing from the place (or isn't created by a script), apart from C5 and Roblox's own PlayerModule internals.
- **Nil chains** (`.Character.X`, `FindFirstChild(...).X`): every one is guarded (KitMorph 36, RoundSystem 568, ItemHandler 14740, TemporalStasis 1242 inside pcall).
- **Loops with no yield:** 41 were flagged and all are bounded (counting or list walks).
- **Remotes:** rolls (server picks, rolls blocked mid-round), shop (Robux passes never sold for coins), Battle Pass claims (level, premium and double-claim checked server-side; purchase only prompts), daily reward, quests, codes, index milestones, potions, settings (whitelist plus save-loaded check), skip vote, kit and item abilities (the held tool is checked, NaN aims rejected, cooldowns on the server), spectate, client error log (20 per minute cap).
- **DataStore:** UpdateAsync with retries, backoff and a session lock. A failed load never saves defaults over a real save. There's a leave-save plus BindToClose, and leaderboard writes are in pcall.
- **Leaks:** every per-player table I looked at is cleared on PlayerRemoving.

Lint false positives I ignored: `#` on strings in BotChat/BotNames, ItemsView's forward-declared `useId`, and "unknown global" for Roblox types.
