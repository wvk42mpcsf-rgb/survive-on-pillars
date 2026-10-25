-- Vide-powered UI polish: animated counters + smooth button hover/press (FIXED - no leaks)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then return end

local videModule = RS:WaitForChild("Vide", 5)
if not videModule then return end
local vide = require(videModule)

local source = vide.source
local spring = vide.spring
local effect = vide.effect
local cleanup = vide.cleanup

local pg = player:WaitForChild("PlayerGui", 10)
if not pg then return end

local function isCounter(inst)
	if not inst:IsA("TextLabel") then return false end
	local n = string.lower(inst.Name)
	return n:find("coin") or n:find("roll") or n:find("cash") or n:find("count") or n:find("currency")
end

local tracked = {}
local hooked = {}

local function hookCounter(label)
	if tracked[label] then return end
	local startNum = tonumber((label.Text:gsub("%D", ""))) or 0
	local target = source(startNum)
	local prefix, suffix = "", ""
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.35, 1)
		effect(function()
			if not label.Parent then return end
			local v = animated()
			label.Text = prefix.. tostring(math.floor(v + 0.5)).. suffix
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	conns[1] = label:GetPropertyChangedSignal("Text"):Connect(function()
		local raw = label.Text
		local numStr = raw:match("%d+")
		if not numStr then return end
		local num = tonumber(numStr)
		if not num then return end
		local s, e = raw:find(numStr, 1, true)
		if not s then return end
		prefix = raw:sub(1, s - 1)
		suffix = raw:sub(e + 1)
		if math.abs(num - target()) > 0.5 then target(num) end
	end)
	conns[2] = label.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			tracked[label] = nil
	end)

	tracked[label] = {root = destroyRoot, conns = conns}
end

local function hookButton(btn)
	if hooked[btn] then return end
	if not (btn:IsA("TextButton") or btn:IsA("ImageButton")) then return end

	local uiScale = btn:FindFirstChildOfClass("UIScale")
	if not uiScale then
		uiScale = Instance.new("UIScale")
		uiScale.Scale = 1
		uiScale.Parent = btn
	end

	local target = source(1)
	local conns = {}

	local destroyRoot = vide.root(function()
		local animated = spring(function() return target() end, 0.18, 0.75)
		effect(function()
			if not btn.Parent then return end
			uiScale.Scale = animated()
		end)
		cleanup(function()
			for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		end)
	end)

	conns[1] = btn.MouseEnter:Connect(function() target(1.05) end)
	conns[2] = btn.MouseLeave:Connect(function() target(1) end)
	conns[3] = btn.MouseButton1Down:Connect(function() target(0.97) end)
	conns[4] = btn.MouseButton1Up:Connect(function() target(1.05) end)
	conns[5] = btn.Destroying:Connect(function()
		if destroyRoot then destroyRoot() end
			hooked[btn] = nil
	end)

	hooked[btn] = {root = destroyRoot, conns = conns}
end

local function scan(inst)
	if isCounter(inst) then hookCounter(inst)
	elseif inst:IsA("TextButton") or inst:IsA("ImageButton") then hookButton(inst) end
end

for _, desc in ipairs(pg:GetDescendants()) do scan(desc) end
pg.DescendantAdded:Connect(scan)
pg.DescendantRemoving:Connect(function(inst)
	local t = tracked[inst]
	if t and t.root then t.root() tracked[inst] = nil end
	local h = hooked[inst]
	if h and h.root then h.root() hooked[inst] = nil end
end)
