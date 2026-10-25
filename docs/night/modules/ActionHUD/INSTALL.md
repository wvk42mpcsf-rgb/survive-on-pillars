# MOBILE ACTION HUD — install (lane C, Oct 14 2026)
BedWars-mobile style 2D buttons around Roblox's own thumbstick + jump button, replacing ControlSystem's orange
"ITEM" button (and the "USE ITEM" text) and, on touch screens, KitAbilityUI's square ability button.
Layout mockup (NOT a Roblox screenshot): `preview-layout.png` (iPhone 14 left, iPad right).

| Button | Where (j = Roblox jump button size, clamped 64-104 px) | What it does |
|---|---|---|
| ITEM (1.0 j) | left of jump | Icon follows the held item. Press/hold/release goes to `_G.SOPItemInput` (bow draw, swing...) exactly like the old button; old tools without ItemId get `tool:Activate()`; a tap with the item still in the backpack equips it. Gold badge = uses left (`Uses` attribute). Pops when a new item arrives. Hidden when you hold nothing. |
| (meter items) | ring on ITEM | A thin blue arc around ITEM follows the held tool's MeterValue (Shield %, red under 20 % / broken). From MeterItem module. |
| BLESSING (0.8 j) | above-left of jump | Uses the kit ability through KitAbilityUI's own path (Web Shooter aim, Judas target...). Ring in the blessing's rarity colour, dark radial cooldown wipe + seconds, soft "ready" ping every 4 s, the server's fail message ("Nobody close enough!") shown above it. Only in a round with a kit. |
| SPRINT (0.66 j, min 46 px) | furthest left, low | `_G.SOPSprint.toggle()`. White runner = off, mint disc + runner with speed lines = on, stamina arc around it (mint, amber under 25 %, red when winded), shakes when the bar runs dry, grey before GO!. Needs the Sprint module. |

All buttons: white disc, 4 px INK (#15131F) stroke, hard INK drop, FredokaOne, press = squish 0.9 + #FFF3B0 tint
(GUI-SYSTEM.md 6.13). Icons are lane B's uploaded 2D icons (night/ICON-IDS.json -> Shared/SOPIcons.lua, all 85 Approved);
if an id is ever 0 the button shows a clean text word (SWING / AIM / BLOCK...), never an emoji.

## Files -> where they go
| File | Instance | Class | |
|---|---|---|---|
| SOPActionHUDCore.lua | ReplicatedStorage.SOPActionHUDCore | ModuleScript | NEW (pure rules: icon choice, layout, radial) |
| SOPActionHUD.lua | StarterPlayer.StarterPlayerScripts.SOPActionHUD | LocalScript | NEW |
| ../Shared/SOPIcons.lua | ReplicatedStorage.SOPIcons | ModuleScript | NEW (shared with Sprint/BP; ids synced from ICON-IDS.json) |
| patches/apply_patches.py | (tool) | | edits 2 existing LocalScripts, see below |

Install Sprint (../Sprint/INSTALL.md) first or together; without it the SPRINT button simply never appears.

## The two edits to existing scripts (run the patcher on the CURRENT source of each, then paste back)
```
python3 patches/apply_patches.py <ControlSystem source .lua> <KitAbilityUI source .lua>
```
- StarterGui.SOPClientScripts.ControlSystem (4 lines): the orange TouchItemButton + "USE ITEM" hint stay hidden whenever
  PlayerGui has SOPActionHUD. Nothing else changes (PC X key, gamepad hints, item logic all as before).
- StarterPlayer.StarterPlayerScripts.KitAbilityUI (2 places): on touch, AbilityBtn hides when SOPActionHUD exists;
  exposes `_G.SOPKitAbility = { use, kit }` so the HUD fires the ability through the same `tryUse()`.
  PC/console keep the Q button exactly as before.
Each anchor must match exactly once or the patcher stops without writing; re-running is a no-op. Reference results on
v229: patches/ControlSystem.v229-patched.lua, patches/KitAbilityUI.v229-patched.lua and the two .diff files.
Not touched: MobileControls (already hides its ITEM and only shows a fallback JUMP), DeviceLayout (still lays out the
now-hidden old buttons; harmless), knockback, hit detection, cooldowns, server code. Bots unaffected (client only).

## Data-driven icons (for the item rebuild)
`SOPActionHUDCore.actionFor(tool, ItemDefs)` picks the icon in this order:
1. `ItemDefs.Items[id].action` (or `.ui.action`), e.g. `action = "act_shield"` — **new items should set this**
2. Tool attribute `ActionIcon` (legacy tools)
3. name keywords (shield, hammer/slam, sword/blade/bat, bow/sling, grapple/hook, drink/potion, blower/fan, dash)
4. kind: charge/target -> act_aim, throw -> act_throw, melee -> act_sword, place/trap/tramp -> act_place,
   gust -> act_wind, dash -> act_dash, meter -> act_shield, self+Drink anim -> act_drink
5. act_use
Valid names: act_sword act_aim act_shield act_throw act_place act_drink act_dash act_grapple act_wind act_slam act_use
act_boost. On v229 all 326 items map to an uploaded icon.

## Fits every screen
Positions come from DeviceProfile.jumpRect() (Roblox's real JumpButton when it exists), kept inside the device safe
area (notch / home bar) and out of the thumbstick half, with >= 8 px between buttons. Re-laid out on rotate, resize,
DeviceProfile change and when Roblox rebuilds TouchGui. If a screen is too tight the whole cluster scales down
together (never below 46 px). ScreenGui `SOPActionHUD`: IgnoreGuiInset = true (same space as TouchGui), DisplayOrder 221,
Enabled only while UserInputService.TouchEnabled (touch laptops get it the moment touch turns on).

## Tests (Lune)
```
cd /home/user/tab/files/game/night/modules
/home/user/tab/work/rbx/lune run ActionHUD/tests/test_core.luau  # 54 checks: every v229 item's icon, layout on 12 devices, radial math
/home/user/tab/work/rbx/lune run ActionHUD/tests/test_hud.luau   # 58 checks: shipped HUD + PATCHED v229 ControlSystem/KitAbilityUI + Sprint
```
test_hud covers: hidden with nothing held, icon follows Sword -> Bow, uses badge, equip-on-tap, press/hold/release to
_G.SOPItemInput exactly once, legacy Activate + debounce, old orange button stays hidden through ControlSystem's loop,
ability fires once through KitAbilityUI, cooldown wipe + seconds + no spam, fail toast, sprint on/off/empty/shake via the
real SprintServer, death hides all, respawn keeps one HUD, lobby hides blessing, PC keeps Q button, iPad sizes.
(The shared fake runtime now reports script errors that happen after a yield; Sprint re-run: 45/45 + 18/18.)

## Not play-tested
Touch feel, exact pixel look and the TouchGui jump-button position on real phones were checked by code, the fake
client and a mockup only. One phone session confirms. Undo: delete the 3 new instances and restore the 2 scripts.
