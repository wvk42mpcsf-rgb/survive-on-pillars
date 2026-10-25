--!strict

const DampedSpring = {}
DampedSpring.__index = DampedSpring

export type DampedSpring<T> = typeof(setmetatable(
	{} :: {
		Current: T,
		Target: T,
		Velocity: T,
		Frequency: number,
		Damping: number,
	},
	DampedSpring
))

function DampedSpring.new<T>(Initial: T, Frequency: number, Damping: number): DampedSpring<T>
	const self = setmetatable({
		Current = Initial,
		Target = Initial,
		Velocity = (Initial :: any) * 0,
		Frequency = Frequency,
		Damping = Damping,
	}, DampedSpring)

	return self :: any
end

function DampedSpring.Update<T>(self: DampedSpring<T>, DeltaTime: number): T
	if DeltaTime <= 0 then
		return self.Current
	end

	const Omega = 2 * math.pi * self.Frequency
	const F = 1 + 2 * DeltaTime * self.Damping * Omega
	const OO = Omega * Omega
	const HOO = DeltaTime * OO
	const HHOO = DeltaTime * HOO
	const DetInv = 1 / (F + HHOO)

	const Position = self.Current :: any
	local Velocity = self.Velocity :: any
	local Target = self.Target :: any

	const DetX = Position * F + Velocity * DeltaTime + Target * HHOO
	const DetV = Velocity + (Target - Position) * HOO

	self.Current = (DetX * DetInv) :: any
	self.Velocity = (DetV * DetInv) :: any

	return self.Current
end

function DampedSpring.Reset<T>(self: DampedSpring<T>, Value: T)
	self.Current = Value
	self.Target = Value
	self.Velocity = (Value :: any) * 0
end

function DampedSpring.Impulse<T>(self: DampedSpring<T>, Velocity: T)
	self.Velocity = ((self.Velocity :: any) + (Velocity :: any)) :: any
end

return DampedSpring
