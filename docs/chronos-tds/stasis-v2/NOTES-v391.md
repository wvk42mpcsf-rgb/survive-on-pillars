# Chronos — Temporal Stasis v2 (v391 candidate)
Tab, Oct 22 2026. Built to Nguyen's spec from Oct 21, 11:15 PM. Nothing was published; the live game is still v389 (private).

## Files
- `stasis-v2/surviveonpillars-TEST-v391-stasis.rbxl`: the candidate (v390 Chronos candidate + Stasis v2). Open it in Studio to try it.
- `stasis-v2/clip.mp4`: about 9 s. This is a mock-up rendered in Blender, not a capture from the game (see "Not done"). It shows the effect timing, the ring, the grey world with Chronos in colour, the hourglass and banner, the frozen fighters and the shatter, with the real sounds.
- `stasis-v2/w/code/`: the three new scripts.
  - `ReplicatedStorage.TemporalStasisConfig`
  - `ServerScriptService.TemporalStasisServer`
  - `StarterPlayerScripts.TemporalStasis`
- `stasis-v2/w/apply_v391.luau`: builds the candidate from v390. `stasis-v2/w/run_all_tests.sh` rebuilds it and then runs every test.
- `stasis-v2/w/tests/`: the tests. `engine_v391.out.txt` is the output of the engine run.
- `stasis-v2/w/ids391.json`: the new assets. All are Approved and granted to SOP Test. Images were uploaded as Images.
  - The ChSnap animation.
  - Hourglass art: frame, top sand, bottom sand.
  - Ring, vignette and spark images.
  - Snap, muffled-tick and loud-shatter sounds.

## What changed (6 scripts; originals kept, disabled, in ServerStorage.SOPv391_Removed)
1. TemporalStasisConfig, TemporalStasisServer and the client TemporalStasis are replaced with the v2 versions.
2. KitAbilities: only the Chronos row changed. Cooldown is 25 s, and the description reads "Rise and snap your fingers: time freezes for everyone else for 4.5 s while you keep moving."
3. ItemSystem.ProjectileFX gets one added line (`ProjectileFX._live = live`) so the client can hold flying projectiles in place.
4. KitRigs.Chronos.Animate: the windup plays the new ChSnap animation (right hand up, snap at 0.6 s) instead of the pocket-watch cast. The old Release animation no longer plays on the snap.

These stay byte-identical: all 71 locked scripts, the gamepass scripts, the other blessings' numbers, every rig and mesh, and player data.

## How it plays
- Press Q. Chronos rises 6 studs over 0.6 s while a muffled tick plays and cyan sparks lift off him. His right hand comes up and snaps.
- **The snap**
  - A negative flash (negative contrast), a blur, a white flash and a red/cyan colour split.
  - A neon cyan #00F0FF ring sweeps out to 520 studs, with a second ring along the water line.
  - A ForceField-style dome flashes out to 260 studs.
- **For 4.5 s, everyone else is frozen**
  - Players, bots and the Tank. Shields don't stop it.
  - Their HumanoidRootPart is anchored and held in place every frame, and their animations are paused with AdjustSpeed(0). They can't use blessings or items.
  - Projectiles stop in mid-air, on the server and on every screen. Chronos's own shots keep flying.
  - The sudden-death pillar shake is held.
  - Particles and water waves stop.
- **The world goes grey (saturation −0.8)**
  - Chronos stays in full colour, plus a cyan outline, a light and an aura.
  - Game sound is muted under a bass hum. The golden hourglass drains over 4.5 s under the FredokaOne banner "CHRONOS HAS FROZEN TIME".
- **Chronos keeps moving and attacking the whole time.**
- **At 4.5 s**
  - A loud glass shatter, screen shards and cracks, and glass bursting off every frozen fighter.
  - Colour and sound come back and everything resumes.
  - Hits that landed on frozen fighters during the freeze are stored and all land on release, credited to Chronos.
- **Clean unfreeze:** everyone is released at once if Chronos dies, leaves, is removed or changes blessing, or the round ends or freezes. A watchdog on the server and a safety timer on each screen also make sure nobody stays stuck.
- **Water:** frozen players never drown. If the rising water reaches someone who is frozen, their frozen body is lifted to stay 3 studs above the kill line.
- **Cooldown** is 25 s, counted from the snap.

## Tests (all passing)
- **Config:** 26/0.
- **Server mock:** 71/0.
- **Client mock:** 56/0. This runs the real client script against a mock Roblox, through windup → freeze → thaw → restore, from both Chronos's screen and a frozen player's screen. It covers the safety timeout, round-over and a cancelled cast.
- **Smoke:** 1902/0. This checks the 71 locked scripts against the v389 backup, the gamepass scripts, the other blessings, the rigs, the ProjectileFX change (+1 line only), and that only the expected scripts changed.
- **Engine:** 15/0. The real v391 server code ran inside a real Roblox server: a throwaway Open Cloud Luau-execution session on SOP Test, nothing published. It drove dummies:
  - anchoring and holding in place;
  - pausing and restoring real AnimationTracks;
  - catching a real knockback and applying it on release;
  - lifting a frozen body above a rising kill line;
  - re-anchoring;
  - release at the right time;
  - instant release when the caster is removed.

## Not done / honest limits
- **No real-client run.** A client run needs a published place, and publishing is off-limits tonight. The clip is an offline Blender mock-up built on the same numbers, not footage from the game.
- **Engine-test gaps.** Luau-execution servers run no physics and don't share `_G` with the game's scripts. Bodies falling after release, Humanoid.Died, and the projectile hold could only be checked in the mocks.
- **The water keeps rising during the freeze.** RoundSystem is locked and has no pause hook. Frozen bodies are lifted above the water so nobody drowns.
- **Chronos's colour is a trick.** Roblox can't exclude one model from a ColorCorrection, so a copy of Chronos is drawn in a ViewportFrame, where GUI sits above the colour correction.
  - The copy is flatter lit than the real character.
  - It hides when a wall blocks the view.
- **The invert and chromatic aberration are approximations.** Roblox has no real invert or chromatic aberration effect. They are faked with a negative-contrast ColorCorrection and red/cyan vignettes pulled apart.
- **Not frozen:**
  - Projectiles from other blessings (for example the Infinity singularity).
  - Fuses on placed items.
  - Particles created during the freeze.
- **Dropped from v1:** the "cast is interrupted if you get hit" rule, because the spec doesn't mention it.
- **New Tripo rig:** ChSnap is keyed to the standard R6 joints (Root, Neck, shoulders, hips), so it will play on the new rig. The new rig needs this Animate script, or the same Cast id (ChSnap) and the StasisFire edits.
