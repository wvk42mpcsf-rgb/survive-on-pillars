-- test_install.luau (ItemsV2, Tab lane C2, Oct 14 2026): checks a place AFTER apply_itemsv2.luau against the place BEFORE it.
-- usage: lune run test_install.luau <before.rbxl> <after.rbxl> <NNN> [--roundsystem]
-- Proves: the 14 new tools are ServerStorage.Items; all 326 old tools sit untouched in ServerStorage.SOPv<NNN>_Removed.Items_old;
-- every script outside ServerStorage is byte-identical to before EXCEPT ItemDefs / ItemCap / ItemHandler (+ RoundSystem
-- with --roundsystem), and those equal the tested module files; the originals are kept; the 5 new scripts + 2 remotes exist;
-- DataManager / DataSaveCore / RoundSystem / water / battle pass / streaks / ActionHUD / Sprint are untouched.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process"); local luau = require("@lune/luau")
local BEFORE, AFTER, NNN = process.args[1], process.args[2], process.args[3]
local WITH_RS = process.args[4] == "--roundsystem"
local V2 = "/home/user/tab/files/game/night/modules/ItemsV2/"
local MET = "/home/user/tab/files/game/night/modules/MeterItem/"
local pass, fail = 0, 0
local function check(c, m) if c then pass += 1 print("PASS " .. m) else fail += 1 print("FAIL " .. m) end end
local A = roblox.deserializePlace(fs.readFile(BEFORE))
local B = roblox.deserializePlace(fs.readFile(AFTER))
local function scripts(g)
	local t, n = {}, 0
	for _, d in g:GetDescendants() do
		if d:IsA("LuaSourceContainer") and not d:IsDescendantOf(g:GetService("ServerStorage")) then
			local k = d:GetFullName()
			t[k] = d n += 1
		end
	end
	return t, n
end
local sa, na = scripts(A)
local sb, nb = scripts(B)
local CHANGED = { ["ReplicatedStorage.ItemSystem.ItemDefs"] = V2 .. "ItemDefs.lua", ["ServerScriptService.ItemCap"] = V2 .. "ItemCap.lua",
	["ServerScriptService.ItemHandler"] = V2 .. "patches/ItemHandler.v232-patched.lua" }
if WITH_RS then CHANGED["ServerScriptService.RoundSystem"] = V2 .. "patches/RoundSystem.v232-patched.lua" end
local NEW = { ["ReplicatedStorage.SOPMeterItem"] = MET .. "SOPMeterItem.lua", ["ServerScriptService.MeterItemServer"] = MET .. "MeterItemServer.lua",
	["StarterPlayer.StarterPlayerScripts.MeterItemClient"] = MET .. "MeterItemClient.lua", ["ServerScriptService.ItemsV2Server"] = V2 .. "ItemsV2Server.lua",
	["StarterPlayer.StarterPlayerScripts.ItemsV2Client"] = V2 .. "ItemsV2Client.lua" }
local sameN, bad = 0, {}
for k, d in pairs(sa) do
	local e = sb[k]
	if not e then table.insert(bad, "gone: " .. k)
	elseif CHANGED[k] then
		check(e.Source == fs.readFile(CHANGED[k]) and e.Source ~= d.Source, k .. ": replaced with the tested ItemsV2 source")
		check(e.ClassName == d.ClassName and (not e:IsA("BaseScript") or e.Disabled == d.Disabled), k .. ": same class / enabled state")
	elseif e.Source ~= d.Source or e.ClassName ~= d.ClassName or (e:IsA("BaseScript") and e.Disabled ~= d.Disabled) then table.insert(bad, "changed: " .. k)
	else sameN += 1 end
end
for k, e in pairs(sb) do
	if not sa[k] then
		if NEW[k] then check(e.Source == fs.readFile(NEW[k]) and not (e:IsA("BaseScript") and e.Disabled), k .. ": new, enabled, = module file")
		else table.insert(bad, "unexpected new: " .. k) end
	end
end
for _, b in ipairs(bad) do print("  " .. b) end
check(#bad == 0, ("every other script outside ServerStorage is byte-identical (%d of %d before; %d after)"):format(sameN, na, nb))
check(nb == na + 5, "exactly 5 new scripts")
for _, k in ipairs({ "ServerScriptService.RoundSystem", "ServerScriptService.WaterDeath", "ServerScriptService.DataManager", "ServerScriptService.DataSaveCore",
	"ServerScriptService.BattlePassXP", "ServerScriptService.BattlePassClaimServer", "ServerScriptService.StreakServer", "ServerScriptService.SprintServer",
	"StarterPlayer.StarterPlayerScripts.SOPActionHUD", "ReplicatedStorage.SOPActionHUDCore", "ServerScriptService.BotAI", "StarterPlayer.StarterPlayerScripts.ItemClient",
	"ServerScriptService.CombatUtil", "ServerScriptService.KnockTag" }) do
	if sa[k] then
		if k == "ServerScriptService.RoundSystem" and WITH_RS then
			local _, n = sb[k].Source:gsub("%[ItemsV2%]", "")
			check(n == 1 and sb[k].Source:gsub("\t[^\n]-%[ItemsV2%][^\n]*\n", "", 1) == sa[k].Source, k .. ": exactly the 1-line hand-off, nothing else")
		else
			check(sb[k].Source == sa[k].Source, k .. ": untouched")
		end
	else print("  (no " .. k .. " in this place)") end
end
for k, d in pairs(sb) do if CHANGED[k] or NEW[k] then check(pcall(luau.compile, d.Source), k .. ": compiles") end end
-- the tools
local SSa, SSb = A:GetService("ServerStorage"), B:GetService("ServerStorage")
local oldItems = SSa:FindFirstChild("Items")
local bk = SSb:FindFirstChild("SOPv" .. NNN .. "_Removed")
check(bk ~= nil, "undo folder ServerStorage.SOPv" .. NNN .. "_Removed exists")
local kept = bk and bk:FindFirstChild("Items_old")
local namesA, namesK = {}, {}
for _, c in oldItems:GetChildren() do table.insert(namesA, c.ClassName .. ":" .. c.Name .. ":" .. #c:GetDescendants()) end
if kept then for _, c in kept:GetChildren() do table.insert(namesK, c.ClassName .. ":" .. c.Name .. ":" .. #c:GetDescendants()) end end
table.sort(namesA) table.sort(namesK)
check(#namesA > 0 and table.concat(namesA, "|") == table.concat(namesK, "|"), ("all %d old item tools kept in the undo folder, same names and part counts"):format(#namesA))
for _, n in ipairs({ "ItemDefs_old", "ItemCap_old", "ItemHandler_old" }) do
	local o = bk and bk:FindFirstChild(n)
	local orig = (n == "ItemDefs_old" and sa["ReplicatedStorage.ItemSystem.ItemDefs"]) or (n == "ItemCap_old" and sa["ServerScriptService.ItemCap"]) or sa["ServerScriptService.ItemHandler"]
	check(o ~= nil and o.Source == orig.Source and (not o:IsA("BaseScript") or o.Disabled), n .. ": the original kept for undo (scripts disabled)")
end
if WITH_RS then local o = bk:FindFirstChild("RoundSystem_old") check(o ~= nil and o.Disabled and o.Source == sa["ServerScriptService.RoundSystem"].Source, "RoundSystem_old kept, disabled") end
local items = SSb:FindFirstChild("Items")
local Defs = luau.load(sb["ReplicatedStorage.ItemSystem.ItemDefs"].Source, { environment = setmetatable({ Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum }, { __index = _G }) })()
local nItems, nMesh, okIds = 0, 0, true
for _, t in items:GetChildren() do
	if t:IsA("Tool") then
		nItems += 1
		local id = t:GetAttribute("ItemId")
		if not (id and Defs.Items[id] and Defs.Items[id].tool == t.Name) then okIds = false print("  bad tool", t.Name, id) end
		if not t:FindFirstChild("Handle") then okIds = false print("  no Handle", t.Name) end
		for _, p in t:GetDescendants() do if p:IsA("MeshPart") then nMesh += 1 end end
	end
end
check(nItems == 14 and #items:GetChildren() == 14, "ServerStorage.Items holds exactly the 14 new tools")
check(okIds, "every new tool has its ItemId (= an ItemDefs entry whose tool name matches) and a Handle")
check(nMesh == 111, ("the real meshes are in (%d MeshParts)"):format(nMesh))
local nOther = 0
for _, d in B:GetDescendants() do if d.Name == "Items" and d:IsA("Folder") and d ~= items then nOther += 1 end end
check(nOther == 0, "no second Items folder anywhere")
local RSb = B:GetService("ReplicatedStorage")
check(RSb:FindFirstChild("ItemsV2Event") and RSb.ItemsV2Event:IsA("RemoteEvent") and RSb:FindFirstChild("SOPMeterItemAction") and RSb.SOPMeterItemAction:IsA("RemoteEvent"), "the 2 RemoteEvents exist up front")
-- StarterPack / Workspace untouched
local function kids(g, svc) local t = {} for _, c in g:GetService(svc):GetChildren() do table.insert(t, c.ClassName .. c.Name) end table.sort(t) return table.concat(t, ",") end
check(kids(A, "Workspace") == kids(B, "Workspace") and kids(A, "StarterPack") == kids(B, "StarterPack") and kids(A, "StarterGui") == kids(B, "StarterGui"), "Workspace / StarterPack / StarterGui top level unchanged (map, pillars, water, GUIs)")
print(("== ItemsV2 install check: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("TESTS FAILED") end
