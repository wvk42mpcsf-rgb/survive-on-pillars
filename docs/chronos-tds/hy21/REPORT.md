# Chronos hy21 cleanup, round 1 (renders only, nothing in Studio)

Renders (Blender Cycles, same cameras as the earlier chronos-front/left/back):
- renders/chronos-hy21-front.jpg, chronos-hy21-side.jpg (his left side), chronos-hy21-back.jpg
- renders/before-after-back.jpg (raw 2.1 back vs cleaned)
- renders/tri-counts.json

## Source mesh (important)
The approved 2.1 mesh had the halo disc fused onto the hair and back. Its hair was also a thin shell that the R6 head poked through (tested; gen/r2-*.png).
I used the halo-free versions of his sheet (front/side/back), which the exploration worker had already made. With them I ran two new generations on Tab's budget (about $0.50 estimated, cap $4):
(a) 2.1 again, from the halo-free front (gen/v21nohalo_*): same look as the approved one, no disc, but the back of the hair is a smooth lump.
(b) Hunyuan3D multi-view, fed the halo-free front, side and back (gen/mvnohalo_model_mesh.glb). It has chunky hair clumps and a real coat back.
The build uses (b). The front reads the same as the approved 2.1. Switching back to (a) means rerunning the same scripts on a different source file.

## What was done (Poke's spec)
1. No black outlines: every texture is quantized to 4 flat tones: Ivory #F8F9FA, Navy #1B263B, Gold #D4AF37, Cyan #00F0FF (plus skin on the hands). Black and grey outline pixels are filled from the colour next to them. Hair and beard are a solid #FFFFFF material with no texture, so there are no streaks. The coat front and back are projected from his halo-free front and back views, then baked onto the low-poly mesh.
2. Retopo: each part gets a voxel remesh (closes the holes the AI mesh had), then a decimate. Shading is flat or sharp-by-angle, for crisp facets.
3. Separate parts on an R6 rig (Head 1.2 rounded, legs 1x2 navy with boots):
   - Acc_HairBeard (Head): 2454 tris. Pushed out so it never clips the head. 13 hand-placed chunky wedge locks on the back.
   - Acc_Robe (Torso): 2174 tris, with a flared knee-length skirt.
   - Skin_LeftArm / Skin_RightArm (sleeves): 448 / 444 tris.
   - Acc_ClockRing: 1492 tris. Hand-modelled: gold bevelled rims, navy dial band, Roman numerals I to XII readable from behind, 8 gold rays, glowing cyan hands. It floats 0.5 studs behind the Torso back face, centred at head height.
   - Prop_Cane (right hand): 788 tris. Hand-modelled ebony and brass, gear crown, cyan orb.
   - Accessories total (hair + robe + ring): 6120 tris. All custom meshes including sleeves and cane: 7800 tris. Inside the 4k–8k budget.
4. Face decal (face.png + face_emit.png): HIS LEFT eye (viewer's right) is closed with a vertical scar, per his text. HIS RIGHT eye is open, glowing cyan, with a gear pupil. White brows, small smirk. NOTE: the sheet shows the opposite eyes. Last round matched the sheet; this round follows his text (it says "left closed" twice). Flipping is one mirror.
5. Back: the disc is gone. A new ring is built as above, and the coat back is painted from his back view: gold collar scroll, belt with pendant, gold hem and filigree.
6. No game files touched.

## Honest weak spots
- The gold trim on the coat front is a bit wobbly. It comes from the AI texture and isn't a ruler-straight trim like Infinity's.
- The back of the hair is a white mass with wedge locks. It reads, but it has less detail than his sheet.
- The cane hand reads as sleeve: I removed the messy skin streaks, so no hand is visible there.
- The robe and sleeves are cleaned AI meshes, not hand-bevelled boxes. Up close they look less "machined" than Infinity.

## Files
W=files/game/chronos-tds/hy21/
- prep.py: extract, map to R6, remesh, decimate, bake.
- build.py: assemble the rig, ring, cane and face.
- rend.py: renders.
- cfg_mv.json: all params.
- gen/mv_part2.npy: face-to-part labels.
- tex/*.png: baked flat textures.
- final.blend: the scene.
- p_*.blend: the prepped parts.
