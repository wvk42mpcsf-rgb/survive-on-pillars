--!strict

const TweenService = game:GetService("TweenService")

const Config = require(script.Parent:WaitForChild("Config"))

const BarrelRoll = {}
BarrelRoll.__index = BarrelRoll

export type BarrelRoll = typeof(setmetatable(
	{} :: {
		Active: boolean,
		Angle: number,
		Progress: number,
		StartTime: number,
		LastRollTime: number,
	},
	BarrelRoll
))

function BarrelRoll.new(): BarrelRoll
	const self = setmetatable({}, BarrelRoll)

	self.Active = false
	self.Angle = 0
	self.Progress = 0
	self.StartTime = 0
	self.LastRollTime = -math.huge

	return self
end

function BarrelRoll.Trigger(self: BarrelRoll): boolean
	if self.Active then
		return false
	end

	if os.clock() - self.LastRollTime < Config.Physics.BarrelRollCooldown then
		return false
	end

	self.Active = true
	self.Angle = 0
	self.Progress = 0
	self.StartTime = os.clock()
	self.LastRollTime = self.StartTime

	return true
end

function BarrelRoll.Update(self: BarrelRoll)
	if not self.Active then
		self.Angle = 0
		self.Progress = 0
		return
	end

	const Elapsed = os.clock() - self.StartTime
	const Alpha = math.clamp(Elapsed / math.max(Config.Physics.BarrelRollDuration, 1e-3), 0, 1)
	self.Progress = Alpha
	const Eased = TweenService:GetValue(
		Alpha,
		Config.Physics.BarrelRollEasingStyle,
		Config.Physics.BarrelRollEasingDirection
	)

	self.Angle = Eased * 360 * Config.Physics.BarrelRollTurns

	if Alpha >= 1 then
		self:Cancel()
	end
end

function BarrelRoll.Cancel(self: BarrelRoll)
	self.Active = false
	self.Angle = 0
	self.Progress = 0
end

return BarrelRoll
