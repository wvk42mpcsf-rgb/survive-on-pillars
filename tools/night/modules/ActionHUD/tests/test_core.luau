-- test_core.luau — the pure rules of the mobile action HUD (icons, layout on every device, radial wipe).
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V2 = roblox.Vector2
local HERE = "/home/user/tab/files/game/night/modules/ActionHUD/"

local W = F.world()
local coreM = W.module(W.RS, "SOPActionHUDCore", HERE .. "SOPActionHUDCore.lua")
local iconsM = W.module(W.RS, "SOPIcons", "/home/user/tab/files/game/night/modules/Shared/SOPIcons.lua")
local defsM = W.module(W.RS, "ItemDefs", F.SRC .. "ReplicatedStorage.ItemSystem.ItemDefs.lua")
local Core = W.req(coreM)
local Icons = W.req(iconsM)
local okDefs, Defs = pcall(function() return W.req(defsM) end)
F.check(okDefs and type(Defs) == "table" and type(Defs.Items) == "table", "loads the real v229 ItemDefs")

local function tool(name, id, attrs)
	local t = F.new("Tool", { Name = name })
	if id then t:SetAttribute("ItemId", id) end
	for k, v in pairs(attrs or {}) do t:SetAttribute(k, v) end
	return t
end

-- ===== icons =====
F.check(Core.actionFor(tool("Sword", "Sword"), Defs) == "act_sword", "Sword -> sword icon")
F.check(Core.actionFor(tool("Bow", "Bow"), Defs) == "act_aim", "Bow (charge) -> aim crosshair")
F.check(Core.actionFor(tool("Energy Drink", "EnergyDrink"), Defs) == "act_drink", "Energy Drink -> drink icon")
local shieldId = nil
for id, d in pairs(Defs.Items) do if string.find(string.lower(id), "shield") then shieldId = id break end end
F.check(shieldId == nil or Core.actionFor(tool(Defs.Items[shieldId].tool or shieldId, shieldId), Defs) == "act_shield", "Shield (kind self) -> shield icon, by name")
F.check(Core.actionFor(tool("Snowball", "Snowball"), Defs) == "act_throw" or Defs.Items.Snowball == nil, "Snowball (throw) -> throw icon")
-- data-driven: the new roster declares `action` per item, and it wins over name and kind
local fakeDefs = { Items = {
	MegaShield = { kind = "meter", tool = "Mega Shield" },
	Odd = { kind = "melee", action = "act_slam", tool = "Odd Sword" },
	Odd2 = { kind = "throw", ui = { action = "act_grapple" } },
	Plain = { kind = "self" },
} }
F.check(Core.actionFor(tool("Odd Sword", "Odd"), fakeDefs) == "act_slam", "explicit `action` field wins over the name")
F.check(Core.actionFor(tool("X", "Odd2"), fakeDefs) == "act_grapple", "`ui.action` field is read too")
F.check(Core.actionFor(tool("Mega Shield", "MegaShield"), fakeDefs) == "act_shield", "meter item -> shield")
F.check(Core.actionFor(tool("Thing", "Plain"), fakeDefs) == "act_use", "unknown self item -> generic use")
F.check(Core.actionFor(tool("Thing", nil, { ActionIcon = "act_dash" }), fakeDefs) == "act_dash", "Tool attribute ActionIcon overrides for legacy tools")
F.check(Core.actionFor(tool("Classic Sword"), nil) == "act_sword", "legacy tool without ItemId: name keyword")
F.check(Core.actionFor(tool("Mystery Box"), nil) == "act_use", "legacy unknown tool -> generic use")
F.check(Core.actionFor(nil, Defs) == nil, "no tool -> nil (button hidden)")
-- every v229 item maps to an icon that exists in SOPIcons, and none to an emoji/text
local bad, n, counts = {}, 0, {}
for id, d in pairs(Defs.Items) do
	n += 1
	local a = Core.actionFor(tool(d.tool or id, id), Defs)
	counts[a] = (counts[a] or 0) + 1
	if Icons.IDS[a] == nil then table.insert(bad, id .. "->" .. tostring(a)) end
end
F.check(#bad == 0, string.format("all %d v229 items map to a known SOPIcons glyph (%s)", n, table.concat(bad, ",")))
local summary = {}
for k, v in pairs(counts) do table.insert(summary, k .. "=" .. v) end
table.sort(summary)
print("   icon mix:", table.concat(summary, " "))
for k in pairs(Core.Labels) do F.check(Icons.IDS[k] ~= nil, "label has an icon slot: " .. k) end
-- uses badge
F.check(Core.usesFor(tool("Bow", "Bow", { Uses = 2 }), Defs) == 2, "uses badge: Bow shows 2 left")
F.check(Core.usesFor(tool("Sword", "Sword", { Uses = 0, MaxUses = 0 }), Defs) == nil, "uses badge: unlimited -> none")
F.check(Core.usesFor(tool("Sword", "Sword"), Defs) == nil, "uses badge: no Uses attribute -> none")

-- ===== layout on every device (local px, landscape) =====
-- jump rect = Roblox PlayerModule TouchJump: small screens (min side <= 500) 70 px at (W-95, H-90), else 120 at (W-170, H-210)
local devices = {
	{ "iPhone SE (667x375)", 667, 375, { Left = 0, Top = 0, Right = 0, Bottom = 0 } },
	{ "iPhone 14 (844x390, notch)", 844, 390, { Left = 47, Top = 0, Right = 47, Bottom = 21 } },
	{ "iPhone 15 Pro Max (932x430)", 932, 430, { Left = 59, Top = 0, Right = 59, Bottom = 21 } },
	{ "Android 20:9 (800x360)", 800, 360, { Left = 32, Top = 0, Right = 0, Bottom = 0 } },
	{ "Android small (640x320)", 640, 320, { Left = 0, Top = 0, Right = 0, Bottom = 0 } },
	{ "Galaxy Fold inner (882x690)", 882, 690, { Left = 0, Top = 0, Right = 0, Bottom = 0 } },
	{ "iPad 10th (1180x820)", 1180, 820, { Left = 0, Top = 0, Right = 0, Bottom = 20 } },
	{ "iPad mini (1133x744)", 1133, 744, { Left = 0, Top = 0, Right = 0, Bottom = 20 } },
	{ "iPad Pro 12.9 (1366x1024)", 1366, 1024, { Left = 0, Top = 0, Right = 0, Bottom = 20 } },
	{ "4:3 tablet (1024x768)", 1024, 768, { Left = 0, Top = 0, Right = 0, Bottom = 0 } },
	{ "touch laptop (1920x1080)", 1920, 1080, { Left = 0, Top = 0, Right = 0, Bottom = 0 } },
	{ "iPhone portrait (390x844)", 390, 844, { Left = 0, Top = 47, Right = 0, Bottom = 34 } },
}
for _, dv in ipairs(devices) do
	local name, w, h, safe = dv[1], dv[2], dv[3], dv[4]
	local small = math.min(w, h) <= 500
	local js = small and 70 or 120
	local jp = V2.new(w - (small and 95 or 170) - safe.Right, h - (small and 90 or 210) - safe.Bottom)
	local L = Core.layout(V2.new(w, h), safe, jp, V2.new(js, js))
	local ok, why = true, ""
	local list = { item = L.item, blessing = L.blessing, sprint = L.sprint }
	local minX = math.max(safe.Left + 8, w * (h > w and 0.3 or 0.5))
	for nm, b in pairs(list) do
		local x0, y0, x1, y1 = Core.rect(b)
		if x0 < minX - 0.01 or y0 < safe.Top + 8 - 0.01 or x1 > w - safe.Right - 8 + 0.01 or y1 > h - safe.Bottom - 8 + 0.01 then ok = false why ..= nm .. " outside; " end
		if Core.gap(b, L.jump) < 8 - 0.01 then ok = false why ..= nm .. " touches jump; " end
		if b.s < 44 then ok = false why ..= nm .. string.format(" too small %.0f; ", b.s) end
	end
	if Core.gap(L.item, L.blessing) < 8 or Core.gap(L.item, L.sprint) < 8 or Core.gap(L.blessing, L.sprint) < 8 then ok = false why ..= "overlap; " end
	-- reachable by the right thumb: item centre within 2.6 jump-sizes of the jump centre
	local dx, dy = L.item.x - L.jump.x, L.item.y - L.jump.y
	if math.sqrt(dx * dx + dy * dy) > 2.6 * L.jump.s then ok = false why ..= "item far from jump; " end
	F.check(ok and L.fits, string.format("layout %s: item %.0f / blessing %.0f / sprint %.0f px, k=%.2f %s", name, L.item.s, L.blessing.s, L.sprint.s, L.k, why))
end
-- order matches BedWars mobile: item left of jump, blessing above it, sprint furthest left
do
	local L = Core.layout(V2.new(844, 390), { Left = 47, Top = 0, Right = 47, Bottom = 21 }, V2.new(844 - 95 - 47, 390 - 90 - 21), V2.new(70, 70))
	F.check(L.item.x < L.jump.x and math.abs(L.item.y - L.jump.y) < L.jump.s, "item sits left of the jump button")
	F.check(L.blessing.y < L.jump.y - L.jump.s * 0.6, "blessing sits above the jump button")
	F.check(L.sprint.x < L.item.x, "sprint is furthest left")
	F.check(L.item.s >= L.blessing.s and L.blessing.s > L.sprint.s, "sizes: item > blessing > sprint")
end

-- ===== radial wipe =====
local function rad(f) local a, b, c, d = Core.radial(f) return { a, b, c, d } end
local r0, rq, rh, r3, r1 = rad(0), rad(0.25), rad(0.5), rad(0.75), rad(1)
F.check(not r0[3] and not r0[4], "radial 0: both halves hidden")
F.check(rq[1] == 90 and rq[3] and not rq[4], "radial 25%: right half shows 12->3 o'clock (rotation 90)")
F.check(rh[1] == 180 and rh[3] and not rh[4], "radial 50%: full right half, left hidden")
F.check(r3[1] == 180 and r3[2] == 270 and r3[4], "radial 75%: left half shows 6->9 o'clock (rotation 270)")
F.check(r1[1] == 180 and r1[2] == 360, "radial 100%: full circle")
F.check(Core.cooldownText(9.2) == "10" and Core.cooldownText(0.44) == "0.4" and Core.cooldownText(0) == "", "cooldown text: ceil seconds, tenths under 1 s")
F.done("ActionHUD core")
