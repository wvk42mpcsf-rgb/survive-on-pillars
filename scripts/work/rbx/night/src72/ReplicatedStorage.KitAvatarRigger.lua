-- KitAvatarRigger: turns a segmented 6-part mesh model into a TRUE R6 rig.
-- Canonical R6 hierarchy + Motor6D joints (RootJoint/Neck/Shoulders/Hips) so the
-- default R6 animation set (idle/walk/run/jump) plays on it.
local KitAvatarRigger = {}

local R6_SIZE = {
	["Torso"] = Vector3.new(2, 2, 1),
	["Head"] = Vector3.new(2, 1, 1),
	["Left Arm"] = Vector3.new(1, 2, 1),
	["Right Arm"] = Vector3.new(1, 2, 1),
	["Left Leg"] = Vector3.new(1, 2, 1),
	["Right Leg"] = Vector3.new(1, 2, 1),
}

local function classify(part)
	local n = part.Name:lower()
	if n:find("head") then return "Head" end
	if n:find("torso") or n:find("body") then return "Torso" end
	if n:find("left") and n:find("arm") then return "Left Arm" end
	if n:find("right") and n:find("arm") then return "Right Arm" end
	if n:find("left") and n:find("leg") then return "Left Leg" end
	if n:find("right") and n:find("leg") then return "Right Leg" end
	return nil
end

-- pick the mesh part whose name matches best for each slot
local function collectParts(model)
	local found = {}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			local slot = classify(p)
			if slot and not found[slot] then found[slot] = p end
		end
	end
	return found
end

local function motor(name, p0, p1, c0, c1)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p0
	return m
end

-- Build a rig from a model containing 6 segmented mesh parts.
-- opts.anchor = true -> anchored (static preview). false -> unanchored (live).
function KitAvatarRigger.rig(model, opts)
	opts = opts or {}
	local parts = collectParts(model)
	local missing = {}
	for name, _ in pairs(R6_SIZE) do
		if not parts[name] then table.insert(missing, name) end
	end
	if #missing > 0 then
		return nil, "missing parts: " .. table.concat(missing, ", ")
	end

	local char = Instance.new("Model")
	char.Name = model.Name:sub(1, 30)

	-- Create the 6 canonical parts at origin
	local P = {}
	for name, size in pairs(R6_SIZE) do
		local src = parts[name]
		local p = src:Clone()
		p.Name = name
		p.Size = size
		p.Anchored = opts.anchor and true or false
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = char
		P[name] = p
	end

	-- HumanoidRootPart (invisible root)
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 1)
	hrp.Transparency = 1
	hrp.Anchored = opts.anchor and true or false
	hrp.CanCollide = false
	hrp.CanTouch = false
	hrp.CanQuery = false
	hrp.Massless = true
	hrp.Parent = char

	-- Position parts relative to HRP at origin (root frame)
	local origin = CFrame.new(0, 0, 0)
	P["Torso"].CFrame = origin
	P["Head"].CFrame = origin * CFrame.new(0, 1.5, 0)
	P["Left Arm"].CFrame = origin * CFrame.new(-1.5, 0, 0)
	P["Right Arm"].CFrame = origin * CFrame.new(1.5, 0, 0)
	P["Left Leg"].CFrame = origin * CFrame.new(-0.5, -2, 0)
	P["Right Leg"].CFrame = origin * CFrame.new(0.5, -2, 0)
	hrp.CFrame = origin

	local pi = math.pi
	-- Canonical R6 Motor6D joints
	motor("RootJoint", hrp, P["Torso"], CFrame.new(0,0,0) * CFrame.Angles(-pi/2,0,pi), CFrame.new(0,0,0) * CFrame.Angles(-pi/2,0,pi))
	motor("Neck", P["Torso"], P["Head"], CFrame.new(0,1,0) * CFrame.Angles(-pi/2,0,pi), CFrame.new(0,-0.5,0) * CFrame.Angles(-pi/2,0,pi))
	motor("Left Shoulder", P["Torso"], P["Left Arm"], CFrame.new(-1,0.5,0) * CFrame.Angles(0,-pi/2,0), CFrame.new(0.5,0.5,0) * CFrame.Angles(0,-pi/2,0))
	motor("Right Shoulder", P["Torso"], P["Right Arm"], CFrame.new(1,0.5,0) * CFrame.Angles(0,pi/2,0), CFrame.new(-0.5,0.5,0) * CFrame.Angles(0,pi/2,0))
	motor("Left Hip", P["Torso"], P["Left Leg"], CFrame.new(-1,-1,0) * CFrame.Angles(0,-pi/2,0), CFrame.new(-0.5,1,0) * CFrame.Angles(0,-pi/2,0))
	motor("Right Hip", P["Torso"], P["Right Leg"], CFrame.new(1,-1,0) * CFrame.Angles(0,pi/2,0), CFrame.new(0.5,1,0) * CFrame.Angles(0,pi/2,0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.Parent = char

	char.PrimaryPart = hrp
	return char
end

-- Position a finished rig at a world CFrame (moves HRP + whole assembly).
function KitAvatarRigger.place(char, cf)
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.CFrame = cf end
	char:PivotTo(cf)
end

return KitAvatarRigger