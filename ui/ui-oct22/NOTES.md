# SOP Test: Settings menu overhaul (v392 candidate), Oct 22 2026, overnight UI part 1

**Status: CANDIDATE FILE ONLY.** It is not published and nothing is live. No Studio was used. The game stays private.
- Base: `files/game/surviveonpillars-TEST.rbxl` (= live cloud v391, md5 5bff7c53a5e633d4921124c6b234be1d)
- Candidate: `files/game/ui-oct22/surviveonpillars-TEST-v392-settings-candidate.rbxl` (md5 78b69923f576813898b44dfc06668c74)
- Rebuild: `cd ui-oct22/w && lune run apply_v392.luau ../../surviveonpillars-TEST.rbxl ../surviveonpillars-TEST-v392-settings-candidate.rbxl`

## What changed
Only ONE script changed: `StarterGui.SettingsGUI.SettingsView` (it builds the panel at runtime). The old one is kept byte-identical at `ServerStorage.SOPv392_Removed.SettingsView_v391` for rollback.
SettingsController, SoundManager, the SopUI kit, ShopGui and every server script are untouched.

1. **New first tab "Quick"** with exactly the 5 switches from the protocol. Each one drives a setting the game ALREADY applies, so no new systems and no new saved data:
   - **Music**: MusicVolume. Off sets it to 0 and remembers the level (`__preMute_MusicVolume`). On puts it back. This is the same rule as the speaker-chip mute.
   - **SFX**: SFXVolume, same rule.
   - **Camera Shake**: the `CameraShake` attribute. The CameraShake client script already checks it.
   - **Low Detail Mode**: `LowDetailMode`. The controller already cuts shadows and effects with it.
   - **Particle FX**: ON means `DisableVisualEffects` is false. The controller already turns emitters and effects off with it.
2. **Dark restyle of the whole panel**:
   - Panel: gradient #1B2232 to #12161E, a faint diagonal stripe backing pattern built from frames (no new image upload), a soft blue top glow, dark gear teeth and a faint white watermark gear.
   - Rows: dark gradient plates (#263049 to #1B2232), UICorner 12, a UIStroke of 2.5 in each row's own saturated accent colour, a drop shadow and a top highlight lip. Row text is white FredokaOne.
   - Idle tabs are dark and the open tab keeps its bright colour.
   - Sliders and segments were recoloured for the dark background. The header word is now light.
3. **Custom toggle switch** (not a checkbox): a pill with a slate track and an ON/OFF word.
   - On change, the lime fill fades in (0.18 s Quad) and the white knob plus its shadow slide across (0.22 s Quint, TweenService). The knob pops 1.18 to 1 (Back) and the outline turns green.
   - Reduced Motion snaps the switch instead of animating it.
4. **No duplicates.** Low Detail and Visual Effects (now "Particle FX") moved from Graphics to Quick, and Camera Shake moved from Gameplay to Quick. Graphics keeps Shadows, Particle Amount (Low/High; renamed from "Particles" so it isn't confused with Particle FX) and Reduced Motion. Sound keeps the 4 volume sliders and Controls is unchanged.
5. **Phones:** rows are 44 tall with 8 between (was 50/12) and the rows start 8 px higher, so all 5 Quick switches fit with no scrolling.

## Tests (all pass)
- **Smoke** (`w/smoke_v392.luau`, base vs candidate): **981 pass / 0 fail**.
  - The 71 locked scripts are byte-identical (RoundSystem, WaterDeath, WaterImmune, WaterFX, Shop, DataSaveCore, DataManager, Battle Pass, purchase logic).
  - The gamepass 2027030302 script is identical.
  - Exactly 1 script changed and 1 was added (the rollback copy, identical to the old view).
  - Instance counts are the same in every service (ServerStorage +2).
  - ShopGui, ReplicatedStorage, ServerScriptService and SettingsController are identical.
  - The new view has no DataStore, Marketplace or gamepass code, no Arial/SourceSans/Gotham and no "power"/"kit" text.
- **GUI behaviour harness** (`work/rbx/harness_v392_settings.luau`, the existing emulator running the real place): **46/46 on each of 7 screens** (pc 1920x1080, laptop, iPad, iPhone 15, iPhone SE, Android, console). It checks:
  - The panel is centred and fully on screen, below the top bar.
  - Text is FredokaOne only, with no emoji and no default images, and nothing renders under 8.5 px.
  - There are 5 tabs and Quick opens first with exactly 5 rows.
  - Every row plate has a gradient, stroke 2–4, corner 8–14 and a drop shadow.
  - Each switch sets the right attribute and reads ON/OFF correctly: Music off = 0 then back to 70%, SFX, Camera Shake, Low Detail, Particle FX.
  - The knob ends on the right with the lime fill showing.
  - The other tabs still work: trade segment, Global Messages, volume mute/unmute.
  - No script errors.

## Screenshots (MOCK-UPS)
The real-client lane can't load an unpublished file. These pictures are renders of the GUI tree the real script builds in the emulator, drawn in a browser with FredokaOne. They are labelled MOCK-UP and are not game screenshots.
- `before-desktop.png`, `before-iphone.png` (v391, Sound tab, which opened first) and `before-iphone-graphics.png`
- `after-desktop.png`, `after-iphone.png` (v392, Quick tab), plus `after-desktop-graphics.png`, `after-desktop-sound.png` and `after-iphone-gameplay.png`
- `compare.jpg`: before on top and after below, desktop on the left and iPhone on the right
- iPhone = the 852x393 pt viewport rendered at 2.97x = 2532x1168 (the 2532x1170 aspect).

## Gaps, honestly
- **Not play-tested in the real client.** The file isn't published and the lane needs a published place. Tweens were checked in the emulator, not watched live.
- **Sizing:** the inner layout is still the game-wide design canvas scaled by the shared Fit UIScale (the same system the Shop uses). That is what keeps it from clipping on every screen tested. I added a UIAspectRatioConstraint on the panel, but I did NOT convert every row to pure Scale sizing. That would break the shared kit and the Shop's look. If you want strict Scale-only, it's a bigger rewrite of the SopUI kit.
- **Phone tap height:** rows at the phone fit scale (0.67) are about 29 pt tall (was 33). The whole row is the button, but it's a bit below Apple's 44 pt guideline. The other option is a 1-row scroll on phones.
- **Shop benchmark:** the Shop panel is WHITE and this Settings panel is now DARK, as the protocol's palette asks (#12161E–#1B2232). The two won't match until the other menus are restyled too. Your call whether the Shop stays white. (The Shop was not touched.)
- **Mock icons:** a few icons in the mock come from local PNGs. Any blank chip in the render is a missing local copy of an uploaded icon, not a missing icon in game.
- **Camera Shake** turns off the game's CameraShake client script (it checks the attribute). I did not audit every blessing's own one-off camera tweens for that attribute.
- Roll/Gacha, Blessings, Items menus = parts 2+ (not done here).

## Rollback
Re-enable `ServerStorage.SOPv392_Removed.SettingsView_v391` as `StarterGui.SettingsGUI.SettingsView`, or just publish from the base file.
