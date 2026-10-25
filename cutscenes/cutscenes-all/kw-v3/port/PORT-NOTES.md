# KEYBOARD WARRIOR v3: CS2D port pack

Source video: ../keyboardwarrior_v3.mp4 (37.1 s cutscene, then a frozen final frame). Everything is our own render code. No store assets, no free assets.
Built by w/kw3/kw3_port.py (plates / hud / all) from the same code as the mockup (w/kw3/*.py). The reveal UI sprites come from the same source as the mockup (kwhud3.py).

## Contents
- layers.json: 202 layers, 130 textures, at most 52 sprites visible at once (in the reveal). At most 23 textures are needed in any 1.3 s window, so the default 40 holders are enough.
- images/world_00..86.jpg: 87 sheets (1024x864, 2x3 cells of 512x288). These are the 519 world frames at 15 fps, with the HUD left out. Frozen frames are deduplicated: the held breath is one plate. The 2 manga ink frames are 2 cells shown one 30 fps frame each.
- images/final.jpg: the hi-res final frame (1024x576), shown from T_END = 37.07 s and frozen until the tap.
- 42 UI textures: reply panels, header and "I END THEM." text, a reply glyph atlas, the WPM gauge (base, 24-cell arc, needle, digits), the lock-on (corners, diamond, tick ring, scope line, readout labels, a digit atlas), toast, the reveal sprites (10 keycap letters, NEW! / LEGENDARY / BLESSING tags, ability card, speech box), a catchphrase glyph atlas, flat white px, and the vignette.
- audio/keyboardwarrior_v3_track.ogg: the mockup soundtrack (our own synth). **Not uploaded.** In-game audio is parked and the scene plays on the wall clock.
- port_preview_emulated.mp4: the pack replayed through the strict ScreenGui emulator. v3_vs_port.jpg: mockup (left) vs emulated (right) at 16 moments.

## Rules this pack keeps
- No skip. The only exit is CS2D's "Tap to continue" after the last frame, and the last frame is frozen (final.jpg + UI).
- White: the LED flash is 1 frame, the hit flash 2 frames, and the manga white frame 1 frame (at 61% luma, not a white-out). The harness checks for "white flash never longer than 3 frames".
- HUD hide/restore, cursor hidden, Roblox menu and mic visible, and close/restore are all done by the unchanged engine (SOPBlessingCutscenes / CS2D).
- Phone: 130 textures total. Just-in-time holders keep only the next ~1.3 s (at most 23 textures). Sheets are at most 1024 px.

## Timing note (fixed here, applies to the generic tools)
CS2D reads key times in whole ms (cs2d_build2 rounds them) and samples at t = frame/30. A key at a frame time that rounds UP (25.4667 > 764/30) is reached one frame late. For a 1-frame event (the manga frame) that means it is skipped. This pack writes every key/segment time 0.6 ms early (portlib3.py), so each step lands on its own frame. Verified with dump2.luau at frame-exact times: corr 0.989 to 0.997 on the flash and manga frames.

## Not 1:1 with the video
- The world runs at 15 fps (the UI at 30), so fast camera moves step on twos, like v2.
- World plates are 512x288 upscaled. The final frame is the 1024x576 still.
- No scanlines or grain. The lock-on tick ring does not turn (it is static in the port), and the reveal's slow push-in is baked into the plates.
- Letterbox (pillarbox) on non-16:9 screens.

## Offline verification (Oct 25 18:30Z)
- CS2D luau state (dump2.luau, 557 frames at 15 fps) composited vs port_preview_emulated.mp4: corr median 0.983, MAE 0.016. Vs the mockup video: corr median 0.966, MAE 0.022. The worst frames are flash/manga frames sampled between 30 fps frames. At frame-exact times they are at 0.989 or better.
- Harness test_cs2d_v497.luau on the patched file's sources (all 7 2D/Chronos scenes): PASS 955 FAIL 0 (KW alone: PASS 141 FAIL 0).
- Smoke v507 vs patched: PASS 2336 FAIL 0.
