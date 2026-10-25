# Daily Quests drawer v2 (gui2 lane) - install note for lane A
Source: night/gui2/Quests/QuestsView.lua (LocalScript source, ASCII only, 22429 bytes)

## Replace
1. Copy the current `StarterGui.QuestsGUI.QuestsView` (LocalScript) to `ServerStorage.SOPvNNN_Removed.QuestsView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.QuestsGUI.QuestsView.Source` = the contents of QuestsView.lua. Same ScreenGui, same name. BuilderLegacy stays Disabled.
3. Untouched: ServerScriptService.DailyQuestManager, LobbyHUDVisibility / PanelHud (they hide QuestsGUI.Container - the root keeps that name), SopUI, DeviceProfile, DataStore code.

## Same behaviour as v25/v54
- Drawer root frame "Container" (AnchorPoint 1,0.5, right edge); the tab slides it in/out; the ToggleQuests attribute toggles it.
- Data: ReplicatedStorage.DailyQuestUpdate OnClientEvent list (id, name, desc, goal, progress, claimed, rewardCash/XP/Rolls).
- Claim: tapping a finished quest fires ClaimDailyQuest:FireServer(id). The DONE! stamp thumps in when the server's next update says claimed.
- CENTRING FIX (old bug): v25/v54 centred the drawer on the full screen (DP.panelOffsetY only nudged it under the top bar), so it sat ~29 px high on PC. v2 centres it in the area below the top bar and inside the safe area, and keeps it 8 px off the right edge / notch.
- Taller on PC/iPad (612 design px) so all 3 quests show without scrolling; phones clamp to the space below the top bar and scroll, as before.

## Assets
SopUI art (ic_quests, pattern) + custom icons from night/ICON-IDS.json: ui_scroll, ui_stamp, hud_ko, cur_roll, hud_trophy, hud_timer, hud_streak, hud_gift, hud_crown, cur_cash, cur_xp. No new uploads. Quest colour + icon is picked from the quest name (knock -> red/hud_ko, roll -> purple/cur_roll, win/champion -> gold/hud_trophy, play/round -> blue/hud_timer, else orange/pink/green).

## Test (memory-only swap)
cd /home/user/tab/work/rbx && for d in se iphone15 android ipad ipadpro pc ultrawide console; do ./lune run ../../files/game/night/gui2/_test/test_gui2.luau <place.rbxl> $d Quests ../../files/game/night/gui2/Quests/QuestsView.lua; done
Result on v236backup: ALL PASS on 8/8 devices (26 checks each): Container name kept, flush right + vertically centred to 0.5 px below the top bar, badge count, CLAIM only on finished quests, ClaimDailyQuest:FireServer(id), stamp after the server update, toggle shut/open, no emoji/default images, Fredoka only.

## Not play-tested
Emulator + mockup only. The unroll, stamp thump, shine sweeps and pulsing CLAIM are tweens; the stills can't show them.
