-- InventoryManager: tracks each player's unlocked kits and items
local InventoryManager = {}
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- BadgeManager is optional: if it is missing we simply skip badge awards.
local BadgeManager = nil
task.spawn(function()
	local m = SSS:WaitForChild("BadgeManager", 10)
	if m then
		local ok, mod = pcall(require, m)
		if ok then BadgeManager = mod end
	end
end)

-- Data: player -> {kits = {KitName = true}, items = {ItemName = count}}
local playerData = {}

-- Kit rarity definitions (must match RollUI.Builder kits)
local kitRarities = {
	Default = "COMMON", Kangaroo = "COMMON", Flash = "COMMON", Tank = "COMMON",
	Swimmer = "RARE", ["Hot Potato"] = "RARE", Sloth = "RARE",
	Phantom = "EPIC", ["Web Shooter"] = "EPIC", Builderman = "EPIC",
	["Keyboard Warrior"] = "LEGENDARY", Phoenix = "LEGENDARY", Judas = "LEGENDARY",
	Berserker = "MYTHICAL", Infinity = "MYTHICAL", Necromancer = "MYTHICAL",
	Seraph = "CELESTIAL", Chronos = "CELESTIAL"
}

-- Initialize player data on join
local function initPlayer(player)
	if not playerData[player] then
		playerData[player] = {kits = {}, items = {}}
	end
end

Players.PlayerAdded:Connect(initPlayer)
-- v73 (Tab night shift): keep a leaving player's kits for 60 s. DataManager's leave save reads them; clearing them in the
-- same PlayerRemoving moment only worked because Roblox happens to run DataManager's handler first (handlers fire newest
-- first). If that order ever changed, the leave save would have written an EMPTY kit list.
Players.PlayerRemoving:Connect(function(player)
	task.delay(60, function()
		if player.Parent ~= Players then playerData[player] = nil end
	end)
end)

-- Initialize existing players
for _, player in ipairs(Players:GetPlayers()) do
	initPlayer(player)
end

-- Replace a player's entire owned kit set (used by data persistence)
function InventoryManager:setKits(player, kitList)
	initPlayer(player)
	playerData[player].kits = {}
	for _, kitName in ipairs(kitList or {}) do
		playerData[player].kits[kitName] = true
	end
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then
		ev:FireClient(player, "FullKitList", playerData[player].kits)
	end
end

-- Add a kit to player's inventory (called when they unlock it)
function InventoryManager:addKit(player, kitName)
	initPlayer(player)
	local wasOwned = playerData[player].kits[kitName] == true
	playerData[player].kits[kitName] = true
	-- Fire remote to client to update UI
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then ev:FireClient(player, "KitAdded", kitName) end
	-- Milestone: award the Celestial Blessing badge the FIRST time a CELESTIAL kit
	-- is genuinely unlocked (not when restoring saved kits via setKits).
	if not wasOwned and kitRarities[kitName] == "CELESTIAL" and BadgeManager then
		BadgeManager:award(player, "CelestialBlessing")
	end
	return true
end

-- Check if player owns a kit
function InventoryManager:hasKit(player, kitName)
	return playerData[player] and playerData[player].kits[kitName] == true
end

-- Get all owned kits for a player
function InventoryManager:getKits(player)
	initPlayer(player)
	return playerData[player].kits
end

-- Add an item to inventory
function InventoryManager:addItem(player, itemName, amount)
	initPlayer(player)
	amount = amount or 1
	local data = playerData[player]
	data.items[itemName] = (data.items[itemName] or 0) + amount
	local ev = ReplicatedStorage:FindFirstChild("InventoryUpdate")
	if ev then ev:FireClient(player, "ItemAdded", {name = itemName, count = data.items[itemName]}) end
end

-- Remove an item
function InventoryManager:removeItem(player, itemName, amount)
	initPlayer(player)
	amount = amount or 1
	local data = playerData[player]
	if data.items[itemName] then
		data.items[itemName] = math.max(0, data.items[itemName] - amount)
		if data.items[itemName] <= 0 then data.items[itemName] = nil end
	end
end

-- Get all items
function InventoryManager:getItems(player)
	initPlayer(player)
	return playerData[player].items
end

-- NOTE: Do NOT auto-add kits on SelectKit. Owning a kit must come from
-- the roll system or reward systems only, otherwise players can unlock every
-- kit just by clicking them in the Classes UI.

return InventoryManager
