# KEYBOARD WARRIOR v6: CS2D port pack
Source: ../keyboardwarrior_v6_send.mp4 (37.7 s cutscene, then the frozen final frame). Everything comes from our own render code; no store or free assets are used.
Built by w/kw6/kw6_port.py from the same code as the mockup (w/kw6/*.py). Every crisp layer is the mockup's own op list (kw6ui.ops4), recorded at 30 fps.
v6 = v5 with Instinct's brief applied (fix 5 skipped: grey R6 dummy only, per Nguyen at 4:42 PM).

## Contents
- layers.json: 305 layers and 167 textures. At most 85 sprites are visible at once (v5: 90). The peak is during the rant: stickers + HUD reply glyphs + chat + WPM dial + orbiting letters.
- images/world_00..83.jpg: 500 world plates at 15 fps. Each sheet is 1024x864, holding 6 cells of 512x288 (all <= 1024 px).
  The plates hold the lit POV desk with the RGB wake-up ripple and the blinking CAPS LED, the keyboard, the crash screen, the oversized punching fist (it goes through the screen at the boom), the glass,
  the keyboard smash, the 4 manga ink frames, and the v3 reveal world. In the reveal world the dummy walks down 3 floating keycaps onto the pedestal.
  Exact plates are forced at CAPS, the crash, BSOD, the wind-up, punch 1, the held breath, punch 2, the explosion, the smash and the blackout.
- images/final.jpg: the hi-res final frame, frozen until the tap.
- UI textures new in v6: 9 bigger insult stickers + the two halves of "L + ratio", 1.5x chat lines on a dark backing, the HUD title with the name in mixed case,
  the giant CAPS LOCK key on his fist, the gold last keycap (kc_R_gold), the LEGENDARY tag with a gold edge, and the xX_Pr0_Xx "???" reply sticker.
  The orbiting letters reuse the K/E/Y/B/O/A/R/D keycap textures.
- audio/keyboardwarrior_v6_track.ogg: the mockup soundtrack (our own synth). Not uploaded; audio is parked game-wide.

## Rules this pack keeps
- No skip. The only exit is CS2D's Tap to continue, and the final frame is frozen.
- White never lasts longer than 2 frames. The explosion flash is 2 frames and the gold flash is 2 low-alpha frames. The mockup has exactly 1 frame with mean luma > 0.5 (20.10 s) and none > 0.6.
  Key times are written 0.6 ms early (portlib3), so CS2D's ms rounding does not drop 2-frame cells.
- The wind-up telegraph is a 3-frame shake (T_WIND, 0.4 s before punch 1).
- Glyph atlases keep cell 0 blank.
- Palette: graphite + acid green. Blue only for the crash screen. Gold only for the last title keycap, its ring/flash, and the LEGENDARY edge. Magenta only in the 1 s RGB ripple.
- HUD hide/restore, the hidden cursor, the visible Roblox menu and mic, and close/restore are all handled by the unchanged engine. Only the real Dummy.obj meshes are used; no heads are drawn.
