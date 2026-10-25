# ITEMS REBUILD — Survive On Pillars (Lane B design, Oct 14 2026)

Nguyen, Oct 13 10:53 PM: "DELETE EVERY ITEM AND RESTART ... keep the ideas and philosophy of some items ... I want every item to actually have an impact and you can tell what they do when you use it ... whenever I would just click an item it would disappear and idk what happened ... I need the items to actually be big."

This doc is the contract for the item worker (Lane A installs, Lane C builds the meter-item base in night/modules/). The SHIELD numbers in §3.1 are canonical; the meter base follows them.

## 1. Audit — what is wrong with the current items (measured on v229)

Read from ReplicatedStorage.ItemSystem.ItemDefs (VERSION 198) and ServerStorage.Items in the v229 place:

- **326 items.** RoundSystem hands a uniformly random one every 5 s (cap 20 held, ItemCap). With 326 in the pool you see each item about once every few rounds, so nobody ever learns what anything does. The grant toast says only "You got an item!" — never the item's name.
- **They are tiny.** Median biggest part of a tool model = **1.27 studs**; 266 of 326 have no part over 2 studs. An R6 avatar is 5 studs tall (arm 2 studs). Even the Sword tops out at 2.94 studs and the Shield at 2.57. Next to the BedWars sword ref (blade about as long as the avatar's torso + leg) ours read as specks.
- **Most do nothing you can see.** 139 are `self` items (86 of them single-use): you click, the tool is destroyed instantly, a hidden timer runs on you, and there is often no visual on your character and no HUD timer. That is exactly "I click it and I don't even know what happens".
- **Duplicates in disguise.** 83 `place` props (mostly reskinned traps that trigger when you are not looking), 44 `throw` reskins of Snowball/Fireball, 19 `melee` reskins of the Sword, 11 `gust` reskins of the Wind Fan.
- **Silent vanish.** On the last use the Tool is simply destroyed. No "used up" effect, no sound, no toast.
- **The button.** ControlSystem's orange "USE ITEM" text button gives no hint what the held item does (replaced by Lane C's Action HUD with per-item icons).

The full 326-row table is Appendix A (name, kind, uses, what it does, model size, verdict).

**Good ideas worth keeping (philosophy, not code):** raise-to-block (Shield), the big swing (Sword), skill-shot draw (Bow), lob explosive with area push (Fireball), 360° slam (Hammer/Thunder Drum), reel-in/yank (Grappling Hook + Fishing Rod), recovery after a knock (Feather), pillar-to-pillar launch (Jump Pad/Trampoline), steady cone push (Wind Fan), swap places (Swapper), speed burst (Energy Drink), pull-then-pop (Gravity Bomb), slapstick trap (Banana Peel), freeze-then-shatter combo (Freeze Ray). Everything else is deleted.

## 2. Rules every new item follows (the feedback contract)

1. **Receive:** an item card slides up above the hotbar for 2.5 s: action icon + NAME + one verb line ("SHIELD — hold to block all knockback"). The slot pops (scale 1→1.15→1, 0.18 s) with the item-receive sound. Replaces "You got an item!".
2. **Equip:** the mobile primary button's glyph switches to the item's `ui.action` icon (table in §4); the item name shows above the hotbar 1.2 s; equip sound.
3. **Use = animation + VFX + SFX every single time,** including a miss (whiff trail + whoosh). Nothing happens silently.
4. **Charges** show as pips (filled gold dots, black outline) under the hotbar slot and as a pip arc on the mobile button.
5. **Meter items** (Shield, Phoenix Feather, Gust Fan) use the shared meter pill from GUI-SYSTEM §6.14 (220×34 above the hotbar centre; glyph chip + fill + "72%"), built once by Lane C's meter base. Two modes: `recharge` (Shield) and `fuel` (Feather, Fan: drains only while used, never refills).
6. **Used up:** the last charge / empty fuel plays a "used up" moment: the model visibly breaks/poofs in the hand (0.35 s), a soft pop sound, and a small toast "SHIELD used up". Only then is the Tool removed.
7. **Owner safety:** no AOE, trap, pad or explosion ever affects its owner (`SelfAffect = "never"` for every new item; Launch Pad is the one exception the owner may *choose* to step on).
8. **Shield interaction:** every hostile effect checks `CombatUtil.isProtected` (the existing SOPShield path). A blocked hit plays the block VFX/SFX on the shield and costs shield meter (§3.1), never silently does nothing. Single-target zaps (Swap, Freeze) on a shielded player fizzle *without* spending the charge.
9. **Kill credit:** every push, yank, slip, launch, swap or freeze records the user as last hitter (v229 attribution).
10. **Size:** the R6 scale table in §5. No held model under 1.4 studs; melee 3.8–4.5 studs.
11. **No duplicates held:** granting an item you already hold tops it up (charges back to full, meter to 100%) with a "+REFILL" chip instead of a second Tool.

**Grant pacing (recommendation for Lane A; lives in RoundSystem/ItemCap, so minimum-change rules apply):** one item every **10 s** instead of 5, cap **6 held** instead of 20, weighted by rarity (Common 10, Rare 6, Epic 3). Everyone also spawns with the SWORD (not counted in the cap, can't be dropped). Fewer, better items you actually learn.

Knock-off balance guard: the game's push is a 0.4 s BodyVelocity of dir*power + up*power*lift. Every number below is the current, tested v229 value of the item it descends from unless marked NEW. Nothing hits harder than today's Bow full draw (56). Knock-offs come from combos and positioning, not a single click.

## 3. The roster — 14 items

| # | Item | Rarity | Kind | Uses | Mobile glyph | GUI |
|---|---|---|---|---|---|---|
| 1 | SHIELD | Rare | meter (recharge) | ∞ | act_shield | meter pill |
| 2 | SWORD | starter | melee | ∞ | act_sword | cooldown radial on button |
| 3 | LONGBOW | Common | charge | 5 | act_aim | reticle + charge ring, 5 pips |
| 4 | FIREBALL | Common | throw | 2 | act_throw | arc preview, 2 pips |
| 5 | SLAM HAMMER | Epic | melee AOE | 3 | act_slam | floor telegraph ring, 3 pips |
| 6 | HOOKSHOT | Rare | charge | 3 | act_grapple | reticle, 3 pips |
| 7 | PHOENIX FEATHER | Rare | meter (fuel) | 1 tank | fx_feather | meter pill |
| 8 | LAUNCH PAD | Common | place | 1 | act_place | ghost pad + landing arc |
| 9 | GUST FAN | Common | meter (fuel) | 1 tank | act_wind | meter pill + cone preview |
| 10 | SWAP BLASTER | Epic | target | 1 | act_aim | target lock outline |
| 11 | TURBO SODA | Common | self | 1 | act_drink | buff chip with ring |
| 12 | BLACK HOLE BOMB | Epic | throw | 1 | act_throw | arc preview + radius ring |
| 13 | BANANA PEEL | Common | place | 2 | act_place | ghost peel, 2 pips |
| 14 | FREEZE RAY | Rare | target | 2 | act_aim | target lock outline, 2 pips |

R6 reference for every size below: avatar 5.0 studs tall (legs 2, torso 2×2×1, head 1), arm 1×2×1. "Held length" is tip to tip.

### 3.1 SHIELD — item #1 (canonical numbers for Lane C's meter base)

- **Model:** a heater shield (flat top, pointed bottom) **3.4 tall × 2.7 wide × 0.4 thick** — 68% of the avatar's height; raised in front it covers head to knees. Face: off-white #F4F6FA with a bevelled thick black rim (0.18), a big teal pillar-and-wave emblem in the centre, four gold rivets. Back: two brown straps on a dark wood panel. Held in the right hand (R6 grip), turned flat-forward when raised.
- **Control:** HOLD to raise, release to lower (PC: hold left mouse; mobile: hold the primary button; controller: hold R2). Raise/lower anim 0.12 s.
- **While raised:** immune to ALL knockback, pulls, swaps, freezes, slips and launches, from every side (360°), through the existing SOPShield/`CombatUtil.isProtected` path, toggled on raise and off on lower. Walk speed ×0.6, sprint off, jump ×0.8, cannot attack. Does **not** protect from the rising water or kill plane.
- **Meter (decision: RECHARGES, never expires):**
  - `MAX = 100` %. Full meter = **7.0 s** raised → drain **14.29 %/s** while raised.
  - Can only raise at **≥ 15 %** (no 1 % flicker-blocking).
  - Each blocked hit costs **8 %**; blocked explosion or Slam Hammer costs **15 %** (pressure breaks a turtle).
  - Recharge starts **1.25 s** after lowering at **12.5 %/s** (empty → full in 8 s).
  - Reaching 0 % = **BROKEN**: auto-lowers, **2.5 s** lockout, then recharges from 0 (so 10.5 s back to full).
  - The Tool stays all round (uses = 0). Duplicate grant = instant refill to 100 %.
  - Why recharge: a % bar that only goes down is a timer; a bar you manage is a skill. The 7 s cap, chip drain, slow walk and lockout stop it from making players un-knock-off-able.
- **GUI:** the meter pill (GUI-SYSTEM §6.14) with act_shield glyph; blue fill #3BA3FF; text "72%"; white flash on each block; red pulse under 20 %; diagonal moving stripes + "RECHARGING" while refilling; red hatched + "BROKEN 2.5" countdown when broken. Mobile: thin matching arc around the primary button. Shows while equipped.
- **VFX:** raised = the rim glows light blue (neon edge) and the whole character gets a faint white Highlight outline so everyone can SEE you're immune. Block = 12 white sparks at the hit point, shield wobbles 6° for 0.1 s, a small ink "BLOCK!" pop. Break = cracks swap in, 8 shards fly, shield greys out for the lockout. Full again = a shine sweeps across the face.
- **SFX:** raise (whoosh + metal thunk), low hum loop while up (vol 0.25), heavy clang on block (pitch 0.95–1.05 random), crack/shatter on break, soft ping at full.
- **Bots:** raise when an enemy within 10 studs winds up or a projectile is incoming and meter ≥ 40 %; hold 1.5–2.5 s; reaction delay 0.25–0.5 s, misses ~25 %.

### 3.2 SWORD — starter, everyone has it
- **Model:** **4.3 long**: blade 3.1 × 0.55 × 0.15 steel blue-grey with a lighter bevel line, gold crossguard 1.1 wide, dark leather grip 0.8, teal gem pommel. About the BedWars-ref proportion (blade ≈ torso + leg).
- **Numbers (v229):** knock 40, lift 0.45, cooldown 0.6, range 8, arc dot 0.25, max 2 targets.
- **VFX:** white crescent swing trail (0.15 s), impact star (fx_star4) at the hit, victim flashes white 0.08 s, 0.04 s hit-stop on the attacker's screen. **SFX:** whoosh on swing, thwack on hit, clang off a shield.
- **GUI:** none beyond a cooldown radial on the button.

### 3.3 LONGBOW
- **Model:** **4.4 tall** recurve bow, warm wood with white grip wrap, bright string; arrows 2.6 long with white fletching. Held left-hand as v101.
- **Numbers:** 5 arrows (was 3), draw 1.0 s, min 0.12, speed 60–175, knock 22–56, lift 0.32, cooldown 0.75.
- **GUI:** ui_reticle crosshair while drawing with a ring that fills with the draw; 5 pips. **VFX:** white arrow trail, arrow sticks + puff on hit. **SFX:** creak draw, twang, thunk.

### 3.4 FIREBALL
- **Model:** a **1.6-diameter** glowing orange orb with flame particles held in the palm (big enough to read in hand).
- **Numbers (v229):** 2 throws, wind-up 0.6 s, blast radius 9, push 24–50, lift 0.5. Owner immune.
- **GUI:** dotted arc preview while winding up (big help on mobile); 2 pips. **VFX:** fire trail; on landing an orange shock ring spreads on the ground out to exactly the 9-stud radius (shows the AOE), flame burst, camera shake within 20 studs. **SFX:** whoosh-crackle throw, deep boom.

### 3.5 SLAM HAMMER
- **Model:** **4.0 long**, head 1.8 × 1.1 × 1.1 steel with gold bands, thick wood handle.
- **Numbers:** 3 slams, wind-up 0.45 s (was 0.35 — the telegraph makes it dodgeable), radius 8 all around, knock 38 (was 40), lift 0.75, max 6 targets, cooldown 1.6. Owner immune.
- **GUI:** during wind-up a white ring on the floor shows the 8-stud reach; 3 pips. **VFX:** ground-crack decal, dust ring, shock ring. **SFX:** creak on wind-up, heavy BOOM.

### 3.6 HOOKSHOT (Grappling Hook + Fishing Rod in one)
- **Model:** **2.6-long** chunky launcher with a 3-prong steel claw; a visible chain Beam while flying.
- **Numbers:** 3 shots, speed 140, range ~100 studs (life 0.72). Hits a **pillar/ground** → reels YOU in (pull 80, climb 14, as Grappling Hook). Hits a **player** → yanks THEM toward you (push 32 toward you, lift 0.5, from Fishing Rod 26–36). Hits a shielded player → claw clanks off, shot spent.
- **GUI:** reticle; 3 pips. **VFX:** claw sparks on bite, chain whips. **SFX:** shoot clack, chain rattle loop while reeling, thunk on bite.

### 3.7 PHOENIX FEATHER
- **Model:** a **2.2-long** glowing orange-gold feather with ember particles.
- **Numbers:** fuel meter 100 % = 5 s of gliding. Hold while falling → fall speed capped at 9 (glide); tap while airborne = a flap (up 50) costing 20 %. Drains only while gliding/flapping; never refills. Empty = feather burns to embers (used-up moment).
- **GUI:** meter pill, orange fill, fx_feather glyph. **VFX:** ember trail + wing-shaped glow behind the back while gliding. **SFX:** soft wing whoosh per flap, low wind loop while gliding, fire puff when used up.

### 3.8 LAUNCH PAD
- **Model:** **4.0-diameter**, 0.6-tall springy pad: white top with a big teal arrow pointing the launch direction, black rim, visible coil spring.
- **Numbers (v229 JumpPad):** placed 3 ahead facing where you look, arms in 0.4 s, lasts 20 s, launches ANYONE ~50 studs (up 66, fwd 54). 1 per owner. An enemy launched off by your pad credits you.
- **GUI:** while holding, a ghost pad + dotted arc showing where you'd land. **VFX:** spring squash + white burst on launch, speed lines on the launched player. **SFX:** BOING.

### 3.9 GUST FAN
- **Model:** **2.4-tall** handheld fan: round blue cage 1.8 across, white blades that spin when used, white grip.
- **Numbers:** fuel meter 100 % = 3 s of blowing (hold to blow). Cone 22 studs, dot 0.72, a push of 9–17 every 0.45 s, lift 0.12 (steady, weak — a positioning tool, not a one-click kill). Owner immune.
- **GUI:** meter pill (light blue fill, act_wind glyph) + a faint cone outline on the floor while blowing. **VFX:** visible white wind streaks and swirling leaf flecks in the cone. **SFX:** whirr loop that pitches up while blowing; sputter when empty.

### 3.10 SWAP BLASTER
- **Model:** **2.4-long** retro ray gun, purple body, white fins, glowing tip.
- **Numbers (v229 Swapper):** 1 shot, range 120, cone 9°. Swaps your positions. Shielded target = fizzle, charge kept.
- **GUI:** the target under your cone gets a purple outline (Highlight) before you fire. **VFX:** purple beam, purple poof at both spots. **SFX:** zap + warp "vwoop".

### 3.11 TURBO SODA
- **Model:** a **1.5-tall** green soda can with a lightning label (big in the hand).
- **Numbers (v229 Energy Drink):** drink 0.75 s, 8 s of speed ×1.35 and jump ×1.5. Sprint pauses during it (no stacking).
- **GUI:** buff chip top-centre with the drink glyph and a ring that drains over 8 s. **VFX:** the can is crushed and tossed after drinking (visible), green speed lines and sparkles at the feet while active. **SFX:** can crack, gulp, power-up chime, fizz-out when it ends.

### 3.12 BLACK HOLE BOMB
- **Model:** a **1.5-diameter** dark purple orb with two glowing orbit rings.
- **Numbers (v229 Gravity Bomb):** 1 throw; pull everyone within 16 studs for 1.1 s (speed 21), then pop: radius 9, push 20–36, lift 0.6. Owner immune.
- **GUI:** arc preview + the 16-stud pull radius ring at the landing spot. **VFX:** swirling purple disc on the ground, a dark sphere with sparkles sucked inward, purple flash on the pop. **SFX:** wobbly suction loop, pop-boom.

### 3.13 BANANA PEEL
- **Model:** a **1.7-long** bright yellow peel with black outline-dark tips (readable from across a gap).
- **Numbers (v229):** 2 peels, life 30 s, slip 38, lift 0.15, stun 0.9, max 2 down. **Owner immune** (was "grace").
- **GUI:** ghost peel at the drop spot; 2 pips. **VFX:** the victim's legs fly up, slide streak. **SFX:** squish on drop, cartoon slip "wheee" + squeak.

### 3.14 FREEZE RAY
- **Model:** **2.6-long** icy blaster, white body with pale-blue crystal coils.
- **Numbers (v229):** 2 zaps, range 45, cone 12°, frozen 1.5 s (can't move, jump or use items), the next hit shatters the ice for ×1.4 push. Shielded target = fizzle, charge kept.
- **GUI:** target outline (pale blue); 2 pips. **VFX:** ice beam, a clear ice block forms around the victim with cracks growing as it thaws, shards on shatter. **SFX:** crackle zap, crystallise, shatter.

## 4. Mobile glyph map (Lane C ActionHUD: ItemDefs `ui.action`)

shield → act_shield · sword → act_sword · aim (Longbow, Swap Blaster, Freeze Ray) → act_aim · throw (Fireball, Black Hole Bomb) → act_throw · slam → act_slam · grapple (Hookshot) → act_grapple · feather → fx_feather · place (Launch Pad, Banana Peel) → act_place · wind → act_wind · drink → act_drink · fallback → act_use. Asset ids: night/ICON-IDS.json.

## 5. Size table (R6 = 5 studs tall)

| Item | Held length / size (studs) | vs avatar |
|---|---|---|
| Shield | 3.4 × 2.7 × 0.4 | 68 % of height |
| Sword | 4.3 long | 86 % |
| Longbow | 4.4 tall | 88 % |
| Slam Hammer | 4.0 long | 80 % |
| Hookshot | 2.6 long | 52 % |
| Freeze Ray | 2.6 long | 52 % |
| Swap Blaster | 2.4 long | 48 % |
| Gust Fan | 2.4 tall | 48 % |
| Phoenix Feather | 2.2 long | 44 % |
| Turbo Soda | 1.5 tall | 30 % (≈ head-and-a-half) |
| Fireball | 1.6 diameter | 32 % |
| Black Hole Bomb | 1.5 diameter | 30 % |
| Banana Peel | 1.7 long | 34 % |
| Launch Pad (placed) | 4.0 across | — |

Models: night/models/ (FBX + OBJ per item, 1 Blender unit = 1 stud — import with Studs as the file unit; exported Y-up; the hand grip is at the origin; swords, hammer, bow, feather, fan point up (+Y); the three guns' barrels point forward (−Z); one mesh per flat colour, with the hex colour in each part's name). Lineup render: night/items-lineup.png. Details: night/models/README.md.

## 6. For the item worker
- Delete every Tool in ServerStorage.Items and every ItemDefs entry, then add these 14 (ItemDefs keys: Shield, Sword, Longbow, Fireball, SlamHammer, Hookshot, PhoenixFeather, LaunchPad, GustFan, SwapBlaster, TurboSoda, BlackHoleBomb, BananaPeel, FreezeRay), each with `ui = { action = "...", rarity = "...", verb = "..." }`.
- BotAI reads ItemDefs; keep each item's `bot` table (from its ancestor) so bots can use the new roster.
- Remove the 312 deleted items' SelfAffect/ShortDesc/Sounds entries; keep the sound ids the kept items use.
- The Items view in the Inventory/Index should list exactly these 14 with their icons and verb lines.

---

## Appendix A — every item in v229 (326)

| # | Item (ItemDefs key) | Kind | Uses | What it does (its own description) | Biggest part (studs) | Verdict / why |
|---|---|---|---|---|---|---|
| 1 | Bow | charge | 3 | Hold to draw, release to shoot. 3 arrows; a full draw flies far and hits hard. | 4.13 | KEEP → #3 LONGBOW |
| 2 | Sword | melee | 0 | Click to swing. Knocks back anyone in front of you. | 2.94 | KEEP → #2 SWORD (starter, bigger) |
| 3 | EnergyDrink | self | 1 | Drink it: run 35% faster and jump 50% higher for 8 s. | 1.16 | KEEP → #11 TURBO SODA |
| 4 | Shield | self | 1 | Raise it: nothing can push, pull or swap you for 4 s. | 2.57 | KEEP IDEA → #1 SHIELD (rebuilt as a meter item) |
| 5 | Swapper | target | 1 | Aim at someone and click to swap places with them. | 1.55 | KEEP → #10 SWAP BLASTER |
| 6 | Snowball | throw | 6 | Throw it! Six small pushes. Chain a few to knock someone off. | 0.90 | cut: six chip pushes nobody notices landing |
| 7 | Fireball | throw | 2 | Throw it: it explodes where it lands and blasts everyone nearby away. | 1.37 | KEEP → #4 FIREBALL |
| 8 | KnockbackStick | melee | 4 | Four big smacks. Whoever you hit goes flying. | 2.90 | cut: Sword with bigger numbers |
| 9 | TeleportPearl | throw | 1 | Throw it and you teleport to wherever it lands. | 0.92 | cut: teleport-to-landing makes knock-offs undoable |
| 10 | BaseballBat | melee | 5 | A slow, wide home-run swing that hits everyone around the front. 5 hits. | 4.07 | cut: Sword with a wider arc |
| 11 | BoxingGlove | melee | 6 | Punch: you lunge forward a few studs and knock them back. 6 punches. | 1.12 | cut: Sword with a lunge |
| 12 | Slingshot | charge | 8 | Quick little shots: 8 pebbles that sting. Hold to pull back further. | 1.86 | cut: a weaker Bow |
| 13 | Feather | self | 1 | For 7 s you float down slowly and can flap (jump in mid-air) 3 times: enough to fly back after a knock. | 2.00 | KEEP → #7 PHOENIX FEATHER |
| 14 | FryingPan | melee | 6 | BONG. 6 bonks, and while you hold it, shots from the front bounce off the pan. | 1.59 | cut: Sword with a gimmick |
| 15 | BearTrap | place | 1 | Set it down. The first enemy who steps on it is stuck in place for 1.6 s. | 2.90 | cut: invisible stun trap |
| 16 | TNT | place | 1 | Light it and drop it: 5 s later it blows everyone near it away. Watch the countdown! | 1.22 | cut: fuse explosive, overlaps Fireball/Black Hole |
| 17 | RocketLauncher | charge | 2 | Two rockets that fly straight and explode on impact. | 3.51 | cut: second explosive ranged; Fireball covers it |
| 18 | GoldenApple | self | 1 | Eat it: for 6 s every item hit pushes you only half as far. | 0.96 | cut: half-knockback, overlaps SHIELD |
| 19 | ThrowingAxe | throw | 2 | Two heavy spinning axes. Hold to wind up: a full throw hits nearly as hard as a full bow shot. | 2.37 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 20 | BananaPeel | place | 2 | Drop it (2 peels). Whoever steps on one slips and slides forward, maybe right off the edge. | 1.43 | KEEP → #13 BANANA PEEL |
| 21 | Spear | melee | 5 | Long reach, narrow thrust: poke people off from further away than any other melee. 5 landed hits. | 6.19 | cut: Sword with longer reach |
| 22 | Hammer | melee | 3 | Raise it and SLAM: everyone around you (every side, 8 studs) gets popped up and away. 3 slams, slow wind-up. | 2.85 | KEEP → #5 SLAM HAMMER |
| 23 | SmokeBomb | throw | 1 | Throw it: a thick smoke cloud for 6 s. Nobody inside can see out, and it hides whoever is in it. | 0.91 | cut: hides the action, bad on mobile |
| 24 | IceWand | charge | 3 | 3 fast frost bolts. A hit gives a small push and slows them to 60% speed for 2.5 s. | 2.05 | folded into #14 FREEZE RAY; cut |
| 25 | Boomerang | throw | 3 | Throw it and it curves back to where you threw it from, hitting people on the way out AND on the way back. 3 throws. | 2.16 | cut: clever, but the return path reads as a bug |
| 26 | FishingRod | charge | 3 | Cast the bobber. Hook someone and you YANK them toward you, right off their pillar if they're across the gap. 3 casts. | 3.12 | KEEP → #6 HOOKSHOT (yank-enemy half) |
| 27 | RubberChicken | melee | 8 | SQUEAK. 8 bonks that pop people high in the air. Not far, but very funny near an edge. | 1.90 | cut: a reskin of the Sword swing with slightly different numbers |
| 28 | JumpPad | place | 1 | Set it down facing where you look. Step on it to launch ~50 studs that way: enough to reach the next pillar from your edge. | 2.58 | KEEP → #8 LAUNCH PAD |
| 29 | GrapplingHook | charge | 3 | Fire the claw: wherever it bites you get reeled in. Cross the gap, or save yourself after a knock. 3 shots. | 1.75 | KEEP → #6 HOOKSHOT (pull-yourself half) |
| 30 | GravityBomb | throw | 1 | Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out. | 1.21 | KEEP → #12 BLACK HOLE BOMB |
| 31 | BubbleWand | charge | 2 | Blow a slow bubble. Catch someone and they float away inside it for 2 s, helpless. 2 bubbles. | 2.44 | cut: 2 s helpless float feels unfair |
| 32 | WindFan | gust | 2 | Click for a 2 s gust: everyone in front of you is blown back. Turn to aim it. 2 gusts. | 1.62 | KEEP → #9 GUST FAN |
| 33 | Magnet | target | 2 | Point it at someone: STEAL the item they're holding and yank them toward you. 2 uses. | 1.42 | cut: yank idea lives in HOOKSHOT |
| 34 | PortalPads | throw | 2 | Throw 2 portals (blue, then orange). Walk into one, come out of the other. Anyone can use them! | 2.37 | cut: confusing, anyone can use them |
| 35 | LightningStaff | target | 2 | Point and click: lightning strikes them and JUMPS to people standing near them. 2 bolts. | 4.22 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 36 | MirrorShield | self | 1 | Raise it for 4 s: shots that hit you from the front BOUNCE BACK at whoever fired them. | 2.28 | folded into #1 SHIELD (block sparks); cut |
| 37 | Lasso | charge | 2 | Rope someone: for 2 s they're on a leash. Walk away and they get dragged with you. 2 throws. | 2.25 | cut: yank idea lives in HOOKSHOT |
| 38 | ShrinkRay | target | 2 | Zap someone tiny for 6 s: harder to hit, but every hit sends them 1.5x as far. 2 zaps. | 1.39 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 39 | GlueBomb | throw | 2 | Splat a puddle of glue: anyone in it is slowed way down and can't jump for 6 s. 2 bombs. | 0.87 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 40 | ThunderDrum | pulse | 2 | BOOM: a shockwave around you stuns everyone close for a moment and knocks them back. 2 beats. | 2.13 | folded into #5 SLAM HAMMER (360° shockwave); cut |
| 41 | BalloonBunch | self | 1 | 3 balloons lift you up and you can drift across the gap for 7 s. Every hit you take pops one. | 2.12 | cut: recovery overlap |
| 42 | DecoyDummy | place | 1 | A dummy with your name on it. Bots chase it instead of you, and it blows up in confetti when an enemy gets close. | 3.42 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 43 | Cannon | place | 1 | Set down a cannon: it turns to the nearest enemy and fires 3 cannonballs on its own. | 2.53 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 44 | Trampoline | place | 1 | Set it down and jump on: each bounce in a row goes higher. Anyone can bounce on it. Lasts 20 s. | 4.12 | folded into #8 LAUNCH PAD; cut |
| 45 | FreezeRay | target | 2 | Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying. 2 zaps. | 1.69 | KEEP → #14 FREEZE RAY |
| 46 | HoneyPot | throw | 2 | Hit someone with honey: sticky hands, they can't use ANY item for 4 s. 2 pots. | 1.17 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 47 | CloudJar | place | 2 | Puff out a cloud you can stand on, even over the void. Falling? It goes right under you. 2 clouds, 7 s each. | 0.90 | cut: second recovery item |
| 48 | Hourglass | self | 1 | Flip it and you rewind to where you were 3 seconds ago. Knocked off? Flip back onto your pillar. | 1.56 | cut for now: rewind next to Feather makes knock-offs too easy to undo |
| 49 | WreckingBall | melee | 4 | A slow, heavy swing that smashes right through a raised Shield. 4 hits. | 2.28 | cut: a reskin of the Sword swing with slightly different numbers |
| 50 | PogoStick | self | 1 | Ride it for 6 s: you bounce non-stop and move faster. Land on someone to stomp them. | 4.59 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 51 | RocketBoots | self | 1 | Blast off, then slam down up to 18 studs ahead: everyone near where you land gets blown away. | 1.36 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 52 | Pinata | place | 1 | Set it down: it bursts into 5 candy bombs that rain down all around it. | 2.95 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 53 | BeeHive | self | 1 | Shake it: 3 angry bees chase the nearest enemies and sting them (a push and a slow). They follow! | 1.51 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 54 | Anvil | target | 2 | Point at someone: an anvil drops on that spot a moment later (stun + knock). Watch for the shadow! 2 drops. | 1.62 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 55 | SpringBoxingGlove | place | 1 | Set down a box facing where you look: anyone who walks in front of it gets PUNCHED. 3 punches. | 1.63 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 56 | SlipperyPotion | throw | 2 | Smash it: a patch of ice for 8 s. Anyone on it slides the way they were going and can barely steer. 2 potions. | 1.13 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 57 | MagicCarpet | self | 1 | Fly for 6 s: the carpet carries you forward wherever you face, level, right over the gap. A hit knocks you off. | 2.00 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 58 | TornadoCloud | place | 1 | Let a tornado loose: it wanders off the way you face for 6 s and flings anyone it touches up and away. | 4.00 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 59 | Megaphone | gust | 2 | BOO! Everyone in front of you panics and runs away from you for a moment, maybe right off the edge. 2 shouts. | 1.19 | cut: a reskin of the Wind Fan cone push |
| 60 | Kite | self | 1 | 8 s of gliding: in the air you sink slowly and sail forward fast. Jump off and sail across the gap. | 2.89 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 61 | InkBottle | throw | 2 | Hit someone with ink: their screen is splattered black for 3 s. 2 bottles. | 0.90 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 62 | GhostPotion | self | 1 | Turn almost invisible for 5 s: no name tag and bots lose you. Using an item or getting hit shows you. | 1.40 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 63 | BowlingBall | roll | 2 | Bowl it along the ground: it knocks over everyone in its lane. STRIKE! 2 balls. | 1.40 | cut: one-off gimmick; overlaps others |
| 64 | HotPotato | throw | 1 | It sticks to whoever it hits and explodes 4 s later. They can pass it by touching someone! | 0.95 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 65 | Jetpack | dash | 3 | 3 blasts: each one rockets you the way you look, even in mid-air. Cross the gap or save yourself. | 1.48 | cut: one-off gimmick; overlaps others |
| 66 | Umbrella | self | 1 | Open it for 4 s: plow into people to shove them along, shots from the front bounce off, and you float down slowly. | 2.69 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 67 | SnowGlobe | throw | 1 | Smash it: a glass dome rises there for 6 s. Nobody gets in or out and shots bounce off. Trap them, or hide. | 0.92 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 68 | Bubblegum | self | 1 | Blow a giant gum bubble round you: anyone who touches it bounces off, hits on you are halved. Pops after 2 hits. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 69 | YoYo | yoyo | 6 | Flick it out where you look: on the way out it knocks people away, on the way back it drags them to you. 6 flicks. | 0.80 | cut: one-off gimmick; overlaps others |
| 70 | GravityRemote | self | 1 | Click: everyone near you goes floaty for 5 s. Low gravity, and every hit sends them 1.35x as far. | 1.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 71 | MysteryBox | self | 1 | Open it and take your chances: a blast, invisibility, a gum bubble, a speed rush... or a rocket ride straight up. | 1.13 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 72 | Boombox | place | 1 | Set it down and drop the bass: on every beat everyone near it hops and stumbles away from it. 4 beats. | 1.48 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 73 | CaltropBag | throw | 2 | Scatter spikes where it lands. Anyone who steps on one trips, flung the way they were running. 2 bags. | 1.04 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 74 | StickyHand | throw | 3 | SPLAT! It sticks to their face: their controls go backwards for 3 s. Short range. 3 slaps. | 1.29 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 75 | TeleportRemote | remote | 2 | Click to drop a beacon. Click again to beam the nearest enemy right onto it. Set a trap! | 0.92 | cut: one-off gimmick; overlaps others |
| 76 | Mushroom | self | 1 | Eat it and GROW for 6 s: you barely budge when hit, and everything you hit flies 1.3x as far. | 0.94 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 77 | Whistle | self | 1 | TWEET! Red light: everyone near you must freeze for 2 s. Whoever moves gets blown away. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 78 | Lantern | self | 1 | Light it: snuffs out every buff on enemies near you (shields, ghosts, bubbles...) and clears every curse on you. | 0.85 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 79 | Buzzsaw | throw | 2 | Fling the saw blade: it flies flat and ricochets off walls and floors up to 3 times. 2 blades. | 1.18 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 80 | SpringShoes | self | 1 | 10 s of spring shoes: jump again in mid-air, up to 3 extra jumps. Knocked off? Hop back! | 1.30 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 81 | Bolas | throw | 2 | Whirl and throw: it wraps round their legs and they topple over for a moment. 2 throws. | 1.26 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 82 | Drill | drill | 2 | Hold it to someone: 1.5 s of drilling grinds them backward, step after step. 2 charges. | 1.04 | cut: one-off gimmick; overlaps others |
| 83 | Pie | throw | 2 | Pie in the face! The item in their hand goes flying, gone. Empty-handed? A bigger shove. 2 pies. | 1.03 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 84 | LeafBlower | gust | 1 | 2 s of SUCK pulls everyone in front toward you, then it flips to BLOW: one big blast in their face. | 1.60 | folded into #9 GUST FAN; cut |
| 85 | WaterBalloon | throw | 3 | SPLOOSH! Soaks everyone in the splash for 6 s: slower, and Freeze Ray, Thunder Drum and Lightning hit them way harder. 3 balloons. | 0.80 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 86 | Dice | throw | 2 | Roll the dice! 1 is a dud, 2-5 blast harder the higher it rolls, and a 6 is a huge blast that stuns. 2 rolls. | 0.90 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 87 | FireworkRocket | throw | 2 | Light it and let go: whoever it hits rides it up into the sky, then BOOM, fireworks fling them away. 2 rockets. | 0.80 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 88 | ClockBomb | place | 1 | Set it down: 3 s later TIME STOPS around it. Everyone near it is frozen in time for 2.5 s, even mid-air. | 0.96 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 89 | Plunger | target | 2 | Suction onto someone right in front of you, hoist them over your head, then THROW them where you face. 2 grabs. | 1.10 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 90 | HarpoonGun | charge | 2 | Fire the harpoon: it skewers the first person it hits, carries them along, then pins them in place. 2 shots. | 1.36 | cut: a reskin of the Bow/Slingshot draw |
| 91 | ToyHammer | melee | 8 | Squeak! Bonk the same person 3 times in a row: each bonk hits harder, and the third is a HOME RUN. 8 bonks. | 1.40 | cut: a reskin of the Sword swing with slightly different numbers |
| 92 | CrystalShard | throw | 2 | Throw it: a crystal wall bursts out of the ground there, launching anyone on the spot. Blocks people and shots for 6 s. 2 shards. | 0.80 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 93 | PaintBucket | place | 1 | Splash a paint trail ahead of you for 10 s: you ZOOM on your paint, everyone else is slowed to half speed on it. | 0.97 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 94 | ChiliPepper | self | 1 | Eat it: you're on fire for 5 s. Anyone close gets burned away, and melee hits on you burn the attacker instead. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 95 | IceCreamCone | throw | 3 | Each hit stacks a scoop on their head: slower, then no jumping, and 3 scoops topples them over. 3 cones. | 0.80 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 96 | SpikedShell | self | 1 | Let it go: the shell hunts down whoever is FARTHEST from you and slams into them. No aiming needed. | 1.16 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 97 | Gong | place | 1 | Set it down: it BONGS 3 times, and every bong silences everyone near it (no items for 2 s). | 1.39 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 98 | MagnifyingGlass | target | 2 | Focus the sun on someone: the beam heats them up and after 1.3 s they POP. Hide or get away to escape. 2 uses. | 1.31 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 99 | Watermelon | throw | 1 | A heavy lob: SMASH! A splash where it lands, and 4 slices fly out in a cross, bowling over anyone in their way. | 1.38 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 100 | FishingNet | self | 1 | Hold the net up for 3.5 s: shots from the front get CAUGHT, and you get that item to use yourself. | 1.76 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 101 | ConfettiCannon | confetti | 2 | POP! Confetti blasts everyone in front away, and the kick launches YOU backward. Party AND a rocket jump. 2 pops. | 1.25 | cut: one-off gimmick; overlaps others |
| 102 | Anchor | self | 1 | Drop anchor: chained to this spot for 6 s. Get knocked away and the chain stops you and hauls you back. | 1.15 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 103 | RubberDuck | place | 1 | Set it down: SQUEAK! 3 times, and every squeak makes everyone near it waddle over to the duck. Put it by the edge. | 1.17 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 104 | CactusPot | place | 1 | Plant a cactus for 15 s: anyone who touches it gets PRICKED and bounces off. Block a path, guard your edge. | 1.26 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 105 | GardenRake | place | 1 | Leave it in the grass. Whoever steps on it gets WHACKED in the face and stumbles around DIZZY for 2.5 s. | 1.60 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 106 | DiscoBall | place | 1 | DANCE PARTY! It floats up and spins for 5 s: everyone under it dances side to side on the beat. Near an edge... | 0.99 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 107 | Toaster | throw | 3 | POP! 3 slices of toast fly out in a spread. One is a nudge, all 3 at close range is a big shove. 3 pops. | 1.27 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 108 | PaperAirplane | throw | 2 | A sneaky glider: it flies THROUGH people and nudges every one, and Shields, Mirrors and Nets can't stop it. 2 planes. | 1.31 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 109 | RollingPin | melee | 5 | Bonk! They fall flat and ROLL along the ground like dough for a second. Roll them right off the side. 5 bonks. | 1.90 | cut: a reskin of the Sword swing with slightly different numbers |
| 110 | Sponge | self | 1 | Soak up hits for 6 s (you barely move). Then SQUEEZE: a splash blasts everyone near, harder for every hit it soaked. | 1.07 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 111 | Pufferfish | throw | 2 | Whoever it hits PUFFS UP: they float away helpless for 2 s, and their spikes prick anyone near them. 2 fish. | 1.20 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 112 | HockeyStick | throw | 3 | SLAPSHOT! The puck skims fast and flat, and every hit RICOCHETS it to the next nearest person (3 hits). 3 shots. | 1.62 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 113 | UFOToy | target | 1 | Beam them up! The UFO lifts them, flies them the way YOU face for 1.6 s, then drops them. Steer them off. | 1.46 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 114 | ParachutePack | self | 1 | Strap it on for 20 s: get knocked off and it opens by ITSELF, lifts you and glides you back to your spot. One save. | 1.06 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 115 | TennisRacket | melee | 6 | Swing to smack people, and any shot flying at you gets batted BACK the way you swing (it's yours now). 6 hits. | 1.17 | cut: a reskin of the Sword swing with slightly different numbers |
| 116 | Snail | place | 1 | Set it down: the snail creeps after the nearest enemy for 20 s. Slow, but if it ever reaches them: BOOM. | 1.46 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 117 | Jelly | place | 1 | A wobbly jelly cushion for 15 s: anyone who gets knocked into it is CAUGHT and stops dead. Guard your edge. | 1.22 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 118 | Popsicle | self | 1 | Eat it: every other item you're carrying gets +1 use and is ready right now. Save it for your best item. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 119 | Lightbulb | self | 2 | FLASH! Everyone near you who's LOOKING at you is blinded for 2 s (bots can't aim). Anyone facing away is safe. 2 flashes. | 0.83 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 120 | BubbleTea | self | 1 | Drink it: for 8 s you auto-spit a boba pearl at the nearest enemy every 0.8 s, while you use your other items. | 1.21 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 121 | SprayCan | gust | 2 | Pepper spray! Everyone in the mist sneezes 3 times, and every ACHOO jolts them backward. 2 sprays. | 1.12 | cut: a reskin of the Wind Fan cone push |
| 122 | Trumpet | gust | 2 | TOOT! A ring of sound rolls out all around you and knocks over whoever it reaches. Jump over it to dodge. 2 toots. | 1.79 | cut: a reskin of the Wind Fan cone push |
| 123 | BombBag | throw | 2 | Throw it and it sits there as a LAND MINE for 20 s: the first enemy who comes close sets it off. BOOM. 2 bags. | 1.10 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 124 | PinballFlipper | place | 1 | Set it down: for 15 s it FLIPS anyone who comes close and swats shots back at whoever fired them. | 1.42 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 125 | MushroomPad | place | 1 | A homing bounce pad: step on it and you're launched onto the nearest other person, and the landing STOMPS them. | 1.20 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 126 | Bell | self | 2 | DING! Whoever hit you last (10 s) gets a ghost bell slammed on them, wherever they are. Nobody? It rings the nearest enemy. 2 rings. | 0.96 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 127 | PizzaSlice | throw | 2 | Splat! Cheese strings them to the nearest OTHER person: they're yanked together and BONK each other away. 2 slices. | 1.11 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 128 | WaterGun | gust | 1 | A 3 s water stream: keep it on someone and the push builds and builds. Soaks them too (combo item). | 1.23 | cut: a reskin of the Wind Fan cone push |
| 129 | FeatherDuster | melee | 5 | A huge SWISH that sweeps everyone in front of you SIDEWAYS, all the same way (alternates). Dust them off the edge. 5 swishes. | 1.23 | cut: a reskin of the Sword swing with slightly different numbers |
| 130 | TreasureChest | place | 1 | A MIMIC: it looks like loot. The first enemy who walks up gets CHOMPED, then spat out the way it faces. Aim it at the edge. | 1.15 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 131 | Snowman | place | 1 | A frosty snowman (10 s): stand near it and you get slower and slower, and after 2.5 s you FREEZE SOLID. | 1.42 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 132 | Frisbee | throw | 2 | A long floaty throw. HIT someone and it comes right back to you (you keep the throw). Miss and it's gone. 2 discs. | 1.08 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 133 | SlimeBlob | throw | 2 | Splorp! The slime rides their head and makes them HOP around randomly for 4 s, whatever they do. 2 slimes. | 1.15 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 134 | RainCloud | place | 1 | A storm cloud chases the nearest enemy for 8 s and rains on them (soaked, slow, no jumping). Then ZAP! | 1.29 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 135 | Cupcake | self | 1 | Eat it: for 5 s anyone you bump into is STUCK to you and dragged along. Then they all fly off. Walk them to the edge. | 0.85 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 136 | HairDryer | gust | 2 | Hot air LIFTS the person in front of you and floats them along while you keep it on them. Float them over the void, then let go. 2 blasts. | 0.83 | cut: a reskin of the Wind Fan cone push |
| 137 | KettleBell | throw | 2 | Ball and chain! For 5 s they drag it: slow, no jumping, and too heavy for Jetpacks, Balloons, Kites and other flying items. 2 bells. | 0.90 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 138 | RollerSkate | self | 1 | Skate for 8 s: you're FAST, and anyone you skate into gets RAMMED. The faster you go, the harder they fly. | 1.12 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 139 | FlySwatter | melee | 5 | SWAT! Anyone in the air gets SPIKED straight down. On the ground they're SQUASHED flat for a second. 5 swats. | 0.96 | cut: a reskin of the Sword swing with slightly different numbers |
| 140 | BirthdayCake | self | 1 | Make a wish: 5 candle flames circle you for 7 s. Anyone who touches one gets burned away. Time the gaps! | 1.08 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 141 | Sunflower | place | 1 | Plant it (15 s): standing near it, your hits knock 1.35x as far and hits on you only 0.7x. Hold your spot in the sun. | 1.35 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 142 | Pillow | melee | 4 | Whump! They get drowsy, then fall ASLEEP for 2 s. Hit a sleeper and they wake up flying (x1.5). 4 whumps. | 1.48 | cut: a reskin of the Sword swing with slightly different numbers |
| 143 | AlarmClock | throw | 2 | It clings to them for 6 s: every time they use an item, RRRING, it jolts them away. 2 clocks. | 0.80 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 144 | CrystalBall | self | 1 | Foresight (10 s): the next hit on you is DODGED, you blink sideways out of the way and it misses. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 145 | SpinningTop | place | 1 | Spin it: everyone within 10 is swept round and round it for 3.5 s, then FLUNG off in every direction. | 0.99 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 146 | Cymbals | gust | 2 | CRASH! Everyone near you staggers back and is RATTLED for 6 s: their items recharge twice as slowly. 2 crashes. | 1.27 | cut: a reskin of the Wind Fan cone push |
| 147 | MagicWand | target | 2 | Hex someone for 5 s: every hit THEY land backfires and knocks THEM instead. 2 hexes. | 1.62 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 148 | Lollipop | self | 2 | Spin the swirl: everyone looking at you is hypnotized for 3 s and copies every step you take. Lead them off the edge. 2 spins. | 1.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 149 | PiggyBank | melee | 3 | The longer you wait between swings, the harder it hits (+18% per second, up to x2.5). Save up, then SMASH. 3 swings. | 1.02 | cut: a reskin of the Sword swing with slightly different numbers |
| 150 | ChessKnight | self | 3 | Hop in an L like a chess knight (2 forward, 1 to the side, toward the nearest enemy) and land with a STOMP. 3 hops. | 1.05 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 151 | TopHat | self | 1 | Vanish into the hat for 2.5 s (nothing can touch you), then TA-DA! Pop out in a burst that blasts everyone near. | 1.10 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 152 | TrafficCone | place | 1 | Two cones with caution tape between them (20 s): anyone who runs into the tape TRIPS and tumbles the way they were going. | 1.06 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 153 | Spyglass | target | 2 | Spot someone from across the map: they glow for everyone for 8 s and every hit on them knocks 1.4x as far. 2 spots. | 1.16 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 154 | Vacuum | gust | 1 | Hoover up enemy traps and gadgets in front of you (and shots flying at you), then spit the junk out in one big blast. | 0.86 | cut: a reskin of the Wind Fan cone push |
| 155 | LavaLamp | place | 1 | For 4.5 s it lobs lava blobs all around, aimed at nearby enemies. Each splat knocks away whoever it lands on. | 0.80 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 156 | BowlingPin | place | 1 | Set it down: the first enemy who bumps it TOPPLES, falling onto everyone next to them: a domino chain. STRIKE! | 1.26 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 157 | ToyRobot | place | 1 | Wind it up: it marches straight ahead for 8 s and BULLDOZES anyone in its way along with it. It doesn't stop at the edge. | 0.89 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 158 | Shovel | self | 2 | Dig down and tunnel under the nearest enemy (untouchable while underground), then ERUPT under their feet and launch them. 2 digs. | 1.45 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 159 | Saxophone | target | 2 | Play a riff that gets stuck in their head. It's CONTAGIOUS: anyone near them catches it. When it ends, BWAMP: harder for every person who caught it. 2 riffs. | 1.34 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 160 | GlowStick | self | 1 | Crack it: for 6 s you leave a glowing light trail behind you. Anyone who touches it gets ZAPPED away. Cut them off! | 1.25 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 161 | HotDog | place | 1 | Squirt a mustard stripe ahead of you: for 10 s it's a CONVEYOR BELT that carries enemies to the far end. Aim it at the edge. | 1.22 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 162 | Bucket | throw | 2 | It lands over their head for 5 s: they can barely see, and everything they aim goes off in a random direction. 2 buckets. | 0.88 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 163 | TeddyBear | place | 1 | Sit your teddy down somewhere safe (15 s). The next hit on you, the TEDDY goes flying instead and you pop up where it was. | 1.16 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 164 | FoamFinger | self | 1 | GO TEAM! For 10 s every hit you land (any item) pumps up the crowd: +20% knockback per hit, up to 2x. | 1.18 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 165 | Accordion | self | 3 | SQUEEZE! The bellows clap shut on anyone at your SIDES (left and right) and squeeze them out forward. 3 squeezes. | 1.28 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 166 | WateringCan | self | 1 | Water your feet: a beanstalk shoots you 14 studs up onto a leafy platform for 8 s, flinging off anyone next to you. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 167 | FireExtinguisher | gust | 1 | 2.5 s of foam: it shoves everyone in front, and the kick pushes YOU backward like a rocket. Turn around and ride it across a gap. | 1.22 | cut: a reskin of the Wind Fan cone push |
| 168 | Guitar | self | 3 | SMASH it down: a shockwave rips along the ground in a straight line ahead and launches everyone on it. 3 smashes. | 1.40 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 169 | Wrench | self | 2 | BONK whoever is in front, and RE-WIRE every enemy gadget near you (mines, cactus, robots, chests...) to work for YOU. 2 uses. | 1.01 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 170 | Donut | throw | 2 | Ring toss! It lands round their neck: the NEXT item they try to use, the donut eats it (wasted). 2 donuts. | 0.84 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 171 | Skateboard | place | 1 | Leave it lying around: the first enemy who steps on it RIDES it away at top speed, straight ahead. Point it at the edge. | 2.08 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 172 | Pumpkin | target | 2 | Pop a pumpkin over their head for 6 s: they're YOUR prey. Nobody else can knock them, but your hits knock them 1.6x as far. 2 uses. | 1.18 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 173 | Fishbowl | throw | 2 | SPLOOSH: goldfish memory. For 3 s they can't use items, and their whole hotbar gets SHUFFLED. 2 bowls. | 1.10 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 174 | GolfClub | throw | 3 | Hold and release to DRIVE a golf ball: the farther it flies before it hits, the harder it hits. Long drive = HOLE IN ONE. 3 balls. | 1.29 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 175 | PaintRoller | melee | 4 | Roll right over them: painted FLAT for 4 s, slow, and so light every hit sends them 1.7x as far. 4 rolls. | 0.96 | cut: a reskin of the Sword swing with slightly different numbers |
| 176 | Mailbox | target | 2 | Return to sender: they're boxed up and shipped back to wherever they were 4 s ago. Undo their escape. 2 uses. | 1.02 | cut: point-and-click gimmick; the effect is hard to read on the victim |
| 177 | CoffeeMug | self | 1 | ESPRESSO: for 8 s every item you use recharges twice as fast. Chain them! | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 178 | ButterflyNet | self | 2 | Swipe it at someone and STEAL their power-up (shield, golden apple, crystal ball, foam finger...). It's yours now. 2 swipes. | 1.65 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 179 | Seashell | gust | 1 | Blow the conch: a big wave rolls out in front of you and SURFS everyone it reaches along with it. | 0.86 | cut: a reskin of the Wind Fan cone push |
| 180 | Pickaxe | melee | 5 | A sturdy chop, and every hit has a 30% chance to STRIKE GOLD: a critical hit that knocks 2.6x as far. 5 chops. | 1.69 | cut: a reskin of the Sword swing with slightly different numbers |
| 181 | Tambourine | self | 2 | Skim it along the ground like a stone: it skips 4 times, JINGLE, bonking whoever is where it lands. 2 throws. | 1.16 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 182 | Crab | place | 1 | Set it down: it scuttles sideways back and forth, and anyone it PINCHES can only walk SIDEWAYS for 4 s. Crab walk! | 1.73 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 183 | Battery | self | 1 | STATIC: for 10 s every stud you run charges you up. Touch someone to discharge it all: the farther you ran, the harder they fly. | 1.09 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 184 | Sandwich | self | 1 | Eat it: 4 sandwich layers stack over you for 15 s. Each hit on you knocks a layer off instead, and only 35% of it gets through. | 1.05 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 185 | SatelliteDish | place | 1 | Set up the dish: for 14 s every shot you fire gets a satellite lock and CURVES onto the nearest enemy ahead. | 1.26 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 186 | CuckooClock | self | 1 | Wind it up: for 6 s your hits don't land, they're BOOKED. Then CUCKOO! Every booked hit lands at once, x1.25. | 0.98 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 187 | Pitchfork | melee | 4 | Fork them up and toss them OVER YOUR HEAD: they land far behind you. Stand with your back to the edge. 4 tosses. | 1.65 | cut: a reskin of the Sword swing with slightly different numbers |
| 188 | Penguin | place | 1 | A penguin bodyguard waddles beside you for 15 s and BELLY-SLIDES into any enemy who gets close. 3 slams. | 1.02 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 189 | Pinwheel | place | 1 | Plant it: an arm of wind sweeps round it like a clock hand for 10 s, shoving whoever it hits. Jump over it! | 1.63 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 190 | Candle | self | 1 | LIGHTS OUT: the whole map goes dark for everyone but you for 6 s. Only your candle glows. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 191 | FireflyJar | self | 1 | Pop the cork: the fireflies form a glowing BRIDGE 40 studs ahead of you for 8 s. Walk across the gap! | 0.84 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 192 | HotAirBalloon | self | 1 | Float up for 7 s and steer: whenever an enemy is below you, a sandbag drops on them. 3 bags. A hit pops the balloon! | 1.17 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 193 | GumballMachine | place | 1 | Set it down: for 8 s it shoots random gumballs at enemies. Red BONK, blue slow, green sticky, yellow POP, pink makes them light. | 0.80 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 194 | IceSkate | self | 2 | PIROUETTE: spin for 2.5 s. Anyone close who hits you while you spin gets spun away instead. 2 spins. | 0.94 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 195 | Catapult | place | 1 | Set it down: the first enemy who steps on it is flung into the sky and floats down slowly, helpless, for 3 s. Target practice! | 1.24 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 196 | Teapot | self | 2 | TEA PARTY: everyone near you has to SIT DOWN for a cup of tea. They can't move for 2 s. 2 pours. | 0.80 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 197 | Octopus | place | 1 | Set it down: its tentacles grab the nearest enemy, reel them in and HURL them toward the nearest edge. 3 throws. | 1.55 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 198 | CottonCandy | throw | 2 | SUGAR RUSH: they zoom off the way they're facing for 2 s, too fast to stop, then CRASH asleep for 1.5 s. 2 throws. | 1.17 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 199 | Tuba | self | 2 | OOM-PAH: the first note pulls everyone near you IN, the second BLASTS them away. 2 tunes. | 2.02 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 200 | RubiksCube | self | 1 | SCRAMBLE: twist it and everyone near you, you included, swaps places at random. Who ends up on the edge? | 0.97 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 201 | Kazoo | self | 2 | BZZZT: everyone near you gets the GIGGLES for 3 s and keeps freezing up laughing. 2 buzzes. | 1.11 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 202 | HamsterBall | self | 1 | Roll in a hamster ball for 6 s: the edge is a BOUNCY WALL for you (knocked toward the void? BOING, back you come). Bump people too. | 1.68 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 203 | ToyTrain | place | 1 | ALL ABOARD: the train chugs toward enemies for 8 s and HITCHES everyone it touches on behind it. End of the line: DERAIL! | 1.51 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 204 | Dartboard | place | 1 | BULLSEYE: for 12 s every hit you land sends them flying AT your dartboard. Reach it and they're STUCK on it like a dart. | 1.56 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 205 | Lighthouse | place | 1 | SEARCHLIGHT: its beam sweeps round for 12 s, 34 studs long. Anyone it passes is DAZZLED: frozen a moment and easier to knock. | 1.15 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 206 | YarnBall | throw | 2 | TANGLED: the yarn ties them to the nearest other enemy for 5 s. Knock one away and the other gets dragged along too. 2 throws. | 1.34 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 207 | Hedgehog | place | 1 | SPIKY SOCCER: a curled-up hedgehog (15 s). Enemies who touch it get PRICKED. Walk into it yourself to KICK it at them! | 1.28 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 208 | Popcorn | self | 1 | POPPIN': for 8 s, every time you LAND from a jump, POP! A burst of popcorn knocks away everyone near you. Hop hop hop! | 1.23 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 209 | Xylophone | self | 1 | MUSICAL CHAIRS: when the music stops, note spots appear (one fewer than players). Not on a spot in time? BLASTED. | 1.85 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 210 | Lawnmower | place | 1 | MOWING PATTERN: it mows an outward SPIRAL for 10 s. Anyone it runs over gets MOWED out of the way in a spray of grass. | 1.13 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 211 | Volcano | place | 1 | ERUPTION: it rumbles, then ERUPTS and launches everyone close. Then a lava pool spreads: stand in it and you get HOT FEET. | 1.71 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 212 | Sombrero | self | 1 | SIESTA SHADE: for 8 s nothing can slow, freeze, stun, glue or sleep you (and it shakes off what's on you). Too chill. | 2.30 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 213 | Scarecrow | place | 1 | DON'T TURN YOUR BACK: set it up (14 s). Any enemy near it who turns their back on it gets a BOO! and leaps the way they face. | 1.67 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 214 | FireHydrant | place | 1 | OPEN THE VALVE: 3 water jets (left, right, front) for 7 s. Anyone in a jet gets HOSED away along it. A water fence! | 1.26 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 215 | Harmonica | self | 2 | THE BLUES: a sad tune gives everyone near you the BLUES for 6 s: every hit they land only knocks half as far. 2 tunes. | 1.14 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 216 | RockingHorse | self | 1 | YEEHAW: ride for 7 s, faster. Every 1.2 s the horse BUCKS and kicks away anyone right BEHIND you. Nobody sneaks up on you. | 1.36 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 217 | Cauldron | place | 1 | RIBBIT: it bubbles for 2 s, then everyone near it turns into a FROG for 4 s: no items, and they keep HOPPING the way they face. | 1.70 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 218 | FlamingoFloat | self | 1 | POOL FLOATIE: for 8 s every hit just BOUNCES you up like a pool toy instead of knocking you away. Float back down safe. | 2.00 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 219 | BeachBall | throw | 3 | BEACH VOLLEY: it BOINGS them up. Throw it in the middle of a JUMP and it's a SPIKE: 2.2x the knock! 3 balls. | 1.47 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 220 | Snowboard | self | 1 | SHRED: 7 s on a snowboard, fast. Every hard turn you CARVE sprays snow out the side and shoves whoever is there. | 3.29 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 221 | TreasureMap | self | 1 | X MARKS THE SPOT: an X appears nearby for 10 s. Whoever reaches it FIRST (anyone!) gets GOLD RUSH: next 3 hits x1.6. Race! | 1.96 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 222 | WindupMouse | place | 1 | EEK! The wind-up mouse ZIPS from enemy to enemy (up to 5), and everyone it scurries under FLIPS up off their feet. | 1.16 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 223 | Maracas | self | 1 | FEEL THE RHYTHM: for 8 s a beat plays. Hits you land ON the beat knock 1.8x as far (off-beat a bit weaker). Time it! | 1.36 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 224 | TikiTorch | place | 1 | RING OF FIRE: a ring of flames closes in round the nearest enemy for 4 s (touch it, bounce back in). Then FWOOSH: blasted up. | 1.35 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 225 | Bagpipes | self | 2 | HIGHLAND FLING: grab the nearest enemy, SPIN them round you like a hammer throw, then let go the way you face. 2 flings. | 2.70 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 226 | TotemPole | place | 1 | THREE SPIRITS: FROG reels in the nearest enemy, BEAR roars everyone near away, EAGLE snatches the farthest into the sky. | 2.21 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 227 | Igloo | place | 1 | SNOWED IN: the igloo drops over the nearest enemy and seals them in for 2.5 s. Then it BURSTS and blasts everyone near away! | 2.30 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 228 | ToyShip | place | 1 | BROADSIDE: the pirate ship sails straight ahead for 8 s, firing cannons out of BOTH sides at anyone beside it. Sail it past them! | 1.91 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 229 | Windsock | place | 1 | CHANGING WINDS: for 10 s wind blows every enemy near it the way the sock points, and it swings round 90 degrees every 2.5 s. | 2.38 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 230 | Chopsticks | self | 2 | PLUCK & DUNK: pinch the enemy in front like a dumpling, lift them up high, then DUNK them down: the slam knocks everyone near away. 2 uses. | 1.61 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 231 | Bonsai | place | 1 | WHIPLASH: the bonsai GROWS for 10 s. The first enemy to come close gets whipped by a branch, and the longer it grew, the harder it snaps! | 1.43 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 232 | Gramophone | place | 1 | ECHO: put a record on. For 10 s every hit you land ECHOES 1.2 s later and hits them again (0.7x). One hit, two knocks! | 0.99 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 233 | RotaryPhone | place | 1 | CALL FORWARDING: for 8 s the next 2 hits on you are FORWARDED: the nearest OTHER enemy goes flying instead. It's for you! | 1.49 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 234 | Ladder | self | 2 | TIMBER! The ladder stands up and topples forward (11 studs). Everyone under it is PINNED for 1.5 s, then flipped up. 2 uses. | 2.40 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 235 | Mop | self | 3 | SWEEP UP: swish! Everyone in front of you is swept into ONE pile ahead and stuck there for a moment. Then hit the pile! 3 sweeps. | 2.26 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 236 | Seesaw | place | 1 | WHAT GOES DOWN...: you and the nearest enemy share a seesaw for 8 s. Every time YOU land a jump, THEY fly UP (higher if you fell further). | 3.20 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 237 | Jukebox | place | 1 | MOSH PIT: for 8 s, any two enemies near the jukebox who get close to EACH OTHER slam-dance and bounce apart. Crowds go flying! | 1.75 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 238 | PaperLantern | self | 1 | LIT UP: the lantern hangs over the nearest enemy for 8 s. Every hit on them bursts sparks that knock away everyone near them! | 1.64 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 239 | Banjo | self | 2 | TWANG: a giant banjo string links you to the nearest enemy for 6 s. Anyone ELSE who touches it gets TWANGED away. Clothesline them! 2 uses. | 2.24 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 240 | KayakPaddle | self | 3 | ESKIMO ROLL: roll 11 studs the way you're moving, UNTOUCHABLE mid-roll, splashing anyone you roll through. Dodge! 3 rolls. | 3.55 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 241 | WishingWell | place | 1 | BOTTOMLESS: the first 3 enemies who walk up to the well fall IN, and 1.5 s later a GEYSER shoots them out sky-high in a random direction! | 1.51 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 242 | SnowCone | self | 1 | SNOWBALL EFFECT: a snowball rolls ahead for 3 s, SCOOPING UP every enemy it meets and growing. Then it BURSTS! Off an edge, they go with it. | 0.90 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 243 | TrafficLight | place | 1 | RUSH HOUR: enemies near the light must obey. GREEN: they're forced to GO straight ahead. RED: they STOP dead. Plant it near an edge! | 1.01 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 244 | CroquetMallet | self | 3 | ROQUET: whack the enemy in front, and whoever they fly into gets knocked on too, and so on, like billiard balls! 3 whacks. | 2.02 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 245 | FortuneCookie | self | 2 | YOUR FUTURE: an arrow appears over the nearest enemy. 3 s later they're flung EXACTLY that way. Can they move in time? 2 cookies. | 1.11 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 246 | Metronome | place | 1 | TICK-TOCK: a giant PENDULUM swings back and forth in front of the metronome for 8 s, swatting whoever gets in its way. Time it! | 1.44 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 247 | Microphone | self | 1 | SIMON SAYS: three commands every enemy near you MUST obey: HOP! SPIN (facing a random way)! BACK UP (9 studs, hope there's floor)! | 0.81 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 248 | Hoverboard | self | 1 | HOVER: ride for 6 s at the same height (glide across gaps!), faster. The underglow ZAPS anyone you skim past. A hit knocks you off. | 2.51 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 249 | Sled | place | 1 | PASSENGER: the first enemy who touches the sled is plopped in, YANKED to you on the rope, and flung right over your head! | 2.18 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 250 | Telescope | place | 1 | LONG SHOT: for 10 s, the FARTHER from you a hit lands, the harder it knocks (up to 2x at 40 studs). Snipe from across the map! | 1.17 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 251 | Dynamite | self | 1 | FUSE CHASE: the lit fuse spark races along the ground after the nearest enemy for 7 s. If it catches them: BOOM! Keep running! | 1.11 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 252 | MagicLamp | self | 1 | GENIE'S PUPPET: the genie lifts the nearest enemy and holds them in front of you for 3 s. Turn to carry them out over the void... then they DROP. | 1.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 253 | Horseshoe | self | 1 | LUCKY STREAK: for 10 s, every hit you land in a row knocks 25% harder than the last (up to 2x). Get hit and the streak resets! | 1.22 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 254 | Trident | self | 2 | THROW & RECALL: hurl it 24 studs and it sticks. 2 s later it flies BACK to your hand, dragging everyone in its path with it. 2 throws. | 2.02 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 255 | Stopwatch | self | 1 | TIME BANK: for 6 s your hits don't knock yet, they're BANKED. At the DING every banked hit lands at once (+10%). Stack them up! | 1.04 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 256 | Hula | self | 2 | HULA LOOP: the hoop drops over the nearest enemy and they can't stop hula-ing round in a big wobbly circle for 4 s. Near an edge... 2 hoops. | 2.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 257 | Didgeridoo | self | 1 | RUMBLE: a deep drone makes the ground under everyone near you VIBRATE for 4 s, shoving them a little in random directions. Near an edge... | 2.30 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 258 | Trophy | self | 1 | FETCH: toss the trophy 22 studs. For 2.5 s every enemy near you can't help RUNNING to grab it. Throw it past the edge! | 1.40 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 259 | Scooter | self | 1 | MOMENTUM: ride for 7 s, speeding up the whole time (up to 2x). Ram someone: the faster you're going, the farther they fly! | 2.24 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 260 | Abacus | self | 2 | LINE 'EM UP: every enemy near you slides into a neat single-file ROW in front of you, like beads on a wire, stuck there a moment. 2 uses. | 1.41 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 261 | Typewriter | place | 1 | CLACKETY-CLACK: for 6 s it fires keys down the lane in front of it, then DING! The carriage return slams everyone in the lane sideways. | 1.69 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 262 | Crown | self | 1 | CROWNED: the crown lands on the nearest enemy. For 5 s every OTHER enemy is drawn to their new king... then the crown POPS and blasts the whole court away! | 1.17 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 263 | Dreamcatcher | place | 1 | DREAM CATCHER: for 12 s it CATCHES every enemy shot that flies near it, then fires each one back at the nearest enemy, as yours. | 1.02 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 264 | Pinecone | self | 3 | PINE BURST: it BONKS the nearest enemy, then bursts into seeds that pelt the 3 enemies standing closest to them. 3 pinecones. | 1.45 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 265 | Shuriken | self | 2 | NINJA STEP: the star hits the enemy in front of you and you POOF right behind them. Your next hit within 2.5 s is a BACKSTAB (1.8x). 2 stars. | 1.27 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 266 | Easel | place | 1 | PAINT BY NUMBERS: the 3 enemies nearest the easel get 1, 2, 3 painted over their heads. Hit them IN ORDER: 1.5x, then 2x, then 2.5x! | 2.20 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 267 | Raygun | self | 2 | POLARITY: zap the 2 nearest enemies with + and -. They ZOOM into each other and CLONK, then both fly sideways. 2 zaps. | 0.87 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 268 | Nunchucks | self | 2 | FLURRY: a 1.6 s whirl of rapid little hits on everyone close, then a big FINISHER that sends them flying. 2 flurries. | 1.25 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 269 | Violin | self | 1 | CRESCENDO: a 4 s song that swells louder. The LONGER an enemy listens, the harder the final note blasts them away! | 1.76 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 270 | Compass | self | 1 | OFF COURSE: for 6 s, every hit on the enemies near you sends them 90 degrees off, left or right. No more safe middle! | 0.93 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 271 | Pineapple | self | 1 | CONGA: up to 4 enemies near you join a conga line behind you and follow your EXACT path for 4 s. Dance them past the edge! | 0.92 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 272 | Snorkel | self | 1 | HOLD YOUR BREATH: for 5 s the enemies near you must NOT jump. Anyone who does gets DUNKED: dragged down and shoved away! | 1.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 273 | Hammock | place | 1 | LULLABY: the first enemy who wanders close is scooped into the hammock and rocked to sleep for 2 s... then it FLIPS them out the far side. Twice! | 2.64 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 274 | Joystick | self | 2 | MIRROR MODE: every enemy near you is FLIPPED to the opposite side of you, same distance away. Stand by an edge... 2 flips. | 1.27 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 275 | Acorn | self | 2 | NUTS!: the acorn bonks the nearest enemy and a squirrel chases them for 4 s, nipping their heels so they keep HOPPING forward. 2 acorns. | 0.96 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 276 | Burger | self | 1 | STACK ATTACK: all 6 layers fly at the nearest enemy one after another: bun, patty, cheese, tomato, lettuce... and if they ALL land, the top bun SLAMS. | 1.40 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 277 | Piano | place | 1 | GLISSANDO: 8 giant keys light up one after another down the lane in front of the piano, and anyone on the lit key SURFS the wave to the end. 3 runs! | 1.66 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 278 | Taco | self | 2 | TOO SPICY: the nearest enemy gets a ghost-pepper taco. 1.5 s later they breathe FIRE the way they face (blasting their friends) and the recoil throws them backward. 2 tacos. | 1.22 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 279 | Sushi | self | 2 | FILLET: dash 12 studs straight ahead like a sushi chef's knife. Everyone you slice through is split off to the LEFT or RIGHT. 2 slices. | 1.35 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 280 | Pretzel | self | 1 | TIED IN A KNOT: the 2 nearest enemies are tied together for 6 s. Knock one off and the other gets DRAGGED after them! | 1.44 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 281 | Bellows | self | 2 | RASPBERRY: pump the nearest enemy full of air until they float... then let go: they ZIP around wildly like a let-go balloon. 2 pumps. | 1.46 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 282 | Flute | self | 1 | MELODY LINE: for 6 s you draw a line of music notes wherever you walk. Enemies who touch it are swept back to where you STARTED and flung off the end. Start at an edge! | 2.56 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 283 | Microscope | place | 1 | OUTBREAK: the first enemy near the microscope catches a germ and COUGHS every 1.2 s (hopping in random directions). It's contagious: anyone who gets close catches it too! | 0.97 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 284 | Coconut | self | 1 | PALM TREE: a palm tree shoots up in front of you. For 8 s, whoever stands under it gets BONKED by falling coconuts! | 1.11 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 285 | Waffle | self | 2 | SHORT STACK: 4 waffles stack up under the nearest enemy, lifting them higher and higher... then the tower TOPPLES and they fall off the top. 2 waffles. | 1.51 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 286 | Tetherball | place | 1 | WIND UP: the ball swings round the pole, and every lap the rope wraps shorter, so it goes FASTER and hits HARDER until it's all wound up! | 2.21 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 287 | SnowShovel | self | 1 | PLOW: for 4 s everyone in front of your shovel piles up on the blade and gets pushed along WITH you. Walk them to the edge! | 1.79 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 288 | Rollerblade | self | 1 | HIP CHECK: roller derby! For 6 s, any enemy who comes up right beside you gets HIP-CHECKED out sideways. Skate past them close! | 1.56 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 289 | Gumdrop | self | 2 | SWEET SPOT: a gumdrop sticks to the nearest enemy's BACK for 6 s. Hit them from BEHIND for 2x knockback (from the front only 0.6x). 2 gumdrops. | 1.18 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 290 | Harp | place | 1 | STRINGS: 5 glowing harp strings fan out in front of the harp for 10 s. Anyone who crosses a string gets PLUCKED back across it! | 1.76 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 291 | Unicycle | self | 2 | TIGHTROPE: a tightrope shoots 30 studs ahead and you ride across it on the unicycle, even over gaps. Anyone in the way gets bumped off. 2 ropes. | 1.08 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 292 | OrigamiCrane | self | 2 | FLOCK: 5 paper cranes circle the nearest enemy, then dive at them one by one from 5 different directions. The last one hits hardest! 2 flocks. | 1.95 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 293 | Gavel | self | 2 | VERDICT: a giant gavel slams down on whoever LAST hit you (up to 50 studs away), pins them, then bounces them off. Revenge! 2 verdicts. | 1.07 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 294 | TuningFork | self | 1 | RESONANCE: everyone near you resonates: 5 pulses push them OUT, IN, OUT, IN, each stronger than the last, until the final one sends them flying! | 1.08 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 295 | Castanets | self | 1 | OLE!: for 5 s you're a matador. Any enemy who RUSHES at you gets sidestepped and sent sailing right past you, faster than they came. Back to the edge! | 0.97 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 296 | PaperFan | self | 1 | PAPER-LIGHT: the 3 nearest enemies turn to paper for 5 s. They flutter down slowly, and every hit blows them 1.6x as far! | 2.39 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 297 | Pancake | self | 2 | ROLL-UP: the nearest enemy gets rolled up in a pancake like a crepe for 3 s: stuck in place, and any hit sends them ROLLING 1.5x as far. 2 pancakes. | 1.38 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 298 | Snowflake | self | 2 | KALEIDOSCOPE: a giant snowflake spins over the nearest enemy, then fires 6 ice beams out from them in a star. Anyone on a beam is blasted away! 2 flakes. | 1.83 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 299 | Toilet | place | 1 | GOTTA GO: the nearest enemy suddenly REALLY has to go: they run to the toilet, sit stuck for a second... then FLUSH! Shot sky-high. Twice! | 1.19 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 300 | Bathtub | place | 1 | SLOSH: the bath sloshes back and forth for 8 s: everyone near it is washed one way, then the other, harder every time! | 1.79 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 301 | ServiceBell | self | 2 | LAST CALL: DING! Everyone near you has 3 s to get out of the ring... DING DING: anyone still inside gets bounced out hard! 2 rings. | 1.10 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 302 | SaltShaker | self | 2 | SPILLED SALT: bad luck! The 3 nearest enemies are JINXED for 8 s: every item they try has a 50% chance to BACKFIRE and blow them backward. 2 shakes. | 0.92 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 303 | Walrus | self | 1 | BLUBBER: for 6 s you're a big blubbery walrus: hits barely move you (40%), and anyone who bumps into you BOUNCES off! | 1.53 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 304 | RobotArm | place | 1 | CLAW MACHINE: the robot arm grabs the nearest enemy, hoists them up, swings them out over the nearest drop... and lets go! 2 prizes. | 0.93 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 305 | MushroomLamp | place | 1 | TOPSY-TURVY: for 8 s, enemies in the mushroom's glow get everything BACKWARDS: they walk the opposite way they try to go! | 1.21 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 306 | Wheelbarrow | self | 2 | RUNAWAY BARROW: the nearest enemy is plopped into a runaway wheelbarrow for 5 s: it won't stop and it barely steers. 2 barrows. | 2.30 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 307 | Llama | place | 1 | DON'T STAND BEHIND IT: the llama SPITS at anyone in front of it and BUCK-KICKS anyone who sneaks up behind it! 14 s. | 1.09 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 308 | Bagel | self | 2 | EVERYTHING BAGEL: it bonks the nearest enemy, then BOUNCES to the next nearest, and the next... up to 6, harder every bounce! 2 bagels. | 1.00 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 309 | Periscope | self | 2 | TORPEDO: fire a torpedo that runs UNDER the floor (only the bubbles show) and ERUPTS under the first enemy it passes! 2 torpedoes. | 2.25 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 310 | Thermos | self | 1 | THERMAL: hot cocoa steam makes a column of hot air for 5 s: enemies in it float up helplessly, and hits on them go 1.4x! | 1.22 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 311 | Lobster | self | 2 | SNIP SNIP: the lobster pinches the nearest enemy and SNIPS the item in their hand in half! Half its uses, gone. 2 lobsters. | 1.20 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 312 | Quill | self | 2 | FORGERY: the quill copies the item in the nearest enemy's hand. You get a 1-use forgery of it! 2 forgeries. | 1.44 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 313 | Mitten | self | 1 | THUMB WAR: lock thumbs with the nearest enemy: you're both stuck for 1.5 s, then you WIN and fling them far! Get hit and it's off. | 1.00 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 314 | Sprinkler | place | 1 | TICK-TICK-TICK: the sprinkler's jet ticks across the lawn nudging people, then WHOOSHES back and shoves everyone in the way! 9 s. | 1.14 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 315 | Stapler | throw | 3 | STAPLE GUN: fires staples dead straight. Whoever it hits is STAPLED to the floor for 1.2 s: can't move or jump! 3 staples. | 1.36 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 316 | Frog | self | 2 | LEAPFROG: vault right over the nearest enemy! Pushing off their head squashes them back the way you came. 2 hops. | 1.22 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 317 | Tent | place | 1 | POP-UP TENT: it SPRINGS open and launches everyone on the spot sky-high, then its springy walls bounce people off for 8 s! | 1.88 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 318 | Corn | throw | 2 | KERNEL POP: lob the cob! Where it lands, kernels POP out for 2.4 s and bonk everyone near it. 2 cobs. | 1.05 | cut: a reskin of the Snowball/Fireball throw with a different number and a small model |
| 319 | Shark | self | 2 | FIN: dun-dun... a shark fin circles the nearest enemy for 2 s, then CHOMP! A big hit, unless they JUMP just in time. 2 sharks. | 1.47 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 320 | Ukulele | self | 2 | ISLAND TIME: one lazy strum and every enemy near you moves at HALF speed with tiny jumps for 4 s. You get a little pep! 2 strums. | 1.61 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 321 | Tumbleweed | self | 1 | TUMBLE: a big tumbleweed rolls straight ahead. Everyone it rolls over gets TANGLED in it and carried along to the end! | 1.13 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 322 | Lunchbox | self | 1 | SNACK ATTACK: one snack for each of the 3 nearest enemies: an APPLE bonks, a SANDWICH slows, a JUICE BOX makes them dizzy! | 1.22 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 323 | Hairbrush | self | 2 | TANGLED: the brush snags in their hair: for 4 s they can't get away from you (walk them to the edge!), then YANK, they fly. 2 brushes. | 1.42 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 324 | Panda | self | 1 | PANDA-MONIUM: 3 baby pandas tumble out and roll after the 3 nearest enemies, bowling them over! | 1.34 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
| 325 | Radio | place | 1 | BASS DROP: the radio builds up for 2.6 s (run!), then the BASS DROPS and blasts everyone within 15 up and away! | 1.44 | cut: a small prop on the floor; the owner rarely sees it trigger, it clutters pillars, and most are reskins of the same trap |
| 326 | Owl | self | 1 | NIGHT WATCH: an owl guards your shoulder for 10 s. The first 2 enemies who get close are SWOOPED up, carried out and dropped! | 1.11 | cut: click → it is used up and a hidden timer runs on you; little or nothing visible changes, and the tool just vanishes |
