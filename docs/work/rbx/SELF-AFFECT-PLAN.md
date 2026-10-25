> **IMPLEMENTED in v200 (Oct 12 2026 21:41Z, task 260b5b3c).** Built as planned with these differences: no "hits you too" tooltip tags (Nguyen: "nah"), only the 4 false "not you" desc phrases removed; E items unchanged (Nguyen: skip area AOE); timed booms (TNT, Clock Bomb, Radio, Pinata, Cauldron, Decoy confetti) and the 6 chasers use only the 1 s grace (standing next to your own TNT when it goes off gets you); the "stepped out once" distance is the zone radius + 1.5, clamped 4..12 studs, and stepping out during the 1 s counts; blasts need 0.06 s of flight (not 0.2: a 0.2 s floor meant fast rockets could never catch their shooter at close range). Rollback + details: GUI-OVERHAUL-PLAN.md v200 line; tests harness_v200_selfaffect.luau.

# SELF-AFFECT PLAN (v199 candidate) — every item affects its owner too

Audit of v197 (326 items), read from a copy of TEST-v197backup.rbxl (scripts dumped with Lune; ItemHandler/CombatUtil/BotAI identical to work/items/src). Nothing in files/game was touched. Written Oct 12 2026 by task 439f6cff for Nguyen's 4:42 PM ask: *"every item should affect the player as well except maybe for like bows and guns… if they place it down and the player hits it or lands on it, it should affect the player too."*

## Summary

- **Changes (73 items)**: A placed/trap/zone **56**, A* hunters **6**, B blasts away from you **11**.
- **Unchanged**: C shots/throws **48**, D self/targeted/melee **177** (incl. **15 that already hit you**: Cloud Jar, Crystal Shard, Hot Potato, Jelly, Jump Pad, Bounce Shroom, Portal Pads, Rubik's Cube, Slippery Potion, Smoke Bomb, Snow Globe, Tornado, Trampoline, Treasure Map, Xylophone).
- **E — needs Nguyen's call (28)**, auras/trails centred on YOU; recommendation for all = keep you immune (otherwise each use hits yourself): Hammer, Trumpet, Cymbals, Thunder Drum, Gravity Remote, Whistle, Lantern, Chili Pepper, Birthday Cake, Glow Stick, Sponge, Rocket Boots, Accordion, Teapot, Tuba, Kazoo, Popcorn, Harmonica, Didgeridoo, Microphone, Violin, Snorkel, Tuning Fork, Service Bell, Ukulele, Candle, Flute, Paint Bucket.
  - Most interesting E calls: **Paint Bucket** (you zoom/others slow — keep asymmetric?), **Glow Stick / Flute** (trails you draw — you'd walk into them nonstop), **Hammer / Rocket Boots / Popcorn** (blast where you stand/land), **Candle** (dark for all but you).
- **Grace**: 1.0 s after placing AND until the owner first steps out of the zone (`'leave'`), so nothing goes off on you at the drop. Blasts (B) have no grace except a 0.2 s min flight so a throw into your own feet on release doesn't self-blast by accident.
- **Core idea**: one Defs flag per item (`selfAffect = 'grace' | 'blast' | nil`) + 3 shared helpers in CombatUtil. Items without the flag behave byte-for-byte like today, so the sweep is safe to apply mechanically.
- **Fixes that come with it**: no kill credit/hitmarker for hitting yourself (one guard in `push()` + 2 client lines); bots step around their OWN armed hazards; 6 bot throw min-ranges raised so bots don't blast themselves.
- **Estimate**: ~2.5 h for one worker (helpers + flag table 25 min, mechanical sweep 20 min, A*/self-made-zone/blast per-item edits 45 min, bots 20 min, harness 30 min, tests+publish 15 min). Must run AFTER v198 (only one editor).
- **Biggest risks**: self-KOs on your own TNT/Radio/mine (that's the new strategy — worth a one-line tooltip tag "hits you too"); moving hazards that spawn at your feet (Toy Robot, Lawnmower) need the 'leave' grace; bots must avoid their own traps or they'll look dumb.

## How owner exclusion works today (code map)

- `CombatUtil.getTargets(excludeModel)` / `inRadius(pos, excludeModel, R)` / `nearest(pos, excludeModel, R)` (ServerScriptService.CombatUtil): every living fighter except `excludeModel`. **This is the only exclusion mechanism.** ~241 call sites in ItemHandler.
- What gets passed as `excludeModel`:
  - `e.owner` — placed entries (`placed` table, built in `place()` line ~2129: `{kind, model, owner = char, knocker, ownerId, pos, t0, def, dir, cool}`); ~76 sites inside `stepPlaced()` (lines 2136–3028) and its helpers (`ItemHandler.sprinklerStep`, `tentStep`, `radioStep`, `mimicChomp`, `frostStep`, `rainStep`…).
  - `pr.shooter` — projectiles: `explode(pr,pos)` → `blast(…, pr.shooter, …)` (line 464), `soakAt`, `diceRoll`, `melonSmash`, `cornPop`, `honey`, etc. (~9 sites). Projectile raycasts also exclude the shooter (that's the C no-self-hit and stays).
  - `g.owner` (glue puddles, `glues` list line 995), caltrop list (line ~4558), `b.owner` (bees, balls), mine entries (line 5930, `owner = pr.shooter`).
  - `char` — self-used items (~117 sites): auras, dashes, targeted grabs. Unchanged except the 7 self-made zones/blasts listed under A/B.
  - `nil` — already hits everyone: Jump Pad, Trampoline, Jelly, Mushroom Pad, Tornado, Slippery Potion ice, Smoke, Crystal Shard, Snow Globe dome (physical), Hot Potato (only the holder is skipped).
- `blast(itemId, p, pos, owner, knocker, ownerId, fallbackDir)` (line 441) = radius knock used by TNT, Fireball, Rocket, Dice, Melon, mine, Snail, Igloo… excludes its `owner` arg.
- **Reference pattern already in the game**: Tornado (line 3275) uses `inRadius(…, nil, …)` and `push(…, t.model ~= e.owner and e.knocker or nil)` — hits its owner with no self-credit. The plan generalises exactly that.
- Kill credit: `push(root, dir, power, lift, knocker)` tags `knocker`; nothing stops a self-tag today because it never happened.
- Client: `ItemClient` shows a hitmarker when `ownerId == player.UserId` (lines ~1091, ~9823) → would ding when you hit yourself.
- Bots (`BotAI`): **no hazard avoidance at all** today (only Decoy chasing, line 211). Movement funnels through `walkTo(goal)` (line 434).

## Minimal code change

1. **ItemDefs** — one table at the end, copied onto each item:
```lua
Defs.SelfGrace = 1.0 -- s after placing before the owner can trigger their own thing
Defs.SelfAffect = { -- 'grace' = placed/zone (grace + until-left), 'blast' = area away from you, 'hunter' = like grace but target choice stays enemies-only
  BearTrap = "grace", TNT = "grace", ... (A list below), Snail = "hunter", ... (A* list), Fireball = "blast", ... (B list) }
for id, v in pairs(Defs.SelfAffect) do if Defs.Items[id] then Defs.Items[id].selfAffect = v end end
-- optional per item: Items.X.selfLeaveR = studs the owner must get away once (default = zone radius + 1, fallback 6)
```
2. **CombatUtil** — 3 helpers:
```lua
CombatUtil.SELF_GRACE = 1.0
-- placed/zone entry e = {owner, def, t0, pos}: who to exclude right now
function CombatUtil.selfEx(e)
  local sa = e.def and e.def.selfAffect
  if not sa or not e.owner then return e.owner end
  if e.ownerFree then return nil end
  if os.clock() - (e.t0 or 0) < (e.def.selfGrace or CombatUtil.SELF_GRACE) then return e.owner end
  local r = e.owner:FindFirstChild("HumanoidRootPart")
  if not r or (r.Position - e.pos).Magnitude > (e.def.selfLeaveR or 6) then e.ownerFree = true return nil end
  return e.owner -- still standing in it since placing: wait until they step out once
end
-- projectile pr: area part of a shot
function CombatUtil.blastEx(pr) local sa = pr.def and pr.def.selfAffect
  if sa == "blast" and os.clock() - (pr.tSpawn or 0) > 0.2 then return nil end return pr.shooter end
-- no self-credit
function CombatUtil.credit(victimModel, ownerModel, knocker) if victimModel == ownerModel then return nil end return knocker end
```
3. **Mechanical sweep in ItemHandler** (safe: unflagged items return the same owner):
   - inside `stepPlaced` + its helper fns: `getTargets(e.owner)` → `getTargets(CombatUtil.selfEx(e))`, `inRadius(X, e.owner,` → `inRadius(X, CombatUtil.selfEx(e),`, `blast(a, b, c, e.owner,` → `blast(a, b, c, CombatUtil.selfEx(e),`.
   - glue / caltrops / mine / corn lists: store `t0` + `def` on the entry, same substitution for `g.owner` etc.
   - projectile area sites: `blast(…, pr.shooter, …)` and `inRadius(spot, pr.shooter, …)` in explode/gravityWell/soakAt/diceRoll/melonSmash → `CombatUtil.blastEx(pr)`.
4. **`push()` guard (one place covers every item)**: at the top of `push(targetRoot, dir, power, lift, knocker, …)`: if `knocker` is the Player whose Character owns `targetRoot` (or the bot model itself) → `knocker = nil`. Plus the 2 client hitmarker lines: skip when the victim model is `player.Character`.
5. **Per-item edits (manual, ~15 items)**:
   - **A* hunters** (Snail, Rain Cloud, Tiki Torch, Igloo, Toy Train, Wind-up Mouse): after the sweep, put `e.owner` back on the line that CHOOSES the target (nearest enemy to chase/drop on), keep `selfEx(e)` on contact/boom lines. ~2–3 sites each.
   - **Self-made zones/blasts** (Coconut palm, Thermos column, Dynamite boom, Snowflake beams, Tambourine skips, Ladder, Snow Cone burst): these pass `char`; build a tiny `{owner=char, def=def, t0=t0, pos=spot}` and use `selfEx` (Coconut/Thermos/Ladder) or `nil` with a 0.2 s delay (Dynamite/Snowflake/Tambourine/Snow Cone burst).
   - **Decoy**: keep the trigger `e.owner` (else it pops beside you), sweep only the confetti blast.
   - **Tornado**: keep, but respect the owner's own Shield like everyone else (it currently ignores it for the owner).
   - **Wrench / Vacuum**: re-wired/spat traps already change `e.owner` → they keep working with the new rule; no edit.
6. **Tooltips**: append " Hits you too!" (or similar) to Defs.ShortDesc / desc of the 73 changed items where it fits ≤38 chars, and remove the "(not you)" / "They never hit you." phrases (TNT, Clock Bomb, Gong, Pinata).

## Bots

- **Avoid own hazards**: in `walkTo(goal)` call `goal = BotAI.avoidOwn(model, goal)`: loop `ItemHandler.placed` (+glue/caltrop/mine lists) where `e.owner == model` and `e.def.selfAffect`, and if the goal or the straight path passes within (zone R + 2) of `e.pos`, slide the goal sideways out of it. Also every 0.5 s: if the bot is standing inside its own ARMED zone (`CombatUtil.selfEx(e) == nil`), step out. Beginner flavour: 10–15% of bots (personality `clumsy`) skip the check, so bots occasionally get got by their own trap like a real kid would.
- **Don't drop at your own feet in a fight**: bots already place where they stand; with the 1 s + until-left grace that's fine as long as the avoid step runs.
- **Blast min ranges** (Defs `bot.min`, so bots don't throw into their own radius): Gravity Bomb 14→19, Water Balloon 6→10, Lucky Dice 10→15, Watermelon 8→10, Bomb Bag 8→10, Corn 6→12 (Fireball 12 / Rocket 12 / Glue 10 / Caltrops 8 / Snow Globe 10 already clear their radius).
- **Hunters**: unchanged targeting (they never chase their owner).

## Test harness (new `harness_v199_selfaffect.luau`, same srvmock world as harness_v96)

1. **Sweep all 326**: for each item, owner fighter + 1 enemy bot. Snapshot an "affected" fingerprint on the owner (SOPItemKnock BodyVelocity present, `SOP_SpeedMods` attribute, any `SOP*` attribute/child added, CFrame jump > 3 studs).
   - A / A*: use item, step 0.5 s with the owner ON the spot → owner NOT affected (grace). Move owner 10 studs away, step 1.2 s, move back onto the zone/trigger, step 3 s → owner affected. Enemy still affected as before.
   - B: throw at the floor 4 studs from the owner (projectiles) / trigger the boom with the owner in radius → owner affected; same throw at 25 studs → not affected.
   - C / D / E: owner stands at the target spot / in front / in radius for 3 s → owner NEVER affected (regression guard for Nguyen's bow/gun exception and the auras).
2. **Credit**: owner knocked by own item → `LastHitBy` not set to owner, no kill credit, `stats.hits` unchanged.
3. **Bots**: bot places Bear Trap / TNT / Glue, walk goals that cross it get bent around (assert path min distance > R); clumsy bot is allowed to step in.
4. **Grace edge cases**: Toy Robot/Lawnmower spawned at feet don't hit the owner in the first 1 s; owner who never leaves the Thermos column doesn't float; owner's Shield blocks own trap.
5. Then the usual: harness_v96 ALL PASS (its existing "owner not hit" asserts for the 77 items must be flipped — expect ~20–40 assertion edits), v194_aim, v196_touch, compile check, live smoke 0 errors.

## Every item (326)

### A — placed / trap / zone (owner affected after grace) — 56

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Banana Peel | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Bathtub | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Bear Trap | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Bomb Bag | owner excluded | Land mine 20 s: arms for everyone incl. you (grace 1 s, then until you first walk 8+ studs away). Forget where you threw it and it's yours. | medium |
| Bonsai | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Boombox | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Bowling Pin | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Cactus | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Caltrops | owner excluded | Spikes where it lands: you trip on them too after grace. | low |
| Catapult | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Cauldron | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Clock Bomb | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Coconut | owner excluded | Palm tree zone in front of you for 8 s: owner under it gets bonked too (grace until you first step out / 1 s). | low; don't stand under your own tree |
| Corn | owner excluded | Kernels pop 2.4 s where it lands: they bonk you too if you're within 9. | low |
| Crab | owner excluded | Moving hazard / conveyor: it bulldozes / carries / pinches / mows / fires at you too if you're in its way after grace. | Robot/Mower spawn at your feet; grace must be 1 s + 'until left' |
| Decoy | owner excluded | Trigger stays enemy-only (else it pops instantly by you), but the confetti blast hits you if you're in it. | low |
| Disco Ball | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Fire Hydrant | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Garden Rake | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Glue Bomb | owner excluded | Glue puddle 6 s: you get slowed/no-jump too if you walk in after grace. | medium; glue at your own feet |
| Gong | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Hammock | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Harp | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Hot Dog | owner excluded | Moving hazard / conveyor: it bulldozes / carries / pinches / mows / fires at you too if you're in its way after grace. | Robot/Mower spawn at your feet; grace must be 1 s + 'until left' |
| Jack-in-the-Box | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Jukebox | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Lawnmower | owner excluded | Moving hazard / conveyor: it bulldozes / carries / pinches / mows / fires at you too if you're in its way after grace. | Robot/Mower spawn at your feet; grace must be 1 s + 'until left' |
| Lighthouse | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Llama | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Metronome | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Microscope | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Mushroom Lamp | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Piano | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Pinata | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Pinball Flipper | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Pinwheel | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Radio | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Rubber Duck | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Scarecrow | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Skateboard | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Snowman | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Spinning Top | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Sprinkler | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Tent | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Tetherball | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Thermos | owner excluded | Hot-air column left where you used it for 5 s: you start inside it. Grace until you first leave the column; walk back in and you float too. | medium; using it while standing still = you float yourself unless grace is 'until left' |
| TNT | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Toy Robot | owner excluded | Moving hazard / conveyor: it bulldozes / carries / pinches / mows / fires at you too if you're in its way after grace. | Robot/Mower spawn at your feet; grace must be 1 s + 'until left' |
| Toy Ship | owner excluded | Moving hazard / conveyor: it bulldozes / carries / pinches / mows / fires at you too if you're in its way after grace. | Robot/Mower spawn at your feet; grace must be 1 s + 'until left' |
| Traffic Cones | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Traffic Light | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Treasure Chest | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Typewriter | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |
| Volcano | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Windsock | owner excluded | Zone / timed blast around the placed thing: you're affected if you're in the zone when it goes off (TNT/ClockBomb/Radio/Pinata currently say 'not you'). | standing next to your own TNT/Radio = self-launch; that's the strategy now |
| Wishing Well | owner excluded | Trap / contact hazard: you trigger it too if you step on / touch / cross it after grace. | you can now lose to your own trap; bots must avoid their own |

### A* — placed or summoned HUNTER (still targets enemies; its contact/boom also catches the owner) — 6

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Igloo | owner excluded | Hunts the nearest enemy (target stays enemies-only); its final BOOM/ZAP/FWOOSH/burst hits you too if you're in radius. | low; don't chase your own snail into its target |
| Rain Cloud | owner excluded | Hunts the nearest enemy (target stays enemies-only); its final BOOM/ZAP/FWOOSH/burst hits you too if you're in radius. | low; don't chase your own snail into its target |
| Snail | owner excluded | Hunts the nearest enemy (target stays enemies-only); its final BOOM/ZAP/FWOOSH/burst hits you too if you're in radius. | low; don't chase your own snail into its target |
| Tiki Torch | owner excluded | Hunts the nearest enemy (target stays enemies-only); its final BOOM/ZAP/FWOOSH/burst hits you too if you're in radius. | low; don't chase your own snail into its target |
| Toy Train | owner excluded | Moves toward enemies; anyone it touches (incl. you, after grace) gets hitched / flipped. | low |
| Wind-up Mouse | owner excluded | Moves toward enemies; anyone it touches (incl. you, after grace) gets hitched / flipped. | low |

### B — blast/splash away from the user (owner in radius gets hit) — 11

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Dynamite | owner excluded | Fuse chases the nearest enemy then BOOM: owner in blast radius gets hit too (the chase target stays enemies-only). | low; Dynamite lit near you can catch you if the enemy runs back at you |
| Fireball | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |
| Gravity Bomb | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |
| Ladder | owner excluded | Topples forward 11 studs; anyone under it, including you if you walk under it after 0.3 s, gets pinned. | low; you're at the base so normally out of it |
| Lucky Dice | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |
| Rocket Launcher | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |
| Snow Cone | owner excluded | Rolling snowball (no self-pickup) but the final BURST should hit you if you're in radius. | low |
| Snowflake | owner excluded | 6 ice beams fire out from the VICTIM: if you stand on a beam you get blasted too. | low; makes standing next to your target risky |
| Tambourine | owner excluded | Each skip bonks whoever is where it lands (small area 4-11 studs away): owner included if standing there. | very low |
| Water Balloon | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |
| Watermelon | owner excluded | Explodes/splashes where it lands: owner inside the radius gets hit too (direct hit still can't be you). | rocket fired at a close enemy = self-knock; that's the intended tradeoff |

### C — shot / thrown / rolled at others (no self-hit, Nguyen's exception) — 48

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Alarm Clock | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Beach Ball | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Bee Hive | doesn't target owner | Summoned bees / shell hunt enemies (like homing shots). No self-hit. Unchanged. | none |
| Bolas | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Boomerang | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Bow | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Bowling Ball | doesn't target owner | Thrown/rolled/spat at others. No self-hit (Nguyen's exception). | none |
| Bubble Tea | doesn't target owner | Thrown/rolled/spat at others. No self-hit (Nguyen's exception). | none |
| Bubble Wand | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Bucket | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Buzzsaw | doesn't target owner | Ricochets. Currently can't hit you. Keep no self-hit (it's a shot); optional: let a ricochet hit you after 0.5 s for chaos. | none |
| Cannon | doesn't target owner | Turret: aims shots at enemies. Shots = Nguyen's 'you shoot it' exception; no self-hit. Unchanged (optional: LavaLamp splats could hit you if you stand where a blob lands). | none |
| Cotton Candy | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Cream Pie | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Donut | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Dreamcatcher | doesn't target owner | Turret: aims shots at enemies. Shots = Nguyen's 'you shoot it' exception; no self-hit. Unchanged (optional: LavaLamp splats could hit you if you stand where a blob lands). | none |
| Firework | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Fishbowl | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Fishing Rod | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Frisbee | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Golf Club | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Gumball Machine | doesn't target owner | Turret: aims shots at enemies. Shots = Nguyen's 'you shoot it' exception; no self-hit. Unchanged (optional: LavaLamp splats could hit you if you stand where a blob lands). | none |
| Harpoon Gun | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Hockey Stick | doesn't target owner | Ricochets. Currently can't hit you. Keep no self-hit (it's a shot); optional: let a ricochet hit you after 0.5 s for chaos. | none |
| Honey Pot | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Ice Cream | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Ice Wand | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Ink Bottle | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Kettlebell | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Lasso | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Lava Lamp | doesn't target owner | Turret: aims shots at enemies. Shots = Nguyen's 'you shoot it' exception; no self-hit. Unchanged (optional: LavaLamp splats could hit you if you stand where a blob lands). | none |
| Panda | doesn't target owner | Rolled/fired at enemies (projectile-like). No self-hit (Nguyen's exception). | none |
| Paper Airplane | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Periscope | doesn't target owner | Rolled/fired at enemies (projectile-like). No self-hit (Nguyen's exception). | none |
| Pizza Slice | doesn't target owner | Shot at one victim; the follow-up (spikes / cheese string / yarn tie) picks people near the victim, never you. Recommend unchanged v1 (optional: let it pick you if you're the closest). | none |
| Pufferfish | doesn't target owner | Shot at one victim; the follow-up (spikes / cheese string / yarn tie) picks people near the victim, never you. Recommend unchanged v1 (optional: let it pick you if you're the closest). | none |
| Slime | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Slingshot | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Snowball | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Spiked Shell | doesn't target owner | Summoned bees / shell hunt enemies (like homing shots). No self-hit. Unchanged. | none |
| Stapler | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Sticky Hand | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Throwing Axe | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Toaster | doesn't target owner | Shot/thrown at others. No self-hit (Nguyen's exception). Unchanged. | none |
| Trident | doesn't target owner | Rolled/fired at enemies (projectile-like). No self-hit (Nguyen's exception). | none |
| Tumbleweed | doesn't target owner | Rolled/fired at enemies (projectile-like). No self-hit (Nguyen's exception). | none |
| Yarn Ball | doesn't target owner | Shot at one victim; the follow-up (spikes / cheese string / yarn tie) picks people near the victim, never you. Recommend unchanged v1 (optional: let it pick you if you're the closest). | none |
| Yo-Yo | doesn't target owner | Thrown/rolled/spat at others. No self-hit (Nguyen's exception). | none |

### D — self-buff / self-move / targeted / melee / already-affects-you (unchanged) — 177

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Abacus | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Acorn | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Anchor | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Anvil | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Bagel | doesn't target owner | Targeted; the chain/splash picks people next to the victim. Currently never you. Recommend unchanged for v1 (optional: let the chain reach you if you're standing next to the victim). | none |
| Bagpipes | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Balloons | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Banjo | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Baseball Bat | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Battery | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Bellows | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Bounce Shroom | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Boxing Glove | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Bubblegum | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Burger | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Butterfly Net | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Castanets | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Chess Knight | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Chopsticks | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Cloud Jar | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Coffee Mug | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Compass | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Confetti Cannon | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Croquet Mallet | doesn't target owner | Targeted; the chain/splash picks people next to the victim. Currently never you. Recommend unchanged for v1 (optional: let the chain reach you if you're standing next to the victim). | none |
| Crown | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Crystal Ball | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Crystal Shard | already affects owner | Already affects you: the wall launches anyone on the spot (code passes no exclusion). Unchanged. | none |
| Cuckoo Clock | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Cupcake | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Dartboard | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Drill | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Easel | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Energy Drink | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Feather | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Feather Duster | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Fire Extinguisher | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Firefly Jar | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Fishing Net | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Flamingo Float | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Fly Swatter | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Foam Finger | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Fortune Cookie | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Freeze Ray | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Frog | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Frying Pan | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Gavel | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Ghost Potion | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Golden Apple | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Gramophone | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Grappling Hook | doesn't target owner | Self-movement shot. Unchanged. | none |
| Guitar | doesn't target owner | Shockwave line runs ahead of you; you can't be in it. Unchanged. | none |
| Gumdrop | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Hair Dryer | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Hairbrush | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Hamster Ball | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Hedgehog | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Horseshoe | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Hot Air Balloon | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Hot Potato | already affects owner | Already affects you: they can pass it back to you by touch and its blast skips only the holder. Unchanged (one small fix: no kill credit to yourself if your own potato blows you off). | none |
| Hourglass | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Hoverboard | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Hula Hoop | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Hypno Pop | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Ice Skate | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Jelly | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Jetpack | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Joystick | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Jump Pad | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Karma Bell | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Kayak Paddle | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Kite | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Knockback Stick | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Leaf Blower | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Lightbulb | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Lightning Staff | doesn't target owner | Targeted; the chain/contagion picks people near the victim. Currently can't jump to you. Recommend unchanged (optional later: let the chain reach you if you stand next to the victim). | none |
| Lobster | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Lunchbox | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Magic Carpet | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Magic Lamp | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Magic Wand | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Magnet | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Magnifying Glass | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Mailbox | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Maracas | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Megaphone | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Mirror Shield | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Mitten | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Mop | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Mystery Box | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Nunchucks | doesn't target owner | Melee at whoever is in front/close. Unchanged. | none |
| Octopus | doesn't target owner | Placed but it GRABS the nearest enemy (targeted). Unchanged. | none |
| Origami Crane | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Owl | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Paint Roller | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Pancake | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Paper Fan | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Paper Lantern | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Parachute | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Penguin | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Pickaxe | doesn't target owner | Melee at whoever is in front/close. Unchanged. | none |
| Piggy Bank | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Pillow | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Pineapple | doesn't target owner | Effect is defined relative to you (looking at you / lined up in front of you / flipped across you / conga behind you); can't include you. Unchanged. | none |
| Pinecone | doesn't target owner | Targeted; the chain/splash picks people next to the victim. Currently never you. Recommend unchanged for v1 (optional: let the chain reach you if you're standing next to the victim). | none |
| Pitchfork | doesn't target owner | Melee at whoever is in front/close. Unchanged. | none |
| Plunger | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Pogo Stick | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Popsicle | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Portal Pads | already affects owner | Already usable by anyone incl. you. Unchanged. | none |
| Pretzel | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Pumpkin | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Quill | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Raygun | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Robot Arm | doesn't target owner | Placed but it GRABS the nearest enemy (targeted). Unchanged. | none |
| Rocking Horse | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Roller Skates | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Rollerblade | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Rolling Pin | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Rotary Phone | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Rubber Chicken | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Rubik's Cube | already affects owner | Already includes you by design (Cube swaps you too, Map race is open to anyone, Xylophone: you're the DJ). Unchanged. | none |
| Salt Shaker | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Sandwich | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Satellite Dish | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Saxophone | doesn't target owner | Targeted; the chain/contagion picks people near the victim. Currently can't jump to you. Recommend unchanged (optional later: let the chain reach you if you stand next to the victim). | none |
| Scooter | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Seashell | doesn't target owner | Wave rolls out in front of you (gust). Unchanged. | none |
| Seesaw | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Shark | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Shield | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Shovel | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Shrink Ray | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Shuriken | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Sled | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Slippery Potion | already affects owner | Already affects you (smoke hides anyone inside; your ice patch already slides you too). Unchanged. | none |
| Smoke Bomb | already affects owner | Already affects you (smoke hides anyone inside; your ice patch already slides you too). Unchanged. | none |
| Snow Globe | already affects owner | Already affects you: the dome is a physical wall for everyone (no owner check in the code). Unchanged. | none |
| Snow Shovel | doesn't target owner | Plow pushes everyone in front of your blade. Unchanged. | none |
| Snowboard | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Sombrero | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Spear | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Spray Can | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Spring Shoes | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Spyglass | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Squeaky Hammer | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Stopwatch | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Sunflower | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Super Mushroom | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Sushi | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Swapper | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Sword | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Taco | doesn't target owner | Targeted; the chain/splash picks people next to the victim. Currently never you. Recommend unchanged for v1 (optional: let the chain reach you if you're standing next to the victim). | none |
| Teddy Bear | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Teleport Pearl | doesn't target owner | Self-movement shot. Unchanged. | none |
| Teleport Remote | doesn't target owner | Beacon is a marker, not a trap; beams the nearest ENEMY to it. Unchanged. | none |
| Telescope | doesn't target owner | Placed BUFF for you / relational to you (sun boosts you, teddy takes your hit, sled yanks enemies to you, hedgehog you already kick). Affecting you 'too' makes no sense. Unchanged. | none |
| Tennis Racket | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Toilet | doesn't target owner | Placed but it GRABS the nearest enemy (targeted). Unchanged. | none |
| Top Hat | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Tornado | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Totem Pole | doesn't target owner | Placed but it GRABS the nearest enemy (targeted). Unchanged. | none |
| Trampoline | already affects owner | Already affects you (anyone can use/get hit; Tornado already flings you, with no kill credit). Unchanged. | none |
| Treasure Map | already affects owner | Already includes you by design (Cube swaps you too, Map race is open to anyone, Xylophone: you're the DJ). Unchanged. | none |
| Trophy | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| UFO | doesn't target owner | Targeted on a chosen enemy. Unchanged. | none |
| Umbrella | doesn't target owner | Self-buff / self-movement. Unchanged. | none |
| Unicycle | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Vacuum | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Waffle | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Walrus | doesn't target owner | Self-buff / self-movement / effect pointed away from you. Unchanged. | none |
| Water Gun | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Watering Can | doesn't target owner | Self-movement ability (the burst/eruption is centred on you / your landing). Unchanged. | none |
| Wheelbarrow | doesn't target owner | Targeted on the nearest/chosen enemy (or lures enemies). Unchanged. | none |
| Wind Fan | doesn't target owner | Directional gust/cone fired from you at others (like a gun). Unchanged; recoil on you already exists where designed. | none |
| Wrecking Ball | doesn't target owner | Melee swing at whoever is in front; can't physically hit yourself. Unchanged. | none |
| Wrench | doesn't target owner | Bonk in front + rewires ENEMY gadgets near you. Unchanged (with self-affect on, re-wired gadgets become owned by you and keep the new rules). | none |
| Xylophone | already affects owner | Already includes you by design (Cube swaps you too, Map race is open to anyone, Xylophone: you're the DJ). Unchanged. | none |

### E — aura or trail centred on the user (Nguyen's call; recommend unchanged) — 28

| Item | Today | Proposed | Risk |
|---|---|---|---|
| Accordion | owner excluded | Bellows hit people at your sides. Recommend keep owner excluded. | n/a |
| Birthday Cake | owner excluded | Hazard attached to / trailing behind you (flames, trail, splash). Recommend owner immune (you'd touch it constantly). | self-burn loop if included |
| Candle | owner excluded | Map goes dark for everyone but you. Recommend keep (it's the whole point). | n/a |
| Chili Pepper | owner excluded | Hazard attached to / trailing behind you (flames, trail, splash). Recommend owner immune (you'd touch it constantly). | self-burn loop if included |
| Cymbals | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |
| Didgeridoo | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Flute | owner excluded | Music-note line you draw as you walk. Recommend owner immune (you walk on it constantly). | self-sweep if included |
| Glow Stick | owner excluded | Hazard attached to / trailing behind you (flames, trail, splash). Recommend owner immune (you'd touch it constantly). | self-burn loop if included |
| Gravity Remote | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |
| Hammer | owner excluded | SLAM hits every side within 8 of YOU. Recommend keep owner excluded (you're the epicentre). | self-pop on every slam if included |
| Harmonica | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Kazoo | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Lantern | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |
| Microphone | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Paint Bucket | owner excluded | Your paint makes YOU zoom and others slow; it already touches you, just with the opposite effect. Recommend keep the asymmetry (it's the item's identity), or make you slowed too (then it's just a slow-zone). | flip would gut the item |
| Popcorn | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Rocket Boots | owner excluded | Landing blast happens up to 18 studs ahead, but YOU are the one landing in it. Recommend keep owner excluded (treat as E).  | would knock yourself off your own landing |
| Service Bell | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Snorkel | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Sponge | owner excluded | Hazard attached to / trailing behind you (flames, trail, splash). Recommend owner immune (you'd touch it constantly). | self-burn loop if included |
| Teapot | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Thunder Drum | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |
| Trumpet | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |
| Tuba | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Tuning Fork | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Ukulele | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Violin | owner excluded | Aura/command around YOU. Recommend keep owner excluded. | self-debuff on every use if included |
| Whistle | owner excluded | Ring/aura centred on you. Recommend keep owner excluded. | self-stun/self-debuff every use if included |

## Ready-to-paste flag table (ItemDefs ids)

```lua
Defs.SelfAffect = {
	-- A
	BananaPeel = "grace", Bathtub = "grace", BearTrap = "grace", BombBag = "grace", Bonsai = "grace", Boombox = "grace",
	BowlingPin = "grace", CactusPot = "grace", CaltropBag = "grace", Catapult = "grace", Cauldron = "grace", ClockBomb = "grace",
	Coconut = "grace", Corn = "grace", Crab = "grace", DecoyDummy = "grace", DiscoBall = "grace", FireHydrant = "grace",
	GardenRake = "grace", GlueBomb = "grace", Gong = "grace", Hammock = "grace", Harp = "grace", HotDog = "grace",
	Jukebox = "grace", Lawnmower = "grace", Lighthouse = "grace", Llama = "grace", Metronome = "grace", Microscope = "grace",
	MushroomLamp = "grace", Piano = "grace", Pinata = "grace", PinballFlipper = "grace", Pinwheel = "grace", Radio = "grace",
	RubberDuck = "grace", Scarecrow = "grace", Skateboard = "grace", Snowman = "grace", SpinningTop = "grace", SpringBoxingGlove = "grace",
	Sprinkler = "grace", TNT = "grace", Tent = "grace", Tetherball = "grace", Thermos = "grace", ToyRobot = "grace",
	ToyShip = "grace", TrafficCone = "grace", TrafficLight = "grace", TreasureChest = "grace", Typewriter = "grace", Volcano = "grace",
	Windsock = "grace", WishingWell = "grace",
	-- A*
	Igloo = "hunter", RainCloud = "hunter", Snail = "hunter", TikiTorch = "hunter", ToyTrain = "hunter", WindupMouse = "hunter",
	-- B
	Dice = "blast", Dynamite = "blast", Fireball = "blast", GravityBomb = "blast", Ladder = "blast", RocketLauncher = "blast",
	SnowCone = "blast", Snowflake = "blast", Tambourine = "blast", WaterBalloon = "blast", Watermelon = "blast",
}
```
