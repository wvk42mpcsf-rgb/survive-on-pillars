# KEYBOARD WARRIOR "I END THEM." (v2) — ScreenGui port pack (flipbook world + UI layers, no ViewportFrame)

Source video: ../keyboardwarrior_v2.mp4 (22.6 s, 30 fps). Everything here is custom-drawn art from our own render code; there are no store assets.

## Contents
- layers.json: 109 layers, 78 textures, at most 36 sprites on screen in any frame. It has per-layer segments with keyframes (x, y, w, h, rot, tr, color, cell), a "world" block describing the plate flipbook, the audio cues, and font info.
- images/world_00.jpg ... world_56.jpg: 57 sheets, each 1024x864 JPG, holding 2 cols x 3 rows of 512x288 cells. That's 339 frames of the 3D keyboard world at 15 fps: the whole continuous camera move (chat window, keys popping into stairs, the dummy air-walking, the CAPS LOCK key, ALT+F4, BSOD, CRT-off, keycap title) with the HUD left out.
- 21 UI textures (PNG): reply panel (short and tall), toast panel, pre-rendered text images, a JetBrains Mono glyph atlas for the typed reply, Press Start 2P digits, WPM gauge base, a 24-cell gauge-arc sheet (5x5, 1000x1000), needle, crosshair corner and diamond, line, flat white, and vignette. None is over 1024 px.
- audio/keyboardwarrior_track.ogg: the full mixed soundtrack, our own synth.
- port_preview_emulated.mp4: what the pack replays to in the ScreenGui emulator, with the soundtrack.

## World flipbook rule
Plate frame j = floor(t * 15). It lives on sheet j // 6, cell j % 6 (row-major, 2x3). Draw it as one full-stage ImageLabel at z 0 with ImageRectOffset ((cell % 2) * 512, floor(cell / 2) * 288) and ImageRectSize (512, 288). layers.json already carries this as the world00..world56 layers (one active at a time) if you'd rather use the generic player.
Memory: at 15 fps one sheet covers 0.4 s, so the "now + 1.3 s" window holds at most 4-5 world sheets (about 3.5 MB each decoded) plus the small UI set. Measured over the whole timeline, at most 16 textures of any kind are needed within any 1.3 s window.

## UI on top (30 fps, sharp)
Reply bar: panel, header, a per-letter typed reply from the glyph atlas (lowercase, then every letter hops and flips to UPPERCASE at the CAPS LOCK LED), blinking cursor, and the "I END THEM." slam (scale 2.2 to 1). WPM gauge: base, arc cell = value, rotated needle, 3 digits, WPM, and blinking OVERCLOCK. Lock-on crosshair: 4 corner brackets closing in, rotating diamond, scope lines, and LOCKED. It tracks the insult's projected position, which is baked into its keys. Then the "has left the game" toast, the LEGENDARY / ABILITY > CAPS LOCK tags and blinking cursor at the reveal, the LED and impact flashes, and the vignette.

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
JetBrains Mono, Silkscreen, and Press Start 2P are not Roblox fonts, so every string is a pre-rendered image or glyph atlas with its glow baked in. If live TextLabels are ever wanted, the closest built-ins are: JetBrains Mono -> Enum.Font.RobotoMono (or Enum.Font.Code); Silkscreen / Press Start 2P -> Enum.Font.Arcade.

## What isn't 1:1 with the video
- The world runs at 15 fps (the UI stays at 30), so fast camera whips (into the stair shot and into the aim) step visibly on twos. Re-baking at 20 or 30 fps is one command (w/kw_port.py OUT plates after changing PFPS). It costs 76 or 113 sheets instead of 57.
- World resolution is 512x288 per frame, upscaled to the screen, so the green line art and chat-window text are softer than the video. The chat text is still readable; compare kcmp frames or the emulated preview.
- No additive blending or bloom in UI: the world's glow is baked into the plates, and the UI glow is baked as halos in the text and HUD textures.
- Fine scanlines and film grain dropped. The chromatic glitch on the LED and impact is baked into the world only (the HUD doesn't split RGB).
- The final CRT power-off is baked into the world plates. The HUD tags fade out over the same 0.22 s instead of collapsing into the line.
- Letterboxing on non-16:9 phones instead of cropping.

## Re-bake / edit
Render code: /home/user/tab/tasks/9e57beda-0646-45e7-b532-392307ae070b/w/kw/ (kw.py has PORT mode, which removes the HUD, flashes, vignette, scanlines, and grain for the plates). The exporter is w/kw_port.py (modes: plates | hud | all). The emulator and recorder are w/portlib.py, and the side-by-side check is w/emu_cmp.py.
