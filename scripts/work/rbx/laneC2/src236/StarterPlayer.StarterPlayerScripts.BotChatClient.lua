-- BotChatClient (Tab, v64, Oct 10 2026): shows a bot's chat line like a player's — "Name: message" in the chat
-- window with the classic name colour, and a bubble over its head.
local RS = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local remote = RS:WaitForChild("BotChatMessage", 60)
if not remote then return end

-- Roblox's classic name-colour pick (the same palette the default chat uses for player names)
local NAME_COLORS = {
	Color3.new(253 / 255, 41 / 255, 67 / 255), Color3.new(1 / 255, 162 / 255, 255 / 255), Color3.new(2 / 255, 184 / 255, 87 / 255),
	BrickColor.new("Bright violet").Color, BrickColor.new("Bright orange").Color, BrickColor.new("Bright yellow").Color,
	BrickColor.new("Light reddish violet").Color, BrickColor.new("Brick yellow").Color,
}
local function nameValue(name)
	local value = 0
	for i = 1, #name do
		local c = string.byte(name, i)
		local rev = #name - i + 1
		if #name % 2 == 1 then rev -= 1 end
		if rev % 4 >= 2 then c = -c end
		value += c
	end
	return value
end
local function esc(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")) end

remote.OnClientEvent:Connect(function(head, user, display, text)
	if type(text) ~= "string" or type(display) ~= "string" then return end
	local col = NAME_COLORS[(nameValue(user or display) % #NAME_COLORS) + 1]
	local line = string.format('<font color="#%s">%s:</font> <font color="#FFFFFF">%s</font>', col:ToHex(), esc(display), esc(text))
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general then general:DisplaySystemMessage(line) end
	end)
	if typeof(head) == "Instance" and head.Parent then
		pcall(function() TextChatService:DisplayBubble(head, text) end)
	end
end)
