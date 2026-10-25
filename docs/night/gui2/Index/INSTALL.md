# Index v2 (gui2 lane) - install note for lane A
Source: night/gui2/Index/IndexView.lua (LocalScript source, ASCII only, 28845 bytes)

## Replace
1. Copy the current `StarterGui.IndexGUI.IndexView` (LocalScript, the v235 one with the PlayerCard tag) to `ServerStorage.SOPvNNN_Removed.IndexView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.IndexGUI.IndexView.Source` = the contents of IndexView.lua. Same ScreenGui, same name. IndexBuilderLegacy stays Disabled.
3. Untouched: ServerScriptService.IndexMilestoneHandler / InventoryRequestHandler, ReplicatedStorage.BlessingCatalog / BattlePassData, PlayerCard (OpenPlayerCard bridge), HUD.IndexButton.OpenIndex, SopUI, DeviceProfile, DataStore code.

## Same data as v23/v235
InventoryUpdate ("FullKitList" / "KitAdded"), RequestInventory:FireServer() at start, stat attributes (BattlePassXP via BattlePassData:levelFromXP, GameTime, Eliminations, Deaths, Losses, RoundsPlayed, CurrentKit) + leaderstats (Wins, Coins), KitUseCount_<name>, ClaimIndexMilestone:FireServer(i) and its "Milestones" / "Granted" answers, tap avatar -> PlayerCard.OpenPlayerCard:Fire() (v235 hook), DP_Close.
Layout change only: milestones moved from the top of the right column to their own REWARDS page (bookmark or page corner flips to it). The REWARDS bookmark shows a count when a milestone is claimable. Stat "Elims" now reads "Knocks" (same Eliminations attribute).

## Assets
SopUI art (ic_index, ic_blessings) + the 18 blessing renders already used by v23 + custom icons from night/ICON-IDS.json: ui_eye, cur_xp, hud_timer, hud_trophy, cur_cash, hud_ko, hud_skull, hud_streak, hud_alive, ui_check, ui_lock, ui_book, cur_roll, ui_arrow_r, ui_arrow_l. No new uploads.

## Test (memory-only swap)
cd /home/user/tab/work/rbx && for d in se iphone15 android ipad ipadpro pc ultrawide console; do ./lune run ../../files/game/night/gui2/_test/test_gui2.luau <place.rbxl> $d Index ../../files/game/night/gui2/Index/IndexView.lua; done
Result on v236backup: ALL PASS on 8/8 devices (33 checks each): centring, no emoji/default images, Fredoka only, book parts + 5 rings, PlayerCard hook kept, 7/17 progress, row checks, locked silhouettes, use counts, equipped chip, page-corner flip to REWARDS, milestone ready/locked, ClaimIndexMilestone:FireServer(1), Granted -> CLAIMED, bookmark flips back, X closes.

## Not play-tested
Emulator + mockup only (the avatar headshot doesn't load in the emulator, so the mockup shows a blue disc). Corner lift, flip squash and locked shine sweeps are tweens the stills can't show.
