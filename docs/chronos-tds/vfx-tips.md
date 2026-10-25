# VFX tips from Nguyen's TikTok (Oct 22, 2026) → Chronos Temporal Stasis

Source: https://www.tiktok.com/t/ZPLAD7nqp/ — "The Disney Secret to Juicy, Satisfying Animation" by qutsune (EgorV), 47 s, 60k views.
Files: vfx-tiktok/tiktok.mp4, tiktok.info.json, frames_01.jpg + frames_02.jpg (every 2 s), transcript.txt.

HONEST NOTE FIRST: this is NOT a Roblox tutorial. There are no particle settings, beam numbers or textures in it. It is a generic engine demo
(orange capsule throws a fireball at a purple capsule, "RULES OFF" vs "RULES ON") teaching five of Disney's 1930s animation principles for VFX.
Its whole point: "You think the difference is more particles and more glow. It's not the particles, it's not the shaders." The same fireball
reads 10x better when the MOTION follows the rules. Below: what each rule is, exactly how the video shows it, and how to apply it to
Temporal Stasis (35-stud time-freeze dial, cyan #00F0FF glow, hourglass, gold). Notes only — nothing in the game was touched.

## What the video shows, in order
1. ANTICIPATION (0:11) — "The hero leans back while the fire gathers, then throws." A wind-up BEFORE the effect: the caster pulls back, the energy gathers small at the hand, then releases. Shown with "WIND UP... GO!".
2. SQUASH & STRETCH (0:17) — "The fireball stretches in flight and the enemy squashes on the hit." The projectile is a long ellipse while moving fast, and the target compresses (squash) the frame it is hit.
3. FOLLOW-THROUGH (0:25) — "The hero's body settles after the throw. The trail lags behind and the burst flies on." Nothing stops dead: the caster's body keeps moving a bit after release, the trail arrives late, and pieces of the burst keep flying outward after the main hit.
4. TIMING / HIT-STOP (0:32) — "Freeze the game for a few frames on the hit." The demo shows "HOLD... 4 FRAMES!": on impact the whole scene pauses ~4 frames (~0.07–0.13 s), then resumes. This is the one it calls the make-or-break step: "none of this lands unless you nail timing."
5. ARCS (0:38) — "Nothing flies straight, not the sparks, not the damage numbers." Every moving thing (sparks, debris, floating damage numbers) travels on a curve, never a straight line.
Closing line: "90 years old, still works."

## How each one applies to Temporal Stasis
Current v2 spec (from Nguyen 11:15 PM): 0.6 s levitate 6 studs + snap, cyan ring with invert flash, desaturate −0.8, hourglass GUI "CHRONOS HAS FROZEN TIME" draining 4.5 s, tick/hum/shatter SFX, global freeze 4.5 s, 25 s cooldown, Chronos keeps moving.

### 1. Anticipation → the 0.6 s levitate IS the wind-up; make it gather, not just rise
- Rising 6 studs is the "lean back". Add a GATHER on top: during the levitate the cyan orb in the staff cage shrinks a little then brightens (ParticleEmitter on the orb with Size going 0.6 → 0.3 over the rise, Rate up, LightEmission 1), the hourglass on his back starts the hum, and a thin cyan ring (Beam/ cylinder) DRAWS INWARD from ~12 studs to the staff (an "inhale"). Small → big reads far stronger than just big.
- Pacing: ease the rise with Enum.EasingStyle.Quad Out (fast up, hangs at the top), then a short hold (~0.1 s) at the top before the snap. The hold is the "then throws" beat.
- Rule of thumb from the video: the viewer must see "something is about to happen" before it happens. The 0.6 s is enough; don't shorten it.

### 2. Squash & stretch → the ring and the frozen things
- The 35-stud ring should not just scale up at one speed. Stretch: scale it from 0 to ~38 studs in 0.12 s (overshoot), then settle back to 35 in ~0.08 s (Back/Elastic easing on a TweenService tween of the ring's Size). The overshoot + settle is squash & stretch for a shockwave.
- Stretch the ring vertically too: start it as a tall thin cylinder (e.g. 2 studs tall) that flattens to a thin disc (0.3 studs) as it expands — "stretched in flight, squashed on arrival".
- Frozen players/pillars: the frame they freeze, give them a tiny squash (scale 1.0 → 0.95 vertical → 1.0 over ~0.1 s) via a quick tween on the character's scale or a HumanoidDescription-less trick: tween a short vertical "compress" on an Attachment-driven highlight. If scaling characters is risky, do the squash on the VISUAL instead: a cyan Highlight (FillTransparency 1 → 0.6 → 0.85) and the "invert" ColorCorrection flash timed to the ring reaching them.

### 3. Follow-through → nothing stops dead
- After the snap: Chronos's body settles (a small 0.2 s dip at the knees in the snap animation after he lands — in the custom "Temporal Stasis snap" anim, not in code).
- The ring's trail lags: a second, fainter ring (Transparency 0.6, a Beam-width trail or a Trail on 8 attachments spaced around the ring) follows ~0.15 s behind the main ring.
- The burst keeps flying: when the ring hits 35 studs, spawn 30–60 small cyan shard particles (ParticleEmitter: Speed 20–40, Lifetime 0.4–0.8, Drag 4, Acceleration (0,−15,0), SpreadAngle 360, Size curve 0.4 → 0, LightEmission 1, Texture a simple diamond/shard) that CONTINUE outward past the ring edge. Hourglass shards at the end of the freeze (the "shatter" SFX moment) do the same.
- Desaturate −0.8 should ramp in over ~0.2 s AFTER the ring passes, not pop to −0.8 on frame 1 — the world "catches up" to the freeze.

### 4. Timing / hit-stop → the freeze snap needs a hit-stop of its own
- The video's "freeze the game for 4 frames" is almost literally the ability — but even a time-freeze ability needs a MICRO hit-stop at the snap: when Chronos snaps/lands, hold the ring at its max for ~0.08 s with the invert flash at full white-cyan, THEN start the 4.5 s freeze and the hourglass drain. Also a tiny hit-stop on the shatter at the end (hold 2–3 frames, then everything resumes with a slight 0.1 s "lurch").
- Local-only, cheap version: on the casting client, briefly set the camera FOV from 70 → 66 → 70 over 0.15 s (punch-in) and a 0.1 s CameraShake-style 0.3-stud offset at the snap. Never pause the actual server (the freeze already handles gameplay).
- Sync: tick SFX on the gather, the loudest transient (hum peak / snap) exactly on the hit-stop frame, hourglass drain starts the frame the hold ends.

### 5. Arcs → sparks, shards, GUI, everything curved
- Shard particles: give them Acceleration (0, −15, 0) + Drag so they arc down, never fly straight. Rotation/RotSpeed so they tumble.
- Chronos's own staff motion in the snap anim: the orb should swing in an arc (raise overhead, sweep down), not a straight jab.
- The hourglass GUI: slide it in on a curve (TweenService with Enum.EasingStyle.Back / Elastic, slight rotation −6° → 0°), and let the sand drain with a gentle wobble, not a flat linear bar. The "CHRONOS HAS FROZEN TIME" text can scale 1.2 → 1.0 with Back Out easing (an arc in size).
- Damage/"FROZEN" numbers or labels above frozen players: float up on a small sideways arc (BillboardGui tween with an x offset that eases in/out).

## Priority if only three things get done
1. Hit-stop at the snap (0.08 s hold + invert flash peak + loudest SFX on the same frame) — the video calls this the step that makes everything else land.
2. Ring overshoot + settle (38 → 35, Back easing) with a lagging second ring.
3. Shards that keep flying past the ring edge on arcs (Drag + gravity), both at the snap and at the shatter.

## Roblox objects this maps to (so whoever codes it knows where to look)
TweenService (ring size, GUI, FOV), ParticleEmitter (orb gather, shards: Size/Transparency NumberSequence, Speed, Drag, Acceleration, LightEmission, RotSpeed), Beam or Trail (lagging ring/trail), ColorCorrectionEffect (desaturate −0.8 ramp, invert flash via Contrast/Brightness), Highlight (frozen targets), Sound (tick/hum/shatter timing), the custom "snap" Animation (anticipation lean, settle, staff arc). All existing v2 objects; none of this adds new systems.
