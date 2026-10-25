# SOP blessing audit (nextpass, Oct 23 2026, live v432)

How I read this: from the live v432 scripts (KitAbilities, KitAbilityHandler, AbilityFX, each blessing's own server script), the changelog and the
earlier real-client clips. "Avatar" = a custom 3D body in ServerStorage.KitRigs. No custom body = the old armor-overlay look (KitAvatarDefs).
I didn't build or change any models (the group chat is redoing them).

| # | Blessing | Rarity | Ability in game (button) | Works? | VFX quality | Avatar |
|---|---|---|---|---|---|---|
| 1 | Kangaroo | Common | Super Jump (Q, 10 s): 175 up | yes | ok: ground ring, dust, trail, landing puff | custom 3D (KitRigs) |
| 2 | Flash | Common | Dash (Q, 9 s): +60 speed for 3 s | yes | **weak placeholder**: one spark puff + a plain trail. Just a speed number, no lightning, no anim | none (overlay) |
| 3 | Tank | Common | Belly Flop (hold to aim, 16 s) | yes | good: gas cloud, boom, rings, aim arc | custom 3D |
| 4 | Swimmer | Rare | Water Dash (in water, 14 s) + passive 5 s water meter | yes (v429-v432) | good: corkscrew, geyser, flip | custom 3D (headband fix in my Step 1) |
| 5 | Hot Potato | Rare | Bomb Pass (16 s, 15-stud throw, 8 s fuse) | yes | good | custom 3D |
| 6 | Sloth | Rare | Hibernate (25 s): immune 6 s, can't move | yes | ok: Zzz, pillow, faint tint | custom 3D |
| 7 | Phantom | Epic | Phase (18 s): invisible 3 s | yes | weak-ish: one smoke puff | custom 3D |
| 8 | Web Shooter | Epic | Web Swing (4 s): click a surface within 160, swing to it | yes (client swing) | **weak**: a whoosh sound + the grapple rope only, no web VFX/anim | none (overlay) |
| 9 | Builderman | Epic | Fortify (20 s): shield 4 s | yes | **weak placeholder**: blue highlight + spark puff. Nothing "builder" about it | none (overlay) |
| 10 | Keyboard Warrior | Legendary | **no button**: passive air-walk on keycaps when falling | passive works | good keycap field | none (overlay) |
| 11 | Phoenix | Legendary | **no button**: passive once-per-round revive (teleport to last ground + 130 up) | passive works | **weak**: a 0.6 s light + one fire puff | none (overlay, feather wings) |
| 12 | Judas | Legendary | Betrayal (14 s): teleport behind a player within **60 studs** | works but **rarely fires**: pillars are ~88 apart, so the next pillar is out of range | **weak**: two smoke puffs | none (overlay, bat wings) |
| 13 | Berserker | Mythical | Rage (18 s): roar, leap to enemy within 95, slam, rage 4 s | yes (v427 fixes) | good | custom 3D |
| 14 | Infinity | Mythical | Hollow Singularity (18 s, hold/charge/fire) | yes | good | custom 3D |
| 15 | Necromancer | Mythical | Raise Dead (20 s, charges): skeleton follows you, chases enemies within 35, knocks at 5 | works, but skeletons walk, so they can't cross the gaps between pillars. They mostly fight on your own pillar | weak: a smoke puff + ring | none (overlay) |
| 16 | Seraph | Celestial | Glide (15 s) + her own flying system (wings, trails, Y/space flight) | yes | good (flight VFX, wing flap) | custom 3D |
| 17 | Chronos | Celestial | Temporal Stasis (25 s): 7 s global freeze | yes | good (sky hourglass) | custom 3D |

## No ability, or only a weak placeholder
- No button at all: Phoenix (passive revive only) and Keyboard Warrior (passive air-walk only).
- Weak placeholder: Flash (plain speed), Builderman (plain shield), Judas (60-stud range, so it rarely fires; two smoke puffs), Web Shooter (works, but bare VFX),
  Necromancer (works, but the skeletons can't cross gaps).
- Done, nothing needed: Seraph (glide + full flight), Kangaroo, Tank, Swimmer, Hot Potato, Sloth, Berserker, Infinity, Chronos. Phantom works too, but its VFX is thin.

## Plan (one at a time, each one finished before the next)
1. Phoenix: new button ability + a better revive (below).
2. Judas: range that reaches the next pillar, a backstab, betrayal VFX.
3. Then Necromancer, Flash, Web Shooter, Builderman, Keyboard Warrior, in that order, as time allows.
