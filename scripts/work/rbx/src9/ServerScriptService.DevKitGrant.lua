-- DevKitGrant — gives ALL kits to specific developer accounts only.
-- ⚙️ Add/remove UserIds here. Nobody else is affected.
-- Grants on DataLoadedEvent (fires AFTER DataManager applies saved data), so the
-- saved-data load can't wipe the grant. Re-grants after autosaves too.
local DEV_USER_IDS = {
	[681077373] = true, -- KryptonationYT
}

-- Dev-only infinite rolls for testing. Keeps the dev's Rolls attribute topped up to
-- DEV_ROLLS whenever it drops below. Other players are NEVER touched.
local DEV_ROLLS = 1000

local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local InventoryManager = require(SSS:WaitForChild("InventoryManager", 10))
local KitManager = require(SSS:WaitForChild("KitManager", 10))

local function kitCount()
	local n = 0
	for _ in pairs(KitManager.Kits) do n = n + 1 end
	return n
end

local function grantAll(player)
	if not DEV_USER_IDS[player.UserId] then return end
	for kitName in pairs(KitManager.Kits) do
		InventoryManager:addKit(player, kitName)
	end
	player:SetAttribute("DevGranted", true)
end

-- Unconditional dev-only top-up loop: re-grants every 3s for the whole session.
-- Only touches DEV_USER_IDS accounts, and addKit on an owned kit is a no-op set,
-- so this is effectively free. Guarantees the grant survives any data-load timing.
task.spawn(function()
	while true do
		task.wait(3)
		for _, player in ipairs(Players:GetPlayers()) do
			if DEV_USER_IDS[player.UserId] and player:GetAttribute("DataLoaded") then
				if (player:GetAttribute("Rolls") or 0) < DEV_ROLLS then
					player:SetAttribute("Rolls", DEV_ROLLS)
				end
				local before = 0
				for _ in pairs(InventoryManager:getKits(player)) do before = before + 1 end
				if before < kitCount() then
					for kitName in pairs(KitManager.Kits) do
						InventoryManager:addKit(player, kitName)
					end
					player:SetAttribute("DevGranted", true)
				end
				local after = 0
				for _ in pairs(InventoryManager:getKits(player)) do after = after + 1 end
				player:SetAttribute("DevKitCount", after)
			end
		end
	end
end)

print("[DevKitGrant] Ready")
