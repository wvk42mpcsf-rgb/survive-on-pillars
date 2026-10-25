# REFERENCES — Nguyen's overnight order (Oct 19–20, 2026)

Files in this folder: `tiktok1.mp4` + `tiktok1.info.json` + `tiktok1-sheet.jpg` (25 frames, every 2.5 s), `tiktok2/slide01–12.jpg` + `tiktok2.info.json` + `tiktok2-sheet-a/b.jpg`, his two Brawl Stars pictures. Everything below is what I looked at myself (frames + slides + his pics attached and viewed; TikTok 1 audio transcribed).

## TikTok 1 — https://www.tiktok.com/t/ZPLA84kGy/ (@lihfolk, 62 s, "HOW TO MAKE INSANE SLASH VFX IN ONE MINUTE")
What it shows: a Roblox dev making a sword **swing-slash VFX** with an AI assistant, shown in his own sword game. Narration (transcribed): he gave the AI several *existing* slash VFX files, told it to "study it completely", then "build the swing slash VFX using what you learned"; the first result was already good. Lesson he states: give the AI real reference files to study instead of asking from nothing.

What the screen shows (frames 0–20 s, 25–55 s):
- **The look:** a thin, bright **crescent arc** that sweeps with the blade (a curved Beam ribbon, white-hot core → coloured edge), 2–3 **layered slash cards** (flat crescent textures at different angles/scales that flash and fade in ~0.15 s), a **white impact flash** where the arc ends, **spark particles** flying off the arc, and a low **ground wind ring / dust puff** under the swing. Each blade colours it differently (red, cyan, white).
- The AI's plan text on screen spells out the recipe: "Twist-style **beam arc sweep** + **layered slash cards** + **impact flash** + **sparks** + **ground wind**, coloured per blade", and it pulled "Twist's exact beam curves" (CurveSize0/1 on a Beam) from the reference files.
- Second half: it decodes open-source VFX packs into readable dumps (wind slash, glass combo, water emit, auras) and lists texture IDs.
- Gameplay frames: red rings / shockwave rings on the ground at the target, cyan crescent slashes, short-lived (≤0.3 s) and very bright (LightEmission 1) on a dark scene.

Techniques we can use (own textures only — no one else's texture IDs, our no-UGC/marketplace rule):
1. **Curved Beam sweep**: one Beam between two Attachments on the item tip path with CurveSize0/CurveSize1 bent into a crescent, Width0 big → Width1 0, Transparency 0 → 1 along the length, TextureMode Stretch, animate the attachments over the swing (0.12–0.2 s) and fade out. Cheap and it reads from far away.
2. **Layered slash cards**: 2–3 flat crescent decals/Beams on top of each other (core white, mid item colour, outer soft glow), each a little delayed (0, 0.03, 0.06 s) and scaled up 1.0 → 1.3 while fading.
3. **Impact frame**: a 1–2 frame white/colour flash sprite at the hit point + a ring (flat cylinder/beam ring) expanding 0 → radius in 0.15 s + 8–14 sparks (ParticleEmitter:Emit burst, Speed 20–40, Drag 6, Lifetime 0.2–0.35).
4. **Ground wind/dust**: a flat ring + dust puff at the feet on heavy swings and landings.
5. **Colour per item**, consistent with our rev3 palette (ItemDefs.Revamp colours).
6. Make our own small texture set for this (crescent, ring, star-spark, soft glow, smoke puff) once, uploaded as our own assets, reused by every item.

## TikTok 2 — https://www.tiktok.com/t/ZPLA8arkM/ (@jodietess photo post "i think my projects are ok", 12 slides)
(yt-dlp can't read TikTok photo posts; the 12 images were fetched directly and saved as tiktok2/slide01–12.jpg.) Same artist as the post in `files/game/items-refs/ZPLSoMLXY` that STYLE.md already studied.
What it shows: a Blender portfolio of **stylized hand-painted Roblox items**:
- slide 1: a sword with a glowing orange core in a dark scene (moody presentation).
- slide 2–3: **one weapon type, many themes**: a row of hammers (ice crystal, lava, shark, candy/pink, skull, vine/nature, hazard stripes, rainbow) — each theme changes silhouette, not only colour.
- slides 4–5: **cute blob pets** / mascots (googly eyes, simple shapes, glossy).
- slides 6–8: **chunky cartoon guns/blasters** with bold silhouettes, colour-blocked toon materials, and readable "business ends".
- slides 9–12: **elemental swords and staffs** with **ribbons/spirals of energy wrapped around the blade** (fire, ice, vine, heart/love, lightning), gems in the guard, glowing runes.
Lessons for our models (confirms STYLE.md): one continuous sculpted shape, painted gradients + dark line work, chunky readable silhouettes, 2–3 tones per material, one emissive accent (gem/core/rune) that blooms, and the **theme is in the silhouette** (spikes for ice, flame-shaped edges for fire, leaves for vine). New idea from this post: **energy ribbons wrapped around the weapon** as a mesh/texture accent that matches its VFX trail colour, so the held item and its effect look like one thing.

## Brawl Stars pictures (his)
`nguyen-brawlstars-crosshairs.jpeg` (4 unique ones):
- **Mina's Dash** — a wide straight strip on the ground (where you'll dash) ending in a square **landing box**.
- **Trunk's Crit** — **two concentric rings around yourself** (inner hit zone + outer reach).
- **Moe's Attack** — a straight line that **forks into a V/X** at the end (the shot splits).
- **Hank's Super** — a **6-arm star** radiating from you (missiles fly out in every direction).
`nguyen-brawlstars-arc-example.jpeg` — a soft white **lob arc** curving from the player to a **landing ellipse** on the ground (thrower style).

How Brawl Stars indicators work (general, from knowing the game; not re-verified tonight): the indicator is drawn **flat on the ground**, only while you drag the attack joystick; white/translucent for the normal attack, **yellow/gold for the super**, and it shows the **true shape and length** of the attack (so the shape itself teaches the weapon). Releasing fires; a quick tap auto-aims. Throwers show the arc + landing circle and ignore walls.

## Catalog of aim-indicator TYPES (Brawl Stars-style) and where they fit our items
| # | type | looks like | Brawl Stars examples | fits (see DESIGN-PLAN) |
|---|---|---|---|---|
| 1 | Long skinny line | thin strip, very long, tip marker | Piper, Belle, Brock | Longbow (grows with draw), Frost Ray |
| 2 | Short fat line / box | wide, short rectangle | El Primo punches, Rosa | Spring Glove (reach box) |
| 3 | Cone / fan | wedge spreading from you | Shelly, Bull, Gale | Gust Fan |
| 4 | Multi-line spread | 3–5 thin lines fanned | Bo, Crow, Leon | (Firework sparks after the split) |
| 5 | Lob arc + landing circle | curved arc + ground circle | Dynamike, Barley, Sprout, Tick | Fireball, Banana Peel |
| 6 | Lob + big zone circle | arc + large circle (pull/area) | Tara super, Barley super | Black Hole Bomb (pull ring + pop ring) |
| 7 | Ring(s) around self | 1–2 rings centred on you | Trunk, Frank super, Bibi | Slam Hammer |
| 8 | Dash line + landing box | strip + box at the end | Mina, Darryl, Mortis, Stu | Comet Gauntlet (dash) |
| 9 | Fork / split line | line that splits at the end | Moe, Spike, Penny | Firework Rocket (NEW) |
| 10 | Star burst | arms radiating from a point | Hank super, Spike burst | Firework burst head, Thunder Bat chain |
| 11 | Bounce / ricochet path | line with reflected segments | Rico, Belle bounce | Rubber Ball (NEW) |
| 12 | Boomerang loop | out-and-back path | Carl's pickaxe | Frost Axe |
| 13 | Chain / jump | line + arcs to next targets | Jessie, Belle chain | Thunder Bat (chain preview) |
| 14 | Placement ghost | see-through copy of the object on the ground | Jessie/Pam/8-Bit turrets, Bo mines | Launch Pad (+launch arrow), Jelly Wall, Mirror Decoy |
| 15 | Wall strip | wide perpendicular bar | Gale's super, Sandy | Jelly Wall (NEW) |
| 16 | Segmented line of circles | row of circles along a line | (eruption/geyser style) | Magma Wrench (4 geysers) |
| 17 | Tether / hook line | line with claw icon, "grabbable" colour | Gene's hand, Buzz hook | Hookshot, Swap Blaster |
| 18 | Self aura / no indicator | ring flash on yourself | self buffs | Turbo Soda, Shield, Phoenix Feather (landing shadow) |
Colour language to borrow: **white** = normal, **gold** = full charge / ready, **item colour** as a soft edge tint, **red** = blocked / out of range / can't reach.
