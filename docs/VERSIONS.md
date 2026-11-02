# SOP Test version log (current)

The test place stays **PRIVATE**. Newest first. One entry per published version: the base it was built on, what changed, how it was checked, and what was NOT checked.
Older history: `docs/SOP-TEST-CHANGELOG.md` (v207 to v499, mixed order), the shared workshop repo (the editors' logs and decisions).

> **v597 is the base now. Build on v597.** Download the exact highest version number before any edit, and re-check it right before you publish. Re-publishing an older version (v596 or below, or any old `.rbxl` in this repo) wipes the avatar fixes below. The `place/` folder holds old copies (v508 and earlier): never build from it.

## v597 — 2026-11-01, 7:23 PM ET (live, PRIVATE)
- **Base:** v596. Built inside the downloaded v596 file; v596 was still the highest version when re-checked right before publishing.
- **File check:** md5 `de3038afbe54124fb57a7154ae2db180`. The published file was downloaded back and is byte-identical to the built file.
- **Avatar-only change:** 27 parts swapped (22 new meshes, 24 new textures). Only `MeshId`/texture changed; every Size, CFrame, weld, child and part name is the same.
  - **Crisp flat face pass on 14 blessings:** Seraph, Kangaroo, Keyboard Warrior, Web Shooter, Sloth, Flash, Builderman, Berserker, Chronos, Hot Potato, Judas, Necromancer, Phantom, Phoenix. The face area is one smooth matte surface and the same face is redrawn crisp and flat at 2x (same shapes, colours and positions).
  - **Keyboard Warrior:** sculpted face relief (the "tin man" look) flattened, brows redrawn as clean strokes in the same colour and shape, side locks and hair chips cleaned.
  - **Kangaroo:** smoother haunch legs (both legs) and torso, plus the leg texture.
  - **Web Shooter:** clean wrist cuffs on both arms (no more black smears on the hands); face redone from the v596 face.
  - **Seraph:** gems on the backs of both bracers (were a black hole and a blurry pixel block). Texture only.
  - **Sloth:** right leg is solid now (it had no side walls); it is his own left leg mirrored, with the left-leg texture.
  - **Flash:** cleaned arms, plus cleaned torso and leg textures.
  - **Untouched:** Tank, Swimmer, Infinity.
- **Scripts:** all 1,367 scripts are byte-identical to v596, including every locked system (Shop, saves/data, Battle Pass, purchases, round system, pillar collapse, roll cutscene, RollView, water, fonts, action HUD, center loot).
- **Checks:** 17 avatar rigs and 117 avatar MeshParts present; full rig diff shows only the 27 intended parts changed; every new part is under 20,000 triangles (largest 19,600) and kept all its triangles on import; smooth normals kept; secret scan clean; no player data or game pass touched. Renders of all 17 blessings (front and back) and close-ups of the 14 new heads made from the published file.
- **Rollback:** the 27 old parts are kept in `ServerStorage.SOPAvatarFix_Old`, labelled `_pre597`. Rolling back the whole place = republish v596 (loses only these avatar fixes).
- **NOT checked yet:** a real-client play-test (full and lowest graphics quality, phone). Animations were not changed, but nobody has watched the new parts move in a real game yet.

## Pending (made, NOT published; waiting on the owner's OK)
The "fix5" cleanup set, files only:
- Seraph: bracer backs (shards gone, gem and gold curls like the front), smeared inner arm sides repainted, the pixel-blocky bits behind her head made clean gold.
- Sloth: the pyjama print continues onto the inner side of the new right leg.
- Builderman, Flash, Necromancer, Phantom: smeared inner sides of all 4 limbs repainted from each blessing's own outer side (Necromancer's boots kept exactly).
- Web Shooter: wrist edge where the cuff meets the sleeve band made near-straight.
- Keyboard Warrior and Chronos: hair cleanup (skin shards between Keyboard Warrior's side locks and face made hair-coloured; navy smudges on Chronos's hair made hair-coloured).
- Known leftovers not fixed: torso sides under the arms on those 4 blessings (hidden by the arms), Chronos's ragged collar fringe, two tiny dark flaps on Keyboard Warrior's bang tips, a few small dark spikes on Web Shooter's inner wrist.

## v596 — 2026-11-01, 7:43 AM ET
- **Base:** v595 (the AI editor's latest). Added every avatar bug fix made since v594 on the **old designs** (the owner: keep the old designs). Scripts unchanged from v595.

## v568 to v595
- Published by the AI editors (their logs live in the shared workshop repo).
