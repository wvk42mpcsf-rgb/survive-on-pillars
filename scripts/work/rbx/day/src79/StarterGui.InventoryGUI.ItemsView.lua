-- ItemsView (Tab, Oct 10 2026, SOP Test v19, v35: one luck potion at a time, v34: real potion-source hints, v21: + Legendary Potion, counts also read from the Potion_<id> attributes): the Items (potions) panel in the shop's look, on ReplicatedStorage.SopUI.
-- LOOK-ONLY restyle of InventoryGUI.InventoryUISetup (kept beside it as InventoryUISetupLegacy, disabled): same potions and
-- order, same data (PotionUpdate {id,count} list), same remote (UsePotion:FireServer(id)), same DP_Close (console B).
-- New: a custom glossy bottle per potion, all five shown (the ones you don't have are dimmed at x0), "<name> used!" once the
-- server confirms, and the v15 panel rule (centred once below the top bar, all other GUI off).
-- InventoryGUI.PotionsClient is untouched (it waits for a "PotionsSection" that no version of the UI builds).
-- ROLLBACK: InventoryGUI.ItemsView.Disabled = true and InventoryGUI.InventoryUISetupLegacy.Disabled = false.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local K = require(RS:WaitForChild("SopUI"))
local gui = script.Parent
if not gui:IsA("ScreenGui") then return end
gui.Enabled = false
for _, c in ipairs(gui:GetChildren()) do
	if not (c:IsA("LocalScript") or c:IsA("Script") or c:IsA("ModuleScript")) then c:Destroy() end
end
local ART = K.Art
local hex, WHITE, NAVY = K.hex, K.WHITE, K.NAVY
local otext, frame, corner, stroke, new = K.otext, K.frame, K.corner, K.stroke, K.new

-- custom potion art (uploaded Oct 10 2026 by Tab, files/game/items/asset_ids.json, all Approved)
local IT_ART = {
	CashPotion = "rbxassetid://125308629642952",
	XPPotion = "rbxassetid://113829948505313",
	LuckPotion = "rbxassetid://90472116990888",
	LegendaryLuckPotion = "rbxassetid://94358824811080",
	MythicLuckPotion = "rbxassetid://90860521627194",
	CelestialPotion = "rbxassetid://108018090639064",
}
-- v21: PotionManager has SIX potions; the legacy UI (and v19) never showed LegendaryLuckPotion (Daily Rewards day 3)
local ORDER = { "CashPotion", "XPPotion", "LuckPotion", "LegendaryLuckPotion", "MythicLuckPotion", "CelestialPotion" }
local DEFS = {
	CashPotion = { name = "Cash Potion", desc = "Instantly grants 500 Cash.", pal = "mint" },
	XPPotion = { name = "XP Potion", desc = "Instantly grants 300 Battle Pass XP.", pal = "sky" },
	LuckPotion = { name = "Luck Potion", desc = "Next roll: guaranteed EPIC or better.", pal = "green" },
	LegendaryLuckPotion = { name = "Legendary Potion", desc = "Next roll: guaranteed LEGENDARY or better.", pal = "orange" },
	MythicLuckPotion = { name = "Mythic Potion", desc = "Next roll: guaranteed MYTHICAL or better.", pal = "pink" },
	CelestialPotion = { name = "Celestial Potion", desc = "Next roll: GUARANTEED CELESTIAL blessing.", pal = "gold" },
}

-- v34 (Tab): where each potion really comes from (the old hint said "find them in rounds!", but rounds never give potions).
-- Sources as of v34: Luck = Battle Pass (free tier 19 + premium); Legendary = Daily Rewards day 3; Mythic = Daily Rewards
-- day 7 (+ premium); Celestial = Battle Pass premium only; Cash + XP potions have no source in the game yet.
-- v35: luck potions wait on the next roll, and only one at a time (the server refuses a second; RollLuck is the player attribute).
local LUCK = { LuckPotion = true, LegendaryLuckPotion = true, MythicLuckPotion = true, CelestialPotion = true }
local WHERE = {
	LuckPotion = "Earn Luck Potions in the Battle Pass!",
	LegendaryLuckPotion = "Earn Legendary Potions from Daily Rewards!",
	MythicLuckPotion = "Earn Mythic Potions from Daily Rewards!",
	CelestialPotion = "Celestial Potions come from the Battle Pass!",
}
local counts = {}
local lastUsed = nil

local ctx = K.panel(gui, { W = 1004, H = 500, phoneH = 370, title = "Items!", icon = ART.ic_items, iconSize = 140, iconRot = -10,
	titleX = 136, titleSize = 82, displayOrder = 190, OV = { L = 36, R = 24, T = 76, B = 10 } })
local panel = ctx.panel
local PHONE = ctx.DP.IsPhone
local DH = (PHONE and 370 or 500) - 10
local TOPY = PHONE and 48 or 58 -- clear of the X
local CW, GAP = 150, 10
local X0 = math.floor((994 - (#ORDER * CW + (#ORDER - 1) * GAP)) / 2)
local CH = DH - TOPY - 16
local A = PHONE and { cy = 62, ray = 180, glow = 130, ic = 90, nameY = 110, nameS = 22, descY = 138, descH = 62, descS = 15, pillH = 54 }
	or { cy = 92, ray = 230, glow = 170, ic = 128, nameY = 168, nameS = 24, descY = 202, descH = 100, descS = 18, pillH = 68 }

local countL, setCount = otext(ctx.pop, { name = "PotionCount", text = "", x = 420, y = -32, w = 440, h = 46, size = 28, sw = 9, sh = 3, z = 21,
	alignX = Enum.TextXAlignment.Right })

local cards = {}
for i, id in ipairs(ORDER) do
	local d = DEFS[id]
	local c = ctx.card(panel, X0 + (i - 1) * (CW + GAP), TOPY, CW, CH, d.pal, { name = "Potion_" .. id })
	local fw = CW - 8
	ctx.art(c, fw / 2, A.cy, A.ray, 0.45, A.glow, { fw / 2 - A.ic / 2, A.cy - A.ic / 2, A.ic, A.ic }, IT_ART[id] or ART.ic_items)
	local function fitSize(s, size, maxW) local w = K.textW(s, size) return w > maxW and math.floor(size * maxW / w) or size end
	otext(c.face, { name = "PotionName", text = d.name, x = 0, y = A.nameY, w = fw, h = A.nameS + 8, size = fitSize(d.name, A.nameS, fw - 14), sw = 8, sh = 3, z = 10 })
	otext(c.face, { name = "Desc", text = d.desc, x = 8, y = A.descY, w = fw - 16, h = A.descH, size = A.descS, sw = 5, sh = 2, z = 10, wrap = true, lineH = 1.05 })
	-- count badge (top-right)
	local badge = frame(c.face, { Name = "CountBadge", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(fw - 6, 6), Size = UDim2.fromOffset(62, 34),
		BackgroundColor3 = WHITE, ZIndex = 12 })
	corner(badge, 17) stroke(badge, 4)
	local _, setBadge = otext(badge, { name = "CountText", text = "x0", x = 0, y = -1, w = 62, h = 34, size = 22, sw = 0, sh = 0, z = 13, color = NAVY })
	local dim = frame(c.face, { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("15131F"), BackgroundTransparency = 1, ZIndex = 9 })
	corner(dim, 18)
	local pill = ctx.pill(c.face, 14, CH - 8 - A.pillH - 12, fw - 28, A.pillH, "Use!", { pal = "lime", size = PHONE and 24 or 30, name = "Use", noCascade = true, z = 12 })
	cards[id] = { c = c, setBadge = setBadge, badge = badge, dim = dim, pill = pill }
	pill.btn.Activated:Connect(function()
		if (counts[id] or 0) <= 0 then
			ctx.toast(WHERE[id] or ("No " .. d.name .. "s yet!"), NAVY)
			return
		end
		if LUCK[id] and Players.LocalPlayer:GetAttribute("RollLuck") ~= nil then
			ctx.toast("Your next roll already has a luck potion!", NAVY)
			return
		end
		local ev = RS:FindFirstChild("UsePotion")
		if ev then ev:FireServer(id) lastUsed = { id = id, n = counts[id], t = os.clock() } end
	end)
end

local function refresh()
	local total = 0
	for _, id in ipairs(ORDER) do
		local n = counts[id] or 0
		total += n
		local e = cards[id]
		e.setBadge("x" .. n)
		e.dim.BackgroundTransparency = n > 0 and 1 or 0.5
		ctx.setPal(e.pill, n > 0 and "lime" or "grey")
	end
	setCount(total > 0 and (total .. (total == 1 and " potion" or " potions")) or "Daily Rewards + Pass!")
end

-- PotionManager keeps each count in the Potion_<id> player attribute too: read them, so the panel is right even if the
-- first PotionUpdate fired before this script connected
local player = Players.LocalPlayer
for _, id in ipairs(ORDER) do
	local v = player:GetAttribute("Potion_" .. id)
	if type(v) == "number" then counts[id] = v end
end
local function usedCheck()
	if lastUsed and os.clock() - lastUsed.t < 5 and (counts[lastUsed.id] or 0) < lastUsed.n then
		K.sfx("Claim", 0.5)
		ctx.toast(DEFS[lastUsed.id].name .. " used!", hex("1FAA50"))
		lastUsed = nil
	end
end
player.AttributeChanged:Connect(function(name)
	if type(name) ~= "string" or string.sub(name, 1, 7) ~= "Potion_" then return end
	local id = string.sub(name, 8)
	if not DEFS[id] then return end
	local v = player:GetAttribute(name)
	counts[id] = type(v) == "number" and v or 0
	usedCheck()
	refresh()
end)
local potionUpdateEvent = RS:WaitForChild("PotionUpdate", 5)
if potionUpdateEvent then
	potionUpdateEvent.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		for _, potion in ipairs(data) do counts[potion.id] = potion.count end
		usedCheck()
		refresh()
	end)
end
ctx.opts.onOpen = function() refresh() end
refresh()
ctx.ready()
