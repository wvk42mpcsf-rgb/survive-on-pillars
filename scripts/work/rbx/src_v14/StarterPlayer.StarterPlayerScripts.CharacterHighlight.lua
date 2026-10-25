-- CharacterHighlight — outlines EVERY player's avatar (and the tool they're holding)
-- in black. Runs on each client and just watches the whole workspace, so everyone
-- sees everyone else highlighted. Occluded depth = shows through walls (like the
-- tutorial look).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local function makeHighlight(parent, adornee)
	local h = Instance.new("Highlight")
	h.Name = "OutlineTag"
	h.FillTransparency = 0.8
	h.FillColor = Color3.fromRGB(0, 0, 0)
	h.OutlineColor = Color3.fromRGB(0, 0, 0)
	h.OutlineTransparency = 0
	h.Enabled = true
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = adornee
	h.Parent = parent
	return h
end

-- Highlight a model (character or tool) and keep it up to date.
local tagged = setmetatable({}, { __mode = "k" }) -- weak keys
local function tagModel(model)
	if not model or tagged[model] then return end
	tagged[model] = true
	-- one highlight on the model itself
	if not model:FindFirstChild("OutlineTag") then
		makeHighlight(model, model)
	end
end

-- Watch a character: highlight it, and re-highlight its tools as they equip/unequip.
local function watchCharacter(char)
	tagModel(char)
	for _, c in ipairs(char:GetChildren()) do
		if c:IsA("Tool") then tagModel(c) end
	end
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then tagModel(c) end
	end)
end

local function watchPlayer(plr)
	if plr.Character then watchCharacter(plr.Character) end
	plr.CharacterAdded:Connect(function(c)
		-- wait until the character has its parts, then tag it
		c:WaitForChild("HumanoidRootPart", 5)
		watchCharacter(c)
	end)
end

-- Add a highlight to any tool that appears in the workspace (held items)
local function scanTool(tool)
	if tool:IsA("Tool") then tagModel(tool) end
end

for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
Players.PlayerAdded:Connect(watchPlayer)

-- safety: catch any tool ever parented in the workspace (e.g. dropped / equipped)
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Tool") then tagModel(d) end
end)

