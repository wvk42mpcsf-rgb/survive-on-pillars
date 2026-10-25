# KEYBOARD WARRIOR v4: CS2D port pack
Source video: ../keyboardwarrior_v4.mp4 (34.9 s cutscene, then a frozen final frame). All of it is our own render code, with no store or free assets.
Built by w/kw4/kw4_port.py from the same code as the mockup (w/kw4/*.py). Every crisp layer is the mockup's own op list (kw4ui.ops4), recorded at 30 fps.

## Contents
- layers.json: 173 layers and 133 textures. At most 31 sprites are visible at once, and at most 25 textures are needed in any 1.3 s window, so the default holders are enough.
- images/world_00..81.jpg: 490 world plates at 15 fps. Each sheet is 1024x864 with 6 cells of 512x288. They hold the POV desk, crash screen, punches, flying glass, and the v3 reveal world. Exact plates are forced at the crash, punch 1, punch 2, and the explosion.
- images/final.jpg: the hi-res final frame, frozen until the tap.
- 50 UI textures. The chat on the monitor is mapped onto the monitor plane exactly: the plane is perpendicular to the view axis, so the mapping is a 2D similarity per frame.
  The shards stuck on the lens, the crack starbursts and their green leak glow, the keycaps, the shockwave ring and light core, the reveal UI, flashes, bars, and the vignette are layers too.
- audio/keyboardwarrior_v4_track.ogg: the mockup soundtrack (our own synth). Not uploaded.
- port_preview_emulated.mp4: the pack replayed through the ScreenGui emulator. v4_vs_port.jpg: mockup (left) vs emulated (right).

## Rules this pack keeps
- No skip. The only exit is CS2D's Tap to continue, and the final frame is frozen.
- White never lasts longer than 2 frames. Impacts use dark flashes, and the punch-2 impact freeze is 4 frames with a 1-frame white.
- HUD hide/restore, hidden cursor, Roblox menu and mic visible, and close/restore are all handled by the unchanged engine.
- Character: only the real Dummy.obj arm meshes (POV) and the v3 reveal dummy. No heads are drawn.

## Notes
- Glyph atlases keep cell 0 blank. Port.write drops an all-zero cell channel, and CS2D then shows the whole atlas, so every glyph must use cell 1 or higher.
- CS2D drops 1-frame layer segments (a single key), so every flash is at least 2 frames. 'final' is the exception, because the player holds it.
