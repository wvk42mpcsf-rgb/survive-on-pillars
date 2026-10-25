# JUDAS "Thirty Pieces" (v2) — ScreenGui port pack

Source video: ../judas_v2.mp4 (21.9 s, 30 fps). Everything here is custom-drawn art from our own render code; there are no store assets.

## Contents
- layers.json: 237 layers, 33 textures, at most 123 sprites on screen in any frame, 21.9 s. It has per-layer segments with keyframes (x, y, w, h, rot, tr, color, cell), the audio cues, and text/font info.
- images/: 33 textures. 5 are full-screen plates (1024x576: bg_dark, bg_lit, bg_eyelit, vignette; 1024x104 table strips); the rest are sprites up to 512 px plus sheets (eye 4x3, two slash sheets of 2x2 at 512x376 cells, 5 Cinzel glyph atlases).
- audio/judas_track.ogg: the full mixed soundtrack, our own synth.
- port_preview_emulated.mp4: what the layers replay to in the ScreenGui emulator, with the soundtrack.

## How the scene is built from layers (bottom to top)
1. Wall plates: bg_dark (candle out) under bg_lit (candle on). bg_lit's ImageTransparency carries the candle flicker, the slow light-up, and the blackout. bg_eyelit (the wall lit only by the gold eye) crossfades in for the dark beat.
2. The two R6 dummy shadows are rigs of 6 soft blocks (r6_part x5 + r6_head), plus the dagger sprite. They're tinted black at 0.93 opacity (the friend drops to 0.72*0.93 after the relight). They sway opposite to the flame. The crimson MARK outline and the gold rim on Judas are the same rig drawn 3.5 / 4 px bigger underneath, tinted crimson / gold. That gives a true silhouette outline with no shader.
3. table_dark/table_lit strips go OVER the shadows, so the risen shadow comes up out of the floor line.
4. Candle (one sprite, tinted by light level) and flame (outer + core sprites, scaled by flame height, rotated by the lean, plus a halo glow). The ember and smoke wisp come after the draft.
5. 30 coin layers. A coin's spin is width = |cos(spin)|, and the back side is tinted 15 % darker. The same layer goes falling, then pile, then burst. Glints and landing sparkles are separate small layers. 24 dust motes.
6. The gold Midas eye is eye_sheet: cell = where the iris looks, height squash = how open it is, with a glow layer behind. Then come the crimson lock-on reticle (rotating and shrinking, with a thin ring and a lock pulse ring), the stab slash flipbook (8 cells), and the hero coin reveal (spin, glow, coin rain, eye inlay).
7. Foreground goblet (chalice): its own parallax, 1.9x the camera move, tinted by the candle light.
8. Screen-space text uses per-letter glyph layers from Cinzel atlases ("Thirty pieces." / "That's all you were worth." / roman counter I..XXX / JUDAS / LEGENDARY), each letter fading and rising, then dissolving upward like the video. Rule lines, colour flashes, fade to black, and the vignette sit on top.
Camera moves (the slow push, the 1.55x zoom onto the eye, and the shake on the stab) are already baked into every world layer's keys. The player never needs a camera.

## How a ScreenGui player replays it 1:1

1. Stage: one ScreenGui (IgnoreGuiInset = true, ZIndexBehavior = Sibling, DisplayOrder above the game HUD) with a black full-screen Frame, and inside it a Frame "Stage" that is centred, ClipsDescendants = true, with a UIAspectRatioConstraint of 16/9 (letterbox / pillarbox in black on phones that aren't 16:9). Every layer is an ImageLabel under Stage: BackgroundTransparency = 1, AnchorPoint = (0.5, 0.5), ScaleType = Stretch, ZIndex = the layer's z.
2. Clock: play the soundtrack (audio/ folder, one mixed track) and every RenderStepped read t = Sound.TimePosition (exactly how Chronos P1 stays in sync). The cues list in layers.json is for reference or optional separate SFX.
3. For each layer, find the segment with start <= t < end (otherwise Visible = false). Between the two keys around t interpolate LINEARLY (keys are already dense wherever the motion curves, so linear is 1:1). Set:
   Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), Rotation = rot, ImageTransparency = tr, ImageColor3 = Color3.new(color) (default white), and for sheet textures ImageRectOffset = ((cell % cols) * fw, floor(cell / cols) * fh), ImageRectSize = (fw, fh). cell is a step value (no interpolation).
4. Textures: each entry in "textures" has its file, size, kind (sprite / sheet / full), and first_use / last_use in seconds. Upload the PNG/JPGs, swap the names for rbxassetids at build time (like build.py's {{name}} substitution).
5. Just-in-time loading (phone texture memory, same trick as Chronos P1 v490): keep a rolling window. Every ~0.25 s, for each texture whose first_use is within the next 1.3 s, call ContentProvider:PreloadAsync and park it on an invisible 1x1 holder ImageLabel; after its last_use, clear that holder's Image. Only the sheets needed now and in the next ~1.3 s are resident.
6. Data: layers.json is plain JSON. Either embed it as string chunks under ~190 KB in ModuleScripts and HttpService:JSONDecode them at load (the Chronos data modules use the same chunking), or convert it to compact Lua tables with a build script. The coordinates are already normalised 0-1, so it's resolution-independent.
7. Verification: port_preview_emulated.mp4 in this folder was rendered by replaying layers.json through a strict ScreenGui emulator (alpha blending only, ImageColor3 multiply, ImageRect cells, rotation about centre, linear key interpolation, no additive blending, no shaders). If the Roblox build looks like that file, it is 1:1 with what the pack can do. Compare it with the _v2 video to see what the port gives up (listed below).

## Fonts
Cinzel is not a Roblox font, so every word is a pre-rendered glyph atlas (glyphs_cinzel76/54/96/86/30) with its glow baked in, placed per letter. If a live TextLabel is ever needed, the closest built-in is Enum.Font.Bodoni (roman serif caps). It looks noticeably less "inscription" than Cinzel.

## What isn't 1:1 with the video
- Roblox UI has no additive blending or bloom. All glows (flame, eye, reticle, text, slash, coin glints) are baked into the textures as soft halos. The emulated preview shows how close that gets: slightly less blooming on the eye and flame, and the slash core is a bit less white-hot.
- Candle light: the video computes a radial light field every frame. The port crossfades a pre-lit wall over a dark one, so brightness flicker is exact but the subtle pulsing of the light RADIUS is lost. Shadows still sway with the flame.
- The flame's S-bend is approximated by rotating a teardrop sprite.
- Dust: 24 motes instead of 70. Film grain dropped. Coin edge thickness on spinning coins dropped. The hero coin's diagonal shine sweep dropped (it could be added with a UIGradient Offset tween).
- Shadow blocks overlap slightly darker where limbs cross the torso (0.995 vs 0.93 darkness). It's invisible on the dark wall. A CanvasGroup with GroupTransparency 0.07 around each rig makes it exact if wanted.
- Letterboxing on non-16:9 phones (black bars) instead of cropping.

## Re-bake / edit
Render code: /home/user/tab/tasks/9e57beda-0646-45e7-b532-392307ae070b/w/judas/judas.py. The exporter is w/judas_port.py OUTDIR (it re-derives every layer from the same timeline and poses). The emulator and recorder are w/portlib.py, and the side-by-side check is w/emu_cmp.py.
