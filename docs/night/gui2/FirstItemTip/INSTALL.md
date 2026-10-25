# First item tip v2 (gui2 lane, round 2) - install note for lane A
Source: night/gui2/FirstItemTip/FirstItemTip.lua (LocalScript source, ASCII only)

## Replace
1. Copy the current `StarterPlayer.StarterPlayerScripts.FirstItemTip` (LocalScript) to `ServerStorage.SOPvNNN_Removed.FirstItemTip_vNNN` (Disabled = true).
2. Set `StarterPlayer.StarterPlayerScripts.FirstItemTip.Source` = FirstItemTip.lua. Same name, same place.
3. Untouched: SOPActionHUD (the tip only reads its `ItemButton` position), ControlSystem, RoundUI, SopUI, DataStore code.

## Same behaviour as v224
Only while RoundsPlayed <= 2, once per session, on RoundUIEvent "ItemReceived" while InRound, shown 0.6 s later for 5 s, hidden when InRound goes false or the character is removed. Look-only, no remotes, nothing saved.
Fixes: on touch it now points at SOPActionHUD's ItemButton (the old TouchItemButton is only a fallback), and the text no longer says "USE ITEM" (that button is gone): touch "Tap this button to use it!", PC "Click or press X to use it!", gamepad "Press X to use it!".

## Look
Sticky note (GUI-SYSTEM 6.25): pale yellow #FFF6C8, ink outline + hard drop, tilted, red push-pin (ui_pin), lime TIP chip, orange "NEW ITEM!", our act_use glyph, ruled lines, folded corner, ink arrow (ui_arrow_r) nudging at the button on touch. Signature: the note swings from its pin; the pin presses in when it appears. Reduced motion = static.

## Test (memory-only Source swap on the real place; stand-in ItemButton on touch devices)
cd night/gui2/_test && TEST=test_firsttip.luau bash run_all.sh FirstItemTip ../FirstItemTip/FirstItemTip.lua
Result on v239backup: ALL PASS on 8/8 devices (19 checks touch / 18 PC+console): hidden until the first item, shows on ItemReceived, no USE ITEM wording, pin/TIP/heading, inside the screen, touch: above the button + arrow at it, PC/console: centred, text >= 11 px, no emoji/default images, Fredoka only, gone after 5 s, once per session, 0 script errors.

## Not play-tested
Emulator + mockups only (night/mockups/gui2-firsttip-pc.png, gui2-firsttip-phone.png; the real item button isn't in the still).
