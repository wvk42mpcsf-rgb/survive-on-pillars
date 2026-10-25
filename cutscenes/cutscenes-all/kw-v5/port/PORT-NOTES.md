# KEYBOARD WARRIOR v5: CS2D port pack
Source video: ../keyboardwarrior_v5.mp4 (37.4 s cutscene, then a frozen final frame). All of it is our own render code, with no store or free assets.
Built by w/kw5/kw5_port.py from the same code as the mockup (w/kw5/*.py). Every crisp layer is the mockup's own op list (kw5ui.ops4), recorded at 30 fps.

## Contents
- layers.json: 305 layers and 174 textures. At most 90 sprites are visible at once (the typing frenzy: hate bubbles + HUD reply glyphs + chat + WPM dial),
  and at most 47 textures are needed in any 1.3 s window (NATIVEHOLD default 60 is enough).
- images/world_00..82.jpg: 498 world plates at 15 fps. Each sheet is 1024x864 with 6 cells of 512x288. They hold the POV desk, keyboard (legends, press rings, rattle, CAPS LED),
  crash screen, punches, flying glass, the keyboard smash with sparks and the dying backlight, the 4 manga ink frames, and the v3 reveal world.
  Exact plates are forced at CAPS, the crash, BSOD, punch 1, the held breath, punch 2, the explosion, the smash and the blackout.
  The 3.4 s from the blackout to the reveal has no plate (black stage under the shards/keycaps/title layers).
- images/final.jpg: the hi-res final frame, frozen until the tap.
- 90 UI textures: chat lines, 16 hate bubbles, unread pills, HUD reply panel + glyph atlas, WPM dial + digits atlas + OVERCLOCK, lock-on reticle + tick ring + readouts,
  RAGE readouts, CAPS LOCK toast, crash glitch text, speed lines, lens shards, crack starbursts + green leaks, keycaps (fly at the lens after the smash, then become the title),
  burst, ring, reveal UI (v3 sprites), SENT, px, vignette.
- audio/keyboardwarrior_v5_track.ogg: the mockup soundtrack (our own synth). Not uploaded.
- port_preview_emulated.mp4: the pack replayed through the ScreenGui emulator. v5_vs_port.jpg: mockup (left) vs emulated (right).

## Rules this pack keeps
- No skip. The only exit is CS2D's Tap to continue, and the final frame is frozen.
- White never lasts longer than 2 frames: the two white-paper manga frames (punch 2, smash) are 2 frames each; the explosion flash is 2 frames. Every flash is >= 2 frames
  because CS2D drops 1-frame layer segments; key times are written 0.6 ms early (portlib3) so 2-frame cells are not lost to CS2D's ms rounding.
- Glyph atlases (glyph_in, glyph_say, glyph_hud, glyph_wpm) keep cell 0 blank, so every glyph uses cell >= 1 (the v4 letter-sheet fix).
- HUD hide/restore, hidden cursor, Roblox menu and mic visible, and close/restore are all handled by the unchanged engine.
- Character: only the real Dummy.obj arm meshes (POV) and the v3 reveal dummy. No heads are drawn.
