SURVIVE ON PILLARS - blessing 3D avatars (made Oct 18, 2026, overnight)

Each folder: concept.png (the picture the 3D was made from), model.glb (textured 3D model), still.png (hero render), turntable.mp4 (6 s, 360 spin).
ALL-sheet.jpg = every blessing on one sheet. ALL-turntables.mp4 = all spins back to back.

How they were made: concept picture (blocky R6 proportions, original designs) -> image-to-3D (Hunyuan3D v3; Flash also has a Tripo v2.5 version as model-tripo-alt.glb) -> rendered in Blender.
Seraph = the existing in-game Seraph (R6 v9), re-rendered in the same lighting, not regenerated.
Not imported into the game. These are single meshes (~30-39 MB each, very dense) - they still need the R6 split below before they can go in.

HOW EACH GLB WOULD BE SPLIT FOR R6 (after designs are approved)
Same method as Seraph/Kangaroo: decimate (~70k), ONE continuous fit onto the R6 dummy (uniform xy, piecewise z: feet->0, hips->2, neck->4),
planar cuts at neck / shoulders / hips, cap the cuts, check signed volume per part, rebake each part to its own 1024 texture (Lab colour-match to the concept),
export exactly Head, Torso, Left Arm, Right Arm, Left Leg, Right Leg (no HumanoidRootPart box). Lower the head by (jaw - torso top) so there is no neck.
Per blessing notes:
- Kangaroo: big ears + floppy ear stay on Head; pouch + joey on Torso; tail is the hard part - keep it as a Torso piece and lift/shorten it so the tip doesn't drag on the floor between the legs.
- Flash: hair spikes on Head; scarf on Torso (cut just under the chin); bolt stripes run across the cuts so they need the per-part rebake to stay lined up.
- Tank: belly + mawashi + rope all Torso (hip cut under the mawashi); arm tape on the arms. Back tattoo from the old build is not on this mesh (image->3D only saw the front).
- Swimmer: shark hood + fin on Head; life ring sash on Torso; fins on the legs (feet are oversized, scale them to the leg box).
- Hot Potato: potato head + fuse = Head (fuse sticks up, fine); oven mitts on arms.
- Sloth: nightcap on Head; back pillow on Torso; claws on the arms.
- Phantom: cloak hem goes past the hips -> Seraph mid-skirt trick (hip cut inside the cloak so torso/leg scale stays even); shackles on the arms.
- Web Shooter: gauntlets on the arms; belt + rope on Torso.
- Builderman: hard hat on Head; tool belt on Torso (hammer handle crosses the hip cut - keep it with Torso).
- Keyboard Warrior: headset on Head; the keyboard on the back is a separate Torso accessory (it overhangs the shoulders).
- Phoenix: crest feathers on Head; folded wings = Torso accessory (like Seraph's wings).
- Judas: hood on Head; half cape + coin pouch + dagger on Torso.
- Berserker: horned helmet on Head; fur mantle on Torso; the back axe is a Torso accessory (it sticks above the head).
- Infinity: helmet = Head; shoulder pads go with the arms.
- Necromancer: bone crown/hood on Head; robe past the hips -> mid-skirt trick; the staff is in the right hand -> Right Arm (or a separate tool).
- Chronos: robe past the hips -> mid-skirt trick; gear pauldrons on the arms; clock emblem on Torso.
