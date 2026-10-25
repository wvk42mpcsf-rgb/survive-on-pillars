# ITEMS-DESIGN (Survive On Pillars, v96+ item overhaul)

Every number lives in ReplicatedStorage.ItemSystem.ItemDefs. Knockback = the game's standard push: a 0.4 s BodyVelocity of
dir * power + up * power * lift (Tank kit takes 35% less; Shield / Fortify / Sloth = immune). Items arrive every 5 s (unchanged).
For scale: the old items pushed at 60 (Wind Blower radius 30, Laser Sword) to 80 (Bomb Launcher) on 5-12 s cooldowns, unlimited uses.

| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Bow | charge (hold 1.0 s) | 22 (tap) -> 56 (full draw), lift 0.32 | 0.75 s | 3 arrows | arrow 60 -> 175 studs/s, gravity 75 | BedWars arc + landing ring; server simulates the arrow; draw can't be faked (server caps charge by held time) |
| Sword | melee | 40, lift 0.45 | 0.6 s | unlimited | 8 studs (+2.5 latency grace), front arc (dot >= 0.25), up to 2 targets | hold to keep swinging (mobile) |
| Energy Drink | self | - | - | 1 | - | 0.75 s drink, then 8 s of +35% speed and x1.5 jump height |
| Shield | self | - | - | 1 | - | 4 s: can't be pushed, pulled or swapped; arrows bounce off |
| Snowball | throw (0.45 s wind-up) | 16 -> 30, lift 0.4 | 0.35 s | 6 | 55 -> 115 studs/s, gravity 80 | small pushes that chain |
| Fireball | throw (0.6 s) | blast 58 (centre) -> 26 (edge of 10 studs), lift 0.5 | 0.8 s | 2 | 45 -> 95, gravity 55 | explodes on any hit; thrower immune; shielded people block |
| Knockback Stick | melee | 64, lift 0.5 | 1.0 s | 4 hits (whiffs free) | 7 studs, 1 target | the big smack |
| Teleport Pearl | throw (0.55 s) | - | - | 1 | 55 -> 120, gravity 60 | you land where it hits (on top, or just off a wall); lost if it falls in the water |
| Baseball Bat | melee (0.2 s wind-up) | 54, lift 0.55 | 1.25 s | 5 landed hits | 8.5 studs, wide arc (~200 deg), up to 3 | slow heavy home-run swing |
| Boxing Glove | melee + lunge | 48, lift 0.3 | 0.9 s | 6 punches (misses count) | lunge 34 studs/s for 0.16 s, then 6.5 studs | closes the gap; lunging off an edge is on you |
| Slingshot | charge (0.6 s) | 12 -> 34, lift 0.3 | 0.45 s | 8 pebbles | 70 -> 150 studs/s, gravity 85 | the light, fast Bow |
| Feather | self | - | - | 1 | - | 7 s: fall speed capped at 16, 2 mid-air flaps (40 up); recovery item |
| Swapper | target | - (counts as your knock) | - | 1 | 90 studs, 9 deg cone, line of sight | swap places; highlights who you'd swap with |

Bots: same items through the same server code (BotUseItem -> ItemHandler.perform), beginner aim: correct arc + Gaussian error scaled by (1 - skill) + a 15% deliberate miss; bots draw 55-100%.

## v99 balance pass: how far each hit throws someone (pillars are 48 studs wide -> 24 from the centre to an edge; 88 apart)
Distance = 0.4 s of push + the hop after it (gravity 196.2). >= 24 means a knock-off from the middle of a pillar.

| Hit | Push | Lift | ~Studs thrown | From the centre |
|---|---|---|---|---|
| Bow full draw | 56 | 0.32 | 45 | KO |
| Bow tap | 22 | 0.32 | 13 | no |
| Snowball full | 30 | 0.4 | 21 | 2 hits |
| Slingshot full | 34 | 0.3 | 23 | 1-2 hits |
| Fireball centre / edge | 50 / 24 | 0.5 | 46 / 17 | KO near the blast |
| Sword | 40 | 0.45 | 31 | KO (same pillar only) |
| Knockback Stick | 64 | 0.5 | 61 | KO (same pillar only) |
| Baseball Bat | 54 | 0.55 | 50 | KO (same pillar only) |
| Boxing Glove | 48 | 0.3 | 35 | KO (same pillar only) |

Why melee is still worth it: pillars are 88 apart, so melee needs a way over: Teleport Pearl, Swapper, a kit jump/flight, or the middle loot pillar. Pearl + Bat is the combo.
v99 changes: Bow 3 arrows / 56 (was 5 / 60: five one-shots was the clear best item); Fireball 50->24 over 9 studs (was 58->26 over 10); Swapper range 120 (90 could not reach the next pillar); Feather fall cap 9 + 3 flaps at 50 (was 16 / 2 / 40: it couldn't bring you back).

## v103 batch B4 (lead #3)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Golden Apple | self (0.6 s eat) | - | - | 1 | - | 6 s: item pushes on you x0.5 (Shield = immune for 4 s; apple = half for 6 s). Kit abilities unaffected. Bots eat it when someone is close / they were just hit |
| Throwing Axe | throw (0.5 s wind-up) | 26 -> 48, lift 0.4 | 0.7 s | 2 | 55 -> 105 studs/s, gravity 70 | heavy, slower and loopier than the Bow; tumbles end over end; sticks in walls |
| Banana Peel | place | slip 38, lift 0.15 (in the victim's walking direction) | 0.6 s | 2 peels (max 2 down) | 3 ahead, 2.0 trigger radius, arms 0.5 s, 30 s life | no jump for 0.9 s after a slip; ~20 studs of slide = a KO only near an edge |
| Spear | melee (0.16 s thrust) | 46, lift 0.35 | 0.9 s | 5 landed hits | 11 studs (+2.5 grace), narrow (dot >= 0.75), 1 target | the long-reach melee: ~33 studs thrown = KO from the middle (same pillar only) |

## v104 batch B5 (lead #3)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Hammer | melee (0.35 s overhead wind-up) | 40, lift 0.7 (popped up) | 1.6 s | 3 slams (misses count) | 8 studs ALL around you, up to 6 | ~27 studs thrown each; the wind-up is the counterplay; shockwave ring |
| Smoke Bomb | throw (0.45 s) | - | 0.5 s | 1 | 45 -> 95 studs/s, gravity 70 | 14-stud cloud for 6 s: your screen greys out inside; bots in it (or aiming into it) don't shoot |
| Ice Wand | charge (0.35 s) | 12 -> 16, lift 0.2 | 0.6 s | 3 bolts | 110 -> 140 studs/s, gravity 25 (nearly straight) | a hit slows to 60% speed for 2.5 s (blue tint); combo setup, not a KO tool |

## v106 balance (lead #4)
- Rocket Launcher blast 52 -> 48 at the centre, 24 -> 22 at the edge (0.35 s charge + near-straight 110 studs/s flight made it the strongest ranged item; a direct hit still knocks off from the middle).

## v107 batch D (lead #4)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Boomerang | throw (0.45 s wind-up) | 22 -> 32, lift 0.35 | 1.2 s | 3 | out 26 -> 54 studs and back (round trip 1.2 -> 1.7 s) | curved teardrop path (6-stud bulge to the right), back to the throw spot; each person hit once per throw, out AND back (~21 studs thrown at full = 2 hits from the middle); a wall or floor ends it |
| Fishing Rod | charge (0.5 s) | pull 26 -> 36 toward the caster, lift 0.5 | 1.1 s | 3 casts | bobber lob 50 -> 92 studs/s, gravity 65 (reaches the next pillar) | a hook PULLS: ~27 studs at full = off the far pillar from its middle; on your own pillar it just drags them to you; slow lob = dodgeable |
| Rubber Chicken | melee | 24, lift 1.1 | 0.6 s | 8 bonks (misses free) | 7.5 studs, front arc, up to 2 | the joke weapon: ~12-stud pop up, ~21 studs thrown = a knock-off near an edge only |
| Jump Pad | place | - (launch: up 66 for 0.18 s + forward 54 for 0.95 s) | - | 1 (20 s life, 1 down) | ~50 studs the way it faces | anyone who steps on it, owner too, once per second; launching an enemy off = the owner's knock. The gap between pillars is 40 studs: placed near your rim it reaches the next pillar, placed in the middle it throws you off the far side |

## v111 batch E1 (lead #6): new mechanics, not reskins
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Grappling Hook | charge (0.3 s) | none (mobility) | 1.2 s (+ while reeling) | 3 | claw 125 -> 150 studs/s, gravity 20, life 0.72 s (~100 studs: reaches the next pillar, 40 studs rim to rim) | reels the thrower to the bite at 80 studs/s (eases in, small hop on arrival); a pillar side within 14 studs of the top climbs onto the top; a person: you land 4 studs in front of them. Cancels a knock already on you (a recovery tool), a later hit cancels the reel. Water = no reel |
| Gravity Bomb | throw (0.55 s) | pull 21 studs/s (x0.55 at the rim -> x1 at the core) for 1.1 s, then blast 36 -> 20 in 9 studs, lift 0.6 | 0.8 s | 1 | lob 45 -> 90 studs/s, gravity 60 | pulls everyone within 16 studs (not the thrower) into a bunch, then pops them out; thrown at an enemy's rim it drags people to the edge first. Shield immune; the pull counts as the thrower's knock |
| Bubble Wand | charge (0.45 s) | trap: up 7 for 0.45 s, then drift 7 studs/s for 2.2 s total (~15 studs) | 1.3 s | 2 | bubble 38 -> 62 studs/s, gravity 6, life 2.4 s (slow, dodgeable) | trapped = helpless (can't walk); drifts the bubble's way, pops after 2.2 s and they drop ~3 studs. Any hit pops it early (a combo window), Shield / Frying Pan block it, their own Grappling Hook breaks out |
| Wind Fan | gust (click) | pulses every 0.45 s: 17 (close) -> 9 (22 studs), lift 0.12 | 2 s gust + 1 s | 2 gusts | 22-stud cone (~44 deg) | a held 2 s push: ~6 studs per pulse close up, ~25-30 studs total if you walk after them; you aim it with the camera; turning it away / putting it away stops it |

## v112 batch E2 (lead #6)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Magnet | target (point + click) | yank 18 toward you, lift 0.3 | 1.5 s | 2 | 40 studs, 16 deg cone | steals the held item (else a random backpack one) with its uses; the item economy is fast (an item every 5 s), so the steal is a swing, not a win. Shield blocks |
| Portal Pads | throw (0.5 s) | - | 0.6 s | 2 throws = 1 pair | lob 45 -> 95 studs/s, gravity 70 (reaches the next pillar) | needs ground (water / no ground = 'A portal needs ground', throw kept? no: used). Anyone, 1.5 s cooldown at both ends, closes 25 s after the pair. A new pair closes your old one |
| Lightning Staff | target (instant) | 30 -> 22 -> 16 (chain), lift 0.4 | 1.5 s | 2 | 45 studs, 14 deg cone; jumps 14 studs | no travel time but a narrow cone and weaker than a full bow shot (56); the chain punishes groups. Each link's own Shield blocks just that link |
| Mirror Shield | self (4 s) | reflects | - | 1 | front half | reflected shot keeps its charge and is aimed back at the shooter, credited to the holder. Not boomerang / grapple. Melee and blasts still land (unlike the Shield) |

## v113 batch F1 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Lasso | charge throw (0.45 s) | 0, then leash drag (max 34/s) | 1.4 s | 2 | 55 -> 95 studs/s, gravity 45 | 12-stud leash for 2.2 s; Shield slips it; ends on round reset |
| Shrink Ray | target (instant) | - (x1.5 pushes taken) | 1.5 s | 2 | 50 studs, 12 deg cone | scale 0.55 for 6 s; protected = blocked |
| Glue Bomb | throw (0.5 s) | - | 0.8 s | 2 | 45 -> 90 studs/s, gravity 65 | 6-stud puddle 6 s: 40% speed, no jump |
| Thunder Drum | pulse (0.3 s windup) | 16, lift 0.5 + 0.8 s stun | 2.0 s | 2 | 13-stud radius | Shield blocks; the windup is the counterplay |

## v114 batch F2 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Balloons | self (7 s) | - | 0.5 s | 1 | rise up to 16 | 3 balloons: rise 9 / hover 3 / sink -4 by count; any hit pops one; can cross the 40-stud gap if not shot |
| Decoy | place | blast 44 -> 24, r 8 | 0.5 s | 1 | trigger r 5 | bots within 110 retarget to it; 8 s; owner not blasted |
| Cannon | place sentry | cannonball blast 46 -> 24, r 6 | 1.8 s between shots | 1 (3 shots) | 110 | lob speed 92, gravity 60, slight lead; 7.5 s max |
| Trampoline | place (20 s) | - | - | 1 | r 2 | vertical 70/88/105 (≈12/20/28 studs) combo within 1.6 s; anyone |

## v115 batch G1 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Freeze Ray | target (instant) | next hit x1.4 | 1.5 s | 2 | 45, 12 deg | frozen 1.5 s: no move/jump/items; Shield blocks |
| Honey Pot | throw (0.5 s) | 8 -> 14 | 0.8 s | 2 | 50 -> 92 studs/s | direct hit: no items 4 s |
| Cloud Jar | place (no ground needed) | - | 1.0 s | 2 | 5 ahead / under you | solid 4.8 x 2.6 floor, 7 s, max 2 |
| Hourglass | self | - | 0.5 s | 1 | - | rewind to position 3 s ago (5 Hz trail, 5 s kept) |

## v116 batch G2 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Wrecking Ball | melee (0.3 s windup) | 58, lift 0.45 | 1.6 s | 4 | 9, wide arc, 2 targets | breaks a raised Shield |
| Pogo Stick | self (6 s) | stomp 42, lift 0.6 | 0.5 s | 1 | under you | auto-bounce 58, speed x1.25 |
| Rocket Boots | self | landing blast 52 -> 22, r 11 | 0.5 s | 1 | lands up to 18 ahead | a knock mid-flight cancels |
| Pinata | place (1.6 s fuse) | 5 x blast 34 -> 16, r 5 | 0.5 s | 1 | ring ~19 studs | owner immune |

## v117 batch H1 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Bee Hive | self | 3 x sting 18 + slow 0.7 1 s | 0.5 s | 1 | seek 60 | bees speed 34, life 4.5 s |
| Anvil | target, 0.9 s delay | 40 + 1 s stun | 1.5 s | 2 | 55, 14 deg | dodge by leaving the 4-stud shadow |
| Jack-in-the-Box | place (20 s) | 48 along facing | rearm 1.2 s | 1 (3 punches) | 7 front x 3.5 wide | owner immune |
| Slippery Potion | throw | - | 0.8 s | 2 | 45 -> 90 studs/s | ice r 3.2, 8 s, slide >= 18 studs/s |

## v118 batch H2 (lead #7)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Magic Carpet | self (6 s) | - | 0.5 s | 1 | ~180 studs of flight | level, fwd 30; knock ends it |
| Tornado | place (6 s) | 44, lift 1.1 | 0.5 s | 1 | wanders ~42 studs | owner can be flung (no knock credit) |
| Megaphone | gust (instant) | fear: run away 20 for 1.4 s | 1.5 s | 2 | 24 studs, 35 deg | Shield blocks |
| Kite | self (8 s) | - | 0.5 s | 1 | glide ~34/s fwd, sink 6 | only while airborne |
| Watermelon | throw | blast 20-36 r5 + slices 34 | 0.8 s | 1 | 4 lanes x 15 studs | Shield blocks |
| Fishing Net | self (3.5 s) | - | 0.5 s | 1 | front 78 deg | boomerang not caught; gives 1-use item |
| Confetti Cannon | confetti | 42, lift 0.45; recoil 52/30 | 0.9 s | 2 | 11 studs, 40 deg | bots x0.45 recoil |
| Anchor | self (6 s) | - | 0.5 s | 1 | chain 7 | pull 18-60/s, lantern snaps |
| Rubber Duck | place (3 squeaks) | lure 16/s for 1 s | 0.5 s | 1 | r18 | Shield blocks, noJump |
| Cactus | place (15 s) | 36, lift 0.35 | 0.5 s | 1 | r2.3 bumper | owner exempt, Shield blocks |
| Garden Rake | place trap | dizzy 2.5 s | 0.5 s | 1 | r2 | one-shot |
| Disco Ball | place (5 s) | sway 11/s per beat | 0.5 s | 1 | r14 | Shield ignores |
| Toaster | throw volley 3 | 14-20 each | 0.7 s | 3 | 8 deg spread | |
| Paper Airplane | throw pierce 4 | 22-30 | 0.6 s | 2 | glide g9 | ignores Shield/Mirror/Net |
| Rolling Pin | melee + dough roll | 14 + roll 24/s 1.1 s | 0.6 s | 5 | 7 | ground roll, no lift |
| Sponge | self (6 s) | squeeze 18+12/soak r10 | 0.5 s | 1 | - | hits on you x0.25, 3 soaks max |
| Pufferfish | throw | puff 2 s, prick 30 r4.5 | 0.8 s | 2 | - | thrower not pricked |
| Hockey Stick | throw (puck) | 24-34 per hit | 0.7 s | 3 | ricochet 28 | 3 hits |
| UFO | target | lift 7 + carry 13/s 1.6 s | 1.2 s | 1 | 45, 18 deg | Shield blocks |
| Parachute | self (20 s armed) | - | 0.5 s | 1 | auto-deploy 6 below footing | one save, hit cancels |
| Tennis Racket | melee + parry | 24 | 0.55 s | 6 | 7 / parry 8 | parry uses a charge |
| Snail | place (20 s) | blast 30-56 r6 | 0.5 s | 1 | crawl 4.5/s, sight 60 | ground only |
| Jelly | place (15 s) | catch | 0.5 s | 1 | r3.4 | stops knocks (anyone) |
| Popsicle | self | +1 use all | 0.5 s | 1 | - | resets cooldowns |
| Lightbulb | self | blind 2.2 s | 0.8 s | 2 | 32, facing | Shield blocks |
| Bubble Tea | self (8 s) | 13 per pearl | 0.5 s | 1 | sight 42, every 0.8 s | auto-aim |
| Spray Can | gust sneeze | 3 x 26 | 0.9 s | 2 | 13, 32 deg | delayed jolts |
| Trumpet | gust wave | 36 | 1.0 s | 2 | ring to 30 in 1.5 s | jump to dodge |
| Bomb Bag | throw -> mine | 30-60 r7 | 0.8 s | 2 | trigger 3.5, 20 s | max 2 mines |
| Pinball Flipper | place (15 s) | 50 sideways | 0.5 s | 1 | 4.5; swat 6 | reflects shots |
| Bounce Shroom | place (15 s) | stomp 44 r5 | 0.5 s | 1 | homing launch, sight 50 | anyone can use it |

## v142 batch P1 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Karma Bell | self | 56, lift 0.55 (karma) / 28 fallback | 1.0 s | 2 | any distance (last knocker 10 s) / 35 fallback | ghost bell drop 0.4 s; Shield blocks |
| Pizza Slice | throw -> cheese link | pull 34/s 0.8 s, bonk 46 each | 0.8 s | 2 | link 30 | no 2nd target: 28 knock |
| Water Gun | gust stream 3 s | 6 -> 32 (+3.5 per 0.15 s tick on the same target) | 1.0 s | 1 | 28, beam 2.2 | first in line only; soaks (wet) |
| Feather Duster | melee sweep | 30 sideways, lift 0.15 | 0.55 s | 5 | 8, ~105 deg each side, 6 targets | alternates L/R |
| Treasure Chest | place mimic (25 s) | spit 64, lift 0.7 along chest facing | 0.5 s | 1 | trigger 3.2 | holds 1.4 s; Shield immune |

## v143 batch P2 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Snowman | place frost aura (10 s) | - (freeze 1.6 s, shatter x1.5) | 0.5 s | 1 | r12 | chill builds 2.5 s -> slow to 0.3 -> frozen; decays outside |
| Frisbee | throw | 24-34 | 0.7 s | 2 | glide g16 | a hit refunds the use (comes back) |
| Slime | throw | 8 + hops every 0.6 s for 4 s | 0.8 s | 2 | - | random hop up 30 side 10 |
| Rain Cloud | place chaser (8 s) | zap 48, lift 0.6 at end | 0.5 s | 1 | sight 60, rain r3.6 | 11 studs/s (outrun it); rain slow 0.65 + no jump + wet |
| Cupcake | self (5 s) | fling 44 at the end | 0.5 s | 1 | grab r3.6, max 3 | stuck = dragged with you; a knock frees them |

## v144 batch Q1 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Hair Dryer | gust 'dryer' 2.5 s | lift to +6, drift 9/s | 1.0 s | 2 | 18, beam 2.6 | first in line; drops when off the stream |
| Kettlebell | throw -> chain | 14-20 | 0.9 s | 2 | - | 5 s slow 0.5 + no jump + flying items refused |
| Roller Skates | self (8 s) | ram = speed x1.7 (max 52) | 0.5 s | 1 | 3.6 in front | speed x1.55; needs 18 studs/s |
| Fly Swatter | melee | air: spike down 75; ground: 14 + squash 1 s | 0.5 s | 5 | 7.5 | anti-air |
| Birthday Cake | self (7 s) | 34, lift 0.4 | 0.5 s | 1 | 5 flames orbit r4.2 | hit r1.8, 0.7 s per-target cd |

## v145 batch Q2 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Sunflower | place (15 s) | owner deals x1.35, takes x0.7 | 0.5 s | 1 | r9 | head turns to follow owner |
| Pillow | melee + sleep | 14; sleeper woken x1.5 | 0.6 s | 4 | 7 | drowsy 1.2 s -> asleep 2 s (lying, frozen) |
| Alarm Clock | throw -> cling 6 s | jolt 34 per item use | 0.8 s | 2 | - | 0.6 s jolt cd |
| Crystal Ball | self (10 s) | - | 0.5 s | 1 | blink 5 | first knock dodged (side with ground), own recoil ignored |
| Spinning Top | place (3.5 s) | fling 52, lift 0.45 | 0.5 s | 1 | r10, orbit r5 swirl 20 | Shield immune |

## v147 batch R1 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Cymbals | gust 'crash' | 24, lift 0.3 | 1.0 s | 2 | r10 | RATTLED 6 s: their cooldowns x2 +0.5 s |
| Magic Wand | target 'hex' | - | 1.2 s | 2 | 45, 12 deg | 5 s: every knock they deal hits them instead |
| Hypno Pop | self | - | 1.0 s | 2 | 25, lookers only (dot 0.5) | 3 s: they copy your movement, no jumping |
| Piggy Bank | melee | 24 x (1 + 0.18/s since last swing), max x2.5 | 0.6 s | 3 | 7 | fresh bank = 3 s saved |
| Chess Knight | self hop | stomp 46 r4.5 | 0.8 s | 3 | L: 9 fwd + 4.5 side | side toward nearest enemy |

## v148 batch R2 (lead #11)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Top Hat | self (2.5 s) | pop 42, lift 0.5 r7 | 0.5 s | 1 | - | untouchable + frozen while hidden |
| Traffic Cones | place tape (20 s) | trip roll 22/s 0.9 s | 0.5 s | 1 | tape 7 wide | per-target rearm 2 s |
| Spyglass | target 'mark' | x1.4 on them for 8 s | 1.0 s | 2 | 140, 7 deg | glow visible to all |
| Vacuum | gust 'vac' 2.2 s | junk blast 20 + 8/item (max 64) | 1.0 s | 1 | 20, 40 deg; blast 13 | removes enemy placed + shots |
| Lava Lamp | place (4.5 s) | blob blast 22-36 r3.2 | 0.5 s | 1 | r14, every 0.35 s | 70% aimed at enemies (lead 0.35 s) |
| Bowling Pin | place (20 s) | domino roll 18/s 0.9 s | 0.5 s | 1 | trigger 2, chain 4.5, max 6 | one-shot |

## v149 batch S1 (lead #12)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Toy Robot | place walker (8 s) | bulldoze push 9.5/s (held max 1.6 s, then 1 s release) | 0.5 s | 1 | front 2.8 x 1.9 wide | marches straight 7/s, follows ground, walks off edges |
| Shovel | self burrow | erupt 30 lift 2.0 (main), splash 26 lift 0.9 r5 | 1.0 s | 2 | nearest enemy <= 45 (else 12 forward) | 1 s underground, untouchable; you surface under them |
| Saxophone | target 'earworm' | 24 + 6 per infected (max 54), lift 0.45 | 1.2 s | 2 | 45, 14 deg; spread r8 every 0.6 s | contagious 4 s each, slow 0.75, max 6; owner immune |
| Glow Stick | self (6 s) | zap 34 lift 0.4 | 0.5 s | 1 | trail lives 2.6 s, touch 1.4 | speed x1.15; per-target rearm 0.8 s |
| Hot Dog | place belt (10 s) | conveyor 21/s | 0.5 s | 1 | 18 long x 3.2 wide | carries enemies only (not owner) |

## v150 batch S2 (lead #12)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Bucket | throw -> bucket head 5 s | 10-16 | 0.8 s | 2 | - | their aimed items go +-75 deg random; peephole view |
| Teddy Bear | place substitute (15 s) | - | 0.5 s | 1 | - | owner's next knock: owner teleports to teddy, teddy flies; own recoil ignored |
| Foam Finger | self (10 s) | your hits x(1 + 0.2 per hit landed), max x2 | 0.5 s | 1 | - | any item counts |
| Accordion | self clap | 46 forward, lift 0.5 | 0.8 s | 3 | sides 0.8-7.5, depth 3.6 | front/back not hit |
| Watering Can | self beanstalk (8 s) | fling 40 lift 0.6 r4.5 | 0.5 s | 1 | up 14 | 6x6 leafy platform |

## v151 batch T1 (lead #12)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Fire Extinguisher | gust 'foam' 2.5 s | 16 per 0.3 s per target | 1.0 s | 1 | 13, 32 deg | you are thrust backward 26/s (glide -3); a hit cancels the jet |
| Guitar | self line shockwave | 44, lift 0.7 | 1.0 s | 3 | 16 long, 1.9 half-width | travels 40 studs/s |
| Wrench | self | bonk 30 (front 6.5) | 0.8 s | 2 | rewire r14 | enemy placed gadgets become yours (not teddy/cloud) |
| Donut | throw -> ring 6 s | 10-16 | 0.8 s | 2 | - | their next item use is wasted (use consumed, cooldown started) |
| Skateboard | place (20 s) | ride 34/s 1.8 s, then roll 18 | 0.5 s | 1 | step r1.7 | first enemy only; a hit ends the ride |

## v152 batch T2 (lead #12)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Pumpkin | target 'prey' 6 s | your hits x1.6; others' hits do nothing | 1.0 s | 2 | 45, 12 deg | nil-knocker pushes also blocked |
| Fishbowl | throw -> forget 3 s | 12-18 | 0.8 s | 2 | - | no items 3 s; held tool put away; backpack order shuffled |
| Golf Club | throw (GolfBall) | 14 + 0.75/stud flown, max 72 | 0.9 s | 3 | speed 90-210, g35 | 'HOLE IN ONE' at max |
| Paint Roller | melee flatten | 16 | 0.6 s | 4 | 7 | flat 4 s: hits on them x1.7, slow 0.8 |
| Mailbox | target 'mail' | - (boxed 0.8 s) | 1.0 s | 2 | 45, 12 deg | teleported to where they were 4 s ago (5 Hz trail) |

## v154 batch U1 (lead #12)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Coffee Mug | self (8 s) | - | 0.5 s | 1 | - | every item cooldown x0.5 (startCooldown) |
| Butterfly Net | self swipe | - | 0.8 s | 2 | 8, dot 0.35 | steals shield (4 s), golden apple, crystal ball, foam finger hype, sunflower, coffee, energy drink speed |
| Seashell | gust 'tsunami' | carried 26/s while in the wave | 1.0 s | 1 | 20 long x 10 wide, 22 studs/s | |
| Pickaxe | melee | 26; 30% gold x2.6 | 0.65 s | 5 | 7.5 | |
| Tambourine | self skip | 30 lift 0.6 per landing | 0.8 s | 2 | 4 hops x 6, r2.8 | |

## v155 batch U2 (lead #13)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Crab | place 'crab' (14 s) | pinch 22 sideways, lift 0.3 | 0.5 s | 1 | patrols +-7 sideways at 6/s, pinch r2.1 (1.5 s per target) | pinched = CRAB WALK 4 s: player controls keep only left/right (camera-relative); bots slowed 0.55 |
| Battery | self static (10 s) | 14 + 0.9/stud run, max 72, lift 0.45 | 0.5 s | 1 | touch r3.6 (after 3 studs) | one discharge; charge shown as % over your head |
| Sandwich | self layers (15 s) | - | 0.5 s | 1 | - | 4 layers: each hit on you x0.35 and peels a layer |
| Satellite Dish | place 'dish' (14 s) | - | 0.5 s | 1 | lock 80 | 0.15 s after release each of your shots is re-aimed (Ballistics.solve, slight lead) onto the nearest enemy ahead (dot > 0.2); not boomerang / pearl |
| Cuckoo Clock | self (6 s) | sum of booked hits x1.25, max 120 | 0.5 s | 1 | - | your pushes are booked per victim (not applied); at the cuckoo they land at once (summed direction) |

## v156 batch V1 (lead #13)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Pitchfork | melee toss | 40, lift 0.9, BACKWARD (over your head) | 0.7 s | 4 | 8 | def.toss: pdir = -look |
| Penguin | place 'penguin' bodyguard (15 s) | slam 36, lift 0.35 | 0.5 s | 1 | guards r7 round owner, slides <=16 at 40/s | 3 slams; waddles beside owner (right side) |
| Pinwheel | place 'windmill' (10 s) | 32 tangential, lift 0.35 | 0.5 s | 1 | arm r12, one turn / 2.2 s | jumpers (root > 5.7 over the spot) dodge; 0.8 s per target |
| Candle | self lights out (6 s) | - | 0.5 s | 1 | everyone (bots in 80: SOPInkUntil 2.5 s) | client ColorCorrection + dark vignette for everyone but the owner; owner glows (PointLight) |
| Firefly Jar | self bridge (8 s) | - | 0.5 s | 1 | 10 tiles, 40 studs, 4.5 wide | collidable Neon tiles at foot level straight ahead, anyone can use |

## v157 batch V2 (lead #13)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Hot Air Balloon | self hover (7 s) | sandbag 34, lift 0.15 | 0.5 s | 1 | below you within 6 (4+ lower) | Y-only BV to +14 (walk to steer); 3 bags, 0.8 s apart, 0.35 s fall; any hit pops it (SOPHotAir in movers) |
| Gumball Machine | place 'gumball' (8 s) | red 40 / others 12-16 | 0.5 s | 1 | 30, every 0.9 s | random flavour: red bonk, blue slow 0.4 2 s, green no-jump 3 s, yellow pop-up lift 2.4, pink knock-vuln x1.4 4 s |
| Ice Skate | self pirouette (2.5 s) | attacker x1.2 their hit, lift 0.5 | 1.0 s | 2 | attacker within 14 | push() hook: the hit is cancelled and bounced to the attacker |
| Catapult | place 'catapult' sky trap (20 s) | up 95 for 0.35 s, then float -6/s 3 s | 0.5 s | 1 | trigger 3.4 | floaty x1.35 (SOPFloatyUntil); a hit ends the float |
| Teapot | self tea party | - | 1.0 s | 2 | 12 | sit + freeze 2 s; Shield blocks |

## v159 batch W1 (lead #13)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Octopus | place 'octopus' (12 s) | 50, lift 0.45, toward the nearest pillar edge | 0.5 s | 1 | grab 10, every 1.6 s | 3 throws; reel in 0.5 s + hold 0.6 s (BV SOPTentacle); edge dir from Arena Outer*/MiddlePillar bbox |
| Cotton Candy | throw 'sugar' | 8-12 | 0.8 s | 2 | 50-88 studs/s | rush 2 s at 26/s along THEIR facing (BV SOPSugar), then crash freeze 1.5 s |
| Tuba | self oom-pah | PAH 44, lift 0.45 | 1.0 s | 2 | pull r14 30/s 0.35 s; push r9 after 0.55 s | |
| Rubik's Cube | self scramble | - | 0.5 s | 1 | 40 | you + everyone unshielded in range: one random cycle of positions (Sattolo) |
| Kazoo | self giggles | - | 1.0 s | 2 | 12 | 3 s: freeze 0.35 s every 0.8 s |

## v160 batch W2 (lead #14)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Hamster Ball | self ball (6 s) | bump 24, lift 0.35 | 0.5 s | 1 | bump 3.6 | speed x1.3; edge = bouncy wall: look-ahead ground check along velocity (incl. a knock's BV) -> SOPHamBounce reflects you back (24+, up 16); over the void with ground recently -> bounced back to last ground |
| Toy Train | place 'train' (8 s) | derail 46, lift 0.5, sideways alternating | 0.5 s | 1 | hitch 2.8, homing sight 40 (turn 1.3 rad/s) | up to 4 carriages towed in a line 3.4 apart (BV SOPTrain); a knock unhitches; derails at life end or when it rolls off the edge |
| Dartboard | place 'dartboard' (12 s) | your normal knock, redirected | 0.5 s | 1 | catch 3.4 | push() hook: hits by the owner fly toward the board; reaching it = stuck 1.5 s (SOPDartStick, freeze) + knock-vuln x1.3 |
| Lighthouse | place 'lighthouse' (12 s) | - | 0.5 s | 1 | beam 34, half-width 2.2 (+6%/stud) | sweeps 1 rev / 3.2 s; dazzle = freeze 0.9 s + knock-vuln x1.3 3 s; once per pass |
| Yarn Ball | throw 'yarn' | 12-20 | 0.8 s | 2 | tie to the nearest other enemy within 22 | 5 s, 9 studs of yarn: past it, the slower one is dragged toward the faster/knocked one (BV SOPYarn); nobody else near -> tangled slow 0.6 2 s |

## v161 batch X1 (lead #14)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Hedgehog | place 'hedgehog' (15 s) | prick 28 + 0.6x roll speed, lift 0.5 | 0.5 s | 1 | touch 2.4 (+0.6 rolling) | owner within 2.8 KICKS it (34/s along owner's movement, friction 14/s2); rolls off edges and falls; per-target cd 1 s |
| Popcorn | self poppin' (8 s) | 34, lift 0.6 | 0.5 s | 1 | r7 at the landing spot | landing = ground back under root (groundClear 4.2) after >= 0.25 s airborne; pop cd 0.5 s |
| Xylophone | self musical chairs | 52, lift 0.6 | 0.5 s | 1 | players within 24 | music 3 s, then max(1, n-1) spots r5-10 round you for 1.6 s; spot radius 2.6, one person per spot; shielded = safe |
| Lawnmower | place 'mower' (10 s) | 38 outward from the spiral centre, lift 0.5 | 0.5 s | 1 | hit 2.4 | Archimedean spiral r = 2 + 1.1*theta at 10 studs/s; falls off edges |
| Volcano | place 'volcano' (8.5 s) | erupt 30 lift 2.2 (r6); hot feet 26 lift 0.9 | 0.5 s | 1 | pool r3 -> 13 over 6 s | rumble 1.5 s; pool only hits people near ground level (dY < 4.5); launched people get 1.2 s grace |

## v163 batch X2 (lead #14)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Sombrero | self siesta (8 s) | - | 0.5 s | 1 | self | CombatUtil.setMod refuses freeze/noJump/platformStand/mult<1 (except item_burrow, item_hat); clearBad on wear; worn on the head client-side (Assets.Sombrero) |
| Scarecrow | place 'scarecrow' (14 s) | 40 the way THEY face, lift 0.5 | 0.5 s | 1 | 14 | back turned (look . dir-to-crow < -0.3) for 0.6 s = BOO; cd 2.5 s per person; head turns to the nearest enemy |
| Fire Hydrant | place 'hydrant' (7 s) | continuous 30/s along the jet (BV SOPHose) | 0.5 s | 1 | 3 jets 16 long, half-width 2.4 | jets: left, right, and front (the way you looked) |
| Harmonica | self blues | - | 1.0 s | 2 | 14 | 6 s SOPBluesUntil: push() scales their outgoing knock x0.5 |
| Rocking Horse | self rodeo (7 s) | 40 backward, lift 0.55 | 0.5 s | 1 | 6 behind (dot > 0.35) | speed x1.45; buck every 1.2 s; horse welded under you client-side (Assets.RockingHorse) |

## v164 batch Y1 (lead #14)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Cauldron | place 'cauldron' (brew 2 s) | - | 0.5 s | 1 | 14 | FROG 4 s: SOPHoneyUntil (no items) + walk x0.3 + auto-hop 18 fwd / 28 up every 0.75 s along their facing (BV SOPFrogHop) |
| Flamingo Float | self floatie (8 s) | hits on you: sideways x0.3, lift >= 1.1 | 0.5 s | 1 | self | push() hook; ring worn at the waist client-side (Assets.FlamingoFloat) |
| Beach Ball | throw 'volley' | 16-26, lift 0.9; SPIKE x2.2 lift 0.25 | 0.7 s | 3 | 52-92 studs/s | spike = thrown with the origin > 6.2 above the ground (mid-jump) |
| Snowboard | self shred (7 s) | 34 outward, lift 0.4 | 0.5 s | 1 | r7, outside of the turn (dot > 0.2) | speed x1.5; carve = heading change >= 0.5 rad at >= 10 studs/s; board under your feet client-side |
| Treasure Map | self treasure hunt | your next 3 hits x1.6 (10 s) | 0.5 s | 1 | X 15-25 studs away, claim r2.6 | FIRST anyone (incl. enemies) to stand on the X gets GOLD RUSH; X lasts 10 s |

## v165 batch Y2 (lead #14 design, lead #15 finish)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Wind-up Mouse | place 'mouse' (8 s) | 26, lift 1.6 (a FLIP) | 0.5 s | 1 | sight 30, reach 1.9 | zips 22 studs/s enemy to enemy, up to 5, each once; falls off edges |
| Maracas | self rhythm (8 s) | your hits x1.8 on the beat (+-0.15 s of each 0.6 s beat), x0.85 off | 0.5 s | 1 | self | push() hook keyed on SOPRhythmT0; client plays the beat (drum/shake + ring pulse) |
| Tiki Torch | place 'tiki' | ring 24 inward; blast 40 lift 1.5 | 0.5 s | 1 | target within 30 | ring r7 -> 1.5 over 4 s centred on the nearest enemy; touching the flames bounces you IN; then FWOOSH |
| Bagpipes | self fling | 58, lift 0.5 | 1.0 s | 2 | grab 9 | spin the nearest enemy 2 turns round you at r4 for 1.2 s (BV SOPFling), release the way you face |
| Totem Pole | place 'totem' (7 s) | frog pull; bear 42 r10; eagle up 90 + floaty 3 s | 0.5 s | 1 | 16 / 10 / 24 | spirits wake at 1 s / 3 s / 5 s |

## v167 batch Z1 (lead #15)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Igloo | place 'igloo' | burst 42 lift 0.6 (r9); sealed one pops 14 lift 2.2 | 0.5 s | 1 | target within 24 | drops over the nearest enemy, seals 2.5 s (held by BV SOPIgloo, push() refuses knocks: SOPIglooUntil), then bursts |
| Toy Ship | place 'ship' (8 s) | 38 sideways, lift 0.4 | 0.5 s | 1 | lateral 1-14, along +-5 | sails straight 9 studs/s; volley every 0.9 s out of both sides; sinks off edges |
| Windsock | place 'windsock' (10 s) | steady wind 15 studs/s (BV SOPWindsock, force 1400) | 0.5 s | 1 | r40 | wind starts toward the placer's right and swings 90 deg clockwise every 2.5 s; owner immune |
| Chopsticks | self pluck | dunk slam 36 r7; victim 30 lift 0.9 | 1.0 s | 2 | 7 in front | lift the enemy 7 up in front for 1 s (BV SOPPluck), then dunk at 90 studs/s; slam where they land |
| Bonsai | place 'bonsai' (14 s) | 20 -> 72 by growth | 0.5 s | 1 | reach 4.5 -> 6 | grows 10 s (model scales x1.8); one snap on the first enemy close |

## v168 batch Z2 (lead #15)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Gramophone | place 'gramophone' (10 s) | each of your hits repeats 1.2 s later at 0.7x | 0.5 s | 1 | self | push() hook on the knocker's SOPEchoUntil (refreshed by the placed record); _echoing flag stops echoes of echoes |
| Rotary Phone | place 'phone' (8 s) | the forwarded hit at full power | 0.5 s | 1 | nearest other enemy within 40 (else the hitter) | push() hook on SOPForwardUntil/Left; 2 forwards |
| Ladder | self timber | pinned 1.5 s, then 26 lift 1.8 | 1.2 s | 2 | line 11 x 2.2 ahead | topples after 0.8 s (client animates Assets.Ladder); BV SOPPinned holds them |
| Mop | self sweep up | - (gather) | 1.0 s | 3 | cone r11 dot > 0.2 | everyone swept to a heap 7 ahead (0.45 s) and held there 1.2 s (BV SOPSweep) |
| Seesaw | place 'seesaw' (8 s) | 30 + 3 per stud you fell (max 75), lift 1.4 | 0.5 s | 1 | links the nearest enemy within 30 | triggers when you land after >= 0.25 s airborne |

## v169 batch AA1 (lead #15)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Jukebox | place 'jukebox' (8 s) | 30 each, lift 0.35 | 0.5 s | 1 | r14 | any two enemies within 3.2 of each other bounce apart (cd 0.6 each) |
| Paper Lantern | self lantern | burst 30 lift 0.5 on everyone within 7 of the lit one | 0.5 s | 1 | nearest within 24 | 8 s SOPLitUntil; push() hook fires litBurst on every hit that lands on them (_lit flag: no chains) |
| Banjo | self string (6 s) | 34 perpendicular to the string | 1.0 s | 2 | nearest within 20; snaps past 40 | anyone else within 1.4 of the you-to-them segment is twanged (cd 0.8) |
| Kayak Paddle | self roll | splash 26 along the roll | 0.8 s | 3 | 11-stud dash, splash r3.2 | 0.28 s roll the way you're moving (else your left); SOPRollUntil: push() refuses knocks |
| Wishing Well | place 'well' (12 s) | geyser 30 random dir, lift 2.4 | 0.5 s | 1 | reach 3 | first 3 enemies fall in (held, untouchable, hidden client-side) for 1.5 s, then shot out |

## v170 batch AA2 (lead #15)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Snow Cone | self snowball (3 s) | burst 44 lift 0.8 | 0.5 s | 1 | rolls 16 studs/s ahead | scoops every enemy it touches (r 1.5 + 0.8 per rider, BV SOPSnowball); off an edge the riders fall with it, no burst |
| Traffic Light | place 'traffic' (2 cycles) | - | 0.5 s | 1 | r18 | GREEN 2 s forced forward 24/s (BV SOPTraffic), YELLOW 0.8 s, RED 1.5 s velocity held at 0; server swaps the light materials |
| Croquet Mallet | self roquet | 44, each link x0.85 | 1.0 s | 3 | 6.5 in front | while the whacked one flies (1.2 s per link), the next enemy within 3.2 of them is knocked on; up to 4 links |
| Fortune Cookie | self fortune | 52 lift 0.5 | 0.8 s | 2 | nearest within 26 | a random N/E/S/W arrow over their head; 3 s later flung exactly that way |
| Metronome | place 'metronome' (8 s) | 40 along the swing | 0.5 s | 1 | R11, +-70 deg, period 1.6 s | pendulum swings out away from the placer; cd 0.8 per person |

## v172 batch AB1 (lead #15 design, lead #16 shipped)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Microphone | self simonSays | hop 34 / back-up shove 9 studs | 0.5 s | 1 | r20 | 3 commands 1.1 s apart to every enemy in range: HOP (forced jump), SPIN (face a random way), BACK UP (shoved backward along their facing) |
| Hoverboard | self hover (6 s) | zap 30 lift 0.5 | 0.5 s | 1 | zap r3 | holds your altitude (cross gaps), speed x1.3; any hit on you ends it (push hook SOPHoverUntil) |
| Sled | place 'sled' (14 s) | fling 46 lift 1.3 | 0.5 s | 1 | reach 2.6 | first enemy to touch it is seated and yanked to you at 34/s, then flung over your head |
| Telescope | place 'telescope' (10 s) | x(1 + dist/40), max x2 | 0.5 s | 1 | - | your hits scale with distance from you (push hook) |
| Dynamite | self fuse (7 s) | BOOM 60 r6 lift 0.7 | 0.5 s | 1 | sight 40 | a spark chases the nearest enemy along the ground at 13/s; catch 1.6 = boom, else fizzle |

## v173 batch AB2 (lead #16)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Magic Lamp | self geniePuppet (3 s) | - (drop) | 0.5 s | 1 | nearest within 18 | genie holds them 9 studs in front of you, 2.5 up (BV SOPPuppet follows your facing); a hit on them knocks them free (push hook puppetFree) |
| Horseshoe | self luckyStreak (10 s) | x(1 + 0.25n), max 2x | 0.5 s | 1 | - | n = hits landed in a row; any hit on you resets it (push hook SOPStreakUntil/SOPStreak) |
| Trident | self throw & recall | out 24 lift .3 / back 46 lift .4 | 1.0 s | 2 | 24 out, width 3 / 3.5 | sticks 1.8 s, then flies back to you: everyone near the line is knocked along it toward (and past) you |
| Stopwatch | self timeBank (6 s) | sum of banked hits x1.1, cap 130 | 0.5 s | 1 | - | your hits are stored per target (push hook SOPBankUntil -> bankHit, no knock); at the DING each target takes the summed vector at once |
| Hula Hoop | self hulaLoop (4 s) | - | 1.0 s | 2 | nearest within 22 | forced circle R5 at 16 studs/s (BV SOPHula); a hit knocks them out of it |

## v175 batch AC1 (lead #16)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Didgeridoo | self rumble (4 s) | shove 24/s for 0.18 s, random dir | 0.5 s | 1 | r14 | a shove every 0.6 s on each enemy in range (BV SOPRumble) |
| Trophy | self fetch (2.5 s) | - | 0.5 s | 1 | lands 22 ahead, sight 26 | every enemy in range is forced to run to the trophy at 18/s (BV SOPFetch); no ground there = they run off the edge |
| Scooter | self ride (7 s) | ram 16 x mult^2 (16 -> 64) | 0.5 s | 1 | ram r3 | speed ramps 1x -> 2x (setMod item_scooter), knock along your velocity |
| Abacus | self lineUp | - | 1.0 s | 2 | r16 | enemies sorted by distance slide to slots 4.5 + 2.8k ahead of you (BV SOPAbacus), held 1.2 s |
| Typewriter | place 'typewriter' (6 s) | keys 14 lift .2 / DING 50 sideways | 0.5 s | 1 | lane 20 x 3 | key every 0.25 s (per person cd 0.5) down the lane, then the carriage return slams the lane to the side |

## v176 batch AC2 (lead #16)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Crown | self crowned (5 s) | pop 40 lift .6 r7 | 0.5 s | 1 | king = nearest within 22; court r30 | every other enemy drawn to the king at 12/s (BV SOPCourt), then the crown pops |
| Dreamcatcher | place 'dreamcatcher' (12 s) | the caught shot's own | 0.5 s | 1 | catch r10 round the hoop | enemy projectiles in ItemHandler._active are removed and re-launched 0.8 s later at the nearest enemy, owned by you |
| Pinecone | self pineBurst | bonk 30 / seeds 24 | 0.8 s | 3 | nearest within 26; seeds r14 | 0.4 s flight; then up to 3 seeds pelt the enemies closest to the victim |
| Shuriken | self ninjaStep | 20 lift .2; backstab x1.8 | 1.0 s | 2 | front cone (dot 0.5) within 30 | after the hit you teleport 3 studs past them (needs ground), SOPBackstabUntil 2.5 s on your next hit |
| Easel | place 'easel' (10 s) | x1.5 / x2 / x2.5 | 0.5 s | 1 | 3 nearest within 40 | numbers 1-2-3 over their heads; only the next number in order gets the bonus (push hook numbersHit) |

## v178 batch AD1 (lead #16)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Raygun | self polarity | clonk 46 sideways (solo 34) | 1.0 s | 2 | 2 nearest within 26 | pulled together at 40/s (BV SOPPolar, max 1.6 s) until within 3.5, then both knocked opposite ways perpendicular to the line |
| Nunchucks | self flurry (1.6 s) | 7 taps of 6 + finisher 44 | 1.0 s | 2 | r5 | a hit every 0.2 s on everyone close |
| Violin | self crescendo (4 s) | 20 + 44 x (time listened / 4) | 0.5 s | 1 | r14 | final note pushes everyone who listened (within r18) away from you |
| Compass | self offCourse (6 s) | (turns hits) | 0.5 s | 1 | r16 at cast | SOPOffCourseUntil on each enemy: push() turns their knock direction 90 deg left or right |
| Pineapple | self conga (4 s) | - | 0.5 s | 1 | up to 4 within 14 | dancers follow your recorded path, 3 studs apart (BV SOPConga, max 34/s) |

## v179 batch AD2 (lead #16 design, lead #17 publish)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Snorkel | self holdBreath (5 s) | dunk 32 (+ pulled down) | 0.5 s | 1 | r14 at cast | after 0.4 s grace, any listed enemy with vel.Y > 10 (not already knocked) is DUNKED once |
| Hammock | place 'hammock' (14 s) | flip 50 lift 1.0 | 0.5 s | 1 | reach 4 | scoops the first enemy in, rocks them 2 s (BV SOPHammock), flips them out along the hammock's facing; 2 sleepers max |
| Joystick | self mirrorMode | (teleport) | 1.0 s | 2 | r16 | each enemy moved to 2*you - them (ground-checked, else same height = may fall), facing and velocity flipped |
| Acorn | self nuts | bonk 18 lift .3; nips hop 20 up 18 | 1.0 s | 2 | nearest within 24 | 0.35 s flight; then a squirrel nips every 0.7 s for 4 s, hopping them along THEIR facing (BV SOPNip) |
| Burger | self stackAttack | 6 x 9, top bun SLAM 40 lift .6 | 0.5 s | 1 | nearest within 24 | layers 0.15 s apart; the 6th is a slam only if the first 5 all landed |

## v181 batch AE1 (lead #17)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Piano | place 'piano' (9 s) | ride 30 + up 9 (BV SOPPianoRide) | 0.5 s | 1 | lane 22 x 4 ahead | 8 floor keys light in turn (1.2 s sweep, 0.9 s rest, 3 sweeps); whoever stands on the lit key is carried along the lane |
| Taco | self tooSpicy | fire 36 lift .35 / recoil 42 | 1.0 s | 2 | nearest within 22 | 0.35 s flight + 1.5 s fuse; fire cone 12 (dot .55) from the VICTIM's facing hits everyone else there; victim knocked backward |
| Sushi | self fillet | 40 lift .3 sideways | 1.0 s | 2 | dash 12 (ground-checked), width 3.2 | you teleport to the end of the dash; each target is knocked to the side of the blade it was on |
| Pretzel | self knot (6 s) | (drag) | 0.5 s | 1 | 2 nearest within 24 | rope 7: past it both are pulled together (BV SOPKnot, 12/stud, max 70); a knocked one drags the other; 1 enemy = tied to a post |
| Bellows | self raspberry | (zip 42/s) | 1.0 s | 2 | nearest within 18 | 1.6 s pumped (float 3/s, slowed), then 1.6 s ZIP: random flat direction every 0.25 s (BV SOPZip) |

## v182 batch AE2 (lead #17)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Flute | self melodyLine (6 s + 2 s linger) | ride 32 / fling 44 lift .45 | 0.5 s | 1 | line width 2.4, up to 40 points | your path is recorded every 1.6 studs; touching it sweeps you toward the oldest point (BV SOPMelody); the first segment flings you off the start |
| Microscope | place 'microscope' (14 s) | cough 24 lift .35 random dir | 0.5 s | 1 | first enemy within 8; spreads within 5 | contagion: each infection lasts 5 s, cough every 1.2 s; nobody catches it twice |
| Coconut | self palmTree (8 s) | 30 lift .4 away from the tree | 0.5 s | 1 | under the tree r7 | tree 5 studs ahead (ground-checked); a coconut drops on the nearest one under it every 0.9 s (0.35 s fall) |
| Waffle | self shortStack | topple 40 lift .2 | 1.0 s | 2 | nearest within 22 | 4 waffles, each lifts them 1.6 studs (BV SOPStack, 0.3 s apart); a hit knocks them off early; then pushed away from you off the top |
| Tetherball | place 'tetherball' (6.5 s spin) | 28 -> 46 tangential (+0.4 outward) | 0.5 s | 1 | ball radius 9 -> 2.5 | ball speed 18 -> 34 studs/s; per-target 0.8 s cooldown |

## v184 batch AF1 (lead #17)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Snow Shovel | self plow (4 s) | final shove 22 | 0.5 s | 1 | box 1..5.5 ahead, width 3.5 | caught enemies are held 3.5 in front of you and move with you (BV SOPPlow follows your velocity) |
| Rollerblade | self hipCheck (6 s) | 36 sideways | 0.5 s | 1 | beside you: along within 2.2, side 0.4..3.6 | per-target 0.8 s cooldown |
| Gumdrop | self sweetSpot (6 s) | x2 from behind / x0.6 from front | 1.0 s | 2 | nearest within 22 | push hook SOPSweetUntil: "from behind" = knock direction along their facing (dot > 0.3) |
| Harp | place 'harp' (10 s) | 34 across the string | 0.5 s | 1 | 5 strings, fan +-40 deg, 16 long | a pluck fires when an enemy changes sides of a string; each string plucks each enemy once |
| Unicycle | self tightrope | bump 30 | 1.0 s | 2 | rope 30 ahead (stops 2 short of a wall) | ride at 24/s holding the rope height (BV SOPRope), crosses gaps; a knock ends the ride |

## v185 batch AF2 (lead #17)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Origami Crane | self flock | 4 x 16 + last 30 | 1.0 s | 2 | nearest within 26 | 5 cranes circle 1 s, then dive 0.35 s apart, each from a different direction (evenly round) |
| Gavel | self verdict | pinned 1 s, then 40 lift 1.0 | 1.0 s | 2 | whoever last hit you (15 s memory, 50 studs) else nearest within 24 | 0.8 s shadow warning; ItemHandler.lastHitBy written in push() |
| Tuning Fork | self resonance | 10 / 15 / 22 / 32 / 46 | 0.5 s | 1 | r14 at cast (kept within 26) | pulses 0.8 s apart alternate OUT/IN; the last is always OUT |
| Castanets | self ole (5 s) | their speed x1.8 (36..60) along their own motion | 0.5 s | 1 | within 6, moving toward you > 10 studs/s | once per enemy |
| Paper Fan | self paperLight (5 s) | x1.6 taken | 0.5 s | 1 | 3 nearest within 18 | fall speed capped at 6 studs/s (BV SOPFlutter); push hook SOPPaperUntil |

## v187 batch AG1 (lead #17 design, lead #18 finished)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Pancake | self rollUp (3 s) | hits on them x1.5, lift x0.3 (they ROLL) | 1.0 s | 2 | nearest within 22 | rooted (BV SOPCrepe); push hook SOPCrepeUntil |
| Snowflake | self kaleidoscope | 34 out along a beam, lift 0.35; target 8 lift 1.2 | 1.0 s | 2 | nearest within 26 | hovers 1 s, then 6 ice beams (18 long, 2.2 wide) in a star from the target |
| Toilet | place 'toilet' (12 s) | flush 30, lift 2.2 (random drift) | 0.5 s | 1 | nearest within 30 of the toilet | forced run to it 20/s (BV SOPGottaGo, 4 s max), sit 1.2 s pinned, then FLUSH; 2 victims; a hit while running frees them |
| Bathtub | place 'bathtub' (8 s slosh) | steady 16/s, +12% per flip | 0.5 s | 1 | r12 | washes everyone along the tub's long axis, direction flips every 1 s (BV SOPSlosh) |
| Service Bell | self lastCall | 46 out from the ring centre, lift 0.5 | 1.0 s | 2 | r16 ring at your spot | DING, 3 s warning, DING DING: anyone still inside is bounced out |

## v188 batch AG2 (lead #18)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Salt Shaker | self spillSalt (jinx 8 s) | backfire 24 backward, lift 0.5 | 1.0 s | 2 | 3 nearest within 20 | perform() check: a jinxed player's/bot's item use has 50% (SOPJinxChance) to fizzle (use + cooldown spent) and knock them back; credit to the salter |
| Walrus | self blubber (6 s) | bumpers 34 out, lift 0.45 | 0.5 s | 1 | touch r3.6, 0.6 s per enemy | push hook SOPBlubberUntil: you take x0.4 |
| Robot Arm | place 'robotArm' (14 s) | none (drop) | 0.5 s | 1 | nearest within 18 of the arm, 2 prizes | grab 0.4 s, hoist 10 (BV SOPClaw), carry to the nearest no-floor spot (8 dirs, 5-18 studs) else 14 straight out, release; a hit frees them |
| Mushroom Lamp | place 'mushroomLamp' (8 s glow) | none | 0.5 s | 1 | r12 (+1.5 s linger) | BV SOPTopsy = -MoveDirection x WalkSpeed: they walk the opposite way they steer |
| Wheelbarrow | self runawayBarrow (5 s) | none | 1.0 s | 2 | nearest within 20 | BV SOPRunaway: speed 14..22, steering lerp 1.0/s toward MoveDirection, never stops; a knock re-aims the barrow |

## v190 batch AH1 (lead #18)
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Llama | place 'llama' (14 s) | spit 24 lift 0.3; kick 50 lift 0.7 | 0.5 s | 1 | spit: nearest in front cone (dot>0.5) within 18 every 1.4 s; kick: behind (dot<-0.3) within 6, 1.2 s per enemy | faces away from you when placed |
| Bagel | self bagelBounce | 16, +20% per bounce (to 32) | 1.0 s | 2 | first: nearest within 26; then nearest unhit within 16 of the last | up to 6 bounces, 0.22 s each |
| Periscope | self torpedoRun | 26 forward, lift 2.2 | 1.0 s | 2 | line 36 ahead, 2.8 wide, 30 studs/s | under the floor (bubble trail); erupts under the FIRST enemy it passes |
| Thermos | self thermalOn (5 s) | x1.4 taken while floating | 0.5 s | 1 | column r7 at your spot | enemies float to +9 (BV SOPThermal, Y only, they can still drift); push hook SOPThermalUntil |
| Lobster | self lobsterSnip | pinch 20, lift 0.35 | 1.0 s | 2 | nearest within 22 | the tool they're HOLDING loses ceil(uses/2); a last use is snipped clean |

## v197 batch AH2+AI (worker b466771e, Oct 12 2026; Nguyen 4:15 PM "add the 15 finished item models")
Pool: round items are picked uniformly from ServerStorage.Items (RoundSystem; no rarity weights exist), so these 15 drop exactly as often as every other item (1/326 each); existing items go 1/311 -> 1/326 only because the pool is bigger. Interval (10 s), prices, pity, Chronos, kits, gamepasses unchanged.
| Item | Kind | Knockback | Cooldown | Uses | Range | Notes |
|---|---|---|---|---|---|---|
| Quill | self quillForge | ink flick 10 (16 if they hold nothing), lift 0.2 | 1.0 s | 2 | nearest within 24 | FORGERY: clones their held tool (else a random one from their backpack) from ServerStorage.Items into your backpack with Uses=1 (attr SOPForged); never copies a Quill; theirs untouched |
| Mitten | self thumbWar | 46, lift 0.6 | 0.5 s | 1 | nearest within 14 | THUMB WAR: you AND them frozen (setMod item_thumbwar) 1.5 s, then the fling; if YOU get knocked during it the war is off (both freed, no fling) |
| Sprinkler | place 'sprinkler' (9 s) | tick 9 lift 0.1; return sweep 26 lift 0.3 | 0.5 s | 1 | jet 16 long, +-11 deg, fan 140 deg in front | 2.0 s slow sweep + 0.4 s fast return (period 2.4); per-target cd 0.45 (tick) / 1.2 (sweep); push = jet*0.6 + sweep side*0.8; clients draw the jet from ONE sprinklerOn remote |
| Stapler | throw (straight, Ballistics g0 assist 1, 110-130) | 6-8 + STAPLED 1.2 s (freeze + noJump) | 0.6 s | 3 | aimed | onHit 'staple'; attr SOPStapledUntil; works with v196 tap/hold touch aim |
| Frog | self leapfrog | 30 back the way you came, lift 0.2 | 1.0 s | 2 | nearest within 18 | you vault (BV SOPLeapfrog, 0.6 s, peak 9) to 6 past them; squash fires as you pass over |
| Tent | place 'tent' (8.5 s) | pop 30 lift 1.6 (r6); walls 22 lift 0.4 (r4.4, 0.8 s cd) | 0.5 s | 1 | 5 ahead | springs open 0.35 s after placing (client scales it up from 20%) |
| Corn | throw (lob, Ballistics g65 assist 0.4, 45-85) | pops 14 lift 0.5 | 0.8 s | 2 | aimed; pops r9 around the landing spot | onHit 'kernels' (world or person: at their feet) -> cornPop: 0.5 s heat, then a pop every 0.2 s for 2.4 s at a random enemy in r9, 0.6 s cd each |
| Shark | self sharkFin | 42, lift 0.8 | 1.0 s | 2 | nearest within 24 | fin circles 2 s, then CHOMP; dodge = be 2.4+ studs above where you stood (jump), same test as the Trumpet wave |
| Ukulele | self islandTime | none | 1.0 s | 2 | r16 around you | ISLAND TIME 4 s: setMod item_island mult 0.5 + jumpMult 0.6 on enemies; you get mult 1.15 for 4 s |
| Tumbleweed | self tumbleRoll | 24 at the end, lift 0.3 | 0.5 s | 1 | line 30 ahead, 3.4 wide, 18 studs/s | caught enemies carried with it (BV SOPTumble) to the end of the line, then flung on |
| Lunchbox | self snackAttack | apple 26 lift 0.4; sandwich 8 + slow 0.55 for 3 s; juice = dizzy 2 s | 0.5 s | 1 | 3 nearest within 22 | one snack each, nearest gets the apple |
| Hairbrush | self brushTangle | yank 30, lift 0.5 | 1.0 s | 2 | nearest within 10 | 4 s leash: if they get >7 from you they're tugged back (BV SOPLeash); then the yank |
| Panda | self pandaMonium | 24, lift 0.5 | 0.5 s | 1 | 3 nearest within 26 | rollers chase at 24 studs/s for 1.8 s, hit within 2.6 |
| Radio | place 'radio' (4 s) | 38, lift 1.3 | 0.5 s | 1 | r15 around it | 2.6 s build-up (rings pulse faster), then the drop; gone right after |
| Owl | self owlWatch (10 s) | carried 16 out + 8 up over 0.8 s, then 12 | 0.5 s | 1 | r9 around you | first 2 enemies who come close (1 s apart) are swooped (BV SOPOwl) |
Bots: every self/place item uses the standard bot.use "self"; Stapler + Corn are bot 'ranged' (beginner aim via Ballistics.botDir). Movers list +SOPLeapfrog/SOPTumble/SOPLeash/SOPOwl (a knock takes over).
