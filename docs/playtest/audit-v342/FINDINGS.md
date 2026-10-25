# SOP Test audit v342 — Seraph + Kangaroo (real Roblox client, alt SOP_Tester8, v341 live)
Worker 266186a6, 2026-10-19 12:00–12:27Z. Fresh sessions a1 (11:58–12:11Z) and a2 (12:12–12:21Z), recorded at 30 fps
(play_and_record_fps.sh) instead of the usual 10 fps. All frames below are real-client unless marked RENDER.

## Kangaroo "laggy" — verdict: the recording + this box, not her animations
- Every clip Nguyen has seen was captured at 10 fps (play_and_record.sh: x11grab -framerate 10): kangaroo-v334 highlights 10/1 fps
  (369 of 413 frames unique), overnight/s11-v335-kangaroo 10/1 fps. A hop cycle (1 s) is only 10 pictures -> reads as stutter.
- Measured the real client's own frame rate (mpdecimate on the 30 fps capture, unique frames per second, same session a2):
  Kangaroo idle 20, Kangaroo hop-walk 22, sprint ~30; Seraph idle 19, jump 19, flight 26. Same for both blessings ->
  this GPU-less box renders ~20-25 fps for everyone; nothing Kangaroo-specific.
- Her anims (template a405c0ed kanga_baked.json): 30 keys/s, Linear easing (build_ks_kanga.luau l.45), loops tied to real
  speed (Animate l.391/393: speed/18 walk, speed/24.75 run). No stepped keys, no low key counts.
- Side by side: audit-v342/kangaroo-10fps-vs-30fps-real-client.mp4 (left = how the old clips were recorded, right = 30 fps).
- => no change to Kangaroo.

## Seraph — problems found (most visible first)
1. FLIGHT POSE: flying forward she stays bolt upright, legs dangling, like standing on an invisible lift (a2 12:16 flight shot
   a11-flying-forward-upright.jpg; also seraph-v338/v338-check-05). Her FlyForward anim is a superman dive (torso -64 deg,
   arm reaching forward) but never shows. CODE CAUSE: Seraph Animate v325 "body layer" (IdleBody/WalkBody/RunBody,
   Action2 priority, keys torso/head/wings/halo; KitRigs.Seraph.Animate l.725-830) starts whenever an item hold anim
   (sword/hammer/bow/sling/spear/box = FREEZERS) is playing — it never checks the Flying attribute, so while she holds a
   sword it outranks Flight's FlyIdle/FlyForward (Action) and pins her torso upright.
2. LOWER BACK reads as a white thong: from behind, the tunic's white V back panel (gold edged) sits between bare-looking tan
   thighs (a09, zoom a10). In the picture we built her from (back-nw2.png) the skirt covers the thighs; the split left
   only the centre panel. RENDER: audit-v342/r-before-back-hips-RENDER.png.
3. DARK STREAK / FLAT SHEET beside both arms: the torso's flat side caps (v338 hole fill at x=+-0.995, arm-shaped, painted
   dark brown) show between arm and wing and whenever an arm swings or is raised (a06 front, jagged sheet under her raised
   right arm; seraph-v338/v338-check-02 dark strip behind her left arm). RENDER isolating the torso confirms: p-before-*.
4. HALO floats detached: centre 1.32 above the head joint, ~0.4 stud gap over the hair, plus anim bob up to +0.26 (a09).
5. BLESSINGS CARD says "Glide 15s" (a01) — but Q is unlimited flight (Flight Config.Inputs ToggleKey Q, no time limit;
   KitAbilityUI l.433-434 routes Seraph's Q to Flight). Card reads KitAbilities.Seraph (name Glide, cooldown 15).
6. TAKE-OFF FLASH: on Q the Flight asset's "DiagonalLines" screen effect covers the whole screen white/dark blue for
   2-3 frames (a07-takeoff-10fps-sheet-screen-flash.jpg, a08) — v336 z03 too. It is the flight asset's own toggle VFX (Flight.lua l.124/421); on this
   software renderer it is a solid band. Maybe intended (speed-lines swipe); not changed.
7. Minor/OK: wings cover most of her from the default behind-camera (by design, big angel wings); hair a bit lumpy;
   face fine; no T-pose seen in game; landing fine. Green puff on her back = item-give VFX (known).


## Status after fixes (worker 266186a6, 13:10Z)
v342 published 12:46:29Z (private). Real client on v342 (fresh server, session a3, 30 fps):
- Flight holding an item: FIXED. Holding a bow, Q + W, she pitches into the forward dive (b04-AFTER-flight-holding-bow-dives-forward.jpg, clip after-v342-flight-holding-bow-real-client-30fps.mp4). Hover (FlyIdle) is upright by design.
- Blessings card: FIXED, reads "Flight (Q)" with no cooldown chip on PC (b01-AFTER-blessings-card-Flight-Q.jpg).
- Halo: lowered 0.12 (b06-AFTER-v342-closeup-front-halo.jpg).
- Lower back: NOT fixed by v342. Lavender thighs were not enough: the white V back panel with its gold edge plus gold-brown leg tops still read as briefs (b03, b05). v343 repaints the whole torso below the belt and the thighs above the knee guards one shaded tunic white, so it reads as a skirt (render: files/game/seraph/seraph-v341-v342-v343-lowerbody-RENDER.jpg, rows v341 / v342 / v343, back / hips-walking / front).

v343 published 13:12Z (private). Real client on v343 (session a4): gold "briefs" outline and gold-brown leg tops gone; from behind the hips read as a white skirt/shorts under the wings (c01, c02, c04; side-by-side c03-back-lowerbody-v342-vs-v343-real-client.jpg). Still visible at 3x zoom: the torso mesh's own cut makes a slightly brighter white shorts-shaped patch between the thighs (geometry, not paint). Flight holding a sword still dives forward on v343 (c05, after-v343-flight-holding-sword-real-client-30fps.mp4).
