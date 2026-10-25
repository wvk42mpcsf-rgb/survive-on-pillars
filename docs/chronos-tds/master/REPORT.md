# Chronos master rebuild (Nguyen's 5:31 PM spec)
Built by build.py (bmesh box/hull modelling with live Bevel modifiers, harden normals). No sculpting, no cloth, no AI meshes, no image projection. The face decal is the only image.
Components (collections; one .obj each in obj/):
- C1_BaseRig: R6 Head/Torso/Arms/Legs. Pivots at the R6 joints; cuffs, hands and boots are parented to their limb.
- C2_RobePauldrons: chest V panel with gold borders and V crossover, back trim, belt with chronometer buckle, tabard (parented to Torso), coat skirt + hem per leg (parented to each Leg), standing collar, layered pauldrons. The pauldrons are arched around the shoulder pivot axis so the arm swings under them.
- C3_HairBeard: cap + 7 lofted, tapered, bevelled locks; 2-piece jaw/chin beard; 2-piece moustache. All #FFFFFF.
- C4_Celestial: halo ring with modelled Roman numerals on both faces, outer notches, rims, back gear and spokes; front face 0.5 studs behind the torso (y=1.0). Staff: ebony shaft, brass rings, clockwork cage, cyan orb. The staff is parented to the Right Arm, posed 40 degrees forward.
- C5_FaceDecal: face.png (transparent, 1024) on a plane. For renders it is also composited into head_tex.png.
Colours: navy #1B263B, ivory #F8F9FA, gold #D4AF37 (dark gold #B08A28 for layering), white #FFFFFF, cyan #00F0FF.
Head scale: 1.3x the base 1.2-stud head (1.56 studs) to match the live skins (Tank and Infinity heads are about 1.7).
Tris: {'C2_RobePauldrons': 2988, 'C3_HairBeard': 2876, 'C4_Celestial': 3412, 'C1_BaseRig': 1464, 'total': 10740}
Clip check (clip.py, BVH triangle overlap on every object pair): no unintended cross-part intersections at rest/pose. Remaining overlaps are only:
- pieces deliberately seated inside their own parent (belt/skirt over the torso, trims on panels, staff in the fist);
- the standard R6 head/torso neck overlap.
Renders: renders/front.jpg, 34.jpg, side.jpg, back.jpg, turnaround.jpg, lineup.jpg (live Infinity and Tank from the v389 rbxl meshes, same camera and light as the blessing sheet), head-closeup.jpg.
