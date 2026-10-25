-- SeraphWingFlap (v88): slow idle angel-wing motion for every Seraph morph this client can see.
-- Client-side and cheap: each wing's Weld.C0 swings about its root hinge (attributes FlapHinge /
-- FlapSide on the wing, set on KitRigs.Seraph). The rest pose is never changed. It starts when a
-- Seraph character appears in workspace and stops + restores the rest pose when it dies or is removed.
local RunService = game:GetService("RunService")

local AMP = math.rad(10)   -- +-10 degrees about the root hinge
local PERIOD = 3           -- seconds per open/close cycle
local LIFT = 0.35          -- the tips rise a little as the wings open
local MAXDIST = 300        -- skip Seraphs far from the camera

local tracked = {}  -- [model] = { torso = Part, wings = {...}, conns = {...} }
local pending = {}  -- [model] = connection waiting for parts to stream in

local function stop(model)
	local d = tracked[model]
	if not d then return end
	tracked[model] = nil
	for _, c in ipairs(d.conns) do c:Disconnect() end
	for _, w in ipairs(d.wings) do
		if w.weld.Parent then w.weld.C0 = w.rest end
	end
end

local function tryStart(model)
	if tracked[model] then return true end
	local torso = model:FindFirstChild("Torso")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not torso or not hum or hum.Health <= 0 then return false end
	local wings = {}
	for _, n in ipairs({ "WingR", "WingL" }) do
		local p = model:FindFirstChild(n)
		local weld = p and p:FindFirstChild("SkinWeld")
		local hinge = p and p:GetAttribute("FlapHinge")
		local side = p and p:GetAttribute("FlapSide")
		if weld and weld:IsA("Weld") and typeof(hinge) == "Vector3" and type(side) == "number" then
			table.insert(wings, { weld = weld, rest = weld.C0, hinge = CFrame.new(hinge), side = side })
		end
	end
	if #wings < 2 then return false end
	local d = { torso = torso, wings = wings, conns = {} }
	tracked[model] = d
	table.insert(d.conns, hum.Died:Connect(function() stop(model) end))
	table.insert(d.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then stop(model) end
	end))
	return true
end

local function consider(model)
	if not model:IsA("Model") or not model:GetAttribute("WingFlap") then return end
	if tryStart(model) or pending[model] then return end
	-- parts may still be streaming in: retry as descendants arrive
	pending[model] = model.DescendantAdded:Connect(function()
		if tryStart(model) or not model:IsDescendantOf(workspace) then
			if pending[model] then pending[model]:Disconnect(); pending[model] = nil end
		end
	end)
	task.delay(10, function()
		if pending[model] then pending[model]:Disconnect(); pending[model] = nil end
	end)
end

for _, c in ipairs(workspace:GetChildren()) do consider(c) end
workspace.ChildAdded:Connect(consider)
workspace.ChildRemoved:Connect(function(c)
	stop(c)
	if pending[c] then pending[c]:Disconnect(); pending[c] = nil end
end)

RunService.RenderStepped:Connect(function()
	if next(tracked) == nil then return end
	local a = AMP * math.sin(2 * math.pi * os.clock() / PERIOD)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position
	for model, d in pairs(tracked) do
		if not d.torso.Parent then
			stop(model)
		elseif not camPos or (d.torso.Position - camPos).Magnitude <= MAXDIST then
			for _, w in ipairs(d.wings) do
				local s = w.side
				local rot = CFrame.fromAxisAngle(Vector3.zAxis, s * a * LIFT) * CFrame.fromAxisAngle(Vector3.yAxis, s * a)
				w.weld.C0 = w.hinge * rot * w.hinge:Inverse() * w.rest
			end
		end
	end
end)
