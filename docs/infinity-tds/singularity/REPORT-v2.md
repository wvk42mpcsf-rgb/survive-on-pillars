# Infinity - Hollow Singularity v2 (task a2e6663a), Oct 21 2026 - NOTHING PUBLISHED
Builds on v1 (task 14e7fab3; its files untouched in w/). Work dir: w2/.

## Deliverables
- Preview clip v2 (final, Nguyen's 9:15 + 9:19 specs): infinity-singularity-preview-v2.mp4 (17.7 s, 720p, placeholder SFX, labelled Blender preview)
- Side-by-side v1 vs v2 (synced on the release; merge, pop, fire, impact): infinity-singularity-sidebyside.mp4
- Interim (before the 9:19 spec): infinity-singularity-preview-v2a-interim.mp4
- Hero stills: renders/singularity-charge-hero.jpg (the merge moment, framed like his ref: crimson right hand, azure left, purple centre),
  renders/singularity-fullcharge-hero.jpg (after the POP)
- Candidate: surviveonpillars-TEST-v389b-infinity-candidate.rbxl = live v381 (work381.rbxl, md5 46c63617) + Infinity only; md5 833d48aa

## Tests
- smoke_v389b: 1404 pass / 0 fail (smoke_v389b.log) (71 locked scripts byte-identical to v381; only Infinity files differ; scripts in the place == w2/code files)
- config tests 118/0 (was 91), server mock 46/0 (was 40), compile OK, VFX property check vs the Roblox API 87/0 (w2/tests/vfx_props.luau)

## What changed (v389 -> v389b)
Timing: orbs 0-2.5 s, pull-in 2.5-3.9, 0.1 s implosion, POP at 4.0 s = full charge (knockback 6->30 over the 4 s). Auto-fire 5.5 s.
Tap 0.25 s, interrupt 4 s, fire cooldown 18 s unchanged. Shot speed tap 75->88, full 150->175 (+17%).
Server: impact burst + white/purple Highlight first, knockback 0.06 s later; after a shot he drifts down (LinearVelocity, 7 studs/s,
ends on landing/hit) instead of dropping; SingularityFireCharge attribute -> Animate plays the recoil pose for full shots.
Client VFX: crimson/azure orbs with white-hot core, glow, bolt/spark crackles; lightning Beams hand->centre; purple seed -> POP
(flash, ring, shard burst); full orb: neon ring outline billboard, 2 precessing orbit rings, inner lightning, shard emitter, stray
arcs to the hands, slight shiver; caster-only violet screen tint while charging; release flash, thick ribbon trail + lingering
sparkles, caster-only recoil camera kick; impact dome + ground shockwave ring + standing ring + shard/lightning burst.
Textures (Tab-made PNGs, uploaded as Images, all Approved): w2/tex/*.png, ids in w2/ids389b.json (TX_*).
Animations: InChargeMerge3 (arms spread wide like the ref, stronger tremble), InReleaseFull (0.5-stud backward kick), InRelease2 (tap).
All Approved.

## Honest gaps
- Not opened in Studio / not played live: the client VFX are checked by compile + an API property check, not seen in-engine.
  The real look depends on Roblox bloom; particle sizes/rates may need a tune after a live test.
- The clip is Blender, not gameplay. Orbit rings in Blender don't precess (in-game they do).
- Arm jitter at max charge is the merge anim's tremble (whole merge), not max-only.
- SFX are placeholders (game's existing ids in-game; synth in the clip).
- Frames 0-79 / tap pre-fire / interrupt before 2.4 s held are from the first v2 render (2.4 s split); the 0.1 s timing difference is not visible.
