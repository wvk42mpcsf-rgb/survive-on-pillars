-- apply_itemsv2.luau (ItemsV2 + MeterItem install, Tab lane C2, Oct 14 2026) — FOR LANE A (the only lane that writes the rbxl).
-- usage:  lune run apply_itemsv2.luau <place.rbxl> <NNN> [--roundsystem]
--   <place.rbxl>    the working copy lane A is building (written IN PLACE, like apply_v23x.luau). Never the live file directly.
--   <NNN>           the version being built (e.g. 237): the undo folder is ServerStorage.SOPv<NNN>_Removed
--   --roundsystem   also apply the OPTIONAL 1-line RoundSystem hand-off (rarity weighting). Default: RoundSystem untouched.
-- What it does (nothing is ever destroyed; every original goes into ServerStorage.SOPv<NNN>_Removed):
--   1. ServerStorage.Items (the 326 old tools)          -> moved into the undo folder as "Items_old"; a NEW
--      ServerStorage.Items gets the 14 mesh tools from ItemsV2-Tools-mesh.rbxm
--   2. ReplicatedStorage.ItemSystem.ItemDefs            -> original cloned into the undo folder (ItemDefs_old), Source = ItemsV2/ItemDefs.lua
--   3. ServerScriptService.ItemCap                      -> original cloned (ItemCap_old), Source = ItemsV2/ItemCap.lua
--   4. ServerScriptService.ItemHandler                  -> original cloned (ItemHandler_old, Disabled), Source patched by
--      MeterItem/patches/apply_itemhandler_patch.py THEN ItemsV2/patches/apply_itemhandler_v2.py (python3, temp file)
--   5. NEW: ReplicatedStorage.SOPMeterItem (ModuleScript), ServerScriptService.MeterItemServer (Script),
--      StarterPlayer.StarterPlayerScripts.MeterItemClient (LocalScript), ServerScriptService.ItemsV2Server (Script),
--      StarterPlayer.StarterPlayerScripts.ItemsV2Client (LocalScript), and the RemoteEvents ReplicatedStorage.ItemsV2Event +
--      ReplicatedStorage.SOPMeterItemAction (the servers create them if missing; made up front so clients never wait)
--   6. only with --roundsystem: ServerScriptService.RoundSystem original cloned (RoundSystem_old, Disabled), 1 line added
-- It refuses (error, nothing written) if ItemsV2 is already in, a target is missing, or a patch anchor doesn't match.
-- It does NOT touch: ItemClient, BotAI, CombatUtil, KnockTag, BotBackpack, the ActionHUD, Sprint, the battle pass, streaks,
-- DataManager/DataSaveCore, the Shop, the lobby, water/rise.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process")
local PATH, NNN = process.args[1], process.args[2]
local WITH_RS = false
for i = 3, #process.args do if process.args[i] == "--roundsystem" then WITH_RS = true end end
assert(PATH and NNN and NNN:match("^%d+$"), "usage: lune run apply_itemsv2.luau <place.rbxl> <NNN> [--roundsystem]")
local MOD = "/home/user/tab/files/game/night/modules/"
local V2, MET = MOD .. "ItemsV2/", MOD .. "MeterItem/"
local Instance = roblox.Instance

local game = roblox.deserializePlace(fs.readFile(PATH))
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local SPS = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local IS = RS:FindFirstChild("ItemSystem")
local defs = IS and IS:FindFirstChild("ItemDefs")
local function need(x, what) assert(x, "missing " .. what .. " (nothing written)") return x end
need(SPS, "StarterPlayer.StarterPlayerScripts"); need(defs, "ReplicatedStorage.ItemSystem.ItemDefs")
local items = need(SS:FindFirstChild("Items"), "ServerStorage.Items")
local cap = need(SSS:FindFirstChild("ItemCap"), "ServerScriptService.ItemCap")
local ih = need(SSS:FindFirstChild("ItemHandler"), "ServerScriptService.ItemHandler")
local rsys = need(SSS:FindFirstChild("RoundSystem"), "ServerScriptService.RoundSystem")
assert(not defs.Source:find("Defs.VERSION = 300", 1, true), "ItemsV2 is already installed (ItemDefs VERSION 300); nothing written")
for _, pair in ipairs({ { RS, "SOPMeterItem" }, { SSS, "MeterItemServer" }, { SPS, "MeterItemClient" }, { SSS, "ItemsV2Server" }, { SPS, "ItemsV2Client" } }) do
	assert(not pair[1]:FindFirstChild(pair[2]), pair[2] .. " already exists; nothing written")
end
-- the 2 Python patchers run on a temp copy of the source (each refuses unless every anchor matches exactly once)
local TMP = "/tmp/apply_itemsv2_" .. tostring(os.time())
local function patch(src, scripts)
	fs.writeFile(TMP .. ".lua", src)
	for _, py in ipairs(scripts) do
		local r = (process.exec or process.spawn)("python3", { py, TMP .. ".lua" })
		print("  " .. (r.stdout:gsub("%s+$", "")) .. (r.stderr ~= "" and (" | " .. r.stderr:gsub("%s+$", "")) or ""))
		assert(r.ok, "patch failed: " .. py .. " (nothing written)")
	end
	local out = fs.readFile(TMP .. ".lua"); fs.removeFile(TMP .. ".lua")
	return out
end
local ihNew = patch(ih.Source, { MET .. "patches/apply_itemhandler_patch.py", V2 .. "patches/apply_itemhandler_v2.py" })
local tested = fs.readFile(V2 .. "patches/ItemHandler.v232-patched.lua")
print(ihNew == tested and "  ItemHandler result == the patched copy every ItemsV2 test ran on (byte for byte)"
	or "  WARNING: ItemHandler result differs from patches/ItemHandler.v232-patched.lua (ItemHandler changed since v236): re-run the tests on this place's dump")
local rsNew = WITH_RS and patch(rsys.Source, { V2 .. "patches/apply_roundsystem_v2.py" }) or nil
local newTools = roblox.deserializeModel(fs.readFile(V2 .. "ItemsV2-Tools-mesh.rbxm"))
assert(#newTools == 14, "ItemsV2-Tools-mesh.rbxm should hold 14 tools")

-- ===== from here on the place is changed (written only at the end) =====
local bk = SS:FindFirstChild("SOPv" .. NNN .. "_Removed")
if not bk then bk = Instance.new("Folder"); bk.Name = "SOPv" .. NNN .. "_Removed"; bk.Parent = SS end
local function keep(inst, name, disable)
	local c = inst:Clone(); c.Name = name
	if disable and c:IsA("BaseScript") then c.Disabled = true end
	c.Parent = bk
	print("kept", inst:GetFullName(), "->", c:GetFullName())
end
-- 1. the old tools: moved, not cloned (326 tools)
local nOld = #items:GetChildren()
items.Name = "Items_old"; items.Parent = bk
print("moved ServerStorage.Items (" .. nOld .. " children) ->", items:GetFullName())
local newItems = Instance.new("Folder"); newItems.Name = "Items"
for _, t in ipairs(newTools) do t.Parent = newItems end
newItems.Parent = SS
print("new ServerStorage.Items:", #newItems:GetChildren(), "tools")
-- 2-4. sources
keep(defs, "ItemDefs_old", false); defs.Source = fs.readFile(V2 .. "ItemDefs.lua")
keep(cap, "ItemCap_old", false); cap.Source = fs.readFile(V2 .. "ItemCap.lua")
keep(ih, "ItemHandler_old", true); ih.Source = ihNew
if rsNew then keep(rsys, "RoundSystem_old", true); rsys.Source = rsNew; print("RoundSystem: 1-line hand-off applied") else print("RoundSystem: untouched") end
-- 5. new scripts + remotes
local function add(parent, name, class, file)
	local s = Instance.new(class); s.Name = name; s.Source = fs.readFile(file); s.Parent = parent
	print("new", s:GetFullName(), class, #s.Source)
end
add(RS, "SOPMeterItem", "ModuleScript", MET .. "SOPMeterItem.lua")
add(SSS, "MeterItemServer", "Script", MET .. "MeterItemServer.lua")
add(SPS, "MeterItemClient", "LocalScript", MET .. "MeterItemClient.lua")
add(SSS, "ItemsV2Server", "Script", V2 .. "ItemsV2Server.lua")
add(SPS, "ItemsV2Client", "LocalScript", V2 .. "ItemsV2Client.lua")
for _, n in ipairs({ "ItemsV2Event", "SOPMeterItemAction" }) do
	if not RS:FindFirstChild(n) then local e = Instance.new("RemoteEvent"); e.Name = n; e.Parent = RS; print("new remote", e:GetFullName()) end
end
fs.writeFile(PATH, roblox.serializePlace(game))
print("APPLIED ItemsV2 (undo folder ServerStorage.SOPv" .. NNN .. "_Removed)")
