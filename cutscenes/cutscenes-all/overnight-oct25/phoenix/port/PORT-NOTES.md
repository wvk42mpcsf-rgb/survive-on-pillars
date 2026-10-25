# PHOENIX "Ignition" — ScreenGui port pack (v2)

Source video: ../phoenix_v2.mp4 (22.45 s, 30 fps). All art is drawn by our own render code: no store assets, no free models.
Story: an ash statue's heart gives out and the cutscene itself burns away. Then one ember beats in the dark and the Phoenix is reborn out of a firestorm, flies an arc and dive-bombs the camera.

## What's in here
- layers.json: 383 layers, 59 textures, at most 161 layers on screen in any single frame. Same schema as the Judas / Keyboard Warrior packs (meta / textures / layers / audio / text), plus one extra per-key channel, `wipe` (explained below).
- images/: 59 PNGs, 5.9 MB in total. That's 19 full-screen plates or tiles (max 1024 px), 21 sheets (max 1024x1024: burn, crack_ripple, crumble, l1_glow, l1_glyphs, l2_glow, l2_glyphs, statue, title_glow, title_glyphs, tongue, wing_L, wing_R), and 19 sprites (max 512 px).
- audio/: one mixed soundtrack (.ogg, our own synth + the voice line), plus the voice lines as separate .wav cuts in case you want them as their own Sounds. Roblox caps how many audio files you can upload, so plan on uploading just the one track.
- port_preview_emulated.mp4: what this pack replays to in a Python ScreenGui emulator (normal alpha blending only, like an ImageLabel), with the soundtrack. Compare it with the video to see what the port loses.

## How the scene is built from layers
Bottom to top. Every world layer already has the camera baked into its keys (the slow pull-back from the chest close-up, the -4 degree roll and the orbit parallax), so the player never needs a camera.
1. Ash world (0 to 8.55 s): the sky_ash plate. Two smoke plumes. ridge_far, then ridge_mid, then the mound; the two ridges slide at different speeds, which is the orbit. Falling ash is two scrolling tile textures (ash_far, ash_near), shown as 2x2 copies each. The gusts push the ash sideways, and gust_light / gust_dark streak bands sweep across during the four gusts.
2. The statue: the `statue` sheet (12 R6 dummy poses: the slow orbit, the head sinking, then the head dropping on the last beat; cell = pose, step). Over it: cracks_dark (the fissures), cracks_glow (steady ember level) and crack_pulse0-5. Those six are the `crack_ripple` flipbook, 16 cells over 1.2 s after each heartbeat, so the ember pulse runs out through the cracks. The chest ember is two glows that pulse on the beats and flare in the gusts.
3. Crumble: from T_DIE the statue sprite's `wipe` runs top to bottom, with a hot glow riding the line. The `crumble` flipbook (15 fps) carries the ash blowing off to the left.
4. "Death isn't my end..." is per-letter glyph layers from l1_glyphs/l1_glow: a dark body plus a hot glow that cools.
5. Burn-away (7.05 to 8.55 s): the `burn` flipbook (15 fps, full screen, black + glowing front) eats the whole frame.
6. The dark (8.55 s on): black, then `smoulder` (ember veins and specks of the burnt world, pulsing with the heartbeat), the ash pile with two twinkling ember layers, flat ground rings, and big heartbeat glow rings. That fills the old near-black gap.
7. Ignition: the fire_ring races out. The hanging ash (embers_dim) crossfades into rising embers (sparks / sparks_fast tiles). The rebirth sky (sky_fire) and the burnt world come back as black silhouettes (the same ridge textures tinted black).
8. Fire column: 48 flame tongue sprites (the `tongue` flipbook: 3 variants x 16-frame lick, anchored at the base, three depth tints) plus fire_glow / fire_core. The same 48 sprites make the launch blast and the crater fire in the reveal.
9. Rebirth: 60 spark sprites spiral in. The `reborn` dummy re-forms bottom-up (wipe). wing_L / wing_R are fire wings rigged at the shoulders (rotation = how far the wing is raised, size = how open it is, flame loop cell = floor(t*12) % 8). "...it's my ignition." comes in as glyphs, then blows away.
10. Launch: crouch, then the rising sprite, a stretched-tongue fire trail and a ground shock ring.
11. Sky: the sky_night plate, the comet tail (a chain of 22 stretched glows along the flight curve), head glows, the small fire wings and the speed lines on the dive.
12. Impact and reveal: impact_ring (a fire wall with a hole that opens to show the reveal; impact_fill0-3 cover the screen outside it while it's small) and a 2-frame flash. Then reveal_bg + crater_cracks (pulsing), the crater fire tongues, wings breathing plus one big beat, the final dummy, a heartbeat ember in the chest, 45 rising embers, PHOENIX glyphs (body + glow + a shimmer glint every 1.8 s) and the LEGENDARY tag. Vignette and fade-out are on top.

## How a ScreenGui player replays it 1:1
1. Stage: one ScreenGui (IgnoreGuiInset = true, ZIndexBehavior = Sibling) with a black full-screen Frame. Inside it goes a 16:9 stage Frame (AnchorPoint 0.5,0.5, centred, UIAspectRatioConstraint 1.7778, ClipsDescendants = true). Each layer is one ImageLabel in the stage: BackgroundTransparency 1, AnchorPoint (0.5,0.5), ZIndex = rank of `z`. Create them once at start and toggle Visible.
2. Clock: play the soundtrack Sound and read t = Sound.TimePosition on every RenderStepped, the same way Chronos Part 1 does. For each layer, find the segment with start <= t < end (hidden if none). Then interpolate its keys linearly: Position = UDim2.fromScale(x,y), Size = UDim2.fromScale(w,h), Rotation = rot (degrees, clockwise), ImageTransparency = tr, ImageColor3 = color (if given). Keep a per-layer key cursor so lookups are O(1).
3. Textures: a segment names its `image`. Set Image whenever the segment changes; one layer can switch sheets mid-way. `cell` is a step value. For grid sheets, ImageRectOffset = ((cell % cols) * fw, (cell // cols) * fh) and ImageRectSize = (fw, fh). For atlas sheets (Seraph's glass pieces), use rects[cell] = [x, y, w, h]. If Roblox downsizes an upload, scale the rects by the same factor.
4. `wipe` (only on a few layers): the fraction of the image, measured from the top, that is hidden. Use a UIGradient on that ImageLabel with Rotation = 90 and Transparency = NumberSequence {(0,1), (wipe,1), (wipe+0.02,0), (1,0)}. Update the keypoints each frame (keep them strictly increasing; clamp wipe to 0.001..0.97).
5. Phone texture memory: every texture has first_use / last_use. Before t=0, preload what the first 1.3 s needs with ContentProvider:PreloadAsync. After that, keep a rolling warm-up like Chronos v490: invisible ImageLabels hold the textures needed in the next ~1.3 s, and Image = "" after last_use. The worst 1.3 s window needs 25 textures (about 41 MB of RGBA if Roblox keeps them full size).
6. All glows are pre-coloured or tinted white textures drawn with normal alpha, which is the only blend mode an ImageLabel has. Nothing needs a shader, a ViewportFrame or a 3D model. The R6 dummies are pre-rendered sprites.
7. Text is pre-rendered from the real fonts (see layers.json `text`). If you'd rather use a live TextLabel, the closest Enum.Font for each line is listed there.

## What isn't 1:1 (honest list)
- Glows are additive (light adding up) in the video but normal alpha here. On dark backgrounds that's nearly identical; on the pale ash sky the ember glow is a touch flatter.
- The bloom, film grain and chromatic aberration the video adds over the whole frame are not reproduced. The 1.2 s focus pull at the start is skipped (it starts sharp). The camera shake on the launch, dive and impact isn't in the keys; you can add it by offsetting the stage Frame (video: about 8 / 10 / 22 px, decaying in about 0.2 s). The reveal's slow 3 % push-in is skipped.
- Ash and embers are scrolling tile textures, not 1400 individual particles. The rising embers crossfade in over about 1 s instead of lighting up flake by flake outward from the ember.
- The noise fire becomes sprites. The fire column is 48 licking-flame sprites (close to the video). The fire wings are an 8-frame flame loop rigged as two rotating, scaling sprites: they rotate and grow open instead of each feather spreading, and the flap is a rotation.
- The statue's slow orbit steps through 12 pre-rendered poses (small pose pops, about 0.5 s apart). The cracks use one crack map at the final pose, so they don't follow the head as it sinks.
- The crumble dust, the burn-away and the crack ripple are 15 fps flipbooks at reduced resolution (softer edges than the video).
- The smoke plumes are stills that drift; in the video they churn.
- The comet tail is a glow chain rather than a fire ribbon.
- The impact fire wall is one ring texture plus four flat fill rectangles while the ring is small, so it reads flatter and paler than the video's noise fire for those ~0.3 s.
