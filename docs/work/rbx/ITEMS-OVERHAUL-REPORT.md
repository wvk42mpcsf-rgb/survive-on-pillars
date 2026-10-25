# ITEMS-OVERHAUL-REPORT (overnight, Oct 11-12 2026)

## v96 LIVE (~01:05Z) — Phase 1
- Aiming system (one module for every ranged item): hold to draw, camera eases over the right shoulder with a small zoom, body turns with the camera, thin white arc with a fade + landing ring that turns gold at full draw, reticle with tightening ticks + charge bar + hit marker. PC mouse, mobile hold/drag + FIRE button, gamepad R2.
- Items: Bow, Sword, Energy Drink, Shield, Swapper (all new Blender models, 42 R6+R15 animations, verified library sounds). 8 old items removed cleanly.
- Tests: harness ALL PASS; live smoke 0 errors, 42/42 animations load.
- Rollback: TEST-v95backup.rbxl.

## v97 LIVE (~01:13Z) — polish + batch B1
- New: Snowball, Fireball, Knockback Stick, Teleport Pearl (9 items total).
- Polish: PC aim follows the mouse cursor (no forced mouse lock), camera zoom/offset can't drift on quick re-draws, "Wait for GO!" instead of dead clicks, full-draw tick sound, thrown item leaves your hand, no screen flash on every swing/shot, fireball explosion + pearl warp + snow puff effects. Sword a bit slower (0.6 s) and softer (40).
- Tests: harness 62 pass / 0 fail; live smoke 0 errors.
- Rollback: TEST-v96backup.rbxl.

## v98 LIVE (~01:18Z) — batch B2
- New: Baseball Bat (slow wide swing, hits up to 3), Boxing Glove (lunge punch), Slingshot (8 quick pebbles), Feather (7 s slow fall + 2 mid-air flaps: a recovery item). 13 items total. 4 new animations (bat swing, boxing guard, punch, feather raise) for R6 + R15.
- Tests: harness 75 pass / 0 fail; live smoke 0 errors, 50/50 animations load.
- Rollback: TEST-v97backup.rbxl.

## v99 LIVE (~01:34Z) — full bug + balance + feel pass (no new items)
- Biggest bug: on phones (the ITEM button) and with the X key on PC, the Bow/Slingshot/throwables started drawing but never let go — the draw got stuck on screen. Fixed: the ITEM button and X now press/hold/release properly.
- Safety: garbage values from a hacked client can't break projectiles anymore; one bad projectile can't wipe everyone else's.
- Shots now splash in the water instead of sinking; a pearl that lands on water doesn't teleport you into it.
- Items can't be dropped or handed to other players anymore.
- Balance: Bow 3 arrows (was 5) and a bit softer; Fireball blast a bit smaller; Swapper reaches across the gap to the next pillar (it couldn't before); Feather floats slower with 3 flaps so you can actually fly back after a knock.
- Tested: 79 checks incl. 12 chaotic simulated rounds with players + bots using every item and junk inputs: 0 errors. Live check 0 errors.
- Stills: items-shot-bow.jpg, items-shot-sword.jpg, items-shot-bat.jpg.
- Rollback: TEST-v98backup.rbxl.

## v100 LIVE (~01:36Z) — batch B3
- New: Frying Pan (6 bonks; while you hold it, shots from the front bounce off), Bear Trap (set it down, first enemy who steps in is stuck 1.6 s), TNT (drop it, 2.5 s fuse, big blast, not you), Rocket Launcher (2 straight rockets that explode on impact). 17 items.
- Tests: harness 101 pass; live smoke 0 errors, 50/50 animations load.
- Rollback: TEST-v99backup.rbxl.

## v101 + v102 LIVE (~02:07Z / ~02:14Z) — bow + slingshot draw pose (matches Nguyen's reference)
- The Bow and Slingshot are now held in the LEFT hand. Drawing turns you sideways like a real archer: the left arm goes straight out at shoulder height holding the bow, the right hand pulls the string back to the cheek, and an arrow (or pebble) sits on the string. Everyone sees it, bots too.
- The string really stretches back to your hand while you draw and snaps forward when you shoot.
- The white aim arc now starts right in front of the bow, where the arrow leaves.
- v102 fixed the resting hold (the bow was tilting forward when not drawing).
- Stills: items-shot-bow.jpg, items-shot-slingshot.jpg.
- Rollback: TEST-v101backup.rbxl (v102) / TEST-v100backup.rbxl (old right-hand bow).

## v103 LIVE (~02:23Z) — batch B4
- New: Golden Apple (eat it: item hits push you half as far for 6 s, you glow gold), Throwing Axe (2 heavy spinning axes), Banana Peel (2 peels: whoever steps on one slips and slides on, maybe off the edge), Spear (long-reach thrust, 5 hits). 21 items.
- Tests: harness 122 pass; live smoke 0 errors, 70/70 animations load.
- Rollback: TEST-v102backup.rbxl.

## v104 LIVE (~02:29Z) — batch B5
- New: Hammer (slow overhead SLAM that pops up everyone around you, front and back, 3 slams), Smoke Bomb (a smoke cloud for 6 s: your screen greys out inside and bots can't shoot into or out of it), Ice Wand (3 fast frost bolts that slow whoever they hit for 2.5 s). 24 items.
- Tests: harness 135 pass; live smoke 0 errors, 72/72 animations load.
- Rollback: TEST-v103backup.rbxl.

## v105 LIVE (~02:35Z) — polish
- Hotbar pictures of the Bow / Slingshot show their string again; the left-hand hold can't drop the bow if a kit morph rebuilds the arm.
- Rollback: TEST-v104backup.rbxl.

## v106 LIVE (~02:46Z) — polish pass (lead #4), no new items
- BUG FIXED: the Feather did nothing for real players (the slow fall and the 3 flaps switched off on the first frame because two different clocks were compared). Now it works: 7 s of slow fall + 3 mid-air flaps.
- Thrown things (snowball, fireball, axe, pearl, smoke bomb) now leave the thrower's hand on EVERYONE's screen, not only the thrower's; a fresh one appears a beat later.
- Bots holding a Feather now save themselves when knocked off: they use it, steer back toward their pillar and flap (not every bot reacts in time).
- Getting hit by the Ice Wand shows "FROSTED!"; the 2nd Banana Peel can go down sooner.
- Balance: Rocket Launcher blast a bit weaker (52 -> 48 at the centre): it charges in 0.35 s and flies nearly straight, so it was the strongest ranged item.
- Looked at stills of Hammer (idle, wind-up, slam), Spear thrust, Ice Wand, Golden Apple, Throwing Axe, Smoke Bomb, Frying Pan, Rocket Launcher, Banana Peel: all read fine.
- Tests: harness 137 pass; live smoke 0 errors, 24 items, all animations load.
- Rollback: TEST-v105backup.rbxl.

## v107 LIVE (~03:08Z) — batch D (lead #4)
- New: Boomerang (3 throws: it flies out on a curve and comes back to where you threw it, hitting people on the way out AND on the way back), Fishing Rod (3 casts: hook someone and you yank them toward you, right off their pillar if they're across the gap; you see the fishing line), Rubber Chicken (8 squeaky bonks that pop people high in the air but not far: the joke weapon), Jump Pad (set it down facing where you look; anyone who steps on it is launched ~50 studs that way: far enough to reach the next pillar from your edge, or to launch an enemy off). 28 items.
- Bots use all four: boomerangs thrown just far enough, rods cast at people on other pillars, chicken bonks, and a bot at its edge with an enemy on the next pillar drops a Jump Pad facing them and hops over.
- BIG visual fix: every flying item (fireball, axe, rocket, arrow, pearl, ice shard...) was being drawn away from where it really was (a fireball about 44 studs off, an axe about 77, arrows about 5, incl. the arrow on the drawn bow). Now they're drawn exactly on the real shot.
- Tests: harness all pass incl. new tests for the 4 items; live smoke 0 errors, 28 items, all animations + the 3 new sounds load.
- Rollback: TEST-v106backup.rbxl.

## v108 LIVE (~03:20Z) — polish (lead #5), no new items
- New players learn items: the first 2 times you pull out an item, a small card above the hotbar shows its name and what it does, then fades.
- Boomerang: you can't throw a second one while the first is still flying back (the hand was empty but it still threw).
- Fishing Rod: hooking someone right next to you now reels them in instead of flinging them past you (and maybe off the other side). From across a gap it's still the full yank.
- Jump Pad: an enemy's pad won't launch someone with their Shield up; getting hit mid-launch now takes over the flight.
- When the round ends, flying boomerangs / fishing lines disappear on every screen.
- Tests: harness 167 pass; live smoke 0 errors, 28 items, all animations load.
- Rollback: TEST-v107backup.rbxl.

## v109 LIVE (~03:31Z) — polish (lead #5), no new items
- Dying while drawing a bow (or aiming any throwable) no longer leaves you stuck in the aim camera with the arc on screen until you respawn.
- Swapper won't pick someone who's already been knocked off and is falling (you'd swap into their fall and lose). Clicking it before GO! says "Wait for GO!".
- Tests: harness 169 pass; live smoke 0 errors, 28 items.
- Rollback: TEST-v108backup.rbxl.

## v110 LIVE (~04:16Z) — polish (lead #6), no new items
- Holding the swing button (or firing the slingshot fast) no longer has swings that animate but don't count: the server allows a tiny timing grace for internet lag.
- If the server ever refuses a shot, the arrow/pebble you saw leave is taken back instead of flying through people as a ghost.
- Bots no longer freeze in the throw pose trying to throw a Boomerang that's still flying back; they wait for it and try something else.
- Tests: harness 177 pass; live smoke 0 errors, 28 items.
- Rollback: TEST-v109backup.rbxl.

## v111 LIVE (~04:33Z) — batch E1 (lead #6): 4 new items with new mechanics, 32 total
- Grappling Hook (3 shots): fire the claw and you get reeled in to wherever it bites. Hit a pillar's side and it pulls you up onto the top; hook a person and you fly right up next to them. Crosses the gap, or saves you after a knock. A hit on you mid-reel cancels it.
- Gravity Bomb (1): throw it and a mini black hole pulls everyone within 16 studs in for about a second, then pops them all out.
- Bubble Wand (2): a slow floaty bubble. Whoever it catches is trapped inside, floats up and drifts the way it was going for 2.2 s, helpless, then pops. Any hit pops it early; a Shield blocks it.
- Wind Fan (2 gusts): click for a 2 s gust: everyone in front of you is blown back in steady pulses. You aim it with the camera while it blows; the blades spin.
- Bots: Gravity Bomb and Bubble Wand like other throws; Wind Fan when someone's close; Grappling Hook to get back onto their pillar after a knock, or to zip over to their target's pillar.
- Tests: harness 206 pass (new tests for all 4 + round-end cleanup); live smoke 0 errors, 32 items, new sounds load.
- Rollback: TEST-v110backup.rbxl.

## v112 LIVE (~04:46Z) — batch E2 (lead #6): 4 more new mechanics, 36 total
- Magnet (2): point it at someone: you STEAL the item they're holding (or a random one from their backpack) and yank them toward you. A Shield blocks it.
- Portal Pads (2 throws): each throw opens a portal where it lands, blue then orange. Walk into one, come out of the other. Anyone can use them, enemies too. They close 25 s later.
- Lightning Staff (2): point and click: lightning strikes them instantly and jumps to up to 2 more people standing near them, weaker each jump.
- Mirror Shield: raise it for 4 s: shots that hit you from the front bounce straight back at whoever fired them (and count as your knock). Melee still hits you.
- Bots use all 4 (portals: one ahead of them, one by their target, then they walk in).
- Tests: harness 225 pass; live smoke 0 errors, 36 items.
- Rollback: TEST-v111backup.rbxl.

## v113 LIVE (~04:46Z) — batch F1 (lead #7, code started by lead #6): 4 more new mechanics, 40 total
- Lasso (2): hold + release to throw the loop. Rope someone and for 2 s they're on a 12-stud leash: walk away and they get dragged with you (off their pillar, if you like). A raised Shield slips the rope.
- Shrink Ray (2): point and click: they shrink to about half size for 6 s. Harder to hit, but every push sends them 1.5x as far.
- Glue Bomb (2): throw it: a 6-stud glue puddle for 6 s. Anyone in it is slowed way down and can't jump.
- Thunder Drum (2): BOOM: a beat after you hit it, a shockwave stuns everyone within 13 studs for 0.8 s and knocks them back a little.
- Bots use all 4. Tests: harness 242 pass; live smoke 0 errors, 40 items. Rollback: TEST-v112backup.rbxl.

## v114 LIVE (~04:56Z) — batch F2 (lead #7): 4 more new mechanics, 44 total
- Balloons: 3 balloons lift you up (up to 16 studs) for 7 s and you can drift anywhere, even across the gap. Every hit you take pops one; pop all 3 and you drop. If the time runs out you float down gently.
- Decoy: set down a dummy with YOUR name over it. Bots go after it instead of you for 8 s, and it blows up in a confetti blast when an enemy walks up to it (or when time's up).
- Cannon: set it down and it turns to the nearest enemy by itself and lobs 3 exploding cannonballs, one every 1.8 s.
- Trampoline: set it down and jump on: straight up, each bounce in a row higher (about 12, 20, 28 studs). Anyone can use it. Lasts 20 s.
- Bots use all 4 (and chase enemy decoys). Tests: harness all pass; live smoke 0 errors, 44 items. Rollback: TEST-v113backup.rbxl.

## v115 LIVE (~05:15Z) — batch G1 (lead #7): 4 more new mechanics, 48 total
- Freeze Ray (2): point and zap: they're frozen in a block of ice for 1.5 s (can't move, jump or use items). Hit the ice and it shatters, sending them 1.4x as far.
- Honey Pot (2): throw it: a direct hit means sticky hands, they can't use ANY item for 4 s.
- Cloud Jar (2): puff out a solid cloud you can stand on, even over the void: a bridge, a step, or (if you're falling) a cloud right under you. 7 s each.
- Hourglass: flip it and you rewind to where you were 3 seconds ago. Knocked off? Flip back onto your pillar.
- Bots: knocked-off bots now save themselves with Balloons, Hourglass or Cloud Jar too. Tests: harness all pass; live smoke 0 errors, 48 items. Rollback: TEST-v114backup.rbxl.

## v116 LIVE (~05:31Z) — batch G2 (lead #7): 4 more new mechanics, 52 total
- Wrecking Ball (4): a slow, heavy swing that smashes right through a raised Shield (the shield breaks and they fly anyway).
- Pogo Stick: ride it for 6 s: you bounce non-stop and move faster. Come down on someone's head and you stomp them off.
- Rocket Boots: blast off straight up, then slam down up to 18 studs ahead: a shockwave blows away everyone near where you land. Getting shot mid-air cancels the slam.
- Pinata: set it down: it wobbles, then bursts into 5 candy bombs that rain down all around it. They never hit you.
- Bots use all 4. Tests: harness all pass; live smoke 0 errors, 52 items. Rollback: TEST-v115backup.rbxl.

## v117 LIVE (~05:48Z) — batch H1 (lead #7): 4 more new mechanics, 56 total
- Bee Hive: shake it and 3 angry bees chase the nearest enemies around and sting them (a push and a short slow).
- Anvil (2): point at someone: a shadow grows under them and 0.9 s later an anvil falls from the sky on that spot (knocked away + stunned 1 s). Step out of the shadow to dodge.
- Jack-in-the-Box: set it down facing where you look: anyone who walks in front of it gets punched by the spring glove (3 punches).
- Slippery Potion (2): smash it for an ice patch (8 s): anyone on it keeps sliding the way they were going and can barely steer.
- Polish: a Cannon stops when its owner dies (it could aim at their respawn). Tests: harness all pass; live smoke 0 errors, 56 items. Rollback: TEST-v116backup.rbxl.

## v118 LIVE (~06:01Z) — batch H2 (lead #7): 4 more new mechanics, 60 total
- Magic Carpet: fly for 6 s: the carpet carries you forward wherever you face, level, right over the gap. A hit knocks you off it.
- Tornado: let a little tornado loose: it wanders off the way you face for 6 s and flings anyone it touches up and away.
- Megaphone (2): BOO! everyone in front of you panics and runs away from you for 1.4 s, maybe right off the edge.
- Kite: 8 s of gliding: whenever you're in the air you sink slowly and sail forward fast. Jump off and sail across.
- Tests: harness all pass; live smoke 0 errors, 60 items. Rollback: TEST-v117backup.rbxl.

## v119 LIVE (~06:08Z) — polish (lead #7), 60 items
- A hit now always takes over cleanly from the new movement items (Magic Carpet, Kite, Megaphone panic, ice sliding, Pogo, Trampoline, Rocket Boots): before, some of them kept pushing against the knockback.
- Bots no longer ride the Magic Carpet (they flew off into the void). The Cloud Jar's cloud bobs gently.
- Tests: harness all pass; live smoke 0 errors. Rollback: TEST-v118backup.rbxl.

## v120 (lead #8) batch I1 — 64 items
- Ink Bottle (throw, 2): a direct hit splats ink over their screen 3 s (bots can't aim) + small push.
- Ghost Potion (self): nearly invisible 5 s, no name tag, bots lose you; a hit or item use reveals you.
- Bowling Ball (roll, 2): rolls along the ground the way you face, bowls over everyone in its lane.
- Hot Potato (throw): sticks to who it hits, explodes 4 s later; touching someone passes it (no instant pass-back for 1.5 s).

## v121 (lead #8) batch I2 — 68 items
- Jetpack (dash, 3): each blast rockets you ~22 studs the way you look (up included), even mid-air; cancels a knock in progress (a save).
- Umbrella (self, 4 s): walk into people to shove them along ahead of you; shots from the front bounce off; you float down slowly.
- Snow Globe (throw): a glass dome wall (r 9, too tall to jump) rises where it smashes for 6 s: nobody in or out, shots bounce off.
- Bubblegum (self, 5 s): a giant gum bubble; anyone touching it bounces off hard; hits on you are halved; pops after 2 hits.

## v122 (lead #8) batch I3 — 72 items
- Yo-Yo (yoyo, 6): flick 15 studs where you look; on the way out it knocks people away, on the way back it reels them in.
- Gravity Remote (self): everyone within 25 (not you) goes floaty 5 s: low gravity and hits send them 1.35x as far.
- Mystery Box (self): random surprise: blast around you, ghost, gum bubble, speed rush, or a rocket straight up.
- Boombox (place): 4 bass beats; each one makes everyone within 13 (not you) hop and stumble outward.

## v123 (lead #8) batch I4 — 75 items
- Caltrops (throw, 2): 7 spikes scatter where it lands for 12 s; stepping on one trips you the way you were running (+ brief slow). Thrower immune.
- Sticky Hand (throw, 3, short range): SPLAT on the face: a tug toward the thrower and 3 s of backwards controls (bots stumble).
- Teleport Remote (2 clicks): drop a beacon; click again to beam the nearest enemy (within 40) onto it.

## v124 (lead #8) polish — 75 items
- Boombox uses the teal speaker-box model, set down big. Umbrella opens over your head. Gum bubble cleaner. Hot Potato sits on the head. Snow Globe walls see-through enough to spot who's trapped.

## v125 (lead #8) batch K1 — 79 items
- Super Mushroom (self): grow 1.5x for 6 s: hits on you 0.6x, your hits 1.3x; cures a shrink, can't be shrunk while giant.
- Whistle (self): RED LIGHT: everyone within 30 must stay still for ~2 s; whoever moves is blown away. Most bots freeze.
- Lantern (self): snuffs every buff on enemies within 22 (ghost, shield, mirror, gum, umbrella, balloons, apple, speed) and clears your curses.
- Buzzsaw (throw, 2): a fast flat saw blade that ricochets off walls/floors up to 3 times, hitting each person once.

## v126 (lead #8) batch K2 — 84 items
- Spring Shoes (self, 10 s): jump again in mid-air, up to 3 extra jumps; bots hop back after a knock.
- Bolas (throw, 2): wraps their legs: they topple over 1.4 s.
- Drill (2 charges): 1.5 s of drilling grinds whoever is right in front backward, shove after shove.
- Cream Pie (throw, 2): cream in the face 3 s and the item in their hand goes flying (gone); empty-handed = bigger shove.
- Leaf Blower: 2 s of suction pulls everyone in front toward you, then one big blast in their face.

## v127 (polish)
- Spring Shoes: worn on the feet, you stand tall on the springs while they're on.
- Bolas: the tangle now visibly lashes both legs with rope.

## v128 batch L1
- Water Balloon (throw, 3): SPLOOSH, soaks everyone in the splash 6 s: slower, and Freeze Ray / Thunder Drum stun twice as long, Lightning knocks 1.5x.
- Lucky Dice (throw, 2): it tumbles and rolls 1-6: 1 = dud, 2-5 = bigger and bigger blast, 6 = huge blast + stun.
- Firework (throw, 2): whoever it hits rides it up into the sky for 1 s, then it bursts and flings them.
- Clock Bomb (place): 3 s later TIME STOPS around it: everyone near (not you) frozen in time 2.5 s, even mid-air; then they carry on.
- Plunger (2): suction onto someone right in front, hoist them over your head, then throw them where you face.

## v129 batch L2
- Harpoon Gun (2): skewers the first person it hits, carries them along flat, then pins them in place 1.2 s.
- Squeaky Hammer (8): bonk the same person 3 times in a row: x1, x1.7, then a x2.8 HOME RUN.
- Crystal Shard (throw, 2): a crystal wall bursts out of the ground where it lands (launching anyone on the spot); blocks people and shots 6 s.
- Paint Bucket: a trail of 3 paint puddles for 10 s: you zoom on your paint (1.6x), everyone else is slowed to half speed on it.

## v130 polish
- Plunger: hoists them higher (clear of your head) and shows the plunger handle reaching from your hand to a suction cup on their back.

## v131 batch M1
- Chili Pepper: on fire 5 s: anyone close gets burned away, and melee hits on you burn the attacker instead.
- Ice Cream (throw, 3): each hit stacks a scoop on their head: slower, then no jumping, and the 3rd scoop topples them.
- Spiked Shell: hunts down whoever is FARTHEST from you and slams into them. No aiming.
- Gong: set it down; it BONGS 3 times and each bong silences everyone near it (no items 2 s). Not you.
- Magnifying Glass (2): sunbeam locks on and heats them 1.3 s, then POP. Break line of sight to escape.

## v132 (batch M2, 103 items)
- Watermelon: heavy lob; SMASH where it lands and 4 slices skid out in a cross, bowling over anyone in their lanes.
- Fishing Net: hold it up 3.5 s; shots from the front get CAUGHT and you get that item (1 use) to throw back.
- Confetti Cannon (2): POP! cone blast in front, and the kick launches you backward (rocket jump).
- Anchor: chained to your spot for 6 s; knocks stop at the chain (7 studs) and it hauls you back.
- Rubber Duck: set it down; SQUEAK x3, every squeak makes everyone near it waddle over to the duck (put it by the edge).
- Fix: Lantern no longer errors when a Shield user is nearby.

## v133 polish
- Confetti Cannon, Fishing Net, Rubber Duck, Watermelon held models scaled up (they read too small in hand).
## v134 (batch N1, 108 items)
- Cactus: plant it for 15 s; anyone who touches it gets pricked and bounces off.
- Garden Rake: leave it in the grass; whoever steps on it gets WHACKED and stumbles around dizzy 2.5 s.
- Disco Ball: floats up, 5 s dance party; everyone under it sways side to side on the beat, no jumping.
- Toaster (3): 3 toasts per pop in a little spread (shotgun).
- Paper Airplane (2): glides THROUGH people (up to 4), and Shields, Mirrors and Nets can't stop it.

## v135 (batch N2, 113 items)
- Rolling Pin (5): bonk and they fall flat and ROLL along the ground like dough for a second.
- Sponge: soak up hits for 6 s (barely move), then SQUEEZE a splash that blasts everyone near, harder per hit soaked.
- Pufferfish (2): whoever it hits puffs up and floats away helpless for 2 s, pricking anyone near them.
- Hockey Stick (3): slapshot; the puck ricochets to the next nearest person (3 hits).
- UFO: beam someone up and fly them the way you face for 1.6 s, then drop them.

## v136 polish / v137 (114 items)
- v136: Toaster, Paper Airplane, Cactus, Rolling Pin, Pufferfish, UFO held models scaled up.
- Parachute: strap it on for 20 s; get knocked off and it opens by itself and flies you back to your spot. One save.

## v138 (batch O1, 119 items)
- Tennis Racket (6): swing to smack people; any shot flying at you within reach gets batted BACK (yours now).
- Snail: set it down; it creeps after the nearest enemy for 20 s; if it reaches them, BOOM.
- Jelly: a wobbly cushion for 15 s; anyone knocked into it is caught and stops dead (guard your edge).
- Popsicle: eat it and every other item you carry gets +1 use and is ready right now.
- Lightbulb (2): FLASH; everyone near you who is looking at you is blinded 2 s (bots can't aim).

## v139 (batch O2, 124 items)
- Bubble Tea: 8 s sugar rush; you auto-spit a boba pearl at the nearest enemy every 0.8 s, hands free.
- Spray Can (2): pepper spray; everyone in the mist sneezes 3 times, each ACHOO jolts them backward.
- Trumpet (2): TOOT; a ring of sound rolls out all around you; jump over it to dodge.
- Bomb Bag (2): lands as a land mine for 20 s; the first enemy close sets it off.
- Pinball Flipper: set it down; 15 s of flipping anyone close and swatting shots back.
- Fix: Snail now crawls at its real speed.

## v140 polish / v141 (125 items)
- v140: Snail, Spray Can, Trumpet, Bomb Bag held models bigger; Lantern also ends dizziness and dancing on you.
- Bounce Shroom: a homing bounce pad; step on it and you're launched onto the nearest other person, and the landing STOMPS them.


## v142-v155 (leads #11-#13), one line per publish
- v142: batch P1 items Karma Bell, Pizza Slice, Water Gun, Feather Duster, Treasure Chest (130 items).
- v143: batch P2 items Snowman, Frisbee, Slime, Rain Cloud, Cupcake (135 items).
- v144: batch Q1 items Hair Dryer, Kettlebell, Roller Skates, Fly Swatter, Birthday Cake (140 items) + polish (Lantern cures Slime, Snowman faces owner, Karma Bell ghost bell 4.5x landing over them).
- v145: batch Q2 items Sunflower, Pillow, Alarm Clock, Crystal Ball, Spinning Top (145 items).
- v146: polish: Roller Skates now show on both feet while skating; held Fly Swatter 1.5x and Sunflower 1.4x (were small).
- v147: batch R1 items Cymbals, Magic Wand, Hypno Pop, Piggy Bank, Chess Knight (150 items); Lantern also clears rattled/hex/alarm.
- v148: batch R2 items Top Hat, Traffic Cones, Spyglass, Vacuum, Lava Lamp, Bowling Pin (156 items).
- v149: batch S1 items Toy Robot, Shovel, Saxophone, Glow Stick, Hot Dog (161 items); held scale polish Vacuum 1.85, Cymbals/Piggy 1.7, Spyglass/Chess Knight 1.6, Magic Wand/Hypno Pop 1.5.
- v150: batch S2 items Bucket, Teddy Bear, Foam Finger, Accordion, Watering Can (166 items); held scale polish Shovel 1.7, Hot Dog 1.8, Glow Stick 1.7.
- v151: batch T1 items Fire Extinguisher, Guitar, Wrench, Donut, Skateboard (171 items).
- v152: batch T2 items Pumpkin, Fishbowl, Golf Club, Paint Roller, Mailbox (176 items).
- v153: polish: glass parts were opaque (Transparency 0) on UFO dome, Lightbulb, Bubble Tea cup, Slime shell, Crystal Ball orb, Lava Lamp glass, Fishbowl bowl; now 0.3-0.5 so what's inside shows (apply_items.luau maps + asset refresh).
- v154: batch U1 items Coffee Mug, Butterfly Net, Seashell, Pickaxe, Tambourine (181 items); ground raycasts for S1 items now look through people (ItemHandler.groundClear).
- v155: batch U2 items Crab, Battery, Sandwich, Satellite Dish, Cuckoo Clock (186 items).

## FINAL SUMMARY: LIVE v155, 186 items (lead #13, 6:30 AM ET check run at 09:40Z)
Checks on v155: harness ALL PASS (every item has its own server test, plus the chaotic bots + players soak); live smoke 0 request fails, 0 log errors, 186 items, all animations and sounds load; live bot soak 6 rounds x 12 bots, 0 errors, 0 warnings (an execution task doesn't run the round scripts, so this checks bot spawn/fill/clear, not fighting; fighting is in the harness soak).
Lineup of every live item: files/game/items-lineup-final.jpg (one image) and items-lineup-final-1.jpg / -final-2.jpg (A-L, L-Z, bigger).
Rollback chain: every version has TEST-pre-vN and TEST-vNbackup in files/game (latest: TEST-pre-v155 = v154, TEST-v155backup = v155).

Every live item (name, how it's used, uses per pickup: what it does):
- Accordion (self, 3 uses): SQUEEZE! The bellows clap shut on anyone at your SIDES (left and right) and squeeze them out forward. 3 squeezes.
- Alarm Clock (throw, 2 uses): It clings to them for 6 s: every time they use an item, RRRING, it jolts them away. 2 clocks.
- Anchor (self, 1 use): Drop anchor: chained to this spot for 6 s. Get knocked away and the chain stops you and hauls you back.
- Anvil (aimed, 2 uses): Point at someone: an anvil drops on that spot a moment later (stun + knock). Watch for the shadow! 2 drops.
- Balloons (self, 1 use): 3 balloons lift you up and you can drift across the gap for 7 s. Every hit you take pops one.
- Banana Peel (set down, 2 uses): Drop it (2 peels). Whoever steps on one slips and slides forward, maybe right off the edge.
- Baseball Bat (melee, 5 uses): A slow, wide home-run swing that hits everyone around the front. 5 hits.
- Battery (self, 1 use): STATIC: for 10 s every stud you run charges you up. Touch someone to discharge it all: the farther you ran, the harder they fly.
- Bear Trap (set down, 1 use): Set it down. The first enemy who steps on it is stuck in place for 1.6 s.
- Bee Hive (self, 1 use): Shake it: 3 angry bees chase the nearest enemies and sting them (a push and a slow). They follow!
- Birthday Cake (self, 1 use): Make a wish: 5 candle flames circle you for 7 s. Anyone who touches one gets burned away. Time the gaps!
- Bolas (throw, 2 uses): Whirl and throw: it wraps round their legs and they topple over for a moment. 2 throws.
- Bomb Bag (throw, 2 uses): Throw it and it sits there as a LAND MINE for 20 s: the first enemy who comes close sets it off. BOOM. 2 bags.
- Boombox (set down, 1 use): Set it down and drop the bass: on every beat everyone near it hops and stumbles away from it. 4 beats.
- Boomerang (throw, 3 uses): Throw it and it curves back to where you threw it from, hitting people on the way out AND on the way back. 3 throws.
- Bounce Shroom (set down, 1 use): A homing bounce pad: step on it and you're launched onto the nearest other person, and the landing STOMPS them.
- Bow (draw, 3 uses): Hold to draw, release to shoot. 3 arrows; a full draw flies far and hits hard.
- Bowling Ball (roll, 2 uses): Bowl it along the ground: it knocks over everyone in its lane. STRIKE! 2 balls.
- Bowling Pin (set down, 1 use): Set it down: the first enemy who bumps it TOPPLES, falling onto everyone next to them: a domino chain. STRIKE!
- Boxing Glove (melee, 6 uses): Punch: you lunge forward a few studs and knock them back. 6 punches.
- Bubble Tea (self, 1 use): Drink it: for 8 s you auto-spit a boba pearl at the nearest enemy every 0.8 s, while you use your other items.
- Bubble Wand (draw, 2 uses): Blow a slow bubble. Catch someone and they float away inside it for 2 s, helpless. 2 bubbles.
- Bubblegum (self, 1 use): Blow a giant gum bubble round you: anyone who touches it bounces off, hits on you are halved. Pops after 2 hits.
- Bucket (throw, 2 uses): It lands over their head for 5 s: they can barely see, and everything they aim goes off in a random direction. 2 buckets.
- Butterfly Net (self, 2 uses): Swipe it at someone and STEAL their power-up (shield, golden apple, crystal ball, foam finger...). It's yours now. 2 swipes.
- Buzzsaw (throw, 2 uses): Fling the saw blade: it flies flat and ricochets off walls and floors up to 3 times. 2 blades.
- Cactus (set down, 1 use): Plant a cactus for 15 s: anyone who touches it gets PRICKED and bounces off. Block a path, guard your edge.
- Caltrops (throw, 2 uses): Scatter spikes where it lands. Anyone who steps on one trips, flung the way they were running. 2 bags.
- Cannon (set down, 1 use): Set down a cannon: it turns to the nearest enemy and fires 3 cannonballs on its own.
- Chess Knight (self, 3 uses): Hop in an L like a chess knight (2 forward, 1 to the side, toward the nearest enemy) and land with a STOMP. 3 hops.
- Chili Pepper (self, 1 use): Eat it: you're on fire for 5 s. Anyone close gets burned away, and melee hits on you burn the attacker instead.
- Clock Bomb (set down, 1 use): Set it down: 3 s later TIME STOPS around it. Everyone near it (not you) is frozen in time for 2.5 s, even mid-air.
- Cloud Jar (set down, 2 uses): Puff out a cloud you can stand on, even over the void. Falling? It goes right under you. 2 clouds, 7 s each.
- Coffee Mug (self, 1 use): ESPRESSO: for 8 s every item you use recharges twice as fast. Chain them!
- Confetti Cannon (blast, 2 uses): POP! Confetti blasts everyone in front away, and the kick launches YOU backward. Party AND a rocket jump. 2 pops.
- Crab (set down, 1 use): Set it down: it scuttles sideways back and forth, and anyone it PINCHES can only walk SIDEWAYS for 4 s. Crab walk!
- Cream Pie (throw, 2 uses): Pie in the face! The item in their hand goes flying, gone. Empty-handed? A bigger shove. 2 pies.
- Crystal Ball (self, 1 use): Foresight (10 s): the next hit on you is DODGED, you blink sideways out of the way and it misses.
- Crystal Shard (throw, 2 uses): Throw it: a crystal wall bursts out of the ground there, launching anyone on the spot. Blocks people and shots for 6 s. 2 shards.
- Cuckoo Clock (self, 1 use): Wind it up: for 6 s your hits don't land, they're BOOKED. Then CUCKOO! Every booked hit lands at once, x1.25.
- Cupcake (self, 1 use): Eat it: for 5 s anyone you bump into is STUCK to you and dragged along. Then they all fly off. Walk them to the edge.
- Cymbals (blast, 2 uses): CRASH! Everyone near you staggers back and is RATTLED for 6 s: their items recharge twice as slowly. 2 crashes.
- Decoy (set down, 1 use): A dummy with your name on it. Bots chase it instead of you, and it blows up in confetti when an enemy gets close.
- Disco Ball (set down, 1 use): DANCE PARTY! It floats up and spins for 5 s: everyone under it dances side to side on the beat. Near an edge...
- Donut (throw, 2 uses): Ring toss! It lands round their neck: the NEXT item they try to use, the donut eats it (wasted). 2 donuts.
- Drill (drill, 2 uses): Hold it to someone: 1.5 s of drilling grinds them backward, step after step. 2 charges.
- Energy Drink (self, 1 use): Drink it: run 35% faster and jump 50% higher for 8 s.
- Feather (self, 1 use): For 7 s you float down slowly and can flap (jump in mid-air) 3 times: enough to fly back after a knock.
- Feather Duster (melee, 5 uses): A huge SWISH that sweeps everyone in front of you SIDEWAYS, all the same way (alternates). Dust them off the edge. 5 swishes.
- Fire Extinguisher (blast, 1 use): 2.5 s of foam: it shoves everyone in front, and the kick pushes YOU backward like a rocket. Turn around and ride it across a gap.
- Fireball (throw, 2 uses): Throw it: it explodes where it lands and blasts everyone nearby away.
- Firework (throw, 2 uses): Light it and let go: whoever it hits rides it up into the sky, then BOOM, fireworks fling them away. 2 rockets.
- Fishbowl (throw, 2 uses): SPLOOSH: goldfish memory. For 3 s they can't use items, and their whole hotbar gets SHUFFLED. 2 bowls.
- Fishing Net (self, 1 use): Hold the net up for 3.5 s: shots from the front get CAUGHT, and you get that item to use yourself.
- Fishing Rod (draw, 3 uses): Cast the bobber. Hook someone and you YANK them toward you, right off their pillar if they're across the gap. 3 casts.
- Fly Swatter (melee, 5 uses): SWAT! Anyone in the air gets SPIKED straight down. On the ground they're SQUASHED flat for a second. 5 swats.
- Foam Finger (self, 1 use): GO TEAM! For 10 s every hit you land (any item) pumps up the crowd: +20% knockback per hit, up to 2x.
- Freeze Ray (aimed, 2 uses): Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying. 2 zaps.
- Frisbee (throw, 2 uses): A long floaty throw. HIT someone and it comes right back to you (you keep the throw). Miss and it's gone. 2 discs.
- Frying Pan (melee, 6 uses): BONG. 6 bonks, and while you hold it, shots from the front bounce off the pan.
- Garden Rake (set down, 1 use): Leave it in the grass. Whoever steps on it gets WHACKED in the face and stumbles around DIZZY for 2.5 s.
- Ghost Potion (self, 1 use): Turn almost invisible for 5 s: no name tag and bots lose you. Using an item or getting hit shows you.
- Glow Stick (self, 1 use): Crack it: for 6 s you leave a glowing light trail behind you. Anyone who touches it gets ZAPPED away. Cut them off!
- Glue Bomb (throw, 2 uses): Splat a puddle of glue: anyone in it is slowed way down and can't jump for 6 s. 2 bombs.
- Golden Apple (self, 1 use): Eat it: for 6 s every item hit pushes you only half as far.
- Golf Club (throw, 3 uses): Hold and release to DRIVE a golf ball: the farther it flies before it hits, the harder it hits. Long drive = HOLE IN ONE. 3 balls.
- Gong (set down, 1 use): Set it down: it BONGS 3 times, and every bong silences everyone near it (no items for 2 s). Not you.
- Grappling Hook (draw, 3 uses): Fire the claw: wherever it bites you get reeled in. Cross the gap, or save yourself after a knock. 3 shots.
- Gravity Bomb (throw, 1 use): Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out.
- Gravity Remote (self, 1 use): Click: everyone near you goes floaty for 5 s. Low gravity, and every hit sends them 1.35x as far.
- Guitar (self, 3 uses): SMASH it down: a shockwave rips along the ground in a straight line ahead and launches everyone on it. 3 smashes.
- Hair Dryer (blast, 2 uses): Hot air LIFTS the person in front of you and floats them along while you keep it on them. Float them over the void, then let go. 2 blasts.
- Hammer (melee, 3 uses): Raise it and SLAM: everyone around you (every side, 8 studs) gets popped up and away. 3 slams, slow wind-up.
- Harpoon Gun (draw, 2 uses): Fire the harpoon: it skewers the first person it hits, carries them along, then pins them in place. 2 shots.
- Hockey Stick (throw, 3 uses): SLAPSHOT! The puck skims fast and flat, and every hit RICOCHETS it to the next nearest person (3 hits). 3 shots.
- Honey Pot (throw, 2 uses): Hit someone with honey: sticky hands, they can't use ANY item for 4 s. 2 pots.
- Hot Dog (set down, 1 use): Squirt a mustard stripe ahead of you: for 10 s it's a CONVEYOR BELT that carries enemies to the far end. Aim it at the edge.
- Hot Potato (throw, 1 use): It sticks to whoever it hits and explodes 4 s later. They can pass it by touching someone!
- Hourglass (self, 1 use): Flip it and you rewind to where you were 3 seconds ago. Knocked off? Flip back onto your pillar.
- Hypno Pop (self, 2 uses): Spin the swirl: everyone looking at you is hypnotized for 3 s and copies every step you take. Lead them off the edge. 2 spins.
- Ice Cream (throw, 3 uses): Each hit stacks a scoop on their head: slower, then no jumping, and 3 scoops topples them over. 3 cones.
- Ice Wand (draw, 3 uses): 3 fast frost bolts. A hit gives a small push and slows them to 60% speed for 2.5 s.
- Ink Bottle (throw, 2 uses): Hit someone with ink: their screen is splattered black for 3 s. 2 bottles.
- Jack-in-the-Box (set down, 1 use): Set down a box facing where you look: anyone who walks in front of it gets PUNCHED. 3 punches.
- Jelly (set down, 1 use): A wobbly jelly cushion for 15 s: anyone who gets knocked into it is CAUGHT and stops dead. Guard your edge.
- Jetpack (dash, 3 uses): 3 blasts: each one rockets you the way you look, even in mid-air. Cross the gap or save yourself.
- Jump Pad (set down, 1 use): Set it down facing where you look. Step on it to launch ~50 studs that way: enough to reach the next pillar from your edge.
- Karma Bell (self, 2 uses): DING! Whoever hit you last (10 s) gets a ghost bell slammed on them, wherever they are. Nobody? It rings the nearest enemy. 2 rings.
- Kettlebell (throw, 2 uses): Ball and chain! For 5 s they drag it: slow, no jumping, and too heavy for Jetpacks, Balloons, Kites and other flying items. 2 bells.
- Kite (self, 1 use): 8 s of gliding: in the air you sink slowly and sail forward fast. Jump off and sail across the gap.
- Knockback Stick (melee, 4 uses): Four big smacks. Whoever you hit goes flying.
- Lantern (self, 1 use): Light it: snuffs out every buff on enemies near you (shields, ghosts, bubbles...) and clears every curse on you.
- Lasso (draw, 2 uses): Rope someone: for 2 s they're on a leash. Walk away and they get dragged with you. 2 throws.
- Lava Lamp (set down, 1 use): For 4.5 s it lobs lava blobs all around, aimed at nearby enemies. Each splat knocks away whoever it lands on.
- Leaf Blower (blast, 1 use): 2 s of SUCK pulls everyone in front toward you, then it flips to BLOW: one big blast in their face.
- Lightbulb (self, 2 uses): FLASH! Everyone near you who's LOOKING at you is blinded for 2 s (bots can't aim). Anyone facing away is safe. 2 flashes.
- Lightning Staff (aimed, 2 uses): Point and click: lightning strikes them and JUMPS to people standing near them. 2 bolts.
- Lucky Dice (throw, 2 uses): Roll the dice! 1 is a dud, 2-5 blast harder the higher it rolls, and a 6 is a huge blast that stuns. 2 rolls.
- Magic Carpet (self, 1 use): Fly for 6 s: the carpet carries you forward wherever you face, level, right over the gap. A hit knocks you off.
- Magic Wand (aimed, 2 uses): Hex someone for 5 s: every hit THEY land backfires and knocks THEM instead. 2 hexes.
- Magnet (aimed, 2 uses): Point it at someone: STEAL the item they're holding and yank them toward you. 2 uses.
- Magnifying Glass (aimed, 2 uses): Focus the sun on someone: the beam heats them up and after 1.3 s they POP. Hide or get away to escape. 2 uses.
- Mailbox (aimed, 2 uses): Return to sender: they're boxed up and shipped back to wherever they were 4 s ago. Undo their escape. 2 uses.
- Megaphone (blast, 2 uses): BOO! Everyone in front of you panics and runs away from you for a moment, maybe right off the edge. 2 shouts.
- Mirror Shield (self, 1 use): Raise it for 4 s: shots that hit you from the front BOUNCE BACK at whoever fired them.
- Mystery Box (self, 1 use): Open it and take your chances: a blast, invisibility, a gum bubble, a speed rush... or a rocket ride straight up.
- Paint Bucket (set down, 1 use): Splash a paint trail ahead of you for 10 s: you ZOOM on your paint, everyone else is slowed to half speed on it.
- Paint Roller (melee, 4 uses): Roll right over them: painted FLAT for 4 s, slow, and so light every hit sends them 1.7x as far. 4 rolls.
- Paper Airplane (throw, 2 uses): A sneaky glider: it flies THROUGH people and nudges every one, and Shields, Mirrors and Nets can't stop it. 2 planes.
- Parachute (self, 1 use): Strap it on for 20 s: get knocked off and it opens by ITSELF, lifts you and glides you back to your spot. One save.
- Pickaxe (melee, 5 uses): A sturdy chop, and every hit has a 30% chance to STRIKE GOLD: a critical hit that knocks 2.6x as far. 5 chops.
- Piggy Bank (melee, 3 uses): The longer you wait between swings, the harder it hits (+18% per second, up to x2.5). Save up, then SMASH. 3 swings.
- Pillow (melee, 4 uses): Whump! They get drowsy, then fall ASLEEP for 2 s. Hit a sleeper and they wake up flying (x1.5). 4 whumps.
- Pinata (set down, 1 use): Set it down: it bursts into 5 candy bombs that rain down all around it. They never hit you.
- Pinball Flipper (set down, 1 use): Set it down: for 15 s it FLIPS anyone who comes close and swats shots back at whoever fired them.
- Pizza Slice (throw, 2 uses): Splat! Cheese strings them to the nearest OTHER person: they're yanked together and BONK each other away. 2 slices.
- Plunger (aimed, 2 uses): Suction onto someone right in front of you, hoist them over your head, then THROW them where you face. 2 grabs.
- Pogo Stick (self, 1 use): Ride it for 6 s: you bounce non-stop and move faster. Land on someone to stomp them.
- Popsicle (self, 1 use): Eat it: every other item you're carrying gets +1 use and is ready right now. Save it for your best item.
- Portal Pads (throw, 2 uses): Throw 2 portals (blue, then orange). Walk into one, come out of the other. Anyone can use them!
- Pufferfish (throw, 2 uses): Whoever it hits PUFFS UP: they float away helpless for 2 s, and their spikes prick anyone near them. 2 fish.
- Pumpkin (aimed, 2 uses): Pop a pumpkin over their head for 6 s: they're YOUR prey. Nobody else can knock them, but your hits knock them 1.6x as far. 2 uses.
- Rain Cloud (set down, 1 use): A storm cloud chases the nearest enemy for 8 s and rains on them (soaked, slow, no jumping). Then ZAP!
- Rocket Boots (self, 1 use): Blast off, then slam down up to 18 studs ahead: everyone near where you land gets blown away.
- Rocket Launcher (draw, 2 uses): Two rockets that fly straight and explode on impact.
- Roller Skates (self, 1 use): Skate for 8 s: you're FAST, and anyone you skate into gets RAMMED. The faster you go, the harder they fly.
- Rolling Pin (melee, 5 uses): Bonk! They fall flat and ROLL along the ground like dough for a second. Roll them right off the side. 5 bonks.
- Rubber Chicken (melee, 8 uses): SQUEAK. 8 bonks that pop people high in the air. Not far, but very funny near an edge.
- Rubber Duck (set down, 1 use): Set it down: SQUEAK! 3 times, and every squeak makes everyone near it waddle over to the duck. Put it by the edge.
- Sandwich (self, 1 use): Eat it: 4 sandwich layers stack over you for 15 s. Each hit on you knocks a layer off instead, and only 35% of it gets through.
- Satellite Dish (set down, 1 use): Set up the dish: for 14 s every shot you fire gets a satellite lock and CURVES onto the nearest enemy ahead.
- Saxophone (aimed, 2 uses): Play a riff that gets stuck in their head. It's CONTAGIOUS: anyone near them catches it. When it ends, BWAMP: harder for every person who caught it. 2 riffs.
- Seashell (blast, 1 use): Blow the conch: a big wave rolls out in front of you and SURFS everyone it reaches along with it.
- Shield (self, 1 use): Raise it: nothing can push, pull or swap you for 4 s.
- Shovel (self, 2 uses): Dig down and tunnel under the nearest enemy (untouchable while underground), then ERUPT under their feet and launch them. 2 digs.
- Shrink Ray (aimed, 2 uses): Zap someone tiny for 6 s: harder to hit, but every hit sends them 1.5x as far. 2 zaps.
- Skateboard (set down, 1 use): Leave it lying around: the first enemy who steps on it RIDES it away at top speed, straight ahead. Point it at the edge.
- Slime (throw, 2 uses): Splorp! The slime rides their head and makes them HOP around randomly for 4 s, whatever they do. 2 slimes.
- Slingshot (draw, 8 uses): Quick little shots: 8 pebbles that sting. Hold to pull back further.
- Slippery Potion (throw, 2 uses): Smash it: a patch of ice for 8 s. Anyone on it slides the way they were going and can barely steer. 2 potions.
- Smoke Bomb (throw, 1 use): Throw it: a thick smoke cloud for 6 s. Nobody inside can see out, and it hides whoever is in it.
- Snail (set down, 1 use): Set it down: the snail creeps after the nearest enemy for 20 s. Slow, but if it ever reaches them: BOOM.
- Snow Globe (throw, 1 use): Smash it: a glass dome rises there for 6 s. Nobody gets in or out and shots bounce off. Trap them, or hide.
- Snowball (throw, 6 uses): Throw it! Six small pushes. Chain a few to knock someone off.
- Snowman (set down, 1 use): A frosty snowman (10 s): stand near it and you get slower and slower, and after 2.5 s you FREEZE SOLID.
- Spear (melee, 5 uses): Long reach, narrow thrust: poke people off from further away than any other melee. 5 landed hits.
- Spiked Shell (self, 1 use): Let it go: the shell hunts down whoever is FARTHEST from you and slams into them. No aiming needed.
- Spinning Top (set down, 1 use): Spin it: everyone within 10 is swept round and round it for 3.5 s, then FLUNG off in every direction.
- Sponge (self, 1 use): Soak up hits for 6 s (you barely move). Then SQUEEZE: a splash blasts everyone near, harder for every hit it soaked.
- Spray Can (blast, 2 uses): Pepper spray! Everyone in the mist sneezes 3 times, and every ACHOO jolts them backward. 2 sprays.
- Spring Shoes (self, 1 use): 10 s of spring shoes: jump again in mid-air, up to 3 extra jumps. Knocked off? Hop back!
- Spyglass (aimed, 2 uses): Spot someone from across the map: they glow for everyone for 8 s and every hit on them knocks 1.4x as far. 2 spots.
- Squeaky Hammer (melee, 8 uses): Squeak! Bonk the same person 3 times in a row: each bonk hits harder, and the third is a HOME RUN. 8 bonks.
- Sticky Hand (throw, 3 uses): SPLAT! It sticks to their face: their controls go backwards for 3 s. Short range. 3 slaps.
- Sunflower (set down, 1 use): Plant it (15 s): standing near it, your hits knock 1.35x as far and hits on you only 0.7x. Hold your spot in the sun.
- Super Mushroom (self, 1 use): Eat it and GROW for 6 s: you barely budge when hit, and everything you hit flies 1.3x as far.
- Swapper (aimed, 1 use): Aim at someone and click to swap places with them.
- Sword (melee, 0 uses): Click to swing. Knocks back anyone in front of you.
- Tambourine (self, 2 uses): Skim it along the ground like a stone: it skips 4 times, JINGLE, bonking whoever is where it lands. 2 throws.
- Teddy Bear (set down, 1 use): Sit your teddy down somewhere safe (15 s). The next hit on you, the TEDDY goes flying instead and you pop up where it was.
- Teleport Pearl (throw, 1 use): Throw it and you teleport to wherever it lands.
- Teleport Remote (remote, 2 uses): Click to drop a beacon. Click again to beam the nearest enemy right onto it. Set a trap!
- Tennis Racket (melee, 6 uses): Swing to smack people, and any shot flying at you gets batted BACK the way you swing (it's yours now). 6 hits.
- Throwing Axe (throw, 2 uses): Two heavy spinning axes. Hold to wind up: a full throw hits nearly as hard as a full bow shot.
- Thunder Drum (pulse, 2 uses): BOOM: a shockwave around you stuns everyone close for a moment and knocks them back. 2 beats.
- TNT (set down, 1 use): Light it and drop it: 2.5 s later it blows everyone near it away (not you).
- Toaster (throw, 3 uses): POP! 3 slices of toast fly out in a spread. One is a nudge, all 3 at close range is a big shove. 3 pops.
- Top Hat (self, 1 use): Vanish into the hat for 2.5 s (nothing can touch you), then TA-DA! Pop out in a burst that blasts everyone near.
- Tornado (set down, 1 use): Let a tornado loose: it wanders off the way you face for 6 s and flings anyone it touches up and away.
- Toy Robot (set down, 1 use): Wind it up: it marches straight ahead for 8 s and BULLDOZES anyone in its way along with it. It doesn't stop at the edge.
- Traffic Cones (set down, 1 use): Two cones with caution tape between them (20 s): anyone who runs into the tape TRIPS and tumbles the way they were going.
- Trampoline (set down, 1 use): Set it down and jump on: each bounce in a row goes higher. Anyone can bounce on it. Lasts 20 s.
- Treasure Chest (set down, 1 use): A MIMIC: it looks like loot. The first enemy who walks up gets CHOMPED, then spat out the way it faces. Aim it at the edge.
- Trumpet (blast, 2 uses): TOOT! A ring of sound rolls out all around you and knocks over whoever it reaches. Jump over it to dodge. 2 toots.
- UFO (aimed, 1 use): Beam them up! The UFO lifts them, flies them the way YOU face for 1.6 s, then drops them. Steer them off.
- Umbrella (self, 1 use): Open it for 4 s: plow into people to shove them along, shots from the front bounce off, and you float down slowly.
- Vacuum (blast, 1 use): Hoover up enemy traps and gadgets in front of you (and shots flying at you), then spit the junk out in one big blast.
- Water Balloon (throw, 3 uses): SPLOOSH! Soaks everyone in the splash for 6 s: slower, and Freeze Ray, Thunder Drum and Lightning hit them way harder. 3 balloons.
- Water Gun (blast, 1 use): A 3 s water stream: keep it on someone and the push builds and builds. Soaks them too (combo item).
- Watering Can (self, 1 use): Water your feet: a beanstalk shoots you 14 studs up onto a leafy platform for 8 s, flinging off anyone next to you.
- Watermelon (throw, 1 use): A heavy lob: SMASH! A splash where it lands, and 4 slices fly out in a cross, bowling over anyone in their way.
- Whistle (self, 1 use): TWEET! Red light: everyone near you must freeze for 2 s. Whoever moves gets blown away.
- Wind Fan (blast, 2 uses): Click for a 2 s gust: everyone in front of you is blown back. Turn to aim it. 2 gusts.
- Wrecking Ball (melee, 4 uses): A slow, heavy swing that smashes right through a raised Shield. 4 hits.
- Wrench (self, 2 uses): BONK whoever is in front, and RE-WIRE every enemy gadget near you (mines, cactus, robots, chests...) to work for YOU. 2 uses.
- Yo-Yo (yoyo, 6 uses): Flick it out where you look: on the way out it knocks people away, on the way back it drags them to you. 6 flicks.

Known issues / limits (v155):
- The live bot soak can't make bots fight (execution tasks don't run the round scripts); bot item use is only proven in the offline harness soak. Worth one real playtest round with bots.
- Crab: the "sideways only" controls lock is for players; bots that get pinched are slowed instead.
- Satellite Dish: each shot is re-aimed once (0.15 s after release); boomerangs and the Teleport Pearl are left alone on purpose.
- Cuckoo Clock: booked hits on someone who is knocked out before the cuckoo are dropped.
- Many items only exist as code + harness tests; no human has played them yet. Balance numbers are first guesses.
- Glass items (UFO, Lightbulb, Bubble Tea, Slime, Crystal Ball, Lava Lamp, Fishbowl) look solid in the lineup image; in game they are see-through (fixed v153).

## v156 (lead #13, batch V1, 191 items) — added after the 6:30 summary
- Pitchfork: Fork them up and toss them OVER YOUR HEAD: they land far behind you. Stand with your back to the edge. 4 tosses.
- Penguin: A penguin bodyguard waddles beside you for 15 s and BELLY-SLIDES into any enemy who gets close. 3 slams.
- Pinwheel: Plant it: an arm of wind sweeps round it like a clock hand for 10 s, shoving whoever it hits. Jump over it!
- Candle: LIGHTS OUT: the whole map goes dark for everyone but you for 6 s. Only your candle glows.
- Firefly Jar: Pop the cork: the fireflies form a glowing BRIDGE 40 studs ahead of you for 8 s. Walk across the gap!
Checks: harness ALL PASS, live smoke 0 errors (191 items). Lineup images re-rendered for v156.

## v157 (lead #13, batch V2, 196 items)
- Hot Air Balloon: Float up for 7 s and steer: whenever an enemy is below you, a sandbag drops on them. 3 bags. A hit pops the balloon!
- Gumball Machine: Set it down: for 8 s it shoots random gumballs at enemies. Red BONK, blue slow, green sticky, yellow POP, pink makes them light.
- Ice Skate: PIROUETTE: spin for 2.5 s. Anyone close who hits you while you spin gets spun away instead. 2 spins.
- Catapult: Set it down: the first enemy who steps on it is flung into the sky and floats down slowly, helpless, for 3 s. Target practice!
- Teapot: TEA PARTY: everyone near you has to SIT DOWN for a cup of tea. They can't move for 2 s. 2 pours.
Checks: harness ALL PASS, live smoke 0 errors (196 items).

## v158 (lead #13, polish)
- Checked how all 15 newest items look in the hand. 13 were too small, especially the Battery, Ice Skate, Penguin and Pinwheel, so they're bigger now. Harness ALL PASS, live smoke 0 errors.

## v159 (lead #13, batch W1, 201 items)
- Octopus: Set it down: its tentacles grab the nearest enemy, reel them in and HURL them toward the nearest edge. 3 throws.
- Cotton Candy: SUGAR RUSH: they zoom off the way they're facing for 2 s, too fast to stop, then CRASH asleep for 1.5 s. 2 throws.
- Tuba: OOM-PAH: the first note pulls everyone near you IN, the second BLASTS them away. 2 tunes.
- Rubik's Cube: SCRAMBLE: twist it and everyone near you, you included, swaps places at random. Who ends up on the edge?
- Kazoo: BZZZT: everyone near you gets the GIGGLES for 3 s and keeps freezing up laughing. 2 buzzes.
Checks: harness ALL PASS, live smoke 0 errors (201 items).

## v160 (lead #14, batch W2, 206 items)
- Hamster Ball: Roll in a hamster ball for 6 s: the edge is a BOUNCY WALL for you (knocked toward the void? BOING, back you come). Bump people too.
- Toy Train: ALL ABOARD: the train chugs toward enemies for 8 s and HITCHES everyone it touches on behind it. End of the line: DERAIL!
- Dartboard: BULLSEYE: for 12 s every hit you land sends them flying AT your dartboard. Reach it and they're STUCK on it like a dart.
- Lighthouse: SEARCHLIGHT: its beam sweeps round for 12 s, 34 studs long. Anyone it passes is DAZZLED: frozen a moment and easier to knock.
- Yarn Ball: TANGLED: the yarn ties them to the nearest other enemy for 5 s. Knock one away and the other gets dragged along too. 2 throws.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (206 items).

## v161 (lead #14, batch X1, 211 items)
- Hedgehog: SPIKY SOCCER: a curled-up hedgehog (15 s). Enemies who touch it get PRICKED. Walk into it yourself to KICK it at them!
- Popcorn: POPPIN': for 8 s, every time you LAND from a jump, POP! A burst of popcorn knocks away everyone near you.
- Xylophone: MUSICAL CHAIRS: when the music stops, note spots appear (one fewer than players). Not on a spot in time? BLASTED.
- Lawnmower: MOWING PATTERN: it mows an outward SPIRAL for 10 s. Anyone it runs over gets MOWED out of the way.
- Volcano: ERUPTION: it rumbles, then ERUPTS and launches everyone close. Then a lava pool spreads: stand in it and you get HOT FEET.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (211 items).

## v162 (lead #14, polish)
- Checked how the 10 newest items look in the hand: 8 were too small (Hedgehog, Xylophone, Popcorn, Dartboard, Toy Train, Volcano, Lighthouse, Lawnmower), so they're bigger now; set-down sizes unchanged. Harness ALL PASS, live smoke 0 errors.

## v163 (lead #14, batch X2, 216 items)
- Sombrero: SIESTA SHADE: for 8 s nothing can slow, freeze, stun, glue or sleep you (and it shakes off what's on you). Too chill.
- Scarecrow: DON'T TURN YOUR BACK: set it up (14 s). Any enemy near it who turns their back on it gets a BOO! and leaps the way they face.
- Fire Hydrant: OPEN THE VALVE: 3 water jets (left, right, front) for 7 s. Anyone in a jet gets HOSED away along it. A water fence!
- Harmonica: THE BLUES: a sad tune gives everyone near you the BLUES for 6 s: every hit they land only knocks half as far.
- Rocking Horse: YEEHAW: ride for 7 s, faster. Every 1.2 s the horse BUCKS and kicks away anyone right BEHIND you.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (216 items).

## v164 (lead #14, batch Y1, 221 items)
- Cauldron: RIBBIT: it bubbles for 2 s, then everyone near it turns into a FROG for 4 s: no items, and they keep HOPPING the way they face.
- Flamingo Float: POOL FLOATIE: for 8 s every hit just BOUNCES you up like a pool toy instead of knocking you away.
- Beach Ball: BEACH VOLLEY: it BOINGS them up. Throw it in the middle of a JUMP and it's a SPIKE: 2.2x the knock! 3 balls.
- Snowboard: SHRED: 7 s on a snowboard, fast. Every hard turn you CARVE sprays snow out the side and shoves whoever is there.
- Treasure Map: X MARKS THE SPOT: an X appears nearby for 10 s. Whoever reaches it FIRST (anyone!) gets GOLD RUSH: next 3 hits x1.6.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (221 items). (Design note: a hot-potato Beach Ball was dropped because the v120 Hot Potato already does that.)

## v165 (lead #15, batch Y2, 226 items)
- Wind-up Mouse: EEK! The wind-up mouse ZIPS from enemy to enemy (up to 5), and everyone it scurries under FLIPS up off their feet.
- Maracas: FEEL THE RHYTHM: for 8 s a beat plays. Hits you land ON the beat knock 1.8x as far (off-beat a bit weaker).
- Tiki Torch: RING OF FIRE: a ring of flames closes in round the nearest enemy for 4 s (touch it and you bounce back in). Then FWOOSH: blasted up.
- Bagpipes: HIGHLAND FLING: grab the nearest enemy, SPIN them round you like a hammer throw, then let go the way you face. 2 flings.
- Totem Pole: THREE SPIRITS: FROG reels in the nearest enemy, BEAR roars everyone near away, EAGLE snatches the farthest into the sky.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (226 items).

## v166 (lead #15, polish, 226 items)
- Held-size check of the 15 newest (X2, Y1, Y2) in a rendered hand pose: 8 were too small in the hand and are bigger now (Wind-up Mouse, Maracas, Treasure Map, Snowboard, Fire Hydrant, Rocking Horse, Tiki Torch, Totem Pole). Placed items keep their placed size. Harness ALL PASS, smoke 0 errors.

## v167 (lead #15, batch Z1, 231 items)
- Igloo: SNOWED IN: the igloo drops over the nearest enemy and seals them in for 2.5 s (untouchable). Then it BURSTS: everyone near is blasted away and the one inside pops up.
- Toy Ship: BROADSIDE: the pirate ship sails straight ahead for 8 s, firing cannons out of BOTH sides at anyone beside its course.
- Windsock: CHANGING WINDS: for 10 s wind blows every enemy within 40 studs the way the sock points, and it swings round 90 degrees every 2.5 s.
- Chopsticks: PLUCK & DUNK: pinch the enemy in front like a dumpling, lift them up high, then DUNK them down; the slam knocks away everyone near. 2 uses.
- Bonsai: WHIPLASH: the little tree grows for 10 s; the first enemy to come close gets whipped by a branch, harder the longer it grew (20 to 72).
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (231 items).

## v168 (lead #15, batch Z2, 236 items)
- Gramophone: ECHO: put a record on. For 10 s every hit you land ECHOES 1.2 s later and hits them again (0.7x). One hit, two knocks.
- Rotary Phone: CALL FORWARDING: for 8 s the next 2 hits on you are FORWARDED: the nearest other enemy goes flying instead.
- Ladder: TIMBER! The ladder stands up and topples forward (11 studs). Everyone under it is PINNED for 1.5 s, then flipped up. 2 uses.
- Mop: SWEEP UP: everyone in front of you is swept into ONE pile ahead and stuck there for a moment. Then hit the pile. 3 sweeps.
- Seesaw: WHAT GOES DOWN...: you and the nearest enemy share a seesaw for 8 s. Every time YOU land a jump, THEY fly up (higher if you fell further).
Also: Windsock, Rotary Phone and Seesaw are bigger in the hand. Checks: harness ALL PASS (new tests for each), live smoke 0 errors (236 items).

## v169 (lead #15, batch AA1, 241 items)
- Jukebox: MOSH PIT: for 8 s, any two enemies near the jukebox who get close to EACH OTHER slam-dance and bounce apart.
- Paper Lantern: LIT UP: the lantern hangs over the nearest enemy for 8 s. Every hit on them bursts sparks that knock away everyone near them.
- Banjo: TWANG: a giant banjo string links you to the nearest enemy for 6 s. Anyone ELSE who touches it gets twanged away. 2 uses.
- Kayak Paddle: ESKIMO ROLL: roll 11 studs the way you're moving, untouchable mid-roll, splashing anyone you roll through. 3 rolls.
- Wishing Well: BOTTOMLESS: the first 3 enemies who walk up to it fall IN, and 1.5 s later a geyser shoots them out sky-high in a random direction.
Checks: harness ALL PASS (new tests for each), live smoke 0 errors (241 items).

## v170 (lead #15, batch AA2, 246 items)
- Snow Cone: SNOWBALL EFFECT: a snowball rolls ahead for 3 s, scooping up every enemy it meets and growing. Then it BURSTS. Off an edge, they go with it.
- Traffic Light: RUSH HOUR: enemies near the light must obey. GREEN: they're forced to GO straight ahead. RED: they STOP dead. Two cycles.
- Croquet Mallet: ROQUET: whack the enemy in front, and whoever they fly into gets knocked on too, and so on, like billiard balls. 3 whacks.
- Fortune Cookie: YOUR FUTURE: an arrow appears over the nearest enemy. 3 s later they're flung exactly that way. 2 cookies.
- Metronome: TICK-TOCK: a giant pendulum swings back and forth in front of it for 8 s, swatting whoever gets in its way.
Checks: harness ALL PASS (new tests for each; the soak's minimum-hits bar is now 8 because so many items are placed/self), live smoke 0 errors (246 items).

## v171 (lead #15, polish, 246 items)
- Windsock: the sock now points the way the wind blows (it pointed into the wind). Placed Rotary Phone and Seesaw are bigger next to a character. Checked a rendered row of the 11 newest placed items next to a character for size. Harness ALL PASS, smoke 0 errors.

## v172 (lead #16, batch AB1, 251 items)
- Microphone: SIMON SAYS: three commands every enemy near you must obey: HOP! SPIN (facing a random way)! BACK UP (9 studs, hope there's floor)!
- Hoverboard: HOVER: ride for 6 s at the same height (glide across gaps), faster. The underglow ZAPS anyone you skim past. A hit knocks you off.
- Sled: PASSENGER: the first enemy who touches the sled is plopped in, YANKED to you on the rope, and flung right over your head.
- Telescope: LONG SHOT: for 10 s, the farther from you a hit lands, the harder it knocks (up to 2x at 40 studs).
- Dynamite: FUSE CHASE: the lit fuse spark races along the ground after the nearest enemy for 7 s. If it catches them: BOOM.
Checks: harness ALL PASS (new tests for each), held sizes checked in a render, live smoke 0 errors (251 items).

## v173 (lead #16, batch AB2, 256 items)
- Magic Lamp: GENIE'S PUPPET: the genie lifts the nearest enemy and holds them in front of you for 3 s. Turn to carry them out over the void, then they DROP. A hit knocks them free.
- Horseshoe: LUCKY STREAK: for 10 s, every hit you land in a row knocks 25% harder than the last (up to 2x). Get hit and the streak resets.
- Trident: THROW & RECALL: hurl it 24 studs (it pokes anyone on the way) and it sticks; 2 s later it flies back to your hand, dragging everyone in its path with it. 2 throws.
- Stopwatch: TIME BANK: for 6 s your hits don't knock yet, they're banked. At the DING every banked hit lands at once (+10%).
- Hula Hoop: HULA LOOP: the hoop drops over the nearest enemy and they wobble round in a big circle for 4 s. 2 hoops.
Checks: harness ALL PASS (new tests for each; soak projectile bar now 5 because most new items are self/placed), held sizes checked in a render, live smoke 0 errors (256 items).

## v174 (lead #16, polish, 256 items)
- Magic Lamp: a little glowing genie now floats over your shoulder with a magic beam to the enemy it is holding. Stopwatch: a DING IN 6..1 countdown over your head so everyone can see when the bank pays out. Harness ALL PASS, smoke 0 errors.

## v175 (lead #16, batch AC1, 261 items)
- Didgeridoo: RUMBLE: a deep drone makes the ground under everyone near you vibrate for 4 s, shoving them a little in random directions.
- Trophy: FETCH: toss the trophy 22 studs. For 2.5 s every enemy near you can't help running to grab it. Throw it past the edge.
- Scooter: MOMENTUM: ride for 7 s, speeding up the whole time (up to 2x). Ram someone: the faster you're going, the farther they fly.
- Abacus: LINE 'EM UP: every enemy near you slides into a neat single-file row in front of you, stuck there a moment. 2 uses.
- Typewriter: CLACKETY-CLACK: for 6 s it fires keys down the lane in front of it, then DING: the carriage return slams everyone in the lane sideways.
Checks: harness ALL PASS (new tests for each), held sizes checked in a render, live smoke 0 errors (261 items).

## v176 (lead #16, batch AC2, 266 items)
- Crown: CROWNED: the crown lands on the nearest enemy. For 5 s every other enemy is drawn to their new king, then the crown POPS and blasts the whole court away.
- Dreamcatcher: DREAM CATCHER: for 12 s it catches every enemy shot that flies near it, then fires each one back at the nearest enemy, as yours.
- Pinecone: PINE BURST: it bonks the nearest enemy, then bursts into seeds that pelt the 3 enemies standing closest to them. 3 pinecones.
- Shuriken: NINJA STEP: the star hits the enemy in front of you and you POOF right behind them. Your next hit within 2.5 s is a BACKSTAB (1.8x). 2 stars.
- Easel: PAINT BY NUMBERS: the 3 enemies nearest the easel get 1, 2, 3 painted over their heads. Hit them in order: 1.5x, then 2x, then 2.5x.
Checks: harness ALL PASS (new tests for each, incl. a real enemy snowball caught by the Dreamcatcher), held sizes checked in a render, live smoke 0 errors (266 items).

## v177 (lead #16, polish, 266 items)
- Placed Dreamcatcher now hangs in the air (it was half sunk in the ground); placed Easel bigger. Checked a render of the newest placed items (Telescope, Sled, Typewriter, Dreamcatcher, Easel) next to a character. Harness ALL PASS, smoke 0 errors.

## v178 (lead #16, batch AD1, 271 items)
- Raygun: POLARITY: zap the 2 nearest enemies with + and -. They zoom into each other and CLONK, then both fly sideways. 2 zaps.
- Nunchucks: FLURRY: a 1.6 s whirl of rapid little hits on everyone close, then a big finisher. 2 flurries.
- Violin: CRESCENDO: a 4 s song that swells louder. The longer an enemy listens, the harder the final note blasts them away.
- Compass: OFF COURSE: for 6 s, every hit on the enemies near you sends them 90 degrees off, left or right.
- Pineapple: CONGA: up to 4 enemies near you join a conga line behind you and follow your exact path for 4 s.
Checks: harness ALL PASS (new tests for each), held sizes checked in a render, live smoke 0 errors (271 items).

## v179 (lead #17, batch AD2, 276 items)
- Snorkel: HOLD YOUR BREATH: for 5 s the enemies near you must NOT jump. Anyone who does gets DUNKED: dragged down and shoved away.
- Hammock: LULLABY: the first enemy who wanders close is scooped in and rocked to sleep for 2 s, then FLIPPED out the far side. Works twice.
- Joystick: MIRROR MODE: every enemy near you is flipped to the opposite side of you, same distance away. Stand by an edge. 2 flips.
- Acorn: NUTS!: bonks the nearest enemy, then a squirrel chases them for 4 s, nipping their heels so they keep hopping forward. 2 acorns.
- Burger: STACK ATTACK: all 6 layers fly at the nearest enemy one after another, and if they all land, the top bun SLAMS.
Checks: harness ALL PASS (new tests for each), held/placed sizes checked in a render (Burger made bigger), live smoke 0 errors (276 items).

## v180 (lead #17, polish, 276 items)
- Burger: the 6 flying layers are now the real burger pieces (bun, patty, cheese, tomato, lettuce, sesame top bun), spinning like frisbees.
- Acorn: the squirrel that chases you is now a proper little squirrel (head, ears, eyes, pink nose, big curled tail) facing whoever it chases.
Harness ALL PASS, smoke 0 errors.

## v181 (lead #17, batch AE1, 281 items)
- Piano: GLISSANDO: 8 giant keys light up one after another down the lane in front of the piano, and anyone on the lit key SURFS the wave to the end. 3 runs.
- Taco: TOO SPICY: the nearest enemy gets a ghost-pepper taco. 1.5 s later they breathe FIRE the way they face (blasting their own friends) and the recoil throws them backward.
- Sushi: FILLET: dash 12 studs straight ahead like a chef's knife. Everyone you slice through is split off to the LEFT or RIGHT.
- Pretzel: TIED IN A KNOT: the 2 nearest enemies are tied together for 6 s. Knock one off and the other gets dragged after them.
- Bellows: RASPBERRY: pump the nearest enemy full of air until they float, then let go: they ZIP around wildly like a let-go balloon.
Checks: harness ALL PASS (new tests for each), held/placed sizes checked in a render (Sushi, Bellows and the placed Piano made bigger), live smoke 0 errors (281 items).

## v182 (lead #17, batch AE2, 286 items)
- Flute: MELODY LINE: for 6 s you draw a line of music notes wherever you walk. Enemies who touch it are swept back to where you STARTED and flung off the end. Start at an edge!
- Microscope: OUTBREAK: the first enemy near it catches a germ and COUGHS every 1.2 s (hopping in random directions). It's contagious: anyone who gets close catches it too.
- Coconut: PALM TREE: a palm tree shoots up in front of you. For 8 s, whoever stands under it gets BONKED by falling coconuts.
- Waffle: SHORT STACK: 4 waffles stack up under the nearest enemy, lifting them higher and higher, then the tower TOPPLES and they fall off the top.
- Tetherball: WIND UP: the ball swings round the pole, and every lap the rope wraps shorter, so it goes FASTER and hits HARDER until it's all wound up.
Checks: harness ALL PASS (new tests for each, incl. the germ spreading to a second enemy), held/placed sizes checked in a render (Flute and Waffle made bigger), live smoke 0 errors (286 items).

## v183 (lead #17, polish, 286 items)
- Pretzel: a big salty pretzel now bobs and spins at the knot in the middle of the rope, so you can see who is tied to who.
- Microscope: the lamp glows germ-green and pulses, with green spores floating up off the slide while it's active.
Harness ALL PASS, smoke 0 errors.

## v184 (lead #17, batch AF1, 291 items)
- Snow Shovel: PLOW: for 4 s everyone in front of your shovel piles up on the blade and gets pushed along WITH you. Walk them to the edge.
- Rollerblade: HIP CHECK: roller derby. For 6 s, any enemy who comes up right beside you gets hip-checked out sideways.
- Gumdrop: SWEET SPOT: a gumdrop sticks to the nearest enemy's back for 6 s. Hits from BEHIND knock 2x, from the front only 0.6x.
- Harp: STRINGS: 5 glowing harp strings fan out in front of it for 10 s. Anyone who crosses a string gets PLUCKED back across it.
- Unicycle: TIGHTROPE: a tightrope shoots 30 studs ahead and you ride across it on the unicycle, even over gaps. Anyone in the way gets bumped off.
Checks: harness ALL PASS (new tests for each), held/placed sizes checked in a render (Rollerblade and Snow Shovel made bigger), live smoke 0 errors (291 items).

## v185 (lead #17, batch AF2, 296 items)
- Origami Crane: FLOCK: 5 paper cranes circle the nearest enemy, then dive at them one by one from 5 different directions. The last one hits hardest.
- Gavel: VERDICT: a giant gavel slams down on whoever LAST hit you (up to 50 studs away), pins them for 1 s, then bounces them off. Revenge.
- Tuning Fork: RESONANCE: everyone near you resonates: 5 pulses push them OUT, IN, OUT, IN, each stronger, until the last one sends them flying.
- Castanets: OLE!: for 5 s you're a matador. Any enemy who rushes at you gets sidestepped and sent sailing past you, faster than they came.
- Paper Fan: PAPER-LIGHT: the 3 nearest enemies turn to paper for 5 s. They flutter down slowly, and every hit blows them 1.6x as far.
Checks: harness ALL PASS (new tests for each, incl. the Gavel picking the real culprit over a nearer bystander), held sizes checked in a render (Crane and Castanets made bigger), live smoke 0 errors (296 items).

## v186 (lead #17, polish, 296 items)
- Snow Shovel: a snow pile now builds up on the blade in front of you, growing with every enemy you plow, and bursts at the end.
Harness ALL PASS, smoke 0 errors.

## v187 (lead #18, batch AG1, 301 items)
- Pancake: ROLL-UP. The nearest enemy gets rolled up in a pancake for 3 s: stuck in place, and any hit sends them rolling 1.5x as far.
- Snowflake: KALEIDOSCOPE. A giant snowflake spins over the nearest enemy, then fires 6 ice beams out from them in a star; anyone on a beam is blasted away.
- Toilet: GOTTA GO. The nearest enemy suddenly has to go: they run to the toilet, sit stuck for a second, then get FLUSHED sky-high. Twice.
- Bathtub: SLOSH. For 8 s the bath sloshes everyone near it one way, then the other, harder every time.
- Service Bell: LAST CALL. DING: everyone near you has 3 s to leave. DING DING: whoever stayed is bounced out.
- Harness: 5 new tests, ALL PASS. Smoke 0 errors. Rollback TEST-pre-v187.rbxl.

## v188 (lead #18, batch AG2, 306 items)
- Salt Shaker: SPILLED SALT. The 3 nearest enemies are JINXED for 8 s: every item they try has a 50% chance to BACKFIRE (wasted, and it blows them backward).
- Walrus: BLUBBER. For 6 s you're a big blubbery walrus: hits barely move you, and anyone who bumps into you bounces off.
- Robot Arm: CLAW MACHINE. The claw grabs the nearest enemy, hoists them up, swings them out over the nearest drop and lets go. 2 prizes.
- Mushroom Lamp: TOPSY-TURVY. For 8 s, enemies in its glow walk the OPPOSITE way they try to go.
- Wheelbarrow: RUNAWAY BARROW. The nearest enemy is plopped into a wheelbarrow with no brakes for 5 s: it won't stop and barely steers.
- Harness: 5 new tests, ALL PASS. Smoke 0 errors. Rollback TEST-pre-v188.rbxl. Lineup re-rendered (306).

## v189 (lead #18, polish, 306 items)
- Toilet: the lid slams shut after every flush, then pops back open for the next one.
- Service Bell: a giant bell sits in the middle of the LAST CALL ring; its button goes DING, then DING DING when the time is up.

## v190 (lead #18, batch AH1, 311 items)
- Llama: DON'T STAND BEHIND IT. It spits at whoever's in front and buck-kicks anyone who sneaks up behind it. 14 s.
- Bagel: EVERYTHING BAGEL. Bonks the nearest enemy, then bounces to the next nearest, up to 6, harder every bounce.
- Periscope: TORPEDO. Runs under the floor (only bubbles show) and erupts under the first enemy it passes.
- Thermos: THERMAL. A column of hot air for 5 s: enemies in it float up helplessly and hits on them go 1.4x.
- Lobster: SNIP SNIP. Pinches the nearest enemy and snips the item in their hand in half.
- Harness: 6 new checks, ALL PASS. Smoke 0 errors. Rollback TEST-pre-v190.rbxl. Lineup re-rendered (311).
