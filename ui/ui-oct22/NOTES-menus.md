# SOP Test: Roll, Blessings and Items menus dark restyle (v393 candidate), Oct 22 2026, UI overhaul part 2

**Status: CANDIDATE FILE ONLY.** It is not published and nothing is live. No Studio was used. The game stays private.
- Base: `ui-oct22/surviveonpillars-TEST-v392-settings-candidate.rbxl` (= live v391 + the Settings redo; md5 78b69923f576813898b44dfc06668c74)
- Candidate: `ui-oct22/surviveonpillars-TEST-v393-menus-candidate.rbxl` (md5 11a15effaec57d1309265e34bf75bc05). It has the Settings redo too.
- Rebuild: `cd ui-oct22/menus/w && /home/user/tab/work/rbx/lune run apply_v393.luau ../../surviveonpillars-TEST-v392-settings-candidate.rbxl ../../surviveonpillars-TEST-v393-menus-candidate.rbxl`

## Which menus these are
- **Roll** = `StarterGui.RollUI` (RollView: the roll machine with the reel, Roll!, Fast/Auto, Rolls box, 2 pity bars, odds chips).
- **Blessings** = `StarterGui.BlessingsGUI` (BlessingsView: rarity filter chips, card grid, showcase with ability + cooldown, Equip).
- **Items** = `StarterGui.InventoryGUI` (ItemsView, the **"Potions!"** panel the HUD inventory icon opens). This is the only items/consumables menu in the game. The 25 round items (ItemClient/ItemHandler) have no menu. They live in the round hotbar, and I didn't touch them.

## How it was done (and why not by editing the menu scripts)
`RollView` is one of the **71 locked scripts**. It holds the Fast Roll / Auto Roll pass prompts (MarketplaceService), so the lock census counts it as purchase logic. My first build edited the 3 view scripts. The smoke test caught RollView changing, so I threw that build away.

The candidate instead adds **one new LocalScript `DarkSkin` to each of the 3 menus** (the same file in all three). **Every existing script is byte-identical**: RollView, BlessingsView, ItemsView, PotionsClient, KitHandler, all 71 locked scripts and the Settings redo. Because nothing was replaced, there is nothing to keep a rollback copy of. Rollback = delete the 3 `DarkSkin` scripts, and the menus go back to white exactly as they are now.

DarkSkin waits for the menu to build its panel and skins it. It then also skins anything the menu builds later (grid cards on refresh, reel tiles, result, toasts). It only changes looks. It never fires a remote, never writes text or fonts, and never changes layout, sizes, odds, pity, prices or what a button does.

## What changed (all 3 menus, the same treatment as the v392 Settings panel)
- **Panel:** the white Shop-style box becomes the Settings dark gradient #1B2232 → #12161E with an ink UIStroke of 4 (was 5). It gets the faint diagonal stripe backing pattern and the soft blue top glow. The corner stays the kit's 29, like Settings.
- **White and grey plates turn into dark gradient plates** (#2E3A57 → #1B2232, slate edge #46557E): Roll's Rolls Left box, result plate, pity bars and info boxes; Blessings' rarity chips on the cards, the filter chips and the Found chip; Items' "where to get it" chips, the potions total box, the "no luck potion waiting" strip and the grey GET MORE pills. If a menu later paints one of those plates a colour (hover, selected, state), the dark layer switches itself off so the colour shows true.
- **Rarity colours are unchanged:** Rare blue, Epic purple, Legendary gold, Mythical pink, Celestial. Card colours, the gold reel bezel, the lime Roll!/USE! pills and the red/green Fast/Auto switches are also untouched. **Common keeps its pale grey** on the odds chips and the reel tiles, so the tiers still read at a glance.
- **Text:** ink or grey text that now sits on a dark plate turns white (or light grey for captions like "Rolls Left" and the blessing description). The ink shadow text under the white titles is kept. Everything stays FredokaOne, because the menus already were and DarkSkin sets no fonts.
- **Borders:** any border UIStroke thicker than 4 is set to 4. Square-ish plate corners over 14 px are set to 14, but pills and round chips keep their shape. The kit's drop shadows, gloss, icon frames and the signature effects (feathers, bubbles, marquee bulbs, shockwave) all stay.
- **Same numbers and behaviour:** odds chips, pity bars (Legendary 100 / Mythic 250), roll timings, Fast/Auto/Buy, Equip, Roll to find!, USE! and the one-luck-potion rule are untouched. All of that lives in the byte-identical scripts.

## Tests (all pass)
- **Smoke** (`menus/w/smoke_v393.luau`, live v391 vs v392 vs v393): **995 pass / 0 fail**.
  - The 71 locked scripts are byte-identical to the live game, and so is the gamepass 2027030302 script.
  - KitHandler (rolls, odds, pity) is identical.
  - 0 existing scripts changed and exactly 3 new scripts were added (the DarkSkin scripts).
  - RollView, BlessingsView, ItemsView and PotionsClient are byte-identical to v392 and to live.
  - Instance counts are the same in every service (StarterGui +3).
  - ShopGui is identical (also to live). The Settings redo, ReplicatedStorage, ServerScriptService, StarterPlayer and Workspace are identical.
  - DarkSkin has no DataStore, Marketplace, remotes, fonts or text writes.
- **GUI harness** (`menus/w/harness_v393_menus.luau`, the same emulator as Settings, running the real v393 candidate file): **all pass on 7 screens** (pc 1920x1080, laptop, iPad, iPhone 15, iPhone SE, Android, console). That is Roll 36/36, Blessings 47/47 and Items 32/32 on each, 21 runs in total.
  - **Existing behaviour:**
    - Roll: Roll! calls PerformRoll once and the result shows.
    - Blessings: the 7 filter chips, the EPIC filter showing 3, Equip firing SelectKit, Roll to find! opening Roll, and the lock and Equipped tags.
    - Items: USE! fires UsePotion(MythicLuckPotion).
    - In all 3, X closes the panel, there are no script errors, the panel is centred and on screen, and no text is under 8.5 px (smallest 8.7 px, iPhone SE).
  - **New theme checks**, run with the menu just opened and again after using it:
    - The panel has the dark gradient, the patterned backing and a stroke of 4.
    - Every border stroke is 2–4.
    - No light or white flat plate is left.
    - No dark text sits on a dark plate.
  - The same harness on the old v392 file fails exactly those 10 theme checks per menu and passes everything else. So the checks measure the restyle, and the restyle broke nothing.

## Pictures (MOCK-UPS)
These are renders of the GUI tree the real scripts build in the emulator, drawn in a browser. They are not game screenshots, because the real-client lane can't load an unpublished file.
- `ui-oct22/menus/compare-menus.jpg`: before on the left, after on the right. Rows: Roll desktop, Roll iPhone, Roll after a roll, Blessings desktop and iPhone, Items desktop and iPhone.
- Per menu: `menus/{roll,roll-result,blessings,items}-{before,after}-{desktop,iphone}.png`. iPhone = 852x393 pt at 2.97x.
- The reel filler is random each run, so the reel shows different blessings before and after. That is not a change.

## Gaps, honestly
- **Not play-tested in the real client.** It's unpublished, and the tests are emulator and mock-ups.
- **Roll's gold landing ring stays at stroke 5** (it pops to 10, then settles at 5). It's set inside RollView, which is locked, so I left it rather than fight the locked script. It is the only border over 4 in these menus.
- **Not built, on purpose (would be new mechanics or data):** Roll 10x, coin/pack cost tags, Mythic-only banners, packs, relics, sell, item category tabs, the Blessings 3D viewport, lore and damage/stun stats. Items has only potions, so there are no tabs to make. The Blessings showcase already shows the ability and cooldown.
- **Your earlier call:** on Oct 14 you asked for the Roll box to be white "like the shop" (v261/v262). This goes dark per your overnight protocol. If you want Roll white again, delete just RollUI.DarkSkin.
- **Shop is still white** (not touched, as told). Quests, Daily Rewards, Index and Battle Pass are also still white. After this, those plus the Shop are the only white menus.
- Blessings' grid still scrolls on phones (the bottom row is cut until you scroll), same as before.
