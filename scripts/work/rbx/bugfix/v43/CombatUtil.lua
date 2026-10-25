-- CombatUtil (Tab, v43 Oct 10 2026): shared server-side targeting for kit abilities and round items.
-- Bots are part of the real game (Nguyen 10:04 AM Oct 10: "give the items stuff and powers yes"), so every
-- ability/item that hits "other players" now hits bots (Workspace.Bots) too, with the same server-side checks.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CombatUtil = {}

-- Every living fighter except the one whose model is excludeModel.
-- Entry: { model = Model, root = BasePart, hum = Humanoid, player = Player|nil, isBot = bool }
function CombatUtil.getTargets(excludeModel)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		if char and char ~= excludeModel and p:GetAttribute("InRound") then
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(list, { model = char, root = root, hum = hum, player = p, isBot = false })
			end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			if m:IsA("Model") and m ~= excludeModel then
				local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(list, { model = m, root = root, hum = hum, player = nil, isBot = true })
				end
			end
		end
	end
	return list
end

-- All targets within radius of pos (optional filter(entry) -> bool).
function CombatUtil.inRadius(pos, excludeModel, radius, filter)
	local out = {}
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		if (e.root.Position - pos).Magnitude <= radius and (not filter or filter(e)) then table.insert(out, e) end
	end
	return out
end

-- Nearest target strictly closer than maxDist (optional filter). Returns entry, distance.
function CombatUtil.nearest(pos, excludeModel, maxDist, filter)
	local best, bestD = nil, maxDist
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		local d = (e.root.Position - pos).Magnitude
		if d < bestD and (not filter or filter(e)) then best, bestD = e, d end
	end
	return best, bestD
end

return CombatUtil
