-- R6FlightPose — applies a flight pose while the character is flying. Works on BOTH
-- R6 and R15: it poses whichever joints the rig actually has (no upload needed).

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer

local ANGLES = {
	["Right Arm"] = Vector3.new(-62, 0, -20),
	["RightUpperArm"] = Vector3.new(-62, 0, -20),
	["Left Arm"]  = Vector3.new(-62, 0, 20),
	["LeftUpperArm"] = Vector3.new(-62, 0, 20),
	["Right Leg"] = Vector3.new(16, 0, -3),
	["RightUpperLeg"] = Vector3.new(16, 0, -3),
	["Left Leg"]  = Vector3.new(16, 0, 3),
	["LeftUpperLeg"] = Vector3.new(16, 0, 3),
	["Head"]      = Vector3.new(-10, 0, 0),
}

local function buildState(char)
	-- Works on BOTH rig types:
	--   R6  = Motor6D joints (override C0)
	--   R15 = AnimationConstraint joints (override Transform, Avatar Joint Upgrade)
	local state = { joints = {}, t = 0, rig = "?" }
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and d.Part1 then
			local off = ANGLES[d.Part1.Name]
			if off then state.joints[d] = { kind = "motor", base = d.C0, offset = off } end
		elseif d:IsA("AnimationConstraint") then
			local off = ANGLES[d.Parent and d.Parent.Name or ""]
			if off then state.joints[d] = { kind = "anim", base = d.Transform, offset = off } end
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then state.rig = (hum.RigType == Enum.HumanoidRigType.R15) and "R15" or "R6" end
	return state
end

local function applyPose(state, alpha)
	for joint, info in pairs(state.joints) do
		if joint.Parent then
			local o = info.offset
			local rot = CFrame.Angles(math.rad(o.X*alpha), math.rad(o.Y*alpha), math.rad(o.Z*alpha))
			if info.kind == "motor" then joint.C0 = info.base * rot else joint.Transform = info.base * rot end
		end
	end
end

local function restorePose(state)
	for joint, info in pairs(state.joints) do
		if joint.Parent then
			if info.kind == "motor" then joint.C0 = info.base else joint.Transform = info.base end
		end
	end
end

local state = nil

local function bind(char)
	if state then restorePose(state) end
	state = buildState(char)
end

if plr.Character then bind(plr.Character) end
plr.CharacterAdded:Connect(bind)

RunService.RenderStepped:Connect(function(dt)
	if not state then return end
	local char = plr.Character
	if not char then return end
	local target = (char:GetAttribute("Flying") == true) and 1 or 0
	state.t = state.t + (target - state.t) * math.clamp(dt * 7, 0, 1)
	if math.abs(state.t - target) < 0.005 then state.t = target end
	if state.t <= 0.001 then
		if target == 0 then restorePose(state) end
	else
		applyPose(state, state.t)
	end
end)
