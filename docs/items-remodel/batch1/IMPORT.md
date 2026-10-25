# Batch 1 item remodels (PREVIEW, not imported)
Picture: batch1-before-after.jpg (render, not in game).
Files per item: <Item>.obj (+.mtl) and <Item>.fbx, one mesh per color (each becomes one MeshPart). batch1.json = per-part color, bbox centre/size in studs (Handle space), Tool.Grip, notes.

Coordinates: Roblox Tool Handle space, 1 unit = 1 stud, +Y up, -Z forward. OBJ is exact. FBX was exported with axis -Z forward / Y up, scale 1; if the 3D Importer brings it in 100x small/large, use the OBJ.
Suggested Tool layout (same pattern the game uses now): invisible 0.8 Handle at the origin, MeshParts welded to it at the bbox centres in batch1.json, Massless, CanCollide off.

| Item | Old | New | Parts | Tool.Grip |
|---|---|---|---|---|
| Sword | 6.3 | [0.34, 3.91, 1.44] | 15 parts → 3 | CFrame.new(0, 0, 0) |
| Launch Pad | 5.0 | [1.42, 0.42, 1.42] | 9 parts → 4 | CFrame.new(0, 0.12, 0.8) |
| Turbo Soda | 3.1 | [0.66, 0.97, 0.64] | 10 parts → 4 | CFrame.new(0, 0, 0) |
| Banana Peel | 3.3 | [1.31, 0.75, 1.15] | 9 parts → 3 | CFrame.new(0, 0.405, 0.45) |
| Longbow | 5.9 | [0.9, 4.1, 0.32] | 15 parts → 4 | CFrame.new(0, 0, 0) |

Notes:
- Sword: Old hidden part Sword_blade_C4D0E2 (transparency 1) should be deleted, not hidden.
- BananaPeel: Model stands on its flap tips at Handle y=0 (stem up). Placed copy is unscaled today; suggested ScaleTo(2.0) for kind=="banana" -> ~2.6 wide (trigger radius 2.0).
- LaunchPad: Model sits on Handle y=0 with the arrow pointing -Z, so a placed pad lies flat facing the look direction. Placed copy is unscaled today (ItemHandler buildPlaced); suggested ScaleTo(2.4) for kind=="pad" -> 3.4 wide (= trigger radius 1.7) and top at ~0.94 (PadArrow chevrons sit at 0.9).
- Longbow: LeftHold item: keep Handle + HoldRoot + HandleHold weld as today, geometry is in the same Handle frame as the old bow (grip wrap at 0,0,0.16). Keep an invisible Longbow_string part (0.05 x 3.6 x 0.05) at (-0.64, 0, 0.16) with its Nock (center) and StringTipA/B (+-1.8 on Y) attachments for the draw/string effect.
- Turbo Soda: Grip identity, can sits just in front of the fist (centre 0,0.05,-0.32).
- Hold check (v326 shared idle, frame 0): 0 vertices of any new item inside the torso, legs or head boxes; Longbow (own LBowIdle pose) 0 inside the left leg (old one reached the floor).
