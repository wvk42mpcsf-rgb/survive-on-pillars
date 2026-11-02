# Avatars: rejected -> approved (what changed and why)

Game-only notes so helper bots don't repeat what was already rejected. Added 2026-10-27. Newest at the bottom.

## The short version
- **Rejected:** avatars hand-built or procedurally shaped in 3D software (blocks, raw shapes, sculpted-from-scratch bodies, hand-made hair). Every one was turned down: too simple, lacking detail, "clay" look, bad hair, broken heads/arms after rebuilds.
- **Approved:** the Phantom method. 3 concept images in one style, the owner picks one, that ONE approved concept becomes a 3D model, it is fitted onto the R6 body (6 parts), then only small texture fixes. The owner on Phantom: "this is what I'm talking about" and "why do we keep abandoning what works".

## Per avatar
| Avatar | Rejected version(s) | Why | Approved / current |
|---|---|---|---|
| Phantom | hand-built ghost (2026-10-26 evening); a braided-hair version described as "close to the concept" | too simple, lacking detail; hair and body read badly | 3D model from the approved concept, small fix: busy back emblem replaced by a small moon at the neck. Approved 2026-10-26; in the test place v512 |
| Flash | early procedural builds (2026-10-08/09) | face, shoes, scarf and hair lost vs the concept | new avatar from an approved-style concept, v513 (awaiting owner review) |
| Seraph | sculpt fixes to head/arms (2026-10-11) | proportions and neck broke | an R6-native rebuild was approved then; new avatar from concept in v514 (awaiting owner review) |
| Hot Potato, Berserker | hand-built rigs (2026-10-23) | replaced by the new method | new avatars in v515 (awaiting owner review) |
| Chronos | several hand-built/procedural versions; a concept with a floating halo | hand-built looked plain; the floating halo came out of the 3D step as a flat disc behind the head | new avatar in v516 with the disc deleted, gold ring kept (awaiting owner review) |
| Judas, Keyboard Warrior, Necromancer, Web Shooter, Builderman, Phoenix | (first versions with this method) | — | new avatars in v513/v514 (awaiting owner review) |

## Lessons that came out of it
- Keep the back clean and consistent with the front; paint out junk the 3D step invents on the back (glyphs, emblems, odd panels).
- Don't draw floating halos or rings in a concept; add them in game as effects.
- Never say "close to the concept" unless it is, side by side. Show the model next to its concept and name what's off.
- Small targeted fixes on the model that works; never rebuild from scratch.

## 2026-10-28 to 2026-10-29: the 8 newer avatars, version by version
| Avatar | Rejected / flagged | Why | Fixed in |
|---|---|---|---|
| Chronos | walk/run tore his long coat open (v539); coat back see-through; stray coat slivers at the hip; navy blotches on the gold collar | the coat is split between the two leg parts and is a single sheet | v543 smaller hip swing; v545 coat double-sided; v546 slivers removed; v550 edge chips; v552 head + torso re-baked |
| Seraph | face sank into her collar in the dive and prayer bow; black patches near the wing roots | old animations pitched the neck far back for a smaller head; texture background showed on the mesh | v544 neck rotation reduced; v548 seam padding |
| Flash | black soles in the jump; black hair-tip chips | unpainted texture areas | v546 soles gold like the boot trim; v549 chips cleaned; re-bake tested and rejected (it softened the sharp face) |
| Builderman | grey teeth, a neck strip that turned with his head, wave arm clipping the head; eyes/smile smeared, gap under the jaw | 3D-step artefacts | v546 teeth white, strip removed, wave arm rolled out; v547 face cleaned, head lowered slightly; v553 torso re-baked |
| Web Shooter | grey smudge inside the hood; forehead smudge | 3D-step artefacts | v546 hood lining navy; v547 forehead cleaned; re-bake not better, kept |
| Phoenix | gold V clasp on the bird's back wings; grey face patches | 3D-step artefacts | v546 wing crimson; v556 human head, left leg, right arm re-baked; bird and egg/nest kept (re-bake worse) |
| Judas, Keyboard Warrior | face smears (gold on Judas, cheeks on Keyboard Warrior) | 3D-step artefacts | v547 faces cleaned; Judas head/torso/right leg re-baked v553; Keyboard Warrior head re-baked v556 |
| Berserker | blotchy at low graphics | fragmented texture layout | v553 head re-baked |

### What the owner flagged and what fixed it
- "Faces still buggy" after every round of small paint fixes. The real cause showed only at LOW graphics quality: the 3D step splits each texture into hundreds of tiny islands, and at low texture resolution the colours smear between them. Paint fixes could not cure that.
- What worked: seam padding first (v548), then a re-bake of each part onto a clean UV layout. Same mesh, same look, same colours; only parts measured cleaner at low resolution were swapped, and black gaps between the new islands were filled (v557).
- Always check avatars at low graphics quality in a real client, not only at full quality.

## 2026-11-01: old designs, bug fixes only (v594 → v597)
| Avatar part | Rejected / flagged | Why | Approved / current |
|---|---|---|---|
| All 13 rebuilt blessings | R6-format rebuild of every avatar (overnight, Nov 1) | "they all look horrible, stick to the old designs"; arms and torsos came out boxier | old designs kept; bug fixes only (v596) |
| Chronos, Berserker, Judas (+ Necromancer) | simplified remakes | "the simplified is really bad" | old designs kept |
| Seraph face | `facefix2_nov1` (bold outlines, too much changed); `meshfix2_nov1` (head shrink) | not the same face; changed the design | `facefix_nov1`: flat crisp redraw of the same face (approved; v597) |
| 13 other faces | (first pass) | lumpy face surface, blurry paint | same flat crisp redraw (v597). Clearly cleaner: Flash, Builderman, Hot Potato, Judas, Necromancer, Phoenix. Subtle (already clean paintings): Berserker, Chronos, Phantom, Kangaroo, Sloth |
| Web Shooter face | `facefix_nov1` | teeth and brows came out smudgy (worse) | `facefix4_nov1`, redone from the v596 face (v597) |
| Keyboard Warrior face | gentle pass (`facefix_nov1`); `facefix2_nov1`; `facefix3_nov1` | "tin man" look: glasses, brows and cheeks were sculpted ridges that caught light; then broken brows, hair slivers, skin chips on the side locks | `facefix4_nov1`: relief flattened, brows redrawn, side locks restored, chips cleaned (v597) |
| Kangaroo legs + torso | stiff legs | owner asked for more natural, intact legs | `meshfix3_nov1` haunch legs (v597) |
| Web Shooter arms | black smears where the cuff met the hand | texture smear | `meshfix4_nov1` clean cuffs (v597) |
| Seraph bracer backs | black hole / blurry pixel block | unpainted texture | `meshfix4_nov1` gems like the front (v597; the gem is a best reading of the design) |
| Sloth right leg | hollow from the side | the mesh had no side walls | `meshfix4_nov1` = his left leg mirrored (v597); inner-side print in the pending fix5 set |
| Flash arms | blotchy arms and textures | texture noise | `meshfix_nov1` (v597) |

### Lessons
- A face that looks like a dented metal mask is a **mesh** problem: flatten the relief first, then redraw. Paint-only passes change nothing.
- Check brows, hairline, temples and side locks up close (front, both 3/4 views, above, below) before showing a face fix.
- Call subtle changes subtle. Several faces were already clean paintings; a hard flat redraw there drops wrinkles and small marks.
- Rejected folders stay rejected: never apply `*/simple/`, `*/kitstyle/`, `Seraph/facefix2_nov1` or `Seraph/meshfix2_nov1`.
