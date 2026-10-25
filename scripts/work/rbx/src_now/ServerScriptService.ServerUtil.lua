-- ServerUtil: shared server-side helpers to reduce duplication and centralize economy/stat access.
-- Use this everywhere instead of repeating leaderstats/attribute boilerplate.

local Players = game:GetService("Players")

local ServerUtil = {}

-- Leaderstats helpers
function ServerUtil:getLeaderstats(player)
	if not player or not player:IsA("Player") then return nil end
	return player:FindFirstChild("leaderstats")
end

function ServerUtil:getStat(player, statName)
	local ls = ServerUtil:getLeaderstats(player)
	return ls and ls:FindFirstChild(statName) or nil
end

function ServerUtil:getCoins(player)
	local stat = ServerUtil:getStat(player, "Coins")
	return stat and stat.Value or 0
end

function ServerUtil:addCoins(player, amount)
	local stat = ServerUtil:getStat(player, "Coins")
	if stat and stat:IsA("IntValue") then
		stat.Value = math.max(0, stat.Value + math.floor(amount or 0))
		return true
	end
	return false
end

function ServerUtil:getWins(player)
	local stat = ServerUtil:getStat(player, "Wins")
	return stat and stat.Value or 0
end

function ServerUtil:addWins(player, amount)
	local stat = ServerUtil:getStat(player, "Wins")
	if stat and stat:IsA("IntValue") then
		stat.Value = math.max(0, stat.Value + math.floor(amount or 0))
		return true
	end
	return false
end

-- Attribute helpers
function ServerUtil:getAttribute(player, name, default)
	return player:GetAttribute(name) or default
end

function ServerUtil:setAttribute(player, name, value)
	player:SetAttribute(name, value)
end

function ServerUtil:addAttribute(player, name, amount, default)
	local current = player:GetAttribute(name) or default or 0
	player:SetAttribute(name, current + amount)
	return current + amount
end

-- Combat helpers
function ServerUtil:getAliveCharacter(player)
	if not player or not player:IsA("Player") then return nil end
	local char = player.Character
	if not char then return nil end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return nil end
	return char, root, hum
end

return ServerUtil
