-- IndexMilestoneHandler — grants collection milestone rewards (server-authoritative).
-- Client fires ClaimIndexMilestone(index); we validate ownership + not-already-claimed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Catalog = require(ReplicatedStorage:WaitForChild("BlessingCatalog", 10))
local InventoryManager = require(ServerScriptService:WaitForChild("InventoryManager", 10))
local ServerUtil = require(ServerScriptService:WaitForChild("ServerUtil", 10))
local AntiCheat = require(ServerScriptService:WaitForChild("AntiCheat", 10))

local remote = ReplicatedStorage:FindFirstChild("ClaimIndexMilestone")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimIndexMilestone"
	remote.Parent = ReplicatedStorage
end

local function ownedCount(player)
	local kits = InventoryManager:getKits(player)
	local n = 0
	for _, b in ipairs(Catalog.List) do
		if kits[b.name] then n += 1 end
	end
	return n
end

-- Push the player's claimed-milestone table to their client.
local function pushMilestones(player)
	local out = {}
	for i = 1, #Catalog.Milestones do
		if player:GetAttribute("IndexMilestone_" .. i) == true then
			out[tostring(i)] = true
		end
	end
	remote:FireClient(player, "Milestones", out)
end

remote.OnServerEvent:Connect(function(player, index)
	if type(index) ~= "number" then return end
	index = math.floor(index)
	local m = Catalog.Milestones[index]
	if not m then return end
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ClaimIndexMilestone", 5, 2) then return end

	local attr = "IndexMilestone_" .. index
	if player:GetAttribute(attr) == true then return end -- already claimed
	if ownedCount(player) < m.count then return end    -- not enough blessings

	-- mark FIRST so a rapid double-fire can't double-grant
	player:SetAttribute(attr, true)

	if m.reward == "coins" then
		ServerUtil:addCoins(player, m.amount)
	elseif m.reward == "rolls" then
		ServerUtil:addAttribute(player, "Rolls", m.amount, 0)
	end

	remote:FireClient(player, "Granted", index, m.label)
	pushMilestones(player)
end)

-- Send current claimed state to each player once their data is loaded.
local function onPlayerReady(player)
	task.wait(0.5)
	pushMilestones(player)
end

local loadedEvent = ServerScriptService:FindFirstChild("DataLoadedEvent")
if loadedEvent then
	loadedEvent.Event:Connect(function(player)
		task.spawn(onPlayerReady, player)
	end)
end

for _, player in ipairs(Players:GetPlayers()) do
	if player:GetAttribute("DataLoaded") then task.spawn(onPlayerReady, player) end
end

print("[IndexMilestoneHandler] Ready")