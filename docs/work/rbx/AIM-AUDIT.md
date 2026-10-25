# AIM AUDIT (v193 -> v194), Survive On Pillars

## How aiming worked before v194
- One shared system: ReplicatedStorage.ItemSystem.AimController (client arc + camera), Ballistics (path math), ItemHandler (server sim + hits), BotAI (bots).
- Aim point = camera ray through the mouse cursor (PC) or screen centre (touch, gamepad, shift lock), first thing it hits.
- Launch: `dir = (aimPoint - handOrigin).Unit`, speed by charge (speedMin..speedMax), then gravity 6-85 studs/s^2 pulls it down every frame.
- So EVERY projectile was pointed straight at your target and then fell under it. At 60 studs a full-draw arrow (175 studs/s, g75) landed ~4.4 studs low, a snowball ~10.9 studs low, a half-drawn arrow ~9 studs low, a quick tap ~22 studs low. That is the 'aim above their head with everything' Nguyen felt.
- The white arc preview was truthful (it showed the drop) but the shot itself never corrected for it.
- Bots used a perfect gravity solve + random jitter (so bots never had the drop problem players had).
- Crosshair: v85 turned off StarterGui.CrosshairUI ('+'), and it is still off. But the v96 item system draws its own reticle in ItemClient (SOPAimGui: a centre dot + 4 ticks that tighten while charging) whenever a ranged item is equipped, on every device, and on PC it hid the real mouse cursor to replace it. That is the crosshair that 'came back'.
- Point-and-click items (kind target: Swapper, FreezeRay, ShrinkRay, LightningStaff, MagicWand, Anvil, Spyglass, Magnet...) are instant: a cone around the aim ray picks a person, purple highlight preview. No projectile, no drop.
- Gust / spray items (WaterGun, LeafBlower, FireExtinguisher, Megaphone...) and melee are short cones in front of you, no projectile.
- Auto-aimed: Cannon (placed sentry), Pinata, BubbleTea boba aim themselves with an exact solve.

## Every item that fires / throws a projectile (54 of 311)
| item | kind | speed (min-max) | gravity v193 | v193 aim | v194 gravity | v194 assist | v194 class |
|---|---|---|---|---|---|---|---|
| Bow | charge | 60-175 | 75 | straight at aim point, then drops | 12 | 1 | PRECISE |
| BubbleWand | charge | 38-62 | 6 | straight at aim point, then drops | 3 | 1 | PRECISE |
| FishingRod | charge | 50-92 | 65 | straight at aim point, then drops | 60 | 0.7 | MIDDLE |
| GrapplingHook | charge | 125-150 | 20 | straight at aim point, then drops | 0 | 1 | STRAIGHT |
| HarpoonGun | charge | 125-145 | 12 | straight at aim point, then drops | 0 | 1 | STRAIGHT |
| IceWand | charge | 110-140 | 25 | straight at aim point, then drops | 0 | 1 | STRAIGHT |
| Lasso | charge | 55-95 | 45 | straight at aim point, then drops | 40 | 0.8 | MIDDLE |
| RocketLauncher | charge | 105-115 | 6 | straight at aim point, then drops | 0 | 1 | STRAIGHT |
| Slingshot | charge | 70-150 | 85 | straight at aim point, then drops | 22 | 1 | PRECISE |
| Cannon | place | 92-92 | 60 | self-aimed (exact solve) | 60 | 1 | AUTO/SPECIAL (unchanged) |
| Pinata | place | 38-38 | 70 | self-aimed (exact solve) | 70 | 1 | AUTO/SPECIAL (unchanged) |
| BubbleTea | self | 70-70 | 40 | self-aimed (exact solve) | 40 | 1 | AUTO/SPECIAL (unchanged) |
| AlarmClock | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.45 | THROWN |
| BeachBall | throw | 52-92 | 48 | straight at aim point, then drops | 45 | 0.45 | THROWN |
| Bolas | throw | 55-100 | 55 | straight at aim point, then drops | 55 | 0.7 | MIDDLE |
| BombBag | throw | 45-85 | 70 | straight at aim point, then drops | 70 | 0.35 | LOBBED |
| Boomerang | throw | 26-54 | 0 | out-and-back loop path | 0 | 1 | AUTO/SPECIAL (unchanged) |
| Bucket | throw | 50-90 | 60 | straight at aim point, then drops | 65 | 0.35 | HEAVY |
| Buzzsaw | throw | 80-110 | 6 | straight at aim point, then drops | 4 | 1 | STRAIGHT |
| CaltropBag | throw | 45-85 | 60 | straight at aim point, then drops | 60 | 0.4 | LOBBED |
| CottonCandy | throw | 50-88 | 55 | straight at aim point, then drops | 45 | 0.55 | THROWN |
| CrystalShard | throw | 45-85 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| Dice | throw | 45-85 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| Donut | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| Fireball | throw | 45-95 | 55 | straight at aim point, then drops | 18 | 1 | PRECISE |
| FireworkRocket | throw | 85-105 | 8 | straight at aim point, then drops | 4 | 1 | STRAIGHT |
| Fishbowl | throw | 50-88 | 60 | straight at aim point, then drops | 65 | 0.3 | HEAVY |
| Frisbee | throw | 70-110 | 16 | straight at aim point, then drops | 8 | 1 | PRECISE |
| GlueBomb | throw | 45-90 | 65 | straight at aim point, then drops | 65 | 0.4 | LOBBED |
| GolfClub | throw | 90-210 | 35 | straight at aim point, then drops | 20 | 1 | PRECISE |
| GravityBomb | throw | 45-90 | 60 | straight at aim point, then drops | 60 | 0.4 | LOBBED |
| HockeyStick | throw | 70-120 | 18 | straight at aim point, then drops | 10 | 1 | PRECISE |
| HoneyPot | throw | 50-92 | 60 | straight at aim point, then drops | 65 | 0.35 | LOBBED |
| HotPotato | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| IceCreamCone | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| InkBottle | throw | 50-92 | 60 | straight at aim point, then drops | 60 | 0.45 | LOBBED |
| KettleBell | throw | 40-75 | 80 | straight at aim point, then drops | 80 | 0.2 | HEAVY |
| PaperAirplane | throw | 38-62 | 9 | straight at aim point, then drops | 5 | 1 | PRECISE |
| Pie | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.55 | THROWN |
| PizzaSlice | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.5 | THROWN |
| PortalPads | throw | 45-95 | 70 | straight at aim point, then drops | 65 | 0.7 | MIDDLE |
| Pufferfish | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.5 | THROWN |
| SlimeBlob | throw | 45-85 | 65 | straight at aim point, then drops | 65 | 0.45 | THROWN |
| SlipperyPotion | throw | 45-90 | 65 | straight at aim point, then drops | 65 | 0.45 | LOBBED |
| SmokeBomb | throw | 45-95 | 70 | straight at aim point, then drops | 70 | 0.4 | LOBBED |
| SnowGlobe | throw | 50-90 | 60 | straight at aim point, then drops | 60 | 0.4 | LOBBED |
| Snowball | throw | 55-115 | 80 | straight at aim point, then drops | 70 | 0.6 | THROWN |
| StickyHand | throw | 90-130 | 35 | straight at aim point, then drops | 0 | 1 | STRAIGHT |
| TeleportPearl | throw | 55-120 | 60 | straight at aim point, then drops | 60 | 0.75 | MIDDLE |
| ThrowingAxe | throw | 55-105 | 70 | straight at aim point, then drops | 55 | 0.75 | MIDDLE |
| Toaster | throw | 60-95 | 60 | straight at aim point, then drops | 55 | 0.7 | MIDDLE |
| WaterBalloon | throw | 50-92 | 62 | straight at aim point, then drops | 62 | 0.4 | LOBBED |
| Watermelon | throw | 40-78 | 70 | straight at aim point, then drops | 70 | 0.25 | HEAVY |
| YarnBall | throw | 50-90 | 55 | straight at aim point, then drops | 55 | 0.55 | THROWN |

## Point-and-click / cone items (no projectile, unchanged; already land exactly where aimed)
- target: Anvil, FreezeRay, LightningStaff, MagicWand, Magnet, MagnifyingGlass, Mailbox, Plunger, Pumpkin, Saxophone, ShrinkRay, Spyglass, Swapper, UFOToy
- gust: Cymbals, FireExtinguisher, HairDryer, LeafBlower, Megaphone, Seashell, SprayCan, Trumpet, Vacuum, WaterGun, WindFan
- confetti: ConfettiCannon
- remote: TeleportRemote
- roll: BowlingBall
- yoyo: YoYo
