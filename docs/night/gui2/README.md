# night/gui2 - full panel redesigns (GUI author lanes, Oct 14 2026)
Each panel: <Panel>/<View>.lua (replacement LocalScript source) + INSTALL.md. Install = copy the old LocalScript to ServerStorage.SOPvNNN_Removed, swap ONE Source. No server, remote, DataStore or asset changes.
Test: _test/test_gui2.luau (memory-only swap on the real place) ; all 8 devices: `cd _test && bash run_all.sh <Panel> ../<Panel>/<View>.lua`. Mockups: night/mockups/gui2-<panel>-{pc,phone}.png (render_gui2.py from the test dump).

| Panel | Instance | Checks/device | Status |
|---|---|---|---|
| Daily Rewards | StarterGui.DailyRewardsGUI.DailyView | 29 | shipped v238 |
| Settings | StarterGui.SettingsGUI.SettingsView | 35 | shipped v239 |
| Daily Quests | StarterGui.QuestsGUI.QuestsView | 26 | shipped v239 |
| Free Rolls | StarterGui.BrainrotUI.RewardsView | 26 | shipped v239 |
| Index | StarterGui.IndexGUI.IndexView | 33 | ready (lane A v240) |
| Items / Potions | StarterGui.InventoryGUI.ItemsView | 34 | READY (round 2), 8/8 on v239backup |
| Win screen (lane A: v241) | NEW StarterPlayer.StarterPlayerScripts.WinScreenV2 (hides RoundUI.WinnerModal) | 36 | READY (round 2), 8/8 on v239backup; test = _test/test_winscreen.luau |
| Centre popups (3/2/1/GO!, FIGHT!, SUDDEN DEATH!, WATER IS RISING!, ELIMINATED!) | NEW StarterPlayer.StarterPlayerScripts.CenterPopupV2 (mirrors RoundUI.CenterPopup) | 34 | READY (round 2), 8/8 on v239backup; test = _test/test_centerpopup.luau |
| First item tip | StarterPlayer.StarterPlayerScripts.FirstItemTip (Source swap) | 18-19 | READY (round 2), 8/8 on v239backup; test = _test/test_firsttip.luau |

Notes (round 2): Codes has no panel of its own - the code box lives inside the Shop (ShopView), which stays untouched. Trading has no panel (only the Settings trade toggle).
