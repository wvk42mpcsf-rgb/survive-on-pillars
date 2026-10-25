local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local SSS = game:GetService("ServerScriptService")
local SS = game:GetService("ServerStorage")

local BotManager = {}
local botAI = require(SSS:WaitForChild("BotAI", 10))

local PLATFORM_OFFSET = Vector3.new(0, 5, 0)
local BOTS_FOLDER_NAME = "Bots"
local ARENA_MAX_Y = 300
local usedNames = {}

local FIRST_NAMES = {
	"Noob", "Pro", "Epic", "Dark", "Shadow", "Frost", "Blaze", "Crimson", "Sniper", "Spartan",
	"Ninja", "Mega", "Ultra", "Hyper", "Zesty", "Lil", "Big", "Savage", "Toxic", "Volt",
	"Rocket", "Ace", "Blade", "Venom", "Pixel", "Lucky", "Swift", "Cosmic", "Storm", "Ghost",
	"Turbo", "Rapid", "Thunder", "Cyber", "Inferno", "Lunar", "Solar", "Astro", "Nova", "Neon",
	"Frosty", "Salty", "Cheeky", "Wobbly", "Grumpy", "Jolly", "Lazy", "Mighty", "Sleepy", "Snazzy",
	"Funky", "Gloomy", "Hasty", "Nifty", "Petty", "Rowdy", "Sassy", "Wacky", "Zippy", "Bouncy",
	"Quiet", "Rusty", "Shiny", "Spicy", "Sturdy", "Swiftly", "Tiny", "Witty", "Zany", "Brisk",
}

local SECOND_NAMES = {
	"Slayer", "Master", "Destroyer", "Warrior", "Wizard", "Hunter", "King", "Queen", "Boss", "Legend",
	"Beast", "Hero", "Player", "Dude", "Guy", "Sniper", "Blade", "Ninja", "Savage", "Gamer",
	"Wreck", "Storm", "Fury", "Dragon", "Wolf", "Panda", "Tiger", "Hawk", "X", "Z",
	"XX", "YT", "OP", "Pro", "God", "Wiz", "Killer", "Lord", "Ruler", "Reaper",
	"Pancake", "Waffle", "Noodle", "Muffin", "Pickle", "Nugget", "Taco", "Burrito", "Donut", "Potato",
	"Tomato", "Cactus", "Raptor", "Moose", "Goose", "Fox", "Otter", "Badger", "Llama", "Capybara",
	"Biscuit", "Cookie", "Fudge", "Nugget", "Wombat", "Ferret", "Meerkat", "Pigeon", "Narwhal", "Yeti",
}

local SUFFIXES = {
	"", "", "", "", "", "123", "456", "789", "999", "7", "22", "33", "55", "99", "XX", "YT", "OP", "Pro",
	"_i", "_v2", "_real", "_off", "_ttv", "_youtube", "_plays", "_live", "_gaming", "_clips",
	"_official", "_fn", "_gg", "_wp", "_ok", "_lol", "_xd", "_1", "_2", "_3", "_4", "_5",
}

local SHIRT_IDS = { 607785314, 855766176, 3475840, 5859953144, 83326832, 144076358, 10325214, 1806287, 5906924178, 2547139 }
local PANTS_IDS = { 301811432, 855781078, 1804823, 11658820459, 10045639, 144076760, 12753043, 1804739, 6114889177, 2547137 }
local FACE_IDS = { 2515333, 7073656, 113103867, 1304163, 3325558 }

local HEAD_IDS = { 10638267973, 122135645989195, 11308945948, 15093053680, 93075310246069 }
local TORSO_IDS = { 12995020128, 2506732473, 17754346388, 376532000 }
local HAT_IDS = { 607702162, 18482382, 5731050224, 397906657, 1039433, 1230405253, 1081300, 19027209, 1045408, 81688900, 74225426, 52554739, 709229469 }
local HAIR_IDS = { 293313637, 62234425, 62234427, 451220849, 48197420, 48474313, 1214645849, 1214645854, 2643410, 2643811 }
local FACE_ACCESSORY_IDS = { 19644587, 14271474748, 13502328938, 376526673, 190247659 }
local NECK_IDS = { 18133478058, 11444808160, 5944293644, 28502997 }
local BACK_IDS = { 12335235049, 67996263 }
local SHOULDER_IDS = { 106709021 }

-- Curated real Roblox outfit snapshots for guaranteed visual variety.
local REAL_AVATARS = {
	{ head = 10638267973, torso = 12995020128, shirt = 607785314, pants = 301811432, hat = "607702162", skin = Color3.fromRGB(163, 162, 165) },
	{ head = 10638267973, torso = 48474356, shirt = 607785314, pants = 382537569, hair = "48474294", skin = Color3.fromRGB(242, 243, 243) },
	{ head = 10638267973, shirt = 855776103, pants = 855783877, skin = Color3.fromRGB(163, 162, 165) },
	{ head = 122135645989195, torso = 2506732473, shirt = 855766176, pants = 855781078, hat = "18482382,5731050224", faceAcc = "19644587", neck = "18133478058", skin = Color3.fromRGB(234, 184, 146) },
	{ head = 93075310246069, shirt = 83326832, pants = 10045639, hat = "1081300", back = "12335235049", skin = Color3.fromRGB(245, 205, 48) },
	{ head = 15093053680, torso = 17754346388, shirt = 5859953144, pants = 11658820459, hat = "1230405253,1039433,99550579072279", faceAcc = "13502328938,14271474748", neck = "11444808160", skin = Color3.fromRGB(248, 248, 248) },
	{ head = 10638267973, shirt = 10325214, pants = 12753043, hat = "19027209", skin = Color3.fromRGB(242, 243, 243) },
	{ torso = 376532000, shirt = 144076358, pants = 144076760, faceAcc = "376526673", neck = "5944293644", skin = Color3.fromRGB(179, 190, 68) },
	{ head = 10638267973, shirt = 1806287, pants = 1804739, hat = "1045408,81688900", shoulders = "106709021", skin = Color3.fromRGB(82, 124, 174) },
	{ hat = "52554739,709229469", back = "67996263", faceAcc = "190247659", neck = "28502997", skin = Color3.fromRGB(242, 243, 243) },
	{ head = 10638267973, shirt = 5906924178, pants = 6114889177, hat = "74225426", skin = Color3.fromRGB(99, 95, 98) },
	{ head = 136157998320514, shirt = 855768342, pants = 855781508, hat = "5786026", faceAcc = "19380685", skin = Color3.fromRGB(248, 248, 248) },
	{ head = 85263717490387, shirt = 24828602, pants = 22060255, hat = "5728208977,6076612186", faceAcc = "20642008", skin = Color3.fromRGB(234, 184, 146) },
	{ shirt = 18997773962, pants = 18124806611, hat = "1081366", skin = Color3.fromRGB(253, 234, 141) },
	{ head = 121859443428594, shirt = 6248450055, pants = 6173597595, neck = "4820120408", skin = Color3.fromRGB(116, 134, 157) },
	{ head = 127244314064380, torso = 87877917269517, skin = Color3.fromRGB(253, 234, 141) },
	{ head = 10638267973, hat = "19345758", faceAcc = "19644587", skin = Color3.fromRGB(253, 234, 141) },
	{ head = 10638267973, shirt = 855766176, pants = 855781078, hat = "18482382,5731050224", skin = Color3.fromRGB(234, 184, 146) },
}

-- Used to avoid repeating the exact same avatar in one round.
local usedAvatarFingerprints = {}
local usedAvatarIndices = {}

local SKIN_COLORS = {
	Color3.fromRGB(255, 204, 153), Color3.fromRGB(255, 224, 178), Color3.fromRGB(198, 141, 88),
	Color3.fromRGB(141, 84, 53), Color3.fromRGB(255, 178, 102), Color3.fromRGB(224, 172, 105),
}
local SHIRT_COLORS = {
	Color3.fromRGB(255, 90, 90), Color3.fromRGB(80, 140, 255), Color3.fromRGB(90, 220, 130),
	Color3.fromRGB(255, 190, 60), Color3.fromRGB(170, 90, 255), Color3.fromRGB(255, 120, 200),
}
local PANTS_COLORS = {
	Color3.fromRGB(50, 60, 90), Color3.fromRGB(70, 70, 70), Color3.fromRGB(90, 60, 40),
	Color3.fromRGB(30, 30, 30), Color3.fromRGB(40, 70, 100), Color3.fromRGB(100, 80, 50),
}

local function randomName()
	for _ = 1, 100 do
		local first = FIRST_NAMES[math.random(1, #FIRST_NAMES)]
		local second = SECOND_NAMES[math.random(1, #SECOND_NAMES)]
		local suffix = SUFFIXES[math.random(1, #SUFFIXES)]
		local separator = math.random(1, 2) == 1 and "_" or ""
		local name = first .. separator .. second .. suffix
		if not usedNames[name] then
			usedNames[name] = true
			return name
		end
	end
	return FIRST_NAMES[math.random(1, #FIRST_NAMES)] .. "_" .. SECOND_NAMES[math.random(1, #SECOND_NAMES)] .. math.random(1000, 9999)
end

local function pick(list)
	return list[math.random(1, #list)]
end

local function randomAccessory(ids, maxCount)
	if maxCount <= 0 then return "" end
	local count = math.random(0, maxCount)
	if count == 0 then return "" end
	local chosen = {}
	for _ = 1, count do
		table.insert(chosen, tostring(pick(ids)))
	end
	return table.concat(chosen, ",")
end

local randomDescription -- v63: forward-declared (was called before it existed once the 18 curated looks ran out)
local function buildAvatarDescription()
	-- Use a different real avatar for each bot until we run out, then fall back to randomized.
	local idx = nil
	for _ = 1, 100 do
		local candidate = math.random(1, #REAL_AVATARS)
		if not usedAvatarIndices[candidate] then
			usedAvatarIndices[candidate] = true
			idx = candidate
			break
		end
	end

	if not idx then
		return randomDescription()
	end

	local data = REAL_AVATARS[idx]
	local desc = Instance.new("HumanoidDescription")

	if data.head and data.head ~= 0 then
		desc.Head = data.head
	else
		desc.Head = pick(HEAD_IDS)
	end

	if data.torso and data.torso ~= 0 then
		desc.Torso = data.torso
	end

	desc.HeadColor = data.skin or pick(SKIN_COLORS)
	local shirtColor = pick(SHIRT_COLORS)
	local pantsColor = pick(PANTS_COLORS)
	desc.TorsoColor = shirtColor
	desc.LeftArmColor = shirtColor
	desc.RightArmColor = shirtColor
	desc.LeftLegColor = pantsColor
	desc.RightLegColor = pantsColor

	desc.Shirt = data.shirt or pick(SHIRT_IDS)
	desc.Pants = data.pants or pick(PANTS_IDS)
	desc.Face = pick(FACE_IDS)
	desc.HatAccessory = data.hat or randomAccessory(HAT_IDS, 2)
	desc.HairAccessory = data.hair or (math.random() < 0.5 and tostring(pick(HAIR_IDS)) or "")
	desc.FaceAccessory = data.faceAcc or randomAccessory(FACE_ACCESSORY_IDS, 1)
	desc.NeckAccessory = data.neck or ""
	desc.BackAccessory = data.back or ""
	desc.ShouldersAccessory = data.shoulders or ""

	desc.BodyTypeScale = pick({ 0, 0, 0, 0.02, 0.05, 0.08, 0.12, 0.2, 0.35, 0.5 })
	desc.WidthScale = 0.70 + math.random() * 0.55
	desc.DepthScale = 0.86 + math.random() * 0.28
	desc.HeadScale = 0.92 + math.random() * 0.16
	desc.ProportionScale = pick({ 0, 0, 0, 0.03, 0.06, 0.1 })

	return desc
end

randomDescription = function()
	local desc = Instance.new("HumanoidDescription")

	local headId = pick(HEAD_IDS)
	local headColor = pick(SKIN_COLORS)
	local shirtColor = pick(SHIRT_COLORS)
	local pantsColor = pick(PANTS_COLORS)

	desc.Head = headId
	desc.HeadColor = headColor
	desc.TorsoColor = shirtColor
	desc.LeftArmColor = shirtColor
	desc.RightArmColor = shirtColor
	desc.LeftLegColor = pantsColor
	desc.RightLegColor = pantsColor

	if math.random() < 0.65 then
		desc.Torso = pick(TORSO_IDS)
	end

	desc.Face = pick(FACE_IDS)
	desc.Shirt = pick(SHIRT_IDS)
	desc.Pants = pick(PANTS_IDS)

	desc.HatAccessory = randomAccessory(HAT_IDS, 2)
	if math.random() < 0.5 then
		desc.HairAccessory = tostring(pick(HAIR_IDS))
	end
	if math.random() < 0.45 then
		desc.FaceAccessory = randomAccessory(FACE_ACCESSORY_IDS, 1)
	end
	if math.random() < 0.35 then
		desc.NeckAccessory = randomAccessory(NECK_IDS, 1)
	end
	if math.random() < 0.35 then
		desc.BackAccessory = randomAccessory(BACK_IDS, 1)
	end
	if math.random() < 0.25 then
		desc.ShouldersAccessory = randomAccessory(SHOULDER_IDS, 1)
	end

	desc.BodyTypeScale = pick({ 0, 0, 0, 0.02, 0.05, 0.08, 0.12, 0.2, 0.35, 0.5 })
	desc.WidthScale = 0.70 + math.random() * 0.55
	desc.DepthScale = 0.86 + math.random() * 0.28
	desc.HeadScale = 0.92 + math.random() * 0.16
	desc.ProportionScale = pick({ 0, 0, 0, 0.03, 0.06, 0.1 })

	return desc
end

local function getPillarPlatforms()
	local platforms = {}
	local folder = Workspace:FindFirstChild("Arena")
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

local function getBotsFolder()
	local folder = Workspace:FindFirstChild(BOTS_FOLDER_NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = BOTS_FOLDER_NAME
		folder.Parent = Workspace
	end
	return folder
end

local function getBots()
	local list = {}
	local folder = Workspace:FindFirstChild(BOTS_FOLDER_NAME)
	if folder then
		for _, bot in ipairs(folder:GetChildren()) do
			if bot:IsA("Model") then
				table.insert(list, bot)
			end
		end
	end
	return list
end

local function equipRandomTool(model, hum)
	local items = SS:FindFirstChild("Items")
	if not items then return end
	local tools = {}
	for _, child in ipairs(items:GetChildren()) do
		if child:IsA("Tool") then
			table.insert(tools, child)
		end
	end
	if #tools == 0 then return end
	local template = tools[math.random(1, #tools)]
	local tool = template:Clone()
	tool.Parent = model
	if hum then
		task.defer(function()
			pcall(function() hum:EquipTool(tool) end)
		end)
	end
end

-- v63 (Tab, Oct 10 2026): human-looking names (BotNames) and real-player-mix avatars (BotAvatars), new every spawn.
local BotNames, BotAvatars = nil, nil
pcall(function() BotNames = require(SSS:WaitForChild("BotNames", 10)) end)
pcall(function() BotAvatars = require(SSS:WaitForChild("BotAvatars", 10)) end)
if BotAvatars then BotAvatars.startFiller() end

-- the old curated look, cleaned up: arms/legs/torso share the skin colour (it used to paint the arms in the shirt
-- colour, which looked robotic) and sizes stay normal
local function fallbackDescription()
	local desc = buildAvatarDescription()
	local skin = desc.HeadColor
	desc.TorsoColor, desc.LeftArmColor, desc.RightArmColor, desc.LeftLegColor, desc.RightLegColor = skin, skin, skin, skin, skin
	desc.WidthScale = math.clamp(desc.WidthScale, 0.8, 1)
	desc.BodyTypeScale = math.clamp(desc.BodyTypeScale, 0, 0.3)
	desc.Torso = 0
	return desc
end

local function createBot(platform, index)
	local botName, displayName = randomName(), nil
	if BotNames then botName, displayName = BotNames.next() end
	displayName = displayName or botName
	local desc = (BotAvatars and BotAvatars.next()) or fallbackDescription()

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)

	if not ok then
		local templateFolder = SS:FindFirstChild("DummyTemplates")
		local templates = templateFolder and templateFolder:GetChildren() or {}
		if #templates == 0 then return nil end
		model = templates[math.random(1, #templates)]:Clone()
		local head = model:FindFirstChild("Head")
		local torso = model:FindFirstChild("Torso")
		if head then head.Color = desc.HeadColor end
		if torso then torso.Color = desc.TorsoColor end
		local arms = { model:FindFirstChild("Left Arm"), model:FindFirstChild("Right Arm") }
		for _, part in ipairs(arms) do if part then part.Color = desc.TorsoColor end end
		local legs = { model:FindFirstChild("Left Leg"), model:FindFirstChild("Right Leg") }
		for _, part in ipairs(legs) do if part then part.Color = desc.LeftLegColor end end
	end

	model.Name = "Bot_" .. index
	model:SetAttribute("IsBot", true)
	model:SetAttribute("BotName", botName)
	model:SetAttribute("BotDisplayName", displayName)
	model:SetAttribute("Frozen", false)
	model:SetAttribute("Difficulty", math.random(1, 5))

	local boundsCF, boundsSize = platform:GetBoundingBox()
	model:SetAttribute("CenterX", boundsCF.Position.X)
	model:SetAttribute("CenterZ", boundsCF.Position.Z)
	model:SetAttribute("HalfSizeX", math.max(8, boundsSize.X / 2 - 16))
	model:SetAttribute("HalfSizeZ", math.max(8, boundsSize.Z / 2 - 16))

	model.Parent = getBotsFolder()
	model:PivotTo(getPlatformTop(platform))

	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = displayName
		hum.WalkSpeed = 16
		hum.JumpPower = 50
		hum.MaxHealth = 100
		hum.Health = 100
		hum.BreakJointsOnDeath = false
	end

	-- v61: bots start empty-handed like players and get items from the round's 5 s drop (RoundSystem).
	-- The server owns the bot's physics so its walking is smooth for everyone (no hand-off to a nearby player's client).
	for _, part in ipairs(model:GetDescendants()) do
		if part:IsA("BasePart") and not part.Anchored then pcall(function() part:SetNetworkOwner(nil) end) end
	end
	return model
end

function BotManager:getArenaFighters()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if not player:GetAttribute("AFKMode") then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if char and hum and hum.Health > 0 and root and root.Position.Y < ARENA_MAX_Y and root.Position.Y > -10 then
				table.insert(list, {kind = "player", player = player, model = char})
			end
		end
	end
	for _, bot in ipairs(getBots()) do
		local hum = bot:FindFirstChildOfClass("Humanoid")
		local root = bot:FindFirstChild("HumanoidRootPart")
		if hum and hum.Health > 0 and root and root.Position.Y < ARENA_MAX_Y and root.Position.Y > -10 then
			table.insert(list, {kind = "bot", model = bot})
		end
	end
	return list
end

function BotManager:fillEmptyPillars(realPlayers)
	self:clearBots()
	usedNames = {}
	usedAvatarFingerprints = {}
	usedAvatarIndices = {}
	local platforms = getPillarPlatforms()
	if #platforms == 0 then return {} end

	local occupied = {}
	for _, player in ipairs(realPlayers or {}) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local bestPlat = nil
			local bestDist = math.huge
			for _, plat in ipairs(platforms) do
				local top = getPlatformTop(plat).Position
				local d = (root.Position - top).Magnitude
				if d < bestDist then
					bestDist = d
					bestPlat = plat
				end
			end
			if bestPlat and bestDist < 60 then occupied[bestPlat] = true end
		end
	end

	local created = {}
	local index = 1
	for _, plat in ipairs(platforms) do
		if not occupied[plat] then
			local bot = createBot(plat, index)
			if bot then
				table.insert(created, bot)
				index += 1
			end
		end
	end
	return created
end

function BotManager:startBots()
	for _, bot in ipairs(getBots()) do
		bot:SetAttribute("Frozen", false)
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 16
			hum.JumpPower = 50
		end
		local ok, err = pcall(botAI.start, bot) -- v68: one bot failing to start can't stop the rest
		if not ok then warn("[BotManager] v68: bot start failed: " .. tostring(err)) end
	end
end

function BotManager:freezeBots()
	for _, bot in ipairs(getBots()) do
		bot:SetAttribute("Frozen", true)
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 0
			hum.JumpPower = 0
		end
	end
end

function BotManager:clearBots()
	for _, bot in ipairs(getBots()) do bot:Destroy() end
	pcall(function() require(SSS:WaitForChild("BotBackpack", 5)).clearAll() end) -- v61: their stored items too
end

function BotManager:getBots()
	return getBots()
end

return BotManager
