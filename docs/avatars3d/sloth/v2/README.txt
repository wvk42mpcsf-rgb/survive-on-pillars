SLOTH v2 (R6 fit) - made Oct 18, 2026
v1 files one folder up are untouched.

model.glb          the whole avatar, already split into the 6 R6 parts (Head, Torso, Left Arm, Right Arm, Left Leg, Right Leg), textures baked in
SlothR6-v2.fbx     same 6 parts in one FBX (textures embedded) - this is the one to bring into Studio (3D Importer)
SlothR6-v2.blend   Blender source
parts/*.obj + SlothR6v2_<Part>.png   each part on its own with its own 1024x1024 texture
parts/parts-info.json   per part: R6 box centre, real mesh extents, triangle count
concept-v2.png / back-concept.png   the pictures the 3D was made from (front, back)
back.png           straight-on back render of the 3D with the torso block (blue) and pillow (red) boxes
r6-overlay.png     the model over Nguyen's R6 dummy (red outlines), front / side / back
still.png, turntable.mp4   hero render + 6 s spin

Fit: torso exactly the 2x2x1 R6 torso block, arms 1 wide at the R6 shoulder line, legs 1x2 from the hip line down. Joints are flat planar cuts at the shoulders, hips and neck, with the cuts capped.
Head is bigger than the dummy's head on purpose (cute sloth head, about 2.6 x 2.1 studs) and sits right on the torso with no neck. Arms hang about 0.5 stud below the hip line because of the claws.
Each part's bounding box is centered on its R6 box centre (two tiny invisible pad triangles per part) so MeshParts land where the R6 Motor6Ds expect. The Head's box is padded down into the torso so its centre is at y=4.5.
Pillow: centered on the torso (offset 0.1% sideways, 0.2% vertically), about 2.0 x 1.9 studs, tilted, no strap. It's part of the Torso piece.
Triangles: Head ~18.9k, Torso ~15.3k, arms ~8k each, legs ~8-10k each (all under 20k).
