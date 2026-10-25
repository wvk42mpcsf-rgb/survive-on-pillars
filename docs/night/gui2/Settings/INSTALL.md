# Settings v2 (gui2 lane) - install note for lane A
Source: night/gui2/Settings/SettingsView.lua (LocalScript source, ASCII only, 21427 bytes)

## Replace
1. Copy the current `StarterGui.SettingsGUI.SettingsView` (LocalScript) to `ServerStorage.SOPvNNN_Removed.SettingsView_vNNN` (Disabled = true). Never delete it.
2. Set `StarterGui.SettingsGUI.SettingsView.Source` = the contents of SettingsView.lua. Same ScreenGui, same name.
3. Untouched: SettingsGUI.SettingsController (still applies every setting), SettingsGUI.Holder (legacy, kept hidden; the controller binds to it), HUD SettingsIcon.OpenSettings, SopUI, DeviceProfile, DataStore code.

## Same data as v20
Booleans LowDetailMode, DisableVisualEffects, CameraShake (default on), ReducedMotion, DisableGlobalMessages, AFKMode; TradeRequest All/Friends/None; GameVolume / MusicVolume 0..1 with mute keeping __preMute_<attr>.
Wording change only: rows "Visual Effects" and "Global Messages" read ON when DisableVisualEffects / DisableGlobalMessages are false (toggling writes the same attributes).
New: the hidden legacy Holder's emoji glyphs (12 Roblox emoji on its row icons) are blanked at start so none can ever show. Its buttons and the controller binds are left alone.
Console/keyboard: each row is Selectable; a toggle row flips, a volume row steps +10 % (100 -> 0 wraps), the trade row cycles.

## Assets
SopUI art (ic_settings) + custom icons from night/ICON-IDS.json: set_gear, set_sound, set_sound_off, set_music, set_lowgfx, set_fx, set_shake, set_motion, set_chat, set_afk, set_trade. No new uploads.

## Test (memory-only swap)
cd /home/user/tab/work/rbx && for d in se iphone15 android ipad ipadpro pc ultrawide console; do ./lune run ../../files/game/night/gui2/_test/test_gui2.luau <place.rbxl> $d Settings ../../files/game/night/gui2/Settings/SettingsView.lua; done
Result on v236backup: ALL PASS on 8/8 devices (35 checks each): centring, no emoji/default images, Fredoka only, tabs switch pages, each switch writes its attribute (incl. the two inverted rows), trade segment + cycling, speaker-tap mute/unmute with __preMute_, X closes.

## Not play-tested
Emulator + mockup only. The idle gear spin and the tab "gear clunk + rows deal in" are tweens; the stills can't show them.
