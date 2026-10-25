# ITEM-AUDIT — every item in the live game (v358, read from src358 ItemDefs + SOPMeterItem + lab tables), Oct 20 2026

How to read the numbers: knock = the push speed (studs/s) of the game's standard 0.4 s push (ItemHandler.push: BodyVelocity = dir × knock + up × knock × lift), so a knock 40 shoves ~16 studs sideways before drag. Blessings for scale: Tank Belly Flop 56 (r10, 16 s cooldown), Hot Potato Heat Wave 60 (r22, 14 s), Infinity Void Pull 55. Item drop: one item every 10 s, ≤6 held, weighted Common 10 / Rare 6 / Epic 3 (pool weight 129: each Common 7.8 %, Rare 4.7 %, Epic 2.3 % per grant). A duplicate refills the one you hold.

Current roster: 23 items (14 ItemsV2 + 6 lab + 3 lab round 4); the Sword is the starter, the other 22 are in the drop pool.

## Sword (Starter (everyone at GO), given at GO)
- Does: Swing: knocks back anyone in front.
- Numbers: ∞ uses, cd 0.6 s, range 8, knock 40, lift 0.45, max 2 targets
- Aims today: melee click; hits in front (arcDot 0.25)
- Model / VFX / anim: v330 one-mesh model; Rv slash anims; generic hold. Fine but plain.
- Verdict: REMOVE (Nguyen: placeholder). OP for a free starter: 40 knock every 0.6 s on 2 targets = ~130 knock/s, unlimited.

## Shield (Rare, 4.7% per grant)
- Does: Immune to ALL knockback/pull/swap/freeze while raised.
- Numbers: 7 s meter, recharges 12.5 %/s after 1.25 s, min 15 %, hit cost 8 / heavy 15, break lockout 2.5 s; walk ×0.6, jump ×0.8, no attack
- Aims today: meter: hold to raise (no aim)
- Model / VFX / anim: Own Shield anims (idle/block/equip). Model OK.
- Verdict: OK. Only pure defense item; keep.

## Longbow (Common, 7.8% per grant)
- Does: Charged arrow; full draw is the strongest hit in the game.
- Numbers: 5 arrows, cd 0.75, draw 1.0 s, speed 60–175, knock 22–56, lift 0.32
- Aims today: charge (hold to draw), drop-corrected arc, white arc line
- Model / VFX / anim: Own LBow anims, nocked arrow, rev3 trail. Good.
- Verdict: OVERPOWERED for a Common: 5 × 56 = 280 total knock budget, the best single hit (56 = Tank's Belly Flop blessing) at the most common rarity.

## Fireball (Common, 7.8% per grant)
- Does: Explodes where it lands; blasts everyone near.
- Numbers: 2 throws, cd 0.8, speed 45–95, blast r9, knock 24–50, lift 0.5
- Aims today: throw (hold), arc + ring
- Model / VFX / anim: Rv throw anims; KABOOM burst. Good.
- Verdict: Slightly strong for Common (50 AoE ≈ Hot Potato blessing 60). Small nerf.

## Slam Hammer (Epic, 2.3% per grant)
- Does: SLAM: pops everyone around you up and away.
- Numbers: 3 slams, cd 1.6, r8, knock 38, lift 0.75, ≤6 targets
- Aims today: melee AoE 360° around you, wind-up 0.45
- Model / VFX / anim: RvHammerSlamB anim + floor ring telegraph. Good.
- Verdict: Near-duplicate with Cyclone Machete (also 360° AoE around you) and Comet Gauntlet's landing blast.

## Hookshot (Rare, 4.7% per grant)
- Does: Claw on a pillar = reel yourself over; on a player = yank them to you.
- Numbers: 3 shots, cd 1.2, speed 125–150, range ~108, pull 80, climb 14, yank knock 32
- Aims today: charge, straight line, brass bite marker (v285)
- Model / VFX / anim: v285 rework (cable, claw, sparks). Best-feeling item.
- Verdict: OK, unique.

## Phoenix Feather (Rare, 4.7% per grant)
- Does: Glide + flap back up (recovery).
- Numbers: 5 s fuel (never refills), fall cap 9, flap up 50 for 20 %, flap gap 0.35
- Aims today: meter: hold while falling
- Model / VFX / anim: FeatherUse anim, fire trail. OK.
- Verdict: OK (only recovery item). Name clash with the Phoenix blessing (revive) — fine but note it.

## Launch Pad (Common, 7.8% per grant)
- Does: Thrown pad; anyone stepping on is launched.
- Numbers: 1 pad, cd 0.5, lands as pad 20 s, launch up 66 / fwd 54 (~50 studs)
- Aims today: throw, lob arc
- Model / VFX / anim: v330 model scaled 1.5× when placed. OK.
- Verdict: OK, unique (mobility + trap).

## Gust Fan (Common, 7.8% per grant)
- Does: Steady wind cone pushes people back.
- Numbers: 3 s fuel (never refills), gust 9–17 every 0.45 s, lift 0.12
- Aims today: meter: hold; cone 22 studs (dot 0.72)
- Model / VFX / anim: HoldShared idle, wind streaks. Feel is weak.
- Verdict: WEAK: ~6 gusts of 9–17 that rarely push anyone off; and Wind Sword's wave does the same 'wind push' better.

## Swap Blaster (Epic, 2.3% per grant)
- Does: Swap places with who you aim at.
- Numbers: 1 use, cd 0.5
- Aims today: target: auto-picks whoever is in a 9° cone, range 120
- Model / VFX / anim: RvGunFire. Swap FX OK.
- Verdict: Aim = cone auto-pick (lock-on feel Nguyen doesn't want). Teleport overlaps Shadow Knife and the Judas blessing.

## Turbo Soda (Common, 7.8% per grant)
- Does: Run faster, jump higher.
- Numbers: 1 use, 8 s, speed ×1.35, jump ×1.5
- Aims today: self (drink)
- Model / VFX / anim: RvDrink anim, can-open sound. OK.
- Verdict: OK (only self speed buff). A bit plain.

## Black Hole Bomb (Epic, 2.3% per grant)
- Does: Pulls everyone in, then pops them out.
- Numbers: 1 bomb, cd 0.8, pull r16 for 1.1 s (speed 21), pop r9 knock 20–36, lift 0.6
- Aims today: throw, real lob arc
- Model / VFX / anim: GravHum, purple FX. Good.
- Verdict: WEAK for an Epic: one use and the pop (≤36) is weaker than a Common Fireball (50).

## Banana Peel (Common, 7.8% per grant)
- Does: Small knock or a slip trap where it lands.
- Numbers: 2 peels; hit = knock 14 lift 0.2; miss = slip trap r3 30 s: slip 38, stun 0.9
- Aims today: throw, soft lob
- Model / VFX / anim: v329/330 OK.
- Verdict: OK, unique (trap). Hit knock 14 is deliberately small.

## Freeze Ray (Rare, 4.7% per grant)
- Does: Freeze in ice; next hit shatters them flying.
- Numbers: 2 zaps, cd 1.5, freeze 1.5 s, next hit ×1.4 (shatter)
- Aims today: target: auto-picks in a 12° cone, range 45
- Model / VFX / anim: RvGunFire, ice block. OK.
- Verdict: Lock-on cone aim. Freeze+shatter DUPLICATED by Frost Axe.

## Thunder Bat (Epic, 2.3% per grant)
- Does: Charged swing; full charge calls lightning + shockwave + chain.
- Numbers: 6 swings (hit or miss), cd 1.0, range 9, knock 30–56, lift 0.4–0.6, + ring r7 knock 26, + chain 14 studs knock 34
- Aims today: lab melee: hold to charge 0.9 s, camera direction
- Model / VFX / anim: Own lab anims, charge meter pill. Strong VFX.
- Verdict: OVERPOWERED: 56 (max in game) + a 26 ring + a 34 chain, 6 times. Its ring overlaps Slam Hammer.

## Frost Axe (Rare, 4.7% per grant)
- Does: Out: freezes; back: smashes them.
- Numbers: 4 throws, cd 0.4, out speed 72 for 0.5 s, freeze 1 s, back knock 30 ×1.35 shatter
- Aims today: lab throw, straight line (camera), boomerangs back
- Model / VFX / anim: Own throw anim; thrown model rev3. Good.
- Verdict: Freeze+shatter DUPLICATES Freeze Ray, and it self-combos (freeze then guaranteed 40.5 return hit) 4 times = strong for Rare.

## Shadow Knife (Epic, 2.3% per grant)
- Does: Blink behind the nearest enemy and stab.
- Numbers: 4 uses, cd 1.4, blink behind + stab knock 46, lift 0.4; miss = shadow dash 62 for 0.18 s
- Aims today: lab: AUTO-TARGET nearest enemy in a ~57° cone, 24 studs
- Model / VFX / anim: LabKnifeStab anim. OK.
- Verdict: LOCK-ON (auto-target) and a DUPLICATE of the Judas blessing (teleport behind who you aim at). 46 is heavy.

## Magma Wrench (Epic, 2.3% per grant)
- Does: Line of 4 fire geysers pops people up.
- Numbers: 3 slams, cd 1.8, wind-up 0.38, 4 geysers r4.2 every 4.6 studs, knock 34, lift 0.95
- Aims today: lab slam, line in front (camera), geyser line helper
- Model / VFX / anim: LabWrenchSlam anim, geyser FX. Good.
- Verdict: OK, unique (line of eruptions).

## Cyclone Machete (Epic, 2.3% per grant)
- Does: Spin: petal cyclone blasts everyone near you.
- Numbers: ∞ uses (cooldown only), cd 1.6, 3 pulses r6→+2, knock 32, lift 0.45
- Aims today: lab: click, spin around you
- Model / VFX / anim: LabMacheteSpin anim, pink cyclone. Pretty.
- Verdict: DUPLICATE of Slam Hammer (360° AoE) and unlimited (a free AoE every 1.6 s).

## Wind Sword (Rare, 4.7% per grant)
- Does: Slash + a wind wave that shoves everyone it passes.
- Numbers: ∞ uses, cd 0.9, close knock 34 (≤3 targets), wave 42 studs × 11 wide, knock 30
- Aims today: lab melee + wave forward (camera)
- Model / VFX / anim: LabSwordSlash anim. OK.
- Verdict: OVERPOWERED: unlimited 42-stud, 11-wide wave every 0.9 s. Its wind push duplicates Gust Fan.

## Bubble Wand (Epic, 2.3% per grant)
- Does: Bubble traps them, floats them away, pops.
- Numbers: 3 bubbles, cd 1.5, speed 30, range 40, trap 1.5 s, rise 7, pop knock 24
- Aims today: lab: cast a slow bubble (camera direction)
- Model / VFX / anim: LabWandCast anim, bubble FX. Cute.
- Verdict: OK, unique (trap + carry).

## Comet Gauntlet (Epic, 2.3% per grant)
- Does: Leap + crash down like a comet; shockwave.
- Numbers: 3 leaps, cd 2.0, 6–26 studs, blast r9 knock 36, lift 0.55
- Aims today: lab: aimed leap to ground ahead (landing marker)
- Model / VFX / anim: Own leap/slam anims. Good.
- Verdict: DUPLICATE of the Tank blessing's Belly Flop (aimed leap + landing blast, v350) and of Slam Hammer's ring.

## Spring Glove (Rare, 4.7% per grant)
- Does: Spring punch up to 16 studs, across gaps.
- Numbers: ∞ uses, cd 1.1, reach 16, width 2.6, knock 44 (2nd target 34), lift 0.35
- Aims today: lab: straight punch in front (camera)
- Model / VFX / anim: LabGlovePunch anim. Fun.
- Verdict: OVERPOWERED: unlimited 44 knock at 16 studs every 1.1 s — almost the Sword's job, at range.

## Summary of problems
- Duplicates / near-duplicates: 360° AoE around you ×3 (Slam Hammer, Cyclone Machete, Comet landing; plus Thunder Bat's ring); freeze + shatter ×2 (Freeze Ray, Frost Axe); wind push ×2 (Gust Fan, Wind Sword wave); teleport ×2 + a blessing (Swap Blaster, Shadow Knife, Judas); aimed leap + blast = Tank's Belly Flop (Comet Gauntlet); forward melee push ×4 (Sword, Spring Glove, Wind Sword, Thunder Bat).
- Overpowered: Wind Sword (unlimited 42-stud wave every 0.9 s), Spring Glove (unlimited 44 at 16 studs), Sword (unlimited 40 ×2 every 0.6 s), Thunder Bat (56 + 26 ring + 34 chain ×6), Longbow at Common (5 × 56), Shadow Knife (auto-target 46), Frost Axe self-combo ×4.
- Weak: Black Hole Bomb (Epic, 1 use, pop ≤36 < a Common Fireball), Gust Fan (9–17 gusts, 3 s), Turbo Soda (plain).
- Lock-on aim (Nguyen: no lock-on): Swap Blaster 9° cone pick, Freeze Ray 12° cone pick, Shadow Knife nearest-enemy auto-target, and the hidden 2.5° aim-point snap on touch/gamepad (AimController v194).
- Lame / placeholder: Sword (Nguyen), Cyclone Machete (pretty, but a copy of Slam Hammer that never runs out).
- Look: v330 gave every item one hand-painted textured mesh (approved), grips fixed in v332. Weak spots: 9 items share the generic HoldShared idle; 4 throwables share one throw anim and 3 'guns' share RvGunFire; melee swings have no crescent slash VFX (TikTok 1 recipe); no item shows its true attack shape on the ground (only a thin white arc/ring for projectiles, little lab helpers for lab items).