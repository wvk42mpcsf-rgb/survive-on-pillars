local Players = game:GetService("Players")
local player = Players.LocalPlayer

local cashBar = script.Parent:WaitForChild("CashBar", 10)
if not cashBar then return end
local amountLabel = cashBar:WaitForChild("Amount", 10)
if not amountLabel then return end

local function formatNumber(n)
	if n >= 1000000 then
		local m = n / 1000000
		if m == math.floor(m) then
			return string.format("%dM", m)
		else
			return string.format("%.1fM", m)
		end
	elseif n >= 100000 then
		local k = math.floor(n / 1000)
		return string.format("%dK", k)
	else
		-- Add commas for numbers under 100K
		local s = tostring(math.floor(n))
		local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
		if formatted:sub(1, 1) == "," then
			formatted = formatted:sub(2)
		end
		return formatted
	end
end

local function update(value)
	amountLabel.Text = formatNumber(value)
end

-- Wait for leaderstats
local leaderstats = player:WaitForChild("leaderstats", 30)
if not leaderstats then return end
local coins = leaderstats:WaitForChild("Coins", 30)
if not coins then return end

-- Initial update
update(coins.Value)

-- Listen for changes
coins.Changed:Connect(function(newVal)
	update(newVal)
end)