# ItemsV2: the 14-item rebuild. Install steps for LANE A (lane C2, Tab, Oct 14 2026)

Lane C2 never writes the game file. Lane A runs one script on its working copy. The script moves every old item into
an undo folder, puts in the 14 new tools (real meshes) plus the Shield meter base, and patches ItemHandler. It was
tried on a scratch copy of **v236backup**, and every check below passed there. Nothing here is play-tested in a real
server.

Design source: night/ITEMS-REBUILD.md (numbers, sizes, VFX/SFX). Models: night/models/ (lane B), uploaded and approved
as Roblox Models (mesh/assets.json).

## 1. Run it (one command)
```
cd /home/user/tab/work/items      # any dir
/home/user/tab/work/rbx/lune run /home/user/tab/files/game/night/modules/ItemsV2/apply_itemsv2.luau <workNNN.rbxl> <NNN>
```
- `<workNNN.rbxl>` is your working copy. It is written in place, the same way as your apply_v23x.luau.
- `<NNN>` is the version you are building (e.g. 238). The undo folder is `ServerStorage.SOPv<NNN>_Removed`.
- Add `--roundsystem` only if the root says so (see section 3). By default RoundSystem is untouched.
- The script needs `python3` (it runs the two ItemHandler patchers on a temp file). It refuses and writes nothing if
  ItemsV2 is already in, an anchor doesn't match, or a target is missing.
- It prints whether the patched ItemHandler is byte-identical to the copy every test ran on. On v236 it is. If it ever
  prints WARNING, ItemHandler changed after v236, and you need to re-run the tests in section 4 on that place's dump.

## 2. What the script changes (nothing is deleted)
| What | Before | After | Original kept as |
|---|---|---|---|
| ServerStorage.Items | 326 old tools (no scripts inside them) | the 14 new tools from ItemsV2-Tools-mesh.rbxm (111 MeshParts) | `SOPvNNN_Removed.Items_old` (the whole folder, moved) |
| ReplicatedStorage.ItemSystem.ItemDefs | 326 entries | ItemsV2/ItemDefs.lua (14 entries, VERSION 300) | `ItemDefs_old` |
| ServerScriptService.ItemCap | cap 20 | ItemsV2/ItemCap.lua (cap 6, starter Sword not counted, same API) | `ItemCap_old` |
| ServerScriptService.ItemHandler | v229 engine | + MeterItem's 2 hook edits + ItemsV2's 7 additive edits (patches/*.diff) | `ItemHandler_old` (Disabled) |
| NEW ReplicatedStorage.SOPMeterItem | | MeterItem/SOPMeterItem.lua (ModuleScript) | |
| NEW ServerScriptService.MeterItemServer | | MeterItem/MeterItemServer.lua (Script) | |
| NEW StarterPlayerScripts.MeterItemClient | | MeterItem/MeterItemClient.lua (LocalScript: the % pill) | |
| NEW ServerScriptService.ItemsV2Server | | ItemsV2/ItemsV2Server.lua (Script) | |
| NEW StarterPlayerScripts.ItemsV2Client | | ItemsV2/ItemsV2Client.lua (LocalScript: receive card, pips, used-up break + toast, item VFX) | |
| NEW ReplicatedStorage.ItemsV2Event, .SOPMeterItemAction | | RemoteEvents (the servers would make them; made up front so clients never wait) | |

**Not touched:** ItemClient, BotAI, CombatUtil, KnockTag, BotBackpack, CenterLootSpawner, Necromancer, the ActionHUD,
Sprint, the battle pass, streaks, DataManager/DataSaveCore, the Shop, the lobby, and water/rise.
- **Do NOT reinstall the ActionHUD or Sprint modules.** The live copies are already right. v236's SprintServer equals
  the module, so it refuses sprint while the Shield is up. v235's SOPActionHUD (your hotbar fix) already draws the meter
  arc and reads each tool's icon from ItemDefs `action`.
- Nothing new is saved: no DataStore keys, and no DataManager/DataSaveCore change.

The ItemHandler edits, in plain words:
- They only route and call hooks. push(), the knockback powers, hit detection, targets and cooldown rules are unchanged.
- Meter items (Shield / Phoenix Feather / Gust Fan) go to ItemsV2Server. Bots reach them through the same BotUseItem
  path, so BotAI needs no change.
- Hookshot = the existing hook (hit a player) or grapple (hit the world).
- Turbo Soda = the Energy Drink branch.
- A Freeze Ray zap on a raised Shield fizzles and you keep the zap.
- A blocked blast, projectile or melee hit costs Shield meter (8 %, heavy 15 %).

## 3. The RoundSystem patch: NOT needed. Optional, 1 line
- **Without it (default, recommended for tonight's "no RoundSystem changes" rule):** everything works.
  - RoundSystem still gives one item every 10 s (its own ITEM_INTERVAL, unchanged).
  - The cap of 6 applies, because RoundSystem calls ItemCap.isFull/isModelFull and ItemCap is the new one.
  - A duplicate tops up the one you hold (+REFILL) instead of a second tool.
  - Every grant shows the item's own receive card.
  - What you lose: picks are UNIFORM over the 14 tools instead of rarity-weighted (Common 10 / Rare 6 / Epic 3). That
    includes the starter Sword, and a Sword grant only "refills" it, so about 1 grant in 14 is wasted.
- **With `--roundsystem`:** one line is added at the top of `giveRandomItemToModel`. It hands the pick to
  `_G.SOPItemsV2.giveToModel` (a weighted pick, never the Sword, plus refill and card) when ItemsV2Server is running, and
  falls back to the old code otherwise.
  - `giveRandomItem` itself is untouched, so the cap toast and RoundUIEvent "ItemReceived" still fire. FirstItemTip,
    ItemPickupEffects and the kill-feed toast keep working. (The earlier 2-line version skipped those; it was cut to 1
    line today.)
  - The original is kept as `RoundSystem_old` (Disabled).
- **Rise-proof implications:**
  - Default: RoundSystem/WaterDeath/WaterImmune md5 stay SAME. On the installed scratch the rise CSV is **SAME** as
    rise_v218 (harness_v207_rise).
  - With `--roundsystem`: your `md5 RoundSystem` gate reads DIFF by exactly that one line. test_install proves the patched
    file minus the line is byte-identical to v236's. The line sits in the item giver, not in round flow, timing, water,
    placement or kill credit. I only ran the rise harness on the default install, so re-run it if you take the flag.

## 4. Tests (Lune; run from /home/user/tab/files/game/night/modules)
Make a dump of your built place first, the usual way (dump213.luau → srcNNN/).
```
L=/home/user/tab/work/rbx/lune
$L run ItemsV2/tests/test_install.luau <baseNNN.rbxl> <workNNN.rbxl> <NNN> [--roundsystem]   # 46 checks (50 with --roundsystem)
$L run ItemsV2/tests/test_itemsv2.luau <srcNNN/>       # 134: all 14 items on the real engine: hits, misses, owner immunity, meter, charges, giving rule, bots, kill credit
$L run ItemsV2/tests/test_v235_compat.luau <srcNNN/>   # 55: the live HUD shows each item's custom icon + uses; engine scripts unchanged; Sprint refuses while shielded
$L run ItemsV2/tests/test_client.luau                  # 37: receive card, pips, used-up break + toast, block/broken, miss FX, custom icons only
$L run ItemsV2/tests/test_swap.luau                    # 89: the mesh tools (sizes, welds, grips, names)
$L run MeterItem/tests/test_meter.luau                 # 25: Shield meter math
$L run MeterItem/tests/test_meter_live.luau            # 41: meter server + client with the real CombatUtil/AntiCheat + Sprint
```
Results on v236 (11:06-12:15Z Oct 14): test_install 46/46 (and 50/50 with --roundsystem), test_itemsv2 134/134,
compat 55/55, client 37/37, swap 89/89, meter 25/25, meter_live 41/41. Rise **SAME**.

**Your usual harness suite changes, by design.** These harnesses test the 326 OLD items by name, so they cannot pass
at the v222/v236 counts once ItemsV2 is in. The results on the installed scratch (runh.sh) are below. Replace those
gates with test_itemsv2 + test_install; all the other harnesses must stay at their usual counts.
Your `h_vs_h222` line in pipe.sh will read DIFF for this version. That is expected; compare against the table instead.
| runh.sh harness | v236 baseline | installed ItemsV2 scratch | Why | Gate to use after ItemsV2 |
|---|---|---|---|---|
| v96 items (gameclock) | 811-883 pass | errors at once: it looks up "Bow" | tests the 326 old items | **ItemsV2/tests/test_itemsv2.luau** (134; it is built on the v96 world) |
| v194 aim | 82 | errors: old "Bow"/projectile names | old items | test_itemsv2 (Longbow/Fireball/Hookshot shots) |
| v196 touch | 52 | 51 + 1 fail: "≥ 40 aimed items" (now 4) | count floor | `harness_v196_touch_itemsv2.luau <srcNNN/>` = **52/52** |
| tooltip | 23 | errors: picks "Bow", "Toilet"..., floor 311 items | old names | `harness_v192_tooltip_itemsv2.luau <place>` = **23/23** |
| timer | 60 | 44 then errors on old names | old names | `harness_v193_timer_itemsv2.luau <place>` = **60/60** |
| lobby | 6 | 6 | | unchanged |
| respawn (strict) | 22 + the same 1 FAIL as v236 | 22 + the same 1 FAIL | pre-existing in your h236 too | unchanged |
| water | 5 | 5 | | unchanged |
| v200a/b/c selfaffect | 197/192/133 | a/b hit the time limit on a loaded box, 0 fails; c 133 | they read their own fixed old-item dump, not the place | not meaningful after ItemsV2 (test_itemsv2 owns owner immunity) |
| kill (harness_v229_kill) | 32 | **32/32** | | unchanged |
| rise (harness_v207_rise) | rise_v218.csv | **SAME** | | unchanged |

The three `_itemsv2` copies sit in /home/user/tab/work/items/ (the originals' folder, so their relative requires work).
Reference copies are in tests/harness_copies/. Each is the original with only the picked tool names and the count floor
changed.

## 5. Meshes (already done; nothing for lane A to do)
- ItemsV2-Tools-mesh.rbxm already holds the real lane B meshes. They are 14 Models uploaded through Open Cloud, all
  Approved (mesh/assets.json).
- The importer read the FBX in cm, so the scale is 0.01, uniform. It already turned the +Z front to Roblox's -Z, so no
  extra 180° turn is applied (the guns and the Shield face forward).
- To redo it: `lune run mesh/swap_meshes.luau ItemsV2-Tools.rbxm mesh/downloads ItemsV2-Tools-mesh.rbxm`, then test_swap.
- The lineup check: the uploaded meshes have the same part names, counts and sizes (within 0.03 studs) as
  night/models/*.obj/fbx, and those are the files lane B rendered in night/items-lineup.png. A raster of the OBJs is in
  mesh/lineup-check-front.png and -side.png.
- One label nit: the lineup says Black Hole Bomb 2.3 studs (its meta box counted the tilted rings), but the real model
  is 2.0 × 2.0 × 1.6.

## 6. Risks / not done
- **Not play-tested.** All of this ran in Lune mocks against the real scripts. Feel, VFX timing, mesh grips in the hand
  and the receive card on a real phone are unverified.
- **Double notice per grant:** RoundUI's kill-feed toast "You got an item!" still fires next to the new receive card.
  Optional polish for lane A's GUI batches: in RoundUILocalScript's "ItemReceived" branch, skip the toast when
  `ReplicatedStorage:FindFirstChild("ItemsV2Event")` exists.
- **Centre loot:** CenterLootSpawner paints only the Handle gold, so a mesh tool looks mostly normal inside the orb.
  It still works: claiming it gives the card, or a refill on a duplicate. Necromancer skeletons hold a random new tool,
  which is only cosmetic. BotManager.equipRandomTool is unused.
- **Kit abilities while the Shield is raised are NOT blocked** (MeterItem note; that is a balance call, left alone).
- **Place size:** about +1.9 MB, from the mesh tools. Old tools stay in the undo folder, as the rules require.
- **Undo:** republish the previous backup. Or by hand: move `SOPvNNN_Removed.Items_old` back as ServerStorage.Items,
  restore the 3 (4) `_old` sources, and delete the 5 new scripts and 2 remotes.
