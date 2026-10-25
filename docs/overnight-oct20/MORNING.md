# Good morning — overnight item overhaul (Oct 20, 2026)

Everything below is LIVE on **SOP Test** (private), now on **version 366**. The real game was not touched.
Undo for the whole night: publish `surviveonpillars-TEST-v359backup.rbxl` (every step has its own backup too).

## The spreadsheet + the picture
- **ITEMS.xlsx** (+ ITEMS.pdf) — every item as it is live: what it does, its numbers (old -> new), its aim indicator, VFX/anim, model, and which version shipped it. Also drop odds and a version list.
- **items-showcase.jpg** — all 25 items in one picture (NEW / REWORKED / KEPT badges).

## What changed
**Gone:** Sword (placeholder) and Cyclone Machete (3rd copy of the 360 spin). Kept in backups, not deleted.

**4 brand-new items (own models, own aim shapes):**
- **Firework Rocket** — fires straight, bursts into a 5-arm star. People on the arms get blasted out along them; between the arms is safe.
- **Rubber Ball** — bounces off pillars up to 3 times; every bounce makes the hit harder (26 -> 44). Trick-shot item.
- **Jelly Wall** — throw it and a wobbly 8x6 wall pops up for 6 s. Blocks shots; anyone who runs or gets knocked into it BOINGS back (it can save you from a knock).
- **Mirror Decoy** — throw a mirror, a shiny copy of you runs off for 4 s and pops in a confetti blast on the first enemy that touches or shoots it.

**Reworked so every item does its own thing (no more copies):**
- Spring Glove is the new starter everyone gets at GO (reach punch, 1 target).
- Swap Blaster + Freeze Ray are aimed now — no auto lock-on.
- Frost Axe = pure boomerang (out-hit slows, back-hit knocks; Freeze Ray is the only freezer).
- Shadow Knife -> **Shadow Kunai**: throw a kunai, press again to blink behind who it hit and stab. Real kunai model.
- Comet Gauntlet = comet DASH (it was a copy of the Tank's Belly Flop blessing).
- Wind Sword = PARRY (tap at the right time, the hit flies back at the attacker).
- Balance: Longbow, Thunder Bat nerfed; Black Hole Bomb, Gust Fan buffed; Fireball slightly nerfed.

**Aim indicators (Brawl Stars style):** long skinny lines, thick lines, short fat bars, arcs with blast circles, lob arcs, a star for the rocket, bounce preview for the ball, a wall bar for the jelly, a run strip for the decoy, a dash strip for the comet, and the Slam Hammer now shows its slam ring while you hold it.

## Try these first
1. Jelly Wall — throw it between you and someone with a Longbow.
2. Rubber Ball — bank it off a pillar for the 44 hit.
3. Shadow Kunai — throw, then press again to blink.
4. Mirror Decoy — throw it toward a crowd.

## Honest notes
- Items still drop randomly, so in a short test you may not get the new ones quickly.
- Real-client clips are in `files/game/playtest/items-oct20/`: two 10-12 min real Roblox client runs on v365 (alt account SOP_Tester8, PC, 800x600): `items365a.mp4`, `items365b.mp4` (+ contact sheets) and a 20 s `new-items-highlights.mp4`. Seen working in the real client: the Rubber Ball in hand with its pink aim line + bounce preview, thrown (1 ball per throw, '3 -> 2 -> 1 -> used up'); the Mirror Decoy's hand mirror held in hand; Rubber Ball / Mirror Decoy / Jelly Wall / Shadow Kunai all drop into the hotbar with their new pictures. Not caught on camera: the Firework Rocket star, the Jelly Wall standing, the decoy running (drops are random and the test account kept falling off) — those are covered by the lune tests on the real scripts, but please try them yourself first. That playtest also caught a real bug: the 5 new models (rocket, ball, jelly, mirror, kunai) were plain grey because their textures hadn't come in. Fixed in v366 (each model now has its own texture); `items365a/b` were recorded before the fix, so held new items look grey in them; `items366.mp4` is a run after the fix.
- The thrown kunai is still the purple dart while it flies (the held one is the real model).
- Nothing locked was touched: round system, water, shop, data save, battle pass, purchases and the Tank blessings are byte-identical.
