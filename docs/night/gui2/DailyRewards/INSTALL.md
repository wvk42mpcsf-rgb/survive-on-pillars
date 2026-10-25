# Daily Rewards v2 (gui2 lane) - install note for lane A
Source: night/gui2/DailyRewards/DailyView.lua (LocalScript source, ASCII only, 20313 bytes)

## Replace
1. Copy the current `StarterGui.DailyRewardsGUI.DailyView` (LocalScript) to `ServerStorage.SOPvNNN_Removed.DailyView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.DailyRewardsGUI.DailyView.Source` = the contents of DailyView.lua. Nothing else changes: same ScreenGui, same script name.
3. Untouched: HUD.DailyRewards (old frame, still hidden by this script), HUD.DailyRewardsButton.OpenDailyRewards, ServerScriptService.DailyRewardManager, ReplicatedStorage.SopUI / DeviceProfile, DataStore code.

## Same hooks as v22/v48
- Opens when the HUD "31" button toggles HUD.DailyRewards.Visible (script takes that over, as before).
- Attributes DailyRewardStreak / DailyRewardLastClaimDate; missed day = day 1; countdown to UTC midnight.
- ClaimDailyReward:FireServer() on CLAIM; listens for its "Claimed" answer (dayIndex, rewardLabel).
- lobbyOnly, closes on death/respawn, DP_Close (console B) - all from SopUI K.panel.

## Needs only existing assets
SopUI art (ic_daily, rays_card, fx_softglow, fx_sparkle) + custom icons from night/ICON-IDS.json (cur_cash_stack, cur_cash_pile, cur_roll, cur_roll2, cur_roll3, pot_legendary, pot_mythic, hud_streak, hud_timer, ui_lock, ui_check). No new uploads.

## Test (memory-only swap, never writes the place)
cd /home/user/tab/work/rbx && for d in se iphone15 android ipad ipadpro pc ultrawide console; do ./lune run ../../files/game/night/gui2/_test/test_gui2.luau <place.rbxl> $d DailyRewards ../../files/game/night/gui2/DailyRewards/DailyView.lua; done
Result on v236backup: ALL PASS on all 8 devices (29 checks each). Bounding box centred within 0.5 px horizontally, within 4.5 px vertically; scale >= 0.60 (Android 800x360 is the floor at 0.602).

## Not play-tested
Checked in the emulator and a mockup render only (the cloud server doesn't run client scripts). Looping motion (sunbeam spin, flame wiggle, BEST tag swing) and the tear-off are tween-based and not visible in the still mockups.
