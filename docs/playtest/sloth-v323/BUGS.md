# Sloth v323 playtest — bug list (Nguyen's clip, 57 s, phone)

Times are seconds into his recording. "Cause" = what I found in the game files.

1. **Leg bug walking off an edge** — 9.3–9.9 s (again 55.3–55.9 s). Stepping off the pillar, his legs splay out sideways in a half-pose (the fall anim crossfades in over 0.3 s, so a short drop only ever shows half of the "starfish": legs spread, arms still down), then he snaps back to walking on landing. Cause: fall anim = arms-up starfish with legs spread, 0.3 s blend, no landing blend.
2. **Hibernate doesn't lie down** — 17.7–23.4 s and 48.3–54.0 s. He reclines ~45–60° like a beach chair: head and shoulders propped up, legs sticking forward, never flat.
3. **See-through / ghost blue during Hibernate** — 17.8–23.6 s and 48.4–54.2 s. The whole body is washed out pale blue and looks transparent. Cause: the Hibernate effect puts a blue Highlight on him with 65% fill over the whole body (ServerScriptService.AbilityFX, kind "sloth"), which tints over his texture.
4. **Sprint never plays the run** — sprint on at 10.7 s, sprinting 11–16 s: still the walk cycle. Cause: the run only switches on above 14.7 studs/s of actual movement; on a phone thumbstick he's usually a bit under full push (e.g. 85% = 14.0), so it stays on walk. The sprint state (Sprinting attribute) is never read.
5. **Legs move, head/body stay frozen** — every walk (0–7, 11–16, 25–31, 33–40, 44–47 s). Legs swing up to 60° forward (high kicks) while the torso only moves ±3° and the head ±2°, so he looks like a stiff block on flailing legs. No head bob, no body bob, almost no arm swing.
6. **Walk turns frantic when sprinting** — 11–16 s. Instead of a run, the walk is sped up to 2.4x, so the little legs pump super fast (not lazy at all).
7. **Held item points in random directions** — 8.3 s (crossbow pointing at the ground while idle), 25.7 s (arm sticking out sideways), 34.7 s (sword held flat sideways at the hip), 36.3 s (bow horizontal at knee height), 37.7 s. The item hand follows the walk/idle arm swing instead of a steady hold.
8. **Item stays sticking up while asleep** — 18–23 s, 48–54 s. The crossbow/bow pokes straight up out of his hand while he's sleeping.
9. **Wake-up pops** — 54.0→54.3 s: lying to fully standing in one frame (the groggy wake gets cut instantly as soon as he touches the stick). Same at 23.4 s, less obvious.
10. **Zzz hangs around after waking** — 23.7 s and 54.3 s: the Zzz bubble is still floating over him ~0.5 s after he's up and walking (the blue outline too).
11. **No pillow under his head** — while asleep his head just floats, nothing under it.
12. **Landing has no weight** — 9.8 s, 56 s: no squash/settle when he lands, the walk just restarts.
13. **Thin pink line from the sky to his head** — visible 9.3–24 s and 48–54 s. Need to check what draws it (looks like another game system's marker, not the Sloth itself).
14. **Turning in place is stiff** — 7.3 s, 46–47 s: he rotates like a statue, no step or body turn.
15. **Feet still slip** a little on walk/sprint (expected, R6 legs can't bend; will keep it small without the high-kick legs).
