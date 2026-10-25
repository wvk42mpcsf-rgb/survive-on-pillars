# NECROMANCER — KILL FEED — PORT NOTES (v2, ScreenGui 2D)

The v2 video (necromancer_v2.mp4) was rendered FROM this layers.json by a reference player that uses only ScreenGui rules
(normal alpha blending, ImageColor3 multiply, Rotation, ImageRect crop, a zoomable World frame). If a Roblox player follows
the rules below, the game looks like the video, frame for frame. Reference player: src/lay.py `play_frame()` (~40 lines).

## Contents
- img/  — 107 PNGs (14 flipbook sheets; every file <= 1024 px; sprites <= 512 px; full-screen plates 1024x576 stretched to the screen)
- layers.json — 495 layers, 18830 keyframes, 19.8 s at 30 fps; camera track; asset table; `audio` cues; `preload` (just-in-time) list; `textureBudget`
- audio/track.ogg — full mix (music + SFX + voice), 19.8 s. audio/vo_*.wav — the voice lines on their own (already inside track.ogg)
- src/ — the scripts that made it (lay.py engine/export/player, scene script, art bakers) so anything can be re-baked

## Player (how to replay it 1:1)
1. ScreenGui (IgnoreGuiInset = true, ZIndexBehavior = Sibling, DisplayOrder high). Black full-screen Frame behind.
   `Stage` Frame: AnchorPoint 0.5,0.5, Position (0.5,0.5), Size (1,1) scale + UIAspectRatioConstraint 16:9, ClipsDescendants = true.
   `World` Frame inside Stage: BackgroundTransparency 1, AnchorPoint 0.5,0.5. Each frame: Size = fromScale(zoom, zoom), Position = fromScale(0.5+dx, 0.5+dy)
   from `camera.keys` (linear between keys). Layers with parent "World" go inside World, "Screen" layers go in Stage (HUD, text, flashes, vignette).
2. One ImageLabel per layer (kind "solid" = a Frame using BackgroundColor3/BackgroundTransparency instead). BackgroundTransparency 1,
   AnchorPoint 0.5,0.5. ZIndex = rank of `z` (sort the distinct z values; 119 levels).
3. Clock: play track.ogg at t = 0 and read t = Sound.TimePosition every RenderStepped (Chronos Part 1 method — picture can't drift from sound).
4. For each layer: Visible only while t is inside one of its `spans` [t0, t1). Inside a span evaluate every key track:
   x,y → Position = fromScale(x,y) (centre);  w,h → Size = fromScale(w,h);  rot → Rotation (deg);  tr → ImageTransparency;
   r,g,b → ImageColor3 = Color3.new(r,g,b);  frame → flipbook frame;  crop / cropy → ImageRectSize = (crop*texW, cropy*texH) from the left/top
   (crop = the ECG pen revealing the trace; cropy = things rising out of the ground). Keys are [time, value, "Linear"|"Constant"]:
   linear between keys, Constant = hold. Keys were simplified from 30 fps samples within ~1 px, so plain lerp is exact enough.
5. Flipbooks (`kind: "flipbook"` in assets): frame i → sheet files[i // per_sheet]; ImageRectSize = frame size;
   ImageRectOffset = ((i % per_sheet) % cols * fw, (i % per_sheet) // cols * fh). `frame` = texture px of one frame.
6. Tiled layers (grain): ScaleType = Tile, TileSize = 256 px * (Stage height / 720).
7. Textures just-in-time: `preload` lists each texture with loadAt (= first use − 1.3 s), firstUse, lastUse. PreloadAsync at loadAt,
   drop (Image = "" / Destroy) after lastUse. Peak memory inside any 1.3 s window: 41.1 MB uncompressed RGBA
   (52 textures, at 9.3 s); all 107 textures together 66.0 MB. Most on screen at once: 98 layers (< 200).
8. Text: every word is a pre-rendered image in the real font (assets `meta.text` / `meta.font`). `meta.robloxFont` names the closest
   Enum.Font if you'd rather use TextLabels — but the look then won't be 1:1.
9. Data size: layers.json is 612 KB. As Lua it fits like ChronosData did (split into ~190 KB ModuleScripts, or compress).

## Audio
- 0.00 s  audio/track.ogg  (full mix, start at 0)
- 7.40 s  audio/vo_you_let_them_fall.wav  “You let them fall.” (2.106 s)
- 11.27 s  audio/vo_i_let_them.wav  “I let them” (0.864 s)
- 11.92 s  audio/vo_rise.wav  “RISE.” (1.124 s)
Roblox audio uploads (its published rule as I know it, check at upload): mp3/ogg/wav/flac, up to 7 min and 20 MB per file, plus the account's
monthly audio-upload allowance. track.ogg is 340 KB, so one upload per cutscene is enough.

## What is NOT 1:1 (honest list)
- Roblox has no additive blending. Every glow is baked as colour + alpha (normal blend) — the v2 video already shows that look,
  so the video IS the in-game look; it is just less "blown-out" than v1, which used additive light.
- Full-screen plates are 1024 px wide stretched to the screen: slightly soft on big/high-dpi screens (same softness the video shows at 720p).
- Roblox re-compresses uploaded images; thin 1–2 px lines (ECG grid, star field) can shimmer a little on low-end phones.
- Grain tile size is in device pixels, so its grain size differs per device (cosmetic).
- The necromancer is a flipbook of pre-rendered grey R6 poses (one frame per pose, 15 fps during moves); skeletons are 2D line-art sprites; the kill-feed names are images (fake usernames baked in — swap for live TextLabels if you ever want real names).
- Upload count: 107 images. Static sprites could be atlased into fewer sheets if the upload count is a problem (rects are in the asset table).
