# Centre popups v2 (gui2 lane, round 2) - install note for lane A
Source: night/gui2/CenterPopup/CenterPopupV2.lua (LocalScript source, ASCII only)

## Install (ADD, nothing replaced)
1. Create a LocalScript `StarterPlayer.StarterPlayerScripts.CenterPopupV2` with Source = CenterPopupV2.lua.
2. RoundUILocalScript is NOT edited and nothing is removed (so nothing goes to ServerStorage.SOPvNNN_Removed). RoundUI still decides when and what (3 / 2 / 1 / GO!, FIGHT!, SUDDEN DEATH!, WATER IS RISING!, ELIMINATED! + placing, and its v80 carry-over after the respawn rebuild). The new script keeps the children of RoundUI.CenterPopup (PopupText, PopupSubText, Sunburst) invisible and mirrors word / placing / visibility into its own `PlayerGui.CenterPopupGUI` (ResetOnSpawn false, DisplayOrder 51), same spot (50 % / 38 %), HUD-scaled (DeviceProfile.HudScale, capped to the screen width).
3. Rollback: delete or disable CenterPopupV2; RoundUI's own popup shows again from its next build.
4. Untouched: RoundSystem, RoundUILocalScript, RoundPopupSkin, RoundUISkin, KillCam, SopUI, DataStore code.

## Look
3/2/1 = gold badge, GO! = lime badge (white ring, ink, drop, gloss, huge number, spinning rays). FIGHT! = red folded ribbon on a spinning red comic burst, SUDDEN DEATH! = red ribbon with skulls, WATER IS RISING! = blue ribbon with water drops, ELIMINATED! = red ribbon with splashes + white placing chip (#4 OF 12), any other word = gold ribbon with the timer icon.
Signature (stamp slam): pop 0.2 -> 1.15 -> 1 with a -6 deg tilt settling, a coloured ring blasts out, 0.3 s shake; out = puff up 1.3 and vanish. Reduced motion = no slam/shake/spin. Carried over a respawn = no second slam.

## Assets
SopUI art (rays_card) + ICON-IDS.json: hud_skull, hud_water, hud_splash, fx_burst, fx_ring, hud_timer. No new uploads.

## Test (memory-only; stand-in RoundUI build, the place is never written)
cd night/gui2/_test && TEST=test_centerpopup.luau bash run_all.sh CenterPopup ../CenterPopup/CenterPopupV2.lua
Result on v239backup: ALL PASS on 8/8 devices (34 checks each): builds hidden, 3 -> badge, RoundUI's own word + rays kept hidden, FIGHT! ribbon + burst, hides when RoundUI's popup ends, WATER IS RISING! fits one line, ELIMINATED! + placing chip, centred at 50 %/38 %, art inside the screen, text >= 11 px, no emoji/default images, Fredoka only, RoundUI rebuild carry-over without a second slam, rebuilt RoundUI hidden too, GO! on the rebuilt RoundUI, 0 script errors.

## Not play-tested
Emulator + mockups only (night/mockups/gui2-centerpopup-pc.png = 2x2 grid of 3 / FIGHT! / WATER IS RISING! / ELIMINATED!, gui2-centerpopup-phone.png). The slam, ring, shake and spins are motion. The real RoundUI build order (frame parented before its children) is handled with WaitForChild, but only the stand-in was tested.
