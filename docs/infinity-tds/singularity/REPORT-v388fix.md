# Infinity "Hollow Singularity" v388fix (task ad6b7f13), Oct 21 2026. NOTHING PUBLISHED
Base: live SOP Test v387 (files/game/surviveonpillars-TEST.rbxl, md5 833d48aa). Work dir: singularity/w3/.

## Deliverables
- Candidate: singularity/surviveonpillars-TEST-v388fix-candidate.rbxl (md5 5b3c45b8). It equals v387 except ONE script's Source:
  StarterPlayerScripts.InfinitySingularity (the client VFX). The config, the server script and every other instance are unchanged.
  Builder: w3/apply_v388fix.luau (it refuses to run unless the base script == w2/code, i.e. v387).
- In-game clip of CURRENT v387 (real Roblox client, alt SOP_Tester8): singularity/ingame-test2.mp4 (31.5 s, 1280x720, zoomed 3/4 side).
  A) full 4 s charge, pop, fire, impact on bot Mrpabio33 on the next pillar (dome, then he's launched). B) the same at 0.35x.
  C) a longer-range hit (the kill feed says "YOU KNOCKED ... OFF"). Raw recording: w3/rec_v387_inf2.mp4. Still: ingame/still-impact-v387.jpg
- Before/after proof: renders/v388fix-before-after.jpg. BEFORE = real client frames (v387); AFTER = drawn from the new settings with a
  simple compositor (additive/alpha blend like Roblox's LightEmission), NOT seen in Roblox.

## Tests (all on the final candidate)
- smoke_v388fix.log: 1412 pass / 0 fail vs exact v381 (71 locked scripts byte-identical: RoundSystem, WaterDeath, WaterImmune, WaterFX,
  Shop, DataSaveCore, DataManager, Battle Pass, purchase/data code). Scripts in the place == w3/code files. +8 new v388fix checks.
- Full tree diff vs v387 (w3/fulldiff_v387_vs_cand.log): 11613 = 11613 instances, 1 Source change (the Infinity client), plus 31 UniqueId
  values on the lune-made Infinity rig objects (lune re-mints those on save; it's metadata, same as the v389b build).
- Config 118/0, server mock 46/0 (server/config unchanged), compile OK, VFX property check vs the Roblox API 124/0 (was 87).

## What changed (client looks only; no gameplay numbers)
1. Trail. Cause of the flat white triangle: the Trails had NO Texture (so a solid quad), the colour at the wide head was near-white (LIGHT
   225,200,255) plus a pure-white core streak, Brightness 3 with LightEmission 1 clipped it to white, and WidthScale went straight 1->0
   (a triangle). Now: 3 textured ribbons (new Tab-made ribbon image TX_ribbon388b = 133839072790016, uploaded as an Image, Approved),
   saturated violet colours, Brightness 1.2-1.4, LightEmission 0.15/0.5/1 (SOP's bright daylight washes a fully additive purple out to
   pink-white), WidthScale 1 -> 0.7 -> 0.3, transparency 0 -> 0.35 -> 1, plus a glowing particle wake. Tap shots get the same treatment in
   crimson/azure. (An earlier ribbon upload, TX_ribbon388 = 71408022721471, is unused.)
2. Pop. The full-charge flash was a SOLID 2.6 -> 6 stud ball, with the orb overshooting 35 % and a halo at Brightness 3. Now a 1.2 -> 3.2 stud
   flash that starts 60 % see-through and is gone in 0.08 s, the expanding ring billboard (2 -> 10 studs, 0.22 s) and a new flat ring
   carry the beat, and the overshoot is 15 %. The release flash (also a solid 3 -> 7.2 stud ball, visible in the clip) is now 1.4 -> 3.5 studs,
   55 % see-through, 0.1 s, plus a ring.
3. Orbs. Hand orbs grow to 1.9 studs (was 1.3), the purple orb is 2.8 studs (was 2). Every orb gets a see-through neon corona (1.45x), a
   Highlight rim in its light colour (reads with no bloom), a halo at Brightness 1.4 instead of 3 (3 clipped the colour to white), and
   PointLights at 4 brightness / 12 range. Perf: +1 part and +1 Highlight per orb (at most ~4 Highlights per Infinity; Roblox's cap is 31).
4. Impact dome (new finding in the real client): the ForceField-only sphere was a faint shimmer at range. Now a neon violet shell that
   starts 45 % see-through and fades as it grows, with the ForceField skin inside; the impact core flash is see-through too.
5. Q focus: the client uses a plain UserInputService.InputBegan (Q / ButtonY, skipped only when gameProcessed, e.g. typing in chat). Nothing
   in it needs focus. The click on the test box was because Xvfb has no window manager, so Sober's window has no keyboard focus until it
   is clicked. That's the harness, not the game.

## Pre-existing bug, not touched: ItemSystem.ProjectileFX:79 "Argument 1 missing or nil"
`assets:FindFirstChild(d.proj.visual)`: SwapBlaster and FreezeRay have a `proj` table (ball = ...) but no `proj.visual`, so FindFirstChild(nil)
throws. makeVisual aborts, so those two items' projectiles get no visual or trail on clients. Fix (separate task): guard with
`d.proj.visual and assets:FindFirstChild(d.proj.visual)`; fallback() already draws ball projectiles.

## Honest gaps
- The fixed version has NOT been run in Roblox. Filming it needs a place the real client can join; the only one is SOP Test (publishing
  needs Nguyen's OK). An alt-owned test place would need a new experience (Studio or a web create flow), a new key, a datastore grant for
  Infinity in a fresh universe, and animations owned by Nguyen's account don't play in another owner's place. I skipped that per the brief.
- The "after" pictures are drawn by my own compositor from the new numbers. Over SOP's saturated red/magenta pillars the violet body of
  the ribbon has low contrast, so in my drawing the ribbon reads thinner than the old white band. It needs one in-game look after publish
  (widths/brightness are one-line tweaks).
- At 2-3 s into the charge on v387 the hand orbs were barely visible in the side view (that was the size issue); the fix is untested.
