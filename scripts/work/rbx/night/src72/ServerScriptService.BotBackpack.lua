-- BotBackpack (Tab, v61, Oct 10 2026): a bot's "Backpack". Players keep unequipped items in Player.Backpack (not in
-- the world); a bot has no Player, so its unequipped items live in ServerStorage.BotBackpacks.<id>, out of the world
-- (no loose handles falling about or getting picked up). The bot holds one item at a time in its character.
local SS = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local BotBackpack = {}

local function root()
	local f = SS:FindFirstChild("BotBackpacks")
	if not f then f = Instance.new("Folder") f.Name = "BotBackpacks" f.Parent = SS end
	return f
end

function BotBackpack.get(model, create)
	if not model then return nil end
	local id = model:GetAttribute("BotBackpackId")
	if not id then
		if not create then return nil end
		id = HttpService:GenerateGUID(false)
		model:SetAttribute("BotBackpackId", id)
	end
	local f = root():FindFirstChild(id)
	if not f and create then
		f = Instance.new("Folder")
		f.Name = id
		f.Parent = root()
		model.Destroying:Connect(function() if f.Parent then f:Destroy() end end)
	end
	return f
end

function BotBackpack.clearAll()
	local f = SS:FindFirstChild("BotBackpacks")
	if f then f:ClearAllChildren() end
end

return BotBackpack
