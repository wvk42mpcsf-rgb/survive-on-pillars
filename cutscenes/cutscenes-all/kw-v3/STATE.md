# KW v3 STATE (task 3625e9bc, started 17:51Z Oct 25)
Base render code copied from tasks/9e57beda/w/kw (v2). Work dir kw-v3/w/kw3.

## What "Infinity's vibe" is (from infinity_check_v482.mp4 + cutscene/w5/TIMELINE.md)
- PACING: patient start, accelerating middle, one huge release, then silence, then a long confident reveal. 18.6 s active + an open-ended hold.
- COLD OPEN: 1.0 s true black, letterbox bars slide in, ONE tiny light blinks on. Nothing else.
- TEXT TREATMENT: one big line of text typed slowly (18 chars/s, pause at the comma) in an elegant face, held ~1.6 s after it finishes, then fades. Text is calm and confident, not a meme.
- BUILD: 6 s charge in 3 stages (7.0 / 9.5 / 12.0): every stage adds more energy channels, faster flow, debris lifting, then contraction + shake. Camera orbits steadily back -> side -> 3/4 -> square on the face.
- HELD BREATH: 0.3 s total freeze + total silence right before the release.
- RELEASE: 2 manga frames (B/W silhouette + lines), then beam pillar, 40 speed lines, ONE thick shockwave ring, chunks thrown out.
- PAYOFF AT THE LENS: an object flies at the camera, hits, and the screen CRACKS in stages over 2.7 s (5 primary cracks one every 0.11 s, rings, light bleeding through, shards separate and fly at the camera). Hit-flash only 2-3 frames.
- ONE TRUE BLACK BEAT 1.4 s (the only black after the cold open).
- REVEAL: light rises over 1.3 s; low-angle hero shot of the character on a platform with god rays; continuous slow push-in + rising sparkles; UI staggered +0.2 s each: NEW! tag, title banner, BLESSING/rarity tags, ability card; the catchphrase types in a speech box at the bottom; "Tap to continue"; holds until tap.
- GLOW: one dominant hue owns the whole frame (magenta/white for Infinity); bloom on everything bright; a dark world so the glow reads.
- SOUND (for reference): drone under the open, rising pulse+heartbeat+riser in the charge, silence at the held breath, boom, glass, low heartbeat in the black, resolve chord + choir at the reveal.

## KW v3 design (target ~37 s) — keeps the KW plot, no middle text card

Timeline (s): 0-1.0 cold open (black, bars, one blinking cursor) | 1.0-6.35 the pile-on: 3 insults in the giant chat window (1.55/2.75/3.75),
then 14 hostile bubbles pop in around it, faster and faster, unread counter climbs | 6.35-8.0 silence + "is typing..." (breathing room) |
8.0-11.8 the reply typed slowly, accelerating, with a pause after "i don't lose" | 11.8-15.2 essay frenzy, WPM -> OVERCLOCK, 13.2 keys rattle,
13.8 15 keys pop off | 15.2 wide: keycap staircase, 15.7 dummy materialises (wireframe->solid, real Dummy.obj mesh) | 16.6-20.7 air-walk
up 15 steps, accelerating, rising melody | 21.0 CAPS LOCK key to hand, 21.8 lock-on (readouts TGT/RNG/CAPS/PWR) | 22.6-23.6 charge in 3 stages
(energy feeds 3/5/8, key grows, tremble) | 23.6-23.9 HELD BREATH: frozen frame + total silence | 23.9 LED ON -> everything UPPERCASE,
24.2 "I END THEM." slam | 25.45 two manga ink frames | 25.5 fire | 25.85 impact: cracks spread in stages (4 at once then one every 75 ms,
rings, light bleeding through), BSOD under the cracks 26.7 | ALT 27.55 / F4 27.8 | CRT-off 28.3 | "has left the game" 28.7 |
29.56-30.96 ONE true-black beat | 30.96 light rises over 1.3 s: hero shot, grey R6 dummy on the top keycap, giant CAPS LOCK key hovering
behind him, green god rays, rising sparkles, slow push-in | 31.8 UI: NEW!, keycaps drop in to spell KEYBOARD / WARRIOR, LEGENDARY (gold)
+ BLESSING tags, ability card | 32.7 the catchphrase types: "i don't lose arguments. I END THEM." | 37.07 last frame -> frozen hold + Tap.
Sound: own synth only (make_audio3.py), silence at the held breath.
Code: w/kw3/ (kwdata timeline, kwwin camera+window, kwparts mesh dummy + spam, kwhud3 reveal sprites (shared with the port), kw3 frame).
- 18:10Z full render #2 running (#1 reviewed: fixed opening framing, arm shading, aim camera (key + target both readable), reveal wash).

- 18:17Z MOCKUP DONE + reported (ask): keyboardwarrior_v3_send.mp4 (7.8 MB, 38.7 s = 37.1 + frozen hold), keyboardwarrior_v3.mp4 (full), grid jpg.
- 18:15Z steer: Genii gone; build on newest live v507 (md5 7766d45f); DON'T publish, root publishes after Nguyen OKs.
- 18:19-18:31Z PORT: kw3_port.py -> port/ (87 plate sheets + final + 42 UI = 130 textures, 202 layers, peak 52). Uploaded 130 images (kw3_ids.json), all Approved.
  normalize.py -> w/norm, cs2d_build2.py -> KeyboardWarrior.lua + KeyboardWarriorData1.lua (no track cue, wall clock). apply_kw3.luau -> surviveonpillars-kw3.rbxl
  (v507 + 2 modules updated + ServerStorage.SOPv508_Removed rollback copies). Smoke 2336/0, harness 955/0 (KW 141/0), cmp corr .983 vs emulated, .966 vs mockup.
  Fixed: key times written 0.6 ms early so 1-frame cells (manga) are not skipped by CS2D's ms rounding. Secrets scan clean. CHANGES.md, lua/, script_md5_v507_vs_kw3.tsv written.
- NOT PUBLISHED. CS2D + engine unchanged.
