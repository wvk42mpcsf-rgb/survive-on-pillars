-- ItemDefs (Tab, v96 item overhaul, Oct 12 2026): ONE table that defines every round item, read by the server
-- (ItemHandler), the client (ItemClient / AimController) and the bots (BotAI). Balance lives here and in ITEMS-DESIGN.md.
-- kind: "charge" = hold to draw, release to fire a projectile (Bow, Slingshot)
--       "throw"  = hold to wind up, release to throw (light charge) (Snowball, Fireball, Pearl...)
--       "melee"  = click to swing, server-validated range + arc
--       "self"   = click to use on yourself (Energy Drink, Shield)
--       "target" = point at someone and click (Swapper)
-- uses: how many times the item works before it is used up (0 = unlimited). cooldown: seconds between uses.
-- knockback powers use the game's standard push: a 0.4 s BodyVelocity of dir*power + up*power*lift (Tank takes 35% less).
local Defs = {}

Defs.VERSION = 198

Defs.Items = {
	Bow = {
		tool = "Bow", kind = "charge", uses = 3, cooldown = 0.75, chargeTime = 1.0, minCharge = 0.12,
		proj = { speedMin = 60, speedMax = 175, gravity = 75, radius = 0.55, life = 3.2, visual = "Arrow",
			knockMin = 22, knockMax = 56, lift = 0.32, stick = true, onHit = "push" },
		color = Color3.fromRGB(214, 160, 96),
		desc = "Hold to draw, release to shoot. 3 arrows; a full draw flies far and hits hard.",
		anims = { idle = "LBowIdle", charge = "LBowDraw", fire = "LBowFire", equip = "LBowEquip" },
		-- v101: held in the LEFT hand (ItemHandler welds it there), the right hand draws the string to the cheek
		leftHold = { cant = 15, drawTime = 0.4, nocked = "Arrow" },
		sounds = { charge = "BowDraw", fire = "BowFire", hit = "ArrowHit", equip = "Equip" },
		bot = { range = 140, minCharge = 0.55, maxCharge = 1.0 },
	},
	Sword = {
		tool = "Sword", kind = "melee", uses = 0, cooldown = 0.6, range = 8, arcDot = 0.25, knock = 40, lift = 0.45, maxTargets = 2,
		color = Color3.fromRGB(190, 205, 225),
		desc = "Click to swing. Knocks back anyone in front of you.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "SwordSwing", hit = "SwordHit", equip = "Unsheath" },
		bot = { range = 9 },
	},
	EnergyDrink = {
		tool = "Energy Drink", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.75,
		duration = 8, speedMult = 1.35, jumpMult = 1.5,
		color = Color3.fromRGB(140, 235, 70),
		desc = "Drink it: run 35% faster and jump 50% higher for 8 s.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", open = "CanOpen", done = "PowerUp", equip = "Equip" },
		bot = {},
	},
	Shield = {
		tool = "Shield", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 4,
		color = Color3.fromRGB(120, 200, 235),
		desc = "Raise it: nothing can push, pull or swap you for 4 s.",
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "ShieldUp", block = "ShieldBlock", equip = "Equip" },
		bot = {},
	},
	Swapper = {
		tool = "Swapper", kind = "target", uses = 1, cooldown = 0.5, range = 120, coneDeg = 9,
		color = Color3.fromRGB(175, 120, 255),
		desc = "Aim at someone and click to swap places with them.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Swap", equip = "Equip" },
		bot = { range = 110 },
	},
	Snowball = {
		tool = "Snowball", kind = "throw", uses = 6, cooldown = 0.35, chargeTime = 0.45, minCharge = 0.35,
		proj = { speedMin = 55, speedMax = 115, gravity = 80, radius = 0.6, life = 3, visual = "Snowball",
			knockMin = 16, knockMax = 30, lift = 0.4, onHit = "push", trail = Color3.fromRGB(235, 245, 255), puff = Color3.fromRGB(240, 248, 255) },
		color = Color3.fromRGB(225, 240, 255),
		desc = "Throw it! Six small pushes. Chain a few to knock someone off.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { range = 70, minCharge = 0.5, maxCharge = 1.0 },
	},
	Fireball = {
		tool = "Fireball", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.6, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 95, gravity = 55, radius = 0.7, life = 3.5, visual = "Fireball", visualRot = 90,
			onHit = "explode", blastRadius = 9, blastMax = 50, blastMin = 24, lift = 0.5, trail = Color3.fromRGB(255, 170, 60), glow = Color3.fromRGB(255, 140, 40) },
		color = Color3.fromRGB(255, 130, 40),
		desc = "Throw it: it explodes where it lands and blasts everyone nearby away.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = "Fire", fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 80, min = 12, minCharge = 0.55, maxCharge = 1.0 },
	},
	KnockbackStick = {
		tool = "Knockback Stick", kind = "melee", uses = 4, cooldown = 1.0, range = 7, arcDot = 0.35, knock = 64, lift = 0.5, maxTargets = 1,
		color = Color3.fromRGB(222, 42, 48),
		desc = "Four big smacks. Whoever you hit goes flying.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
		bot = { range = 8 },
	},
	TeleportPearl = {
		tool = "Teleport Pearl", kind = "throw", uses = 1, cooldown = 0.5, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 55, speedMax = 120, gravity = 60, radius = 0.5, life = 3.5, visual = "TeleportPearl",
			onHit = "teleport", trail = Color3.fromRGB(110, 255, 222), glow = Color3.fromRGB(90, 255, 210) },
		color = Color3.fromRGB(60, 200, 180),
		desc = "Throw it and you teleport to wherever it lands.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Warp", equip = "Equip" },
		bot = { range = 75, min = 20, minCharge = 0.6, maxCharge = 1.0 },
	},
	BaseballBat = {
		tool = "Baseball Bat", kind = "melee", uses = 5, cooldown = 1.25, windup = 0.2, range = 8.5, arcDot = -0.15, knock = 54, lift = 0.55, maxTargets = 3,
		color = Color3.fromRGB(226, 186, 128),
		desc = "A slow, wide home-run swing that hits everyone around the front. 5 hits.",
		anims = { idle = "SwordIdle", swing = { "BatSwing" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
		bot = { range = 9 },
	},
	BoxingGlove = {
		tool = "Boxing Glove", kind = "melee", uses = 6, consumeOnSwing = true, cooldown = 0.9, windup = 0.12, lunge = 34, range = 6.5, arcDot = 0.4, knock = 48, lift = 0.3, maxTargets = 1,
		color = Color3.fromRGB(214, 40, 40),
		desc = "Punch: you lunge forward a few studs and knock them back. 6 punches.",
		anims = { idle = "BoxIdle", swing = { "Punch" }, equip = "BoxIdle" },
		sounds = { swing = "Whoosh", hit = "Punch", equip = "Equip" },
		bot = { range = 9 },
	},
	Slingshot = {
		tool = "Slingshot", kind = "charge", uses = 8, cooldown = 0.45, chargeTime = 0.6, minCharge = 0.15,
		proj = { speedMin = 70, speedMax = 150, gravity = 85, radius = 0.45, life = 3, ball = 0.45, ballColor = Color3.fromRGB(120, 116, 110),
			knockMin = 12, knockMax = 34, lift = 0.3, onHit = "push" },
		color = Color3.fromRGB(196, 128, 68),
		desc = "Quick little shots: 8 pebbles that sting. Hold to pull back further.",
		anims = { idle = "LSlingIdle", charge = "LSlingDraw", fire = "LSlingFire", equip = "LSlingEquip" },
		leftHold = { cant = 5, drawTime = 0.4, nocked = "Pebble" },
		sounds = { charge = "BowDraw", fire = "Sling", hit = "Punch", equip = "Equip" },
		bot = { range = 110, minCharge = 0.5, maxCharge = 1.0 },
	},
	Feather = {
		tool = "Feather", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 7, flaps = 3, flapSpeed = 50, fallCap = 9,
		color = Color3.fromRGB(238, 240, 247),
		desc = "For 7 s you float down slowly and can flap (jump in mid-air) 3 times: enough to fly back after a knock.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Flap", equip = "Equip" },
		bot = { use = "self" },
	},
	FryingPan = {
		tool = "Frying Pan", kind = "melee", uses = 6, cooldown = 0.8, range = 7, arcDot = 0.3, knock = 44, lift = 0.4, maxTargets = 1,
		blocksFront = true, -- while you hold it, arrows / pebbles / snowballs from the front bonk off it
		color = Color3.fromRGB(78, 80, 88),
		desc = "BONG. 6 bonks, and while you hold it, shots from the front bounce off the pan.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash2", "SwordSlash1" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Pan", block = "Pan", equip = "Equip" },
		bot = { range = 8 },
	},
	BearTrap = {
		tool = "Bear Trap", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		place = { kind = "trap", ahead = 3.5, armTime = 0.6, life = 30, radius = 2.1, root = 1.6, maxPerOwner = 2 },
		color = Color3.fromRGB(170, 174, 182),
		desc = "Set it down. The first enemy who steps on it is stuck in place for 1.6 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "TrapSnap", equip = "Equip" },
		bot = { use = "self" },
	},
	TNT = {
		tool = "TNT", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		place = { kind = "tnt", ahead = 3, fuse = 5.0, blastRadius = 12, blastMax = 66, blastMin = 28, lift = 0.55 },
		color = Color3.fromRGB(210, 40, 36),
		desc = "Light it and drop it: 5 s later it blows everyone near it away. Watch the countdown!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Fuse", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	RocketLauncher = {
		tool = "Rocket Launcher", kind = "charge", uses = 2, cooldown = 1.5, chargeTime = 0.35, minCharge = 0.3,
		proj = { speedMin = 105, speedMax = 115, gravity = 6, radius = 0.6, life = 2.5, visual = "RocketProjectile",
			onHit = "explode", blastRadius = 7, blastMax = 48, blastMin = 22, lift = 0.5, trail = Color3.fromRGB(255, 190, 90), glow = Color3.fromRGB(255, 150, 60) },
		color = Color3.fromRGB(88, 152, 62),
		desc = "Two rockets that fly straight and explode on impact.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Rocket", hit = "Pow", equip = "Equip" },
		bot = { range = 120, min = 12, minCharge = 0.5, maxCharge = 1.0 },
	},
	-- ===== batch B4 (v103, lead #3) =====
	GoldenApple = {
		tool = "Golden Apple", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.6, duration = 6, knockResist = 0.5,
		color = Color3.fromRGB(255, 205, 60),
		desc = "Eat it: for 6 s every item hit pushes you only half as far.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", done = "PowerUp", equip = "Equip" },
		bot = { use = "defend" },
	},
	ThrowingAxe = {
		tool = "Throwing Axe", kind = "throw", uses = 2, cooldown = 0.7, chargeTime = 0.5, minCharge = 0.3,
		proj = { speedMin = 55, speedMax = 105, gravity = 70, radius = 0.6, life = 3, visual = "ThrowingAxe", spin = 900,
			knockMin = 26, knockMax = 48, lift = 0.4, onHit = "push", stick = true, trail = Color3.fromRGB(220, 225, 235) },
		color = Color3.fromRGB(150, 160, 175),
		desc = "Two heavy spinning axes. Hold to wind up: a full throw hits nearly as hard as a full bow shot.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "SwordHit", equip = "Unsheath" },
		bot = { range = 95, minCharge = 0.6, maxCharge = 1.0 },
	},
	BananaPeel = {
		tool = "Banana Peel", kind = "place", uses = 2, cooldown = 0.6, useTime = 0.25,
		place = { kind = "banana", ahead = 3, armTime = 0.5, life = 30, radius = 2.0, slip = 38, lift = 0.15, stun = 0.9, maxPerOwner = 2 },
		color = Color3.fromRGB(250, 220, 70),
		desc = "Drop it (2 peels). Whoever steps on one slips and slides forward, maybe right off the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Spear = {
		tool = "Spear", kind = "melee", uses = 5, cooldown = 0.9, windup = 0.16, range = 11, arcDot = 0.75, knock = 46, lift = 0.35, maxTargets = 1,
		color = Color3.fromRGB(170, 120, 70),
		desc = "Long reach, narrow thrust: poke people off from further away than any other melee. 5 landed hits.",
		anims = { idle = "SpearIdle", swing = { "SpearThrust" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "SwordHit", equip = "Unsheath" },
		bot = { range = 11 },
	},
	-- ===== batch B5 (v104, lead #3) =====
	Hammer = {
		tool = "Hammer", kind = "melee", uses = 3, consumeOnSwing = true, cooldown = 1.6, windup = 0.35, range = 8, arcDot = -1,
		knock = 40, lift = 0.7, maxTargets = 6, slam = true,
		color = Color3.fromRGB(150, 152, 160),
		desc = "Raise it and SLAM: everyone around you (every side, 8 studs) gets popped up and away. 3 slams, slow wind-up.",
		anims = { idle = "SwordIdle", swing = { "HammerSlam" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Unsheath" },
		bot = { range = 6 },
	},
	SmokeBomb = {
		tool = "Smoke Bomb", kind = "throw", uses = 1, cooldown = 0.5, chargeTime = 0.45, minCharge = 0.3,
		proj = { speedMin = 45, speedMax = 95, gravity = 70, radius = 0.6, life = 3, visual = "SmokeBomb",
			onHit = "smoke", smokeRadius = 14, smokeTime = 6, trail = Color3.fromRGB(160, 160, 165) },
		color = Color3.fromRGB(90, 92, 100),
		desc = "Throw it: a thick smoke cloud for 6 s. Nobody inside can see out, and it hides whoever is in it.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Fuse", equip = "Equip" },
		bot = { range = 60, minCharge = 0.5, maxCharge = 0.9 },
	},
	IceWand = {
		tool = "Ice Wand", kind = "charge", uses = 3, cooldown = 0.6, chargeTime = 0.35, minCharge = 0.4,
		proj = { speedMin = 110, speedMax = 140, gravity = 25, radius = 0.5, life = 2.2, visual = "IceShard",
			knockMin = 12, knockMax = 16, lift = 0.2, onHit = "ice", slow = 0.6, slowTime = 2.5,
			trail = Color3.fromRGB(170, 235, 255), glow = Color3.fromRGB(140, 220, 255) },
		color = Color3.fromRGB(150, 225, 255),
		desc = "3 fast frost bolts. A hit gives a small push and slows them to 60% speed for 2.5 s.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Swap", hit = "SnowHit", equip = "Equip" },
		bot = { range = 110, minCharge = 0.6, maxCharge = 1.0 },
	},
	-- ===== v107 batch D (lead #4): Boomerang, Fishing Rod, Rubber Chicken, Jump Pad =====
	Boomerang = {
		tool = "Boomerang", kind = "throw", uses = 3, cooldown = 1.2, chargeTime = 0.45, minCharge = 0.3,
		-- path "boomerang": speedMin/Max are how FAR out it goes (studs); it curves out to your right and swings back to
		-- where you threw it from (Ballistics.boomerangPos), hitting people on the way out AND on the way back (once each)
		proj = { path = "boomerang", speedMin = 26, speedMax = 54, gravity = 0, bulge = 6, radius = 0.9, life = 2,
			visual = "Boomerang", spinY = 1080, knockMin = 22, knockMax = 32, lift = 0.35, onHit = "pass",
			trail = Color3.fromRGB(255, 205, 150) },
		color = Color3.fromRGB(214, 130, 62),
		desc = "Throw it and it curves back to where you threw it from, hitting people on the way out AND on the way back. 3 throws.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Whoosh", hit = "Pow", catch = "Whoosh", equip = "Equip" },
		bot = { range = 50, min = 6 },
	},
	FishingRod = {
		tool = "Fishing Rod", kind = "charge", uses = 3, cooldown = 1.1, chargeTime = 0.5, minCharge = 0.3,
		-- cast the bobber (a slow lob); hook someone and they're YANKED toward you (off their pillar if they're across the gap)
		proj = { speedMin = 50, speedMax = 92, gravity = 65, radius = 0.7, life = 2.6, visual = "Bobber", line = true,
			knockMin = 26, knockMax = 36, lift = 0.5, onHit = "hook", trail = Color3.fromRGB(245, 245, 245) },
		color = Color3.fromRGB(40, 70, 150),
		desc = "Cast the bobber. Hook someone and you YANK them toward you, right off their pillar if they're across the gap. 3 casts.",
		anims = { idle = "SwordIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "SwordEquip" },
		sounds = { charge = "Reel", fire = "Whoosh", hit = "Reel", equip = "Equip" },
		bot = { range = 100, min = 14, minCharge = 0.55, maxCharge = 1.0 },
	},
	RubberChicken = {
		tool = "Rubber Chicken", kind = "melee", uses = 8, cooldown = 0.6, range = 7.5, arcDot = 0.2, knock = 24, lift = 1.1, maxTargets = 2,
		-- the joke weapon: every bonk SQUEAKS and pops people high in the air, but not far (~21 studs: a knock-off near an edge)
		color = Color3.fromRGB(255, 222, 58),
		desc = "SQUEAK. 8 bonks that pop people high in the air. Not far, but very funny near an edge.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Squeak", equip = "Squeak" },
		bot = { range = 7 },
	},
	JumpPad = {
		tool = "Jump Pad", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- placed facing where you look; ANYONE who steps on it is launched ~50 studs that way (the next pillar is 40 studs
		-- from your rim). Your way across, or a trap that launches an enemy off. Lasts 20 s.
		place = { kind = "pad", ahead = 3, armTime = 0.4, life = 20, radius = 1.7, up = 66, upTime = 0.18, fwd = 54, fwdTime = 0.95,
			maxPerOwner = 1 },
		color = Color3.fromRGB(60, 214, 72),
		desc = "Set it down facing where you look. Step on it to launch ~50 studs that way: enough to reach the next pillar from your edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "pad" },
	},
	-- ===== v111 batch E: unique mechanics =====
	GrapplingHook = {
		tool = "Grappling Hook", kind = "charge", uses = 3, cooldown = 1.2, chargeTime = 0.3, minCharge = 0.5,
		-- fire the claw: wherever it bites you're REELED IN to it (up onto the top if it hit a pillar's side, right next to
		-- someone if it hooked a person). Your way across the gap, or back up after a knock. No knockback on its own.
		proj = { speedMin = 125, speedMax = 150, gravity = 20, radius = 0.6, life = 0.72, visual = "GrappleClaw", line = true,
			onHit = "grapple", pullSpeed = 80, pullMax = 1.5, climb = 14, trail = Color3.fromRGB(200, 205, 215),
			lineEye = Vector3.new(0, 0, 0.37), lineColor = Color3.fromRGB(150, 120, 90), lineWidth = 0.09 },
		hidePart = "GrapplingHook_Claw", -- the claw on the gun is what flies
		color = Color3.fromRGB(205, 60, 50),
		desc = "Fire the claw: wherever it bites you get reeled in. Cross the gap, or save yourself after a knock. 3 shots.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Chain", hit = "ArrowHit", equip = "Equip" },
		bot = { use = "grapple", range = 95 },
	},
	GravityBomb = {
		tool = "Gravity Bomb", kind = "throw", uses = 1, cooldown = 0.8, chargeTime = 0.55, minCharge = 0.4,
		-- a tiny black hole: everyone within 16 studs of where it lands is PULLED IN for 1.1 s, then it pops them all out
		proj = { speedMin = 45, speedMax = 90, gravity = 60, radius = 0.7, life = 3.5, visual = "GravityBomb",
			onHit = "gravity", pullRadius = 16, pullTime = 1.1, pullSpeed = 21, blastRadius = 9, blastMax = 36, blastMin = 20, lift = 0.6,
			trail = Color3.fromRGB(170, 110, 255), glow = Color3.fromRGB(150, 80, 255) },
		color = Color3.fromRGB(140, 80, 230),
		desc = "Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip", hum = "GravHum" },
		bot = { range = 75, min = 19, minCharge = 0.55, maxCharge = 1.0 },
	},
	BubbleWand = {
		tool = "Bubble Wand", kind = "charge", uses = 2, cooldown = 1.3, chargeTime = 0.45, minCharge = 0.4,
		-- a slow floaty bubble: whoever it catches is TRAPPED in it, floats up and drifts the way it was going for 2.2 s,
		-- then it pops. Any hit pops it early. Slow, so it can be dodged.
		proj = { speedMin = 38, speedMax = 62, gravity = 6, radius = 1.1, life = 2.4, visual = "Bubble",
			onHit = "bubble", drift = 7, rise = 7, riseTime = 0.45, trapTime = 2.2, knockMin = 0, knockMax = 0,
			trail = Color3.fromRGB(200, 245, 255) },
		color = Color3.fromRGB(255, 140, 200),
		desc = "Blow a slow bubble. Catch someone and they float away inside it for 2 s, helpless. 2 bubbles.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Bubbles", hit = "BubblePop", equip = "Equip" },
		bot = { range = 60, min = 10, minCharge = 0.6, maxCharge = 1.0 },
	},
	WindFan = {
		tool = "Wind Fan", kind = "gust", uses = 2, cooldown = 1.0, duration = 2.0,
		-- click: a 2 s gust out of the front. Everyone in the cone (22 studs) is pushed away in steady pulses. Turn to aim it.
		range = 22, coneDot = 0.72, gustMax = 17, gustMin = 9, lift = 0.12, pulse = 0.45,
		color = Color3.fromRGB(110, 200, 235),
		desc = "Click for a 2 s gust: everyone in front of you is blown back. Turn to aim it. 2 gusts.",
		anims = { idle = "GunIdle", use = "GunIdle", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 15 },
	},
	-- ===== v112 batch E2 =====
	Magnet = {
		tool = "Magnet", kind = "target", effect = "magnet", uses = 2, cooldown = 1.5, range = 40, coneDeg = 16,
		-- point it at someone: they're yanked a bit toward you AND the item in their hand flies into your backpack
		-- (nothing in hand: a random one from their backpack). Shield blocks it.
		yank = 18, lift = 0.3,
		color = Color3.fromRGB(214, 44, 40),
		desc = "Point it at someone: STEAL the item they're holding and yank them toward you. 2 uses.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Chain", hit = "Pickup", equip = "Equip" },
		bot = { use = "zap", range = 38 },
	},
	PortalPads = {
		tool = "Portal Pads", kind = "throw", uses = 2, cooldown = 0.6, chargeTime = 0.5, minCharge = 0.35,
		-- each throw opens a portal where it lands (blue, then orange). Step into one, come out of the other: anyone can.
		-- They close 25 s after the pair is made.
		proj = { speedMin = 45, speedMax = 95, gravity = 70, radius = 0.6, life = 3.5, visual = "PortalPad",
			onHit = "portal", portalLife = 25, portalRadius = 1.6, trail = Color3.fromRGB(120, 190, 255), glow = Color3.fromRGB(110, 170, 255) },
		color = Color3.fromRGB(80, 160, 255),
		desc = "Throw 2 portals (blue, then orange). Walk into one, come out of the other. Anyone can use them!",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Warp", equip = "Equip" },
		bot = { use = "portal", range = 0 },
	},
	LightningStaff = {
		tool = "Lightning Staff", kind = "target", effect = "zap", uses = 2, cooldown = 1.5, range = 45, coneDeg = 14,
		-- point and click: a bolt strikes them instantly and JUMPS to up to 2 more people within 14 studs of them
		-- (30, then 22, then 16 push, each away from where the bolt came from)
		chain = 3, chainRange = 14, zapPower = { 30, 22, 16 }, lift = 0.4,
		color = Color3.fromRGB(255, 222, 50),
		desc = "Point and click: lightning strikes them and JUMPS to people standing near them. 2 bolts.",
		anims = { idle = "SwordIdle", use = "ThrowRelease", equip = "SwordEquip" },
		sounds = { use = "Zap", hit = "Pow", equip = "Equip" },
		bot = { use = "zap", range = 42 },
	},
	MirrorShield = {
		tool = "Mirror Shield", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 4,
		-- raise it for 4 s: shots that hit you from the FRONT bounce straight back at whoever fired them.
		-- Melee still hits you, and a Boomerang / grapple claw isn't reflected. Not a Shield: pushes still land.
		color = Color3.fromRGB(196, 222, 248),
		desc = "Raise it for 4 s: shots that hit you from the front BOUNCE BACK at whoever fired them.",
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "ShieldUp", hit = "ShieldBlock", equip = "Equip" },
		bot = { use = "mirror" },
	},
	-- ===== v113 batch F1 =====
	Lasso = {
		tool = "Lasso", kind = "charge", uses = 2, cooldown = 1.4, chargeTime = 0.45, minCharge = 0.4,
		-- throw the loop: rope someone and for 2.2 s they're on a 12-stud LEASH: farther than that and they're dragged
		-- back toward you (so walk away and they come with you). A raised Shield slips the rope.
		proj = { speedMin = 55, speedMax = 95, gravity = 45, radius = 0.9, life = 2.2, visual = "LassoLoop", line = true,
			onHit = "lasso", leash = 12, leashTime = 2.2, maxPull = 34, knockMin = 0, knockMax = 0,
			lineEye = Vector3.new(0, 0, 0), lineColor = Color3.fromRGB(176, 130, 80), lineWidth = 0.12, trail = Color3.fromRGB(220, 190, 150) },
		color = Color3.fromRGB(176, 120, 64),
		desc = "Rope someone: for 2 s they're on a leash. Walk away and they get dragged with you. 2 throws.",
		anims = { idle = "SwordIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "SwordEquip" },
		sounds = { charge = nil, fire = "Whip", hit = "Whip", equip = "Equip" },
		bot = { range = 70, min = 12, minCharge = 0.6, maxCharge = 1.0 },
	},
	ShrinkRay = {
		tool = "Shrink Ray", kind = "target", effect = "shrink", uses = 2, cooldown = 1.5, range = 50, coneDeg = 12,
		-- point and zap: they shrink to about half size for 6 s: harder to hit, but every push sends them 1.5x as far
		duration = 6, scale = 0.55, vuln = 1.5,
		color = Color3.fromRGB(60, 200, 190),
		desc = "Zap someone tiny for 6 s: harder to hit, but every hit sends them 1.5x as far. 2 zaps.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Shrink", equip = "Equip" },
		bot = { use = "zap", range = 48 },
	},
	GlueBomb = {
		tool = "Glue Bomb", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.5, minCharge = 0.35,
		-- splats a 6-stud puddle of glue for 6 s: anyone in it is slowed to 40% and can't jump (sitting ducks)
		proj = { speedMin = 45, speedMax = 90, gravity = 65, radius = 0.7, life = 3.5, visual = "GlueBomb",
			onHit = "glue", glueRadius = 6, glueTime = 6, glueSlow = 0.4, trail = Color3.fromRGB(150, 230, 60), puff = Color3.fromRGB(150, 230, 60) },
		color = Color3.fromRGB(120, 210, 60),
		desc = "Splat a puddle of glue: anyone in it is slowed way down and can't jump for 6 s. 2 bombs.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 70, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	ThunderDrum = {
		tool = "Thunder Drum", kind = "pulse", uses = 2, cooldown = 2.0, windup = 0.3,
		-- BOOM: a shockwave all around you (13 studs) STUNS everyone close for 0.8 s and knocks them back a little
		radius = 13, knock = 16, lift = 0.5, stun = 0.8,
		color = Color3.fromRGB(210, 50, 50),
		desc = "BOOM: a shockwave around you stuns everyone close for a moment and knocks them back. 2 beats.",
		anims = { idle = "HoldIdle", use = "HammerSlam", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Pow", equip = "Equip" },
		bot = { use = "pulse", range = 11 },
	},
	-- ===== v114 batch F2 =====
	BalloonBunch = {
		tool = "Balloons", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 7,
		-- 3 balloons carry you UP (3 = rise, 2 = hover, 1 = slow sink), at most 16 studs over where you started; drift
		-- anywhere while you float. EVERY hit you take pops one; the last pop and you drop like a stone.
		rise = { 9, 3, -4 }, maxRise = 16, endFall = -9,
		color = Color3.fromRGB(232, 52, 58),
		desc = "3 balloons lift you up and you can drift across the gap for 7 s. Every hit you take pops one.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "PowerUp", hit = "BubblePop", equip = "Equip" },
		bot = { use = "self" },
	},
	DecoyDummy = {
		tool = "Decoy", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a dummy with YOUR name on it: bots go after it instead of you for 8 s. Booby-trapped: an enemy who walks up to
		-- it (or the timer running out) sets off a confetti blast
		place = { kind = "decoy", ahead = 4, armTime = 0.6, life = 8, trigger = 5, blastRadius = 8, blastMax = 44, blastMin = 24, lift = 0.5,
			maxPerOwner = 1 },
		color = Color3.fromRGB(196, 128, 68),
		desc = "A dummy with your name on it. Bots chase it instead of you, and it blows up in confetti when an enemy gets close.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boom", equip = "Equip" },
		bot = { use = "decoy" },
	},
	Cannon = {
		tool = "Cannon", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a little sentry cannon: it turns to the nearest enemy and lobs 3 cannonballs, one every 1.8 s
		place = { kind = "cannon", ahead = 3, armTime = 0.9, interval = 1.8, shots = 3, range = 110, life = 7.5, maxPerOwner = 1 },
		proj = { speedMin = 92, speedMax = 92, gravity = 60, radius = 0.7, life = 3.5, visual = "CannonBall",
			onHit = "explode", blastRadius = 6, blastMax = 46, blastMin = 24, lift = 0.5, trail = Color3.fromRGB(90, 90, 96), glow = Color3.fromRGB(255, 170, 80) },
		color = Color3.fromRGB(60, 60, 70),
		desc = "Set down a cannon: it turns to the nearest enemy and fires 3 cannonballs on its own.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", fire = "Boom", hit = "Boom", equip = "Equip" },
		bot = { use = "cannon", range = 100 },
	},
	Trampoline = {
		tool = "Trampoline", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- straight UP: each bounce in a row goes higher (about 12, 20, 28 studs). Dodge melee, shoot from up high, or
		-- bounce an enemy who wanders onto it. Anyone can use it. Lasts 20 s.
		place = { kind = "tramp", ahead = 3.5, armTime = 0.4, life = 20, radius = 2.0, bounce = { 70, 88, 105 }, combo = 1.6, maxPerOwner = 1 },
		color = Color3.fromRGB(36, 92, 214),
		desc = "Set it down and jump on: each bounce in a row goes higher. Anyone can bounce on it. Lasts 20 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v115 batch G1 =====
	FreezeRay = {
		tool = "Freeze Ray", kind = "target", effect = "freeze", uses = 2, cooldown = 1.5, range = 45, coneDeg = 12,
		-- point and zap: they're frozen solid in a block of ice for 1.5 s (can't move, jump or use items). The next hit
		-- SHATTERS the ice and sends them 1.4x as far
		duration = 1.5, shatter = 1.4,
		color = Color3.fromRGB(120, 220, 255),
		desc = "Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying. 2 zaps.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "zap", range = 42 },
	},
	HoneyPot = {
		tool = "Honey Pot", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.5, minCharge = 0.35,
		-- a direct hit covers them in honey: STICKY HANDS for 4 s, they can't use any item (and a small push)
		proj = { speedMin = 50, speedMax = 92, gravity = 60, radius = 0.8, life = 3.5, visual = "HoneyBlob",
			onHit = "honey", honeyTime = 4, knockMin = 8, knockMax = 14, lift = 0.2, trail = Color3.fromRGB(240, 170, 40), puff = Color3.fromRGB(250, 190, 60) },
		color = Color3.fromRGB(240, 170, 40),
		desc = "Hit someone with honey: sticky hands, they can't use ANY item for 4 s. 2 pots.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 70, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	CloudJar = {
		tool = "Cloud Jar", kind = "place", uses = 2, cooldown = 1.0, useTime = 0.2,
		-- uncork it: a solid cloud you can stand on puffs out in front of you at your feet, even over the void (falling?
		-- it goes right under you). A bridge, a step up, or a save. Each cloud lasts 7 s
		place = { kind = "cloud", ahead = 5, life = 7, maxPerOwner = 2 },
		color = Color3.fromRGB(235, 245, 255),
		desc = "Puff out a cloud you can stand on, even over the void. Falling? It goes right under you. 2 clouds, 7 s each.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Bubbles", equip = "Equip" },
		bot = { use = "cloud" },
	},
	Hourglass = {
		tool = "Hourglass", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, rewind = 3,
		-- flip it: you REWIND to where you were 3 seconds ago (knocked off? back onto your pillar)
		color = Color3.fromRGB(220, 180, 90),
		desc = "Flip it and you rewind to where you were 3 seconds ago. Knocked off? Flip back onto your pillar.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "rewind" },
	},
	-- ===== v116 batch G2 =====
	WreckingBall = {
		tool = "Wrecking Ball", kind = "melee", uses = 4, cooldown = 1.6, windup = 0.3, range = 9, arcDot = 0.15,
		knock = 58, lift = 0.45, maxTargets = 2, breaksShield = true,
		-- the heavy one: a slow wide swing that SMASHES THROUGH a raised Shield (the shield breaks, they fly anyway)
		color = Color3.fromRGB(60, 62, 70),
		desc = "A slow, heavy swing that smashes right through a raised Shield. 4 hits.",
		anims = { idle = "SwordIdle", swing = { "BatSwing" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Unsheath" },
		bot = { range = 8 },
	},
	PogoStick = {
		tool = "Pogo Stick", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.1, duration = 6, bounce = 58, speedMult = 1.25,
		stomp = 42, stompLift = 0.6,
		-- hop on: for 6 s you bounce non-stop (faster too). Land ON someone and you STOMP them off
		color = Color3.fromRGB(220, 50, 50),
		desc = "Ride it for 6 s: you bounce non-stop and move faster. Land on someone to stomp them.",
		anims = { idle = "HoldIdle", use = "HoldIdle", equip = "HoldEquip" },
		sounds = { use = "Boing", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	RocketBoots = {
		tool = "Rocket Boots", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.1, upSpeed = 78, upTime = 0.45, diveSpeed = 120,
		reach = 18, blastRadius = 11, blastMax = 52, blastMin = 22, lift = 0.7,
		-- blast off straight up, then SLAM down up to 18 studs ahead (where you're facing): a shockwave where you land
		color = Color3.fromRGB(230, 120, 40),
		desc = "Blast off, then slam down up to 18 studs ahead: everyone near where you land gets blown away.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Rocket", hit = "Boom", equip = "Equip" },
		bot = { use = "rocket", range = 20 },
	},
	Pinata = {
		tool = "Pinata", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down: it shakes for 1.6 s, then BURSTS into 5 candy bombs that land all around it (not on you)
		place = { kind = "pinata", ahead = 4, fuse = 1.6, candies = 5, maxPerOwner = 1 },
		proj = { speedMin = 38, speedMax = 38, gravity = 70, radius = 0.5, life = 3, visual = "Bobber",
			onHit = "explode", blastRadius = 5, blastMax = 34, blastMin = 16, lift = 0.5, trail = Color3.fromRGB(255, 120, 200), glow = Color3.fromRGB(255, 200, 80) },
		color = Color3.fromRGB(255, 120, 200),
		desc = "Set it down: it bursts into 5 candy bombs that rain down all around it.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "decoy" },
	},
	-- ===== v117 batch H1 =====
	BeeHive = {
		tool = "Bee Hive", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, bees = 3, beeSpeed = 34, beeLife = 4.5, seek = 60,
		sting = 18, stingLift = 0.3, stingSlow = 0.7, slowTime = 1.0,
		-- shake it: 3 angry bees fly out and HUNT the nearest enemies (they follow them around) and sting: a push + a
		-- short slow each. Any hit swats a bee
		color = Color3.fromRGB(250, 190, 40),
		desc = "Shake it: 3 angry bees chase the nearest enemies and sting them (a push and a slow). They follow!",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Bubbles", hit = "Punch", equip = "Equip" },
		bot = { use = "zap", range = 55 },
	},
	Anvil = {
		tool = "Anvil", kind = "target", effect = "anvil", uses = 2, cooldown = 1.5, range = 55, coneDeg = 14,
		-- point at someone: a shadow appears under them and 0.9 s later an ANVIL drops there: stunned and knocked away.
		-- They can see it coming: step out of the shadow
		delay = 0.9, radius = 4, knock = 40, lift = 0.25, stun = 1.0,
		color = Color3.fromRGB(70, 74, 82),
		desc = "Point at someone: an anvil drops on that spot a moment later (stun + knock). Watch for the shadow! 2 drops.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pan", equip = "Equip" },
		bot = { use = "zap", range = 50 },
	},
	SpringBoxingGlove = {
		tool = "Jack-in-the-Box", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a box set facing where you look: whoever walks into the 7 studs in FRONT of it gets punched (3 punches, 20 s)
		place = { kind = "jack", ahead = 3, armTime = 0.6, life = 20, reach = 7, width = 3.5, knock = 48, lift = 0.4, punches = 3,
			rearm = 1.2, maxPerOwner = 1 },
		color = Color3.fromRGB(220, 40, 50),
		desc = "Set down a box facing where you look: anyone who walks in front of it gets PUNCHED. 3 punches.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	SlipperyPotion = {
		tool = "Slippery Potion", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.5, minCharge = 0.35,
		-- smash it: a patch of ice (6 across) for 8 s. On the ice you keep sliding the way you were going and barely steer
		proj = { speedMin = 45, speedMax = 90, gravity = 65, radius = 0.6, life = 3.5, visual = "SlipperyPotion",
			onHit = "icefloor", iceRadius = 3.2, iceTime = 8, trail = Color3.fromRGB(180, 140, 255), puff = Color3.fromRGB(190, 230, 255) },
		color = Color3.fromRGB(160, 110, 230),
		desc = "Smash it: a patch of ice for 8 s. Anyone on it slides the way they were going and can barely steer. 2 potions.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { range = 70, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- ===== v118 batch H2 =====
	MagicCarpet = {
		tool = "Magic Carpet", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 6, speed = 30,
		-- unroll it and FLY: 6 s of level flight forward wherever you face (turn to steer). A hit knocks you off it
		color = Color3.fromRGB(150, 40, 120),
		desc = "Fly for 6 s: the carpet carries you forward wherever you face, level, right over the gap. A hit knocks you off.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "cloud" }, -- (bots don't ride it: a 6 s flight in whatever way they face ends in the void too often)
	},
	TornadoCloud = {
		tool = "Tornado", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- let it loose: a little tornado wanders off the way you face for 6 s; anyone it touches is sucked up and flung
		place = { kind = "tornado", ahead = 5, life = 6, speed = 7, radius = 4.5, knock = 44, lift = 1.1, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 160, 175),
		desc = "Let a tornado loose: it wanders off the way you face for 6 s and flings anyone it touches up and away.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Wind", hit = "Whoosh", equip = "Equip" },
		bot = { use = "cannon", range = 40 },
	},
	Megaphone = {
		tool = "Megaphone", kind = "gust", uses = 2, cooldown = 1.5, effect = "fear", range = 24, coneDeg = 35, fearTime = 1.4, fearSpeed = 20,
		-- BOO! everyone in front of you (24 studs) panics and RUNS AWAY from you for 1.4 s, maybe right off the edge
		color = Color3.fromRGB(240, 200, 40),
		desc = "BOO! Everyone in front of you panics and runs away from you for a moment, maybe right off the edge. 2 shouts.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Pow", equip = "Equip" },
		bot = { use = "gust", range = 20 },
	},
	Kite = {
		tool = "Kite", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 8, glideFall = 6, glideSpeed = 34,
		-- 8 s of gliding: whenever you're in the air you fall slowly and sail forward fast: jump off and sail across
		color = Color3.fromRGB(230, 60, 60),
		desc = "8 s of gliding: in the air you sink slowly and sail forward fast. Jump off and sail across the gap.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v120 batch I1 =====
	InkBottle = {
		tool = "Ink Bottle", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.5, minCharge = 0.35,
		-- a direct hit SPLATS ink all over their screen for 3 s (bots can't aim while inked) + a small push
		proj = { speedMin = 50, speedMax = 92, gravity = 60, radius = 0.8, life = 3.5, visual = "InkBlob",
			onHit = "ink", inkTime = 3, knockMin = 8, knockMax = 14, lift = 0.2, trail = Color3.fromRGB(40, 30, 70), puff = Color3.fromRGB(30, 20, 50) },
		color = Color3.fromRGB(60, 50, 120),
		desc = "Hit someone with ink: their screen is splattered black for 3 s. 2 bottles.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 70, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	GhostPotion = {
		tool = "Ghost Potion", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.5, duration = 5,
		-- drink it: you turn almost INVISIBLE for 5 s (no name tag, bots lose track of you). Using an item or getting hit
		-- shows you again
		color = Color3.fromRGB(200, 240, 255),
		desc = "Turn almost invisible for 5 s: no name tag and bots lose you. Using an item or getting hit shows you.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "defend" },
	},
	BowlingBall = {
		tool = "Bowling Ball", kind = "roll", uses = 2, cooldown = 1.2, rollSpeed = 46, rollTime = 2.6, knock = 50, lift = 0.3, radius = 2.4,
		-- bowl it: it ROLLS along the ground the way you face and bowls over everyone in its lane (strike!)
		color = Color3.fromRGB(40, 70, 170),
		desc = "Bowl it along the ground: it knocks over everyone in its lane. STRIKE! 2 balls.",
		anims = { idle = "ThrowIdle", use = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { use = "Throw", hit = "BatHit", equip = "Equip" },
		bot = { use = "gust", range = 45 },
	},
	HotPotato = {
		tool = "Hot Potato", kind = "throw", uses = 1, cooldown = 0.5, chargeTime = 0.5, minCharge = 0.35,
		-- it STICKS to whoever it hits and blows up 4 s later. Touch someone to pass it on!
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.8, life = 3.5, visual = "HotPotato",
			onHit = "potato", knockMin = 4, knockMax = 6, fuse = 4, passRange = 3.6, blastRadius = 7, blastMax = 40, blastMin = 20, holderKnock = 62, lift = 0.6,
			trail = Color3.fromRGB(255, 150, 60), puff = Color3.fromRGB(255, 120, 40) },
		color = Color3.fromRGB(190, 130, 70),
		desc = "It sticks to whoever it hits and explodes 4 s later. They can pass it by touching someone!",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Fuse", equip = "Equip" },
		bot = { range = 60, min = 8, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- ===== v121 batch I2 =====
	Jetpack = {
		tool = "Jetpack", kind = "dash", uses = 3, cooldown = 0.9, dashSpeed = 64, dashTime = 0.35,
		-- 3 blasts: each one throws you hard the way you LOOK (up too), even in mid-air. Cross the gap, dodge, or save yourself
		color = Color3.fromRGB(205, 210, 218),
		desc = "3 blasts: each one rockets you the way you look, even in mid-air. Cross the gap or save yourself.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "jet" },
	},
	Umbrella = {
		tool = "Umbrella", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 4,
		plowRange = 4.6, plowKnock = 30, plowLift = 0.15, plowEvery = 0.4, fallSpeed = 7,
		-- open it for 4 s: walk INTO people and you shove them along ahead of you; shots from the front bounce off the
		-- canopy; in the air you drift down slowly
		color = Color3.fromRGB(222, 46, 52),
		desc = "Open it for 4 s: plow into people to shove them along, shots from the front bounce off, and you float down slowly.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "BatHit", equip = "Equip" },
		bot = { use = "plow", range = 10 },
	},
	SnowGlobe = {
		tool = "Snow Globe", kind = "throw", uses = 1, cooldown = 0.5, chargeTime = 0.5, minCharge = 0.35,
		-- where it smashes, a glass dome wall rises for 6 s: nobody gets in or out, shots bounce off. Trap them, or hide
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.8, life = 3.5, visual = "SnowGlobe",
			onHit = "dome", domeRadius = 9, domeHeight = 13, domeTime = 6, knockMin = 0, knockMax = 0, lift = 0,
			trail = Color3.fromRGB(220, 240, 255), puff = Color3.fromRGB(240, 250, 255) },
		color = Color3.fromRGB(150, 200, 240),
		desc = "Smash it: a glass dome rises there for 6 s. Nobody gets in or out and shots bounce off. Trap them, or hide.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { range = 60, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	Bubblegum = {
		tool = "Bubblegum", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.35, duration = 5,
		gumHits = 2, bounceRange = 5, bounceKnock = 42, bounceLift = 0.45,
		-- blow a huge gum bubble round yourself: anyone who touches it bounces off hard, and hits on you are halved.
		-- It pops after 2 hits or 5 s
		color = Color3.fromRGB(255, 120, 190),
		desc = "Blow a giant gum bubble round you: anyone who touches it bounces off, hits on you are halved. Pops after 2 hits.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Bubbles", hit = "Boing", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v122 batch I3 =====
	YoYo = {
		tool = "Yo-Yo", kind = "yoyo", uses = 6, cooldown = 0.75, reach = 15, width = 2.6, outTime = 0.2, backTime = 0.25,
		knock = 34, lift = 0.3, pull = 28, pullLift = 0.35,
		-- flick it out 15 studs the way you look: a hit on the way OUT knocks them away, on the way BACK it drags them in
		color = Color3.fromRGB(222, 44, 52),
		desc = "Flick it out where you look: on the way out it knocks people away, on the way back it drags them to you. 6 flicks.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whip", hit = "Punch", equip = "Equip" },
		bot = { use = "gust", range = 14 },
	},
	GravityRemote = {
		tool = "Gravity Remote", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, range = 25, duration = 5,
		antiGrav = 0.7, knockMult = 1.35,
		-- click: everyone within 25 studs (not you) goes floaty for 5 s: jumps float, falls drift, and hits send them
		-- 1.35x as far
		color = Color3.fromRGB(168, 78, 255),
		desc = "Click: everyone near you goes floaty for 5 s. Low gravity, and every hit sends them 1.35x as far.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "GravHum", equip = "Equip" },
		bot = { use = "pulse", range = 22 },
	},
	MysteryBox = {
		tool = "Mystery Box", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3,
		-- open it and take your chances: a blast around you, ghost, gum bubble, a speed rush, or a rocket straight up
		color = Color3.fromRGB(132, 62, 206),
		desc = "Open it and take your chances: a blast, invisibility, a gum bubble, a speed rush... or a rocket ride straight up.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	Boombox = {
		tool = "Boombox", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down and drop the bass: 4 beats; on every beat everyone within 13 studs (not you) HOPS and stumbles outward
		place = { kind = "boombox", ahead = 3, scale = 1.8, first = 0.8, every = 1.5, beats = 4, radius = 13, knock = 14, lift = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(226, 88, 72),
		desc = "Set it down and drop the bass: on every beat everyone near it hops and stumbles away from it. 4 beats.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Drum", equip = "Equip" },
		bot = { use = "pulse", range = 11 },
	},
	-- ===== v123 batch I4 =====
	CaltropBag = {
		tool = "Caltrops", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.5, minCharge = 0.35,
		-- the bag bursts and 7 spikes scatter where it lands (12 s). Step on one and you TRIP: flung stumbling the way you
		-- were going and slowed a moment. Your own spikes don't trip you
		proj = { speedMin = 45, speedMax = 85, gravity = 60, radius = 0.8, life = 3.5, visual = "CaltropBag",
			onHit = "caltrops", count = 7, spread = 6, spikeLife = 12, stepRange = 1.5, tripKnock = 34, tripLift = 0.35, slowMult = 0.55, slowTime = 1.2,
			knockMin = 0, knockMax = 0, lift = 0,
			trail = Color3.fromRGB(170, 118, 70), puff = Color3.fromRGB(190, 170, 140) },
		color = Color3.fromRGB(170, 118, 70),
		desc = "Scatter spikes where it lands. Anyone who steps on one trips, flung the way they were running. 2 bags.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "TrapSnap", equip = "Equip" },
		bot = { range = 55, min = 8, minCharge = 0.5, maxCharge = 0.9 },
	},
	StickyHand = {
		tool = "Sticky Hand", kind = "throw", uses = 3, cooldown = 0.7, chargeTime = 0.35, minCharge = 0.5,
		-- SPLAT: it sticks to their face. Dizzy for 3 s: their controls go BACKWARDS. Plus a little tug toward you
		proj = { speedMin = 90, speedMax = 130, gravity = 35, radius = 0.7, life = 0.75, visual = "StickyHandTip",
			onHit = "dizzy", dizzyTime = 3, knockMin = 10, knockMax = 16, lift = 0.25,
			trail = Color3.fromRGB(255, 112, 184), puff = Color3.fromRGB(255, 150, 200) },
		color = Color3.fromRGB(255, 112, 184),
		desc = "SPLAT! It sticks to their face: their controls go backwards for 3 s. Short range. 3 slaps.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Whip", hit = "Splat", equip = "Equip" },
		bot = { range = 40, min = 4, minCharge = 0.7, maxCharge = 1.0 },
	},
	TeleportRemote = {
		tool = "Teleport Remote", kind = "remote", uses = 2, cooldown = 0.6, range = 40, beaconLife = 25,
		-- click: drop a beacon at your feet. Click again (within 25 s): BEAM the nearest enemy (within 40) onto it
		color = Color3.fromRGB(70, 236, 255),
		desc = "Click to drop a beacon. Click again to beam the nearest enemy right onto it. Set a trap!",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "remote", range = 38 },
	},
	-- ===== v125 batch K1 =====
	Mushroom = {
		tool = "Super Mushroom", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.5, duration = 6, scale = 1.5,
		-- eat it and GROW to 1.5x for 6 s: hits on you are 0.6x, and everything you hit goes 1.3x as far. Cures a shrink
		color = Color3.fromRGB(220, 50, 50),
		desc = "Eat it and GROW for 6 s: you barely budge when hit, and everything you hit flies 1.3x as far.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "defend" },
	},
	Whistle = {
		tool = "Whistle", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, range = 30, warn = 0.6, watch = 1.8, moveLimit = 2.2, knock = 48, lift = 0.45,
		-- TWEEEET! RED LIGHT: everyone within 30 has to freeze for 1.8 s. Whoever moves gets blown away
		color = Color3.fromRGB(240, 60, 60),
		desc = "TWEET! Red light: everyone near you must freeze for 2 s. Whoever moves gets blown away.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Equip" },
		bot = { use = "pulse", range = 24 },
	},
	Lantern = {
		tool = "Lantern", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.25, range = 22,
		-- light it: every buff on enemies near you is snuffed out (ghost, shield, mirror, bubble, umbrella, balloons,
		-- apple, speed), and every curse on you is cleared (ink, dizzy, honey, floaty, frozen, slowed)
		color = Color3.fromRGB(255, 190, 80),
		desc = "Light it: snuffs out every buff on enemies near you (shields, ghosts, bubbles...) and clears every curse on you.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Fire", equip = "Equip" },
		bot = { use = "lantern", range = 20 },
	},
	Buzzsaw = {
		tool = "Buzzsaw", kind = "throw", uses = 2, cooldown = 0.9, chargeTime = 0.4, minCharge = 0.5,
		-- fling the blade: it flies flat and fast and RICOCHETS off walls and floors (3 bounces), hitting each person once
		proj = { speedMin = 80, speedMax = 110, gravity = 6, radius = 0.7, life = 1.4, visual = "SawBlade",
			onHit = "saw", bounces = 3, knockMin = 30, knockMax = 40, lift = 0.3,
			trail = Color3.fromRGB(205, 210, 218), puff = Color3.fromRGB(255, 220, 120) },
		color = Color3.fromRGB(205, 210, 218),
		desc = "Fling the saw blade: it flies flat and ricochets off walls and floors up to 3 times. 2 blades.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Whoosh", hit = "SwordHit", equip = "Equip" },
		bot = { range = 70, min = 6, minCharge = 0.8, maxCharge = 1.0 },
	},
	-- ===== v126 batch K2 =====
	SpringShoes = {
		tool = "Spring Shoes", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 10, airJumps = 3, hopSpeed = 58,
		-- put them on: for 10 s you can jump 3 extra times IN THE AIR (double jump). Knocked off? Hop back
		color = Color3.fromRGB(80, 170, 255),
		desc = "10 s of spring shoes: jump again in mid-air, up to 3 extra jumps. Knocked off? Hop back!",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Boing", equip = "Equip" },
		bot = { use = "defend" }, -- (put on when someone's coming; the shoes then hop the bot back if it gets knocked off)
	},
	Bolas = {
		tool = "Bolas", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- whirl and throw: it wraps round their legs and they TOPPLE over for 1.4 s
		proj = { speedMin = 55, speedMax = 100, gravity = 55, radius = 0.9, life = 3, visual = "Bolas",
			onHit = "bolas", tangleTime = 1.4, knockMin = 8, knockMax = 14, lift = 0.15,
			trail = Color3.fromRGB(150, 110, 70), puff = Color3.fromRGB(190, 160, 120) },
		color = Color3.fromRGB(150, 110, 70),
		desc = "Whirl and throw: it wraps round their legs and they topple over for a moment. 2 throws.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Whip", hit = "Chain", equip = "Equip" },
		bot = { range = 65, min = 8, minCharge = 0.55, maxCharge = 1.0 },
	},
	Drill = {
		tool = "Drill", kind = "drill", uses = 2, cooldown = 1.0, duration = 1.5, every = 0.18, range = 5.5, knock = 13, lift = 0.04,
		-- 1.5 s of drilling: whoever is right in front of the bit is ground backward, step after step
		color = Color3.fromRGB(250, 180, 40),
		desc = "Hold it to someone: 1.5 s of drilling grinds them backward, step after step. 2 charges.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Zap", hit = "Punch", equip = "Equip" },
		bot = { use = "gust", range = 5 },
	},
	Pie = {
		tool = "Cream Pie", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- SPLAT! cream in the face for 3 s, and the item in their hand goes flying (it's gone). Empty hands? a bigger shove
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.85, life = 3.5, visual = "Pie",
			onHit = "pie", splatTime = 3, knockMin = 10, knockMax = 16, lift = 0.25,
			trail = Color3.fromRGB(255, 245, 230), puff = Color3.fromRGB(255, 250, 240) },
		color = Color3.fromRGB(255, 240, 220),
		desc = "Pie in the face! The item in their hand goes flying, gone. Empty-handed? A bigger shove. 2 pies.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 60, min = 8, minCharge = 0.55, maxCharge = 1.0 },
	},
	LeafBlower = {
		tool = "Leaf Blower", kind = "gust", effect = "vacuum", uses = 1, cooldown = 1.0, duration = 2, range = 24, coneDeg = 30, pull = 15,
		blastRange = 9, knock = 50, lift = 0.4,
		-- 2 s of SUCK: everyone in front gets pulled in toward you, then it flips to BLOW: one big blast at whoever's close
		color = Color3.fromRGB(240, 120, 40),
		desc = "2 s of SUCK pulls everyone in front toward you, then it flips to BLOW: one big blast in their face.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 20 },
	},
	-- ===== v128 batch L1 =====
	WaterBalloon = {
		tool = "Water Balloon", kind = "throw", uses = 3, cooldown = 0.7, chargeTime = 0.45, minCharge = 0.35,
		-- SPLOOSH: a wide splash soaks everyone near it for 6 s: soaked = a bit slower, and Freeze Ray / Thunder Drum /
		-- Lightning Staff hit soaked people way harder (frozen + stunned twice as long, zapped 1.5x as far)
		proj = { speedMin = 50, speedMax = 92, gravity = 62, radius = 0.75, life = 3.5, visual = "WaterBalloon",
			onHit = "soak", soakRadius = 7, wetTime = 6, wetSpeed = 0.8, knockMin = 10, knockMax = 16, lift = 0.2,
			trail = Color3.fromRGB(90, 180, 255), puff = Color3.fromRGB(150, 215, 255) },
		color = Color3.fromRGB(80, 170, 255),
		desc = "SPLOOSH! Soaks everyone in the splash for 6 s: slower, and Freeze Ray, Thunder Drum and Lightning hit them way harder. 3 balloons.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 60, min = 10, minCharge = 0.55, maxCharge = 1.0 },
	},
	Dice = {
		tool = "Lucky Dice", kind = "throw", uses = 2, cooldown = 0.9, chargeTime = 0.45, minCharge = 0.35,
		-- roll the dice: where it lands it tumbles and shows a number. 1 = a dud. 2-5 = a blast that grows with the number.
		-- 6 = JACKPOT: a huge blast and everyone in it is stunned
		proj = { speedMin = 45, speedMax = 85, gravity = 60, radius = 0.7, life = 3.5, visual = "Dice",
			onHit = "dice", rollTime = 0.7, knockMin = 6, knockMax = 10, lift = 0.15,
			trail = Color3.fromRGB(255, 140, 200), puff = Color3.fromRGB(255, 200, 230) },
		color = Color3.fromRGB(255, 120, 190),
		desc = "Roll the dice! 1 is a dud, 2-5 blast harder the higher it rolls, and a 6 is a huge blast that stuns. 2 rolls.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Boom", equip = "Equip" },
		bot = { range = 60, min = 15, minCharge = 0.55, maxCharge = 1.0 },
	},
	FireworkRocket = {
		tool = "Firework", kind = "throw", uses = 2, cooldown = 1.0, chargeTime = 0.35, minCharge = 0.5,
		-- light it and let go: it streaks off flat and fast. Whoever it hits is CARRIED up into the sky on it for a second,
		-- then it bursts into fireworks and flings them off sideways (and knocks back anyone close to the burst)
		proj = { speedMin = 85, speedMax = 105, gravity = 8, radius = 0.7, life = 1.8, visual = "FireworkRocket",
			onHit = "firework", visualRot = -90, rideTime = 1.0, rideSpeed = 62, burstKnock = 36, burstRadius = 8, knockMin = 6, knockMax = 8, lift = 0.25,
			trail = Color3.fromRGB(255, 210, 90), glow = Color3.fromRGB(255, 120, 60) },
		color = Color3.fromRGB(240, 70, 90),
		desc = "Light it and let go: whoever it hits rides it up into the sky, then BOOM, fireworks fling them away. 2 rockets.",
		anims = { idle = "HoldIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldEquip" },
		sounds = { charge = "Fuse", fire = "Rocket", hit = "Boom", equip = "Equip" },
		bot = { range = 75, min = 8, minCharge = 0.7, maxCharge = 1.0 },
	},
	ClockBomb = {
		tool = "Clock Bomb", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down: tick... tick... after 3 s TIME STOPS around it: everyone within 13 (not you) is frozen in time for
		-- 2.5 s, even in mid-air. Then time starts again and they carry on exactly as they were moving
		place = { kind = "clock", ahead = 3, fuse = 3, radius = 13, stopTime = 2.5, scale = 2.4 },
		color = Color3.fromRGB(70, 70, 82),
		desc = "Set it down: 3 s later TIME STOPS around it. Everyone near it is frozen in time for 2.5 s, even mid-air.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Fuse", hit = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	Plunger = {
		tool = "Plunger", kind = "target", effect = "grab", uses = 2, cooldown = 1.2, range = 8, coneDeg = 40,
		-- SHLORP: the plunger suctions onto whoever is right in front of you: you hoist them over your head
		-- (they're helpless) and 0.7 s later you THROW them the way you're facing
		holdTime = 0.7, knock = 56, lift = 0.5,
		color = Color3.fromRGB(220, 40, 40),
		desc = "Suction onto someone right in front of you, hoist them over your head, then THROW them where you face. 2 grabs.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Whoosh", equip = "Equip" },
		bot = { use = "zap", range = 7 },
	},
	-- ===== v129 batch L2 =====
	HarpoonGun = {
		tool = "Harpoon Gun", kind = "charge", uses = 2, cooldown = 1.2, chargeTime = 0.3, minCharge = 0.5,
		-- THUNK: the harpoon skewers the first person it hits and CARRIES them along with it, straight and flat, then
		-- pins them in place for a moment wherever they stop (a wall, a pillar, or out over the gap...)
		proj = { speedMin = 125, speedMax = 145, gravity = 12, radius = 0.6, life = 0.75, visual = "Harpoon", line = true, stick = true,
			onHit = "harpoon", carrySpeed = 70, carryTime = 0.45, pinTime = 1.2, knockMin = 8, knockMax = 8, lift = 0.05,
			trail = Color3.fromRGB(200, 210, 220), lineEye = Vector3.new(0, 0, 0.5), lineColor = Color3.fromRGB(230, 225, 210), lineWidth = 0.07 },
		hidePart = "HarpoonGun_Tip", -- the loaded harpoon on the gun is what flies
		color = Color3.fromRGB(40, 170, 170),
		desc = "Fire the harpoon: it skewers the first person it hits, carries them along, then pins them in place. 2 shots.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Whip", hit = "ArrowHit", equip = "Equip" },
		bot = { range = 70, minCharge = 0.8, maxCharge = 1.0 },
	},
	ToyHammer = {
		tool = "Squeaky Hammer", kind = "melee", uses = 8, cooldown = 0.5, range = 7, arcDot = 0.3, knock = 20, lift = 0.3, maxTargets = 1,
		-- SQUEAK! light bonks that COMBO: hit the same person again within 2.5 s and it hits harder: x1, x1.7, then a
		-- x2.8 home run (and the combo resets). Only hits that land use a charge
		combo = { 1, 1.7, 2.8 }, comboWindow = 2.5,
		color = Color3.fromRGB(240, 60, 60),
		desc = "Squeak! Bonk the same person 3 times in a row: each bonk hits harder, and the third is a HOME RUN. 8 bonks.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Squeak", equip = "Equip" },
		bot = { range = 7 },
	},
	CrystalShard = {
		tool = "Crystal Shard", kind = "throw", uses = 2, cooldown = 0.9, chargeTime = 0.45, minCharge = 0.35,
		-- throw it: a CRYSTAL WALL bursts up out of the ground where it lands, across your throw. Anyone standing on that
		-- spot is launched into the air. The wall stands for 6 s: it blocks people AND shots
		proj = { speedMin = 45, speedMax = 85, gravity = 60, radius = 0.6, life = 3.5, visual = "CrystalShard",
			onHit = "crystal", wallTime = 6, wallScale = 1.6, launch = 72, knockMin = 8, knockMax = 12, lift = 0.2,
			trail = Color3.fromRGB(190, 120, 255), glow = Color3.fromRGB(170, 90, 255) },
		color = Color3.fromRGB(170, 90, 255),
		desc = "Throw it: a crystal wall bursts out of the ground there, launching anyone on the spot. Blocks people and shots for 6 s. 2 shards.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 55, min = 8, minCharge = 0.55, maxCharge = 1.0 },
	},
	PaintBucket = {
		tool = "Paint Bucket", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SPLASH a trail of paint ahead of you (3 puddles in a row) for 10 s. On YOUR paint you zoom (1.6x speed, higher
		-- jumps); anyone else on it is bogged down to half speed
		place = { kind = "paint", ahead = 3, spacing = 3.6, count = 3, life = 10, radius = 2.3, scale = 1.35,
			fast = 1.6, jump = 1.3, slow = 0.5 },
		color = Color3.fromRGB(80, 200, 120),
		desc = "Splash a paint trail ahead of you for 10 s: you ZOOM on your paint, everyone else is slowed to half speed on it.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v131 batch M1 =====
	ChiliPepper = {
		tool = "Chili Pepper", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.4, duration = 5, auraRadius = 3.6, auraKnock = 26,
		-- eat it and you're ON FIRE for 5 s: anyone who gets close is burned and blown back, and melee hits on you
		-- burn the attacker instead (they fly, you don't)
		color = Color3.fromRGB(230, 40, 30),
		desc = "Eat it: you're on fire for 5 s. Anyone close gets burned away, and melee hits on you burn the attacker instead.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Fire", equip = "Equip" },
		bot = { use = "defend" },
	},
	IceCreamCone = {
		tool = "Ice Cream", kind = "throw", uses = 3, cooldown = 0.6, chargeTime = 0.4, minCharge = 0.35,
		-- PLOP: each hit stacks a scoop on their head (8 s). 1 scoop = slower, 2 scoops = even slower and no jumping,
		-- 3 scoops = the tower is too heavy: they topple over
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.7, life = 3.5, visual = "IceCreamCone",
			onHit = "scoop", stackTime = 8, knockMin = 6, knockMax = 10, lift = 0.15,
			trail = Color3.fromRGB(255, 170, 200), puff = Color3.fromRGB(255, 230, 240) },
		color = Color3.fromRGB(255, 160, 200),
		desc = "Each hit stacks a scoop on their head: slower, then no jumping, and 3 scoops topples them over. 3 cones.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 60, min = 6, minCharge = 0.55, maxCharge = 1.0 },
	},
	SpikedShell = {
		tool = "Spiked Shell", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2,
		-- let it go: the shell hunts down whoever is FARTHEST from you (no aiming), spinning, and slams into them
		bees = 1, seekFar = true, seek = 140, beeSpeed = 34, beeLife = 6, sting = 58, stingLift = 0.55, stingSlow = 1, slowTime = 0.1,
		color = Color3.fromRGB(60, 90, 200),
		desc = "Let it go: the shell hunts down whoever is FARTHEST from you and slams into them. No aiming needed.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "defend" },
	},
	Gong = {
		tool = "Gong", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down and it rings out BONG, BONG, BONG: every bong silences everyone near it (not you): no items for 2 s
		place = { kind = "gong", ahead = 3, bongs = 3, every = 1.3, first = 0.5, radius = 15, silence = 2.0, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 180, 60),
		desc = "Set it down: it BONGS 3 times, and every bong silences everyone near it (no items for 2 s).",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	MagnifyingGlass = {
		tool = "Magnifying Glass", kind = "target", effect = "sunbeam", uses = 2, cooldown = 1.0, range = 42, coneDeg = 16,
		-- focus the sun on someone: a hot beam locks on and heats them up for 1.3 s, then POP, they're blasted away.
		-- Break the line of sight (hide behind something) or get out of range to escape it
		heatTime = 1.3, knock = 52, lift = 0.5,
		color = Color3.fromRGB(255, 240, 160),
		desc = "Focus the sun on someone: the beam heats them up and after 1.3 s they POP. Hide or get away to escape. 2 uses.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Zap", hit = "Pow", equip = "Equip" },
		bot = { use = "zap", range = 38 },
	},
	-- ===== v132 batch M2 =====
	Watermelon = {
		tool = "Watermelon", kind = "throw", uses = 1, cooldown = 0.8, chargeTime = 0.55, minCharge = 0.4,
		-- a heavy lob: SMASH where it lands, and 4 slices fly out in a cross, bowling over whoever is in their way
		proj = { speedMin = 40, speedMax = 78, gravity = 70, radius = 0.9, life = 3.5, visual = "Watermelon",
			onHit = "melon", blastRadius = 5, blastMax = 36, blastMin = 20, slices = 4, sliceRange = 15, sliceKnock = 34, lift = 0.4,
			knockMin = 20, knockMax = 30, trail = Color3.fromRGB(90, 170, 70), puff = Color3.fromRGB(240, 80, 90) },
		color = Color3.fromRGB(80, 170, 70),
		desc = "A heavy lob: SMASH! A splash where it lands, and 4 slices fly out in a cross, bowling over anyone in their way.",
		anims = { idle = "HoldIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "HoldEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 55, min = 10, minCharge = 0.6, maxCharge = 1.0 },
	},
	FishingNet = {
		tool = "Fishing Net", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.1, duration = 3.5,
		-- hold the net up for 3.5 s: shots that come at you from the front are CAUGHT in it, and you get that item
		-- (one use) to throw right back
		color = Color3.fromRGB(110, 170, 230),
		desc = "Hold the net up for 3.5 s: shots from the front get CAUGHT, and you get that item to use yourself.",
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "Whoosh", hit = "Pickup", equip = "Equip" },
		bot = { use = "mirror" },
	},
	ConfettiCannon = {
		tool = "Confetti Cannon", kind = "confetti", uses = 2, cooldown = 0.9, range = 11, coneDeg = 40, knock = 42, lift = 0.45, recoil = 52, recoilUp = 30,
		-- POP! a blast of confetti blows away everyone in front, and the kick sends YOU flying backward (a rocket jump:
		-- aim down-ish to hop, or use it to get back onto a pillar)
		color = Color3.fromRGB(255, 120, 200),
		desc = "POP! Confetti blasts everyone in front away, and the kick launches YOU backward. Party AND a rocket jump. 2 pops.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Pow", equip = "Equip" },
		bot = { use = "gust", range = 9 },
	},
	Anchor = {
		tool = "Anchor", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 6, chain = 7,
		-- DROP ANCHOR: it sinks into the ground where you stand and chains you to it for 6 s. However hard you're hit,
		-- the chain stops you 7 studs out and hauls you back. You can still walk around inside the chain
		color = Color3.fromRGB(70, 75, 90),
		desc = "Drop anchor: chained to this spot for 6 s. Get knocked away and the chain stops you and hauls you back.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Chain", equip = "Equip" },
		bot = { use = "defend" },
	},
	RubberDuck = {
		tool = "Rubber Duck", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down and it SQUEAKS 3 times: on every squeak everyone near it (not you) can't help waddling over to it.
		-- Put it near the edge... or right in front of you and get your bat ready
		place = { kind = "duck", ahead = 4, squeaks = 3, every = 1.3, first = 0.6, radius = 18, lureTime = 1.0, lureSpeed = 16, scale = 1.9, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 214, 40),
		desc = "Set it down: SQUEAK! 3 times, and every squeak makes everyone near it waddle over to the duck. Put it by the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Squeak" },
		bot = { use = "gust", range = 16 },
	},
	-- ===== v134 batch N1 =====
	CactusPot = {
		tool = "Cactus", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a prickly bumper for 15 s: anyone who touches it (from any side) is pricked and bounced away. Block a path with it
		place = { kind = "cactus", ahead = 3.5, armTime = 0.4, life = 15, radius = 2.3, knock = 36, lift = 0.35, rearm = 0.7, scale = 1.6, maxPerOwner = 2 },
		color = Color3.fromRGB(90, 170, 80),
		desc = "Plant a cactus for 15 s: anyone who touches it gets PRICKED and bounces off. Block a path, guard your edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	GardenRake = {
		tool = "Garden Rake", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- the classic: leave it lying in the grass. The first enemy who steps on it gets WHACKED in the face by the handle
		-- and stumbles around DIZZY for 2.5 s (they wobble around on their own, can't jump)
		place = { kind = "rake", ahead = 4, armTime = 0.6, life = 30, radius = 2.0, dizzy = 2.5, scale = 1.6, maxPerOwner = 2 },
		color = Color3.fromRGB(200, 140, 70),
		desc = "Leave it in the grass. Whoever steps on it gets WHACKED in the face and stumbles around DIZZY for 2.5 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	DiscoBall = {
		tool = "Disco Ball", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- DANCE PARTY: it floats up and spins for 5 s; everyone under it (not you) can't help dancing side to side on the
		-- beat, and nobody can jump while the music's on
		place = { kind = "disco", ahead = 4, life = 5, beat = 0.5, radius = 14, sway = 11, height = 9, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 210, 230),
		desc = "DANCE PARTY! It floats up and spins for 5 s: everyone under it dances side to side on the beat. Near an edge...",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "gust", range = 12 },
	},
	Toaster = {
		tool = "Toaster", kind = "throw", uses = 3, cooldown = 0.7, chargeTime = 0.4, minCharge = 0.5,
		-- POP! three slices of toast at once in a little spread, like a shotgun. One slice is a nudge; all three is a shove
		proj = { speedMin = 60, speedMax = 95, gravity = 60, radius = 0.55, life = 2.5, visual = "Toast", volley = 3, spread = 8,
			knockMin = 14, knockMax = 20, lift = 0.35, onHit = "push", trail = Color3.fromRGB(230, 180, 100), puff = Color3.fromRGB(240, 210, 150) },
		color = Color3.fromRGB(220, 60, 50),
		desc = "POP! 3 slices of toast fly out in a spread. One is a nudge, all 3 at close range is a big shove. 3 pops.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Pow", hit = "Punch", equip = "Equip" },
		bot = { range = 35, min = 4, minCharge = 0.7, maxCharge = 1.0 },
	},
	PaperAirplane = {
		tool = "Paper Airplane", kind = "throw", uses = 2, cooldown = 0.6, chargeTime = 0.5, minCharge = 0.4,
		-- a floaty glider that SNEAKS through everything: Shields, Mirror, Net and bubbles don't stop it, and it flies
		-- right THROUGH people, nudging every one it passes (up to 4)
		proj = { speedMin = 38, speedMax = 62, gravity = 9, radius = 0.6, life = 4, visual = "PaperAirplane", pierce = 4,
			knockMin = 22, knockMax = 30, lift = 0.3, onHit = "paper", trail = Color3.fromRGB(245, 248, 255), puff = Color3.fromRGB(250, 250, 255) },
		color = Color3.fromRGB(240, 244, 255),
		desc = "A sneaky glider: it flies THROUGH people and nudges every one, and Shields, Mirrors and Nets can't stop it. 2 planes.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Whoosh", hit = "Whoosh", equip = "Equip" },
		bot = { range = 70, minCharge = 0.6, maxCharge = 1.0 },
	},
	-- ===== v135 batch N2 =====
	RollingPin = {
		tool = "Rolling Pin", kind = "melee", uses = 5, cooldown = 0.6, range = 7, arcDot = 0.3, knock = 14, lift = 0.05, maxTargets = 1,
		-- BONK and they're ROLLED like dough: they fall flat and roll along the ground the way you hit them for 1.1 s
		-- (low and fast, no air time: great for rolling someone off the side)
		dough = { time = 1.1, speed = 24 },
		color = Color3.fromRGB(200, 150, 90),
		desc = "Bonk! They fall flat and ROLL along the ground like dough for a second. Roll them right off the side. 5 bonks.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Pan", equip = "Equip" },
		bot = { range = 7 },
	},
	Sponge = {
		tool = "Sponge", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 6, soakMax = 3, soakMul = 0.25,
		-- hold it up for 6 s: every hit on you is SOAKED UP (you barely move). After 3 hits (or when time's up) it
		-- SQUEEZES: a splash around you that blasts everyone near, harder for every hit it soaked
		squeezeRadius = 10, squeezeBase = 18, squeezePer = 12,
		color = Color3.fromRGB(250, 220, 60),
		desc = "Soak up hits for 6 s (you barely move). Then SQUEEZE: a splash blasts everyone near, harder for every hit it soaked.",
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "Splat", equip = "Equip" },
		bot = { use = "defend" },
	},
	Pufferfish = {
		tool = "Pufferfish", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- whoever it hits PUFFS UP into a spiky ball: they float up and drift, helpless, for 2 s, and their spikes prick
		-- away anyone who gets close to them. Then they deflate and drop
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.7, life = 3, visual = "Pufferfish",
			onHit = "puff", puffTime = 2.0, rise = 7, drift = 7, prickRadius = 4.5, prickKnock = 30, knockMin = 6, knockMax = 10, lift = 0.1,
			trail = Color3.fromRGB(255, 170, 60), puff = Color3.fromRGB(255, 200, 100) },
		color = Color3.fromRGB(255, 170, 50),
		desc = "Whoever it hits PUFFS UP: they float away helpless for 2 s, and their spikes prick anyone near them. 2 fish.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 60, min = 6, minCharge = 0.55, maxCharge = 1.0 },
	},
	HockeyStick = {
		tool = "Hockey Stick", kind = "throw", uses = 3, cooldown = 0.7, chargeTime = 0.5, minCharge = 0.4,
		-- SLAPSHOT: the puck skims along fast and flat, and every person it hits sends it RICOCHETING to the next
		-- nearest person (up to 3 hits)
		proj = { speedMin = 70, speedMax = 120, gravity = 18, radius = 0.6, life = 2, visual = "Puck",
			onHit = "puck", bounces = 3, bounceRange = 28, knockMin = 24, knockMax = 34, lift = 0.25,
			trail = Color3.fromRGB(60, 60, 70), puff = Color3.fromRGB(200, 220, 240) },
		color = Color3.fromRGB(70, 120, 200),
		desc = "SLAPSHOT! The puck skims fast and flat, and every hit RICOCHETS it to the next nearest person (3 hits). 3 shots.",
		anims = { idle = "SwordIdle", charge = "ThrowCharge", fire = "SwordSlash1", equip = "SwordEquip" },
		sounds = { charge = nil, fire = "BatHit", hit = "Punch", equip = "Equip" },
		bot = { range = 60, min = 5, minCharge = 0.6, maxCharge = 1.0 },
	},
	UFOToy = {
		tool = "UFO", kind = "target", effect = "ufo", uses = 1, cooldown = 1.2, range = 45, coneDeg = 18,
		-- ABDUCTION: a UFO beams them up, then flies off with them the way YOU are facing for 1.6 s, and drops them
		liftTime = 0.7, liftHeight = 7, carryTime = 1.6, carrySpeed = 13,
		color = Color3.fromRGB(150, 230, 120),
		desc = "Beam them up! The UFO lifts them, flies them the way YOU face for 1.6 s, then drops them. Steer them off.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Zap", hit = "Warp", equip = "Equip" },
		bot = { use = "zap", range = 40 },
	},
	-- ===== v137 =====
	ParachutePack = {
		tool = "Parachute", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 20,
		-- strap it on: for 20 s you're INSURED. The moment you get knocked off your pillar, the parachute pops open by
		-- itself, a gust lifts you and you glide back to where you were standing. One save
		color = Color3.fromRGB(255, 140, 50),
		desc = "Strap it on for 20 s: get knocked off and it opens by ITSELF, lifts you and glides you back to your spot. One save.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v138 batch O1 =====
	TennisRacket = {
		tool = "Tennis Racket", kind = "melee", uses = 6, cooldown = 0.55, range = 7, arcDot = 0.25, knock = 24, lift = 0.35, maxTargets = 1,
		consumeOnSwing = false,
		-- a forehand that also PARRIES: any shot flying at you within 8 studs in front is batted straight back the way
		-- you swing (it's yours now). Time it right and send that rocket home
		parry = 8,
		color = Color3.fromRGB(80, 200, 120),
		desc = "Swing to smack people, and any shot flying at you gets batted BACK the way you swing (it's yours now). 6 hits.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Equip" },
		bot = { range = 7 },
	},
	Snail = {
		tool = "Snail", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- the unstoppable snail: it creeps after the nearest enemy (slowly) for 20 s. If it ever reaches them: BOOM
		place = { kind = "snail", ahead = 3, armTime = 0.8, life = 20, speed = 4.5, sight = 60, touch = 2.4,
			blastRadius = 6, blastMax = 56, blastMin = 30, lift = 0.5, scale = 1.45, maxPerOwner = 1 },
		color = Color3.fromRGB(240, 170, 200),
		desc = "Set it down: the snail creeps after the nearest enemy for 20 s. Slow, but if it ever reaches them: BOOM.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Jelly = {
		tool = "Jelly", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a wobbly jelly cushion for 15 s: anyone flying through it (a big hit) is CAUGHT and stops dead. Put it behind
		-- you at your edge and hits can't throw you off
		place = { kind = "jelly", ahead = 2.5, life = 15, radius = 3.4, speedMin = 22, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 90, 120),
		desc = "A wobbly jelly cushion for 15 s: anyone who gets knocked into it is CAUGHT and stops dead. Guard your edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boing", equip = "Equip" },
		bot = { use = "defend" },
	},
	Popsicle = {
		tool = "Popsicle", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3,
		-- REFILL: eat it and every other item you're carrying gets +1 use (and their cooldowns reset). Save it for later
		color = Color3.fromRGB(255, 160, 60),
		desc = "Eat it: every other item you're carrying gets +1 use and is ready right now. Save it for your best item.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "self" },
	},
	Lightbulb = {
		tool = "Lightbulb", kind = "self", uses = 2, cooldown = 0.8, useTime = 0.15, range = 32, flashTime = 2.2,
		-- IDEA! a blinding FLASH: everyone near you who is LOOKING at you is blinded white for 2 s. Behind you? Safe
		color = Color3.fromRGB(255, 240, 150),
		desc = "FLASH! Everyone near you who's LOOKING at you is blinded for 2 s (bots can't aim). Anyone facing away is safe. 2 flashes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v139 batch O2 =====
	BubbleTea = {
		tool = "Bubble Tea", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 8, every = 0.8, sight = 42,
		-- SUGAR RUSH: drink it and for 8 s you automatically spit a boba pearl at the nearest enemy every 0.8 s. Your
		-- hands stay free: keep using your other items at the same time
		proj = { speedMin = 70, speedMax = 70, gravity = 40, radius = 0.5, life = 2.2, visual = "HoneyBlob",
			knockMin = 13, knockMax = 13, lift = 0.3, onHit = "push", trail = Color3.fromRGB(90, 60, 40), puff = Color3.fromRGB(150, 110, 80) },
		color = Color3.fromRGB(200, 160, 120),
		desc = "Drink it: for 8 s you auto-spit a boba pearl at the nearest enemy every 0.8 s, while you use your other items.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "self" },
	},
	SprayCan = {
		tool = "Spray Can", kind = "gust", effect = "sneeze", uses = 2, cooldown = 0.9, range = 13, coneDeg = 32,
		sneezes = 3, sneezeEvery = 0.7, sneezeKnock = 26, sneezeLift = 0.3,
		-- PSSHHT: pepper spray. Everyone in the mist SNEEZES 3 times over the next 2 s, and every ACHOO! jolts them
		-- backward (the way they're facing away from), whatever they were doing
		color = Color3.fromRGB(230, 70, 70),
		desc = "Pepper spray! Everyone in the mist sneezes 3 times, and every ACHOO jolts them backward. 2 sprays.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "gust", range = 11 },
	},
	Trumpet = {
		tool = "Trumpet", kind = "gust", effect = "wave", uses = 2, cooldown = 1.0, range = 30, waveTime = 1.5, knock = 36, lift = 0.4, jumpClear = 2.6,
		-- TOOT! a ring of sound rolls out from you in EVERY direction, 30 studs over 1.5 s, knocking over whoever it
		-- reaches. JUMP over the wave to dodge it
		color = Color3.fromRGB(255, 200, 60),
		desc = "TOOT! A ring of sound rolls out all around you and knocks over whoever it reaches. Jump over it to dodge. 2 toots.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "gust", range = 22 },
	},
	BombBag = {
		tool = "Bomb Bag", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- a LAND MINE: throw it, it lands and sits there (20 s). The first enemy who comes close sets it off: BOOM
		proj = { speedMin = 45, speedMax = 85, gravity = 70, radius = 0.7, life = 3, visual = "BombBag",
			onHit = "mine", mineLife = 20, armTime = 0.8, trigger = 3.5, blastRadius = 7, blastMax = 60, blastMin = 30, lift = 0.55,
			knockMin = 10, knockMax = 10, trail = Color3.fromRGB(110, 80, 60), puff = Color3.fromRGB(150, 120, 100) },
		color = Color3.fromRGB(120, 90, 70),
		desc = "Throw it and it sits there as a LAND MINE for 20 s: the first enemy who comes close sets it off. BOOM. 2 bags.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Boom", equip = "Equip" },
		bot = { range = 45, min = 10, minCharge = 0.5, maxCharge = 0.9 },
	},
	PinballFlipper = {
		tool = "Pinball Flipper", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- set it down facing where you look: for 15 s the flipper FLIPS anyone who walks up to it (sideways, hard) and
		-- swats any shot that comes near straight back at whoever fired it
		place = { kind = "flipper", ahead = 3.5, armTime = 0.5, life = 15, reach = 4.5, knock = 50, lift = 0.45, rearm = 0.8, swat = 6, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(240, 60, 60),
		desc = "Set it down: for 15 s it FLIPS anyone who comes close and swats shots back at whoever fired them.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v141 =====
	MushroomPad = {
		tool = "Bounce Shroom", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a homing bounce pad (15 s): whoever steps on it is BOUNCED in a big arc that lands right on top of the nearest
		-- other person, and the landing STOMPS them away. Jump on it yourself to dive-bomb someone across the gap
		place = { kind = "shroom", ahead = 3.5, armTime = 0.5, life = 15, radius = 1.9, sight = 50, flight = 1.1, stompRadius = 5, stompKnock = 44, rearm = 1.5, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 60, 60),
		desc = "A homing bounce pad: step on it and you're launched onto the nearest other person, and the landing STOMPS them.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v142 batch P1 =====
	Bell = {
		tool = "Karma Bell", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2,
		karmaWindow = 10, karmaKnock = 56, karmaLift = 0.55, fallbackRange = 35, fallbackKnock = 28,
		-- DING! KARMA: whoever knocked YOU last (in the past 10 s) gets a giant ghost bell slammed down on them,
		-- wherever they are. Nobody hit you? It rings for the nearest enemy instead (weaker)
		color = Color3.fromRGB(240, 190, 70),
		desc = "DING! Whoever hit you last (10 s) gets a ghost bell slammed on them, wherever they are. Nobody? It rings the nearest enemy. 2 rings.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	PizzaSlice = {
		tool = "Pizza Slice", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- CHEESE PULL: it splats on someone and a gooey cheese string links them to the nearest OTHER person. The
		-- string yanks them together and BONK, they bounce off each other. Two for one
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.75, life = 3, visual = "PizzaSlice",
			onHit = "cheese", linkRange = 30, pullTime = 0.8, pullSpeed = 34, bonk = 46, bonkLift = 0.5,
			knockMin = 22, knockMax = 28, lift = 0.3, trail = Color3.fromRGB(255, 210, 90), puff = Color3.fromRGB(255, 220, 120) },
		color = Color3.fromRGB(255, 190, 70),
		desc = "Splat! Cheese strings them to the nearest OTHER person: they're yanked together and BONK each other away. 2 slices.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	WaterGun = {
		tool = "Water Gun", kind = "gust", effect = "hose", uses = 1, cooldown = 1.0, duration = 3, tick = 0.15, range = 28,
		beam = 2.2, knockStart = 6, knockStep = 3.5, knockMax = 32, lift = 0.06, wetTime = 4, wetSpeed = 0.85,
		-- SQUIRT: a 3 s stream that follows where you turn. It hits the first person in its way, and the longer
		-- you keep it on them, the harder it pushes (and they're soaked: combo with Freeze Ray / Thunder Drum)
		color = Color3.fromRGB(70, 150, 255),
		desc = "A 3 s water stream: keep it on someone and the push builds and builds. Soaks them too (combo item).",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Splat", equip = "Equip" },
		bot = { use = "gust", range = 20 },
	},
	FeatherDuster = {
		tool = "Feather Duster", kind = "melee", uses = 5, cooldown = 0.55, range = 8, arcDot = -0.25, knock = 30, lift = 0.15, maxTargets = 6,
		-- SWISH: a huge sweep that dusts EVERYONE in front of you sideways, all the same way (each swing
		-- alternates left / right). Line them up along the edge and sweep them off
		sweep = true,
		color = Color3.fromRGB(255, 140, 200),
		desc = "A huge SWISH that sweeps everyone in front of you SIDEWAYS, all the same way (alternates). Dust them off the edge. 5 swishes.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Flap", equip = "Equip" },
		bot = { range = 7 },
	},
	TreasureChest = {
		tool = "Treasure Chest", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- MIMIC! it sits there sparkling like loot (25 s). The first enemy who walks up gets CHOMPED: stuck in its
		-- jaws for 1.4 s, then spat out hard the way the chest faces. Aim it at the edge
		place = { kind = "mimic", ahead = 3.5, armTime = 0.8, life = 25, trigger = 3.2, hold = 1.4, spit = 64, spitLift = 0.7, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 140, 60),
		desc = "A MIMIC: it looks like loot. The first enemy who walks up gets CHOMPED, then spat out the way it faces. Aim it at the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "TrapSnap", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v143 batch P2 =====
	Snowman = {
		tool = "Snowman", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- FROSTBITE: set it down and for 10 s it breathes a freezing aura. The longer an enemy stands near it, the
		-- slower they get, and after 2.5 s in the cold they FREEZE SOLID (the next hit shatters them, x1.5)
		place = { kind = "frost", ahead = 3, life = 10, radius = 12, freezeAt = 2.5, freezeTime = 1.6, shatter = 1.5, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 245, 255),
		desc = "A frosty snowman (10 s): stand near it and you get slower and slower, and after 2.5 s you FREEZE SOLID.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "defend" },
	},
	Frisbee = {
		tool = "Frisbee", kind = "throw", uses = 2, cooldown = 0.7, chargeTime = 0.4, minCharge = 0.3,
		-- a long floaty glide. HIT someone and the frisbee flies straight back to you: you KEEP the throw. Miss and
		-- it's gone. Keep a hit streak going forever
		proj = { speedMin = 70, speedMax = 110, gravity = 16, radius = 0.85, life = 2.6, visual = "Frisbee", visualRot = Vector3.new(0, 0, 0),
			onHit = "frisbee", knockMin = 24, knockMax = 34, lift = 0.35, trail = Color3.fromRGB(255, 140, 40), puff = Color3.fromRGB(255, 190, 110) },
		color = Color3.fromRGB(255, 130, 40),
		desc = "A long floaty throw. HIT someone and it comes right back to you (you keep the throw). Miss and it's gone. 2 discs.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 55, min = 6, minCharge = 0.5, maxCharge = 1 },
	},
	SlimeBlob = {
		tool = "Slime", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- SPLORP: the slime jumps onto their head and makes them HOP like a slime for 4 s: a boing every 0.6 s in a
		-- random direction, whatever they try to do. Near an edge? Uh oh
		proj = { speedMin = 45, speedMax = 85, gravity = 65, radius = 0.75, life = 3, visual = "SlimeBlob",
			onHit = "slime", slimeTime = 4, hopEvery = 0.6, hopUp = 30, hopSide = 10,
			knockMin = 8, knockMax = 8, lift = 0.2, trail = Color3.fromRGB(120, 230, 90), puff = Color3.fromRGB(150, 255, 120) },
		color = Color3.fromRGB(120, 230, 90),
		desc = "Splorp! The slime rides their head and makes them HOP around randomly for 4 s, whatever they do. 2 slimes.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	RainCloud = {
		tool = "Rain Cloud", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- a grumpy little storm: it floats after the nearest enemy for 8 s (slower than walking), raining on whoever
		-- is under it (soaked, slowed, no jumping). At the end: ZAP, lightning on whoever is under it
		place = { kind = "rain", ahead = 2, life = 8, height = 6, speed = 11, sight = 60, radius = 3.6, slow = 0.65, zapKnock = 48, zapLift = 0.6, scale = 3.2, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 160, 180),
		desc = "A storm cloud chases the nearest enemy for 8 s and rains on them (soaked, slow, no jumping). Then ZAP!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Thunder", equip = "Equip" },
		bot = { use = "self" },
	},
	Cupcake = {
		tool = "Cupcake", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 5, grabRadius = 3.6, maxStuck = 3, fling = 44, flingLift = 0.5,
		-- STICKY FROSTING: eat it and for 5 s anyone you bump into gets STUCK to you and dragged wherever you go.
		-- When it wears off, they all fly off. Walk them to the edge
		color = Color3.fromRGB(255, 150, 200),
		desc = "Eat it: for 5 s anyone you bump into is STUCK to you and dragged along. Then they all fly off. Walk them to the edge.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v144 batch Q1 =====
	HairDryer = {
		tool = "Hair Dryer", kind = "gust", effect = "dryer", uses = 2, cooldown = 1.0, duration = 2.5, tick = 0.1, range = 18, beam = 2.6,
		hover = 6, drift = 9,
		-- WHOOOSH: hot air that LIFTS the first person in front of you off their feet and floats them along while you
		-- keep it on them. Float them out over the void... and let go
		color = Color3.fromRGB(255, 140, 190),
		desc = "Hot air LIFTS the person in front of you and floats them along while you keep it on them. Float them over the void, then let go. 2 blasts.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 14 },
	},
	KettleBell = {
		tool = "Kettlebell", kind = "throw", uses = 2, cooldown = 0.9, chargeTime = 0.5, minCharge = 0.4,
		-- BALL AND CHAIN: it clamps onto whoever it hits. For 5 s they drag it around: slow, no jumping, and far too
		-- heavy to fly (no Jetpack, Balloons, Kite, Carpet, Pogo, Grapple, Pearl...). Grounded
		proj = { speedMin = 40, speedMax = 75, gravity = 80, radius = 0.8, life = 3, visual = "KettleBell",
			onHit = "chain", chainTime = 5, chainSlow = 0.5,
			knockMin = 14, knockMax = 20, lift = 0.15, trail = Color3.fromRGB(70, 70, 80), puff = Color3.fromRGB(120, 120, 130) },
		color = Color3.fromRGB(60, 60, 70),
		desc = "Ball and chain! For 5 s they drag it: slow, no jumping, and too heavy for Jetpacks, Balloons, Kites and other flying items. 2 bells.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pan", equip = "Equip" },
		bot = { range = 40, min = 6, minCharge = 0.6, maxCharge = 1 },
	},
	RollerSkate = {
		tool = "Roller Skates", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.25, duration = 8, speedMult = 1.55, ramMin = 18, ramMul = 1.7, ramMax = 52,
		-- strap them on for 8 s: you're FAST, and anyone you skate into gets RAMMED. The faster you're going, the
		-- harder they fly
		color = Color3.fromRGB(230, 50, 60),
		desc = "Skate for 8 s: you're FAST, and anyone you skate into gets RAMMED. The faster you go, the harder they fly.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Equip", equip = "Equip" },
		bot = { use = "self" },
	},
	FlySwatter = {
		tool = "Fly Swatter", kind = "melee", uses = 5, cooldown = 0.5, range = 7.5, arcDot = 0.2, knock = 14, lift = 0.0, maxTargets = 1,
		-- SWAT! anti-air: anyone in the AIR (jumping, flying, floating) gets SPIKED straight down like a fly. On the
		-- ground they're SQUASHED flat and stunned for 1 s
		swat = { spikeDown = 75, spikeFwd = 26, squash = 1.0 },
		color = Color3.fromRGB(80, 200, 90),
		desc = "SWAT! Anyone in the air gets SPIKED straight down. On the ground they're SQUASHED flat for a second. 5 swats.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Pan", equip = "Equip" },
		bot = { range = 7 },
	},
	BirthdayCake = {
		tool = "Birthday Cake", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 7, flames = 5, orbit = 4.2, spin = 3.2, hitR = 1.8, knock = 34, lift = 0.4,
		-- MAKE A WISH: 5 candle flames spin around you for 7 s. Anyone who runs into the ring gets burned away, so
		-- they have to time the gaps to reach you
		color = Color3.fromRGB(255, 170, 200),
		desc = "Make a wish: 5 candle flames circle you for 7 s. Anyone who touches one gets burned away. Time the gaps!",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Fire", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v145 batch Q2 =====
	Sunflower = {
		tool = "Sunflower", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- YOUR SPOT IN THE SUN: plant it for 15 s. While you stand near it, it beams sunshine on you: your hits knock
		-- 1.35x as far and hits on you only 0.7x. Pick a spot and hold it
		place = { kind = "sun", ahead = 2.5, life = 15, radius = 9, dealt = 1.35, taken = 0.7, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 210, 50),
		desc = "Plant it (15 s): standing near it, your hits knock 1.35x as far and hits on you only 0.7x. Hold your spot in the sun.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "defend" },
	},
	Pillow = {
		tool = "Pillow", kind = "melee", uses = 4, cooldown = 0.6, range = 7, arcDot = 0.3, knock = 14, lift = 0.2, maxTargets = 1,
		-- WHUMP: a soft bonk that makes them DROWSY: they yawn, and 1.2 s later fall ASLEEP on the floor for 2 s. Hit a
		-- sleeper and they wake up flying (x1.5)
		sleep = { delay = 1.2, time = 2.0, wake = 1.5 },
		color = Color3.fromRGB(240, 240, 255),
		desc = "Whump! They get drowsy, then fall ASLEEP for 2 s. Hit a sleeper and they wake up flying (x1.5). 4 whumps.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Flap", equip = "Equip" },
		bot = { range = 7 },
	},
	AlarmClock = {
		tool = "Alarm Clock", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- WAKE-UP CALL: it clings to them for 6 s. Every time they use an item, RRRING! it goes off and jolts them
		-- away. Use an item... or don't
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.7, life = 3, visual = "AlarmClock",
			onHit = "alarm", alarmTime = 6, joltKnock = 34, joltLift = 0.45,
			knockMin = 10, knockMax = 14, lift = 0.2, trail = Color3.fromRGB(230, 60, 60), puff = Color3.fromRGB(255, 120, 120) },
		color = Color3.fromRGB(230, 60, 60),
		desc = "It clings to them for 6 s: every time they use an item, RRRING, it jolts them away. 2 clocks.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pan", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	CrystalBall = {
		tool = "Crystal Ball", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 10, blink = 5,
		-- FORESIGHT: for 10 s you see the next hit coming. The first knock on you is DODGED: you blink sideways out of
		-- the way (onto solid ground) and it misses
		color = Color3.fromRGB(170, 90, 255),
		desc = "Foresight (10 s): the next hit on you is DODGED, you blink sideways out of the way and it misses.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "defend" },
	},
	SpinningTop = {
		tool = "Spinning Top", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WHIRLPOOL: set it spinning and everyone within 10 is swept round and round it for 3.5 s... then FLUNG off
		-- in every direction
		place = { kind = "top", ahead = 4, life = 3.5, radius = 10, orbit = 5, swirl = 20, fling = 52, flingLift = 0.45, scale = 3.0, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 80, 80),
		desc = "Spin it: everyone within 10 is swept round and round it for 3.5 s, then FLUNG off in every direction.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Wind", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v147 batch R1 =====
	Cymbals = {
		tool = "Cymbals", kind = "gust", effect = "crash", uses = 2, cooldown = 1.0, range = 10, knock = 24, lift = 0.3, rattleTime = 6,
		-- CRASH! everyone around you staggers back and is RATTLED for 6 s: every item they use takes twice as long to
		-- recharge
		color = Color3.fromRGB(240, 200, 70),
		desc = "CRASH! Everyone near you staggers back and is RATTLED for 6 s: their items recharge twice as slowly. 2 crashes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pan", equip = "Equip" },
		bot = { use = "gust", range = 9 },
	},
	MagicWand = {
		tool = "Magic Wand", kind = "target", effect = "hex", uses = 2, cooldown = 1.2, range = 45, coneDeg = 12, duration = 5,
		-- BACKFIRE HEX: point and zap. For 5 s every hit THEY land bounces back on themselves instead. Watch them
		-- knock themselves silly
		color = Color3.fromRGB(180, 110, 255),
		desc = "Hex someone for 5 s: every hit THEY land backfires and knocks THEM instead. 2 hexes.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "zap", range = 40 },
	},
	Lollipop = {
		tool = "Hypno Pop", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, range = 25, duration = 3, lookDot = 0.5,
		-- HYPNO-SPIN: spin the swirl. Everyone near you who's LOOKING at you is hypnotized for 3 s: they copy every
		-- step you take. Walk toward the edge... and they walk off theirs
		color = Color3.fromRGB(255, 120, 200),
		desc = "Spin the swirl: everyone looking at you is hypnotized for 3 s and copies every step you take. Lead them off the edge. 2 spins.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	PiggyBank = {
		tool = "Piggy Bank", kind = "melee", uses = 3, cooldown = 0.6, range = 7, arcDot = 0.3, knock = 24, lift = 0.35, maxTargets = 1,
		-- SAVINGS: the longer you wait between swings, the harder it hits: +18% for every second saved up, up to
		-- x2.5. Be patient... then SMASH
		saveup = { per = 0.18, max = 2.5 },
		color = Color3.fromRGB(255, 160, 190),
		desc = "The longer you wait between swings, the harder it hits (+18% per second, up to x2.5). Save up, then SMASH. 3 swings.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "Pow", equip = "Equip" },
		bot = { range = 7 },
	},
	ChessKnight = {
		tool = "Chess Knight", kind = "self", uses = 3, cooldown = 0.8, useTime = 0.1, fwd = 9, side = 4.5, hopTime = 0.55, hopHeight = 5,
		stompRadius = 4.5, stompKnock = 46, stompLift = 0.5,
		-- KNIGHT MOVE: hop in an L, 2 forward and 1 to the side (toward the nearest enemy), and land with a STOMP
		color = Color3.fromRGB(240, 240, 235),
		desc = "Hop in an L like a chess knight (2 forward, 1 to the side, toward the nearest enemy) and land with a STOMP. 3 hops.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boing", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v148 batch R2 =====
	TopHat = {
		tool = "Top Hat", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 2.5, popRadius = 7, popKnock = 42, popLift = 0.5,
		-- NOW YOU SEE ME: you vanish into the hat for 2.5 s: nothing can touch you. Then TA-DA! you pop out in a
		-- burst of magic that blasts everyone around the hat
		color = Color3.fromRGB(60, 50, 70),
		desc = "Vanish into the hat for 2.5 s (nothing can touch you), then TA-DA! Pop out in a burst that blasts everyone near.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "defend" },
	},
	TrafficCone = {
		tool = "Traffic Cones", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CAUTION: two cones with caution tape stretched between them (20 s). Any enemy who runs into the tape TRIPS
		-- and tumbles along the ground the way they were going. Tape off your edge
		place = { kind = "tape", ahead = 3.5, armTime = 0.6, life = 20, width = 7, tripTime = 0.9, tripSpeed = 22, rearm = 2, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 120, 30),
		desc = "Two cones with caution tape between them (20 s): anyone who runs into the tape TRIPS and tumbles the way they were going.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	Spyglass = {
		tool = "Spyglass", kind = "target", effect = "mark", uses = 2, cooldown = 1.0, range = 140, coneDeg = 7, duration = 8, mult = 1.4,
		-- LAND HO! spot someone from ANY distance across the map: they glow for everyone for 8 s, and every hit on
		-- them (from anyone) knocks them 1.4x as far
		color = Color3.fromRGB(190, 140, 60),
		desc = "Spot someone from across the map: they glow for everyone for 8 s and every hit on them knocks 1.4x as far. 2 spots.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "zap", range = 100 },
	},
	Vacuum = {
		tool = "Vacuum", kind = "gust", effect = "vac", uses = 1, cooldown = 1.0, duration = 2.2, range = 20, coneDeg = 40, tick = 0.15,
		blastBase = 20, blastPer = 8, blastMax = 64, blastRange = 13,
		-- CLEAN-UP: 2 s of suction that hoovers up enemy TRAPS and gadgets in front of you (mines, cactus, chests,
		-- snails, jellies...) and any shots flying at you. Then it spits all that junk out in one blast
		color = Color3.fromRGB(230, 60, 60),
		desc = "Hoover up enemy traps and gadgets in front of you (and shots flying at you), then spit the junk out in one big blast.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 14 },
	},
	LavaLamp = {
		tool = "Lava Lamp", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- GROOVY ERUPTION: set it down and for 4.5 s it lobs glowing lava blobs all around (aimed at enemies nearby).
		-- Each splat knocks away whoever it lands on. Keep moving!
		place = { kind = "lava", ahead = 3, life = 4.5, radius = 14, every = 0.35, flight = 0.65, blastRadius = 3.2, blastMax = 36, blastMin = 22, lift = 0.5, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 110, 40),
		desc = "For 4.5 s it lobs lava blobs all around, aimed at nearby enemies. Each splat knocks away whoever it lands on.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	BowlingPin = {
		tool = "Bowling Pin", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- STRIKE! set the pin down (20 s). The first enemy who bumps it TOPPLES like a pin, falling onto everyone next
		-- to them, who topple too, and so on: a domino chain
		place = { kind = "pin", ahead = 3, armTime = 0.6, life = 20, radius = 2.0, chain = 4.5, maxChain = 6, rollTime = 0.9, rollSpeed = 18, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(245, 245, 245),
		desc = "Set it down: the first enemy who bumps it TOPPLES, falling onto everyone next to them: a domino chain. STRIKE!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v149 batch S1 (lead #12) =====
	ToyRobot = {
		tool = "Toy Robot", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WIND-UP BULLDOZER: wind it up and it marches dead straight the way you face for 8 s. Anyone in its way is
		-- shoved along in front of it, step by step, and it does NOT stop at the edge
		place = { kind = "robot", ahead = 2.5, armTime = 0.5, life = 8, speed = 7, push = 9.5, reach = 2.8, width = 1.9, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 170, 190),
		desc = "Wind it up: it marches straight ahead for 8 s and BULLDOZES anyone in its way along with it. It doesn't stop at the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Shovel = {
		tool = "Shovel", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, digTime = 1.0, sight = 45, fallback = 12,
		eruptKnock = 30, eruptLift = 2.0, splashRadius = 5, splashKnock = 26, splashLift = 0.9,
		-- BURROW: dig down and tunnel underground (untouchable) to the nearest enemy, then ERUPT right under their feet
		-- and launch them sky-high. A dirt mound shows where you're heading
		color = Color3.fromRGB(200, 60, 50),
		desc = "Dig down and tunnel under the nearest enemy (untouchable while underground), then ERUPT under their feet and launch them. 2 digs.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Saxophone = {
		tool = "Saxophone", kind = "target", effect = "earworm", uses = 2, cooldown = 1.2, range = 45, coneDeg = 14,
		duration = 4, spread = 8, every = 0.6, maxInfected = 6, slow = 0.75, knockBase = 24, knockPer = 6, knockMax = 54, lift = 0.45,
		-- EARWORM: a catchy riff gets stuck in their head. It's CONTAGIOUS: anyone who comes within 8 of them catches
		-- it too. When it wears off, BWAMP: everyone who had it is knocked away, harder the more people caught it
		color = Color3.fromRGB(240, 190, 60),
		desc = "Play a riff that gets stuck in their head. It's CONTAGIOUS: anyone near them catches it. When it ends, BWAMP: harder for every person who caught it. 2 riffs.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "zap", range = 40 },
	},
	GlowStick = {
		tool = "Glow Stick", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 6, every = 0.12, trailLife = 2.6,
		touch = 1.4, zapKnock = 34, zapLift = 0.4, rearm = 0.8, speedMult = 1.15,
		-- LIGHT TRAIL: crack it and for 6 s you leave a glowing neon wall behind you. Anyone who touches the trail is
		-- ZAPPED away. Cut them off like a light-cycle
		color = Color3.fromRGB(255, 70, 200),
		desc = "Crack it: for 6 s you leave a glowing light trail behind you. Anyone who touches it gets ZAPPED away. Cut them off!",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Zap", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	HotDog = {
		tool = "Hot Dog", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- MUSTARD CONVEYOR: squirt a long mustard stripe ahead of you. For 10 s it's a CONVEYOR BELT: any enemy standing
		-- on it is carried along to the far end (and off it). Point it at the edge
		place = { kind = "belt", ahead = 1.5, length = 18, seg = 3, width = 3.2, life = 10, speed = 21, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 200, 40),
		desc = "Squirt a mustard stripe ahead of you: for 10 s it's a CONVEYOR BELT that carries enemies to the far end. Aim it at the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Splat", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v150 batch S2 (lead #12) =====
	Bucket = {
		tool = "Bucket", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- BUCKET HEAD: it lands over their head for 5 s. They can barely see (just a peephole), and every item they aim
		-- goes off in a random direction
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.8, life = 3, visual = "Bucket",
			onHit = "bucket", bucketTime = 5, wild = 75,
			knockMin = 10, knockMax = 16, lift = 0.25, trail = Color3.fromRGB(60, 140, 230), puff = Color3.fromRGB(240, 210, 140) },
		color = Color3.fromRGB(60, 140, 230),
		desc = "It lands over their head for 5 s: they can barely see, and everything they aim goes off in a random direction. 2 buckets.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pan", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	TeddyBear = {
		tool = "Teddy Bear", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SUBSTITUTE: sit your teddy down somewhere safe (15 s). The next time someone knocks you, you swap places with
		-- the teddy: IT goes flying and you pop up where it was sitting
		place = { kind = "teddy", ahead = 3, life = 15, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(170, 110, 70),
		desc = "Sit your teddy down somewhere safe (15 s). The next hit on you, the TEDDY goes flying instead and you pop up where it was.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Warp", equip = "Equip" },
		bot = { use = "defend" },
	},
	FoamFinger = {
		tool = "Foam Finger", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 10, perHit = 0.2, maxHype = 5,
		-- GO TEAM! the crowd is on your side for 10 s: every hit you land (with ANY item) pumps them up, and each cheer
		-- makes your hits knock 20% further, up to 2x. Keep the combo going
		color = Color3.fromRGB(40, 110, 230),
		desc = "GO TEAM! For 10 s every hit you land (any item) pumps up the crowd: +20% knockback per hit, up to 2x.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	Accordion = {
		tool = "Accordion", kind = "self", uses = 3, cooldown = 0.8, useTime = 0.15, sideMin = 0.8, sideMax = 7.5, depth = 3.6, knock = 46, lift = 0.5,
		-- SQUEEZE BOX: the bellows CLAP shut on whoever is beside you, left AND right, and squeeze them out forward.
		-- Anyone flanking you gets it; the person in front doesn't
		color = Color3.fromRGB(220, 50, 60),
		desc = "SQUEEZE! The bellows clap shut on anyone at your SIDES (left and right) and squeeze them out forward. 3 squeezes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	WateringCan = {
		tool = "Watering Can", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, height = 14, growTime = 0.6, life = 8, size = 6,
		flingRadius = 4.5, flingKnock = 40, flingLift = 0.6,
		-- BEANSTALK: water your feet and a giant beanstalk shoots up under you, carrying you 14 studs up onto a leafy
		-- platform for 8 s. Anyone standing next to you is flung off when it sprouts
		color = Color3.fromRGB(70, 170, 80),
		desc = "Water your feet: a beanstalk shoots you 14 studs up onto a leafy platform for 8 s, flinging off anyone next to you.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Splat", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v151 batch T1 (lead #12) =====
	FireExtinguisher = {
		tool = "Fire Extinguisher", kind = "gust", effect = "foam", uses = 1, cooldown = 1.0, duration = 2.5, tick = 0.1,
		range = 13, coneDeg = 32, push = 16, pushLift = 0.15, thrust = 26, glide = -3,
		-- WHOOSH: 2.5 s of foam. The spray shoves everyone in front of you, and the kick pushes YOU backward the whole
		-- time like a rocket: turn around and ride it across a gap
		color = Color3.fromRGB(220, 40, 40),
		desc = "2.5 s of foam: it shoves everyone in front, and the kick pushes YOU backward like a rocket. Turn around and ride it across a gap.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 11 },
	},
	Guitar = {
		tool = "Guitar", kind = "self", uses = 3, cooldown = 1.0, useTime = 0.2, length = 16, width = 1.9, speed = 40, knock = 44, lift = 0.7,
		-- POWER CHORD: SMASH the guitar into the ground and a shockwave rips along the floor in a straight line ahead,
		-- launching everyone on that line. Line them up
		color = Color3.fromRGB(230, 70, 40),
		desc = "SMASH it down: a shockwave rips along the ground in a straight line ahead and launches everyone on it. 3 smashes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boom", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Wrench = {
		tool = "Wrench", kind = "self", uses = 2, cooldown = 0.8, useTime = 0.15, radius = 14, bonkRange = 6.5, bonkKnock = 30, bonkLift = 0.4,
		-- REWIRE: BONK whoever is in front of you, and every enemy gadget within 14 (mines, cactus, robots, chests,
		-- snails, cones...) is re-wired to work for YOU now
		color = Color3.fromRGB(70, 120, 220),
		desc = "BONK whoever is in front, and RE-WIRE every enemy gadget near you (mines, cactus, robots, chests...) to work for YOU. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pan", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	Donut = {
		tool = "Donut", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- RING TOSS: it lands round their neck (6 s). The NEXT item they try to use, the donut eats it: wasted
		proj = { speedMin = 50, speedMax = 90, gravity = 60, radius = 0.75, life = 3, visual = "Donut",
			onHit = "donut", donutTime = 6,
			knockMin = 10, knockMax = 16, lift = 0.25, trail = Color3.fromRGB(255, 150, 200), puff = Color3.fromRGB(255, 190, 220) },
		color = Color3.fromRGB(255, 140, 190),
		desc = "Ring toss! It lands round their neck: the NEXT item they try to use, the donut eats it (wasted). 2 donuts.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	Skateboard = {
		tool = "Skateboard", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- RUNAWAY BOARD: leave it lying around (20 s). The first enemy who steps on it rides it away at top speed,
		-- straight ahead, whether they like it or not
		place = { kind = "board", ahead = 3, armTime = 0.6, life = 20, radius = 1.7, rideTime = 1.8, speed = 34, scale = 1.7, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 90, 60),
		desc = "Leave it lying around: the first enemy who steps on it RIDES it away at top speed, straight ahead. Point it at the edge.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "defend" },
	},
	-- ===== v152 batch T2 (lead #12) =====
	Pumpkin = {
		tool = "Pumpkin", kind = "target", effect = "prey", uses = 2, cooldown = 1.0, range = 45, coneDeg = 12, duration = 6, mult = 1.6,
		-- JACK-O'-HEAD: a glowing pumpkin pops over their head for 6 s. They're YOUR prey now: hits from anyone else do
		-- nothing to them, but every hit from YOU knocks them 1.6x as far
		color = Color3.fromRGB(255, 140, 30),
		desc = "Pop a pumpkin over their head for 6 s: they're YOUR prey. Nobody else can knock them, but your hits knock them 1.6x as far. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "zap", range = 35 },
	},
	Fishbowl = {
		tool = "Fishbowl", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- GOLDFISH MEMORY: SPLOOSH, they forget everything. For 3 s they can't use items, and their whole hotbar gets
		-- SHUFFLED (and whatever they held is put away)
		proj = { speedMin = 50, speedMax = 88, gravity = 60, radius = 0.8, life = 3, visual = "Fishbowl",
			onHit = "forget", forgetTime = 3,
			knockMin = 12, knockMax = 18, lift = 0.25, trail = Color3.fromRGB(120, 200, 255), puff = Color3.fromRGB(160, 220, 255) },
		color = Color3.fromRGB(120, 200, 255),
		desc = "SPLOOSH: goldfish memory. For 3 s they can't use items, and their whole hotbar gets SHUFFLED. 2 bowls.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	GolfClub = {
		tool = "Golf Club", kind = "throw", uses = 3, cooldown = 0.9, chargeTime = 0.9, minCharge = 0.3,
		-- LONG DRIVE: hold to wind up, release to DRIVE a golf ball. The farther it flies before it hits someone, the
		-- harder it hits: a close tap is weak, a long drive across the map is a HOLE IN ONE
		proj = { speedMin = 90, speedMax = 210, gravity = 35, radius = 0.5, life = 3.2, visual = "GolfBall",
			onHit = "golf", perStud = 0.75, knockMin = 14, knockMax = 72, lift = 0.4, trail = Color3.fromRGB(255, 255, 255), puff = Color3.fromRGB(230, 255, 230) },
		color = Color3.fromRGB(240, 240, 240),
		desc = "Hold and release to DRIVE a golf ball: the farther it flies before it hits, the harder it hits. Long drive = HOLE IN ONE. 3 balls.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "BatHit", hit = "Pow", equip = "Equip" },
		bot = { range = 90, min = 10, minCharge = 0.6, maxCharge = 1.0 },
	},
	PaintRoller = {
		tool = "Paint Roller", kind = "melee", uses = 4, cooldown = 0.6, range = 7, arcDot = 0.3, knock = 16, lift = 0.1, maxTargets = 1,
		flatten = { time = 4, mult = 1.7, slow = 0.8 },
		-- FLATTEN: roll right over them: they're painted FLAT as a pancake for 4 s, slow, and so light that every hit
		-- on them sends them 1.7x as far
		color = Color3.fromRGB(255, 120, 190),
		desc = "Roll right over them: painted FLAT for 4 s, slow, and so light every hit sends them 1.7x as far. 4 rolls.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "SwordSwing", hit = "Splat", equip = "Equip" },
		bot = { range = 7 },
	},
	Mailbox = {
		tool = "Mailbox", kind = "target", effect = "mail", uses = 2, cooldown = 1.0, range = 45, coneDeg = 12, back = 4, boxTime = 0.8,
		-- RETURN TO SENDER: they're packed in a box and shipped back to wherever they were 4 s ago. Undo their
		-- escape, their jump, their teleport...
		color = Color3.fromRGB(70, 110, 200),
		desc = "Return to sender: they're boxed up and shipped back to wherever they were 4 s ago. Undo their escape. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "zap", range = 35 },
	},
	-- ===== v154 batch U1 (lead #12) =====
	CoffeeMug = {
		tool = "Coffee Mug", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.6, duration = 8, mult = 0.5,
		-- ESPRESSO: 8 s of caffeine: every item you use recharges TWICE as fast. Chain your items together
		color = Color3.fromRGB(140, 90, 60),
		desc = "ESPRESSO: for 8 s every item you use recharges twice as fast. Chain them!",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "self" },
	},
	ButterflyNet = {
		tool = "Butterfly Net", kind = "self", uses = 2, cooldown = 0.8, useTime = 0.12, range = 8, coneDot = 0.35,
		-- POWER-UP SNATCHER: swipe the net at whoever is in front of you and STEAL whatever power-up they have going
		-- (shield, golden apple, crystal ball, sunflower, glow trail, foam finger...). It's yours now
		color = Color3.fromRGB(90, 200, 120),
		desc = "Swipe it at someone and STEAL their power-up (shield, golden apple, crystal ball, foam finger...). It's yours now. 2 swipes.",
		anims = { idle = "SwordIdle", use = "SwordSlash1", equip = "SwordEquip" },
		sounds = { use = "Whoosh", hit = "Pickup", equip = "Equip" },
		bot = { use = "self" },
	},
	Seashell = {
		tool = "Seashell", kind = "gust", effect = "tsunami", uses = 1, cooldown = 1.0, width = 10, length = 20, speed = 22, carry = 26,
		-- TSUNAMI: blow the conch and a big wave rolls out in front of you. Everyone it reaches is swept up and SURFED
		-- along with it to the end
		color = Color3.fromRGB(255, 170, 190),
		desc = "Blow the conch: a big wave rolls out in front of you and SURFS everyone it reaches along with it.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 16 },
	},
	Pickaxe = {
		tool = "Pickaxe", kind = "melee", uses = 5, cooldown = 0.65, range = 7.5, arcDot = 0.3, knock = 26, lift = 0.35, maxTargets = 1,
		gold = { chance = 0.3, mult = 2.6 },
		-- GOLD RUSH: a sturdy chop... and every swing has a 30% chance to STRIKE GOLD: a sparkling critical hit that
		-- knocks 2.6x as far
		color = Color3.fromRGB(150, 150, 160),
		desc = "A sturdy chop, and every hit has a 30% chance to STRIKE GOLD: a critical hit that knocks 2.6x as far. 5 chops.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "SwordSwing", hit = "Pan", equip = "Equip" },
		bot = { range = 7 },
	},
	Tambourine = {
		tool = "Tambourine", kind = "self", uses = 2, cooldown = 0.8, useTime = 0.1, hops = 4, hopLen = 6, hopTime = 0.28, radius = 2.8, knock = 30, lift = 0.6,
		-- SKIP IT: skim the tambourine along the ground like a stone on water. It skips 4 times, JINGLE, and bonks
		-- whoever is where it lands
		color = Color3.fromRGB(240, 190, 80),
		desc = "Skim it along the ground like a stone: it skips 4 times, JINGLE, bonking whoever is where it lands. 2 throws.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v155 batch U2 (lead #13) =====
	Crab = {
		tool = "Crab", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CRAB WALK: set the crab down and it scuttles sideways back and forth for 14 s. Anyone it PINCHES gets nipped
		-- sideways and is stuck crab-walking for 4 s: they can only walk SIDEWAYS (no forward, no back)
		place = { kind = "crab", ahead = 3, armTime = 0.5, life = 14, span = 7, speed = 6, radius = 2.1, knock = 22, lift = 0.3, crabTime = 4, scale = 2.1, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 60, 60),
		desc = "Set it down: it scuttles sideways back and forth, and anyone it PINCHES can only walk SIDEWAYS for 4 s. Crab walk!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "TrapSnap", equip = "Equip" },
		bot = { use = "defend" },
	},
	Battery = {
		tool = "Battery", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 10, base = 14, perStud = 0.9, maxKnock = 72, touch = 3.6, lift = 0.45, minStuds = 3,
		-- STATIC: for 10 s every stud you RUN charges you up (the sparks grow). Touch someone to discharge it all in one
		-- ZAP: the farther you ran, the harder they fly. Run laps, then tag them
		color = Color3.fromRGB(255, 214, 40),
		desc = "STATIC: for 10 s every stud you run charges you up. Touch someone to discharge it all: the farther you ran, the harder they fly.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	Sandwich = {
		tool = "Sandwich", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.6, duration = 15, layers = 4, absorb = 0.35,
		-- CLUB SANDWICH: eat it and 4 layers stack up over you (bread, ham, cheese, lettuce) for 15 s. Every hit on you
		-- knocks a layer flying instead, and only 35% of the hit gets through. Four hits of armour
		color = Color3.fromRGB(230, 170, 90),
		desc = "Eat it: 4 sandwich layers stack over you for 15 s. Each hit on you knocks a layer off instead, and only 35% of it gets through.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	SatelliteDish = {
		tool = "Satellite Dish", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- UPLINK: set the dish up (14 s). While it stands, every shot YOU fire (arrows, snowballs, pies, anything you
		-- throw) gets a satellite lock: a moment after it leaves your hand it CURVES onto the nearest enemy ahead
		place = { kind = "dish", ahead = 2.5, armTime = 0.4, life = 14, scale = 2.4, lockRange = 80, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 215, 235),
		desc = "Set up the dish: for 14 s every shot you fire gets a satellite lock and CURVES onto the nearest enemy ahead.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Zap", equip = "Equip" },
		bot = { use = "defend" },
	},
	CuckooClock = {
		tool = "Cuckoo Clock", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 6, mult = 1.25, maxKnock = 120,
		-- ON THE HOUR: wind it up. For 6 s your hits don't land yet: each one is BOOKED on a little clock over their head.
		-- CUCKOO! When the bird pops out, every booked hit lands at once, x1.25
		color = Color3.fromRGB(196, 128, 68),
		desc = "Wind it up: for 6 s your hits don't land, they're BOOKED. Then CUCKOO! Every booked hit lands at once, x1.25.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v156 batch V1 (lead #13) =====
	Pitchfork = {
		tool = "Pitchfork", kind = "melee", uses = 4, cooldown = 0.7, range = 8, arcDot = 0.3, knock = 40, lift = 0.9, maxTargets = 1, toss = true,
		-- HAY TOSS: fork them up and fling them OVER YOUR HEAD: they land far BEHIND you. Back to the edge? Perfect
		color = Color3.fromRGB(200, 60, 50),
		desc = "Fork them up and toss them OVER YOUR HEAD: they land far behind you. Stand with your back to the edge. 4 tosses.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "SwordSwing", hit = "Pow", equip = "Equip" },
		bot = { range = 8 },
	},
	Penguin = {
		tool = "Penguin", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- BODYGUARD: a little penguin waddles along beside you for 15 s. Any enemy who comes close to you gets a BELLY
		-- SLIDE slam. 3 slams
		place = { kind = "penguin", ahead = 2, armTime = 0.4, life = 15, slams = 3, guard = 7, reach = 16, slide = 40, knock = 36, lift = 0.35, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(60, 70, 90),
		desc = "A penguin bodyguard waddles beside you for 15 s and BELLY-SLIDES into any enemy who gets close. 3 slams.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	Pinwheel = {
		tool = "Pinwheel", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WINDMILL: plant it and a long arm of wind sweeps round it like a clock hand for 10 s. Whoever it sweeps is
		-- shoved along with it. Jump over the wind to dodge
		place = { kind = "windmill", ahead = 3, armTime = 0.5, life = 10, radius = 12, period = 2.2, knock = 32, lift = 0.35, jumpClear = 2.6, scale = 2.5, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 120, 200),
		desc = "Plant it: an arm of wind sweeps round it like a clock hand for 10 s, shoving whoever it hits. Jump over it!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Wind", equip = "Equip" },
		bot = { use = "defend" },
	},
	Candle = {
		tool = "Candle", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 6, range = 80, inkTime = 2.5,
		-- LIGHTS OUT: the whole map goes DARK for everyone except you for 6 s. Only your candle glows. Sneak up on them
		color = Color3.fromRGB(255, 170, 60),
		desc = "LIGHTS OUT: the whole map goes dark for everyone but you for 6 s. Only your candle glows.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	FireflyJar = {
		tool = "Firefly Jar", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, length = 40, tiles = 10, width = 4.5, life = 8,
		-- FIREFLY BRIDGE: pop the cork and the fireflies line up into a glowing bridge 40 studs long ahead of you for
		-- 8 s. Walk across the gap (anyone can use it, so watch your back)
		color = Color3.fromRGB(230, 240, 90),
		desc = "Pop the cork: the fireflies form a glowing BRIDGE 40 studs ahead of you for 8 s. Walk across the gap!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v157 batch V2 (lead #13) =====
	HotAirBalloon = {
		tool = "Hot Air Balloon", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.3, duration = 7, height = 14, bags = 3, dropR = 6, knock = 34, lift = 0.15,
		-- SANDBAG BOMBER: float up in the balloon for 7 s (steer it by walking). Whenever an enemy is below you, a
		-- sandbag drops on them: THUD. 3 bags. A hit on you pops the balloon
		color = Color3.fromRGB(240, 80, 70),
		desc = "Float up for 7 s and steer: whenever an enemy is below you, a sandbag drops on them. 3 bags. A hit pops the balloon!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	GumballMachine = {
		tool = "Gumball Machine", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- MYSTERY FLAVOURS: set it down and for 8 s it shoots gumballs at the nearest enemy. Every flavour does
		-- something different: red BONK, blue slow, green sticky (no jumping), yellow POP up, pink makes them light
		place = { kind = "gumball", ahead = 3, armTime = 0.5, life = 8, every = 0.9, range = 30, flight = 0.4, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 60, 70),
		desc = "Set it down: for 8 s it shoots random gumballs at enemies. Red BONK, blue slow, green sticky, yellow POP, pink makes them light.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "BubblePop", equip = "Equip" },
		bot = { use = "defend" },
	},
	IceSkate = {
		tool = "Ice Skate", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.1, duration = 2.5, counterRange = 14, counterMult = 1.2,
		-- PIROUETTE: spin on the spot for 2.5 s. Anyone close who hits you while you spin is spun away instead
		color = Color3.fromRGB(190, 230, 255),
		desc = "PIROUETTE: spin for 2.5 s. Anyone close who hits you while you spin gets spun away instead. 2 spins.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pow", equip = "Equip" },
		bot = { use = "defend" },
	},
	Catapult = {
		tool = "Catapult", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SKY TRAP: set it down (20 s). The first enemy who steps on it is flung straight UP into the sky, then floats
		-- down slowly and helpless for 3 s (hits on them go 1.35x as far). Free target practice
		place = { kind = "catapult", ahead = 3, armTime = 0.6, life = 20, trigger = 3.4, up = 95, upTime = 0.35, floatTime = 3, fall = 6, mult = 1.35, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(170, 110, 60),
		desc = "Set it down: the first enemy who steps on it is flung into the sky and floats down slowly, helpless, for 3 s. Target practice!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "defend" },
	},
	Teapot = {
		tool = "Teapot", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, radius = 12, sitTime = 2,
		-- TEA PARTY: pour the tea and everyone near you has to SIT DOWN for a cup. They can't move for 2 s
		color = Color3.fromRGB(150, 210, 230),
		desc = "TEA PARTY: everyone near you has to SIT DOWN for a cup of tea. They can't move for 2 s. 2 pours.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drink", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v159 batch W1 (lead #13) =====
	Octopus = {
		tool = "Octopus", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- EIGHT ARMS: set it down (12 s). Its tentacles grab the nearest enemy, reel them in, and HURL them toward the
		-- nearest edge of whatever pillar they're on. 3 throws
		place = { kind = "octopus", ahead = 3, armTime = 0.5, life = 12, throws = 3, grab = 10, pull = 0.5, hold = 0.6, knock = 50, lift = 0.45, every = 1.6, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 90, 200),
		desc = "Set it down: its tentacles grab the nearest enemy, reel them in and HURL them toward the nearest edge. 3 throws.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whip", equip = "Equip" },
		bot = { use = "defend" },
	},
	CottonCandy = {
		tool = "Cotton Candy", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- SUGAR RUSH: hit them and they ZOOM off the way they're facing for 2 s, way too fast to stop... then the sugar
		-- CRASH: they fall asleep on the spot for 1.5 s
		proj = { speedMin = 50, speedMax = 88, gravity = 55, radius = 0.85, life = 3, visual = "CottonCandy",
			onHit = "sugar", rushTime = 2, rushSpeed = 26, crashTime = 1.5,
			knockMin = 8, knockMax = 12, lift = 0.2, trail = Color3.fromRGB(255, 170, 220), puff = Color3.fromRGB(255, 200, 235) },
		color = Color3.fromRGB(255, 160, 220),
		desc = "SUGAR RUSH: they zoom off the way they're facing for 2 s, too fast to stop, then CRASH asleep for 1.5 s. 2 throws.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Splat", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	Tuba = {
		tool = "Tuba", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, pullR = 14, pull = 30, pullTime = 0.35, gap = 0.55, pushR = 9, knock = 44, lift = 0.45,
		-- OOM-PAH: OOM, a deep note pulls everyone near you IN... PAH, the second note blasts them all away
		color = Color3.fromRGB(240, 190, 60),
		desc = "OOM-PAH: the first note pulls everyone near you IN, the second BLASTS them away. 2 tunes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	RubiksCube = {
		tool = "Rubik's Cube", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, radius = 40,
		-- SCRAMBLE: twist it and everyone near you (you too) SWAPS places at random. Who ends up on the edge?
		color = Color3.fromRGB(80, 160, 240),
		desc = "SCRAMBLE: twist it and everyone near you, you included, swaps places at random. Who ends up on the edge?",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	Kazoo = {
		tool = "Kazoo", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.1, radius = 12, duration = 3, every = 0.8, freeze = 0.35,
		-- BZZZT: the silliest noise ever. Everyone near you gets the GIGGLES for 3 s: every moment they freeze up laughing
		color = Color3.fromRGB(250, 90, 140),
		desc = "BZZZT: everyone near you gets the GIGGLES for 3 s and keeps freezing up laughing. 2 buzzes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v160 batch W2 (lead #14) =====
	HamsterBall = {
		tool = "Hamster Ball", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 6, speedMult = 1.3, bump = 24, bumpLift = 0.35,
		-- BOUNCY BALL: roll around inside a hamster ball for 6 s. The edge of the ground is a BOUNCY WALL for you: roll (or get
		-- knocked) toward the void and the ball bounces you back. Anyone you roll into gets bumped
		color = Color3.fromRGB(150, 210, 255),
		desc = "Roll in a hamster ball for 6 s: the edge is a BOUNCY WALL for you (knocked toward the void? BOING, back you come). Bump people too.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boing", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	ToyTrain = {
		tool = "Toy Train", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- ALL ABOARD: the little engine chugs off (steering toward enemies) for 8 s. Everyone it touches gets HITCHED on
		-- behind it like a carriage and towed along. End of the line (or off the edge): DERAIL, they all go flying
		place = { kind = "train", ahead = 2.5, armTime = 0.5, life = 8, speed = 9, turn = 1.3, sight = 40, hitch = 2.8, gap = 3.4, maxCars = 4, knock = 46, lift = 0.5, scale = 2.03, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 60, 60),
		desc = "ALL ABOARD: the train chugs toward enemies for 8 s and HITCHES everyone it touches on behind it. End of the line: DERAIL!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Dartboard = {
		tool = "Dartboard", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- BULLSEYE: hang up your dartboard (12 s). Every hit YOU land sends them flying AT the board, wherever you hit them
		-- from. Whoever reaches it gets STUCK on it like a dart for 1.5 s (and the next hit on them knocks 1.3x)
		place = { kind = "dartboard", ahead = 4, armTime = 0.3, life = 12, catchR = 3.4, stick = 1.5, mult = 1.3, scale = 1.96, maxPerOwner = 1 },
		color = Color3.fromRGB(40, 160, 70),
		desc = "BULLSEYE: for 12 s every hit you land sends them flying AT your dartboard. Reach it and they're STUCK on it like a dart.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "ArrowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	Lighthouse = {
		tool = "Lighthouse", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SEARCHLIGHT: its beam sweeps round and round for 12 s, 34 studs long (right across the gaps). Anyone it sweeps over is
		-- DAZZLED like a deer in headlights: frozen for 0.9 s and lit up, so hits on them knock 1.3x for 3 s
		place = { kind = "lighthouse", ahead = 3, armTime = 0.6, life = 12, beam = 34, rev = 3.2, width = 2.2, stun = 0.9, mult = 1.3, markTime = 3, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 226, 80),
		desc = "SEARCHLIGHT: its beam sweeps round for 12 s, 34 studs long. Anyone it passes is DAZZLED: frozen a moment and easier to knock.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	YarnBall = {
		tool = "Yarn Ball", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- TANGLED UP: hit someone and the yarn TIES them to the nearest other enemy for 5 s (9 studs of yarn). Knock one of
		-- them away and the other gets dragged along too. Two for one
		proj = { speedMin = 50, speedMax = 90, gravity = 55, radius = 0.8, life = 3, visual = "YarnBall",
			onHit = "yarn", tieR = 22, len = 9, tieTime = 5, knockMin = 12, knockMax = 20, lift = 0.25, trail = Color3.fromRGB(255, 130, 180) },
		color = Color3.fromRGB(255, 130, 180),
		desc = "TANGLED: the yarn ties them to the nearest other enemy for 5 s. Knock one away and the other gets dragged along too. 2 throws.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Whip", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	-- ===== v161 batch X1 (lead #14) =====
	Hedgehog = {
		tool = "Hedgehog", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SPIKY SOCCER: set it down (15 s). It curls into a spiky ball: any enemy who touches it gets PRICKED away. And YOU
		-- can KICK it: walk into it and it rolls off the way you're going, pricking everyone in its path
		place = { kind = "hedgehog", ahead = 3, armTime = 0.4, life = 15, prick = 28, prickLift = 0.5, kick = 34, friction = 14, touch = 2.4, kickR = 2.8, scale = 2.14, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 96, 58),
		desc = "SPIKY SOCCER: a curled-up hedgehog (15 s). Enemies who touch it get PRICKED. Walk into it yourself to KICK it at them!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	Popcorn = {
		tool = "Popcorn", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 8, radius = 7, knock = 34, lift = 0.6, airMin = 0.25, popCd = 0.5,
		-- POPPIN': munch it, and for 8 s every time you LAND from a jump, POP! a burst of popcorn knocks away everyone near
		color = Color3.fromRGB(255, 236, 190),
		desc = "POPPIN': for 8 s, every time you LAND from a jump, POP! A burst of popcorn knocks away everyone near you. Hop hop hop!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drink", hit = "BubblePop", equip = "Equip" },
		bot = { use = "self" },
	},
	Xylophone = {
		tool = "Xylophone", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, radius = 24, musicTime = 3, chairTime = 1.6, spotMin = 5, spotMax = 10, spotR = 2.6, knock = 52, lift = 0.6,
		-- MUSICAL CHAIRS: play a tune for everyone near you... when the music STOPS, glowing note spots appear around you, one
		-- fewer than there are players. Anyone not standing on a spot when time's up gets BLASTED
		color = Color3.fromRGB(120, 200, 255),
		desc = "MUSICAL CHAIRS: when the music stops, note spots appear (one fewer than players). Not on a spot in time? BLASTED.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Lawnmower = {
		tool = "Lawnmower", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- MOWING PATTERN: start it up and it mows an outward SPIRAL from where you set it, for 10 s. Anyone it runs over gets
		-- MOWED: thrown out of the spiral in a spray of grass
		place = { kind = "mower", ahead = 3, armTime = 0.5, life = 10, speed = 10, growth = 1.1, r0 = 2, hit = 2.4, knock = 38, lift = 0.5, scale = 2.53, maxPerOwner = 1 },
		color = Color3.fromRGB(80, 190, 90),
		desc = "MOWING PATTERN: it mows an outward SPIRAL for 10 s. Anyone it runs over gets MOWED out of the way in a spray of grass.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Volcano = {
		tool = "Volcano", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- ERUPTION: it rumbles... then ERUPTS, launching everyone close sky-high. Then a LAVA POOL spreads out around it for
		-- 6 s: anyone standing in the lava gets HOT FEET and hops right out of it (toward the edge?)
		place = { kind = "volcano", ahead = 4, rumble = 1.5, life = 8.5, blastR = 6, blast = 30, blastLift = 2.2, pool0 = 3, pool1 = 13, poolTime = 6, hot = 26, hotLift = 0.9, hotCd = 0.7, scale = 2.46, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 110, 30),
		desc = "ERUPTION: it rumbles, then ERUPTS and launches everyone close. Then a lava pool spreads: stand in it and you get HOT FEET.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Fire", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v163 batch X2 (lead #14) =====
	Sombrero = {
		tool = "Sombrero", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 8,
		-- SIESTA SHADE: put on the big sombrero and chill for 8 s. Nothing can slow you, freeze you, stun you, glue you or put you
		-- to sleep (it shakes off anything already on you). Too relaxed to care
		color = Color3.fromRGB(255, 200, 60),
		desc = "SIESTA SHADE: for 8 s nothing can slow, freeze, stun, glue or sleep you (and it shakes off what's on you). Too chill.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	Scarecrow = {
		tool = "Scarecrow", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- DON'T TURN YOUR BACK: set it up (14 s). Any enemy near it who turns their BACK on it for a moment gets a BOO!
		-- and jumps out of their skin, flung the way they're facing
		place = { kind = "scarecrow", ahead = 4, armTime = 0.6, life = 14, radius = 14, backTime = 0.6, knock = 40, lift = 0.5, cd = 2.5, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(220, 170, 70),
		desc = "DON'T TURN YOUR BACK: set it up (14 s). Any enemy near it who turns their back on it gets a BOO! and leaps the way they face.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	FireHydrant = {
		tool = "Fire Hydrant", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- OPEN THE VALVE: three high-pressure water jets blast out of it (left, right and front) for 7 s. Anyone in a jet gets
		-- HOSED along it. A water fence: nobody gets through
		place = { kind = "hydrant", ahead = 4, armTime = 0.6, life = 7, length = 16, width = 2.4, push = 30, scale = 2.08, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 50, 50),
		desc = "OPEN THE VALVE: 3 water jets (left, right, front) for 7 s. Anyone in a jet gets HOSED away along it. A water fence!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Harmonica = {
		tool = "Harmonica", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, radius = 14, duration = 6, mult = 0.5,
		-- THE BLUES: play a sad, sad tune. Everyone near you gets the BLUES for 6 s: every hit they land only knocks HALF as far
		color = Color3.fromRGB(90, 140, 230),
		desc = "THE BLUES: a sad tune gives everyone near you the BLUES for 6 s: every hit they land only knocks half as far. 2 tunes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	RockingHorse = {
		tool = "Rocking Horse", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 7, speedMult = 1.45, every = 1.2, reach = 6, knock = 40, lift = 0.55,
		-- YEEHAW: saddle up for 7 s. You gallop faster, and every 1.2 s the horse BUCKS: its back legs kick everyone right
		-- BEHIND you away. Nobody sneaks up on a cowboy
		color = Color3.fromRGB(200, 130, 70),
		desc = "YEEHAW: ride for 7 s, faster. Every 1.2 s the horse BUCKS and kicks away anyone right BEHIND you. Nobody sneaks up on you.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v164 batch Y1 (lead #14) =====
	Cauldron = {
		tool = "Cauldron", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- RIBBIT: set the witch's cauldron down. It bubbles for 2 s... then everyone near it turns into a FROG for 4 s: no
		-- items, barely able to walk, and they can't stop HOPPING the way they're facing
		place = { kind = "cauldron", ahead = 3, brew = 2, life = 3, radius = 14, frogTime = 4, hopEvery = 0.75, hop = 18, hopUp = 28, slow = 0.3, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(110, 210, 90),
		desc = "RIBBIT: it bubbles for 2 s, then everyone near it turns into a FROG for 4 s: no items, and they keep HOPPING the way they face.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Bubbles", equip = "Equip" },
		bot = { use = "self" },
	},
	FlamingoFloat = {
		tool = "Flamingo Float", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 8, sideMult = 0.3, upLift = 1.1,
		-- POOL FLOATIE: put on the flamingo float for 8 s. Every hit just BOUNCES you up in the air like a pool toy instead of
		-- knocking you away (only a little sideways). Float back down where you were
		color = Color3.fromRGB(255, 120, 170),
		desc = "POOL FLOATIE: for 8 s every hit just BOUNCES you up like a pool toy instead of knocking you away. Float back down safe.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	BeachBall = {
		tool = "Beach Ball", kind = "throw", uses = 3, cooldown = 0.7, chargeTime = 0.45, minCharge = 0.35,
		-- BEACH VOLLEY: a light, bouncy ball: it BOINGS them up in the air. Throw it in the middle of a JUMP and it's a SPIKE:
		-- 2.2x the knock, low and fast
		proj = { speedMin = 52, speedMax = 92, gravity = 48, radius = 0.9, life = 3, visual = "BeachBall",
			onHit = "volley", spikeHeight = 6.2, spikeMult = 2.2, spikeLift = 0.25, knockMin = 16, knockMax = 26, lift = 0.9, trail = Color3.fromRGB(255, 220, 80) },
		color = Color3.fromRGB(255, 200, 60),
		desc = "BEACH VOLLEY: it BOINGS them up. Throw it in the middle of a JUMP and it's a SPIKE: 2.2x the knock! 3 balls.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Boing", equip = "Equip" },
		bot = { range = 45, min = 6, minCharge = 0.5, maxCharge = 0.9 },
	},
	Snowboard = {
		tool = "Snowboard", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 7, speedMult = 1.5, carve = 0.5, minSpeed = 10, radius = 7, knock = 34, lift = 0.4,
		-- SHRED: 7 s on a snowboard, fast. Every hard turn you CARVE sprays a wave of snow out to the outside of the turn,
		-- shoving whoever is there. Carve past them!
		color = Color3.fromRGB(255, 120, 200),
		desc = "SHRED: 7 s on a snowboard, fast. Every hard turn you CARVE sprays snow out the side and shoves whoever is there.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "SnowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	TreasureMap = {
		tool = "Treasure Map", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, life = 10, distMin = 15, distMax = 25, claimR = 2.6, goldHits = 3, goldMult = 1.6, goldTime = 10,
		-- X MARKS THE SPOT: a big red X appears on the ground 15-25 studs away for 10 s. Whoever stands on it FIRST (you or
		-- anyone!) digs up GOLD RUSH: their next 3 hits knock 1.6x as far. Race for it
		color = Color3.fromRGB(230, 190, 110),
		desc = "X MARKS THE SPOT: an X appears nearby for 10 s. Whoever reaches it FIRST (anyone!) gets GOLD RUSH: next 3 hits x1.6. Race!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pickup", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v165 batch Y2 (lead #14) =====
	WindupMouse = {
		tool = "Wind-up Mouse", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- EEK! Wind it up and the little mouse ZIPS from enemy to enemy (up to 5). Everyone it scurries under jumps out of their
		-- skin and FLIPS up off their feet
		place = { kind = "mouse", ahead = 2, armTime = 0.4, life = 8, speed = 22, sight = 30, hits = 5, reach = 1.9, knock = 26, lift = 1.6, scale = 1.69, maxPerOwner = 1 },
		color = Color3.fromRGB(170, 170, 185),
		desc = "EEK! The wind-up mouse ZIPS from enemy to enemy (up to 5), and everyone it scurries under FLIPS up off their feet.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	Maracas = {
		tool = "Maracas", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 8, beat = 0.6, window = 0.15, onMult = 1.8, offMult = 0.85,
		-- FEEL THE RHYTHM: shake shake! For 8 s a beat plays. Every hit you land ON the beat knocks 1.8x as far; off the beat
		-- it's a bit weaker. Time your hits to the music
		color = Color3.fromRGB(240, 80, 90),
		desc = "FEEL THE RHYTHM: for 8 s a beat plays. Hits you land ON the beat knock 1.8x as far (off-beat a bit weaker). Time it!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	TikiTorch = {
		tool = "Tiki Torch", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- RING OF FIRE: plant the torch and a ring of flames springs up round the nearest enemy, closing in for 4 s. Touch the
		-- flames and you bounce back inside. When it closes: FWOOSH, everyone in it is blasted up
		place = { kind = "tiki", ahead = 3, armTime = 0.5, life = 5, sight = 30, r0 = 7, r1 = 1.5, closeTime = 4, push = 24, blast = 40, blastLift = 1.5, scale = 1.92, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 140, 40),
		desc = "RING OF FIRE: a ring of flames closes in round the nearest enemy for 4 s (touch it, bounce back in). Then FWOOSH: blasted up.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Fire", equip = "Equip" },
		bot = { use = "self" },
	},
	Bagpipes = {
		tool = "Bagpipes", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, grab = 9, orbitR = 4, spinTime = 1.2, turns = 2, knock = 58, lift = 0.5,
		-- HIGHLAND FLING: the pipes skirl, you grab the nearest enemy and SPIN them round and round you like a hammer throw...
		-- then let go the way you're facing. Aim for the void!
		color = Color3.fromRGB(40, 120, 70),
		desc = "HIGHLAND FLING: grab the nearest enemy, SPIN them round you like a hammer throw, then let go the way you face. 2 flings.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	TotemPole = {
		tool = "Totem Pole", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- THREE SPIRITS: set up the totem and its faces wake one by one. FROG: a tongue reels in the nearest enemy. BEAR: a ROAR
		-- blasts everyone near away. EAGLE: it snatches the farthest enemy up into the sky
		place = { kind = "totem", ahead = 4, life = 7, frogT = 1, bearT = 3, eagleT = 5, tongueR = 16, roarR = 10, roar = 42, roarLift = 0.5, eagleR = 24, eagleUp = 90, scale = 2.09, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 120, 60),
		desc = "THREE SPIRITS: FROG reels in the nearest enemy, BEAR roars everyone near away, EAGLE snatches the farthest into the sky.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v167 batch Z1 (lead #15) =====
	Igloo = {
		tool = "Igloo", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SNOWED IN: the igloo drops right over the nearest enemy and seals them inside for 2.5 s (nothing can touch them).
		-- Then it BURSTS: snow blocks blast everyone else nearby away, and the one inside pops up into the air
		place = { kind = "igloo", ahead = 3, armTime = 0.4, life = 5, sight = 24, seal = 2.5, burstR = 9, burst = 42, burstLift = 0.6, popKnock = 14, popLift = 2.2, scale = 3.6, maxPerOwner = 1 },
		color = Color3.fromRGB(225, 240, 255),
		desc = "SNOWED IN: the igloo drops over the nearest enemy and seals them in for 2.5 s. Then it BURSTS and blasts everyone near away!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	ToyShip = {
		tool = "Toy Ship", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- BROADSIDE: set the pirate ship sailing straight ahead for 8 s. Every 0.9 s its cannons fire out of BOTH sides,
		-- blasting anyone beside its course sideways. Sail it between them!
		place = { kind = "ship", ahead = 2, armTime = 0.4, life = 8, speed = 9, every = 0.9, side = 14, span = 5, knock = 38, lift = 0.4, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 95, 55),
		desc = "BROADSIDE: the pirate ship sails straight ahead for 8 s, firing cannons out of BOTH sides at anyone beside it. Sail it past them!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Windsock = {
		tool = "Windsock", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CHANGING WINDS: plant it and for 10 s a strong wind blows every enemy within 40 studs the way the sock points.
		-- Every 2.5 s the wind swings round 90 degrees. Watch the sock and you're fine; they won't be
		place = { kind = "windsock", ahead = 3, armTime = 0.5, life = 10, radius = 40, turn = 2.5, wind = 15, force = 1400, scale = 1.89, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 140, 50),
		desc = "CHANGING WINDS: for 10 s wind blows every enemy near it the way the sock points, and it swings round 90 degrees every 2.5 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Wind", equip = "Equip" },
		bot = { use = "self" },
	},
	Chopsticks = {
		tool = "Chopsticks", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, reach = 7, hold = 1.0, front = 3.5, up = 7, dunkSpeed = 90, slamR = 7, slam = 36, slamLift = 0.5, knock = 30, lift = 0.9,
		-- PLUCK & DUNK: pinch the enemy in front of you like a dumpling, LIFT them up high for a second... then DUNK them
		-- straight down. The slam knocks away everyone near where they land
		color = Color3.fromRGB(200, 40, 40),
		desc = "PLUCK & DUNK: pinch the enemy in front like a dumpling, lift them up high, then DUNK them down: the slam knocks everyone near away. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Bonsai = {
		tool = "Bonsai", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WHIPLASH: plant the little tree and it GROWS for 10 s. The first enemy to come close gets whipped by a springy
		-- branch, and the longer it grew, the harder it snaps (20 -> 72). Patience pays
		place = { kind = "bonsai", ahead = 3, armTime = 0.5, life = 14, grow = 10, growBy = 0.8, reach = 4.5, k0 = 20, k1 = 72, lift = 0.5, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(70, 150, 70),
		desc = "WHIPLASH: the bonsai GROWS for 10 s. The first enemy to come close gets whipped by a branch, and the longer it grew, the harder it snaps!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whip", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v168 batch Z2 (lead #15) =====
	Gramophone = {
		tool = "Gramophone", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- ECHO: set the record spinning. For 10 s every hit you land ECHOES: 1.2 s later it hits them again at 0.7x.
		-- One hit, two knocks
		place = { kind = "gramophone", ahead = 3, life = 10, mult = 0.7, delay = 1.2, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 160, 60),
		desc = "ECHO: put a record on. For 10 s every hit you land ECHOES 1.2 s later and hits them again (0.7x). One hit, two knocks!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	RotaryPhone = {
		tool = "Rotary Phone", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CALL FORWARDING: set the phone down. For 8 s the next 2 hits on you are FORWARDED: the nearest other enemy goes
		-- flying instead of you. Ring ring, it's for you!
		place = { kind = "phone", ahead = 2.5, life = 8, forwards = 2, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(220, 40, 40),
		desc = "CALL FORWARDING: for 8 s the next 2 hits on you are FORWARDED: the nearest OTHER enemy goes flying instead. It's for you!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Ladder = {
		tool = "Ladder", kind = "self", uses = 2, cooldown = 1.2, useTime = 0.15, length = 11, width = 2.2, fall = 0.8, pin = 1.5, knock = 26, lift = 1.8,
		-- TIMBER! Stand the ladder up in front of you... and let it topple. Everyone it lands on is PINNED under it for
		-- 1.5 s (sitting ducks), then the ladder bounces off and flips them up
		color = Color3.fromRGB(190, 140, 80),
		desc = "TIMBER! The ladder stands up and topples forward (11 studs). Everyone under it is PINNED for 1.5 s, then flipped up. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	Mop = {
		tool = "Mop", kind = "self", uses = 3, cooldown = 1.0, useTime = 0.15, range = 11, arcDot = 0.2, pileAt = 7, gather = 0.45, stuck = 1.2,
		-- SWEEP UP: one big swish and everyone in front of you is swept into ONE heap a few studs ahead, stuck in the dust
		-- pile for a moment. Line up your next big hit!
		color = Color3.fromRGB(240, 210, 80),
		desc = "SWEEP UP: swish! Everyone in front of you is swept into ONE pile ahead and stuck there for a moment. Then hit the pile! 3 sweeps.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Seesaw = {
		tool = "Seesaw", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WHAT GOES DOWN...: you and the nearest enemy are on a seesaw for 8 s. Every time YOU land a jump, THEY go flying
		-- UP. The higher you fell from, the higher they fly
		place = { kind = "seesaw", ahead = 3, armTime = 0.4, life = 8, sight = 30, minAir = 0.25, cd = 0.4, base = 30, perStud = 3, max = 75, lift = 1.4, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(80, 170, 230),
		desc = "WHAT GOES DOWN...: you and the nearest enemy share a seesaw for 8 s. Every time YOU land a jump, THEY fly UP (higher if you fell further).",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v169 batch AA1 (lead #15) =====
	Jukebox = {
		tool = "Jukebox", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- MOSH PIT: drop the needle and for 8 s everyone near the jukebox goes wild: any two enemies who get close to
		-- EACH OTHER slam-dance and bounce apart. The more of them, the messier it gets
		place = { kind = "jukebox", ahead = 3, armTime = 0.5, life = 8, radius = 14, bump = 3.2, knock = 30, lift = 0.35, cdT = 0.6, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 120, 200),
		desc = "MOSH PIT: for 8 s, any two enemies near the jukebox who get close to EACH OTHER slam-dance and bounce apart. Crowds go flying!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	PaperLantern = {
		tool = "Paper Lantern", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 24, duration = 8, burstR = 7, burst = 30, burstLift = 0.5,
		-- LIT UP: the lantern floats off and hangs over the nearest enemy for 8 s. Every time ANYONE hits them, the lantern
		-- bursts sparks that knock away everyone standing near them. Make them a walking firework
		color = Color3.fromRGB(240, 70, 60),
		desc = "LIT UP: the lantern hangs over the nearest enemy for 8 s. Every hit on them bursts sparks that knock away everyone near them!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Fire", equip = "Equip" },
		bot = { use = "self" },
	},
	Banjo = {
		tool = "Banjo", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, sight = 20, duration = 6, snap = 40, width = 1.4, knock = 34, lift = 0.5,
		-- TWANG: a giant banjo string stretches between you and the nearest enemy for 6 s. Anyone ELSE who touches the string
		-- gets TWANGED away. Run around them to clothesline the rest!
		color = Color3.fromRGB(210, 170, 110),
		desc = "TWANG: a giant banjo string links you to the nearest enemy for 6 s. Anyone ELSE who touches it gets TWANGED away. Clothesline them! 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whip", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	KayakPaddle = {
		tool = "Kayak Paddle", kind = "self", uses = 3, cooldown = 0.8, useTime = 0.1, rollTime = 0.28, dist = 11, splashR = 3.2, knock = 26, lift = 0.5,
		-- ESKIMO ROLL: roll 11 studs the way you're moving (or to your left), untouchable while you roll, and SPLASH anyone
		-- you roll through out of the way. Dodge a big hit at the last moment
		color = Color3.fromRGB(240, 160, 40),
		desc = "ESKIMO ROLL: roll 11 studs the way you're moving, UNTOUCHABLE mid-roll, splashing anyone you roll through. Dodge! 3 rolls.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	WishingWell = {
		tool = "Wishing Well", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- BOTTOMLESS: set the well down. The first 3 enemies who wander up to it fall IN... and 1.5 s later a GEYSER shoots
		-- them out sky-high in a random direction. Make a wish!
		place = { kind = "well", ahead = 3, armTime = 0.5, life = 12, reach = 3, hold = 1.5, max = 3, knock = 30, lift = 2.4, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(140, 140, 150),
		desc = "BOTTOMLESS: the first 3 enemies who walk up to the well fall IN, and 1.5 s later a GEYSER shoots them out sky-high in a random direction!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v170 batch AA2 (lead #15) =====
	SnowCone = {
		tool = "Snow Cone", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, life = 3, speed = 16, r0 = 1.5, grow = 0.8, knock = 44, lift = 0.8,
		-- SNOWBALL EFFECT: tip the cone over and a snowball rolls off ahead of you, SCOOPING UP every enemy it meets and
		-- growing bigger with each one. After 3 s it BURSTS and throws them all out. Off an edge? They go with it
		color = Color3.fromRGB(120, 200, 255),
		desc = "SNOWBALL EFFECT: a snowball rolls ahead for 3 s, SCOOPING UP every enemy it meets and growing. Then it BURSTS! Off an edge, they go with it.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	TrafficLight = {
		tool = "Traffic Light", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- RUSH HOUR: every enemy near the light has to obey it. GREEN: they're forced to GO, straight ahead. YELLOW: get ready.
		-- RED: they STOP dead. Two cycles. Plant it near an edge
		place = { kind = "traffic", ahead = 3, armTime = 0.4, life = 9.2, radius = 18, green = 2, yellow = 0.8, red = 1.5, go = 24, scale = 2.0, maxPerOwner = 1 },
		color = Color3.fromRGB(60, 230, 90),
		desc = "RUSH HOUR: enemies near the light must obey. GREEN: they're forced to GO straight ahead. RED: they STOP dead. Plant it near an edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	CroquetMallet = {
		tool = "Croquet Mallet", kind = "self", uses = 3, cooldown = 1.0, useTime = 0.12, range = 6.5, knock = 44, lift = 0.3, links = 4, track = 1.2, clack = 3.2, keep = 0.85,
		-- ROQUET: CLACK! Whack the enemy in front, and whoever they fly into gets knocked on too, and whoever THEY hit...
		-- like billiard balls (up to 4 in a chain)
		color = Color3.fromRGB(60, 120, 230),
		desc = "ROQUET: whack the enemy in front, and whoever they fly into gets knocked on too, and so on, like billiard balls! 3 whacks.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "BatHit", equip = "Equip" },
		bot = { use = "self" },
	},
	FortuneCookie = {
		tool = "Fortune Cookie", kind = "self", uses = 2, cooldown = 0.8, useTime = 0.2, sight = 26, delay = 3, knock = 52, lift = 0.5,
		-- YOUR FUTURE: crack it and read the nearest enemy's fortune: an arrow appears over their head. In 3 s they'll be
		-- flung EXACTLY that way. Can they get away from the edge in time?
		color = Color3.fromRGB(230, 180, 90),
		desc = "YOUR FUTURE: an arrow appears over the nearest enemy. 3 s later they're flung EXACTLY that way. Can they move in time? 2 cookies.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pickup", equip = "Equip" },
		bot = { use = "self" },
	},
	Metronome = {
		tool = "Metronome", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- TICK-TOCK: the arm grows into a giant PENDULUM that swings back and forth in front of it for 8 s, swatting whoever
		-- gets in its way. Time your crossing!
		place = { kind = "metronome", ahead = 3, armTime = 0.5, life = 8.5, R = 11, arc = 70, period = 1.6, width = 1.8, knock = 40, lift = 0.4, cdT = 0.8, scale = 1.93, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 100, 60),
		desc = "TICK-TOCK: a giant PENDULUM swings back and forth in front of the metronome for 8 s, swatting whoever gets in its way. Time it!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v172 batch AB1 (lead #15) =====
	Microphone = {
		tool = "Microphone", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, radius = 20, first = 0.5, gap = 1.1, hop = 34, backDist = 9,
		-- SIMON SAYS: grab the mic and call out three commands. Every enemy near you HAS to obey: HOP! SPIN (they end up facing
		-- a random way)! BACK UP (9 studs backwards, hope there's floor)!
		color = Color3.fromRGB(60, 60, 70),
		desc = "SIMON SAYS: three commands every enemy near you MUST obey: HOP! SPIN (facing a random way)! BACK UP (9 studs, hope there's floor)!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	Hoverboard = {
		tool = "Hoverboard", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 6, height = 4.2, speed = 1.3, zapR = 3, knock = 30, lift = 0.5,
		-- HOVER: ride the hoverboard for 6 s. You keep your height, so you can glide right across a gap, and you're faster.
		-- The neon underglow ZAPS anyone you skim past. A hit knocks you off
		color = Color3.fromRGB(90, 230, 255),
		desc = "HOVER: ride for 6 s at the same height (glide across gaps!), faster. The underglow ZAPS anyone you skim past. A hit knocks you off.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Zap", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	Sled = {
		tool = "Sled", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- PASSENGER: leave the sled lying around. The first enemy who touches it gets plopped in and YANKED all the way to you
		-- on the rope... then flung right over your head
		place = { kind = "sled", ahead = 6, armTime = 0.4, life = 14, reach = 2.6, yank = 34, stop = 3.2, maxYank = 3, knock = 46, lift = 1.3, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 50, 50),
		desc = "PASSENGER: the first enemy who touches the sled is plopped in, YANKED to you on the rope, and flung right over your head!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Telescope = {
		tool = "Telescope", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- LONG SHOT: set up the telescope. For 10 s, the FARTHER from you a hit lands, the harder it knocks: up to 2x at
		-- 40 studs. Snipe them from across the map
		place = { kind = "telescope", ahead = 2, life = 10, per = 40, scale = 2.2, maxPerOwner = 1 },
		color = Color3.fromRGB(200, 160, 70),
		desc = "LONG SHOT: for 10 s, the FARTHER from you a hit lands, the harder it knocks (up to 2x at 40 studs). Snipe from across the map!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "self" },
	},
	Dynamite = {
		tool = "Dynamite", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 40, life = 7, speed = 13, catch = 1.6, boomR = 6, knock = 60, lift = 0.7,
		-- FUSE CHASE: light the fuse and the spark goes racing along the ground after the nearest enemy (a bit slower than
		-- running). If it catches them: BOOM. Keep running!
		color = Color3.fromRGB(220, 50, 40),
		desc = "FUSE CHASE: the lit fuse spark races along the ground after the nearest enemy for 7 s. If it catches them: BOOM! Keep running!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Fuse", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v173 batch AB2 (lead #16) =====
	MagicLamp = {
		tool = "Magic Lamp", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 18, duration = 3, hold = 9, up = 2.5,
		-- GENIE'S PUPPET: rub the lamp and the genie lifts the nearest enemy and holds them in the air in front of you for 3 s.
		-- Turn around to carry them out over the void, then they DROP. A hit knocks them free
		color = Color3.fromRGB(150, 90, 230),
		desc = "GENIE'S PUPPET: the genie lifts the nearest enemy and holds them in front of you for 3 s. Turn to carry them out over the void... then they DROP.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	Horseshoe = {
		tool = "Horseshoe", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 10, step = 0.25, cap = 2,
		-- LUCKY STREAK: for 10 s every hit you land IN A ROW knocks 25% harder than the last (up to 2x). Get hit yourself and the
		-- streak resets to zero
		color = Color3.fromRGB(255, 205, 60),
		desc = "LUCKY STREAK: for 10 s, every hit you land in a row knocks 25% harder than the last (up to 2x). Get hit and the streak resets!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	Trident = {
		tool = "Trident", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.25, range = 24, width = 3, flight = 0.45, stick = 1.8, back = 0.35,
		knockOut = 24, liftOut = 0.3, widthBack = 3.5, knockBack = 46, liftBack = 0.4,
		-- THROW & RECALL: hurl the trident 24 studs (it pokes anyone on the way). It sticks in the ground... then flies BACK to
		-- you, dragging everyone on its path along with it. Stand so they end up between you and the trident
		color = Color3.fromRGB(60, 200, 170),
		desc = "THROW & RECALL: hurl it 24 studs and it sticks. 2 s later it flies BACK to your hand, dragging everyone in its path with it. 2 throws.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Stopwatch = {
		tool = "Stopwatch", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 6, cap = 130, bonus = 1.1, lift = 0.5,
		-- TIME BANK: click the stopwatch. For 6 s your hits don't knock anyone yet: they're BANKED on whoever you hit. At the DING
		-- every banked hit lands at once (plus 10%). Three hits on one guy = one GIANT knock
		color = Color3.fromRGB(210, 215, 225),
		desc = "TIME BANK: for 6 s your hits don't knock yet, they're BANKED. At the DING every banked hit lands at once (+10%). Stack them up!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Hula = {
		tool = "Hula Hoop", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, duration = 4, radius = 5, speed = 16,
		-- HULA LOOP: toss the hoop over the nearest enemy. They can't stop hula-ing and wobble round in a big circle for 4 s.
		-- Near an edge... a hit knocks them out of it
		color = Color3.fromRGB(255, 90, 170),
		desc = "HULA LOOP: the hoop drops over the nearest enemy and they can't stop hula-ing round in a big wobbly circle for 4 s. Near an edge... 2 hoops.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v175 batch AC1 (lead #16) =====
	Didgeridoo = {
		tool = "Didgeridoo", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 4, radius = 14, every = 0.6, shove = 24, shoveTime = 0.18,
		-- RUMBLE: blow a deep drone. For 4 s the ground under everyone near you vibrates and keeps shoving them a little in
		-- random directions. Near an edge, the odds aren't good
		color = Color3.fromRGB(190, 110, 60),
		desc = "RUMBLE: a deep drone makes the ground under everyone near you VIBRATE for 4 s, shoving them a little in random directions. Near an edge...",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	Trophy = {
		tool = "Trophy", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.25, range = 22, sight = 26, duration = 2.5, delay = 0.35, speed = 18,
		-- FETCH: toss the trophy. Every enemy near you can't help RUNNING to grab it for 2.5 s. Throw it past the edge and
		-- watch them chase it off
		color = Color3.fromRGB(255, 200, 50),
		desc = "FETCH: toss the trophy 22 studs. For 2.5 s every enemy near you can't help RUNNING to grab it. Throw it past the edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "self" },
	},
	Scooter = {
		tool = "Scooter", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 7, maxMult = 2, ramR = 3, knock = 16, lift = 0.4,
		-- MOMENTUM: kick off and ride for 7 s, speeding up the whole time (1x to 2x). Ram someone: the faster you're going,
		-- the farther they fly (4x the knock at top speed)
		color = Color3.fromRGB(60, 200, 255),
		desc = "MOMENTUM: ride for 7 s, speeding up the whole time (up to 2x). Ram someone: the faster you're going, the farther they fly!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	Abacus = {
		tool = "Abacus", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, radius = 16, first = 4.5, gap = 2.8, slide = 0.5, hold = 1.2,
		-- LINE 'EM UP: click-clack: every enemy near you slides into a neat single-file row in front of you, like beads on a
		-- wire, and is stuck there a moment. Perfect for anything that hits in a line
		color = Color3.fromRGB(230, 80, 60),
		desc = "LINE 'EM UP: every enemy near you slides into a neat single-file ROW in front of you, like beads on a wire, stuck there a moment. 2 uses.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Chain", equip = "Equip" },
		bot = { use = "self" },
	},
	Typewriter = {
		tool = "Typewriter", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CLACKETY-CLACK: set it down. For 6 s it fires keys down a 20-stud lane in front of it (little knocks), then DING:
		-- the carriage return slams everyone in the lane sideways
		place = { kind = "typewriter", ahead = 3, armTime = 0.4, life = 7.5, typeTime = 6, every = 0.25, length = 20, width = 3, keyCd = 0.5, keyKnock = 14, keyLift = 0.2, dingKnock = 50, dingLift = 0.5, scale = 2.4, maxPerOwner = 1 },
		color = Color3.fromRGB(70, 90, 80),
		desc = "CLACKETY-CLACK: for 6 s it fires keys down the lane in front of it, then DING! The carriage return slams everyone in the lane sideways.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v176 batch AC2 (lead #16) =====
	Crown = {
		tool = "Crown", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 22, duration = 5, court = 30, close = 3.2, pull = 12, popR = 7, popKnock = 40, popLift = 0.6,
		-- CROWNED: toss the crown onto the nearest enemy. For 5 s every OTHER enemy is drawn to their new king like loyal
		-- subjects, crowding round. Then the crown POPS and blasts the whole court away
		color = Color3.fromRGB(255, 205, 50),
		desc = "CROWNED: the crown lands on the nearest enemy. For 5 s every OTHER enemy is drawn to their new king... then the crown POPS and blasts the whole court away!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Dreamcatcher = {
		tool = "Dreamcatcher", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- DREAM CATCHER: hang it up. For 12 s it catches every enemy shot that flies near it, and a moment later fires each
		-- one at the nearest enemy, as yours. Their arrows, your arrows
		place = { kind = "dreamcatcher", ahead = 3, life = 12, hover = 3.8, catchR = 10, delay = 0.8, sight = 60, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 110, 220),
		desc = "DREAM CATCHER: for 12 s it CATCHES every enemy shot that flies near it, then fires each one back at the nearest enemy, as yours.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "self" },
	},
	Pinecone = {
		tool = "Pinecone", kind = "self", uses = 3, cooldown = 0.8, useTime = 0.2, sight = 26, flight = 0.4, knock = 30, lift = 0.4, burstR = 14, seeds = 3, seedKnock = 24, seedLift = 0.3,
		-- PINE BURST: toss it at the nearest enemy. BONK, and it bursts into seeds that pelt the 3 enemies standing closest
		-- to them. Great into a crowd
		color = Color3.fromRGB(140, 90, 50),
		desc = "PINE BURST: it BONKS the nearest enemy, then bursts into seeds that pelt the 3 enemies standing closest to them. 3 pinecones.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	Shuriken = {
		tool = "Shuriken", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, range = 30, cone = 0.5, flight = 0.25, knock = 20, lift = 0.2, behind = 3, window = 2.5, mult = 1.8,
		-- NINJA STEP: throw the star at the enemy in front of you. It hits, you POOF to right behind them, and your next hit
		-- within 2.5 s is a BACKSTAB (1.8x)
		color = Color3.fromRGB(180, 185, 200),
		desc = "NINJA STEP: the star hits the enemy in front of you and you POOF right behind them. Your next hit within 2.5 s is a BACKSTAB (1.8x). 2 stars.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "ArrowWhoosh", hit = "SwordHit", equip = "Equip" },
		bot = { use = "self" },
	},
	Easel = {
		tool = "Easel", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- PAINT BY NUMBERS: set up the easel. The 3 enemies nearest it get a big 1, 2 and 3 painted over their heads for 10 s.
		-- Hit them IN ORDER and they fly 1.5x, 2x, 2.5x
		place = { kind = "easel", ahead = 3, armTime = 0.5, life = 10, sight = 40, count = 3, mults = { 1.5, 2, 2.5 }, scale = 2.8, maxPerOwner = 1 },
		color = Color3.fromRGB(240, 120, 80),
		desc = "PAINT BY NUMBERS: the 3 enemies nearest the easel get 1, 2, 3 painted over their heads. Hit them IN ORDER: 1.5x, then 2x, then 2.5x!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v178 batch AD1 (lead #16) =====
	Raygun = {
		tool = "Raygun", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, sight = 26, pull = 40, clonk = 3.5, maxTime = 1.6, knock = 46, soloKnock = 34, lift = 0.5,
		-- POLARITY: zap the 2 nearest enemies with PLUS and MINUS. They zoom into each other and CLONK, and both go flying
		-- sideways. Only one enemy? They're pulled to you and zapped
		color = Color3.fromRGB(90, 255, 140),
		desc = "POLARITY: zap the 2 nearest enemies with + and -. They ZOOM into each other and CLONK, then both fly sideways. 2 zaps.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Zap", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Nunchucks = {
		tool = "Nunchucks", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.1, radius = 5, hits = 8, every = 0.2, tap = 6, finisher = 44, lift = 0.5,
		-- FLURRY: whirl the nunchucks for 1.6 s: everyone close takes a rapid flurry of little hits that keeps them off
		-- balance, then a big FINISHER
		color = Color3.fromRGB(60, 50, 45),
		desc = "FLURRY: a 1.6 s whirl of rapid little hits on everyone close, then a big FINISHER that sends them flying. 2 flurries.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whip", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	Violin = {
		tool = "Violin", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 4, radius = 14, base = 20, grow = 44, lift = 0.6,
		-- CRESCENDO: play a 4 s song that swells louder and louder. The longer an enemy stays to listen, the harder the final
		-- note blasts them away. Walk out early... or stay for the big finish
		color = Color3.fromRGB(170, 90, 40),
		desc = "CRESCENDO: a 4 s song that swells louder. The LONGER an enemy listens, the harder the final note blasts them away!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Compass = {
		tool = "Compass", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, radius = 16, duration = 6,
		-- OFF COURSE: spin the needle. For 6 s every hit on the enemies near you is turned 90 degrees, left or right. Hit them
		-- from the middle and they still go out the side
		color = Color3.fromRGB(200, 160, 70),
		desc = "OFF COURSE: for 6 s, every hit on the enemies near you sends them 90 degrees off, left or right. No more safe middle!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	Pineapple = {
		tool = "Pineapple", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, radius = 14, max = 4, duration = 4, spacing = 3, maxSpeed = 34,
		-- CONGA: party time. Up to 4 enemies near you join a conga line behind you and follow your EXACT path for 4 s. Take
		-- the long way round... past the edge
		color = Color3.fromRGB(255, 200, 40),
		desc = "CONGA: up to 4 enemies near you join a conga line behind you and follow your EXACT path for 4 s. Dance them past the edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v179 batch AD2 (lead #16) =====
	Snorkel = {
		tool = "Snorkel", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 5, radius = 14, grace = 0.4, jumpV = 10, knock = 32, lift = 0.1,
		-- HOLD YOUR BREATH: dive! For 5 s the enemies near you are underwater and must NOT jump. Anyone who jumps loses their
		-- breath and gets DUNKED: dragged down and shoved away
		color = Color3.fromRGB(60, 170, 255),
		desc = "HOLD YOUR BREATH: for 5 s the enemies near you must NOT jump. Anyone who does gets DUNKED: dragged down and shoved away!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Bubbles", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Hammock = {
		tool = "Hammock", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- LULLABY: string up the hammock. The first enemy who wanders close is scooped in and rocked to sleep for 2 s, then
		-- it FLIPS and throws them out the far side. Works twice
		place = { kind = "hammock", ahead = 4, armTime = 0.5, life = 14, reach = 4, rock = 2, swing = 1.6, bed = 2.2, knock = 50, lift = 1.0, max = 2, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 200, 140),
		desc = "LULLABY: the first enemy who wanders close is scooped into the hammock and rocked to sleep for 2 s... then it FLIPS them out the far side. Twice!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	Joystick = {
		tool = "Joystick", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, radius = 16,
		-- MIRROR MODE: flick the stick. Every enemy near you is flipped to the opposite side of you, same distance away,
		-- facing the other way. Stand near an edge and flip them over it
		color = Color3.fromRGB(230, 60, 60),
		desc = "MIRROR MODE: every enemy near you is FLIPPED to the opposite side of you, same distance away. Stand by an edge... 2 flips.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Warp", equip = "Equip" },
		bot = { use = "self" },
	},
	Acorn = {
		tool = "Acorn", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 24, flight = 0.35, knock = 18, lift = 0.3, duration = 4, every = 0.7, hop = 20, hopUp = 18,
		-- NUTS!: bonk the nearest enemy with an acorn. A squirrel comes after it and chases them for 4 s, nipping at their
		-- heels, so they keep hopping forward the way they're facing
		color = Color3.fromRGB(170, 110, 50),
		desc = "NUTS!: the acorn bonks the nearest enemy and a squirrel chases them for 4 s, nipping their heels so they keep HOPPING forward. 2 acorns.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	Burger = {
		tool = "Burger", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 24, layers = 6, gap = 0.15, knock = 9, slam = 40, lift = 0.6,
		-- STACK ATTACK: the burger comes apart and all 6 layers fly at the nearest enemy one after another: bun, patty,
		-- cheese, tomato, lettuce... and if every layer landed, the top bun is a SLAM
		color = Color3.fromRGB(220, 150, 60),
		desc = "STACK ATTACK: all 6 layers fly at the nearest enemy one after another: bun, patty, cheese, tomato, lettuce... and if they ALL land, the top bun SLAMS.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v181 batch AE1 (lead #17) =====
	Piano = {
		tool = "Piano", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- GLISSANDO: set the toy piano down and it plays a run up the scale 3 times. Eight giant keys light up one after
		-- another down the lane in front of it, and anyone standing on the lit key SURFS the wave to the end of the lane
		place = { kind = "piano", ahead = 3, armTime = 0.5, life = 9, length = 22, width = 4, keys = 8, sweep = 1.2, rest = 0.9, sweeps = 3, ride = 30, rideUp = 9, scale = 3.2, maxPerOwner = 1 },
		color = Color3.fromRGB(250, 244, 226),
		desc = "GLISSANDO: 8 giant keys light up one after another down the lane in front of the piano, and anyone on the lit key SURFS the wave to the end. 3 runs!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", equip = "Equip" },
		bot = { use = "self" },
	},
	Taco = {
		tool = "Taco", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, flight = 0.35, fuse = 1.5, cone = 12, fireKnock = 36, fireLift = 0.35, recoil = 42, recoilLift = 0.35,
		-- TOO SPICY: feed the nearest enemy a ghost-pepper taco. 1.5 s later they breathe FIRE the way they're facing,
		-- blasting whoever is in front of them, and the recoil throws THEM backward
		color = Color3.fromRGB(240, 180, 60),
		desc = "TOO SPICY: the nearest enemy gets a ghost-pepper taco. 1.5 s later they breathe FIRE the way they face (blasting their friends) and the recoil throws them backward. 2 tacos.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Fire", equip = "Equip" },
		bot = { use = "self" },
	},
	Sushi = {
		tool = "Sushi", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.1, dash = 12, width = 3.2, knock = 40, lift = 0.3,
		-- FILLET: a sushi chef's slice. You dash 12 studs straight ahead, and everyone you cut through is split off
		-- to the LEFT or RIGHT, whichever side of the blade they were on
		color = Color3.fromRGB(255, 130, 90),
		desc = "FILLET: dash 12 studs straight ahead like a sushi chef's knife. Everyone you slice through is split off to the LEFT or RIGHT. 2 slices.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "SwordHit", equip = "Equip" },
		bot = { use = "self" },
	},
	Pretzel = {
		tool = "Pretzel", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 24, duration = 6, rope = 7, pull = 12, maxPull = 70,
		-- TIED IN A KNOT: the 2 nearest enemies get tied together with a salty pretzel rope for 6 s. They can't get more
		-- than 7 studs apart: knock one away and the other is DRAGGED after them. (Only one near? They're tied to a post.)
		color = Color3.fromRGB(190, 120, 50),
		desc = "TIED IN A KNOT: the 2 nearest enemies are tied together for 6 s. Knock one off and the other gets DRAGGED after them!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Chain", equip = "Equip" },
		bot = { use = "self" },
	},
	Bellows = {
		tool = "Bellows", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 18, pump = 1.6, floatUp = 3, zip = 1.6, turn = 0.25, speed = 42, zipUp = 6,
		-- RASPBERRY: pump the nearest enemy full of air. They puff up and float helplessly for 1.6 s... then you let go
		-- and they ZIP around wildly like a let-go balloon, changing direction every quarter second
		color = Color3.fromRGB(160, 100, 60),
		desc = "RASPBERRY: pump the nearest enemy full of air until they float... then let go: they ZIP around wildly like a let-go balloon. 2 pumps.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v182 batch AE2 (lead #17) =====
	Flute = {
		tool = "Flute", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 6, linger = 2, step = 1.6, maxPts = 40, width = 2.4, ride = 32, fling = 44, flingLift = 0.45,
		-- MELODY LINE: play a tune and for 6 s you draw a glowing line of music notes on the ground wherever you walk.
		-- Any enemy who steps on it is swept back along the line to where you STARTED and flung off the end. Start at an edge!
		color = Color3.fromRGB(200, 220, 255),
		desc = "MELODY LINE: for 6 s you draw a line of music notes wherever you walk. Enemies who touch it are swept back to where you STARTED and flung off the end. Start at an edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "self" },
	},
	Microscope = {
		tool = "Microscope", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- OUTBREAK: set the microscope down. The first enemy who comes close catches a germ: every 1.2 s they COUGH
		-- (a hop in a random direction), and it's CONTAGIOUS: anyone who gets near a sick enemy catches it too
		place = { kind = "microscope", ahead = 4, armTime = 0.5, life = 14, reach = 8, sick = 5, cough = 1.2, coughKnock = 24, coughLift = 0.35, spread = 5, scale = 3.2, maxPerOwner = 1 },
		color = Color3.fromRGB(120, 230, 120),
		desc = "OUTBREAK: the first enemy near the microscope catches a germ and COUGHS every 1.2 s (hopping in random directions). It's contagious: anyone who gets close catches it too!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Coconut = {
		tool = "Coconut", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, ahead = 5, life = 8, grow = 0.6, reach = 7, every = 0.9, fall = 0.35, knock = 30, lift = 0.4,
		-- PALM TREE: plant the coconut and a palm tree shoots up in front of you. For 8 s, whoever stands under it
		-- gets BONKED by falling coconuts, one every 0.9 s
		color = Color3.fromRGB(140, 90, 50),
		desc = "PALM TREE: a palm tree shoots up in front of you. For 8 s, whoever stands under it gets BONKED by falling coconuts!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Pan", equip = "Equip" },
		bot = { use = "self" },
	},
	Waffle = {
		tool = "Waffle", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, waffles = 4, each = 1.6, gap = 0.3, knock = 40, lift = 0.2,
		-- SHORT STACK: a stack of waffles grows under the nearest enemy, lifting them up one waffle at a time... then the
		-- whole tower TOPPLES and they fall off the top, away from you. A hit knocks them off early
		color = Color3.fromRGB(235, 175, 70),
		desc = "SHORT STACK: 4 waffles stack up under the nearest enemy, lifting them higher and higher... then the tower TOPPLES and they fall off the top. 2 waffles.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	Tetherball = {
		tool = "Tetherball", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- WIND UP: plant the pole and smack the ball. It swings round the pole, and every lap the rope wraps shorter,
		-- so the ball goes FASTER and hits HARDER (28 -> 46) until it's all wound up
		place = { kind = "tetherball", ahead = 4, armTime = 0.3, life = 8, spin = 6.5, r0 = 9, r1 = 2.5, v0 = 18, v1 = 34, height = 3, hitR = 2.6, knock0 = 28, knock1 = 46, lift = 0.35, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 220, 40),
		desc = "WIND UP: the ball swings round the pole, and every lap the rope wraps shorter, so it goes FASTER and hits HARDER until it's all wound up!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "BatHit", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v184 batch AF1 (lead #17) =====
	SnowShovel = {
		tool = "Snow Shovel", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 4, reach = 5.5, width = 3.5, blade = 3.5, knock = 22, lift = 0.3,
		-- PLOW: for 4 s you're a snowplow. Everyone in front of your shovel piles up on the blade and gets pushed along
		-- WITH you wherever you walk. Walk them to the edge, then give them a final shove
		color = Color3.fromRGB(80, 160, 255),
		desc = "PLOW: for 4 s everyone in front of your shovel piles up on the blade and gets pushed along WITH you. Walk them to the edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "SnowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	Rollerblade = {
		tool = "Rollerblade", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, duration = 6, span = 2.2, reach = 3.6, cd = 0.8, knock = 36, lift = 0.3,
		-- HIP CHECK: roller derby! For 6 s, any enemy who comes up right beside you gets HIP-CHECKED out sideways.
		-- Skate past them, close
		color = Color3.fromRGB(255, 80, 160),
		desc = "HIP CHECK: roller derby! For 6 s, any enemy who comes up right beside you gets HIP-CHECKED out sideways. Skate past them close!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Punch", equip = "Equip" },
		bot = { use = "self" },
	},
	Gumdrop = {
		tool = "Gumdrop", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, flight = 0.35, duration = 6, mult = 2, front = 0.6,
		-- SWEET SPOT: a sticky gumdrop lands on the nearest enemy's BACK for 6 s. Hits from behind them (that push them
		-- the way they're facing) knock 2x; hits from the front only 0.6x. Get round behind them
		color = Color3.fromRGB(90, 220, 110),
		desc = "SWEET SPOT: a gumdrop sticks to the nearest enemy's BACK for 6 s. Hit them from BEHIND for 2x knockback (from the front only 0.6x). 2 gumdrops.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Harp = {
		tool = "Harp", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- STRINGS: set the harp down and 5 glowing strings fan out 16 studs in front of it for 10 s. Any enemy who crosses
		-- a string gets PLUCKED: it twangs and throws them back across it
		place = { kind = "harp", ahead = 3, armTime = 0.5, life = 10, strings = 5, fan = 40, length = 16, knock = 34, lift = 0.35, scale = 3.0, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 215, 90),
		desc = "STRINGS: 5 glowing harp strings fan out in front of the harp for 10 s. Anyone who crosses a string gets PLUCKED back across it!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whip", equip = "Equip" },
		bot = { use = "self" },
	},
	Unicycle = {
		tool = "Unicycle", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.15, length = 30, speed = 24, bumpR = 3.5, knock = 30, lift = 0.4,
		-- TIGHTROPE: a tightrope shoots out 30 studs ahead and you ride across it on the unicycle, even over a gap to
		-- the next pillar. Anyone standing on the line gets bumped off. A hit knocks you off the rope
		color = Color3.fromRGB(230, 60, 60),
		desc = "TIGHTROPE: a tightrope shoots 30 studs ahead and you ride across it on the unicycle, even over gaps. Anyone in the way gets bumped off. 2 ropes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v185 batch AF2 (lead #17) =====
	OrigamiCrane = {
		tool = "Origami Crane", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 26, cranes = 5, circle = 1.0, gap = 0.35, knock = 16, last = 30,
		-- FLOCK: 5 paper cranes circle over the nearest enemy... then dive at them one by one, each from a DIFFERENT
		-- direction, knocking them every which way. The last one hits hardest
		color = Color3.fromRGB(255, 120, 150),
		desc = "FLOCK: 5 paper cranes circle the nearest enemy, then dive at them one by one from 5 different directions. The last one hits hardest! 2 flocks.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Flap", hit = "Whip", equip = "Equip" },
		bot = { use = "self" },
	},
	Gavel = {
		tool = "Gavel", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, memory = 15, range = 50, sight = 24, windup = 0.8, pin = 1.0, knock = 40, lift = 1.0,
		-- VERDICT: ORDER IN THE COURT! A giant gavel slams down on whoever LAST hit you (from up to 50 studs away), pins
		-- them for 1 s, then bounces them off. Nobody hit you? It finds the nearest enemy
		color = Color3.fromRGB(150, 95, 50),
		desc = "VERDICT: a giant gavel slams down on whoever LAST hit you (up to 50 studs away), pins them, then bounces them off. Revenge! 2 verdicts.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Pan", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	TuningFork = {
		tool = "Tuning Fork", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, radius = 14, keep = 26, every = 0.8, powers = { 10, 15, 22, 32, 46 },
		-- RESONANCE: strike the fork. Everyone near you starts to resonate: 5 pulses push them OUT, IN, OUT, IN... each
		-- one stronger than the last, until the final OUT sends them flying
		color = Color3.fromRGB(200, 210, 230),
		desc = "RESONANCE: everyone near you resonates: 5 pulses push them OUT, IN, OUT, IN, each stronger than the last, until the final one sends them flying!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	Castanets = {
		tool = "Castanets", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.1, duration = 5, reach = 6, rush = 10, mult = 1.8, min = 36, max = 60, lift = 0.35,
		-- OLE!: clack clack, you're a matador for 5 s. Any enemy who RUSHES at you is sidestepped and sent sailing right
		-- past you, 1.8x faster than they came. Stand with your back to the edge
		color = Color3.fromRGB(220, 40, 50),
		desc = "OLE!: for 5 s you're a matador. Any enemy who RUSHES at you gets sidestepped and sent sailing right past you, faster than they came. Back to the edge!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	PaperFan = {
		tool = "Paper Fan", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.15, sight = 18, count = 3, duration = 5, mult = 1.6, fall = 6,
		-- PAPER-LIGHT: snap the fan open and the 3 nearest enemies turn to paper for 5 s. They flutter down slowly
		-- when they fall, and every hit blows them 1.6x as far
		color = Color3.fromRGB(240, 90, 110),
		desc = "PAPER-LIGHT: the 3 nearest enemies turn to paper for 5 s. They flutter down slowly, and every hit blows them 1.6x as far!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v187 batch AG1 (lead #17) =====
	Pancake = {
		tool = "Pancake", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, flight = 0.35, duration = 3, mult = 1.5,
		-- ROLL-UP: flip the pancake onto the nearest enemy and they're ROLLED UP like a crepe for 3 s: stuck where they
		-- stand, and any hit sends them ROLLING along the ground 1.5x as far
		color = Color3.fromRGB(240, 190, 100),
		desc = "ROLL-UP: the nearest enemy gets rolled up in a pancake like a crepe for 3 s: stuck in place, and any hit sends them ROLLING 1.5x as far. 2 pancakes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Snowflake = {
		tool = "Snowflake", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 26, hover = 1.0, beam = 18, width = 2.2, knock = 34, lift = 0.35, selfKnock = 8, selfLift = 1.2,
		-- KALEIDOSCOPE: the giant snowflake spins over the nearest enemy, then fires 6 ice beams out from them in a
		-- star. Anyone standing on a beam is blasted out along it. Crowds hate this one
		color = Color3.fromRGB(180, 230, 255),
		desc = "KALEIDOSCOPE: a giant snowflake spins over the nearest enemy, then fires 6 ice beams out from them in a star. Anyone on a beam is blasted away! 2 flakes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "SnowHit", equip = "Equip" },
		bot = { use = "self" },
	},
	Toilet = {
		tool = "Toilet", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- GOTTA GO: set the toilet down. The nearest enemy suddenly REALLY has to go: they run to it, sit stuck for a
		-- second... then FLUSH! They're shot sky-high. Works on 2 enemies, one after the other
		place = { kind = "toilet", ahead = 4, armTime = 0.5, life = 12, reach = 30, max = 2, run = 20, runTime = 4, arrive = 2.5, sit = 1.2, knock = 30, lift = 2.2, scale = 3.0, maxPerOwner = 1 },
		color = Color3.fromRGB(240, 245, 255),
		desc = "GOTTA GO: the nearest enemy suddenly REALLY has to go: they run to the toilet, sit stuck for a second... then FLUSH! Shot sky-high. Twice!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Bubbles", equip = "Equip" },
		bot = { use = "self" },
	},
	Bathtub = {
		tool = "Bathtub", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- SLOSH: set the bath down and it sloshes back and forth for 8 s: everyone near it is washed one way, then the
		-- other, then back again, a little harder every time
		place = { kind = "bathtub", ahead = 4, armTime = 0.5, life = 10, slosh = 8, every = 1.0, radius = 12, speed = 16, grow = 0.12, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(120, 200, 255),
		desc = "SLOSH: the bath sloshes back and forth for 8 s: everyone near it is washed one way, then the other, harder every time!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Bubbles", equip = "Equip" },
		bot = { use = "self" },
	},
	ServiceBell = {
		tool = "Service Bell", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.1, radius = 16, fuse = 3, knock = 46, lift = 0.5,
		-- LAST CALL: DING! A ring appears round you. Everyone inside has 3 s to get out... DING DING: anyone still
		-- inside gets bounced out hard. Ring it near an edge
		color = Color3.fromRGB(255, 210, 80),
		desc = "LAST CALL: DING! Everyone near you has 3 s to get out of the ring... DING DING: anyone still inside gets bounced out hard! 2 rings.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "PowerUp", equip = "Equip" },
		bot = { use = "self" },
	},
	SaltShaker = {
		tool = "Salt Shaker", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 20, count = 3, duration = 8, chance = 0.5, backfire = 24,
		-- SPILLED SALT: bad luck! Salt flies over the 3 nearest enemies and they're JINXED for 8 s: every item they try
		-- to use has a 50% chance to BACKFIRE: it fizzles (the use is wasted) and blows them backward
		color = Color3.fromRGB(235, 240, 250),
		desc = "SPILLED SALT: bad luck! The 3 nearest enemies are JINXED for 8 s: every item they try has a 50% chance to BACKFIRE and blow them backward. 2 shakes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Shrink", equip = "Equip" },
		bot = { use = "self" },
	},
	Walrus = {
		tool = "Walrus", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 6, taken = 0.4, touch = 3.6, touchCd = 0.6, knock = 34, lift = 0.45,
		-- BLUBBER: for 6 s you're a big blubbery walrus: hits only move you 40%, and anyone who bumps into you
		-- BOUNCES off. Walk into a crowd
		color = Color3.fromRGB(170, 120, 90),
		desc = "BLUBBER: for 6 s you're a big blubbery walrus: hits barely move you (40%), and anyone who bumps into you BOUNCES off!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	RobotArm = {
		tool = "Robot Arm", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- CLAW MACHINE: set the robot arm down. Its claw grabs the nearest enemy, hoists them into the air, swings
		-- them out over the nearest drop... and lets go. 2 prizes. A hit knocks them out of the claw
		place = { kind = "robotArm", ahead = 4, armTime = 0.6, life = 14, reach = 18, max = 2, hoist = 10, carry = 14, grab = 0.4, liftTime = 0.9, carryTime = 1.2, speed = 26, gap = 1.2, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(250, 200, 40),
		desc = "CLAW MACHINE: the robot arm grabs the nearest enemy, hoists them up, swings them out over the nearest drop... and lets go! 2 prizes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Zap", equip = "Equip" },
		bot = { use = "self" },
	},
	MushroomLamp = {
		tool = "Mushroom Lamp", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- TOPSY-TURVY: set the glowing mushroom down. For 8 s, enemies in its glow get everything BACKWARDS: they walk
		-- the opposite way they try to go (and it lasts a moment after they leave). Set it near an edge
		place = { kind = "mushroomLamp", ahead = 3, armTime = 0.5, life = 9, glow = 8, radius = 12, linger = 1.5, mult = 1.0, scale = 3.0, maxPerOwner = 1 },
		color = Color3.fromRGB(230, 60, 60),
		desc = "TOPSY-TURVY: for 8 s, enemies in the mushroom's glow get everything BACKWARDS: they walk the opposite way they try to go!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "GravHum", equip = "Equip" },
		bot = { use = "self" },
	},
	Wheelbarrow = {
		tool = "Wheelbarrow", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 20, duration = 5, minSpeed = 14, speed = 22, steer = 1.0,
		-- RUNAWAY BARROW: the nearest enemy gets plopped into a runaway wheelbarrow for 5 s: it keeps rolling, it WON'T
		-- stop, and it barely steers. A hit sends the barrow rolling the new way
		color = Color3.fromRGB(220, 50, 40),
		desc = "RUNAWAY BARROW: the nearest enemy is plopped into a runaway wheelbarrow for 5 s: it won't stop and it barely steers. 2 barrows.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Llama = {
		tool = "Llama", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- DON'T STAND BEHIND IT: set the llama down. It SPITS at whoever is in front of it, and BUCK-KICKS anyone who sneaks up behind it. 14 s
		place = { kind = "llama", ahead = 3, armTime = 0.5, life = 14, spitRange = 18, spitEvery = 1.4, spit = 24, spitLift = 0.3, kickR = 6, kick = 50, kickLift = 0.7, kickCd = 1.2, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(240, 230, 215),
		desc = "DON'T STAND BEHIND IT: the llama SPITS at anyone in front of it and BUCK-KICKS anyone who sneaks up behind it! 14 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Bagel = {
		tool = "Bagel", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 26, hop = 16, bounces = 6, hopTime = 0.22, knock = 16, grow = 0.2, lift = 0.4,
		-- EVERYTHING BAGEL: it bonks the nearest enemy, then BOUNCES to the next nearest, and the next, up to 6, harder every bounce
		color = Color3.fromRGB(230, 170, 90),
		desc = "EVERYTHING BAGEL: it bonks the nearest enemy, then BOUNCES to the next nearest, and the next... up to 6, harder every bounce! 2 bagels.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	Periscope = {
		tool = "Periscope", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, length = 36, speed = 30, width = 2.8, knock = 26, lift = 2.2,
		-- TORPEDO: a torpedo runs UNDER the floor straight ahead (only its bubble trail shows) and ERUPTS under the first enemy it passes
		color = Color3.fromRGB(250, 210, 40),
		desc = "TORPEDO: fire a torpedo that runs UNDER the floor (only the bubbles show) and ERUPTS under the first enemy it passes! 2 torpedoes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Bubbles", equip = "Equip" },
		bot = { use = "self" },
	},
	Thermos = {
		tool = "Thermos", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, radius = 7, duration = 5, height = 9, rise = 12,
		-- THERMAL: pour out the hot cocoa: a column of hot air rises where you stand for 5 s. Enemies in it float up helplessly, and hits on them go 1.4x
		color = Color3.fromRGB(200, 60, 50),
		desc = "THERMAL: hot cocoa steam makes a column of hot air for 5 s: enemies in it float up helplessly, and hits on them go 1.4x!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Lobster = {
		tool = "Lobster", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 22, flight = 0.35, knock = 20, lift = 0.35,
		-- SNIP SNIP: the lobster pinches the nearest enemy and SNIPS the item in their hand in half: half its uses are gone (a last use is snipped clean)
		color = Color3.fromRGB(230, 60, 50),
		desc = "SNIP SNIP: the lobster pinches the nearest enemy and SNIPS the item in their hand in half! Half its uses, gone. 2 lobsters.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	-- ===== v197 batch AH2+AI (worker b466771e) =====
	Quill = {
		tool = "Quill", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 24, flight = 0.35, knock = 10, missKnock = 16, lift = 0.2,
		-- FORGERY: the quill copies the item in the nearest enemy's hand: you get a 1-use forgery of it (empty-handed? an ink flick instead)
		color = Color3.fromRGB(130, 206, 236),
		desc = "FORGERY: the quill copies the item in the nearest enemy's hand. You get a 1-use forgery of it! 2 forgeries.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whoosh", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Mitten = {
		tool = "Mitten", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 14, hold = 1.5, knock = 46, lift = 0.6,
		-- THUMB WAR: lock thumbs with the nearest enemy: you're BOTH stuck for 1.5 s ("1, 2, 3, 4, I declare a thumb war"),
		-- then you win and fling them. Get hit during the war and it's off
		color = Color3.fromRGB(220, 60, 70),
		desc = "THUMB WAR: lock thumbs with the nearest enemy: you're both stuck for 1.5 s, then you WIN and fling them far! Get hit and it's off.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Punch", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Sprinkler = {
		tool = "Sprinkler", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- TICK-TICK-TICK: set the lawn sprinkler down. Its jet ticks slowly across a fan in front of it (little nudges),
		-- then WHOOSHES back fast and shoves everyone in the way. 9 s
		place = { kind = "sprinkler", ahead = 3, armTime = 0.4, life = 9, range = 16, arc = 140, period = 2.4, slow = 2.0, jetDeg = 11, tick = 9, tickCd = 0.45, sweep = 26, sweepLift = 0.3, scale = 2.6, maxPerOwner = 1 },
		color = Color3.fromRGB(60, 170, 90),
		desc = "TICK-TICK-TICK: the sprinkler's jet ticks across the lawn nudging people, then WHOOSHES back and shoves everyone in the way! 9 s.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Stapler = {
		tool = "Stapler", kind = "throw", uses = 3, cooldown = 0.6, chargeTime = 0.25, minCharge = 0.5,
		-- STAPLE GUN: fires a staple dead straight. Whoever it hits is STAPLED to the floor for 1.2 s (can't move or jump)
		proj = { speedMin = 110, speedMax = 130, gravity = 0, radius = 0.55, life = 1.2, visual = "Staple",
			onHit = "staple", pinTime = 1.2,
			knockMin = 6, knockMax = 8, lift = 0.05, trail = Color3.fromRGB(220, 225, 235), puff = Color3.fromRGB(230, 230, 240) },
		color = Color3.fromRGB(200, 40, 50),
		desc = "STAPLE GUN: fires staples dead straight. Whoever it hits is STAPLED to the floor for 1.2 s: can't move or jump! 3 staples.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Sling", hit = "TrapSnap", equip = "Equip" },
		bot = { range = 40, min = 4, minCharge = 0.5, maxCharge = 0.9 },
	},
	Frog = {
		tool = "Frog", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 18, past = 6, hopTime = 0.6, height = 9, knock = 30, lift = 0.2,
		-- LEAPFROG: you vault in a big hop right over the nearest enemy, and pushing off their head SQUASHES them back the way you came
		color = Color3.fromRGB(90, 190, 70),
		desc = "LEAPFROG: vault right over the nearest enemy! Pushing off their head squashes them back the way you came. 2 hops.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Boing", hit = "Squeak", equip = "Equip" },
		bot = { use = "self" },
	},
	Tent = {
		tool = "Tent", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- POP-UP TENT: set it down: it SPRINGS open with a WHOOMP and launches everyone standing on the spot sky-high.
		-- Then for 8 s its springy walls bounce off anyone who runs into it
		place = { kind = "tent", ahead = 5, armTime = 0.35, life = 8.5, popR = 6, pop = 30, popLift = 1.6, wallR = 4.4, wall = 22, wallLift = 0.4, wallCd = 0.8, scale = 4.4, maxPerOwner = 1 },
		color = Color3.fromRGB(255, 138, 36),
		desc = "POP-UP TENT: it SPRINGS open and launches everyone on the spot sky-high, then its springy walls bounce people off for 8 s!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	Corn = {
		tool = "Corn", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.45, minCharge = 0.35,
		-- KERNEL POP: lob the cob. Wherever it lands it heats up and kernels POP out for 2.4 s, each one bonking someone near
		proj = { speedMin = 45, speedMax = 85, gravity = 65, radius = 0.7, life = 3, visual = "Corn",
			onHit = "kernels", delay = 0.5, popTime = 2.4, popEvery = 0.2, popRadius = 9, popKnock = 14, popLift = 0.5, popCd = 0.6,
			knockMin = 6, knockMax = 8, lift = 0.2, trail = Color3.fromRGB(255, 220, 80), puff = Color3.fromRGB(255, 250, 220) },
		color = Color3.fromRGB(250, 205, 60),
		desc = "KERNEL POP: lob the cob! Where it lands, kernels POP out for 2.4 s and bonk everyone near it. 2 cobs.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "BubblePop", equip = "Equip" },
		bot = { range = 45, min = 12, minCharge = 0.5, maxCharge = 0.9 },
	},
	Shark = {
		tool = "Shark", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 24, circle = 2, jumpClear = 2.4, knock = 42, lift = 0.8,
		-- FIN: dun-dun... a shark fin circles the nearest enemy for 2 s, then CHOMP: a big hit. Jump at the last moment and it misses
		color = Color3.fromRGB(120, 150, 180),
		desc = "FIN: dun-dun... a shark fin circles the nearest enemy for 2 s, then CHOMP! A big hit, unless they JUMP just in time. 2 sharks.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Bubbles", hit = "TrapSnap", equip = "Equip" },
		bot = { use = "self" },
	},
	Ukulele = {
		tool = "Ukulele", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, radius = 16, duration = 4, slow = 0.5, jumpMult = 0.6, pep = 1.15,
		-- ISLAND TIME: a lazy strum: every enemy near you slows down to island time (half speed, low floaty jumps) for 4 s,
		-- and you get a little pep in your step
		color = Color3.fromRGB(230, 160, 80),
		desc = "ISLAND TIME: one lazy strum and every enemy near you moves at HALF speed with tiny jumps for 4 s. You get a little pep! 2 strums.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Drum", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Tumbleweed = {
		tool = "Tumbleweed", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, length = 30, speed = 18, width = 3.4, knock = 24, lift = 0.3,
		-- TUMBLE: a big tumbleweed rolls straight ahead; everyone it rolls over gets TANGLED in it and carried along to the end
		color = Color3.fromRGB(190, 150, 90),
		desc = "TUMBLE: a big tumbleweed rolls straight ahead. Everyone it rolls over gets TANGLED in it and carried along to the end!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Wind", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	Lunchbox = {
		tool = "Lunchbox", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 22, flight = 0.4, knock = 26, lift = 0.4, fullSlow = 0.55, fullTime = 3, dizzyTime = 2,
		-- SNACK ATTACK: it flips open and fires one snack at each of the 3 nearest enemies:
		-- APPLE (bonk), SANDWICH (too full: slow for 3 s), JUICE BOX (squirt in the eyes: dizzy 2 s)
		color = Color3.fromRGB(225, 50, 45),
		desc = "SNACK ATTACK: one snack for each of the 3 nearest enemies: an APPLE bonks, a SANDWICH slows, a JUICE BOX makes them dizzy!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "CanOpen", hit = "Splat", equip = "Equip" },
		bot = { use = "self" },
	},
	Hairbrush = {
		tool = "Hairbrush", kind = "self", uses = 2, cooldown = 1.0, useTime = 0.2, sight = 10, duration = 4, leash = 7, tug = 14, knock = 30, lift = 0.5,
		-- TANGLED: the brush snags in the nearest enemy's hair: for 4 s they can't get more than 7 studs from you
		-- (walk them to the edge!), then you yank it out and they go flying
		color = Color3.fromRGB(240, 140, 190),
		desc = "TANGLED: the brush snags in their hair: for 4 s they can't get away from you (walk them to the edge!), then YANK, they fly. 2 brushes.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Whip", hit = "Pow", equip = "Equip" },
		bot = { use = "self" },
	},
	Panda = {
		tool = "Panda", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, sight = 26, count = 3, speed = 24, chase = 1.8, reach = 2.6, knock = 24, lift = 0.5,
		-- PANDA-MONIUM: 3 baby pandas tumble out and roll after the 3 nearest enemies; each one that catches up bowls them over
		color = Color3.fromRGB(245, 245, 245),
		desc = "PANDA-MONIUM: 3 baby pandas tumble out and roll after the 3 nearest enemies, bowling them over!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Squeak", hit = "Boing", equip = "Equip" },
		bot = { use = "self" },
	},
	Radio = {
		tool = "Radio", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		-- BASS DROP: set the radio down. It builds up for 2.6 s (the rings pulse faster and faster: RUN), then the BASS DROPS:
		-- everyone within 15 is blasted up and away
		place = { kind = "radio", ahead = 3, armTime = 0.3, life = 4, build = 2.6, radius = 15, knock = 38, lift = 1.3, scale = 2.8, maxPerOwner = 1 },
		color = Color3.fromRGB(150, 225, 200),
		desc = "BASS DROP: the radio builds up for 2.6 s (run!), then the BASS DROPS and blasts everyone within 15 up and away!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boom", equip = "Equip" },
		bot = { use = "self" },
	},
	Owl = {
		tool = "Owl", kind = "self", uses = 1, cooldown = 0.5, useTime = 0.2, duration = 10, radius = 9, swoops = 2, gap = 1, carry = 16, hoist = 8, carryTime = 0.8, knock = 12,
		-- NIGHT WATCH: an owl perches on your shoulder for 10 s; the first 2 enemies who come close get SWOOPED:
		-- grabbed in its talons, carried up and out over the side, and dropped
		color = Color3.fromRGB(150, 100, 58),
		desc = "NIGHT WATCH: an owl guards your shoulder for 10 s. The first 2 enemies who get close are SWOOPED up, carried out and dropped!",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Flap", hit = "Flap", equip = "Equip" },
		bot = { use = "self" },
	},
}

-- item id -> Tool name, and Tool name -> id
-- ===== v194 BALLISTICS (Tab, Oct 12 2026; Nguyen: "for a gun or bow it should have 0 drop... stuff you THROW should have drop") =====
-- ONE hand-picked flight table for every item that shoots or throws. Merged into Items[id].proj below, so the server
-- (authoritative hits), the aim arc, every client's projectile visual and the bots all fly the same numbers.
--   speedMin/speedMax: launch speed at no draw / full draw (studs/s)    gravity: pull on the projectile (studs/s^2)
--   assist: how much of the drop the throw corrects for you (Ballistics.aimDir). 1 = it lands exactly where you aim
--           (a straight line to the point for gravity 0). 0.5 = it corrects half the drop, so you aim a bit above.
--   The arc preview always shows the true path (same math), so you can always see where it will land.
Defs.Ballistics = {
	-- STRAIGHT: guns, launchers, magic bolts. 0 drop, flies dead straight to exactly where you aim.
	RocketLauncher = { speedMin = 105, speedMax = 115, gravity = 0, assist = 1, cat = "straight", why = "Self-propelled rocket: flies dead straight, no drop." },
	HarpoonGun = { speedMin = 125, speedMax = 145, gravity = 0, assist = 1, cat = "straight", why = "Gas-fired spear gun on a taut line: straight as a bullet." },
	GrapplingHook = { speedMin = 125, speedMax = 150, gravity = 0, assist = 1, cat = "straight", why = "Claw fired on a cable: straight line to the spot you point at." },
	IceWand = { speedMin = 110, speedMax = 140, gravity = 0, assist = 1, cat = "straight", why = "Magic ice bolt: magic ignores gravity, straight line." },
	StickyHand = { speedMin = 90, speedMax = 130, gravity = 0, assist = 1, cat = "straight", why = "Stretchy toy hand on its string: snaps out in a straight line." },
	Buzzsaw = { speedMin = 80, speedMax = 110, gravity = 4, assist = 1, cat = "straight", why = "Spinning saw blade: gyroscope-flat flight, tiny drop auto-corrected." },
	FireworkRocket = { speedMin = 85, speedMax = 105, gravity = 4, assist = 1, cat = "straight", why = "Firework rocket: self-propelled, a hair of drop, auto-corrected." },
	-- PRECISE: bows and aimed sport shots. A little visible arc for the look, fully corrected (assist 1): aim at the body, hit the body.
	Bow = { speedMin = 60, speedMax = 175, gravity = 12, assist = 1, cat = "precise", why = "Arrow: fast and fin-stabilised. Slight visible arc, fully corrected, so aim at the body and it hits the body." },
	Slingshot = { speedMin = 70, speedMax = 150, gravity = 22, assist = 1, cat = "precise", why = "Rubber-band pebble: a bit more arc than an arrow, still fully corrected." },
	GolfClub = { speedMin = 90, speedMax = 210, gravity = 20, assist = 1, cat = "precise", why = "Driven golf ball: a low fast line drive, corrected." },
	HockeyStick = { speedMin = 70, speedMax = 120, gravity = 10, assist = 1, cat = "precise", why = "Slapshot puck: flat and fast, corrected." },
	Frisbee = { speedMin = 70, speedMax = 110, gravity = 8, assist = 1, cat = "precise", why = "Frisbee: glides flat on its spin, corrected." },
	PaperAirplane = { speedMin = 38, speedMax = 62, gravity = 5, assist = 1, cat = "precise", why = "Paper airplane: slow but glides in a straight line, corrected." },
	BubbleWand = { speedMin = 38, speedMax = 62, gravity = 3, assist = 1, cat = "precise", why = "Bubble: floats on the air, slow and straight." },
	Fireball = { speedMin = 45, speedMax = 95, gravity = 18, assist = 1, cat = "precise", why = "Magic fireball: magic carries it, a gentle sag that is fully corrected." },
	-- MIDDLE: thrown weapons and tools. A real arc, mostly corrected: aim a touch above them at long range.
	ThrowingAxe = { speedMin = 55, speedMax = 105, gravity = 55, assist = 0.75, cat = "middle", why = "Spinning throwing axe: a real but flat arc, aim just above the head at range." },
	Bolas = { speedMin = 55, speedMax = 100, gravity = 55, assist = 0.7, cat = "middle", why = "Weighted hunting rope: spins in a medium arc, lead it a little." },
	Lasso = { speedMin = 55, speedMax = 95, gravity = 40, assist = 0.8, cat = "middle", why = "Rope loop: thrown with a gentle arc, mostly corrected." },
	FishingRod = { speedMin = 50, speedMax = 92, gravity = 60, assist = 0.7, cat = "middle", why = "Cast bobber: the line lobs it out, lead it a little." },
	TeleportPearl = { speedMin = 55, speedMax = 120, gravity = 60, assist = 0.75, cat = "middle", why = "Teleport pearl (ender-pearl style): honest arc, mostly corrected so the landing ring is where you go." },
	PortalPads = { speedMin = 45, speedMax = 95, gravity = 65, assist = 0.7, cat = "middle", why = "Portal pad: tossed flat-ish so it lands near where you point." },
	Toaster = { speedMin = 60, speedMax = 95, gravity = 55, assist = 0.7, cat = "middle", why = "Toast pops out with a spring: a short arc." },
	-- THROWN: snacks and toys. A real throwing arc: aim at the head to hit the body at mid range.
	Snowball = { speedMin = 55, speedMax = 115, gravity = 70, assist = 0.6, cat = "thrown", why = "Packed snowball: light and quick, a small real arc." },
	Dice = { speedMin = 45, speedMax = 85, gravity = 60, assist = 0.55, cat = "thrown", why = "Small hard dice: quick little arc." },
	CrystalShard = { speedMin = 45, speedMax = 85, gravity = 60, assist = 0.55, cat = "thrown", why = "Small crystal: quick little arc." },
	YarnBall = { speedMin = 50, speedMax = 90, gravity = 55, assist = 0.55, cat = "thrown", why = "Yarn ball: light, a normal throwing arc." },
	CottonCandy = { speedMin = 50, speedMax = 88, gravity = 45, assist = 0.55, cat = "thrown", why = "Cotton candy: super light and floaty, gentle arc but slow." },
	Donut = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.55, cat = "thrown", why = "Donut: tossed like a bagel, normal arc." },
	PizzaSlice = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.5, cat = "thrown", why = "Pizza slice: floppy, flutters down, aim above." },
	Pie = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.55, cat = "thrown", why = "Cream pie: the classic lob to the face, aim above." },
	IceCreamCone = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.55, cat = "thrown", why = "Ice cream cone: normal arc." },
	HotPotato = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.55, cat = "thrown", why = "Hot potato: tossed fast so you do not burn your hands, normal arc." },
	Pufferfish = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.5, cat = "thrown", why = "Pufferfish: round and wobbly, aim above." },
	SlimeBlob = { speedMin = 45, speedMax = 85, gravity = 65, assist = 0.45, cat = "thrown", why = "Slime blob: soft and heavy-ish, droops." },
	AlarmClock = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.45, cat = "thrown", why = "Alarm clock: a chunky lob." },
	BeachBall = { speedMin = 52, speedMax = 92, gravity = 45, assist = 0.45, cat = "thrown", why = "Beach ball: big and light, floats slow in a lazy arc." },
	-- HEAVY: heavy objects. Short throws that drop hard: aim well above them.
	Bucket = { speedMin = 50, speedMax = 90, gravity = 65, assist = 0.35, cat = "heavy", why = "Bucket of water: heavy, sloshes down, aim high." },
	Fishbowl = { speedMin = 50, speedMax = 88, gravity = 65, assist = 0.3, cat = "heavy", why = "Glass bowl full of water: heavy, big drop." },
	Watermelon = { speedMin = 40, speedMax = 78, gravity = 70, assist = 0.25, cat = "heavy", why = "Watermelon: heavy, short throw, big drop." },
	KettleBell = { speedMin = 40, speedMax = 75, gravity = 80, assist = 0.2, cat = "heavy", why = "Kettlebell: the heaviest throw, short and dropping hard." },
	-- LOBBED: bombs, mines, potions, jars. Big lobs: throw past the spot, the landing ring shows where it comes down.
	BombBag = { speedMin = 45, speedMax = 85, gravity = 70, assist = 0.35, cat = "lob", why = "Bag of mines: a heavy lob, it lands short unless you throw past the spot." },
	GravityBomb = { speedMin = 45, speedMax = 90, gravity = 60, assist = 0.4, cat = "lob", why = "Grenade-style bomb: real grenade arc." },
	GlueBomb = { speedMin = 45, speedMax = 90, gravity = 65, assist = 0.4, cat = "lob", why = "Glue bomb: grenade arc." },
	SmokeBomb = { speedMin = 45, speedMax = 95, gravity = 70, assist = 0.4, cat = "lob", why = "Smoke grenade: grenade arc." },
	WaterBalloon = { speedMin = 50, speedMax = 92, gravity = 62, assist = 0.4, cat = "lob", why = "Water balloon: wobbly, heavy for its size, droops." },
	SlipperyPotion = { speedMin = 45, speedMax = 90, gravity = 65, assist = 0.45, cat = "lob", why = "Potion bottle: lobbed bottle arc." },
	InkBottle = { speedMin = 50, speedMax = 92, gravity = 60, assist = 0.45, cat = "lob", why = "Ink bottle: lobbed bottle arc." },
	HoneyPot = { speedMin = 50, speedMax = 92, gravity = 65, assist = 0.35, cat = "lob", why = "Clay honey pot: heavy jar, big drop." },
	CaltropBag = { speedMin = 45, speedMax = 85, gravity = 60, assist = 0.4, cat = "lob", why = "Bag of caltrops: scattered with a lob." },
	SnowGlobe = { speedMin = 50, speedMax = 90, gravity = 60, assist = 0.4, cat = "lob", why = "Glass snow globe: dense glass, lobbed." },
	-- AUTO / SPECIAL PATH: turrets aim themselves (exact solve); the Boomerang flies its own loop. Unchanged.
	Boomerang = { speedMin = 26, speedMax = 54, gravity = 0, assist = 1, cat = "auto", why = "Boomerang: flies its own out-and-back loop (Ballistics.boomerangPos), no gravity." },
	Cannon = { speedMin = 92, speedMax = 92, gravity = 60, assist = 1, cat = "auto", why = "Sentry cannon: lobs cannonballs and aims itself with the exact solve." },
	Pinata = { speedMin = 38, speedMax = 38, gravity = 70, assist = 1, cat = "auto", why = "Pinata: bursts candy bombs that aim themselves." },
	BubbleTea = { speedMin = 70, speedMax = 70, gravity = 40, assist = 1, cat = "auto", why = "Bubble Tea: auto-fires boba that aims itself." },
	-- v197 new items
	Stapler = { speedMin = 110, speedMax = 130, gravity = 0, assist = 1, cat = "straight", why = "Staple gun: spring-fired staple, tiny and fast, flies dead straight." },
	Corn = { speedMin = 45, speedMax = 85, gravity = 65, assist = 0.4, cat = "lob", why = "Corn cob: chunky lob, lands short unless you throw past the spot (landing ring shows it)." },
}
for id, b in pairs(Defs.Ballistics) do
	local it = Defs.Items[id]
	local p = it and it.proj
	if p then
		p.speedMin, p.speedMax, p.gravity, p.assist, p.aimCat = b.speedMin, b.speedMax, b.gravity, b.assist, b.cat
	end
end

Defs.ByTool = {}
for id, d in pairs(Defs.Items) do
	d.id = id
	Defs.ByTool[d.tool] = id
end

function Defs.get(id) return Defs.Items[id] end
function Defs.idForTool(tool)
	if not tool then return nil end
	local a = tool:GetAttribute("ItemId")
	if a and Defs.Items[a] then return a end
	return Defs.ByTool[tool.Name]
end

-- Library sound ids (filled from the verified list; every one checked live).
Defs.Sounds = { -- every id checked live in this place (AssetTypeId 3, PreloadAsync Success, TimeLength > 0)
	Equip = { id = "rbxassetid://17208323435", vol = 0.45 },
	Unsheath = { id = "rbxassetid://9119742750", vol = 0.4 },
	BowDraw = { id = "rbxassetid://9125405369", vol = 0.35 },
	BowFire = { id = "rbxassetid://9114000974", vol = 0.55 },
	ArrowHit = { id = "rbxassetid://9113162463", vol = 0.6 },
	SwordSwing = { id = "rbxassetid://9120742729", vol = 0.5 },
	SwordHit = { id = "rbxassetid://9119746598", vol = 0.6 },
	CanOpen = { id = "rbxassetid://6315580910", vol = 0.55 },
	Drink = { id = "rbxassetid://9114172109", vol = 0.5 },
	PowerUp = { id = "rbxassetid://9116422213", vol = 0.45 },
	ShieldUp = { id = "rbxassetid://9116418035", vol = 0.4 },
	ShieldBlock = { id = "rbxassetid://9119072674", vol = 0.5 },
	Swap = { id = "rbxassetid://9116421550", vol = 0.55 },
	HitMarker = { id = "rbxassetid://87437544236708", vol = 0.3 },
	Whoosh = { id = "rbxassetid://9126229490", vol = 0.4 },
	Punch = { id = "rbxassetid://9117969687", vol = 0.6 },
	Pow = { id = "rbxassetid://9117969892", vol = 0.6 },
	Throw = { id = "rbxassetid://9126229490", vol = 0.45 },
	SnowHit = { id = "rbxassetid://9119312304", vol = 0.6 },
	Fire = { id = "rbxassetid://9114446852", vol = 0.5 },
	Boom = { id = "rbxassetid://9117982785", vol = 0.55 },
	Fuse = { id = "rbxassetid://9119165650", vol = 0.4 },
	TrapSnap = { id = "rbxassetid://121048689086757", vol = 0.6 },
	Flap = { id = "rbxassetid://9120776015", vol = 0.45 },
	Sling = { id = "rbxassetid://9119215650", vol = 0.55 },
	Warp = { id = "rbxassetid://9125648137", vol = 0.5 },
	Rocket = { id = "rbxassetid://12222065", vol = 0.5 },
	Pan = { id = "rbxassetid://9125782644", vol = 0.6 },
	BatHit = { id = "rbxassetid://9125380872", vol = 0.6 },
	Pickup = { id = "rbxassetid://17208319162", vol = 0.4 },
	ArrowWhoosh = { id = "rbxassetid://9113166206", vol = 0.35 },
	-- v107 (checked live in this place: AssetTypeId 3, PreloadAsync Success; loudness measured)
	Squeak = { id = "rbxassetid://9125994570", vol = 0.5 }, -- ProSoundEffects squeeze toy, 0.5 s
	Boing = { id = "rbxassetid://2772396665", vol = 0.38 }, -- cartoon jump boing, 0.8 s
	Reel = { id = "rbxassetid://9114452629", vol = 0.6 }, -- ProSoundEffects fishing reel, 1.3 s
	-- v111 (ProSoundEffects, checked live in this place: AssetTypeId 3, PreloadAsync Success)
	Chain = { id = "rbxassetid://9113763590", vol = 0.45 }, -- chain rattle, 0.9 s (grapple)
	Bubbles = { id = "rbxassetid://9112872239", vol = 0.5 }, -- small bubbles pop, 0.8 s
	BubblePop = { id = "rbxassetid://9113263647", vol = 0.45 }, -- balloon pop, 0.5 s
	Wind = { id = "rbxassetid://9114374049", vol = 0.5 }, -- airy whooshes, 2.2 s
	GravHum = { id = "rbxassetid://9125550012", vol = 0.4 }, -- slow pulsing energy hum (stopped when the well pops)
	Zap = { id = "rbxassetid://9114237487", vol = 0.45 }, -- v112 electric arcing (Lightning Staff)
	Thunder = { id = "rbxassetid://9126082854", vol = 0.35 }, -- v112 synth thunder crack
	Whip = { id = "rbxassetid://9113611449", vol = 0.5 }, -- v113 light whip crack (Lasso)
	Splat = { id = "rbxassetid://9117283181", vol = 0.55 }, -- v113 watery splat (Glue Bomb)
	Shrink = { id = "rbxassetid://9117869243", vol = 0.5 }, -- v113 power down (Shrink Ray)
	Drum = { id = "rbxassetid://9125514370", vol = 0.35, speed = 0.9 }, -- v113 tom drum single hit, -10 LUFS peak (Thunder Drum)
}

-- Uploaded animation ids per rig type (R6 kit morphs, R15 normal avatars and bots). Filled at build time.
Defs.Anims = {
	R6 = {
		BatSwing = "rbxassetid://97756526655747",
		BowDraw = "rbxassetid://114205185379393",
		BowEquip = "rbxassetid://73413276146504",
		BowFire = "rbxassetid://126057539544937",
		BowIdle = "rbxassetid://84818351078376",
		BoxIdle = "rbxassetid://99341584175309",
		Drink = "rbxassetid://111889892023887",
		FeatherUse = "rbxassetid://85823298184446",
		GunEquip = "rbxassetid://95659442714361",
		GunFire = "rbxassetid://86895644613558",
		GunIdle = "rbxassetid://86409604307242",
		HammerSlam = "rbxassetid://131566131220537",
		HoldEquip = "rbxassetid://116284602648909",
		HoldIdle = "rbxassetid://99102198505126",
		LBowDraw = "rbxassetid://116936649256584",
		LBowEquip = "rbxassetid://103897330877436",
		LBowFire = "rbxassetid://108886293338625",
		LBowIdle = "rbxassetid://123584864271717",
		LSlingDraw = "rbxassetid://74697180944556",
		LSlingEquip = "rbxassetid://131684113063779",
		LSlingFire = "rbxassetid://137612276608781",
		LSlingIdle = "rbxassetid://77104442528547",
		Punch = "rbxassetid://134346064154728",
		ShieldBlock = "rbxassetid://113520980641499",
		ShieldEquip = "rbxassetid://103764976381160",
		ShieldIdle = "rbxassetid://106660350106837",
		SpearIdle = "rbxassetid://97088117549244",
		SpearThrust = "rbxassetid://135569406444629",
		SwordEquip = "rbxassetid://139698509123743",
		SwordIdle = "rbxassetid://106947771345217",
		SwordSlash1 = "rbxassetid://133036783858316",
		SwordSlash2 = "rbxassetid://93294264712633",
		ThrowCharge = "rbxassetid://139665218779670",
		ThrowEquip = "rbxassetid://98078565840178",
		ThrowIdle = "rbxassetid://73917839781222",
		ThrowRelease = "rbxassetid://137534543761710",
	},
	R15 = {
		BatSwing = "rbxassetid://100194392427498",
		BowDraw = "rbxassetid://73430009201432",
		BowEquip = "rbxassetid://115805305186887",
		BowFire = "rbxassetid://110752903287156",
		BowIdle = "rbxassetid://104960996395535",
		BoxIdle = "rbxassetid://94968178337669",
		Drink = "rbxassetid://73808426274908",
		FeatherUse = "rbxassetid://126477690203894",
		GunEquip = "rbxassetid://102964363182835",
		GunFire = "rbxassetid://125909131951950",
		GunIdle = "rbxassetid://140502715542680",
		HammerSlam = "rbxassetid://114993850618247",
		HoldEquip = "rbxassetid://101880291586314",
		HoldIdle = "rbxassetid://110555180261912",
		LBowDraw = "rbxassetid://108814945239666",
		LBowEquip = "rbxassetid://79883811049932",
		LBowFire = "rbxassetid://94498829118503",
		LBowIdle = "rbxassetid://124093300934869",
		LSlingDraw = "rbxassetid://123496476127542",
		LSlingEquip = "rbxassetid://96924022542945",
		LSlingFire = "rbxassetid://134652239028077",
		LSlingIdle = "rbxassetid://138759861750269",
		Punch = "rbxassetid://83016303915761",
		ShieldBlock = "rbxassetid://104350781607690",
		ShieldEquip = "rbxassetid://96074295898778",
		ShieldIdle = "rbxassetid://114624412729470",
		SpearIdle = "rbxassetid://76519316906783",
		SpearThrust = "rbxassetid://72605161886030",
		SwordEquip = "rbxassetid://87901736652688",
		SwordIdle = "rbxassetid://133551626001931",
		SwordSlash1 = "rbxassetid://104993169141017",
		SwordSlash2 = "rbxassetid://107278817280429",
		ThrowCharge = "rbxassetid://91900084482488",
		ThrowEquip = "rbxassetid://82215949422261",
		ThrowIdle = "rbxassetid://76970815065310",
		ThrowRelease = "rbxassetid://109822983715711",
	},
}

-- v192 (Nguyen 10:49 AM Oct 12): SHORT one-line descriptions, used ONLY by the hover tooltip (BackpackUI).
-- The long desc above stays for everything else. Max ~45 chars each, one per item id.
Defs.ShortDesc = {
	Bow = "Hold to draw, let go to shoot",
	Sword = "Swing to knock people back",
	EnergyDrink = "Run faster and jump higher",
	Shield = "Nothing can push or move you",
	Swapper = "Swap places with who you aim at",
	Snowball = "Small pushes, chain them",
	Fireball = "Explodes and blasts everyone near",
	KnockbackStick = "Big smacks that send them flying",
	TeleportPearl = "Throw it, teleport where it lands",
	BaseballBat = "Wide home-run swing",
	BoxingGlove = "Lunge forward and punch",
	Slingshot = "Quick little pebble shots",
	Feather = "Float down slow and flap in the air",
	FryingPan = "Bonk them, block shots from the front",
	BearTrap = "Whoever steps on it gets stuck",
	TNT = "Drop it, it blows everyone away",
	RocketLauncher = "Rockets that explode on hit",
	GoldenApple = "Hits push you half as far",
	ThrowingAxe = "Heavy spinning axe throw",
	BananaPeel = "Whoever steps on it slips away",
	Spear = "Long-reach poke",
	Hammer = "Slam: knocks everyone around you",
	SmokeBomb = "Smoke cloud hides you",
	IceWand = "Frost bolts that slow them",
	Boomerang = "Hits going out and coming back",
	FishingRod = "Hook someone and yank them in",
	RubberChicken = "Bonks that pop people up high",
	JumpPad = "Step on it to launch far",
	GrapplingHook = "Shoot it and reel yourself over",
	GravityBomb = "Pulls everyone in, then pops them out",
	BubbleWand = "Trap someone in a floating bubble",
	WindFan = "Blow everyone in front away",
	Magnet = "Steal their item, pull them in",
	PortalPads = "Two portals: walk in one, out other",
	LightningStaff = "Lightning that jumps to people near",
	MirrorShield = "Bounces shots back at the shooter",
	Lasso = "Rope someone and drag them",
	ShrinkRay = "Make them tiny: hits send them far",
	GlueBomb = "Glue puddle: slow, no jumping",
	ThunderDrum = "Shockwave stuns and knocks back",
	BalloonBunch = "Balloons float you across gaps",
	DecoyDummy = "Fake you that bots chase",
	Cannon = "Auto-cannon fires at enemies",
	Trampoline = "Bounce higher and higher",
	FreezeRay = "Freeze them, then shatter the ice",
	HoneyPot = "Sticky hands: they can't use items",
	CloudJar = "A cloud you can stand on",
	Hourglass = "Rewind to where you were 3 s ago",
	WreckingBall = "Heavy swing that breaks Shields",
	PogoStick = "Bounce fast, stomp people",
	RocketBoots = "Jump ahead and slam down",
	Pinata = "Bursts into candy bombs",
	BeeHive = "Bees chase and sting enemies",
	Anvil = "Drop an anvil on someone",
	SpringBoxingGlove = "Punch trap for whoever walks by",
	SlipperyPotion = "Ice patch: everyone slides",
	MagicCarpet = "Fly straight over the gap",
	TornadoCloud = "Tornado flings anyone it touches",
	Megaphone = "Scare people into running away",
	Kite = "Glide far across the gap",
	InkBottle = "Splatter their screen with ink",
	GhostPotion = "Go almost invisible",
	BowlingBall = "Bowl people over",
	HotPotato = "Sticks on them, then explodes",
	Jetpack = "Rocket blasts the way you look",
	Umbrella = "Shove people, block shots, float",
	SnowGlobe = "A dome nobody can get in or out",
	Bubblegum = "Gum bubble bounces people off",
	YoYo = "Knocks away, then pulls them back",
	GravityRemote = "Low gravity: hits send them farther",
	MysteryBox = "Random surprise power",
	Boombox = "Each beat bumps people away",
	CaltropBag = "Spikes that trip people",
	StickyHand = "Their controls go backwards",
	TeleportRemote = "Beam an enemy onto your trap spot",
	Mushroom = "Grow big: hard to move, hit harder",
	Whistle = "Freeze! Whoever moves gets blasted",
	Lantern = "Remove enemy buffs and your curses",
	Buzzsaw = "Saw blade bounces off walls",
	SpringShoes = "Extra jumps in the air",
	Bolas = "Wraps legs, they fall over",
	Drill = "Drill pushes them back step by step",
	Pie = "Pie in the face knocks their item away",
	LeafBlower = "Suck them in, then blast them",
	WaterBalloon = "Soak them: slower, combos hit harder",
	Dice = "Roll: higher number, bigger blast",
	FireworkRocket = "Ride them up, then boom",
	ClockBomb = "Freezes everyone nearby in time",
	Plunger = "Grab someone and throw them",
	HarpoonGun = "Skewer and carry someone",
	ToyHammer = "3 bonks in a row = home run",
	CrystalShard = "Crystal wall bursts out and launches",
	PaintBucket = "Paint trail: you zoom, they slow",
	ChiliPepper = "You're on fire, burn anyone close",
	IceCreamCone = "3 scoops on their head tip them over",
	SpikedShell = "Hunts the farthest enemy",
	Gong = "Nobody near can use items",
	MagnifyingGlass = "Sun beam heats them up till they pop",
	Watermelon = "Splash and slices fly out",
	FishingNet = "Catch shots and keep the item",
	ConfettiCannon = "Blast them, rocket yourself back",
	Anchor = "Chain yourself here, it hauls you back",
	RubberDuck = "Everyone waddles to the duck",
	CactusPot = "Cactus pricks anyone who touches it",
	GardenRake = "Step on it: whack, now dizzy",
	DiscoBall = "Forces everyone under it to dance",
	Toaster = "Toast shots in a spread",
	PaperAirplane = "Flies through shields and people",
	RollingPin = "Flatten them so they roll away",
	Sponge = "Soak up hits, squeeze to blast",
	Pufferfish = "Puff them up so they float away",
	HockeyStick = "Puck bounces between people",
	UFOToy = "Beam them up and steer them",
	ParachutePack = "Saves you once if you fall",
	TennisRacket = "Smack people, hit shots back",
	Snail = "Slow snail chases and explodes",
	Jelly = "Catches you if you get knocked",
	Popsicle = "Your other items get +1 use",
	Lightbulb = "Blinds anyone looking at you",
	BubbleTea = "Auto-shoots boba at enemies",
	SprayCan = "Sneezes push them back",
	Trumpet = "Sound ring knocks people over",
	BombBag = "Land mine for the first enemy",
	PinballFlipper = "Flips anyone who comes close",
	MushroomPad = "Launch onto someone and stomp",
	Bell = "Slam whoever hit you last",
	PizzaSlice = "Cheese yanks two people together",
	WaterGun = "Water push that keeps building",
	FeatherDuster = "Sweep everyone sideways",
	TreasureChest = "Fake chest chomps an enemy",
	Snowman = "Stay near it and you freeze",
	Frisbee = "Comes back to you if it hits",
	SlimeBlob = "Slime makes them hop randomly",
	RainCloud = "Rain cloud chases, then zaps",
	Cupcake = "People you bump stick to you",
	HairDryer = "Float them over the void",
	KettleBell = "Ball and chain: slow, can't fly",
	RollerSkate = "Skate fast and ram people",
	FlySwatter = "Swat people down or squash them",
	BirthdayCake = "Candle flames circle and burn",
	Sunflower = "Hit harder, get hit less near it",
	Pillow = "Puts them to sleep",
	AlarmClock = "Using items jolts them away",
	CrystalBall = "Dodge the next hit",
	SpinningTop = "Spins everyone, then flings them",
	Cymbals = "Crash! Their items recharge slower",
	MagicWand = "Their hits backfire on them",
	Lollipop = "Hypnotize them to copy your steps",
	PiggyBank = "Wait longer, hit harder",
	ChessKnight = "L-shaped hop and stomp",
	TopHat = "Vanish, then pop out in a blast",
	TrafficCone = "Tape that trips people",
	Spyglass = "Mark someone: they fly farther",
	Vacuum = "Suck up traps and shots, blast back",
	LavaLamp = "Lobs lava blobs at enemies",
	BowlingPin = "Knock one down, they all fall",
	ToyRobot = "Marches and bulldozes people",
	Shovel = "Tunnel under them and launch",
	Saxophone = "Catchy riff spreads, then blasts",
	GlowStick = "Light trail zaps anyone who touches",
	HotDog = "Mustard belt carries enemies off",
	Bucket = "Bucket on head: they can't aim",
	TeddyBear = "Teddy takes your next hit",
	FoamFinger = "Every hit you land gets stronger",
	Accordion = "Squeeze people at your sides",
	WateringCan = "Beanstalk lifts you up high",
	FireExtinguisher = "Foam shoves them, pushes you back",
	Guitar = "Shockwave line launches people",
	Wrench = "Make enemy gadgets work for you",
	Donut = "Eats their next item",
	Skateboard = "Whoever steps on it rides away",
	Pumpkin = "They're your prey: your hits fly far",
	Fishbowl = "No items, and their hotbar shuffles",
	GolfClub = "Longer drive, harder hit",
	PaintRoller = "Flatten them: hits send them far",
	Mailbox = "Send them back to where they were",
	CoffeeMug = "Your items recharge twice as fast",
	ButterflyNet = "Steal their power-up",
	Seashell = "Wave surfs everyone away",
	Pickaxe = "Chance of a huge critical hit",
	Tambourine = "Skips along, bonking people",
	Crab = "Pinched people can only walk sideways",
	Battery = "Run to charge, touch to zap",
	Sandwich = "Layers block hits for you",
	SatelliteDish = "Your shots curve to enemies",
	CuckooClock = "Save up hits, they all land at once",
	Pitchfork = "Toss them over your head",
	Penguin = "Bodyguard belly-slides enemies",
	Pinwheel = "Wind arm sweeps around",
	Candle = "Map goes dark except for you",
	FireflyJar = "Glowing bridge over the gap",
	HotAirBalloon = "Float and drop sandbags",
	GumballMachine = "Shoots random gumballs",
	IceSkate = "Spin and send attackers away",
	Catapult = "Flings the first enemy into the sky",
	Teapot = "Everyone near has to sit",
	Octopus = "Grabs an enemy, throws to the edge",
	CottonCandy = "They zoom off, then fall asleep",
	Tuba = "Pull them in, then blast them",
	RubiksCube = "Everyone near swaps places",
	Kazoo = "Giggles freeze them up",
	HamsterBall = "Bounce back from the edge",
	ToyTrain = "Train hooks enemies, then derails",
	Dartboard = "Hits fly them onto the dartboard",
	Lighthouse = "Beam freezes and weakens them",
	YarnBall = "Ties two enemies together",
	Hedgehog = "Kick a spiky ball at them",
	Popcorn = "Each jump landing blasts people near",
	Xylophone = "Musical chairs: no spot, blasted",
	Lawnmower = "Mows a spiral, knocking people",
	Volcano = "Erupts, then leaves a hot lava pool",
	Sombrero = "Can't be slowed, frozen or stunned",
	Scarecrow = "Turn your back on it and get spooked",
	FireHydrant = "Water jets hose people away",
	Harmonica = "Their hits only push half as far",
	RockingHorse = "Kicks anyone behind you",
	Cauldron = "Turns enemies into frogs",
	FlamingoFloat = "Hits just bounce you up",
	BeachBall = "Jump and throw for a big spike",
	Snowboard = "Turns spray snow that shoves",
	TreasureMap = "Race to the X for power hits",
	WindupMouse = "Mouse zips and flips enemies",
	Maracas = "Hit on the beat to hit harder",
	TikiTorch = "Fire ring traps them, then blasts",
	Bagpipes = "Spin someone and let go",
	TotemPole = "Three spirit attacks",
	Igloo = "Trap them in an igloo, then burst",
	ToyShip = "Ship fires cannons sideways",
	Windsock = "Wind blows them, keeps turning",
	Chopsticks = "Lift them up and slam them down",
	Bonsai = "Grows, then whips the first enemy",
	Gramophone = "Your hits echo and hit again",
	RotaryPhone = "Hits on you hit someone else",
	Ladder = "Falls over and pins people",
	Mop = "Sweeps everyone into one pile",
	Seesaw = "You land, they fly up",
	Jukebox = "Enemies bump each other apart",
	PaperLantern = "Hits on them spark everyone near",
	Banjo = "String twangs anyone who touches",
	KayakPaddle = "Dodge roll, can't be hit",
	WishingWell = "Enemies fall in, then shoot out",
	SnowCone = "Snowball rolls up enemies",
	TrafficLight = "Green: they go. Red: they stop",
	CroquetMallet = "Hits chain like billiard balls",
	FortuneCookie = "Arrow shows where they'll fly",
	Metronome = "Pendulum swats people",
	Microphone = "Simon says: hop, spin, back up",
	Hoverboard = "Hover over gaps, zap people",
	Sled = "Yanks an enemy over your head",
	Telescope = "Farther hits knock harder",
	Dynamite = "Fuse chases an enemy, then boom",
	MagicLamp = "Genie carries them, then drops",
	Horseshoe = "Hit streak: each hit stronger",
	Trident = "Throw it, it drags people back",
	Stopwatch = "Save hits, they land at the ding",
	Hula = "Hoop makes them wobble around",
	Didgeridoo = "Rumble shoves people randomly",
	Trophy = "Enemies run to fetch the trophy",
	Scooter = "Faster you go, harder you ram",
	Abacus = "Lines enemies up in a row",
	Typewriter = "Keys fire, then slam them sideways",
	Crown = "Enemies crowd the king, then boom",
	Dreamcatcher = "Catches shots and fires them back",
	Pinecone = "Bonk one, seeds hit 3 more",
	Shuriken = "Teleport behind them and backstab",
	Easel = "Hit 1, 2, 3 in order to hit harder",
	Raygun = "Two enemies crash into each other",
	Nunchucks = "Fast hits, then a big finish",
	Violin = "Longer they listen, bigger the blast",
	Compass = "Hits send them sideways",
	Pineapple = "Conga line follows your path",
	Snorkel = "Enemies who jump get dunked",
	Hammock = "Rocks them to sleep, then flips",
	Joystick = "Flips enemies to your other side",
	Acorn = "Squirrel chases and nips them",
	Burger = "Burger layers fly at an enemy",
	Piano = "Keys light up and surf them away",
	Taco = "Enemy breathes fire on friends",
	Sushi = "Dash and slice through people",
	Pretzel = "Ties two enemies together",
	Bellows = "Inflate them so they zip around",
	Flute = "Note trail sweeps enemies off",
	Microscope = "Germs make them cough and hop",
	Coconut = "Palm tree drops coconuts",
	Waffle = "Waffle tower lifts and topples them",
	Tetherball = "Ball swings faster each lap",
	SnowShovel = "Pile them up and push them",
	Rollerblade = "Hip check anyone beside you",
	Gumdrop = "Hits from behind knock 2x",
	Harp = "Strings pluck anyone who crosses",
	Unicycle = "Ride a tightrope over gaps",
	OrigamiCrane = "Paper cranes dive at an enemy",
	Gavel = "Smash whoever last hit you",
	TuningFork = "Pulses push them out and in",
	Castanets = "Sidestep anyone who rushes you",
	PaperFan = "Turn enemies to paper: fly farther",
	Pancake = "Roll them up: hits send them rolling",
	Snowflake = "Ice beams blast out in a star",
	Toilet = "Enemy runs to it and gets flushed",
	Bathtub = "Water washes people back and forth",
	ServiceBell = "Leave the ring or get bounced out",
	SaltShaker = "Jinx 3 enemies: their items backfire",
	Walrus = "Hard to move, people bounce off",
	RobotArm = "Claw grabs an enemy, drops off edge",
	MushroomLamp = "Enemies walk backwards",
	Wheelbarrow = "Enemy stuck in a runaway barrow",
	Llama = "Spits in front, kicks behind",
	Bagel = "Bounces from enemy to enemy",
	Periscope = "Underground torpedo erupts under them",
	Thermos = "Hot air floats enemies up",
	Lobster = "Snips their item's uses in half",
	-- v197
	Quill = "Forge a 1-use copy of their item",
	Mitten = "Thumb war: both stuck, then you fling",
	Sprinkler = "Jet ticks across, whooshes back",
	Stapler = "Staple them to the floor",
	Frog = "Leap over them and squash them back",
	Tent = "Springs open, launches the spot",
	Corn = "Lands, kernels pop and bonk people",
	Shark = "Fin circles them, then CHOMP",
	Ukulele = "Enemies near you go half speed",
	Tumbleweed = "Rolls ahead, carries who it hits",
	Lunchbox = "3 snacks: bonk, slow, dizzy",
	Hairbrush = "Leash them close, then yank",
	Panda = "3 baby pandas roll and bowl them",
	Radio = "Builds up, then the BASS DROPS",
	Owl = "Owl swoops the first 2 who get close",
}

-- ===== v200 SELF-AFFECT (Nguyen 4:42 PM Oct 12: "if they place it down and the player hits it or lands on it, it should
-- affect the player too"; 5:04 PM: "skip the hits me too if it's a area AOE"). Plan: work/rbx/SELF-AFFECT-PLAN.md.
-- "grace"  = placed trap / zone: hits its owner too, but never in the first SelfGrace s after placing, and not until the
--            owner has stepped out of it once (SelfLeaveR below, else the zone's own radius + 1.5, 4..12 studs).
-- "hunter" = chases enemies only (target choice unchanged), but its boom / bump catches the owner (same grace rule).
-- "blast"  = area that lands away from you: hits you if you're in it (no grace; a shot needs 0.2 s of flight first).
-- Items not listed behave exactly as before (shots, self-buffs, targeted, melee, and the auras centred on you).
Defs.SelfGrace = 1.0
Defs.SelfAffect = {
	-- A
	BananaPeel = "grace", Bathtub = "grace", BearTrap = "grace", BombBag = "grace", Bonsai = "grace", Boombox = "grace",
	BowlingPin = "grace", CactusPot = "grace", CaltropBag = "grace", Catapult = "grace", Cauldron = "grace", ClockBomb = "grace",
	Coconut = "grace", Corn = "grace", Crab = "grace", DecoyDummy = "grace", DiscoBall = "grace", FireHydrant = "grace",
	GardenRake = "grace", GlueBomb = "grace", Gong = "grace", Hammock = "grace", Harp = "grace", HotDog = "grace",
	Jukebox = "grace", Lawnmower = "grace", Lighthouse = "grace", Llama = "grace", Metronome = "grace", Microscope = "grace",
	MushroomLamp = "grace", Piano = "grace", Pinata = "grace", PinballFlipper = "grace", Pinwheel = "grace", Radio = "grace",
	RubberDuck = "grace", Scarecrow = "grace", Skateboard = "grace", Snowman = "grace", SpinningTop = "grace", SpringBoxingGlove = "grace",
	Sprinkler = "grace", TNT = "grace", Tent = "grace", Tetherball = "grace", Thermos = "grace", ToyRobot = "grace",
	ToyShip = "grace", TrafficCone = "grace", TrafficLight = "grace", TreasureChest = "grace", Typewriter = "grace", Volcano = "grace",
	Windsock = "grace", WishingWell = "grace",
	-- A*
	Igloo = "hunter", RainCloud = "hunter", Snail = "hunter", TikiTorch = "hunter", ToyTrain = "hunter", WindupMouse = "hunter",
	-- B
	Dice = "blast", Dynamite = "blast", Fireball = "blast", GravityBomb = "blast", Ladder = "blast", RocketLauncher = "blast",
	SnowCone = "blast", Snowflake = "blast", Tambourine = "blast", WaterBalloon = "blast", Watermelon = "blast",
}
-- how far the owner must get from it once before it can catch them (0 = timed boom: only the 1 s grace applies)
-- (v200 also raised 6 bot.min throw ranges so bots stay out of their own blast: GravityBomb 14->19, WaterBalloon 6->10,
-- Dice 10->15, Watermelon 8->10, BombBag 8->10, Corn 6->12)
Defs.SelfLeaveR = { TNT = 0, ClockBomb = 0, Radio = 0, Pinata = 0, Cauldron = 0, DecoyDummy = 0, BombBag = 8 }
for id, v in pairs(Defs.SelfAffect) do
	local it = Defs.Items[id]
	if it then
		it.selfAffect = v
		it.selfLeaveR = Defs.SelfLeaveR[id]
	end
end

return Defs
