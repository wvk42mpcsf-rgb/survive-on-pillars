--!strict

const Log = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Log"))
const Trove = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Trove"))

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const Template = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):WaitForChild("FX"):WaitForChild("FlightTrail") :: Attachment

const DefaultLimbs = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }

local R15Aliases: { [string]: { string } } = {
	["right arm"] = { "RightHand", "RightLowerArm", "RightUpperArm" },
	["left arm"] = { "LeftHand", "LeftLowerArm", "LeftUpperArm" },
	["right leg"] = { "RightFoot", "RightLowerLeg", "RightUpperLeg" },
	["left leg"] = { "LeftFoot", "LeftLowerLeg", "LeftUpperLeg" },
	["torso"] = { "UpperTorso", "LowerTorso" },
	["righthand"] = { "RightHand", "Right Arm" },
	["lefthand"] = { "LeftHand", "Left Arm" },
	["rightfoot"] = { "RightFoot", "Right Leg" },
	["leftfoot"] = { "LeftFoot", "Left Leg" },
	["rightlowerarm"] = { "RightLowerArm", "Right Arm" },
	["leftlowerarm"] = { "LeftLowerArm", "Left Arm" },
	["rightlowerleg"] = { "RightLowerLeg", "Right Leg" },
	["leftlowerleg"] = { "LeftLowerLeg", "Left Leg" },
	["uppertorso"] = { "UpperTorso", "Torso" },
	["lowertorso"] = { "LowerTorso", "Torso" },
}

const Trails = {}
Trails.__index = Trails

export type Trails = typeof(setmetatable(
	{} :: {
		Character: Model,
		Limbs: { string },
		Roots: { Attachment },
		AllTrails: { Trail },
		AllEmitters: { ParticleEmitter },
		Active: boolean,
		Sustained: boolean,
		BurstUntil: number,
		BurstTime: number,
		Trove: Trove.Trove,
		BurstTrove: Trove.Trove,
	},
	Trails
))

const function ResolveLimb(Character: Model, LimbName: string): BasePart?
	const Direct = Character:FindFirstChild(LimbName)
	if Direct and Direct:IsA("BasePart") then
		return Direct
	end

	for _, Candidate in R15Aliases[LimbName:lower()] or {} do
		const Part = Character:FindFirstChild(Candidate)
		if Part and Part:IsA("BasePart") then
			return Part
		end
	end

	return nil
end

const function BuildTrail(Limb: BasePart, OwnerTrove: Trove.Trove): (Attachment, { Trail }, { ParticleEmitter })
	const Clone = Template:Clone()
	Clone.Name = "FlightTrail"
	Clone.Parent = Limb

	local FoundTrails: { Trail } = {}
	local FoundEmitters: { ParticleEmitter } = {}

	for _, Descendant in Clone:GetDescendants() do
		if Descendant:IsA("Trail") then
			Descendant.Enabled = false
			table.insert(FoundTrails, Descendant)
		elseif Descendant:IsA("ParticleEmitter") then
			Descendant.Enabled = false
			table.insert(FoundEmitters, Descendant)
		end
	end

	OwnerTrove:Add(Clone)

	return Clone, FoundTrails, FoundEmitters
end

function Trails.new(Character: Model, Limbs: { string }?): Trails
	const self = setmetatable({}, Trails)

	self.Character = Character
	self.Limbs = Limbs or DefaultLimbs
	self.Roots = {}
	self.AllTrails = {}
	self.AllEmitters = {}
	self.Active = false
	self.Sustained = false
	self.BurstUntil = 0
	self.BurstTime = 0
	self.Trove = Trove.new()
	self.BurstTrove = self.Trove:Extend()

	for _, LimbName in self.Limbs do
		const Limb = ResolveLimb(Character, LimbName)

		if not Limb then
			Warn(`limb "{LimbName}" not found on {Character.Name}, skipped`)
			continue
		end

		const Root, LimbTrails, LimbEmitters = BuildTrail(Limb, self.Trove)
		table.insert(self.Roots, Root)

		for _, TrailInstance in LimbTrails do
			table.insert(self.AllTrails, TrailInstance)
		end

		for _, Emitter in LimbEmitters do
			table.insert(self.AllEmitters, Emitter)
		end
	end

	self.Trove:AttachToInstance(Character)

	return self
end

function Trails.SetEnabled(self: Trails, Enabled: boolean)
	for _, TrailInstance in self.AllTrails do
		TrailInstance.Enabled = Enabled
	end

	for _, Emitter in self.AllEmitters do
		Emitter.Enabled = Enabled
	end
end

function Trails.Refresh(self: Trails)
	const ShouldShow = self.Sustained or os.clock() < self.BurstUntil

	if self.Active == ShouldShow then
		return
	end

	self.Active = ShouldShow
	self:SetEnabled(ShouldShow)
end

function Trails.SetActive(self: Trails, Enabled: boolean)
	if self.Sustained == Enabled then
		return
	end

	self.Sustained = Enabled

	if Enabled then
		self.BurstTime = os.clock()
	end

	self:Refresh()
end

function Trails.Burst(self: Trails, Duration: number)
	self.BurstTrove:Clean()
	self.BurstTime = os.clock()
	self.BurstUntil = os.clock() + Duration
	self:Refresh()

	self.BurstTrove:Add(task.delay(Duration, function()
		self.BurstUntil = 0
		self:Refresh()
	end))
end

function Trails.Stop(self: Trails)
	self.BurstTrove:Clean()
	self.Sustained = false
	self.BurstUntil = 0
	self:Refresh()
end

function Trails.Destroy(self: Trails)
	self.Trove:Destroy()
	table.clear(self.Roots)
	table.clear(self.AllTrails)
	table.clear(self.AllEmitters)
end

return Trails
