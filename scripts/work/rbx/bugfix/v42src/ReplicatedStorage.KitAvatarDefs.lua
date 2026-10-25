-- KitAvatarDefs — R6 blessing-avatar skin definitions
-- Armor OVERLAY welded onto the normal R6 character (never replace the model).
-- Kit -> archetype (silhouette) + palette + optional wings/aura.

local Defs = {}

Defs.Materials = {
	metal = Enum.Material.Metal,
	cloth = Enum.Material.Fabric,
	glow  = Enum.Material.Neon,
	gem   = Enum.Material.Glass,
	hide  = Enum.Material.SmoothPlastic,
}

-- piece shorthand: parent, shape, size, offset, colorRole, materialRole, rotationDeg
local function p(parent, shape, size, offset, color, mat, rot)
	return { p=parent, s=shape, z=size, o=offset, c=color, m=mat, r=rot }
end

Defs.Archetypes = {}

-- KNIGHT: heavy plated silhouette
Defs.Archetypes.knight = {
	p("Torso","Block",{2.35,2.05,1.45},{0,0,0},"primary","metal"),
	p("Torso","Block",{1.7,0.45,1.25},{0,1.05,-0.08},"secondary","metal"),
	p("Torso","Block",{2.2,0.38,1.3},{0,-0.95,0},"secondary","metal"),
	p("Torso","Block",{0.65,0.65,0.25},{0,0.35,-0.62},"accent","glow"),
	p("Torso","Block",{1.15,0.95,1.25},{1.45,0.7,0},"secondary","metal"),
	p("Torso","Block",{1.15,0.95,1.25},{-1.45,0.7,0},"secondary","metal"),
	p("Torso","Wedge",{0.7,0.8,0.9},{1.9,1.25,0},"accent","metal"),
	p("Torso","Wedge",{0.7,0.8,0.9},{-1.9,1.25,0},"accent","metal"),
	p("Head","Block",{2.15,1.3,1.35},{0,0.1,0},"primary","metal"),
	p("Head","Block",{1.75,0.38,0.4},{0,0,-0.56},"accent","glow"),
	p("Head","Wedge",{0.45,0.7,1.4},{0,0.75,0},"secondary","metal"),
	p("Left Arm","Block",{1.2,0.95,1.2},{0,0.5,0},"secondary","metal"),
	p("Right Arm","Block",{1.2,0.95,1.2},{0,0.5,0},"secondary","metal"),
	p("Left Arm","Block",{1.15,0.5,1.15},{0,-0.78,0},"primary","metal"),
	p("Right Arm","Block",{1.15,0.5,1.15},{0,-0.78,0},"primary","metal"),
	p("Left Leg","Block",{1.2,1.35,1.2},{0,0.32,0},"primary","metal"),
	p("Right Leg","Block",{1.2,1.35,1.2},{0,0.32,0},"primary","metal"),
	p("Left Leg","Block",{1.2,0.4,1.35},{0,-0.85,-0.05},"secondary","metal"),
	p("Right Leg","Block",{1.2,0.4,1.35},{0,-0.85,-0.05},"secondary","metal"),
}

-- MAGE: robed caster
Defs.Archetypes.mage = {
	p("Torso","Block",{2.2,2.15,1.35},{0,-0.05,0},"primary","cloth"),
	p("Torso","Block",{1.5,2.9,1.2},{0,-1.35,0},"primary","cloth"),
	p("Torso","Block",{2.0,0.5,1.45},{0,1.05,-0.02},"secondary","cloth"),
	p("Torso","Block",{0.55,0.55,0.25},{0,0.45,-0.58},"accent","glow"),
	p("Torso","Block",{2.25,0.3,1.4},{0,-0.55,0},"secondary","cloth"),
	p("Head","Block",{2.2,1.45,1.5},{0,0.15,-0.02},"primary","cloth"),
	p("Head","Block",{1.7,0.55,0.25},{0,-0.02,-0.62},"skin","hide"),
	p("Left Arm","Block",{1.25,1.5,1.25},{0,-0.15,0},"primary","cloth"),
	p("Right Arm","Block",{1.25,1.5,1.25},{0,-0.15,0},"primary","cloth"),
	p("Left Arm","Block",{1.2,0.5,1.2},{0,-0.95,0},"secondary","cloth"),
	p("Right Arm","Block",{1.2,0.5,1.2},{0,-0.95,0},"secondary","cloth"),
	p("Left Leg","Block",{1.15,1.15,1.15},{0,0.4,0},"secondary","cloth"),
	p("Right Leg","Block",{1.15,1.15,1.15},{0,0.4,0},"secondary","cloth"),
}

-- BRUTE: huge shoulders, small head
Defs.Archetypes.brute = {
	p("Torso","Block",{2.6,2.2,1.6},{0,0,0},"primary","metal"),
	p("Torso","Block",{1.9,0.5,1.4},{0,1.15,-0.05},"secondary","metal"),
	p("Torso","Block",{0.7,0.7,0.3},{0,0.35,-0.68},"accent","glow"),
	p("Torso","Block",{1.5,1.1,1.4},{1.75,0.75,0},"primary","metal"),
	p("Torso","Block",{1.5,1.1,1.4},{-1.75,0.75,0},"primary","metal"),
	p("Torso","Wedge",{0.9,1.0,1.0},{2.25,1.35,0},"accent","metal"),
	p("Torso","Wedge",{0.9,1.0,1.0},{-2.25,1.35,0},"accent","metal"),
	p("Head","Block",{1.7,1.05,1.1},{0,0.05,0},"secondary","metal"),
	p("Head","Block",{1.4,0.32,0.35},{0,0,-0.5},"accent","glow"),
	p("Left Arm","Block",{1.45,1.1,1.45},{0,0.45,0},"primary","metal"),
	p("Right Arm","Block",{1.45,1.1,1.45},{0,0.45,0},"primary","metal"),
	p("Left Arm","Block",{1.5,0.75,1.5},{0,-0.8,0},"secondary","metal"),
	p("Right Arm","Block",{1.5,0.75,1.5},{0,-0.8,0},"secondary","metal"),
	p("Left Leg","Block",{1.4,1.4,1.4},{0,0.3,0},"secondary","metal"),
	p("Right Leg","Block",{1.4,1.4,1.4},{0,0.3,0},"secondary","metal"),
}

-- NINJA: slim + scarf
Defs.Archetypes.ninja = {
	p("Torso","Block",{2.1,2.05,1.15},{0,0,0},"primary","cloth"),
	p("Torso","Block",{1.6,2.6,1.05},{0,-1.3,0},"primary","cloth"),
	p("Torso","Block",{2.15,0.35,1.2},{0,-0.55,0},"secondary","cloth"),
	p("Torso","Block",{1.4,0.4,1.25},{0,0.95,-0.02},"secondary","cloth"),
	p("Torso","Block",{1.2,0.7,0.35},{0.5,0.8,0.62},"accent","cloth",{-15,0,0}),
	p("Torso","Block",{0.4,0.4,0.2},{0,0.3,-0.58},"accent","glow"),
	p("Head","Block",{2.05,1.15,1.15},{0,0.05,0},"primary","cloth"),
	p("Head","Block",{1.75,0.32,0.3},{0,-0.02,-0.5},"accent","glow"),
	p("Left Arm","Block",{1.1,1.0,1.1},{0,0.45,0},"primary","cloth"),
	p("Right Arm","Block",{1.1,1.0,1.1},{0,0.45,0},"primary","cloth"),
	p("Left Arm","Block",{1.15,0.45,1.15},{0,-0.78,0},"secondary","cloth"),
	p("Right Arm","Block",{1.15,0.45,1.15},{0,-0.78,0},"secondary","cloth"),
	p("Left Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Right Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Left Leg","Block",{1.15,0.35,1.3},{0,-0.85,-0.05},"secondary","cloth"),
	p("Right Leg","Block",{1.15,0.35,1.3},{0,-0.85,-0.05},"secondary","cloth"),
}

-- BEAST: fur tufts, ears, tail
Defs.Archetypes.beast = {
	p("Torso","Block",{2.25,2.05,1.4},{0,0,0},"primary","hide"),
	p("Torso","Block",{1.7,1.5,1.25},{0,0.15,-0.15},"secondary","hide"),
	p("Torso","Block",{1.4,0.4,1.35},{0,1.05,-0.05},"secondary","hide"),
	p("Torso","Block",{0.4,1.6,0.4},{0,0.4,0.85},"primary","hide",{25,0,0}),
	p("Torso","Block",{0.32,0.9,0.32},{0,-0.35,1.2},"accent","hide",{35,0,0}),
	p("Head","Block",{2.1,1.25,1.3},{0,0.1,0},"primary","hide"),
	p("Head","Block",{1.5,0.6,0.6},{0,-0.15,-0.6},"secondary","hide"),
	p("Head","Block",{0.4,0.9,0.35},{0.6,0.7,0},"primary","hide",{0,0,-12}),
	p("Head","Block",{0.4,0.9,0.35},{-0.6,0.7,0},"primary","hide",{0,0,12}),
	p("Left Arm","Block",{1.15,1.1,1.15},{0,0.45,0},"primary","hide"),
	p("Right Arm","Block",{1.15,1.1,1.15},{0,0.45,0},"primary","hide"),
	p("Left Arm","Block",{1.2,0.6,1.2},{0,-0.75,0},"secondary","hide"),
	p("Right Arm","Block",{1.2,0.6,1.2},{0,-0.75,0},"secondary","hide"),
	p("Left Leg","Block",{1.2,1.35,1.2},{0,0.3,0},"primary","hide"),
	p("Right Leg","Block",{1.2,1.35,1.2},{0,0.3,0},"primary","hide"),
	p("Left Leg","Block",{1.25,0.4,1.4},{0,-0.85,-0.08},"secondary","hide"),
	p("Right Leg","Block",{1.25,0.4,1.4},{0,-0.85,-0.08},"secondary","hide"),
}

-- ELEMENTAL: light plate + floating orbs
Defs.Archetypes.elemental = {
	p("Torso","Block",{2.15,2.0,1.25},{0,0,0},"primary","cloth"),
	p("Torso","Block",{1.6,2.6,1.15},{0,-1.3,0},"primary","cloth"),
	p("Torso","Block",{1.7,0.4,1.3},{0,1.0,-0.02},"secondary","metal"),
	p("Torso","Block",{0.6,0.6,0.25},{0,0.4,-0.6},"accent","glow"),
	p("Torso","Ball",{0.5,0.5,0.5},{1.6,0.6,-0.5},"accent","glow"),
	p("Torso","Ball",{0.5,0.5,0.5},{-1.6,0.6,-0.5},"accent","glow"),
	p("Torso","Ball",{0.4,0.4,0.4},{0,1.2,0.7},"accent","glow"),
	p("Head","Block",{2.05,1.2,1.2},{0,0.08,0},"secondary","metal"),
	p("Head","Block",{1.7,0.3,0.35},{0,0,-0.52},"accent","glow"),
	p("Left Arm","Block",{1.15,1.2,1.15},{0,0.35,0},"primary","cloth"),
	p("Right Arm","Block",{1.15,1.2,1.15},{0,0.35,0},"primary","cloth"),
	p("Left Arm","Block",{1.2,0.5,1.2},{0,-0.85,0},"accent","glow"),
	p("Right Arm","Block",{1.2,0.5,1.2},{0,-0.85,0},"accent","glow"),
	p("Left Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
	p("Right Leg","Block",{1.15,1.3,1.15},{0,0.3,0},"primary","cloth"),
}

-- SPECS: kit -> archetype + palette (+ wings / aura). Colours are {r,g,b}.
Defs.Specs = {
	Default = { arch="knight", pal={ primary={120,120,130}, secondary={70,70,80}, accent={200,200,210} } },
	Kangaroo = { arch="beast", pal={ primary={150,110,70}, secondary={90,60,40}, accent={255,200,90} } },
	Flash = { arch="ninja", pal={ primary={235,190,40}, secondary={30,30,40}, accent={255,240,150} } },
	Tank = { arch="brute", pal={ primary={95,115,90}, secondary={50,60,50}, accent={255,120,40} } },
	Swimmer = { arch="elemental", pal={ primary={40,120,200}, secondary={20,60,120}, accent={120,220,255} } },
	["Hot Potato"] = { arch="elemental", pal={ primary={200,80,30}, secondary={120,40,20}, accent={255,180,60} }, aura=true },
	Sloth = { arch="beast", pal={ primary={120,100,90}, secondary={80,70,60}, accent={150,220,150} } },
	Phantom = { arch="mage", pal={ primary={90,90,130}, secondary={50,50,80}, accent={160,220,255} }, aura=true },
	["Web Shooter"] = { arch="ninja", pal={ primary={180,40,50}, secondary={40,40,60}, accent={230,230,240} } },
	Builderman = { arch="knight", pal={ primary={245,195,60}, secondary={60,60,70}, accent={255,120,40} } },
	["Keyboard Warrior"] = { arch="ninja", pal={ primary={30,30,40}, secondary={60,60,80}, accent={0,255,180} } },
	Phoenix = { arch="mage", pal={ primary={220,90,30}, secondary={140,40,20}, accent={255,210,90} }, wings="feather" },
	Judas = { arch="knight", pal={ primary={60,40,80}, secondary={30,20,50}, accent={200,50,60} }, wings="bat" },
	Berserker = { arch="brute", pal={ primary={140,30,30}, secondary={70,20,20}, accent={255,80,40} }, wings="bat" },
	Infinity = { arch="elemental", pal={ primary={30,30,70}, secondary={20,20,50}, accent={150,120,255} }, aura=true },
	Necromancer = { arch="mage", pal={ primary={40,60,50}, secondary={25,35,30}, accent={120,255,150} }, aura=true },
	Seraph = { arch="knight", pal={ primary={245,245,250}, secondary={215,175,60}, accent={120,200,255} }, wings="feather" },
	Chronos = { arch="mage", pal={ primary={40,60,110}, secondary={200,180,90}, accent={120,240,220} }, wings="energy" },
}

-- fallback for any kit not yet given a spec
Defs.FallbackSpec = { arch="knight", pal={ primary={120,120,130}, secondary={70,70,80}, accent={200,200,210} } }

function Defs.resolve(kitName)
	return Defs.Specs[kitName] or Defs.FallbackSpec
end

return Defs