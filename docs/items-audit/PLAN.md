# Items plan (proposal — nothing changes until Nguyen OKs it)

## Chunk A: one shared hold + fix the laggy hotbar  (one version, ~3–4 h of my time, 1 preview for Nguyen)

**A1. One shared hold animation (every item, except the ones Nguyen picks)**
- Author 2 new R6 anims (+ R15 copies, the game loads both): `HoldShared` (idle loop, Action priority) and `HoldSharedEquip` (0.25 s raise, Action2). **They key ONLY the right shoulder** (arm forward ~40°, small breathing bob). No Neck, no torso Root, no left arm, no legs. Then walk/run/every blessing's body anims keep the head, torso, left arm and legs, and the Sloth's v325 "body layer" hack stops being needed (it can stay for one version, then come out).
- The use anims (swing, fire, throw, drink, block, slam) stay per type for now: they're short one-shots. Later each can become "special" or shared too.
- Special items keep their own idle (default suggestion, his call): **Longbow** (left-hand bow, needs the two-hand pose) and maybe Shield. Everything else uses the shared one.
- **Where it changes, exactly:**
  - `ReplicatedStorage.ItemSystem.ItemDefs` (**LOCKED**, needs his OK): in each non-special item's `anims` line, set `idle = "HoldShared"` and `equip = "HoldSharedEquip"`. Lines: Shield 28, Sword 39, Fireball 64, Slam Hammer 75, Hookshot 90 (also its `charge = "GunIdle"` → `"HoldShared"`), Phoenix Feather 101, Launch Pad 113, Gust Fan 125 (also `use = "GunIdle"`), Swap Blaster 135, Turbo Soda 146, Black Hole Bomb 159, Banana Peel 170, Freeze Ray 181, Thunder Bat 359, Frost Axe 370, Shadow Knife 382, Magma Wrench 393, Cyclone Machete 406, Wind Sword 416, Bubble Wand 473, Comet Gauntlet 484, Spring Glove 496. Then add 2 entries each to `Defs.Anims.R6` (block starting L268) and `Defs.Anims.R15` (L306). That's ~22 one-word swaps + 4 new lines. No numbers, no gameplay values touched.
  - `ServerScriptService.ItemHandler` (**LOCKED**): **no change needed**. Bots play `d.anims.equip/idle` through `botAnim` (L416–437), which looks names up in `Defs.Anims`, so they pick up the shared hold automatically.
  - `ItemClient` (not locked): L533 and L743 re-play the idle after a shot/cancel. Change to "only if it isn't already playing" (re-`Play()` restarts the loop = the visible pop/surge). L601 stops the idle for a draw: keep it.
  - If he'd rather not unlock ItemDefs: a new small unlocked module can rewrite those names in the shared `Defs` table at startup on server and client (same effect, ItemDefs bytes untouched). It works, but it's a hidden override; editing ItemDefs is cleaner. **His choice.**
- **Grip:** keep `Tool.Grip` as is for now (remodels in chunk B put every Handle on the grip). Per-blessing hand size is adjusted on the kit side (`RightGripAttachment` on the kit rig), not per item.

**A2. Hotbar lag fixes** (all in `StarterPlayer.StarterCharacterScripts.BackpackUI`, not locked; details and line numbers in INVENTORY-LAG.md)
1. Move it to StarterPlayerScripts (one copy per session) and cache icons per item: no rebuild and no 2D→3D pop on every respawn/morph.
2. Show the flat 2D item icons that already exist (`ITEM_PICS`) and drop the 14+ live 3D viewports, or at least delete the black 3D shadow copy.
3. Make the two every-frame loops event-driven (highlight, uses, cooldown, pill text, "^" button position, icon redraw checks).
4. One sync per equip instead of two.
- Gate impact: the hotbar icon test (`w/gate/harness_hotbar_icons.luau`) checks for a 3D ViewportFrame thumbnail per tool. If we switch to 2D icons, that test has to be rewritten to check the 2D icon instead, in the same version.

**A3. Verify:** logic tests on the real scripts (ItemDefs ↔ Items match, every item resolves an idle, the shared anim keys only the right shoulder), a rendered preview of the Sloth + plain R6 walking/running with 4–5 items using the shared hold, the full gate (water/kill plane same, other locked scripts byte-identical, ItemDefs diff = only the anim names), publish PRIVATE, live smoke. What only his phone can confirm: how smooth the hotbar feels.

## Chunk B: remodel the items in batches  (~1–1.5 h per batch of mine + his approval; 4 batches)

Rules for every new model: a size budget (one-handed weapons ≤ ~4 studs long, held props ≤ ~1.5 studs, placeables shown small in hand), the invisible Handle sitting exactly in the grip with `Tool.Grip` identity, 1–3 merged meshes instead of 8–17 parts, flat colours per SOP-ART-STYLE.md, no leftover hidden parts. Old models move to `ServerStorage.SOPvNNN_Removed` (never deleted). Tools live in `ServerStorage.Items`; tool names stay the same, so ItemDefs/ItemHandler need no change for remodels. Each batch: I render previews (alone + in the Sloth's hand) → he approves → build + gate → publish.

Ranked by how bad it looks × how often it's in your hand (Starter > Common > Rare > Epic drop weight):
- **Batch 1 (most seen, worst):** Sword, Launch Pad, Turbo Soda, Banana Peel, Longbow.
- **Batch 2:** Fireball, Gust Fan, Freeze Ray, Phoenix Feather, Shield, Hookshot.
- **Batch 3 (lab grips + Epics):** Bubble Wand, Magma Wrench, Comet Gauntlet, Spring Glove, Black Hole Bomb, Slam Hammer, Shadow Knife, Cyclone Machete, Swap Blaster.
- **Batch 4 (already fine, light pass):** Thunder Bat, Frost Axe, Wind Sword.

Full score list: Sword 100, Launch Pad 50, Longbow 40, Turbo Soda 40, Banana Peel 40, Fireball 30, Gust Fan 30, Phoenix Feather 18, Freeze Ray 18, Shield 12, Hookshot 12, Magma Wrench 12, Bubble Wand 12, Comet Gauntlet 12, Spring Glove 12, Slam Hammer 9, Black Hole Bomb 9, Shadow Knife 9, Cyclone Machete 9, Swap Blaster 6, Frost Axe 6, Wind Sword 6, Thunder Bat 3.

## Effort (estimates, not promises)
- Chunk A: ~3–4 h of build time, one version. My recent builds on this game: animation builds median ~41 min, code builds median ~27 min each, plus the ~25 min gate.
- Chunk B: ~1–1.5 h per batch, plus his look at the previews. Whole roster ≈ 6–9 h over a few sessions. Sloth and future blessings need only a grip check per new model, no animation rework.
