-- InventoryRequestHandler: sends player's unlocked kits when client requests
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")

local InventoryManager = require(SSS:WaitForChild("InventoryManager", 5))
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local requestEvent = ReplicatedStorage:WaitForChild("RequestInventory", 5)
local updateEvent = ReplicatedStorage:WaitForChild("InventoryUpdate", 5)

requestEvent.OnServerEvent:Connect(function(player)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "RequestInventory", 4, 5) then return end
	local kits = InventoryManager:getKits(player)
	updateEvent:FireClient(player, "FullKitList", kits)
end)
