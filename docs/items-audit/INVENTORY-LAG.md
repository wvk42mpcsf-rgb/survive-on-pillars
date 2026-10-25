# Why the hotbar / inventory feels laggy (live v325, read-only)

Main file: **`StarterPlayer.StarterCharacterScripts.BackpackUI`** (LocalScript, 2,192 lines; it draws the 7-slot hotbar, the "^" overflow inventory, the NEXT ITEM pill and the 3D item icons). Line numbers below are from the v325 source. Also read: `ItemClient`, `ItemsV2Client`, `LabItemsClient`, `InventoryGUI.ItemsView`.

**What I could and couldn't prove.** Everything below is *in the code* (certain that it happens). I could NOT measure the milliseconds on his phone: the cloud test server doesn't run client scripts, and I don't run the real Roblox app. So the ranking of which one he actually feels is my judgement. One question for Nguyen would pin it down: is the lag (a) the game stuttering while the hotbar is on screen, (b) a delay between tapping a slot and the item showing up in hand, or (c) icons popping in late / flickering after a respawn or a new item?

## Causes, most likely first

### 1. The whole hotbar is rebuilt from scratch every respawn and every kit morph (certain; very likely felt as (c), likely (a))
- It's a **StarterCharacterScript**, so a fresh copy starts with every new character, including each kit body (the code says so itself, L213 and L865: "this script restarts with every character / kit body").
- Every life it creates 7 slots × ~31 GUI objects (`createSlotUI` L1359–1657, called L1665), clones every held item's parts into 2 ViewportFrames per slot (`renderThumb` L630, `drawSlotIcon` L770), and puts **every** item back on a 2D stand-in picture for at least 1 s (`startStandIn` L974, `STANDIN_MIN_S` L83) before cross-fading to 3D. A new slot is hidden until its picture reports loaded (up to 3 s, `tryReveal` L1054, `PIC_FAIL_S` L100). The old hotbar stays alive until the new one is drawn (`dropOldHuds` L258), so for a moment there are two.
- **Fix:** move it to `StarterPlayerScripts` (one copy per session) and just re-hook the new character's ChildAdded/ChildRemoved and Humanoid. Keep icons cached per ItemId (an item's icon never changes between lives). Stand-in only the first time an item is ever seen.

### 2. 14+ live 3D ViewportFrames for icons (certain they exist; cost on a phone = strong guess)
- Each slot has **two** ViewportFrames: `Thumb` (L1391) and `ThumbShadow` (L1406). The shadow is a second full copy of the item drawn black (L800–816). 7 hotbar slots = 14 viewports, plus 2 per overflow slot. Each copy is the whole tool: 9–18 MeshParts, including the 6 invisible leftover parts (ITEMS.md §4).
- Viewports are one of the most expensive UI elements on mobile (each is its own little 3D render).
- **Fix (best):** use flat 2D icon images per item. The game already has one for all 23 items (`ITEM_PICS`, used for the stand-ins, L861), so the hotbar can show those always and drop all 3D viewports. **Cheaper fix:** delete the 3D shadow viewport (use a 2D drop-shadow image of the same picture, which already exists as `PicShadow`), and strip invisible parts from the copy.

### 3. Two every-frame loops writing GUI properties (certain; likely part of (a))
- **NEXT ITEM pill**, `niUpdate` (L1251–1351) on `RenderStepped` (L1352): runs every frame while in a round. It calls `placeToggle` every frame (L1252; that reads `AbsolutePosition`/`AbsoluteSize` of all 7 slot buttons, which forces a UI layout pass), counts tools by looping the Backpack and the character twice (`niToolCount` L1189, called L1273/L1286), reads blockers (`niBlockers` L1210), and then writes ~25 properties every frame (fill Size L1327, colours L1318–1340, gift Rotation/Position L1335–1336, pill Position L1349) even when nothing changed. Changing Size/Position every frame re-lays-out the GUI.
- **Slot loop** on `RenderStepped` (L2105–2161): every frame for every slot `revealSlot`, `updateFallback`, `applyEquipped` (L2110–2121); at 30 Hz `placeToggle` again (L2125) and `updateSlotDynamic` (uses badge, cooldown sweep, L2047–2074); every 0.5 s `thumbSig` = `tool:GetDescendants()` for every slot (L2127–2151).
- While an item is still on its 2D stand-in, `updateFallback` → `meshState` (L845) asks `ContentProvider:GetAssetFetchStatus` for every mesh/texture of that tool **every frame** after a `GetDescendants` walk (L826–857, L1017). That's ~7 × 15 asset checks per frame for the first 1–6 s of each life.
- **Fix:** make it event-driven. Highlight on the character's ChildAdded/ChildRemoved; the uses badge on the tool's `GetAttributeChangedSignal("Uses")`; run the cooldown sweep only while a cooldown is running; reposition the "^" button and the pill on `AbsoluteSize`/`AbsolutePosition` changed signals, not per frame; update the pill text/fill only when the whole second changes; check mesh status every 0.25 s (or once via the PreloadAsync callback, which is already called in L996); re-draw icons on the tool's DescendantAdded/Removed instead of polling.

### 4. Every equip/unequip runs the full sync twice (certain; small, may add to (b))
- Equipping moves the tool Backpack → Character, which fires both `Backpack.ChildRemoved` (L1974) and `Character.ChildAdded` (L1969). Each calls `triggerSync` (L1852), which defers a full rebuild of the slot list (`table.find` inside loops, L1866–1923) and `refreshVisuals` (L1780), which runs `applySlotVisual` on every slot (`thumbSig` = `GetDescendants` per slot, L1728). So 2 full passes per tap, plus a 3rd if a duplicate is being held back (L1910).
- **Fix:** coalesce syncs (one pending flag per frame), and treat a pure equip/unequip as "move the highlight" without a full re-sync.

### 5. Item scripts that also run every frame on the same phone (certain they run; cost = guess)
- `ItemClient` RenderStepped L713 (aim reticle) and L930 (left-hand bow scan of every player and bot every 0.2 s, plus a per-frame update), `ItemsV2Client` Heartbeat L829 (`C.update` every frame, `scanMeters` 10×/s over every fighter's children, L670), `LabItemsClient` RenderStepped L357 + Heartbeat L782 + a 1 s polling loop L347, `InventoryGUI.ItemsView` RenderStepped L361 (only while that panel is open). Each is modest; together they're a steady cost.
- **Fix:** early-out when no item is held / the panel is closed; scan on events instead of polling.

### 6. Heavy item models (certain; affects in-world FPS more than the hotbar)
- 271 mesh assets for 23 items, 8–17 separate MeshParts per item. Every held item in the server = that many welded parts per player/bot, each its own draw. Remodelling to 1–3 merged meshes per item (with vertex colours or one atlas) cuts this a lot. This is part of the remodel chunk in PLAN.md.

### Minor / not causes
- `UserInputService.InputEnded` is connected once per slot (L1641): 7+ global listeners firing on every touch end. Cheap, but one shared listener is cleaner.
- Overflow slots are created lazily and reused (L1838); no leak there. Connections made by this script die with it, so I found no connection leak across lives. The cost is the rebuild itself (cause 1).
- Equipping is local (`humanoid:EquipTool`, L1652): no network round trip in the tap itself.

## Expected result
Fixes 1–4 are all in BackpackUI (not a locked script). Doing them together should make the hotbar a near-zero per-frame cost and stop the post-respawn pop-in. That's my estimate; it isn't measured on his phone.
