--[[
	KitAbilities — data for each kit's signature ability (shared client + server).
	The server holds the actual activation logic (KitAbilityHandler); this is just the data
	so the client can show the right icon and cooldown.
	Press Q (or tap the ability button) to use your current kit's ability.
--]]
local KitAbilities = {
	-- movement
	Kangaroo = { name = "Super Jump", emoji = "🦘", cooldown = 10, kind = "jump", power = 175, desc = "Launch high into the air." },
	Flash    = { name = "Dash",       emoji = "⚡", cooldown = 9,  kind = "speed", power = 60, duration = 3, desc = "Blinding speed burst." },
	Berserker= { name = "Rage",       emoji = "😡", cooldown = 14, kind = "speed", power = 70, duration = 3, desc = "Furious speed surge." },

	-- evasion / recovery
	Phantom  = { name = "Phase",   emoji = "👻", cooldown = 18, kind = "invis", duration = 3, desc = "Turn invisible briefly." },
	Seraph   = { name = "Glide",   emoji = "🪽", cooldown = 15, kind = "glide", duration = 4, desc = "Slow your fall for a while." },
	Builderman = { name = "Fortify", emoji = "🛡️", cooldown = 20, kind = "shield", duration = 4, desc = "Brief invulnerability shield." },

	-- offensive
	Tank        = { name = "Ground Pound", emoji = "💥", cooldown = 16, kind = "knock", radius = 18, power = 70, desc = "Knock nearby players away." },
	["Hot Potato"] = { name = "Heat Wave",  emoji = "🔥", cooldown = 14, kind = "knock", radius = 22, power = 60, desc = "Blast everyone nearby back." },
	Infinity    = { name = "Void Pull",   emoji = "🌀", cooldown = 15, kind = "pull",  radius = 26, power = 55, desc = "Yank players toward you." },

	-- RARE / LEGENDARY / MYTHICAL specials
	Sloth    = { name = "Hibernate", emoji = "🛌", cooldown = 25, kind = "sloth", duration = 6, desc = "Lie down: immune to everything, but can't move for 6s." },
	Judas    = { name = "Betrayal", emoji = "🗡️", cooldown = 14, kind = "judas", radius = 60, desc = "Teleport directly behind the player you're aiming at." },
	Necromancer = { name = "Raise Dead", emoji = "💀", cooldown = 20, kind = "raise", desc = "Summon a skeleton. One more rises for every death." },

	-- control
	["Web Shooter"] = { name = "Web Swing", emoji = "🕸️", cooldown = 4, kind = "grapple", range = 160, desc = "Click a surface to shoot a web and swing to it." },
	Chronos         = { name = "Time Warp", emoji = "⏳", cooldown = 18, kind = "slow", radius = 26, duration = 4, desc = "Freeze the area in slow-mo." },

	-- PASSIVE kits (NO Q ability / no button): Swimmer (water meter), Keyboard Warrior
	-- (air-walk keycaps), Phoenix (one revive per round).
	-- Their logic lives in their own server modules / handlers, not here.
}

return KitAbilities
