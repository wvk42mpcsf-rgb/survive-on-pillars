# Free Rolls v2 (gui2 lane) - install note for lane A
Source: night/gui2/FreeRolls/RewardsView.lua (LocalScript source, ASCII only, 24651 bytes)

## Replace
1. Copy the current `StarterGui.BrainrotUI.RewardsView` (LocalScript) to `ServerStorage.SOPvNNN_Removed.RewardsView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.BrainrotUI.RewardsView.Source` = the contents of RewardsView.lua. Same ScreenGui, same name.
3. Untouched: ServerScriptService.InviteRewards, LikeForRewardServer, HUD.Icon.OpenBrainrot, BrainrotUI.LikeFrame (legacy, kept hidden), ShopConfig.GroupId, SopUI, DeviceProfile, DataStore code.

## Same logic as v48/v224 (the state/claim code is carried over line for line)
- InviteRewards remote: ("step", "invite"/"favorite"), ("group"), ("claim"); answers "claimed" / "wait" / "steps".
- Attributes InviteStep_Invite / _Favorite / _Group, InviteRollsLastClaim (server clock, 24 h).
- Roblox's own invite prompt, favorite prompt (AvatarEditorService) and group prompt; group step shows COMING SOON while ShopConfig.GroupId == 0.
- The red "!" dot on the HUD Free Rolls button when the 10 rolls are up for grabs.
Robustness added: SocialService / AvatarEditorService are fetched and connected under pcall (same behaviour in Roblox; the emulator lacks them).
New: the hidden legacy LikeFrame's emoji glyphs (a taco emoji + 3 check marks) are blanked at start so none can ever show.

## Assets
SopUI art (ic_invite, rays_card, fx_softglow, fx_sparkle) + custom icons from night/ICON-IDS.json: cur_roll, cur_roll2, cur_roll3, ui_star_fav, ui_group, ui_lock, ui_check, hud_timer. No new uploads.

## Test (memory-only swap)
cd /home/user/tab/work/rbx && for d in se iphone15 android ipad ipadpro pc ultrawide console; do ./lune run ../../files/game/night/gui2/_test/test_gui2.luau <place.rbxl> $d FreeRolls ../../files/game/night/gui2/FreeRolls/RewardsView.lua; done
Result on v236backup: ALL PASS on 8/8 devices (26 checks each): centring, no emoji/default images, Fredoka only, locked -> ready -> claimed states, CLAIM fires InviteRewards("claim"), countdown chip after claiming, X closes.

## Not play-tested
Emulator + mockup only. Dice hops, bow wiggle, ray spin and the dice burst on claim are tweens/one-shots the stills can't show.
