# BATTLE PASS BACKEND (Season 1) — install (lane C, Oct 14 2026)
Server side of night/BATTLE-PASS-SPEC.md. The GUI (BattlePassView revamp) is the GUI worker's; this gives it the data,
the level math, CLAIM ALL and a "what you got" event. No Robux is ever spent; no existing gamepass is touched.

## What it does
- **25 tiers, new rewards** (spec §2): FREE on 1,3,...,23 + **25 = Mythic Potion**; PREMIUM on all 25, milestones
  5 Luck Potion · 10 Phantom · 15 Judas · 20 Necromancer · **25 SERAPH (celestial)**. Only things the game has (cash,
  rolls, its 6 potions, its kits). An already-owned blessing pays DupeCash instead (EPIC 1,000 · LEGENDARY 2,500 ·
  MYTHICAL 5,000 · CELESTIAL 10,000).
- **XP curve**: 1,100 XP for tier 1->2, +90 per tier, 3,170 for 24->25; 51,240 total (~18 days for a regular player).
  `BattlePassData:levelFromXP(xp)`, `:progress(xp) -> tier, into, need`, `:xpToReach(tier)`, `:claimable(getAttr)` are the
  only level math. Nobody's saved XP maps to a lower tier than before (tested 0-80,000).
- **XP for playing** (new Script BattlePassXP): round played +60 (in the round >= 30 s and moved >= 25 studs or got a
  knock; AFKMode = 0), survival +1 per 5 s after GO! (max 60), credited knock-off +30 (v229 last hitter; bots count; max
  5 per round), first win of the UTC day +250 on top of RoundSystem's existing +250. Per-round total published as
  attribute `BattlePassRoundXP` for the "+145 XP" pop. RoundSystem/WaterDeath/KillPlane untouched (it only listens to
  PlayerEliminated, RoundWon and the InRound/RoundFrozen attributes).
- **Claims** (BattlePassClaimServer, replaces the v229 one; same remote, same arguments):
  `BattlePassClaim(track, tier)` as before; NEW `BattlePassClaimAll()` claims every eligible tier in one server call
  (1 per 2 s); NEW server->client `BattlePassClaimed(list)` with `{track, tier, reward, dupe={kit,cash}|nil, featured}`
  per claim so the client plays the right FX (Seraph reveal on `featured`). Checks: real slot, premium attribute,
  level, not already claimed, profile loaded, one claim job per player at a time; the flag is set BEFORE granting and
  rolled back only if the grant fails (so a reward is never lost and never doubled). Rewards go through ServerUtil:addCoins,
  ServerUtil:addAttribute("Rolls"), PotionManager.AddPotion and InventoryManager:addKit. DataSaveNow is fired after claims.
- **Premium**: `BattlePassData.PremiumGamePassId = 0` -> the BUY button never opens a prompt. Nguyen creates a Game Pass
  "Battle Pass Premium" (suggested 399 R$) and pastes its id there; the purchase-finished handler and the on-join
  ownership check (unchanged from v229) then set `BattlePassPremium`.

## Files -> where they go
| File | Instance | Class | |
|---|---|---|---|
| BattlePassData.lua | ReplicatedStorage.BattlePassData | ModuleScript | REPLACES v229 (same API + curve, claimable, flag, XP, DupeCash, Season*) |
| BattlePassClaimServer.lua | ServerScriptService.BattlePassClaimServer | Script | REPLACES v229 (superset) |
| BattlePassXP.lua | ServerScriptService.BattlePassXP | Script | NEW |
| patches/apply_view_patches.py | (tool) | | makes the CURRENT BattlePassView + IndexView use levelFromXP/progress |

`python3 patches/apply_view_patches.py <BattlePassView source> <IndexView source>` (4 + 1 anchored edits; reference
results + diffs for v229 in patches/). Skip it if the revamped BattlePassView ships at the same time (it must call
levelFromXP/progress itself). PlayerCard (Dark Tech, being replaced) still shows its own 1,000-XP "level"; untouched.

## Saving (additive only, no DataManager/DataSaveCore change)
New saved data = only new `BP_*` attributes (BP_<Track>Claimed_<tier> for new tiers, BP_FirstWinDay), which DataManager's
existing BP_* sweep already saves into `bpClaims`. `BattlePassRoundXP` is deliberately not BP_-prefixed (never saved).
Migration: saved XP kept and maps to the same or a higher tier; tiers claimed under the old table stay claimed.

## Tests (Lune, real v229 DataManager + DataSaveCore + InventoryManager + PotionManager + ServerUtil + AntiCheat)
```
cd /home/user/tab/files/game/night/modules
/home/user/tab/work/rbx/lune run BattlePass/tests/test_bp.luau   # 59 checks
```
- curve table, level edges (0/1099/1100/51239/51240, NaN, negative), migration never lowers a tier, free row exactly
  1,3,..,23,25, premium 25, tier 25s, only existing reward types, no Celestial Potion, id 0 never prompts;
- claim once / twice / before reaching / premium without pass / 7 malformed calls / claim-all spammed 5x in one frame =
  each tier exactly once with exact cash+roll totals; 33 rewards in one claim-all at max; dupe Phantom -> 1,000; kits +
  potions through the real managers; failed grant rolls back and is claimable later exactly once; unloaded profile refused;
- XP: played + survival + knocks (cap 5) = 250 for a 201 s round, idle 0, short round, survival cap, first win once per
  UTC day, AFKMode, leaving mid-round;
- SAVE PROOF: a realistic v229 profile (old claims, 7,000 XP, settings, passes, kits, quests) loaded + saved by the real
  DataManager with this module installed writes a record **identical** to the v229 game's and field-for-field equal to
  the original; every attribute after load identical; after a claim the save differs ONLY by the new BP_FreeClaimed_5
  key and the potion it gave; rejoin keeps the claim and refuses a second one.

## Not play-tested
Live DataStore timing and real round flow were exercised by the harness only (fake DataStore with Roblox's
UpdateAsync semantics). Undo: restore the v229 BattlePassData + BattlePassClaimServer, delete BattlePassXP.
