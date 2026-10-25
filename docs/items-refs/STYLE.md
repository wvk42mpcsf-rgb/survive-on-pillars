# What makes Nguyen's reference items look good (18 Oct 2026)

Files here: the 6 videos (`*.mp4` + `.info.json` captions), 1-fps frames in `*_frames/`, the photo post's 12 slides in `ZPLSoMLXY/`, `refs-sheet.jpg` (best frames, labelled), `transcripts.json` (all audio is music/anime clips, no technique narration).

| link | who | what it is |
|---|---|---|
| ZPLSoMLXY ★ (the one he flagged, "POV ur a 3D modeler roblox", a 12-photo post) | @jodietess | Blender portfolio: swords, hammers, scythes, guns, shields, all hand-painted |
| ZPLSoNNee | @jodietess | same artist, video: Blender viewport + sword turntables |
| ZPLSEE8hP | @r0bloxpain | One Piece "Shepherd Sommers" weapon, Blender turntable |
| ZPLSoM8o7 | @r0bloxpain | One Piece Gaban key / spear, Blender turntable |
| ZPLSokqLs | @bbstudios4 | in-game katana close-up (Roblox dev clip) |
| ZPLSEwgqG | @dev5s_ | "All 5 from 1 prompt, 4 minutes" — AI-made items (pistols, weapons) |
| ZPLSoFGUA | @tonedeaflx | Blue Lock Rivals style ability: boomerang throw with glowing trail VFX |

## What makes them look good (vs. our rejected batch 1)
1. **One continuous sculpted shape, not glued primitives.** Blades taper and curve, guards flow into the grip, nothing is a box/cylinder stuck on a box. Every edge has a soft bevel so it catches a highlight. Ours: separate primitives with hard seams.
2. **Hand-painted texture does most of the work.** Flat-ish geometry, but the colour map carries painted gradients (light at top/edges, dark in crevices), painted edge highlights, and dark line work along edges and grooves (a fake outline). That is why they read "smooth and clean" at low poly. Ours: one flat colour per part.
3. **Chunky, exaggerated proportions.** Wide blades, oversized guards and pommels, thick handles. Readable silhouette from far away (Roblox camera distance).
4. **Saturated, limited palettes with 2-3 tones per material:** gold = yellow highlight → orange → brown shadow; steel = white/cyan glint → blue-grey → navy edge; leather = red → maroon wraps. Often an emissive/glowing accent (gems, runes, energy) that blooms.
5. **Details are painted or shallow, not extra parts:** wraps, rivets, gems, runes, cracks. Small bevelled insets at most.
6. **Smooth shading everywhere** (no faceting), mid-poly (a few thousand tris), no visible triangles in silhouette curves.
7. **Effects (ZPLSoFGUA):** a bright, coloured trail ribbon behind the thrown/swung object plus a short glow/sparkle burst on hit. No damage text pop-ups (Nguyen also said the hit text is too much).

## How it maps to what we can run here
- Route A (what worked for the avatars): stylized concept picture (hand-painted look baked into the prompt) → image-to-3D (Hunyuan3D v3, textured) → Blender: decimate to ~3-5k tris, smooth shading, keep the baked colour texture, fix size/axis/grip → export OBJ/FBX + PNG. Gives one smooth custom mesh with painted-looking texture: exactly the ref look. Weak spot: thin flat things (blades) can come back wobbly/thick; check silhouette and back side.
- Route B: real Blender modelling (bevel + subdivision + smooth) with a gradient/hand-painted texture. More control, slower, and closer to what failed if done with primitives.
- Pilot (Sword + Banana Peel) tests Route A first; results in `pilot-sword-banana.jpg`.
