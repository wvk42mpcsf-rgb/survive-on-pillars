-- test_v235_compat.luau (ItemsV2, Tab lane C2): ItemsV2 against the CURRENT live game's scripts (default: the v235 dump).
-- * v235's mobile ActionHUD core (lane A's copy) picks each new tool's icon from ItemDefs' `action` and shows its uses badge
-- * every icon is one of the uploaded custom icons in v235's SOPIcons (rbxassetid), never "act_use" fallbacks
-- * the item-engine scripts ItemsV2 patches are byte-identical to the v232 dump the patches + test_itemsv2 were built on
--   (ItemHandler, ItemClient, ItemDefs, RoundSystem, ItemCap, BotAI, CombatUtil, KnockTag, BotBackpack, ProjectileFX)
-- * v235 SprintServer refuses on SprintBlocked (what MeterItemServer sets while the Shield is up)
-- usage: lune run test_v235_compat.luau [dump dir]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local luau = require("@lune/luau"); local process = require("@lune/process")
local DUMP = process.args[1] or "/home/user/tab/work/rbx/laneC2/src235/"
local OLD = "/home/user/tab/work/rbx/laneC2/src/"
local HERE = "/home/user/tab/files/game/night/modules/ItemsV2/"
local pass, fail = 0, 0
local function check(c, m) if c then pass += 1 print("PASS " .. m) else fail += 1 print("FAIL " .. m) end end
local env = setmetatable({ Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum,
	UDim2 = roblox.UDim2, UDim = roblox.UDim, NumberSequence = roblox.NumberSequence, ColorSequence = roblox.ColorSequence, NumberRange = roblox.NumberRange,
	script = nil, game = nil }, { __index = _G })
local function load(path) return luau.load(fs.readFile(path), { debugName = path, environment = env })() end
local Core = load(DUMP .. "ReplicatedStorage.SOPActionHUDCore.lua")
local Icons = load(DUMP .. "ReplicatedStorage.SOPIcons.lua")
local Defs = load(HERE .. "ItemDefs.lua")
local tools = roblox.deserializeModel(fs.readFile(HERE .. "ItemsV2-Tools-mesh.rbxm"))
check(#tools == #Defs.Order and #tools == 14, "14 mesh tools, one per ItemDefs entry")
for _, t in ipairs(tools) do
	local id = t:GetAttribute("ItemId")
	local d = Defs.Items[id]
	local ic = Core.actionFor(t, Defs)
	local img = Icons.get(ic)
	check(d and ic == d.action and ic ~= "act_use" and type(img) == "string" and img:match("^rbxassetid://%d+$") ~= nil,
		("%s: v235 HUD shows %s (%s)"):format(id, tostring(ic), tostring(img)))
	local u = Core.usesFor(t, Defs)
	if (d.uses or 0) > 0 then check(u == d.uses, ("%s: uses badge %s"):format(id, tostring(u))) else check(u == nil, id .. ": no uses badge (unlimited / meter)") end
	-- a tool without the attribute still resolves (ItemDefs action wins)
	t:SetAttribute("ActionIcon", nil)
	check(Core.actionFor(t, Defs) == d.action, id .. ": icon comes from ItemDefs even without the tool attribute")
end
for _, n in ipairs({ "ServerScriptService.ItemHandler", "StarterPlayer.StarterPlayerScripts.ItemClient", "ReplicatedStorage.ItemSystem.ItemDefs",
	"ServerScriptService.RoundSystem", "ServerScriptService.ItemCap", "ServerScriptService.BotAI", "ServerScriptService.CombatUtil",
	"ServerScriptService.KnockTag", "ReplicatedStorage.ItemSystem.ProjectileFX", "ReplicatedStorage.ItemSystem.Ballistics" }) do
	local a, b = fs.isFile(OLD .. n .. ".lua") and fs.readFile(OLD .. n .. ".lua"), fs.isFile(DUMP .. n .. ".lua") and fs.readFile(DUMP .. n .. ".lua")
	check(a and b and a == b, n .. " unchanged since v232 (the patches and test_itemsv2 apply as built)")
end
local sprint = fs.readFile(DUMP .. "ServerScriptService.SprintServer.lua")
check(sprint:find('GetAttribute("SprintBlocked")', 1, true) ~= nil, "SprintServer refuses while SprintBlocked (Shield raised)")
local hud = fs.readFile(DUMP .. "StarterPlayer.StarterPlayerScripts.SOPActionHUD.lua")
check(hud:find('GetAttribute("MeterValue")', 1, true) ~= nil, "SOPActionHUD draws the meter arc from the tool's MeterValue")
print(("== ItemsV2 vs live game scripts: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("TESTS FAILED") end
