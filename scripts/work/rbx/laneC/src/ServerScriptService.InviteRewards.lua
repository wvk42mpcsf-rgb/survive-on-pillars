-- InviteRewards (Tab, Oct 10 2026, SOP Test v48): the "Free Rolls!" panel's server.
-- 10 Rolls once per rolling 24 h when every ACTIVE step is done: Invite Friends, Like the Game, Favorite the Game, Join the Group.
-- What the server can verify, it does: the group (GroupService:GetGroupsAsync / IsInGroup, ShopConfig.GroupId) when GroupId ~= 0. Roblox has no API for
-- likes, favorites (server side) or sent invites, so those three flags come from the client, once per account (saved, never redone).
-- GroupId = 0 (no group yet): the group step shows "COMING SOON" and does not count. Set ShopConfig.GroupId and it turns on.
-- The server owns the clock: os.time() of the last claim is saved as the NEW key inviteRollsLastClaim (DataManager); the step flags
-- as the NEW key inviteSteps. The +10 goes through the same path as every roll grant (the Rolls attribute, saved by DataManager).
-- Replaces the old daily +1 (KitHandler ClaimDailyRoll, disabled in v48). Rollback: republish TEST-v47backup.rbxl.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))

local REWARD = 10
local COOLDOWN = 24 * 60 * 60
-- v224 (Tab, Oct 13 2026): the "like" step is gone (no Roblox API can check a like, and rewarding likes breaks Roblox's rules).
-- A "step","like" request is now ignored and the like flag no longer gates the 10 rolls. Saved InviteStep_Like flags stay as they are.
local CLIENT_STEPS = { invite = "InviteStep_Invite", favorite = "InviteStep_Favorite" }

local remote = RS:FindFirstChild("InviteRewards")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "InviteRewards"
	remote.Parent = RS
end

local function groupId()
	local ok, cfg = pcall(function() return require(RS:WaitForChild("ShopConfig", 5)) end)
	local id = ok and type(cfg) == "table" and tonumber(cfg.GroupId) or 0
	return (id and id > 0) and math.floor(id) or 0
end

-- Membership: GroupService:GetGroupsAsync is a live web read (a server-side player:IsInGroup is cached for the session, so a player
-- who joins mid-game would read "not in group" until they rejoin). IsInGroup is the fallback if the web read fails.
local GroupService = game:GetService("GroupService")
local function isMember(player, gid)
	local ok, groups = pcall(function() return GroupService:GetGroupsAsync(player.UserId) end)
	if ok and type(groups) == "table" then
		for _, g in ipairs(groups) do
			if type(g) == "table" and tonumber(g.Id) == gid then return true end
		end
		return false
	end
	local ok2, inGroup = pcall(function() return player:IsInGroup(gid) end)
	if ok2 then return inGroup == true end
	return nil
end
local lastGroupCheck = {}
local function refreshGroup(player, force)
	local gid = groupId()
	if gid == 0 then player:SetAttribute("InviteStep_Group", false) return false end
	local t = os.clock()
	if not force and lastGroupCheck[player] and t - lastGroupCheck[player] < 2 then return player:GetAttribute("InviteStep_Group") == true end
	lastGroupCheck[player] = t
	local m = isMember(player, gid)
	if m ~= nil then player:SetAttribute("InviteStep_Group", m) end
	return player:GetAttribute("InviteStep_Group") == true
end

local function allStepsDone(player)
	for _, attr in pairs(CLIENT_STEPS) do
		if player:GetAttribute(attr) ~= true then return false end
	end
	if groupId() ~= 0 and player:GetAttribute("InviteStep_Group") ~= true then return false end
	return true
end

local claiming = {}
remote.OnServerEvent:Connect(function(player, action, arg)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "InviteRewards", 8, 10) then return end
	if not player:GetAttribute("DataLoaded") then return end
	if action == "step" then
		local attr = type(arg) == "string" and CLIENT_STEPS[arg]
		if attr and player:GetAttribute(attr) ~= true then player:SetAttribute(attr, true) end
	elseif action == "group" then
		refreshGroup(player, false)
	elseif action == "claim" then
		if claiming[player] then return end
		claiming[player] = true
		local ok, err = pcall(function()
			if groupId() ~= 0 then refreshGroup(player, true) end
			local last = tonumber(player:GetAttribute("InviteRollsLastClaim")) or 0
			local now = os.time()
			local left = last + COOLDOWN - now
			if left > 0 then
				remote:FireClient(player, "wait", left)
			elseif not allStepsDone(player) then
				remote:FireClient(player, "steps")
			else
				-- mark FIRST, then grant (same order as every reward here)
				player:SetAttribute("InviteRollsLastClaim", now)
				player:SetAttribute("Rolls", (player:GetAttribute("Rolls") or 0) + REWARD)
				remote:FireClient(player, "claimed", REWARD)
			end
		end)
		claiming[player] = nil
		if not ok then warn("[InviteRewards] claim failed: " .. tostring(err)) remote:FireClient(player, "error") end
	end
end)

local function onJoin(player)
	task.spawn(function()
		local t0 = os.clock()
		while player.Parent and not player:GetAttribute("DataLoaded") and os.clock() - t0 < 60 do task.wait(0.5) end
		if player.Parent then refreshGroup(player, true) end
	end)
end
Players.PlayerAdded:Connect(onJoin)
for _, p in ipairs(Players:GetPlayers()) do onJoin(p) end
Players.PlayerRemoving:Connect(function(player) claiming[player] = nil lastGroupCheck[player] = nil end)
