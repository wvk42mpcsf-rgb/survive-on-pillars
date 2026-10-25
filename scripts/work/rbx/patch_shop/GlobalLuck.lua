-- GlobalLuck (Tab, Oct 2026): while at least one owner of the Global 2x Luck pass is in this server,
-- workspace attribute GlobalLuck2x = true (KitHandler doubles LEGENDARY/MYTHICAL/CELESTIAL weights for everyone)
-- and GlobalLuckOwner = the owner's display name (the shop banner shows it).
local Players = game:GetService("Players")
local ATTR = "Pass_Global2xLuck"
local function refresh()
	local owner = nil
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute(ATTR) == true then owner = p break end
	end
	workspace:SetAttribute("GlobalLuck2x", owner ~= nil)
	workspace:SetAttribute("GlobalLuckOwner", owner and owner.DisplayName or "")
end
local function hook(p)
	p:GetAttributeChangedSignal(ATTR):Connect(refresh)
	refresh()
end
for _, p in ipairs(Players:GetPlayers()) do hook(p) end
Players.PlayerAdded:Connect(hook)
Players.PlayerRemoving:Connect(function() task.defer(refresh) end)
refresh()
