# SERAPH "The Window" — ScreenGui port pack (v2)

Source video: ../seraph_v2.mp4 (22.15 s, 30 fps). All art is drawn by our own render code: no store assets, no free models.
Story: a cathedral rose window lights ring by ring while it cracks, then shatters. The shards hang in the light, then fly to the real dummy's back as six stained-glass wings and a halo, and it rises into the sky inside a ring of orbiting glass.

## What's in here
- layers.json: 365 layers, 55 textures, at most 168 layers on screen in any single frame. Same schema as the Judas / Keyboard Warrior packs (meta / textures / layers / audio / text), plus one extra per-key channel, `wipe` (explained below).
- images/: 55 PNGs, 11.4 MB in total. That's 27 full-screen plates or tiles (max 1024 px), 4 sheets (max 1024x1024: cracks, glass), and 24 sprites (max 512 px).
- audio/: one mixed soundtrack (.ogg, our own synth + the voice line), plus the voice lines as separate .wav cuts in case you want them as their own Sounds. Roblox caps how many audio files you can upload, so plan on uploading just the one track.
- port_preview_emulated.mp4: what this pack replays to in a Python ScreenGui emulator (normal alpha blending only, like an ImageLabel), with the soundtrack. Compare it with the video to see what the port loses.

## How the scene is built from layers
Bottom to top. Window-phase layers are `space: world`: the camera tilt, the slow push-in, the 9x push into the opening and the shake on the shatter and the wing-beat are all baked into their keys.
1. Nave: the wall plate, the floor (only for the first seconds while the camera tilts up), the coloured light pool, a warm glow round the window, and the arch mouldings.
2. Opening seconds: moon_shafts (cool moonlight through the clerestory) plus 4 moonlit patches on the floor. Then the candles: rack texture, flames_a/flames_b crossfading for flicker, and warm pools.
3. Rose window: window_dim (unlit glass with lead baked in) plus five `lit_*` overlays (outer band, petals, roundels, centre, glass figure). Each fades in over its ring's lighting sweep while a glint sprite runs round that ring. The glass figure is now real leaded glass (robe, sleeves and cuffs cut into separate panes), baked into window_dim and lit_fig.
4. Cracks: the `cracks` flipbook (11 cells, one per crack tick) plus a glow that builds behind them. God rays: rays_dim then rays_lit (world-anchored plates). 16 dust motes.
5. Shatter (10.3 s): a 2-frame flash. `opening` (the golden sky behind the empty window), the back-lit R6 dummy (arms raised -> open crossfade), and 124 shard sprites from the `glass` atlas. Each shard's texture is stored rotated so its 3D-flip axis is horizontal, so width = |cos(flip)| does the flip; ImageColor3 carries the glass colour, the brightness and the glints.
6. Gather: the 68 shards assigned to wing slots fly along an arc to the dummy's back. Halfway there each one switches to its feather texture (atlas), and the 32 gold-band shards become the halo pieces. Loose shards drift out and fade.
7. Rig: 68 feather sprites (rigid; rotation = flap) + 32 halo pieces. In the window phase the dummy sits over the wings; a white glint band runs across, then the wing-beat and lift-off, then the push.
8. Sky (from 15.65 s, crossfading in): sky_grad, glory rays (slow rotation), vol_rays, three back cloud layers (2x2 scrolling tiles each, parallax), the back halves of the two orbit rings, the same feather + halo sprites at s = 1.12, the halo glow, dummy_sky (front-lit), the front ring halves (16 lancets + 12 diamonds, each with a back and a front copy so it passes behind and in front of the seraph), two front cloud layers with the centre column cleared, then title_band, SERAPH (shadow / outline / gradient body / shine flash) and the CELESTIAL tag. Vignette, fade-in and fade-out are on top.

## How a ScreenGui player replays it 1:1
1. Stage: one ScreenGui (IgnoreGuiInset = true, ZIndexBehavior = Sibling) with a black full-screen Frame. Inside it goes a 16:9 stage Frame (AnchorPoint 0.5,0.5, centred, UIAspectRatioConstraint 1.7778, ClipsDescendants = true). Each layer is one ImageLabel in the stage: BackgroundTransparency 1, AnchorPoint (0.5,0.5), ZIndex = rank of `z`. Create them once at start and toggle Visible.
2. Clock: play the soundtrack Sound and read t = Sound.TimePosition on every RenderStepped, the same way Chronos Part 1 does. For each layer, find the segment with start <= t < end (hidden if none). Then interpolate its keys linearly: Position = UDim2.fromScale(x,y), Size = UDim2.fromScale(w,h), Rotation = rot (degrees, clockwise), ImageTransparency = tr, ImageColor3 = color (if given). Keep a per-layer key cursor so lookups are O(1).
3. Textures: a segment names its `image`. Set Image whenever the segment changes; one layer can switch sheets mid-way. `cell` is a step value. For grid sheets, ImageRectOffset = ((cell % cols) * fw, (cell // cols) * fh) and ImageRectSize = (fw, fh). For atlas sheets (Seraph's glass pieces), use rects[cell] = [x, y, w, h]. If Roblox downsizes an upload, scale the rects by the same factor.
4. `wipe` (only on a few layers): the fraction of the image, measured from the top, that is hidden. Use a UIGradient on that ImageLabel with Rotation = 90 and Transparency = NumberSequence {(0,1), (wipe,1), (wipe+0.02,0), (1,0)}. Update the keypoints each frame (keep them strictly increasing; clamp wipe to 0.001..0.97).
5. Phone texture memory: every texture has first_use / last_use. Before t=0, preload what the first 1.3 s needs with ContentProvider:PreloadAsync. After that, keep a rolling warm-up like Chronos v490: invisible ImageLabels hold the textures needed in the next ~1.3 s, and Image = "" after last_use. The worst 1.3 s window needs 27 textures (about 44 MB of RGBA if Roblox keeps them full size).
6. All glows are pre-coloured or tinted white textures drawn with normal alpha, which is the only blend mode an ImageLabel has. Nothing needs a shader, a ViewportFrame or a 3D model. The R6 dummies are pre-rendered sprites.
7. Text is pre-rendered from the real fonts (see layers.json `text`). If you'd rather use a live TextLabel, the closest Enum.Font for each line is listed there.

## What isn't 1:1 (honest list)
- The two lines fade in whole. In the video the letters come in one by one (a 0.05 s stagger).
- Each ring of the window fades in as a whole over its sweep, with a glint running round it; in the video each pane lights at its own moment as the sweep passes.
- The shard -> feather and shard -> halo morph is a sprite swap halfway through the flight, not a shape morph.
- The 66 smallest loose shards are left out (sprite budget). The big ones and every shard that becomes a wing or halo piece are in. Dust is 16 motes instead of hundreds.
- God rays, volumetric shafts and the cloud lighting are baked plates and tiles. They scroll and rotate but don't relight per frame. The front-cloud hole round the seraph is a cleared vertical corridor in the cloud textures.
- The light sweep across SERAPH becomes a short white flash of the title.
- Glows are additive in the video and normal alpha here. Bloom, film grain and the soft highlight roll-off aren't reproduced. During the 9x push the wall texture goes soft; it's a whoosh, but you'll see it.
- The sky crossfade (0.35 s) fades every sky layer at once, so layers are briefly see-through over each other.
