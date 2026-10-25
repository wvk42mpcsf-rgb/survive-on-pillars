# SOP item models (Lane B, Oct 14 2026) — procedural Blender, no AI meshes

One FBX + one OBJ per item of the ITEMS-REBUILD.md roster (14). Built by w/blend/items.py in Blender 4.2 (source .blend: tasks/79b304c3.../w/blend/items.blend).

- Units: 1 Blender unit = 1 stud. In Studio's 3D Importer set the file dimensions to Studs (if a model arrives 100x too big or too small, the unit setting is the cause; the true sizes are in models-meta.json).
- Axes: exported Y-up, and the origin is the hand grip point. The sword, hammer, bow, feather and fan point up (+Y). In the file, the front faces +Z: the Hookshot, Freeze Ray and Swap Blaster barrels and the Shield's face point toward +Z (checked by rasterizing the OBJs). Roblox's LookVector is −Z, so rotate 180° about Y if a model arrives facing backwards; Tool.Grip handles it either way.
- Colour: flat colours only (SOP rule: no textures). Every item is several meshes, one per colour, and each mesh name ends in its hex colour (e.g. `Shield_rim_1C1C22`, `Shield_face_F4F6FA`). After importing, set each MeshPart's Color to that hex, Material SmoothPlastic (Neon for parts whose material has emission: fireball core/flames, ring glows, the swap tip, freeze coils).
- Weld every MeshPart to the Handle at the origin; Tool.Grip then only needs rotation.
- models-meta.json: each item's bounding size (Blender X,Y,Z = Roblox X,Z,Y) and its part list.

| Item | Size target (studs) |
|---|---|
| Shield | 3.4 × 2.7 × 0.4 |
| Sword | 4.3 long |
| Longbow | 4.4 tall |
| SlamHammer | 4.0 long |
| Hookshot | 2.6 long |
| FreezeRay | 2.6 long |
| SwapBlaster | 2.4 long |
| GustFan | 2.4 tall |
| PhoenixFeather | 2.2 long |
| TurboSoda | 1.5 tall |
| Fireball | 1.6 diameter (2.2 with flames) |
| BlackHoleBomb | 1.5 core (2.0 with rings) |
| BananaPeel | ~2.6 across the splayed flaps, 1.7 per flap |
| LaunchPad | 4.0 across, 0.6 tall |

## Measured bounding boxes of the exported models (studs, X × height × depth)

- Shield: 2.7 × 3.38 × 0.77
- Sword: 1.46 × 4.37 × 0.4
- Longbow: 1.04 × 4.38 × 0.32
- Fireball: 1.6 × 2.2 × 1.7
- SlamHammer: 1.92 × 4.29 × 1.18
- Hookshot: 0.58 × 1.6 × 2.67
- PhoenixFeather: 0.86 × 2.3 × 0.14
- LaunchPad: 4.0 × 0.63 × 4.0
- GustFan: 1.6 × 2.58 × 0.55
- SwapBlaster: 0.98 × 1.52 × 2.35
- TurboSoda: 0.81 × 1.49 × 0.84
- BlackHoleBomb: 2.26 × 1.99 × 1.98
- BananaPeel: 2.43 × 1.15 × 2.34
- FreezeRay: 0.54 × 1.55 × 2.61

The lineup render (night/items-lineup.png) shows them at true scale beside a 5-stud R6 avatar. Some meshes run slightly past the targets above (Sword 4.4 with the pommel, Slam Hammer 4.3, Gust Fan 2.6); those are the real sizes.
