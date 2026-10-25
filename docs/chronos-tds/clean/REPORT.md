# CHRONOS round 3: clean TDS build (Oct 21, 2026, task fb1c63f1)
Spec: Nguyen's 4:41 PM rejection list (via Poke). 100% procedural: build.py writes chronos-clean.blend + tris.json. render.py = Cycles CPU, ortho, flat world + soft sun, Standard view, grey bg composited.
No AI texture anywhere. Flat materials: ivory #F8F9FA, gold #D4AF37, navy #1B263B, hair/beard #FFFFFF, cyan #00F0FF emissive.
Face = face.png, 1024 RGBA vector drawing (PIL, 4x supersampled), projected on the head front in the shader. His RIGHT eye = cyan with a gear pupil, his LEFT = closed line + red stitched scar, smirk, white brows.
Hair: cap + 8 faceted 4-sided spikes (base perpendicular to the spike axis, so no paper blades) + sideburns. Beard: 4 wedges (2 jaw, 2 chin) + 2 moustache wedges.
Halo: gold torus rims + navy band + Roman numerals on both faces (readable front and back) + cyan hands on both faces, at y=1.06 (0.5 studs behind the torso back), centre z 4.25.
Robe: yoke + pauldrons (gap 0.06-0.1 over the arms), navy vest panel with gold piping + buttons, belt, diagonal sash with gem clasp, flared skirt panels open at the front with gold hem/edges, back hourglass emblem. Hourglass + pocket watch on the hips. Staff: ebony shaft, brass rings, faceted cyan icosphere orb in a brass cup with 4 prongs, in front of the right hand.
Tris: {'Torso': 3332, 'Right Arm': 844, 'Right Leg': 312, 'Left Arm': 844, 'Left Leg': 312, 'Head': 1144, 'Halo': 2324, 'Staff': 464, 'TOTAL': 9576}
Renders: renders/chronos-front.jpg, -side.jpg (his left), -back.jpg, chronos-vs-infinity.jpg (same ortho camera, same scale).
Removed after the first front milestone: a standing collar (read as a gold shelf behind the head from the side/back).
Known weak spots: side view is flat (R6 arm covers it), the white sideburn block reads boxy from the side, the front hair reads a bit crown-like, the staff sits in front of the hand (no fingers on R6).
Not done: rig/Studio/export. The 2.1-geometry hybrid is on hold per Tab root.
