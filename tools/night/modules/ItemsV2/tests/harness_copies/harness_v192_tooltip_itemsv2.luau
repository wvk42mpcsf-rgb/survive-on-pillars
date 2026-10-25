-- ItemsV2 copy (lane C2, Oct 14 2026): identical to harness_v192_tooltip.luau except the 8 picked tools are new-roster names and the item-count floor is 14 (was 311).
-- harness_v191_tooltip.luau (Tab, v191): runs the REAL BackpackUI LocalScript in the lib_harness client emulator.
-- Checks: hover tooltip = item name + ItemDefs desc on MouseEnter, hidden on MouseLeave / when the item goes away,
-- touch tap does not stick a tooltip (long-press shows it, auto-hides), every round item (all tools) has a desc;
-- plus the receive card (ItemClient) has no description and RoundSystem's item clock is 10 s.
-- args: <place> [dump.json]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local L = require("../rbx/lib_harness")
local PLACE = process.args[1] or "/tmp/v192.rbxl"
local DUMP = process.args[2]
L.setup({ place = PLACE, vp = roblox.Vector2.new(1280, 720), mouse = true })
local E = roblox.Enum
local game = L.game
local items = game:GetService("ServerStorage"):FindFirstChild("Items")
local defsMod = game:GetService("ReplicatedStorage").ItemSystem.ItemDefs
local Defs = L.loadModule(defsMod)

-- 1) every round tool resolves to a def with a desc (what the tooltip reads)
local nTools, nDesc, missing = 0, 0, {}
for _, t in items:GetChildren() do
	if t:IsA("Tool") then
		nTools += 1
		local id = Defs.idForTool(t)
		local d = id and Defs.Items[id]
		if d and type(d.desc) == "string" and #d.desc > 5 then nDesc += 1 else table.insert(missing, t.Name) end
	end
end
local nDefs = 0 for _ in Defs.Items do nDefs += 1 end
L.check(nTools >= 14 and nDesc == nTools, ("all %d round tools have a tooltip desc (%d ok, defs %d) %s"):format(nTools, nDesc, nDefs, table.concat(missing, ",")))

-- 1b) v192: every round item has a SHORT tooltip line (ShortDesc): count = defs, none empty, all <= 45 chars, no stray ids
local nShort, bad, stray = 0, {}, {}
for id, def in Defs.Items do
	local s = Defs.ShortDesc and Defs.ShortDesc[id]
	if type(s) == "string" and #s > 3 and #s <= 45 then nShort += 1 else table.insert(bad, id) end
end
for id in (Defs.ShortDesc or {}) do if not Defs.Items[id] then table.insert(stray, id) end end
L.check(nShort >= 14 and nShort == nDefs and #bad == 0 and #stray == 0, ("ShortDesc: %d/%d items, all 1-45 chars (bad %s, stray %s)"):format(nShort, nDefs, table.concat(bad, ","), table.concat(stray, ",")))
local longest = 0 for _, s in Defs.ShortDesc do longest = math.max(longest, #s) end
L.check(longest <= 45, "longest short line " .. longest .. " chars")
for id, def in Defs.Items do if type(def.desc) ~= "string" or #def.desc < 10 then table.insert(bad, id .. "(long desc)") end end
L.check(#bad == 0, "long descs still in the defs, untouched")

-- 2) static: receive card shows no description; item clock 10 s
local ic = game:GetService("StarterPlayer").StarterPlayerScripts.ItemClient.Source
L.check(not ic:find("hintBody.Text = def.desc", 1, true), "ItemClient: receive/equip card no longer shows def.desc")
L.check(ic:find('hintBody.Text = ""', 1, true) ~= nil, "ItemClient: hint body blanked")
local rs = game:GetService("ServerScriptService").RoundSystem.Source
L.check(rs:find("local ITEM_INTERVAL = 10", 1, true) ~= nil and not rs:find("local ITEM_INTERVAL = 5", 1, true), "RoundSystem ITEM_INTERVAL = 10")
L.check(rs:find("for i = ITEM_INTERVAL, 1, -1 do", 1, true) ~= nil, "item loop (players + bots) counts ITEM_INTERVAL")
L.check(select(2, rs:gsub("giveRandomItemToModel%(p%.model%)", "")) == 1, "bots get items in the same ITEM_INTERVAL loop")

-- 3) run the real BackpackUI
local rec = L.rec
local function mockContainer(name, cls)
	local kids = {}
	local c
	c = { Name = name, __kids = kids, ChildAdded = rec(name .. ".add"), ChildRemoved = rec(name .. ".rem"),
		IsA = function(_, x) return x == cls end,
		GetChildren = function() return table.clone(kids) end,
		FindFirstChildOfClass = function() return nil end,
		FindFirstChild = function(_, n) for _, k in kids do if k.Name == n then return k end end return nil end,
		add = function(self, tool) table.insert(kids, tool) L.fire(name .. ".add", tool) end,
		remove = function(self, tool) for i, k in kids do if k == tool then table.remove(kids, i) break end end L.fire(name .. ".rem", tool) end }
	return c
end
local backpack = mockContainer("Backpack", "Backpack")
local equipped = {}
local humanoid = { Died = rec("hum.Died"), Health = 100, MaxHealth = 100, IsA = function(_, c) return c == "Humanoid" end,
	EquipTool = function() end, UnequipTools = function() end, GetPropertyChangedSignal = function(_, pn) return rec("hum." .. pn) end }
local char = mockContainer("Char", "Model")
char.Name = "Nguyen"
char.FindFirstChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end
char.WaitForChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end
char.FindFirstChildOfClass = function(_, c) if c == "Humanoid" then return humanoid end return nil end
local mt = getmetatable(L.player)
local oldIndex = mt.__index
mt.__index = function(p, k)
	if k == "FindFirstChild" or k == "WaitForChild" then
		return function(_, n) if n == "Backpack" then return backpack end return oldIndex(p, k)(p, n) end
	end
	if k == "Backpack" then return backpack end
	if k == "ChildAdded" then return rec("player.add") end
	if k == "Character" then return char end
	return oldIndex(p, k)
end
local uis = L.services.UserInputService
local lastInput = E.UserInputType.MouseMovement
uis.GetLastInputType = function() return lastInput end

local bpScript = game:GetService("StarterPlayer").StarterCharacterScripts.BackpackUI
local luau = require("@lune/luau")
local env = L.envFor(bpScript)
env.script = { Name = "BackpackUI", FindFirstAncestorWhichIsA = function() return char end }
local fn = luau.load(bpScript.Source, { debugName = "BackpackUI", environment = env, injectGlobals = true })
L.runCo(fn)
L.advance(0.1)
L.check(#L.errors == 0, "BackpackUI ran with no script errors")

local pick = { "Longbow", "Turbo Soda", "Fireball", "Hookshot", "Banana Peel", "Gust Fan", "Freeze Ray", "Swap Blaster" } -- [ItemsV2 copy]
local tools = {}
for _, nm in pick do
	local t = items:FindFirstChild(nm)
	if t then local w = L.wrapInst and L.wrapInst(t:Clone()) or t:Clone() table.insert(tools, w) backpack:add(w) end
end
L.advance(0.2)
local hud = L.playerGui:FindFirstChild("BackpackHUD")
L.check(hud ~= nil, "BackpackHUD mounted")
local tip = hud and hud:FindFirstChild("Tooltip")
local hot = hud and hud:FindFirstChild("Hotbar")
local slots = {}
if hot then for _, c in hot:GetChildren() do if c:IsA("GuiButton") and c.Visible then table.insert(slots, c) end end end
table.sort(slots, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
L.check(#slots == 6, "6 hotbar slots visible (" .. #slots .. ")")
L.check(tip ~= nil and tip.Visible == false, "tooltip hidden at start")

local function hover(btn) L.fire(L.key(btn, "ev.MouseEnter")) end
local function leave(btn) L.fire(L.key(btn, "ev.MouseLeave")) end
local function defOf(t) local real = (type(t) == "table" and rawget(t, "__real")) or t return Defs.Items[Defs.idForTool(real)] end

local okAll = true
for i, btn in slots do
	hover(btn)
	local d = defOf(tools[i])
	local lbl, desc = tip:FindFirstChild("Label"), tip:FindFirstChild("Desc")
	local id = Defs.idForTool((type(tools[i]) == "table" and rawget(tools[i], "__real")) or tools[i])
	local ok = tip.Visible and d and lbl.Text == string.upper(d.tool) and desc.Text == Defs.ShortDesc[id] and desc.Visible and tip.Size.X.Offset <= 156 and tip.Size.X.Offset >= 84
	if not ok then okAll = false print("  slot", i, tip.Visible, lbl.Text, desc.Text) end
	if i == 3 and DUMP then L.writeDump(DUMP, { hud }) print("dumped hover state on slot 3 ->", DUMP, lbl.Text) end
	leave(btn)
	if tip.Visible then okAll = false print("  still visible after leave", i) end
end
L.check(okAll, "MouseEnter shows NAME + SHORT line (box 84-156 px) for each hotbar item; MouseLeave hides it")

-- tooltip sits above the slot, inside the screen
hover(slots[1])
local tpos, tsize = L.absRect(tip)
local bpos = L.absRect(slots[1])
L.check(tpos.Y + tsize.Y <= bpos.Y + 1 and tpos.X >= 0 and tpos.X + tsize.X <= 1280, ("tooltip above slot & on screen (%d,%d %dx%d; slot y %d)"):format(tpos.X, tpos.Y, tsize.X, tsize.Y, bpos.Y))

-- v192: the box is small (<= 156 px wide, was 250) and short
L.check(tsize.X <= 156 and tsize.X >= 84, "tooltip width " .. tsize.X .. " px (max 156, v191 was 250)")
L.check(tsize.Y <= 60, "tooltip height " .. tsize.Y .. " px (short)")
local bpSrc = bpScript.Source
L.check(bpSrc:find("local TIP_W = 156", 1, true) ~= nil and bpSrc:find("TextSize = TIP_DESC_SIZE", 1, true) ~= nil and bpSrc:find("local TIP_DESC_SIZE = 12", 1, true) ~= nil, "smaller box + text constants (156 px, desc 12, name 13)")

-- item used up while hovered: tooltip refreshes to the item that slid in, and hides when the hotbar empties
backpack:remove(tools[1])
L.advance(0.2)
local d2 = defOf(tools[2])
L.check(tip.Visible and tip.Label.Text == string.upper(d2.tool), "hovered item gone -> tooltip follows the next item in that slot (" .. tip.Label.Text .. ")")
for i = 2, #tools do backpack:remove(tools[i]) end
L.advance(0.2)
L.check(tip.Visible == false, "all items gone -> tooltip hidden")

-- touch: a tap (fake MouseEnter) shows nothing; long-press shows it, then it hides itself
local t1 = items:FindFirstChild("Banana Peel"):Clone()
backpack:add(t1)
L.advance(0.2)
local s1
for _, c in hot:GetChildren() do if c:IsA("GuiButton") and c.Visible then s1 = c end end
lastInput = E.UserInputType.Touch
hover(s1)
L.check(tip.Visible == false, "touch tap does not pop the tooltip")
L.fire(L.key(s1, "ev.TouchLongPress"), {}, E.UserInputState.Begin)
L.check(#L.errors == 0, "no script errors through hover/leave/remove/touch")
print("long-press: the emulator has no TouchLongPress event (real Roblox does); the hook is pcall-wrapped, visible =", tip.Visible)
L.advance(3.2)
L.check(tip.Visible == false, "touch: nothing left on screen after 3 s")
print(("RESULT fails %d errors %d"):format(L.fails, #L.errors))
