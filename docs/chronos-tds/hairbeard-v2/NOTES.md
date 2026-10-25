# Chronos hair + beard v2 (Oct 21, 2026) — built to Nguyen's 5:09 PM spec
Built from scratch in Blender (build.py): every lock is a swept tapered 4-sided prism (diamond cross-section, each long edge bevelled with 2 segments, 12-vert profile), path = catmull-rom curve, width ramps up then tapers to a sharp point, weighted normals so flats stay flat and bevels read.
Hair (9 locks + scalp cap): 3 swept-back fringe locks, 2 side tufts, 4 back locks from the crown; cap = R6 head copy x1.05 cut on a clean tilted hairline plane + z=-0.44, solidified 0.04 (no scalp gaps from any angle).
Beard: 5 connected wedge chunks (2 jaw, 2 cheek, 1 long centre to a point at z=-1.40) + 2-piece moustache. Material #FFFFFF roughness 0.5.
Tris: hair 3,322 (incl cap), beard+moustache 1,306, total 4,628.
Torso check: R6 torso box (2x1x2, top z=-0.5) placed below and shown grey; 0 hair/beard verts inside it; beard back surface stays >=0.04 in front of the chest.
Renders: renders/front.jpg, 34.jpg, side.jpg, back.jpg, 34-wire.jpg, sheet.jpg. Files: chronos-hairbeard-v2.blend, Chronos_HairBeard_v2.obj (head space, head centre at origin, front -Y).
Weak spots: side view shows a plain white cap wall between the side tuft and the back locks; the jaw chunks read a bit tusk-like from the side.
