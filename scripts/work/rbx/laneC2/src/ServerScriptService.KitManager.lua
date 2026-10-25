local KitManager = {}
local playerKits = {}

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Cosmetic avatar builder (optional: skipped if it fails to load).
local KitAvatarBuilder = nil
task.spawn(function()
	local m = ReplicatedStorage:WaitForChild("KitAvatarBuilder", 10)
	if m then
		local ok, mod = pcall(require, m)
		if ok then KitAvatarBuilder = mod end
	end
end)

--[[
	KITS — stats are relative to the base (16 walk, 50 jump, mass 1.0).
	mass = knockback resistance: HIGHER = harder to push off (good), LOWER = flies further (risky).
	Rarity guides overall power, but every kit keeps a clear identity (speed / jump / heavy / ability).
--]]
KitManager.Kits = {
	-- COMMON: simple, one clear strength
	Default = {name = "Default", walkSpeedBonus = 0, jumpPowerBonus = 0, mass = 1.0},
	Kangaroo = {name = "Kangaroo", walkSpeedBonus = 2, jumpPowerBonus = 25, mass = 0.7},
	Flash = {name = "Flash", walkSpeedBonus = 9, jumpPowerBonus = 0, mass = 0.55},
	Tank = {name = "Tank", walkSpeedBonus = -3, jumpPowerBonus = -4, mass = 2.2},

	-- RARE: a clear niche, mild downside
	Swimmer = {name = "Swimmer", walkSpeedBonus = 3, jumpPowerBonus = 6, mass = 0.9},
	["Hot Potato"] = {name = "Hot Potato", walkSpeedBonus = 1, jumpPowerBonus = 4, mass = 1.3},
	Sloth = {name = "Sloth", walkSpeedBonus = 2, jumpPowerBonus = 5, mass = 0.9}, -- lie down: immune, immobile

	-- EPIC: solid all-rounders with utility
	Phantom = {name = "Phantom", walkSpeedBonus = 5, jumpPowerBonus = 8, mass = 0.6},
	["Web Shooter"] = {name = "Web Shooter", walkSpeedBonus = 4, jumpPowerBonus = 16, mass = 0.7},
	Builderman = {name = "Builderman", walkSpeedBonus = 1, jumpPowerBonus = 7, mass = 0.95},

	-- LEGENDARY: strong + utility
	["Keyboard Warrior"] = {name = "Keyboard Warrior", walkSpeedBonus = 3, jumpPowerBonus = 8, mass = 0.85},
	Phoenix = {name = "Phoenix", walkSpeedBonus = 4, jumpPowerBonus = 10, mass = 0.8}, -- second chance
	Judas = {name = "Judas", walkSpeedBonus = 4, jumpPowerBonus = 8, mass = 0.7}, -- blink behind a targeted foe

	-- MYTHICAL: high-end
	Berserker = {name = "Berserker", walkSpeedBonus = 3, jumpPowerBonus = 6, mass = 1.15},
	Infinity = {name = "Infinity", walkSpeedBonus = 2, jumpPowerBonus = 12, mass = 0.7},
	Necromancer = {name = "Necromancer", walkSpeedBonus = 2, jumpPowerBonus = 8, mass = 0.85}, -- raise skeletons

	-- CELESTIAL: the best — strong but still fair
	Seraph = {name = "Seraph", walkSpeedBonus = 7, jumpPowerBonus = 26, mass = 0.5},
	Chronos = {name = "Chronos", walkSpeedBonus = 6, jumpPowerBonus = 18, mass = 0.55},
}

local KitMorph = nil
task.spawn(function()
	local ok, mod = pcall(require, game:GetService("ServerScriptService"):WaitForChild("KitMorph", 10))
	if ok then KitMorph = mod end
end)

function KitManager:setKit(player, kitName)
	if self.Kits[kitName] then
		playerKits[player] = kitName
		player:SetAttribute("CurrentKit", kitName)
		-- Only morph into the kit avatar while IN A ROUND. In the lobby the player
		-- keeps their normal avatar.
		if KitMorph then
			if player:GetAttribute("InRound") then
				task.spawn(function() KitMorph.equip(player, kitName) end)
			elseif KitMorph.isMorphed(player) then
				task.spawn(function() KitMorph.unequip(player) end)
			end
		end
		return true
	end
	return false
end

-- Morph into the equipped kit when a round starts; revert when it ends.
local function watchInRound(player)
	player:GetAttributeChangedSignal("InRound"):Connect(function()
		if not KitMorph then return end
		if player:GetAttribute("InRound") then
			task.spawn(function()
				local kit = KitManager:getKitName(player)
				if kit then KitMorph.equip(player, kit) end
			end)
		else
			task.spawn(function()
				if KitMorph.isMorphed(player) then KitMorph.unequip(player) end
			end)
		end
	end)
end

function KitManager:getKitName(player)
	return playerKits[player] or "Default"
end

function KitManager:getKit(player)
	return self.Kits[playerKits[player] or "Default"]
end

function KitManager:applyKit(player)
	local kit = self:getKit(player)
	local char = player.Character
	if not char then task.wait(0.3); char = player.Character end
	if not char then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum then
		hum.WalkSpeed = 16 + (kit.walkSpeedBonus or 0)
		hum.JumpPower = 50 + (kit.jumpPowerBonus or 0)
	end
	if root and kit.mass then
		root.CustomPhysicalProperties = PhysicalProperties.new(kit.mass, 0.7, 0.5)
	end
	-- avatar morphing is handled by KitMorph (R6 kit rigs), not block armor
end

function KitManager:resetStats(player)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum then
		-- v44: end any speed effects (slow/freeze/boost) left over from the round before resetting
		local cs = game:GetService("ServerScriptService"):FindFirstChild("CombatUtil")
		if cs then pcall(function() require(cs).clearAll(hum) end) end
		hum.WalkSpeed = 16; hum.JumpPower = 50
	end
	if root then root.CustomPhysicalProperties = PhysicalProperties.new(1.0, 0.7, 0.5) end
	if KitAvatarBuilder then
		pcall(function() KitAvatarBuilder.clear(char) end)
	end
end

-- Watch InRound so the kit avatar is applied during rounds and removed in the lobby.
local function hookChar(player)
	watchInRound(player)
	player.CharacterAdded:Connect(function(char)
		-- a fresh (normal) character spawned - if still in a round, re-morph into the kit
		task.wait(0.4)
		if KitMorph and player:GetAttribute("InRound") and not KitMorph.isMorphed(player) then
			local kit = KitManager:getKitName(player)
			if kit then task.spawn(function() KitMorph.equip(player, kit) end) end
		end
	end)
end
Players.PlayerAdded:Connect(hookChar)
for _, player in ipairs(Players:GetPlayers()) do
	hookChar(player)
end

-- v59: forget a player's kit entry when they leave
Players.PlayerRemoving:Connect(function(p) playerKits[p] = nil end)

return KitManager
