# DESIGN-PLAN — the item roster rework (Survive On Pillars, Oct 20 2026, Part A)

Goal (Nguyen, 10:46 PM): every item **unique**, **balanced** (strong and fun, not overpowered), **lame ones gone** (Sword), new creative ones, better models/VFX/anims that work with the R6 blessing avatars, **custom Brawl Stars-style aim indicators per item**, and an aim system with **slowdown aim assist, no lock-on** (AIM-RESEARCH.md). Spreadsheet: ITEMS-DRAFT.xlsx (same data as this file).

## The roster in one look
25 items (was 23): **2 removed** (Sword, Cyclone Machete), **10 reworked** (Spring Glove → new starter, Longbow, Gust Fan, Swap Blaster, Freeze Ray, Frost Axe, Thunder Bat, Shadow Knife → Shadow Kunai, Comet Gauntlet, Wind Sword), **11 kept** (Fireball and Black Hole Bomb get small number tunes), **4 new** (Firework Rocket, Rubber Ball, Jelly Wall, Mirror Decoy).
Each item owns ONE verb nobody else has: reach punch · charged snipe · lob blast · pull-then-pop · slip trap · trampoline trap · ground slam around you · grapple/yank · glide · held wind cone · swap shot · speed buff · block · freeze beam · boomerang · chain lightning · mark + blink · eruption line · bubble trap · dash · parry · star burst · ricochet · wall · decoy.

## Balance rules used
- **Knock tiers** (push speed for 0.4 s; 40 ≈ a 16-stud shove): light ≤ 24 · medium 26–36 · heavy 38–46 · max 50 (Longbow full draw only). Nothing beats the blessing ultimates (Tank 56 / 16 s, Hot Potato 60 / 14 s).
- **Unlimited (cooldown-only) items** never go above medium knock and have ≥ 1.3 s cooldowns, except the Wind Sword parry, which only answers an attack.
- **No item auto-targets.** Every hit comes from where YOU aimed (with the AIM-RESEARCH friction help).
- **Rarity = how swingy, not just how strong:** Commons are simple and readable, Rares reward skill, Epics change a fight.
- **Owner safety** stays (no item ever hits its owner; ITEMS-REBUILD rule 7).

Drop weights stay Common 10 / Rare 6 / Epic 3. New pool: 6 Common, 10 Rare, 8 Epic (+ Spring Glove starter) → per grant each Common 6.9 %, Rare 4.2 %, Epic 2.1 % (today 7.8 / 4.7 / 2.3 %).


## The aim-indicator system (one module, every item picks a shape)
A new client module (e.g. `ItemSystem.AimIndicators`) draws **flat ground indicators** in Brawl Stars style while an item is held/aimed (not on PC idle, and no permanent screen crosshair — Nguyen's v194 rule stays for the screen centre; the ground shape *is* the crosshair):
- Built from Beams (FaceCamera off, laid flat with Attachments) + a few thin neon/ForceField parts and our own textures: soft white body (Transparency ~0.55), a 0.08-stud item-colour edge, a slightly brighter inner edge line, rounded ends; it fades in over 0.08 s and hugs the ground (raycast down every 0.5 studs so it drapes over pillar tops and stops at edges).
- **States:** white = ready · **gold** = full charge / max power · **red** = can't reach, blocked, on cooldown or out of ammo · dim grey = waiting for GO.
- **Shapes (one function each):** `line(len, width)` (long skinny / short fat), `cone(len, angle)`, `arc(trajectory, landRadius)`, `rings(r1, r2)` around self, `strip(len, width) + box`, `circles(n, gap, r)` (segmented), `loop(out, back)` (boomerang), `bounce(path)` (ricochet), `fork/star(arms, len)`, `ghost(model)` placement, `tether(len, state)`, `shadow(r)` landing marker.
- **Friction feedback:** when aim assist friction is active, the indicator's edge brightens ~15 % (no lock icon).
- **Phones:** indicators follow the smoothed aim point (AIM-RESEARCH §3.4); line widths scale up 1.2× on small screens so they read.
- **Performance:** ≤ 12 Beams per indicator, pooled and reused; nothing created per frame.

## Shared VFX kit (TikTok 1 recipe, our own textures)
Make once, reuse everywhere: crescent slash card, soft glow, ring, 4-point spark star, smoke puff, ice shard, lightning bolt strip, confetti. Each melee hit = **curved Beam crescent sweep + 2–3 layered slash cards + impact flash + 8–14 sparks + ground ring**, coloured from the item's rev3 palette. Effects last ≤ 0.35 s, LightEmission 1 on dark-ish scenes, and respect the existing phone performance budget (v291).

## Every item (target)

### Spring Glove — REWORK → new starter (Rare → Starter) · batch 1
- **Unique ability:** REACH PUNCH: the glove shoots out on a spring and KAPOWs the first person in a short fat lane (crosses small gaps). Replaces the Sword as what everyone gets at GO.
- **Numbers (old → new):** ∞ uses (cooldown only); cd 1.1 → 1.3 s; reach 16 → 13; width 2.6; knock 44 (+34 2nd target) → 30, 1 target; lift 0.35 → 0.3
- **Aim indicator:** SHORT FAT LINE: a 13 × 2.6 stud rounded box on the ground in front of you, white with a red edge, a small glove icon at the far end; flashes gold the instant the punch is ready again.
- **VFX:** Coiled spring stretches with motion blur; at the end a comic star burst (KAPOW!) + white impact ring + 8 sparks; speed lines along the lane.
- **Animation:** Keep LabGlovePunch (wind-back + jab); add a 0.08 s squash on the glove at impact and a recoil step.
- **Model:** v330 glove OK; add a visible chrome coil at the wrist (part of the same mesh), ≤3k tris.

### Longbow — REWORK (nerf + rarity) (Common → Rare) · batch 1
- **Unique ability:** CHARGED SNIPE: the only true long-range precision shot; the longer you draw, the farther and harder.
- **Numbers (old → new):** arrows 5 → 4; cd 0.75; draw 1.0 s; knock 22–56 → 20–50; lift 0.32; speed 60–175
- **Aim indicator:** LONG SKINNY LINE that grows with the draw (40 % → 100 % of max range), thin white with a green core, arrowhead tip; turns GOLD + a tiny sparkle at full draw.
- **VFX:** Green wind ribbon trail; full-draw glint on the arrow tip; on hit a 'THWACK' ring + feather puff; arrow sticks (already).
- **Animation:** Keep own LBow draw/fire anims; add string vibration on release.
- **Model:** v330 bow OK.

### Fireball — KEEP (small nerf) (Common) · batch 1
- **Unique ability:** LOB BLAST: classic grenade — explodes where it lands and blasts everyone near away.
- **Numbers (old → new):** 2 throws; cd 0.8; blast r9; knock 24–50 → 22–44; lift 0.5
- **Aim indicator:** LOB ARC + LANDING CIRCLE (his arc example): soft white arc, orange flame-flicker ring of r9 on the ground where it will land; ring pulses faster at full power.
- **VFX:** Layered fire trail (core yellow → orange → smoke); impact = flash + expanding shockwave ring + scorch decal that fades in 2 s + ember sparks.
- **Animation:** RvThrowCharge/Release; add a fist-flame on the hand while charging.
- **Model:** v330 OK.

### Black Hole Bomb — KEEP (buff) (Epic) · batch 1
- **Unique ability:** PULL THEN POP: a mini black hole sucks everyone in for a second, then pops them all out.
- **Numbers (old → new):** 1 bomb; pull r16 for 1.1 s (21 studs/s); pop r9 knock 20–36 → 24–42; lift 0.6
- **Aim indicator:** LOB ARC + TWO RINGS: an outer dashed purple ring r16 that slowly spins inward (pull zone) and an inner solid ring r9 (pop zone).
- **VFX:** Swirling purple disc with stars being sucked in, distortion ring, then a white-pink POP flash and ring.
- **Animation:** Rv throw anims.
- **Model:** v330 OK.

### Banana Peel — KEEP (Common) · batch 1
- **Unique ability:** SLIP TRAP: small knock on a direct hit, otherwise a slip trap where it lands.
- **Numbers (old → new):** 2 peels; hit knock 14 lift 0.2; trap r3, 30 s, slip 38, stun 0.9 (unchanged)
- **Aim indicator:** SHORT SOFT LOB + a small yellow slip circle r3 with a banana icon in the middle.
- **VFX:** Spinning peel; 'SLIP!' star pop and a skid streak when someone slips.
- **Animation:** Rv throw/place.
- **Model:** v330 OK.

### Launch Pad — KEEP (Common) · batch 2
- **Unique ability:** TRAMPOLINE TRAP: thrown pad that launches whoever steps on it ~50 studs the way it faces.
- **Numbers (old → new):** 1 pad; 20 s; launch up 66 / forward 54 (unchanged)
- **Aim indicator:** LOB ARC + PLACEMENT GHOST: see-through pad where it will land + a big chevron arrow + a dotted ellipse ~50 studs ahead showing where people will fly.
- **VFX:** Pad pulses teal while armed; launch = boing ring + teal speed trail on the launched player.
- **Animation:** Rv throw/place.
- **Model:** v330 OK.

### Slam Hammer — KEEP (now the only 360° slam) (Epic) · batch 1
- **Unique ability:** GROUND SLAM AROUND YOU: everyone within 8 studs on every side pops up and away.
- **Numbers (old → new):** 3 slams; cd 1.6; wind-up 0.45; r8; knock 38; lift 0.75; ≤6 targets (unchanged)
- **Aim indicator:** RINGS AROUND SELF (Trunk): outer thin ring r8 + inner ring that fills outward during the 0.45 s wind-up; both flash white on SLAM.
- **VFX:** Ground crack decal + dust wave ring + rocks; camera shake for nearby players.
- **Animation:** RvHammerSlamB; add a hop before the slam.
- **Model:** v330 OK.

### Hookshot — KEEP (Rare) · batch 2
- **Unique ability:** GRAPPLE OR YANK: claw on a pillar reels you over; claw on a player yanks them to you.
- **Numbers (old → new):** 3 shots; cd 1.2; range ~108; pull 80; yank knock 32 (unchanged)
- **Aim indicator:** TETHER LINE: dotted chain line with a claw icon at the end; BRASS when it can bite a pillar, STEEL on a player, RED past 108 studs (extends v285's marker).
- **VFX:** v285 cable + sparks (keep).
- **Animation:** RvGunFire; add a reel-in pose while being pulled.
- **Model:** v330 OK.

### Phoenix Feather — KEEP (Rare) · batch 2
- **Unique ability:** GLIDE + FLAP: the recovery item — glide down slowly, flap back up toward your pillar.
- **Numbers (old → new):** 5 s fuel, never refills; fall cap 9; flap +50 for 20 % (unchanged)
- **Aim indicator:** LANDING SHADOW: while gliding, a fiery circle on the ground straight below you shows where you'll land; it turns red over water.
- **VFX:** Fire wings on the back while gliding, ember trail, flap = feather burst.
- **Animation:** FeatherUse; add a both-arms 'wing' pose while gliding.
- **Model:** v330 OK.

### Gust Fan — REWORK (buff) (Common) · batch 1
- **Unique ability:** WIND CONE: hold to blow a steady cone of wind that pushes everyone in it back (the only held stream).
- **Numbers (old → new):** fuel 3 → 4 s; cone 22 studs (dot 0.72); gust 9–17 → 12–20 every 0.45 s; lift 0.12
- **Aim indicator:** CONE/FAN (Shelly): a 22-stud wedge on the ground with scrolling wind streaks; it brightens on each gust.
- **VFX:** Wind streak cards + leaves/dust in the cone; people inside get a wind ribbon.
- **Animation:** New: two-hand fan-wave loop (today: generic hold).
- **Model:** v330 OK.

### Swap Blaster — REWORK (aimed shot, no auto-pick) (Epic) · batch 3
- **Unique ability:** SWAP SHOT: fire a slow purple orb; whoever it hits swaps places with you. You have to hit it.
- **Numbers (old → new):** 1 use; cd 0.5; was auto-pick 9° cone, range 120 → orb speed 110, radius 1.2, range 110
- **Aim indicator:** LONG DOTTED LINE with a two-arrow ⇄ swap icon at the end; the dots run toward the target.
- **VFX:** Purple/cyan orb with a swirl trail; on swap both players leave a silhouette afterimage + 'SWAP!' flash.
- **Animation:** RvGunFire.
- **Model:** v330 OK.

### Turbo Soda — KEEP (Common) · batch 2
- **Unique ability:** SPEED BOOST: the only self speed + jump buff.
- **Numbers (old → new):** 1 use; 8 s; speed ×1.35; jump ×1.5 (unchanged)
- **Aim indicator:** No aim — a green fizz ring flashes on you + a timer ring around the hotbar slot.
- **VFX:** Green bubbles from the feet, speed lines while running.
- **Animation:** RvDrink + a burp/shake at the end (age-appropriate).
- **Model:** v330 OK.

### Shield — KEEP (Rare) · batch 2
- **Unique ability:** BLOCK EVERYTHING: hold to be immune to all knockback, pulls, swaps, freezes (the pure defence item).
- **Numbers (old → new):** 7 s meter, recharges (unchanged)
- **Aim indicator:** No aim — a see-through bubble dome on you while raised; the meter as a ring around the dome base.
- **VFX:** Hex shimmer dome; 'BLOCKED!' ripple where a hit lands; crack lines at low meter.
- **Animation:** Own Shield anims.
- **Model:** v330 OK.

### Freeze Ray — REWORK (aimed beam) (Rare) · batch 3
- **Unique ability:** FREEZE + SHATTER: an aimed ice beam freezes the first person it touches; the next hit shatters the ice (bonus knock). The only freeze in the game.
- **Numbers (old → new):** 2 zaps; cd 1.5; was 12° cone pick, range 45 → beam range 55, width 1.0; freeze 1.5 → 1.2 s; shatter ×1.4
- **Aim indicator:** LONG SKINNY LINE made of small ice crystals (Piper-style), with a snowflake at the end; RED past 55.
- **VFX:** Icy beam with frost particles; ice block with cracks; shatter = shard burst + 'FROZEN!'.
- **Animation:** RvGunFire with a frosty recoil.
- **Model:** v330 OK.

### Frost Axe — REWORK (pure boomerang, no freeze) (Rare) · batch 4
- **Unique ability:** BOOMERANG: throw it out in a loop; it hits on the way out (chills = slows) and again on the way back.
- **Numbers (old → new):** throws 4 → 3; cd 0.4 → 0.8; out speed 72 for 0.5 s; out hit knock 0 → 20 + chill (slow 40 % for 1.5 s); freeze 1 s → removed; back knock 30 (no shatter)
- **Aim indicator:** BOOMERANG LOOP: an out-and-back teardrop loop on the ground (Carl-style) with an arrow showing the return.
- **VFX:** Frost spiral trail, spinning blade glint, chill = blue frost on the victim's feet.
- **Animation:** LabAxeThrow + catch anim.
- **Model:** v330/rev3 axe OK.

### Thunder Bat — REWORK (nerf) (Epic) · batch 1
- **Unique ability:** CHARGED CHAIN LIGHTNING: charge a swing; a full charge zaps your target and jumps to the next nearby enemy.
- **Numbers (old → new):** swings 6 → 4; cd 1.0; charge 0.9 s; knock 30–56 → 28–46; ground ring r7/26 → removed; chain 14 studs, knock 34 → 26
- **Aim indicator:** SHORT WIDE ARC in front (swing reach 9) + at full charge little lightning CHAIN arcs jump from the arc to any enemy within 14 studs of it (shows who the chain will hit).
- **VFX:** Crackling bat; crescent slash (TikTok recipe) in yellow; lightning bolt + chain zigzag beams.
- **Animation:** LabBatCharge/Swing.
- **Model:** v330 OK.

### Shadow Kunai — REWORK (was Shadow Knife) (Epic) · batch 3
- **Unique ability:** MARK + BLINK: throw a kunai; press again within 2.5 s to blink to where it stuck (behind the person it hit). No auto-target (the Judas blessing keeps 'teleport behind who you aim at').
- **Numbers (old → new):** uses 4 → 3; cd 1.4; was auto blink 24 studs + stab 46 → kunai speed 140, range 50, hit knock 24; blink window 2.5 s; blink-arrival stab knock 30
- **Aim indicator:** THIN LINE + GHOST: a thin purple line with a see-through silhouette of YOU at the end (where you will appear).
- **VFX:** Shadow trail; blink = purple smoke puff out + in, afterimage.
- **Animation:** New throw (flick) + reuse LabKnifeStab for the arrival.
- **Model:** New kunai mesh (or the v330 knife), ≤2k tris.

### Magma Wrench — KEEP (Epic) · batch 2
- **Unique ability:** ERUPTION LINE: slam the ground and 4 fire geysers burst out in a line, popping people up.
- **Numbers (old → new):** 3 slams; cd 1.8; wind-up 0.38; 4 geysers r4.2 every 4.6 studs; knock 34; lift 0.95 (unchanged)
- **Aim indicator:** SEGMENTED LINE OF 4 CIRCLES that glow lava-orange one after the other (shows exactly where each geyser comes up).
- **VFX:** Ground crack line, lava geysers, embers; sequential with 0.08 s steps (already).
- **Animation:** LabWrenchSlam.
- **Model:** v330 OK.

### Bubble Wand — KEEP (Epic) · batch 2
- **Unique ability:** BUBBLE TRAP: a slow bubble traps whoever it touches and floats them off before popping.
- **Numbers (old → new):** 3 bubbles; cd 1.5; speed 30; range 40; trap 1.5 s; pop knock 24 (unchanged)
- **Aim indicator:** MEDIUM WOBBLY LINE ending in a pink circle the size of the bubble (r3.4).
- **VFX:** Iridescent bubble, sparkles, pop confetti.
- **Animation:** LabWandCast.
- **Model:** v330 OK.

### Comet Gauntlet — REWORK (dash, not a leap) (Epic) · batch 3
- **Unique ability:** COMET DASH: rocket forward in a straight line; the first person you hit is carried along and punched away at the end. (The leap + landing blast is the Tank's Belly Flop blessing.)
- **Numbers (old → new):** 3 uses; cd 2.0; was leap 6–26 studs + blast r9/36 → dash 22 studs in 0.35 s; carried target punched knock 40 lift 0.45; end shockwave r5 knock 18
- **Aim indicator:** DASH STRIP + LANDING BOX (Mina's Dash, his pic): a 22 × 3 stud strip with a square box at the end, orange with a comet-tail gradient.
- **VFX:** Comet fire trail behind you, shock cone at the front, end flash + small ring.
- **Animation:** New dash pose (fist forward, body horizontal) — reuse LabGauntletLeap start.
- **Model:** v330 OK.

### Wind Sword — REWORK (parry) (Rare) · batch 4
- **Unique ability:** PARRY: tap for a 0.35 s guard; anything that hits you then is cancelled — shots fly back, a melee attacker gets blown away. (Shield = hold to block; this = timing skill.)
- **Numbers (old → new):** ∞ uses; was cd 0.9 slash 34 + 42-stud wave 30 → parry window 0.35 s; reflect knock 40 to the attacker; cd 0.8 after a parry, 2.5 s after a whiff
- **Aim indicator:** HALF-MOON ARC in front of you (thin, mint) that flashes white on a successful parry.
- **VFX:** Wind swirl around the blade during the window; parry = bright crescent slash + 'PARRY!' ring + time-freeze 0.05 s hit-stop.
- **Animation:** New guard pose (sword flat across) + riposte slash (LabSwordSlash).
- **Model:** v330 OK.

### Firework Rocket — NEW (Rare) · batch 5
- **Unique ability:** STAR BURST: fire a rocket straight ahead; at the end of its flight (or on a hit) it bursts into a 5-arm star of sparks that hits everyone on the arms.
- **Numbers (old → new):** 3 rockets; cd 1.0; speed 90; range 45; direct hit knock 18; each star arm 8 studs, knock 22; lift 0.35
- **Aim indicator:** LINE + STAR (Moe/Hank): a straight line that ends in a 5-arm star outline at the burst point.
- **VFX:** Rainbow sparkle trail, bang flash, 5 coloured spark beams, crackle; confetti on the ground.
- **Animation:** Shoulder-launch (new) or RvGunFire.
- **Model:** NEW image-to-3D: chunky red/gold firework tube with a star fin, ≤3k tris, 1024 texture.

### Rubber Ball — NEW (Common) · batch 5
- **Unique ability:** RICOCHET: a bouncy ball that bounces off pillars and the ground up to 3 times — trick shots around corners hit harder.
- **Numbers (old → new):** 3 balls; cd 0.7; speed 85; 3 bounces (80 % speed kept); knock 26 (+6 per bounce before the hit, max 44)
- **Aim indicator:** BOUNCE PATH (Rico): a line that shows the first two bounces off whatever it will hit.
- **VFX:** Squash-and-stretch ball, bright trail that changes colour each bounce, 'BOING' ring at each bounce.
- **Animation:** Overhand throw (Rv throw).
- **Model:** NEW image-to-3D: striped rubber ball, ≤1k tris.

### Jelly Wall — NEW (Rare) · batch 6
- **Unique ability:** WALL: drop a wobbly jelly wall; it blocks shots, and anyone who flies or runs into it bounces back the way they came (saves you from a knock, traps others).
- **Numbers (old → new):** 2 walls; cd 1.0; place up to 20 studs away; wall 8 wide × 6 tall; lasts 6 s; bounce-back knock 30; blocks projectiles
- **Aim indicator:** WALL STRIP / PLACEMENT GHOST: a see-through jelly bar on the ground across your aim line (Gale-style), green when it fits, red when blocked.
- **VFX:** Wobbly translucent jelly with jiggle on hit, wobble ripples, splat when it expires.
- **Animation:** Overhand place (RvPlace).
- **Model:** NEW image-to-3D: jelly cube/jar held; the placed wall is a simple scaled mesh with a jelly material.

### Mirror Decoy — NEW (Rare) · batch 6
- **Unique ability:** DECOY: drop a mirror copy of yourself that runs forward for 4 s; the first person to hit it gets blasted by confetti (and it pops).
- **Numbers (old → new):** 1 decoy; runs 4 s at your walk speed; pop blast r6 knock 30, lift 0.4
- **Aim indicator:** PLACEMENT GHOST of your own avatar outline + an arrow for the way it will run.
- **VFX:** Mirror shimmer on the copy, confetti + glass sparkle pop.
- **Animation:** Copy plays your run anim; you throw a small hand mirror (Rv throw).
- **Model:** NEW image-to-3D: hand mirror; the decoy is a clone of the player's own character (no new mesh).

### Sword — REMOVED (Starter) · batch 1
- **Unique ability:** (removed) Nguyen: 'the sword was a good placeholder but now it's gonna be removed'. Spring Glove becomes the starter.
- **Numbers (old → new):** was ∞, cd 0.6, range 8, knock 40 ×2 targets
- **Aim indicator:** —
- **VFX:** —
- **Animation:** —
- **Model:** Keep in ServerStorage removed folder (never hard-deleted).

### Cyclone Machete — REMOVED (Epic) · batch 1
- **Unique ability:** (removed) a copy of Slam Hammer's 360° blast that never ran out.
- **Numbers (old → new):** was ∞, cd 1.6, 3 pulses r6, knock 32
- **Aim indicator:** —
- **VFX:** (its pink petal cyclone VFX can be reused for Firework/Decoy confetti)
- **Animation:** —
- **Model:** Keep in removed folder.


## Build order (one game version per batch, most impactful first)
**Batch 1 — balance + removals (numbers only, fastest, biggest fairness win).** Remove Sword + Cyclone Machete (kept in a removed folder); Spring Glove becomes the starter with the new numbers; Longbow → Rare, 4 arrows, 20–50; Fireball 22–44; Black Hole pop 24–42; Gust Fan 4 s, 12–20; Thunder Bat 4 swings, 28–46, ring removed, chain 26; Slam Hammer/Banana unchanged. Bots: update BotAI item lists (Sword starter → Spring Glove). Tests: ItemDefs number checks, pool/rarity weights, starter given at GO, bots use the glove.
**Batch 2 — the aim-indicator module + indicators on every existing aimed item** (Longbow line, Fireball/Banana/Black Hole arcs + rings, Launch Pad ghost, Slam Hammer rings, Hookshot tether, Gust Fan cone, Magma circles, Bubble line, Spring Glove fat line, Phoenix landing shadow, Shield dome, Turbo Soda ring). Pairs with the separate aim-assist worker's friction system.
**Batch 3 — kill the lock-ons:** Swap Blaster orb, Freeze Ray beam, Shadow Knife → Shadow Kunai (mark + blink), Comet Gauntlet → dash. (Also remove the v194 2.5° aim-point snap if the aim worker hasn't.)
**Batch 4 — skill items:** Wind Sword parry (needs a server-side "parry window" check in the push path: reflect projectiles, knock the attacker), Frost Axe pure boomerang + chill.
**Batch 5 — new projectiles:** Firework Rocket (star burst) + Rubber Ball (ricochet). Models first as renders for Nguyen's OK (images-first rule), then in game.
**Batch 6 — new placeables:** Jelly Wall + Mirror Decoy.
**Batch 7 — VFX kit pass** on all melee/impacts (crescent slashes, impact flashes, rings) + per-item anim upgrades (Gust Fan fan-wave, Phoenix wing pose, Comet dash pose, Wind Sword guard, kunai flick).
**Batch 8 — polish + playtest:** real-client clips per item on PC + phone graphics, final numbers into the spreadsheet.

## Constraints kept
Bedwars-style hotbar (one row, xN counts, no item names) unchanged · no UGC/marketplace assets: our own image-to-3D models + Roblox built-in sounds only · models held by R6 blessing morphs: grip at origin, ≤3–5k tris, 1024 textures, Weld with authored C0 (the v332 lesson, never WeldConstraint made in lune) · age-appropriate (confetti, cartoon) · player-facing text says "blessing".

## Questions for Nguyen (morning)
1. Starter: Spring Glove as the new starter (proposed), or **no starter** and the first item comes at GO?
2. OK with the 4 new items (Firework Rocket, Rubber Ball, Jelly Wall, Mirror Decoy)? Models will come as pictures first.
3. Frost Axe loses its freeze (Freeze Ray keeps freezing) — OK?
