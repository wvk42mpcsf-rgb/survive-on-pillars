-- SOPActionHUDCore (ReplicatedStorage ModuleScript) - Tab, lane C, Oct 14 2026.
-- The pure rules of the mobile action HUD (no Instances here, so every rule is unit-tested in Lune):
--   * which ICON the context item button shows for the held Tool (data-driven, see actionFor)
--   * where the buttons go around Roblox's jump button on any phone / tablet (layout)
--   * the two-half radial wipe used for the blessing cooldown and the sprint stamina arc (radial)
-- Geometry follows night/GUI-SYSTEM.md 6.13 (BedWars-mobile cluster around the jump button).
local Core = {}

Core.Config = {
	INK = Color3.fromRGB(21, 19, 31),
	DISC = Color3.fromRGB(255, 255, 255),
	PRESS = Color3.fromRGB(255, 243, 176),   -- disc tint while pressed
	SPRINT_ON = Color3.fromRGB(22, 212, 138), -- mint disc while sprint is on
	DISABLED = Color3.fromRGB(220, 225, 236),
	GOLD = Color3.fromRGB(255, 212, 59),
	Stroke = 4, Drop = 4, GlyphScale = 0.62,
	MinGap = 8,           -- px between any two buttons (and the jump button)
	MaxLeftFrac = 0.5,    -- the cluster never reaches into the left half (thumbstick side)
	MinButton = 46,       -- never draw a tap target smaller than this (px; Apple's 44 pt minimum + margin)
	PortraitLeftFrac = 0.3, -- portrait phones: the thumbstick sits low-left, so the cluster may reach further left
	-- centre offsets and sizes in units of the jump button's size j, from the jump button's centre (GUI-SYSTEM 6.13)
	Slots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -2.05, dy = 0.25, size = 0.66 },
	},
	-- v235: when the main cluster would cover the hotbar (phones with 4+ items), SPRINT moves up beside ITEM instead
	AltSlots = {
		item     = { dx = -1.15, dy = -0.15, size = 1.00 },
		blessing = { dx = -0.45, dy = -1.15, size = 0.80 },
		sprint   = { dx = -1.90, dy = -0.95, size = 0.66 },
	},
	-- v235: smallest phones (iPhone SE) with a full hotbar: the whole cluster lifts above the hotbar line
	TightSlots = {
		item     = { dx = -1.20, dy = -0.85, size = 1.00 },
		blessing = { dx = 0.00, dy = -1.25, size = 0.80 },
		sprint   = { dx = -2.20, dy = -0.90, size = 0.66 },
	},
	BaseMin = 64, BaseMax = 104, -- j is clamped to this (Roblox's jump is 70 on phones, 120 on tablets)
}

-- ===== context item icon =====
-- Explicit data wins:  ItemDefs.Items[id].action  >  ItemDefs.Items[id].ui.action  >  Tool attribute "ActionIcon".
-- Then the item's name (a Shield is kind "self" but must show a shield), then its kind, then the generic use glyph.
Core.KindIcon = {
	charge = "act_aim", target = "act_aim", throw = "act_throw", melee = "act_sword", place = "act_place",
	tramp = "act_place", trap = "act_place", tnt = "act_place", pad = "act_place", gust = "act_wind",
	tornado = "act_wind", windsock = "act_wind", windmill = "act_wind", dash = "act_dash", meter = "act_shield",
}
Core.NameIcon = { -- lower-case substrings of the tool / item name, checked in this order
	{ "shield", "act_shield" }, { "hammer", "act_slam" }, { "mallet", "act_slam" }, { "slam", "act_slam" },
	{ "sword", "act_sword" }, { "blade", "act_sword" }, { "katana", "act_sword" }, { "bat", "act_sword" },
	{ "bow", "act_aim" }, { "sling", "act_aim" }, { "blaster", "act_aim" }, { "gun", "act_aim" },
	{ "grapple", "act_grapple" }, { "hook", "act_grapple" }, { "drink", "act_drink" }, { "potion", "act_drink" },
	{ "soda", "act_drink" }, { "blower", "act_wind" }, { "fan", "act_wind" }, { "dash", "act_dash" },
}
Core.Labels = { -- what the icon means, for the PC/console caption and the text fallback (never emoji)
	act_sword = "SWING", act_aim = "AIM", act_shield = "BLOCK", act_throw = "THROW", act_place = "PLACE",
	act_drink = "DRINK", act_dash = "DASH", act_grapple = "HOOK", act_wind = "BLOW", act_slam = "SLAM",
	act_use = "USE", act_blessing = "ABILITY", act_sprint_on = "RUN", act_sprint_off = "RUN",
}

local function attr(tool, k)
	local ok, v = pcall(function() return tool:GetAttribute(k) end)
	return ok and v or nil
end

function Core.defFor(tool, defs)
	if not tool then return nil end
	local id = attr(tool, "ItemId")
	local items = defs and (defs.Items or defs)
	return (id and items and items[id]) or nil, id
end

function Core.actionFor(tool, defs): string?
	if not tool then return nil end
	local def, id = Core.defFor(tool, defs)
	if def then
		if type(def.action) == "string" then return def.action end
		if type(def.ui) == "table" and type(def.ui.action) == "string" then return def.ui.action end
	end
	local a = attr(tool, "ActionIcon")
	if type(a) == "string" and a ~= "" then return a end
	local names = string.lower(tostring(tool.Name or "") .. " " .. tostring(id or "") .. " " .. tostring(def and def.tool or ""))
	for _, pair in ipairs(Core.NameIcon) do
		if string.find(names, pair[1], 1, true) then return pair[2] end
	end
	if def then
		if def.kind == "self" and type(def.anims) == "table" and def.anims.use == "Drink" then return "act_drink" end
		local k = Core.KindIcon[def.kind]
		if k then return k end
	end
	return "act_use"
end

function Core.label(icon) return Core.Labels[icon or ""] or "USE" end

-- remaining uses for the gold badge (nil = unlimited / unknown -> no badge)
function Core.usesFor(tool, defs)
	if not tool then return nil end
	local u = attr(tool, "Uses")
	if type(u) ~= "number" then return nil end
	local def = Core.defFor(tool, defs)
	local max = attr(tool, "MaxUses") or (def and def.uses)
	if type(max) == "number" and max <= 0 then return nil end
	return math.max(0, math.floor(u))
end

-- ===== layout =====
-- vp: Vector2 screen size (local px), safe: {Left,Top,Right,Bottom}, jumpPos/jumpSize: the jump button's rect in the
-- same local space. Returns { item = {x,y,s}, blessing = ..., sprint = ..., k = scale used } where x,y = CENTRE.
local function rect(c) return c.x - c.s / 2, c.y - c.s / 2, c.x + c.s / 2, c.y + c.s / 2 end
Core.rect = rect
local function gapBetween(a, b) -- edge gap between two circles (negative = overlap)
	local dx, dy = a.x - b.x, a.y - b.y
	return math.sqrt(dx * dx + dy * dy) - (a.s + b.s) / 2
end
Core.gap = gapBetween

-- circle vs rect: edge gap in px (negative = overlap)
local function gapRect(c, r)
	local px = math.clamp(c.x, r[1], r[3])
	local py = math.clamp(c.y, r[2], r[4])
	return math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2) - c.s / 2
end
Core.gapRect = gapRect

-- avoid (v235, optional): list of rects { x0, y0, x1, y1 } in the same local space (the hotbar) that no button may cover
function Core.layout(vp, safe, jumpPos, jumpSize, avoid)
	local C = Core.Config
	safe = safe or { Left = 0, Top = 0, Right = 0, Bottom = 0 }
	local jx, jy = jumpPos.X + jumpSize.X / 2, jumpPos.Y + jumpSize.Y / 2
	local jump = { x = jx, y = jy, s = math.max(jumpSize.X, jumpSize.Y) }
	local j0 = math.clamp(jump.s, C.BaseMin, C.BaseMax)
	local leftFrac = (vp.Y > vp.X) and C.PortraitLeftFrac or C.MaxLeftFrac
	local minX = math.max(safe.Left + C.MinGap, vp.X * leftFrac)
	local minY = math.max(safe.Top, 0) + C.MinGap
	local maxX = vp.X - (safe.Right or 0) - C.MinGap
	local maxY = vp.Y - (safe.Bottom or 0) - C.MinGap
	avoid = avoid or {}
	local function place(k, slots)
		local j = j0 * k
		local out = { k = k, j = j, jump = jump }
		for name, sl in pairs(slots or C.Slots) do
			out[name] = { x = jx + sl.dx * j, y = jy + sl.dy * j, s = math.max(C.MinButton, sl.size * j) }
		end
		return out
	end
	local function fits(o)
		local list = { o.item, o.blessing, o.sprint }
		for i, a in ipairs(list) do
			local x0, y0, x1, y1 = rect(a)
			if x0 < minX or y0 < minY or x1 > maxX or y1 > maxY then return false end
			if gapBetween(a, jump) < C.MinGap then return false end
			for _, r in ipairs(avoid) do if gapRect(a, r) < C.MinGap then return false end end
			for k2 = i + 1, #list do if gapBetween(a, list[k2]) < C.MinGap then return false end end
		end
		return true
	end
	local function search(slots, useAvoid)
		local saved = avoid
		if not useAvoid then avoid = {} end
		local k = 1
		local o = place(k, slots)
		while not fits(o) and k > 0.55 do
			k -= 0.05
			o = place(k, slots)
		end
		local ok = fits(o)
		avoid = saved
		return o, ok
	end
	-- v235: try the main cluster, then SPRINT lifted beside ITEM, then the whole cluster lifted (each clear of the hotbar);
	-- if nothing clears it, keep the pre-v235 result (jump button + screen edges only), so it is never worse than before
	local o, ok = search(C.Slots, true)
	if not ok and #avoid > 0 then
		for _, alt in ipairs({ C.AltSlots, C.TightSlots }) do
			if alt then
				local o2, ok2 = search(alt, true)
				if ok2 then o, ok = o2, true o.alt = true break end
			end
		end
		if not ok then o = search(C.Slots, false) end
	end
	-- last resort (tiny or odd screens): keep the scaled cluster, then push each button inside the screen
	for _, name in ipairs({ "item", "blessing", "sprint" }) do
		local b = o[name]
		b.x = math.clamp(b.x, minX + b.s / 2, math.max(minX + b.s / 2, maxX - b.s / 2))
		b.y = math.clamp(b.y, minY + b.s / 2, math.max(minY + b.s / 2, maxY - b.s / 2))
	end
	o.fits = fits(o)
	return o
end

-- ===== radial wipe =====
-- f in [0,1] = how much of the circle is covered, clockwise from 12 o'clock. Two clipped halves each hold a circle with a
-- UIGradient (Transparency 0 on the gradient's first half, 1 on its second). Returns the two gradients' Rotation and
-- whether each half is shown at all.
function Core.radial(f)
	f = math.clamp(f or 0, 0, 1)
	local a = f * 360
	local right = math.clamp(a, 0, 180)        -- right half: 12 -> 6 o'clock
	local left = 180 + math.clamp(a - 180, 0, 180) -- left half: 6 -> 12 o'clock
	return right, left, a > 0, a > 180
end
Core.RADIAL_TRANSPARENCY = { { 0, 0 }, { 0.5, 0 }, { 0.501, 1 }, { 1, 1 } }

function Core.cooldownText(remain)
	if remain <= 0 then return "" end
	if remain < 1 then return string.format("%.1f", remain) end
	return tostring(math.ceil(remain))
end

return Core
