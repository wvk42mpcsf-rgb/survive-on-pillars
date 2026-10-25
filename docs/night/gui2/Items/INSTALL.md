# Items / Potions v2 (gui2 lane, round 2) - install note for lane A
Source: night/gui2/Items/ItemsView.lua (LocalScript source, ASCII only, 21.8 KB)

## Replace
1. Copy the current `StarterGui.InventoryGUI.ItemsView` (LocalScript) to `ServerStorage.SOPvNNN_Removed.ItemsView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.InventoryGUI.ItemsView.Source` = the contents of ItemsView.lua. Same ScreenGui, same name.
3. Untouched: InventoryGUI.PotionsClient, InventoryGUI.InventoryUISetupLegacy (disabled), HUD InventoryIcon.OpenInventory (still toggles InventoryGUI.Enabled), PotionManager, SopUI, DeviceProfile, DataStore code.

## Same data/remotes as v35
PotionUpdate {id,count} list + Potion_<id> player attributes; UsePotion:FireServer(id); one luck potion at a time (RollLuck attribute, also refused on the client); DP_Close via SopUI. Same six potions in the same order.
Text changes only: title "Potions!", where-to-get chips updated to v239 sources (Cash/XP/Luck = Battle Pass, Legendary = Daily day 3 (+Pass), Mythic = Daily day 7 (+Pass), Celestial = no source in Season 1 -> "SUPER RARE", tap says "Not in Season 1 yet!").
New: a status banner shows which luck potion is waiting ("NEXT ROLL: MYTHICAL OR BETTER!", pink, pulsing) and that card gets an ACTIVE! tag; other luck potions read WAITING.

## Assets
SopUI art (ic_items title icon, rays, glow, sparkles) + custom icons from night/ICON-IDS.json: pot_cash, pot_xp, pot_luck, pot_legendary, pot_mythic, pot_celestial, fx_bubble, fx_ring, fx_star4, bp_free, ui_calendar, ui_info. No new uploads.

## Test (memory-only swap)
cd night/gui2/_test && bash run_all.sh Items ../Items/ItemsView.lua   (or: lune run test_gui2.luau <place.rbxl> <dev> Items ../Items/ItemsView.lua)
Result on v239backup: ALL PASS on 8/8 devices (34 checks each): centring (bbox), inside the safe screen, scale >= 0.6, min text, no emoji/default images, Fredoka only, 6 cards, counts from Potion_ attributes, GET MORE at x0, bubbles running, USE! fires UsePotion(id), count drop after the server update, ACTIVE! tag + banner + WAITING with RollLuck, second luck potion refused, X closes.

## Not play-tested
Emulator + mockups only (night/mockups/gui2-items-pc.png, gui2-items-phone.png, gui2-items-active-pc.png). The bubbles, liquid shimmer and the pour (tilt -30, 3 glugs, splash ring + sparkles) are motion the stills can't show.
