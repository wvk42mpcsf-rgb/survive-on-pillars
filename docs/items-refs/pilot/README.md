# Pilot: Sword + Banana Peel remake (render, not in game) — 18 Oct 2026
Route: concept picture (GPT Image 2.5, hand-painted game-asset prompt) -> Hunyuan3D v3 image-to-3D (textured, 100k faces) -> Blender 4.2: join, drop loose bits, orient by shape (PCA + guard detection), scale to studs, decimate, smooth-by-angle 50 deg, texture 4096 -> 1024 PNG.
Coordinates: Roblox Tool Handle space, 1 unit = 1 stud, +Y up, -Z forward (same as batch1). OBJ is exact; FBX has the texture embedded.

Sword.obj/.mtl/_tex.png/.fbx: 4000 tris, 1024x1024 texture, size X0.353 x Y3.902 x Z1.502 studs. Blade along +Y, edge along Z, grip centre at origin (grip ~0.88 studs long), guard at y~0.73. Tool.Grip identity (same as batch1). ONE MeshPart (MeshId + TextureID).
BananaPeel.obj/.mtl/_tex.png/.fbx: 3000 tris, 1024x1024 texture, size [1.301, 0.779, 1.3] studs, stands on flap tips at y=0, stem up, centred x=0 z=0.175 (same frame as batch1 BananaPeel -> its Tool.Grip CFrame.new(0,0.405,0.45) still applies). Placed copy: ScaleTo ~2.2 -> ~2.9 wide.
*_held.obj = the item already placed in the plain R6 hand (v326 shared hold), for renders only.
concept-*.png = the concept pictures (a = used; b = alternates not converted).
