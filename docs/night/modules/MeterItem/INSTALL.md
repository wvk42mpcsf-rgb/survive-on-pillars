# METER ITEM base + SHIELD — install (lane C, Oct 14 2026)
A reusable "meter item": a % meter that drains while the item is in use and either RECHARGES (Shield) or is FUEL that
never refills (Phoenix Feather, Gust Fan in ITEMS-REBUILD.md). The Shield is the first one, with lane B's canonical numbers
(ITEMS-REBUILD 3.1):
- HOLD to raise, release to lower (mobile: hold the action HUD's ITEM button · PC: hold left mouse · controller: hold R2).
- While raised: immune to ALL knockback, pulls, swaps, freezes, slips and launches from every side through the game's
  existing protection (a ForceField named SOPShield, Visible = false -> CombatUtil.isProtected). Walk x0.6, jump x0.8,
  no sprint, white outline on the character so everyone sees it. Water / kill plane still kill (unchanged).
- Meter 100 % = 7.0 s raised. Raise only at >= 15 %. Each blocked hit -8 %, heavy (explosion / slam / push power >= 55)
  -15 %. Recharge starts 1.25 s after lowering at 12.5 %/s. 0 % = BROKEN: auto-lowers, 2.5 s lockout, then recharges from 0
  (10.5 s to full). The Tool stays all round; a duplicate grant refills it (`_G.SOPMeterItem.refill(tool)`).
- GUI: the meter pill (GUI-SYSTEM 6.14) above the hotbar: act_shield glyph, blue fill, "72%", white flash per block, red
  pulse under 20 %, moving stripes + "RECHARGING", red "BROKEN 2.5" countdown. On mobile the action HUD's ITEM button also
  gets a thin matching arc (ActionHUD updated for this). Shows only while a meter item is held.

## Files -> where they go
| File | Instance | Class | |
|---|---|---|---|
| SOPMeterItem.lua | ReplicatedStorage.SOPMeterItem | ModuleScript | NEW: pure meter math + per-item config (Meter.Items) |
| MeterItemServer.lua | ServerScriptService.MeterItemServer | Script | NEW: owns every meter; creates RemoteEvent ReplicatedStorage.SOPMeterItemAction |
| MeterItemClient.lua | StarterPlayer.StarterPlayerScripts.MeterItemClient | LocalScript | NEW: input + the % pill |
| patches/apply_itemhandler_patch.py | (tool) | | 2 additive edits in ServerScriptService.ItemHandler (below) |
Also updated: ../Sprint/SprintServer.lua (refuses sprint while the character has SprintBlocked; reinstall it) and
../ActionHUD/SOPActionHUD.lua (meter arc).

## The ItemHandler edits (blocked hits cost meter) — `python3 patches/apply_itemhandler_patch.py <ItemHandler source>`
1. push(): one line where a push meets a protected target (the existing early `return false`) calls
   `CombatUtil.onShieldBlock(model, knocker, power)`.
2. right after `local fxEvent = remote(remotes, "ItemFX")`: a thin wrapper that forwards every call unchanged and, for the
   "block" effect (fired at 192 places: blasts, zones, beams...), also calls `CombatUtil.onShieldBlock(model)`.
Both only CALL the hook (nil = nothing). Force, hit detection, cooldowns, targets, return values and what clients receive
are unchanged. The same hit seen by both is charged once (0.25 s window). Kit abilities filter protected players out
before hitting (CombatUtil.notProtected), so those blocks are free. Reference: patches/ItemHandler.diff (27 lines on v229).

## Turning an item into a meter item (for the item rebuild worker)
- ItemDefs.Items.Shield = { tool = "Shield", kind = "meter", action = "act_shield", uses = 0, ... } — `kind = "meter"` is
  the switch: the v229 Shield (kind "self") is left completely alone until then (tested). ItemClient ignores kind "meter".
- Numbers live in SOPMeterItem.Items[<ItemId>] (mode, seconds, minToUse, hitCost, heavyCost, heavyPower, rechargeDelay,
  rechargePerSec, breakLockout, protect, walkMult, jumpMult, noSprint, color, icon). PhoenixFeather / GustFan entries are
  ready as fuel-mode examples; their in-use EFFECT (glide, wind) is the item's own code: read
  `char:GetAttribute("SOPShieldUp")` / `_G.SOPMeterItem.isActive(char)` or the Tool's MeterState == "active".
- "No attacking while raised": holding the shield means no other tool is held; kit abilities while raised are not blocked
  yet (KitAbilityHandler could check `char:GetAttribute("SOPShieldUp")`; not done, that's gameplay balance).
- Tool attributes the client reads: MeterValue (0-100), MeterState (ready|active|waiting|recharging|broken|empty),
  MeterBrokenLeft, MeterBlockSeq, MeterRefused (low|broken|empty). VFX/SFX/animations from ITEMS-REBUILD 3.1 belong to the
  item worker (hook them on MeterState / MeterBlockSeq changes). Bots: players only for now (bot shields are BotAI's).

## Tests (Lune)
```
cd /home/user/tab/files/game/night/modules
/home/user/tab/work/rbx/lune run MeterItem/tests/test_meter.luau       # 25 checks: every Shield number, exact stepping, fuel mode
/home/user/tab/work/rbx/lune run MeterItem/tests/test_meter_live.luau  # 41 checks: server + client + real v229 CombatUtil/AntiCheat + Sprint
```
Live checks: raise -> SOPShield + isProtected true + walk 9.6 + outline + sprint refused; 3.8 s = 45.7 %; block -8 / heavy
-15 / same hit counted once; release -> everything back (16, unprotected); 1.25 s wait then RECHARGING + stripes; 7 s ->
BROKEN auto-lower + countdown + can't raise; < 15 % refused; full at 10.5 s; a Fortify shield is never removed or charged;
unequip / death lower it; Sword input still reaches ItemClient; PC Activated/Deactivated; RoundFrozen; another player
can't raise yours; junk calls ignored; refill API; the v229 kind-"self" Shield stays inert. Sprint 45/45 + 18/18 and the
action HUD 58/58 re-run after the changes. The patched ItemHandler compiles (luau.compile).

## Not play-tested
Feel (7 s, x0.6 walk), the pill's look on devices and the real ItemHandler hit paths were checked by code + the fake
runtime only; the shield model/VFX/SFX don't exist yet (item rebuild). Undo: delete the 3 instances, revert ItemHandler.
