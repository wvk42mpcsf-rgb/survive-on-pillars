# KEYBOARD WARRIOR v7: CS2D port pack
Source: ../keyboardwarrior_v7_send.mp4 (37.7 s cutscene, then the frozen final frame). Everything comes from our own render code; no store or free assets are used.
Built by w/kw7/kw7_port.py from the same code as the mockup (w/kw7/*.py). Every crisp layer is the mockup's own op list (kw7ui.ops4), recorded at 30 fps.
v7 = v6 + Instinct's v7 list (approved by Nguyen): CAPS LOCK key lifts out of the desk and launches onto his fist, stair keys press + light, smug head tilt / folded arms / foot-tap,
big ??? + SENT -> READ, all-green title (gold only on the LEGENDARY edge), WPM held on OVERCLOCK through the send, bigger ability card. Same length as v6.

## Contents
- layers.json: 305 layers and 167 textures. At most 85 sprites are visible at once (same as v6). The peak is still during the rant.
- images/world_00..83.jpg: 501 world plates at 15 fps (v6: 500; one extra exact plate at T_LIFT when the CAPS LOCK socket empties). Each sheet is 1024x864 with 6 cells of 512x288.
  world_00..39 are byte-identical to v6 and keep the v6 asset ids. world_40..83 are new: the empty CAPS LOCK socket from the lift on, and the reveal world
  (stair keys press and light under each foot, head tilt, folded arms, foot-tap pressing the pedestal key).
- images/final.jpg: the hi-res final frame (arms folded), frozen until the tap. The UI on top shows "1v1 me kid." + READ and the big ??? sticker.
- UI textures new in v7: card (ability card redrawn 612x244 at 1:1, body text 31 px bold), reply (big ??? sticker), read (READ check tag).
  kc_R_gold is gone: the last title keycap uses the normal green kc_R. capsfist is the same texture as v6, now also used for the lift from the desk.
- audio/keyboardwarrior_v7_track.ogg: the mockup soundtrack (placeholder synth). Not uploaded; audio is parked game-wide.

## Rules this pack keeps
- No skip. The only exit is CS2D's Tap to continue, and the final frame is frozen.
- White never lasts longer than 2 frames. The mockup has exactly 1 frame with mean luma > 0.5 (20.10 s, the explosion) and none > 0.6. Flashes are all >= 2 frames.
  Key times are written 0.6 ms early (portlib3), so CS2D's ms rounding does not drop 2-frame cells.
- Glyph atlases keep cell 0 blank.
- Palette: graphite + acid green. Blue only for the crash screen. Gold only on the LEGENDARY tag's edge. Magenta only in the 1 s RGB ripple.
- HUD hide/restore, the hidden cursor, the visible Roblox menu and mic, and close/restore are handled by the unchanged engine. Only the real Dummy.obj meshes are used; no heads/faces are drawn.
