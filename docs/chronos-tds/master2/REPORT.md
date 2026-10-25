# Chronos HIGH-AURA overhaul (master2), Nguyen's 5:50 PM directive
Built by build2.py on top of the master layout (same colourway, R6 rig, 1.56-stud head, 5 components). render2.py renders it in Cycles: key light from the upper front-left, two rim lights, fill, ambient occlusion and cavity, compositor bloom, emissive cyan, gold slightly metallic. The rig rotates with the camera, so every view gets the same lighting.
Tris 16,040: C1 1464, C2 6004, C3 3206, C4 5366.
Clip check (BVH overlap on every object pair, cross-component): the only overlaps are pieces deliberately seated on their parent: plates, belt, skirt and collar on the torso; hair roots and beard on the head; skirt on the legs; staff in the fist.
The lineup was rendered from the build just before a 0.05-stud trim of the V-cross top. That tip is hidden under the beard, so the lineup looks the same.
Renders: renders/front.jpg 34.jpg side.jpg back.jpg turnaround.jpg lineup.jpg head-closeup.jpg. Per-component OBJs are in obj/.
