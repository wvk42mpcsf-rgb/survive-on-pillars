local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")

local roundEvent = RS:FindFirstChild("RoundUIEvent")
local skipVoteEvent = RS:FindFirstChild("SkipVote")
-- v68: the CameraReset remote is no longer fired (no client ever listened; it only queued up warnings)

local settingsUpdate = RS:FindFirstChild("SettingsUpdate")
if not settingsUpdate then
	settingsUpdate = Instance.new("RemoteEvent")
	settingsUpdate.Name = "SettingsUpdate"
	settingsUpdate.Parent = RS
end

-- Round state broadcast (consumed by SpectatorHandler + CenterLootSpawner)
local RoundStateEvent = SSS:FindFirstChild("RoundStateEvent")
if not RoundStateEvent then
	RoundStateEvent = Instance.new("BindableEvent")
	RoundStateEvent.Name = "RoundStateEvent"
	RoundStateEvent.Parent = SSS
end

-- v47: required BEFORE the handler below (it used to be declared further down, so AntiCheat was always nil here: no AFK spam check)
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)

settingsUpdate.OnServerEvent:Connect(function(player, settingName, value)
	if AntiCheat and not AntiCheat:isSane(player) then return end
	if AntiCheat and not AntiCheat:rateLimit(player, "SettingsUpdate", 10, 5) then return end
	if settingName == "AFKMode" and typeof(value) == "boolean" then
		player:SetAttribute("AFKMode", value)
	end
end)

local TEST_MODE = true
local PILLARS_FOLDER_NAME = "Arena"
local INTERMISSION_TIME = 15
local MIN_PLAYERS = TEST_MODE and 1 or 2
local PLATFORM_OFFSET = Vector3.new(0, 5, 0)
local ITEM_INTERVAL = 10 -- v191 (Nguyen Oct 12): a new item every 10 s, players and bots (was 5)

local KitManager = nil
pcall(function() KitManager = require(SSS:WaitForChild("KitManager", 5)) end)

local BotManager = nil
pcall(function() BotManager = require(SSS:WaitForChild("BotManager", 5)) end)

local ServerUtil = nil
pcall(function() ServerUtil = require(SSS:WaitForChild("ServerUtil", 5)) end)

local WaterImmune = nil
pcall(function() WaterImmune = require(SSS:WaitForChild("WaterImmune", 5)) end)

local KnockTag = nil
pcall(function() KnockTag = require(SSS:WaitForChild("KnockTag", 5)) end)
-- v60: a fighter holds at most 20 items (ServerScriptService.ItemCap)
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)

-- v45: Phoenix revive (PassiveKits) gets first call on a water kill
local function tryPhoenix(plr)
	local pk = SSS:FindFirstChild("PassiveKits")
	local bf = pk and pk:FindFirstChild("PhoenixRevive")
	if not bf then return false end
	local ok, r = pcall(function() return bf:Invoke(plr) end)
	return ok and r == true
end

local PlayerEliminated = nil
pcall(function() PlayerEliminated = SSS:WaitForChild("PlayerEliminated", 5) end)

local ItemsFolder = SS:FindFirstChild("Items")
local itemPool = {}
if ItemsFolder then
	for _, item in ipairs(ItemsFolder:GetChildren()) do
		if item:IsA("Tool") then itemPool[item.Name] = item end
	end
end

local function giveRandomItemToModel(model)
	if not model then return end -- v47: a participant with no body at that moment used to kill the item loop for the round
	if _G.SOPItemsV2 and _G.SOPItemsV2.giveToModel then _G.SOPItemsV2.giveToModel(model) return end -- [ItemsV2] weighted pick + refill + card
	local itemNames = {}
	for name in pairs(itemPool) do table.insert(itemNames, name) end
	if #itemNames == 0 then return end
	local picked = itemNames[math.random(1, #itemNames)]
	local itemTemplate = itemPool[picked]
	if not itemTemplate then return end
	local clone = itemTemplate:Clone()
	if model:GetAttribute("IsBot") then
		-- v61: a bot's item goes in its BotBackpack, like a player's Backpack; its brain equips one at a time
		local ok, BB = pcall(function() return require(SSS:WaitForChild("BotBackpack", 5)) end)
		local bp = ok and BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() end
		return
	end
	clone.Parent = model
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function() hum:EquipTool(clone) end)
	end
end

local function giveRandomItem(player)
	if _G.SOPItemsV2 and _G.SOPItemsV2.givePlayer then _G.SOPItemsV2.givePlayer(player) return end -- [ItemsV2] (cap 6 + its own receive card)
	if ItemCap and ItemCap.isFull(player) then ItemCap.toast(player) return end -- v60: backpack full (20)
	giveRandomItemToModel(player.Character)
	if roundEvent then roundEvent:FireClient(player, "ItemReceived", "You got an item!") end
end

local function clearPlayerItems(player)
	for _, container in ipairs({player:FindFirstChild("Backpack"), player.Character}) do
		if container then for _, item in ipairs(container:GetChildren()) do if item:IsA("Tool") then item:Destroy() end end end
	end
end

local function getActiveRealPlayers()
	local active = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if not player:GetAttribute("AFKMode") then
			table.insert(active, player)
		end
	end
	return active
end

-- v47: skip votes that still count = voters who are in the server and not AFK; returns votes, activeCount
local function countSkipVotes(skipVotes)
	local active = getActiveRealPlayers()
	local votes = 0
	for _, p in ipairs(active) do if skipVotes[p.UserId] then votes += 1 end end
	return votes, #active
end

local function getDummyModels()
	local dummies = {}
	for _, model in ipairs(Workspace:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Dummy_") then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				table.insert(dummies, model)
			end
		end
	end
	table.sort(dummies, function(a, b) return a.Name < b.Name end)
	return dummies
end

local dummyTemplates = SS:FindFirstChild("DummyTemplates")

local function prepareDummy(model)
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		model:SetAttribute("RoundActiveDummy", true)
	end
end

local function restoreDummy(model, data)
	if not model then return nil end
	local template = dummyTemplates and dummyTemplates:FindFirstChild(model.Name)
	if template then
		local name = model.Name
		model:Destroy()
		local fresh = template:Clone()
		fresh.Name = name
		fresh:SetAttribute("RoundActiveDummy", false)
		local hum = fresh:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.BreakJointsOnDeath = false
			hum.Health = hum.MaxHealth
			hum.WalkSpeed = data.walkSpeed
			hum.JumpPower = data.jumpPower
		end
		fresh.Parent = Workspace
		fresh:PivotTo(data.cframe)
		return fresh
	end

	model:SetAttribute("RoundActiveDummy", false)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.WalkSpeed = data.walkSpeed
		hum.JumpPower = data.jumpPower
	end
	model:PivotTo(data.cframe)
	return model
end

local function getPillarPlatforms()
	local platforms = {}
	local folder = Workspace:FindFirstChild(PILLARS_FOLDER_NAME)
	if not folder then return platforms end
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") and model.Name:match("^Outer%d+$") then
			table.insert(platforms, model)
		end
	end
	return platforms
end

local function getPlatformTop(platform)
	local boxCFrame, boxSize = platform:GetBoundingBox()
	local topY = boxCFrame.Position.Y + (boxSize.Y / 2)
	return CFrame.new(boxCFrame.Position.X, topY + PLATFORM_OFFSET.Y, boxCFrame.Position.Z)
end

local function teleportPlayerToPlatform(player, platform)
	local char = player.Character
	if not char then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	root.CFrame = getPlatformTop(platform)
	return true
end

local function teleportModelToPlatform(model, platform)
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not root then return false end
	root.CFrame = getPlatformTop(platform)
	return true
end

local function teleportToLobby(player)
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local lobby = Workspace:FindFirstChild("LobbyHub")
	if lobby then
		local spawn = lobby:FindFirstChild("LobbySpawn")
		if spawn then root.CFrame = CFrame.new(spawn.CFrame.Position + Vector3.new(0, 3, 0)); return end
		local main = lobby:FindFirstChild("MainPlatform")
		if main then root.CFrame = CFrame.new(main.Position + Vector3.new(0, main.Size.Y/2 + 3, 0)) end
	end
end

print("[RoundSystem] Starting round loop")

local roundActive = false
local firstIteration = true
local baseGravity = Workspace.Gravity

-- v68 (crash-proof): one runtime error used to kill this loop and freeze the server (no more rounds).
-- guard() runs one step and only logs if it fails; a failed round is cleaned up and the next one starts.
local warned = {}
local function guard(what, f, ...)
	local ok, err = pcall(f, ...)
	if not ok then
		local key = what .. tostring(err)
		if not warned[key] or os.clock() - warned[key] > 30 then
			warned[key] = os.clock()
			warn("[RoundSystem] v68: " .. what .. " failed: " .. tostring(err))
		end
	end
	return ok, err
end
local roundSerial = 0 -- every round's helper threads stop as soon as this changes
-- v193 (Nguyen 11:19 AM Oct 12: "a timer ... that shows every player their next item in the seconds"):
-- SOPNextItemAt = server time (workspace:GetServerTimeNow()) of this player's next item give; nil = not getting items.
-- BackpackUI's "NEXT ITEM IN" pill counts down to it. Set every give cycle for each player still in the round; cleared
-- when they go out, when the round ends, on reset to lobby and on a crashed round. Bots get no attribute (no UI).
local NEXT_ITEM_ATTR = "SOPNextItemAt"
local function setNextItemAt(list, at)
	for _, p in ipairs(list) do
		if p.kind == "player" and p.player and p.player.Parent then
			guard("nextItemAt", function() p.player:SetAttribute(NEXT_ITEM_ATTR, at) end)
		end
	end
end
local function clearNextItemAt()
	for _, player in ipairs(Players:GetPlayers()) do
		guard("clearNextItemAt", function() player:SetAttribute(NEXT_ITEM_ATTR, nil) end)
	end
end

local function resetToLobby()
	if BotManager then guard("clearBots", function() BotManager:clearBots() end) end
	if RoundStateEvent then guard("Intermission event", function() RoundStateEvent:Fire("Intermission") end) end
	if roundEvent then guard("ResetToLobby", function() roundEvent:FireAllClients("ResetToLobby", "") end) end
	Workspace.Gravity = baseGravity
	for _, player in ipairs(Players:GetPlayers()) do
		guard("unfreeze", function()
			player:SetAttribute("InRound", false)
			player:SetAttribute("RoundFrozen", nil) -- v58
			player:SetAttribute(NEXT_ITEM_ATTR, nil) -- v193
		end)
		if not player:GetAttribute("AFKMode") then
			guard("teleportToLobby", teleportToLobby, player)
		end
		-- clear weapons/tools so nobody keeps items after the round ends
		guard("clearPlayerItems", clearPlayerItems, player)
		if KitManager then guard("resetStats", function() KitManager:resetStats(player) end) end
	end
	-- v59: items dropped with Backspace used to stay in the world (on pillars / in the lobby) forever
	guard("clearTools", function()
		for _, c in ipairs(Workspace:GetChildren()) do
			if c:IsA("Tool") then c:Destroy() end
		end
	end)
end

-- v68: put everything a crashed round touched back the way a normal round end leaves it
local function recoverRound(ctx)
	roundActive = false
	roundSerial += 1
	clearNextItemAt() -- v193
	for _, key in ipairs({ "voteConnection", "leavingConnection" }) do
		local c = ctx[key]
		if c then guard("disconnect", function() c:Disconnect() end) end
	end
	for _, key in ipairs({ "earlyConns", "deathConnections", "charConnections" }) do
		local t = ctx[key]
		if t then for _, c in pairs(t) do guard("disconnect", function() c:Disconnect() end) end end
	end
	if ctx.frozen then
		for p, data in pairs(ctx.frozen) do
			guard("unfreeze speed", function()
				local h = data.humanoid
				if p.kind == "player" and h and h.Parent then
					if h.WalkSpeed == 0 then h.WalkSpeed = (data.origSpeed and data.origSpeed > 0) and data.origSpeed or 16 end
					if h.JumpPower == 0 then h.JumpPower = (data.origJump and data.origJump > 0) and data.origJump or 50 end
				end
			end)
		end
	end
	if ctx.clearWater then guard("clearWater", ctx.clearWater) end
	if ctx.savedWave then
		guard("waves", function()
			workspace.Terrain.WaterWaveSize = ctx.savedWave[1]
			workspace.Terrain.WaterWaveSpeed = ctx.savedWave[2]
		end)
	end
	if roundEvent then guard("crash notice", function() roundEvent:FireAllClients("Winner", "Round ended early") end) end
	resetToLobby()
end

local function roundIteration(ctx)
	if firstIteration and TEST_MODE then
		if roundEvent then roundEvent:FireAllClients("Intermission", "Toggle AFK to spectate, or wait to fight.") end
		task.wait(3)
		firstIteration = false
	end

	local activeRealPlayers = getActiveRealPlayers()
	local startCondition = TEST_MODE and (#activeRealPlayers >= 1) or (#activeRealPlayers >= MIN_PLAYERS)

	while not startCondition do
		if roundEvent then
			if TEST_MODE then
				roundEvent:FireAllClients("Intermission", "Waiting for players...")
			else
				roundEvent:FireAllClients("Intermission", "Waiting for " .. MIN_PLAYERS .. "+ active players...")
			end
		end
		task.wait(2)
		activeRealPlayers = getActiveRealPlayers()
		startCondition = TEST_MODE and (#activeRealPlayers >= 1) or (#activeRealPlayers >= MIN_PLAYERS)
	end

	if roundEvent then roundEvent:FireAllClients("Intermission", "Get ready to fight!") end

	local skipVotes = {}
	local voteConnection = nil
	if skipVoteEvent then
		voteConnection = skipVoteEvent.OnServerEvent:Connect(function(player)
			if AntiCheat and not AntiCheat:isSane(player) then return end
			if AntiCheat and not AntiCheat:rateLimit(player, "SkipVote", 4, 10) then return end
			if player:GetAttribute("AFKMode") then return end -- v47: AFK players don't vote
			if not skipVotes[player.UserId] then
				skipVotes[player.UserId] = true
				local votes, active = countSkipVotes(skipVotes)
				if roundEvent then roundEvent:FireAllClients("SkipVoteUpdate", votes .. "/" .. active) end
			end
		end)
	end

	for i = INTERMISSION_TIME, 1, -1 do
		if roundEvent then roundEvent:FireAllClients("Countdown", "Starting in " .. i .. "...") end
		-- v47: recount every second against who is here and not AFK right now (leavers / new AFKs used to block the skip)
		local totalVotes, activeNow = countSkipVotes(skipVotes)
		if activeNow > 0 and totalVotes >= activeNow then
			if roundEvent then roundEvent:FireAllClients("Countdown", "Round will start...") end
			task.wait(1)
			break
		end
		task.wait(1)
	end
	ctx.voteConnection = voteConnection
	if voteConnection then voteConnection:Disconnect() end
	Workspace.Gravity = baseGravity

	activeRealPlayers = getActiveRealPlayers()

	local platforms = getPillarPlatforms()
	if #platforms == 0 then
		task.wait(3)
		return
	end

	local shuffledPlats = {}
	for _, p in ipairs(platforms) do table.insert(shuffledPlats, p) end
	for i = #shuffledPlats, 2, -1 do
		local j = math.random(1, i)
		shuffledPlats[i], shuffledPlats[j] = shuffledPlats[j], shuffledPlats[i]
	end

	local participants = {}
	local unplaced = {} -- v90: players who could not be put on a pillar (no body in time / left during placement)

	for _, player in ipairs(activeRealPlayers) do
		table.insert(participants, {kind = "player", player = player, model = nil})
	end

	roundActive = true
	roundSerial += 1
	local myRound = roundSerial
	local function live() return roundActive and roundSerial == myRound end -- v68: false once this round is over or crashed
	ctx.participants = participants
	print("[RoundSystem] ===== ROUND START =====")

	for _, player in ipairs(Players:GetPlayers()) do
		if player:GetAttribute("AFKMode") and roundEvent then
			roundEvent:FireClient(player, "Intermission", "You are AFK — spectating this round.")
		end
	end

	for i, p in ipairs(participants) do
		local plat = shuffledPlats[((i - 1) % #shuffledPlats) + 1]
		if p.kind == "player" then
			local player = p.player
			player:SetAttribute("InRound", true)
			player:SetAttribute("RoundFrozen", true) -- v58: no items / abilities until GO!
			player:SetAttribute("RoundsPlayed", (player:GetAttribute("RoundsPlayed") or 0) + 1)
			if not player.Character and player.Parent then pcall(function() player:LoadCharacter() end) end -- v90: a player who left a moment ago made LoadCharacter throw and crashed the whole round
			local t = os.clock()
			local char = player.Character
			while (not char or not char:FindFirstChild("HumanoidRootPart")) and os.clock() - t < 5 do
				task.wait(1)
				char = player.Character
			end
			p.model = char
			local placed = player.Parent ~= nil and teleportPlayerToPlatform(player, plat)
			if not placed then unplaced[p] = true end -- v90: checked after GO! below
			if placed then
				if KitManager then guard("applyKit", function() KitManager:applyKit(player) end) end
				-- reset this round's water-survival meter based on the player's kit
				if WaterImmune and KitManager then
					guard("resetForRound", function() WaterImmune:resetForRound(player, KitManager:getKitName(player)) end)
				end
				guard("firstItem", giveRandomItem, player)
			end
		end
	end

	-- v58: watch for leavers / deaths (Reset) during the bot fill + countdown. The round's own death / leave hooks are only
	-- connected after GO, so a player who left or reset in this window stayed "alive" and the real survivor got a DRAW.
	local earlyOut = {}
	local earlyConns = {}
	ctx.earlyConns = earlyConns
	for _, p in ipairs(participants) do
		if p.kind == "player" then
			local function hookDied(char)
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h then table.insert(earlyConns, h.Died:Connect(function() earlyOut[p] = earlyOut[p] or "" end)) end
			end
			hookDied(p.player.Character)
			table.insert(earlyConns, p.player.CharacterAdded:Connect(function(c) task.defer(hookDied, c) end))
		end
	end
	table.insert(earlyConns, Players.PlayerRemoving:Connect(function(pl)
		for _, p in ipairs(participants) do
			if p.kind == "player" and p.player == pl then earlyOut[p] = "left" end
		end
	end))
	task.wait(0.25) -- v58: let the deferred InRound handlers (kit morph) finish before the freeze

	if BotManager then
		local okB, bots = guard("fillEmptyPillars", function() return BotManager:fillEmptyPillars(activeRealPlayers) end)
		if not okB or type(bots) ~= "table" then bots = {} end
		for _, bot in ipairs(bots) do
			table.insert(participants, {kind = "bot", model = bot})
		end
	end

	for _, p in ipairs(participants) do
		local invModel = (p.kind == "player" and p.player.Character) or p.model
		if invModel then
			local invHum = invModel:FindFirstChildOfClass("Humanoid")
			if invHum then
				invHum.MaxHealth = 1e9
				invHum.Health = 1e9
			end
		end
	end

	local frozen = {}
	ctx.frozen = frozen
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		if model then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				frozen[p] = {humanoid = hum, origSpeed = hum.WalkSpeed, origJump = hum.JumpPower}
				hum.WalkSpeed = 0
				hum.JumpPower = 0
			end
		end
	end

	if roundEvent then roundEvent:FireAllClients("RoundBanner", "FIGHT! Knock everyone off!") end
	for i = 3, 1, -1 do
		local beep = SS:FindFirstChild("CountdownBeep")
		if beep then
			local clone = beep:Clone()
			clone.Parent = Workspace
			clone:Play()
			game:GetService("Debris"):AddItem(clone, 2)
		end
		if roundEvent then roundEvent:FireAllClients("Countdown", tostring(i)) end
		task.wait(1)
	end
	if roundEvent then roundEvent:FireAllClients("Countdown", "GO!") end
	for _, p in ipairs(participants) do
		if p.kind == "player" then p.player:SetAttribute("RoundFrozen", nil) end
	end
	for p, data in pairs(frozen) do
		if data.humanoid and data.humanoid.Parent then
			if p.kind == "player" then
				data.humanoid.WalkSpeed = data.origSpeed
				data.humanoid.JumpPower = data.origJump
			else
				data.humanoid.WalkSpeed = 16
				data.humanoid.JumpPower = 50
			end
		end
	end
	ctx.frozen = nil -- v68: unfrozen; crash cleanup must not touch speeds after this
	if BotManager then guard("startBots", function() BotManager:startBots() end) end
	task.wait(1)
	if roundEvent then roundEvent:FireAllClients("Countdown", "") end
	if roundEvent then roundEvent:FireAllClients("RoundStart", "") end
	if RoundStateEvent then RoundStateEvent:Fire("RoundStart") end

	local aliveParticipants = {}
	for _, p in ipairs(participants) do table.insert(aliveParticipants, p) end
	if roundEvent then roundEvent:FireAllClients("AliveCount", #aliveParticipants .. " players remaining") end

	local ROUND_DURATION = 60
	local waterController = Workspace:FindFirstChild("Arena")
	waterController = waterController and waterController:FindFirstChild("WaterController")
	local waterParts = {}
	if waterController then
		for _, obj in ipairs(waterController:GetChildren()) do
			if obj:IsA("BasePart") and obj ~= waterController:FindFirstChild("KillPlane") then
				table.insert(waterParts, obj)
			end
		end
	end
	local baseWaterY = -15
	if waterController and waterController:FindFirstChild("KillPlane") then
		baseWaterY = waterController:FindFirstChild("KillPlane").Position.Y
	end
	-- KillPlane is a pure position marker (the drown check reads coordinates, NOT
	-- collision). It MUST stay non-collidable or players stand on the invisible
	-- plate just above the water instead of drowning.
	if waterController and waterController:FindFirstChild("KillPlane") then
		local kp = waterController:FindFirstChild("KillPlane")
		kp.CanCollide = false
		kp.CanTouch = false
		kp.CanQuery = false
	end
	local maxWaterY = 195
	local suddenDeath = false
	local DRAW_AFTER_RISE = 30 -- v43: seconds after the water stops rising before a 2+ survivor round ends as a draw
	local drawDeclared = false
	local Terrain = workspace.Terrain
	local function waterColumnTop()
		local r = Region3.new(Vector3.new(192, -160, -8), Vector3.new(208, 260, 8)):ExpandToGrid(4)
		local ok, mat = pcall(function() return Terrain:ReadVoxels(r, 4) end)
		if not ok or not mat then return 0 end
		local sz = mat.Size
		local cx = math.floor(sz.X / 2) + 1
		local cz = math.floor(sz.Z / 2) + 1
		local top = -160
		for y = 1, sz.Y do
			if mat[cx][y][cz] == Enum.Material.Water then top = -160 + y * 4 end
		end
		return top
	end
	local waterSurfaceBase = waterColumnTop()
	-- snap the base to the absolute 4-stud voxel grid so every slab we add lines up
	-- perfectly with the existing terrain (misaligned fills overlap and look chunky)
	waterSurfaceBase = math.floor(waterSurfaceBase / 4) * 4
	local waterVisualTop = waterSurfaceBase
	-- v199 (Tab, iPad perf; Nguyen OK'd Oct 12 4:50 PM): the rise used to fill a 724 x 724 terrain slab every 4 studs
	-- (32,761 voxels a step, and every device had to re-mesh all of it). Now real terrain water fills only the pillar area +
	-- margin (480 x 480 = 14,400 voxels a step; the outer pillars end 195 studs from the centre, this goes to 240), and the
	-- outer ring out to the SAME 724 x 724 edge is 4 water-coloured parts whose tops step up with the terrain (same 4-stud
	-- steps, same moment). Same water size, height and timing; the drown check, kill plane, % and timer are untouched.
	local RISE_CORE = 480
	local RISE_OUTER = 724
	local ringParts = nil
	local function setRing(top)
		if top <= waterSurfaceBase then
			if ringParts then
				for _, p in ipairs(ringParts) do pcall(function() p:Destroy() end) end
				ringParts = nil
			end
			return
		end
		if not ringParts then
			ringParts = {}
			local holder = Workspace:FindFirstChild("Arena") or Workspace
			for i = 1, 4 do
				local p = Instance.new("Part")
				p.Name = "RisingWaterRing"
				p.Anchored = true
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
				p.CastShadow = false
				p.Locked = true
				p.Material = Enum.Material.SmoothPlastic
				p.Color = Terrain.WaterColor
				p.Transparency = 0.2
				p.Reflectance = 0.25
				p.TopSurface = Enum.SurfaceType.Smooth
				p.BottomSurface = Enum.SurfaceType.Smooth
				p.Parent = holder
				ringParts[i] = p
			end
		end
		local bottom = waterSurfaceBase - 2 -- tucked just under the sea surface so no seam line shows
		local h = top - bottom
		local band = (RISE_OUTER - RISE_CORE) / 2 -- 122
		local off = RISE_CORE / 2 + band / 2 -- 301 from the centre
		local cy = bottom + h / 2
		ringParts[1].Size = Vector3.new(RISE_OUTER, h, band) ringParts[1].CFrame = CFrame.new(200, cy, off)
		ringParts[2].Size = Vector3.new(RISE_OUTER, h, band) ringParts[2].CFrame = CFrame.new(200, cy, -off)
		ringParts[3].Size = Vector3.new(band, h, RISE_CORE) ringParts[3].CFrame = CFrame.new(200 + off, cy, 0)
		ringParts[4].Size = Vector3.new(band, h, RISE_CORE) ringParts[4].CFrame = CFrame.new(200 - off, cy, 0)
	end
	local function fillWaterTo(targetY)
		-- snap target down to the grid: water can only exist on 4-stud boundaries
		targetY = math.floor(targetY / 4) * 4
		if targetY <= waterVisualTop then return end
		local from = waterVisualTop
		while from < targetY do
			-- one full voxel row at a time, aligned to the grid
			Terrain:FillBlock(CFrame.new(200, from + 2, 0), Vector3.new(RISE_CORE, 4, RISE_CORE), Enum.Material.Water)
			from = from + 4
		end
		waterVisualTop = from
		setRing(waterVisualTop)
	end
	local function clearRiseWater()
		if waterVisualTop > waterSurfaceBase then
			local h = waterVisualTop - waterSurfaceBase
			Terrain:FillBlock(CFrame.new(200, waterSurfaceBase + h / 2, 0), Vector3.new(RISE_CORE, h, RISE_CORE), Enum.Material.Air)
		end
		waterVisualTop = waterSurfaceBase
		pcall(setRing, waterSurfaceBase)
	end
	ctx.clearWater = function()
		clearRiseWater()
		if waterController and waterController:FindFirstChild("KillPlane") then
			waterController:FindFirstChild("KillPlane").Position = Vector3.new(200, baseWaterY, 0)
		end
	end
	local waterFailed = false -- v68: set if the water/timer thread dies, so the round still ends

	-- v43: the drown check runs during the rise AND keeps running after it (it used to stop when the rise ended,
	-- so anyone who survived the rise could swim in the risen water forever and the round never ended).
	local function drownCheck(currentY)
		local aliveSnapshot = {}
		for _, p in ipairs(aliveParticipants) do
			table.insert(aliveSnapshot, p)
		end
		for _, p in ipairs(aliveSnapshot) do guard("drownCheck", function() -- v68: one bad body can't stop the others
			local model = (p.kind == "player" and p.player.Character) or p.model
			if model then
				local root = model:FindFirstChild("HumanoidRootPart")
				local hum = model:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 and root.Position.Y < currentY + 1 then
					-- kits with a water meter (Swimmer) can survive using it
					local spared = false
					if p.kind == "player" and WaterImmune and WaterImmune:trySurvive(p.player, 0.2) then
						spared = true
						root.CFrame = CFrame.new(root.Position.X, currentY + 2, root.Position.Z)
					end
					if not spared and p.kind == "player" and tryPhoenix(p.player) then
						spared = true
					end
					if not spared then
					hum.Health = 0
					local name = (p.kind == "player") and p.player.Name or ((p.model and p.model:GetAttribute("BotName")) or p.model.Name)
					if roundEvent then roundEvent:FireAllClients("WaterDeath", name .. " drowned!") end
					local splashSound = SS:FindFirstChild("WaterSplash")
					if splashSound then
						local clone = splashSound:Clone()
						clone.Parent = model
						clone:Play()
						game:GetService("Debris"):AddItem(clone, 3)
					end
					end
				end
			end
		end) end
	end

	task.spawn(function() local okW, errW = xpcall(function() -- v68: a crash here ends the round instead of freezing it
		for t = ROUND_DURATION, 0, -1 do
			if not live() then break end
			if roundEvent then roundEvent:FireAllClients("TimerUpdate", t) end
			if t <= 10 and t > 0 then
				if roundEvent then roundEvent:FireAllClients("TimerWarning", t) end
			end
			task.wait(1)
		end
		if live() then
			suddenDeath = true
			if roundEvent then roundEvent:FireAllClients("SuddenDeath", "SUDDEN DEATH!") end
			if roundEvent then roundEvent:FireAllClients("WaterRising", "WATER IS RISING!") end
			local riseStart = os.clock()
			local riseDuration = 120
			-- calm the waves during the rise (snapshot the player's current Terrain look, restore later)
			local savedWaveSize = Terrain.WaterWaveSize
			local savedWaveSpeed = Terrain.WaterWaveSpeed
			ctx.savedWave = { savedWaveSize, savedWaveSpeed }
			Terrain.WaterWaveSize = 0.35
			Terrain.WaterWaveSpeed = 12
			while live() and (os.clock() - riseStart) < riseDuration do
				local elapsed = os.clock() - riseStart
				local rawProgress = math.min(elapsed / riseDuration, 1)
				-- smoothstep: gentle at both ends, no sudden lurch at the finish
				local progress = rawProgress * rawProgress * (3 - 2 * rawProgress)
				-- continuous (sub-voxel) surface height - the smooth plane glides on this
				local surfaceY = waterSurfaceBase + (maxWaterY - waterSurfaceBase) * progress
				-- terrain body fills in 4-stud voxel steps (terrain physically cannot do finer)
				guard("fillWater", fillWaterTo, surfaceY) -- v68: a failed tick just tries again 0.1 s later
				local currentY = surfaceY
				guard("killPlane", function()
					if waterController and waterController:FindFirstChild("KillPlane") then
						waterController:FindFirstChild("KillPlane").Position = Vector3.new(200, currentY + 1, 0)
					end
				end)

				drownCheck(currentY)

				-- v74: send the % only when it changes (or once a second) instead of every 0.1 s: ~1,200 -> ~200 events per rise per player
				local pct = math.floor(progress * 100)
				if roundEvent and (pct ~= ctx.lastWaterPct or os.clock() - (ctx.lastWaterSent or 0) >= 1) then
					ctx.lastWaterPct, ctx.lastWaterSent = pct, os.clock()
					roundEvent:FireAllClients("WaterLevel", pct)
				end
				task.wait(0.1)
			end
			Terrain.WaterWaveSize = savedWaveSize
			Terrain.WaterWaveSpeed = savedWaveSpeed
			ctx.savedWave = nil
			-- v43: after the rise the water keeps killing; if 2+ are still alive DRAW_AFTER_RISE seconds later, it's a draw.
			local riseEnd = os.clock()
			local lastShown = -1
			while live() and #aliveParticipants > 1 do
				drownCheck(maxWaterY)
				local left = DRAW_AFTER_RISE - (os.clock() - riseEnd)
				if left <= 0 then
					if #aliveParticipants > 1 then drawDeclared = true end
					break
				end
				local secs = math.ceil(left)
				if secs ~= lastShown then
					lastShown = secs
					if roundEvent then roundEvent:FireAllClients("TimerUpdate", secs) end
					if secs <= 10 and roundEvent then roundEvent:FireAllClients("TimerWarning", secs) end
				end
				task.wait(0.1)
			end
		end
	end, debug.traceback)
		if not okW then
			warn("[RoundSystem] v68: water/timer loop crashed, ending this round: " .. tostring(errW))
			if ctx.savedWave then
				pcall(function() Terrain.WaterWaveSize = ctx.savedWave[1]; Terrain.WaterWaveSpeed = ctx.savedWave[2] end)
				ctx.savedWave = nil
			end
			if live() then waterFailed = true end
		end
	end)

	local function removeParticipant(p, reason)
		guard("removeParticipant credit", function() -- v68: whatever fails here, the participant still goes out below
		if p.kind == "player" then
			p.player:SetAttribute("InRound", false)
			p.player:SetAttribute(NEXT_ITEM_ATTR, nil) -- v193: out = no more items, pill hides
			p.player:SetAttribute("Losses", (p.player:GetAttribute("Losses") or 0) + 1)
			clearPlayerItems(p.player)
			-- credit the knocker (whoever last pushed this player off) for the elimination
			if PlayerEliminated then
				local knocker = nil
				if KnockTag then
					-- v92: a Kangaroo / Tank / Seraph body respawns the instant it dies (KitMorph), so player.Character could already
					-- be the fresh lobby body with no knock record and whoever knocked them off got no KO coins / stat / quest step.
					-- Read the body that died first, then the current one, as before.
					local model = p.player.Character or p.model
					knocker = (p.deadBody and KnockTag:getLast(p.deadBody)) or KnockTag:getLast(model)
				end
				PlayerEliminated:Fire(p.player, knocker)
			end
		elseif p.kind == "bot" then
			-- v60 (Nguyen OK'd, Oct 10): knocking a bot off counts like knocking a player off for whoever pushed it last:
			-- the same PlayerEliminated listeners give the Eliminations stat, the KO coins and the "Knock 3" quest step.
			-- Target is nil (no Player), so nobody gets a Death and a bot can never be paid. Only once per bot.
			if PlayerEliminated and KnockTag and not p.v60Credited then
				p.v60Credited = true
				local knocker = KnockTag:getLast(p.model)
				if knocker then PlayerEliminated:Fire(nil, knocker, p.model) end
			end
			-- v67 (Nguyen OK'd #5): a bot going out gives every Necromancer in the round a skeleton charge, exactly like a
			-- player's death does. Once per bot. Bots themselves have no kit, so they never get charges.
			if not p.v67Necro then
				p.v67Necro = true
				local necro = SSS:FindFirstChild("Necromancer")
				local ev = necro and necro:FindFirstChild("BotEliminated")
				if ev then ev:Fire(p.model) end
			end
			-- bots are disposable: let the ragdoll show briefly, then clear the corpse so
			-- dead bots don't pile up on the arena during the round.
			local corpse = p.model
			if corpse and corpse.Parent then
				task.delay(2.5, function()
					if corpse and corpse.Parent then corpse:Destroy() end
				end)
			end
		end
		end)
		for i, entry in ipairs(aliveParticipants) do
			if entry == p then
				table.remove(aliveParticipants, i)
				break
			end
		end
		guard("killFeed", function()
			local name = (p.kind == "player") and p.player.Name or (p.model and (p.model:GetAttribute("BotName") or p.model.Name)) or "Unknown"
			if roundEvent then
				roundEvent:FireAllClients("KillFeed", name .. " was eliminated! " .. reason)
				roundEvent:FireAllClients("AliveCount", #aliveParticipants .. " players remaining")
			end
		end)
	end

	-- v58: apply what happened before GO (left / died / reset), then stop the early watchers
	for _, c in ipairs(earlyConns) do c:Disconnect() end
	-- v90: a player who left before the early watchers were hooked (during placement), or who never got onto a pillar,
	-- used to stay "alive" in the lobby for the whole round, so nobody could win it (it always ended as a draw).
	-- The same check as a reset below decides it: still alive on the arena = keeps fighting, otherwise out.
	for _, p in ipairs(participants) do
		if p.kind == "player" and not earlyOut[p] then
			if not p.player.Parent then earlyOut[p] = "left"
			elseif unplaced[p] then earlyOut[p] = "" end
		end
	end
	for _, p in ipairs(participants) do
		local reason = earlyOut[p]
		if reason and table.find(aliveParticipants, p) then
			local alive = false
			if reason ~= "left" and p.player.Parent then
				-- a morph replaces the body without a death; only count it if the CURRENT body is dead or gone
				local ch = p.player.Character
				local h = ch and ch:FindFirstChildOfClass("Humanoid")
				alive = h ~= nil and h.Health > 0 and ch:IsDescendantOf(Workspace) and p.player:GetAttribute("InRound") == true
					and (ch:FindFirstChild("HumanoidRootPart") ~= nil and ch.HumanoidRootPart.Position.Y < 300) -- the lobby is up at Y ~480
			end
			if not alive then removeParticipant(p, reason) end
		end
	end

	local deathConnections = {}
	local charConnections = {}
	ctx.deathConnections = deathConnections
	ctx.charConnections = charConnections
	for _, p in ipairs(participants) do
		local model = (p.kind == "player" and p.player.Character) or p.model
		if model then
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then
				deathConnections[p] = hum.Died:Connect(function()
					p.deadBody = model -- v92: credit is read from the body that died (see removeParticipant)
					if table.find(aliveParticipants, p) then removeParticipant(p, "") end -- v58: never twice
				end)
			end
		end
	end

	-- v43: if a participant's body is replaced mid-round (kit morph), watch the new body's death too.
	for _, p in ipairs(participants) do
		if p.kind == "player" then
			table.insert(charConnections, p.player.CharacterAdded:Connect(function(newChar)
				if not live() or not table.find(aliveParticipants, p) then return end
				local hum = newChar:WaitForChild("Humanoid", 5)
				if not hum or not live() or not table.find(aliveParticipants, p) then return end
				if deathConnections[p] then deathConnections[p]:Disconnect() end
				p.model = newChar
				deathConnections[p] = hum.Died:Connect(function()
					p.deadBody = newChar -- v92
					if table.find(aliveParticipants, p) then removeParticipant(p, "") end
				end)
			end))
		end
	end

	local leavingConnection = Players.PlayerRemoving:Connect(function(player)
		for _, p in ipairs(aliveParticipants) do
			if p.kind == "player" and p.player == player then
				removeParticipant(p, "left")
				break
			end
		end
	end)
	ctx.leavingConnection = leavingConnection

	do
		task.spawn(function()
			while live() do
				-- v193: every player still in the round learns exactly when this give lands (their pill counts down to it)
				local nextAt = Workspace:GetServerTimeNow() + ITEM_INTERVAL
				setNextItemAt(aliveParticipants, nextAt)
				for i = ITEM_INTERVAL, 1, -1 do
					if not live() then break end
					-- v193: each step is still ~1 s, paced to the deadline so the give lands on nextAt (task.wait overshoot no longer adds up)
					task.wait(math.clamp(nextAt - (i - 1) - Workspace:GetServerTimeNow(), 0.03, 1))
				end
				if not live() then break end
				for _, p in ipairs(table.clone(aliveParticipants)) do
					guard("itemGrant", function() -- v68: one bad fighter can't stop everyone else's items
						if p.kind == "player" then
							giveRandomItem(p.player)
						elseif p.model and not (ItemCap and ItemCap.isModelFull(p.model)) then -- v60: bots stop at 20 too
							giveRandomItemToModel(p.model)
						end
					end)
				end
			end
		end)
	end

	-- v68: hard stop well past the longest normal round (60 s + 120 s rise + 30 s draw), in case the water thread is stuck
	local hardStop = os.clock() + ROUND_DURATION + 120 + DRAW_AFTER_RISE + 60
	while #aliveParticipants > 1 and not drawDeclared and not waterFailed and os.clock() < hardStop do task.wait(0.5) end
	if #aliveParticipants > 1 and not drawDeclared then
		warn("[RoundSystem] v68: round ended by the safety stop (water thread failed or stuck)")
		drawDeclared = true
	end

	roundActive = false
	roundSerial += 1
	clearNextItemAt() -- v193: round over, no more items
	for _, conn in pairs(deathConnections) do conn:Disconnect() end
	for _, conn in ipairs(charConnections) do conn:Disconnect() end
	leavingConnection:Disconnect()

	guard("clearWater", ctx.clearWater)

	guard("roundResult", function()
	-- v93 (Nguyen OK'd 5:17 PM Oct 11): a round that started with nobody to beat (one real player, 0 bots, 0 other players,
	-- e.g. bots failed to spawn or a private server with 0 bots) gives no win, coins, BP XP, quest step or crown. It just
	-- ends as "no winner". Every other round is unchanged.
	local hadOpponents = #participants >= 2
	if #aliveParticipants == 1 and not drawDeclared and not hadOpponents then
		print("[RoundSystem] v93: no opponents this round (0 bots, 0 other players) - no win reward")
		if roundEvent then roundEvent:FireAllClients("Winner", "Draw / No Winner (no opponents)") end
	elseif #aliveParticipants == 1 and not drawDeclared then
		local winner = aliveParticipants[1]
		-- v64: let bots react (gg) to the round's end
		local bce = SSS:FindFirstChild("BotChatEvent")
		if bce then bce:Fire("RoundOver", winner.kind == "bot" and winner.model or nil) end
		if winner.kind == "player" then
			local plr = winner.player
			print("[RoundSystem] " .. plr.Name .. " won the round!")
			if ServerUtil then
				ServerUtil:addWins(plr, 1)
				local winCoins = 100
				if plr:GetAttribute("Pass_DoubleCoins") then winCoins *= 2 end
				if plr:GetAttribute("Pass_VIPPass") then winCoins = math.floor(winCoins * 1.5) end
				ServerUtil:addCoins(plr, winCoins)
				ServerUtil:addAttribute(plr, "BattlePassXP", 250, 0)
			end
			local roundWonHook = SSS:FindFirstChild("RoundWon")
			if roundWonHook then roundWonHook:Fire(plr) end
			if roundEvent then roundEvent:FireAllClients("Winner", plr.Name .. " won the round!") end
		else
			local botName = winner.model and (winner.model:GetAttribute("BotName") or winner.model.Name) or "Unknown"
			if roundEvent then roundEvent:FireAllClients("Winner", botName .. " won the round!") end
		end
		local fanfare = SS:FindFirstChild("WinnerFanfare")
		if fanfare then
			local c = fanfare:Clone()
			c.Parent = Workspace
			c:Play()
			game:GetService("Debris"):AddItem(c, 5)
		end
	else
		if drawDeclared then
			print("[RoundSystem] Draw: " .. #aliveParticipants .. " survivors after the water rose")
			if roundEvent then roundEvent:FireAllClients("Winner", "DRAW! Nobody won this round") end
		else
			if roundEvent then roundEvent:FireAllClients("Winner", "Draw / No Winner") end
		end
	end
	end)

	resetToLobby()
	task.wait(2)
	print("[RoundSystem] === ROUND OVER ===")
end

-- v68: the round loop itself. A round that errors is logged, cleaned up (players unfrozen, sent to the lobby) and the
-- next round starts as normal.
while true do
	local ctx = {}
	local ok, err = xpcall(roundIteration, debug.traceback, ctx)
	if not ok then
		warn("[RoundSystem] v68: round crashed, recovering: " .. tostring(err))
		guard("recoverRound", recoverRound, ctx)
		task.wait(5)
	end
end
