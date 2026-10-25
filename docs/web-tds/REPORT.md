# WEB SHOOTER - TDS-style avatar (overnight Oct 21, 2026, worker e3733321) - v388 CANDIDATE, NOT PUBLISHED

Hand-modelled bevelled R6 blocks in Blender (same method as the others), from his concept (files/game/avatars3d/web_shooter/concept.png).

## Files to look at
- renders/webshooter-vs-concept.jpg - concept vs front / 3/4 / back
- renders/webshooter-front.png, -q34.png, -back.png, -side.png, -face.png (hi-res)
- webshooter-tds-anims.mp4 - every animation in order with labels; webshooter-anim-sheet.jpg - key poses
- webshooter-tds.blend, export/ (fbx, tex_*.png, roblox-asset-ids.json)
- surviveonpillars-TEST-v388-candidate.rbxl - v387 + Web Shooter = THE LATEST STACKED CANDIDATE (all seven avatars). NOT published.

## The look
Messy brown hair, brown anime eyes, grin, bandage on his cheek; purple hoodie with hex-pattern side panels, lime trims, white drawstrings, a chest
strap with a lime buckle, a utility belt with four lime web-fluid canisters, a coiled web-rope on his back; hex-pattern sleeves; big black/lime
web-shooter gauntlets with a canister on the outside and a nozzle on the wrist; black gloves; black cargo pants, lime knee pads; purple sneakers with
white toes and soles.

## Animations (all unique to him)
- Idle - cocky stance, shoulder roll, taps the web-shooter on his wrist.  Idle - spins a web-line like a lasso overhead.  Idle - spider perch (drops low, one hand down, looks around).
- Walk - springy stride.  Run - parkour run, low with arms wide.  Jump - springs up firing a web skyward.  Fall - skydiver spread.  Land - spider landing.  Land-while-moving.
- WEB SHOT (his blessing): aims his wrist, thwip, arm snaps up as the line pulls him. Plays when his Web Swing succeeds - the server's AbilityFX
  puts its grapple whoosh (the only cast at that volume) on his root; the Animate only listens. The swing itself (GrapplingSystem) is untouched.
- Body copies (no arms) so held items never freeze him.

## v388 candidate (vs v387) - NOT PUBLISHED
- Adds ServerStorage.KitRigs["Web Shooter"] (hidden R6 boxes, same Humanoid/JumpHeight path as the other new kit rigs: speed, jump, Web Swing unchanged).
- Smoke test smoke_v388.luau: 270 pass / 0 fail (joints resolve, skins placed + facing front, 13 ids in, every Animate compiles, Web Swing trigger in and no
  other blessing's trigger, no other script changed vs v387, locked scripts byte-identical to v381, Infinity v385 / KW v386 / Flash v387 untouched).
- Asset ids (all Approved): model 78407727064012; textures Head 121447342707813, Torso 136852226257435, LeftArm 128437718934727, RightArm 109038082983320, LeftLeg 126696924460738, RightLeg 93751434756089; animations WsIdle 109609363472319, WsIdleLasso 117442280619035, WsIdlePerch 94611584512605, WsWalk 91429834618737, WsRun 88065847452684, WsJump 115492384658535, WsFall 133066905759087, WsLand 122778961476138, WsLandMove 115217507775291, WsWebShot 89853710562006, WsBodyWalk 121279984766130, WsBodyRun 76309229727187, WsBodyIdle 71202632701376.
- Tri counts: Head 2488, Torso 4400, LeftArm 1616, RightArm 1488, LeftLeg 1260, RightLeg 1260.

## Honest - what is still off vs the concept
- Hair is shorter spikes, not the concept's big swept fringe; his eyes have the same lashes as the others (reads a little soft for him).
- The gauntlet canister on his right arm is slightly less rounded than the left (mirroring lost one bevel).
- The rope is a neat coil on his back (concept: rope hanging at his hip).
- The Web Shot trigger listens for the grapple's sound on his root - correct per the server code, but only a live Play test proves it.
  Built in the last hour of the night: least polished of the set.
