-- ItemDefs (ItemsV2, Tab lane C2, Oct 14 2026): the 14-item roster of night/ITEMS-REBUILD.md. Nguyen: "DELETE EVERY ITEM
-- AND RESTART ... quality over quantity". Same schema as the v229 table, read by ItemHandler (server engine, unchanged
-- push/hit/cooldown code), ItemClient (input, aim, projectile visuals), BotAI and the ItemsV2 scripts.
-- kind: "charge" hold to draw, release to fire | "throw" hold to wind up, release to throw | "melee" click to swing
--       "self" click to use on yourself | "target" point at someone and click | "place" set it down
--       "meter" (v2) hold to use while its % meter lasts: ReplicatedStorage.SOPMeterItem (Shield, Phoenix Feather, Gust Fan)
-- uses: how many times it works before it is used up (0 = unlimited). Every push number is the v229 tested value of the
-- item it descends from (ITEMS-REBUILD 3.x); nothing hits harder than the Longbow's full draw (56).
-- action / ui.action: the mobile ITEM button icon (night/ICON-IDS.json via ReplicatedStorage.SOPIcons).
-- ui.rarity: the item-giving weight (ItemsV2 ItemGiver: Common 10, Rare 6, Epic 3; the Sword is the starter).
local Defs = {}

Defs.VERSION = 300 -- ItemsV2

Defs.RarityWeight = { Common = 10, Rare = 6, Epic = 3 }
Defs.RarityColor = { Starter = Color3.fromRGB(190, 205, 225), Common = Color3.fromRGB(235, 238, 244), Rare = Color3.fromRGB(59, 163, 255), Epic = Color3.fromRGB(175, 120, 255) }
Defs.Order = { "Shield", "Sword", "Longbow", "Fireball", "SlamHammer", "Hookshot", "PhoenixFeather", "LaunchPad", "GustFan",
	"SwapBlaster", "TurboSoda", "BlackHoleBomb", "BananaPeel", "FreezeRay" }

Defs.Items = {
	-- 1. SHIELD (ITEMS-REBUILD 3.1): a meter item (night/modules/MeterItem). HOLD to raise: immune to ALL knockback while
	-- raised. 7 s meter that RECHARGES. Numbers live in ReplicatedStorage.SOPMeterItem.Items.Shield.
	Shield = {
		tool = "Shield", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		action = "act_shield", ui = { action = "act_shield", rarity = "Rare", verb = "hold to block all knockback" },
		color = Color3.fromRGB(59, 163, 255),
		desc = "Hold to raise it: nothing can push, pull, swap or freeze you while it's up. 7 s meter that recharges.",
		anims = { idle = "ShieldIdle", use = "ShieldBlock", equip = "ShieldEquip" },
		sounds = { use = "ShieldUp", block = "ShieldBlock", equip = "Equip" },
		bot = { use = "defend", hold = { 1.5, 2.5 }, minMeter = 40 },
	},
	-- 2. SWORD: the starter (everyone spawns with it; not counted in the 6-item cap; can't be dropped). v229 numbers.
	Sword = {
		tool = "Sword", kind = "melee", uses = 0, cooldown = 0.6, range = 8, arcDot = 0.25, knock = 40, lift = 0.45, maxTargets = 2,
		starter = true,
		action = "act_sword", ui = { action = "act_sword", rarity = "Starter", verb = "swing to knock people back" },
		color = Color3.fromRGB(190, 205, 225),
		desc = "Click to swing. Knocks back anyone in front of you.",
		anims = { idle = "SwordIdle", swing = { "SwordSlash1", "SwordSlash2" }, equip = "SwordEquip" },
		sounds = { swing = "SwordSwing", hit = "SwordHit", equip = "Unsheath" },
		bot = { range = 9 },
	},
	-- 3. LONGBOW: v229 Bow, 5 arrows (was 3). Full draw = 56, the strongest single hit in the game.
	Longbow = {
		tool = "Longbow", kind = "charge", uses = 5, cooldown = 0.75, chargeTime = 1.0, minCharge = 0.12,
		proj = { speedMin = 60, speedMax = 175, gravity = 75, radius = 0.55, life = 3.2, visual = "Arrow",
			knockMin = 22, knockMax = 56, lift = 0.32, stick = true, onHit = "push" },
		action = "act_aim", ui = { action = "act_aim", rarity = "Common", verb = "hold to draw, let go to shoot" },
		color = Color3.fromRGB(214, 160, 96),
		desc = "Hold to draw, release to shoot. 5 arrows; a full draw flies far and hits hard.",
		anims = { idle = "LBowIdle", charge = "LBowDraw", fire = "LBowFire", equip = "LBowEquip" },
		leftHold = { cant = 15, drawTime = 0.4, nocked = "Arrow" },
		sounds = { charge = "BowDraw", fire = "BowFire", hit = "ArrowHit", equip = "Equip" },
		bot = { range = 140, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 4. FIREBALL: v229 numbers. Owner immune (was "blast": could catch its thrower).
	Fireball = {
		tool = "Fireball", kind = "throw", uses = 2, cooldown = 0.8, chargeTime = 0.6, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 95, gravity = 55, radius = 0.7, life = 3.5, visual = "Fireball", visualRot = 90,
			onHit = "explode", blastRadius = 9, blastMax = 50, blastMin = 24, lift = 0.5, trail = Color3.fromRGB(255, 170, 60), glow = Color3.fromRGB(255, 140, 40) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Common", verb = "throw it: it blasts everyone near" },
		color = Color3.fromRGB(255, 130, 40),
		desc = "Throw it: it explodes where it lands and blasts everyone nearby away. 2 throws.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = "Fire", fire = "Throw", hit = "Pow", equip = "Equip" },
		bot = { range = 80, min = 12, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 5. SLAM HAMMER: v229 Hammer; wind-up 0.45 (was 0.35, the floor ring telegraphs it), knock 38 (was 40), lift 0.75.
	SlamHammer = {
		tool = "Slam Hammer", kind = "melee", uses = 3, consumeOnSwing = true, cooldown = 1.6, windup = 0.45, range = 8, arcDot = -1,
		knock = 38, lift = 0.75, maxTargets = 6, slam = true, heavy = true,
		action = "act_slam", ui = { action = "act_slam", rarity = "Epic", verb = "SLAM: knocks everyone around you" },
		color = Color3.fromRGB(150, 152, 160),
		desc = "Raise it and SLAM: everyone around you (8 studs, every side) gets popped up and away. 3 slams.",
		anims = { idle = "SwordIdle", swing = { "HammerSlam" }, equip = "SwordEquip" },
		sounds = { swing = "Whoosh", hit = "BatHit", equip = "Unsheath" },
		bot = { range = 6 },
	},
	-- 6. HOOKSHOT: Grappling Hook + Fishing Rod in one. The claw bites a pillar/ground = reels YOU in (v229 grapple:
	-- pull 80, climb 14); it bites a player = yanks THEM toward you (v229 hook: 32, lift 0.5). Shielded = clanks off.
	Hookshot = {
		tool = "Hookshot", kind = "charge", uses = 3, cooldown = 1.2, chargeTime = 0.3, minCharge = 0.5,
		proj = { speedMin = 125, speedMax = 150, gravity = 0, radius = 0.6, life = 0.72, visual = "GrappleClaw", line = true,
			onHit = "hookshot", pullSpeed = 80, pullMax = 1.5, climb = 14, knockMin = 32, knockMax = 32, lift = 0.5,
			trail = Color3.fromRGB(200, 205, 215), lineEye = Vector3.new(0, 0, 0.37), lineColor = Color3.fromRGB(150, 150, 160), lineWidth = 0.09 },
		hidePart = "Hookshot_clawbase_C4D0E2", -- the claw on the gun is what flies (its 3 prongs follow: ItemsV2Server)
		action = "act_grapple", ui = { action = "act_grapple", rarity = "Rare", verb = "hook a pillar to fly, a player to yank" },
		color = Color3.fromRGB(205, 60, 50),
		desc = "Fire the claw. Hit a pillar: you get reeled over. Hit a player: you YANK them toward you. 3 shots.",
		anims = { idle = "GunIdle", charge = "GunIdle", fire = "GunFire", equip = "GunEquip" },
		sounds = { charge = nil, fire = "Chain", hit = "Reel", equip = "Equip" },
		bot = { use = "grapple", range = 95 },
	},
	-- 7. PHOENIX FEATHER: fuel meter item. HOLD while falling = glide (fall speed capped at 9); press in the air = a flap
	-- (up 50) for 20 %. 5 s of fuel, drains only while gliding / flapping, never refills. Empty = burns to embers.
	PhoenixFeather = {
		tool = "Phoenix Feather", kind = "meter", v2 = true, uses = 0, cooldown = 0.2, fallCap = 9, flapSpeed = 50, flapCost = 20, flapGap = 0.35,
		action = "fx_feather", ui = { action = "fx_feather", rarity = "Rare", verb = "hold to glide, tap in the air to flap" },
		color = Color3.fromRGB(255, 154, 46),
		desc = "Hold while falling to glide, tap in the air to flap back up. 5 s of fire, then it burns out.",
		anims = { idle = "HoldIdle", use = "FeatherUse", equip = "HoldEquip" },
		sounds = { use = "Flap", equip = "Equip" },
		bot = { use = "jet" }, -- BotAI's knock-recovery (Jetpack branch) calls use with a dir toward its pillar
	},
	-- 8. LAUNCH PAD: v229 Jump Pad. Anyone who steps on it is launched ~50 studs (the owner may choose to).
	LaunchPad = {
		tool = "Launch Pad", kind = "place", uses = 1, cooldown = 0.5, useTime = 0.25,
		place = { kind = "pad", ahead = 3, armTime = 0.4, life = 20, radius = 1.7, up = 66, upTime = 0.18, fwd = 54, fwdTime = 0.95,
			maxPerOwner = 1 },
		action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "step on it to launch far" },
		color = Color3.fromRGB(46, 196, 182),
		desc = "Set it down facing where you look. Step on it to launch ~50 studs that way. An enemy launched off counts as yours.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Boing", equip = "Equip" },
		bot = { use = "pad" },
	},
	-- 9. GUST FAN: fuel meter item. HOLD to blow: v229 Wind Fan cone (22 studs, dot 0.72, 9-17 every 0.45 s, lift 0.12).
	-- 3 s of fuel, never refills. Owner immune.
	GustFan = {
		tool = "Gust Fan", kind = "meter", v2 = true, uses = 0, cooldown = 0.2,
		range = 22, coneDot = 0.72, gustMax = 17, gustMin = 9, lift = 0.12, pulse = 0.45,
		action = "act_wind", ui = { action = "act_wind", rarity = "Common", verb = "hold to blow people back" },
		color = Color3.fromRGB(110, 200, 235),
		desc = "Hold to blow: everyone in front of you is pushed back in steady gusts. 3 s of wind.",
		anims = { idle = "GunIdle", use = "GunIdle", equip = "GunEquip" },
		sounds = { use = "Wind", equip = "Equip" },
		bot = { use = "gust", range = 15, hold = { 1.0, 1.6 } },
	},
	-- 10. SWAP BLASTER: v229 Swapper. Shielded target = fizzle, charge kept.
	SwapBlaster = {
		tool = "Swap Blaster", kind = "target", uses = 1, cooldown = 0.5, range = 120, coneDeg = 9,
		action = "act_aim", ui = { action = "act_aim", rarity = "Epic", verb = "swap places with who you aim at" },
		color = Color3.fromRGB(175, 120, 255),
		desc = "Aim at someone and click to swap places with them.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Swap", equip = "Equip" },
		bot = { range = 110 },
	},
	-- 11. TURBO SODA: v229 Energy Drink (effect "energy"): 8 s of speed x1.35 and jump x1.5. Sprint pauses during it.
	TurboSoda = {
		tool = "Turbo Soda", kind = "self", effect = "energy", uses = 1, cooldown = 0.5, useTime = 0.75,
		duration = 8, speedMult = 1.35, jumpMult = 1.5,
		action = "act_drink", ui = { action = "act_drink", rarity = "Common", verb = "run faster and jump higher for 8 s" },
		color = Color3.fromRGB(140, 235, 70),
		desc = "Drink it: run 35% faster and jump 50% higher for 8 s.",
		anims = { idle = "HoldIdle", use = "Drink", equip = "HoldEquip" },
		sounds = { use = "Drink", open = "CanOpen", done = "PowerUp", equip = "Equip" },
		bot = {},
	},
	-- 12. BLACK HOLE BOMB: v229 Gravity Bomb. Pull 16 studs for 1.1 s, then pop 20-36. Owner immune (was "blast").
	BlackHoleBomb = {
		tool = "Black Hole Bomb", kind = "throw", uses = 1, cooldown = 0.8, chargeTime = 0.55, minCharge = 0.4,
		proj = { speedMin = 45, speedMax = 90, gravity = 60, radius = 0.7, life = 3.5, visual = "GravityBomb",
			onHit = "gravity", pullRadius = 16, pullTime = 1.1, pullSpeed = 21, blastRadius = 9, blastMax = 36, blastMin = 20, lift = 0.6,
			trail = Color3.fromRGB(170, 110, 255), glow = Color3.fromRGB(150, 80, 255) },
		action = "act_throw", ui = { action = "act_throw", rarity = "Epic", verb = "pulls everyone in, then pops them out" },
		color = Color3.fromRGB(140, 80, 230),
		desc = "Throw it: a mini black hole PULLS everyone nearby in for a second, then pops them all out.",
		anims = { idle = "ThrowIdle", charge = "ThrowCharge", fire = "ThrowRelease", equip = "ThrowEquip" },
		sounds = { charge = nil, fire = "Throw", hit = "Pow", equip = "Equip", hum = "GravHum" },
		bot = { range = 75, min = 19, minCharge = 0.55, maxCharge = 1.0 },
	},
	-- 13. BANANA PEEL: v229 numbers, owner immune (was "grace").
	BananaPeel = {
		tool = "Banana Peel", kind = "place", uses = 2, cooldown = 0.6, useTime = 0.25,
		place = { kind = "banana", ahead = 3, armTime = 0.5, life = 30, radius = 2.0, slip = 38, lift = 0.15, stun = 0.9, maxPerOwner = 2 },
		action = "act_place", ui = { action = "act_place", rarity = "Common", verb = "whoever steps on it slips away" },
		color = Color3.fromRGB(250, 220, 70),
		desc = "Drop it (2 peels). Whoever steps on one slips and slides forward, maybe right off the edge. Never you.",
		anims = { idle = "HoldIdle", use = "ThrowRelease", equip = "HoldEquip" },
		sounds = { use = "Throw", hit = "Whoosh", equip = "Equip" },
		bot = { use = "self" },
	},
	-- 14. FREEZE RAY: v229 numbers. Frozen 1.5 s; the next hit shatters the ice (x1.4). Shielded = fizzle, charge kept.
	FreezeRay = {
		tool = "Freeze Ray", kind = "target", effect = "freeze", uses = 2, cooldown = 1.5, range = 45, coneDeg = 12,
		duration = 1.5, shatter = 1.4,
		action = "act_aim", ui = { action = "act_aim", rarity = "Rare", verb = "freeze them, then shatter the ice" },
		color = Color3.fromRGB(120, 220, 255),
		desc = "Freeze someone in a block of ice for 1.5 s. Hit the ice and it shatters, sending them flying. 2 zaps.",
		anims = { idle = "GunIdle", use = "GunFire", equip = "GunEquip" },
		sounds = { use = "Zap", equip = "Equip" },
		bot = { use = "zap", range = 42 },
	},
}

-- v194 flight tables (same numbers as v229 for each ancestor): merged into Items[id].proj below, so the server
-- (authoritative hits), the aim arc, every client's projectile visual and the bots all fly the same numbers.
Defs.Ballistics = {
	Hookshot = { speedMin = 125, speedMax = 150, gravity = 0, assist = 1, cat = "straight", why = "Claw fired on a cable: straight line to the spot you point at." },
	Longbow = { speedMin = 60, speedMax = 175, gravity = 12, assist = 1, cat = "precise", why = "Arrow: fast and fin-stabilised. Slight visible arc, fully corrected." },
	Fireball = { speedMin = 45, speedMax = 95, gravity = 18, assist = 1, cat = "precise", why = "Magic fireball: magic carries it, a gentle sag that is fully corrected." },
	BlackHoleBomb = { speedMin = 45, speedMax = 90, gravity = 60, assist = 0.4, cat = "lob", why = "Grenade-style bomb: real grenade arc." },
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

-- SHORT one-line descriptions (BackpackUI hover tooltip; the ItemsV2 receive card shows ui.verb).
Defs.ShortDesc = {}
for id, d in pairs(Defs.Items) do
	local v = d.ui and d.ui.verb or ""
	Defs.ShortDesc[id] = (v:sub(1, 1):upper() .. v:sub(2))
end

-- Owner safety (ITEMS-REBUILD rule 7): NO item ever affects its owner. v229 had Fireball / Gravity Bomb as "blast" and
-- Banana Peel as "grace"; the rebuild drops them all. (The Launch Pad still launches its owner if they CHOOSE to step on it:
-- that is the pad itself, not an AOE.) CombatUtil reads these through ItemDefs.
Defs.SelfGrace = 1.0
Defs.SelfAffect = {}
Defs.SelfLeaveR = {}

return Defs
