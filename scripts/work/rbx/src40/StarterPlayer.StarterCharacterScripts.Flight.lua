--!strict

const RunService = game:GetService("RunService")

const Modules = script:WaitForChild("Modules")
const Packages = script:WaitForChild("Packages")

const Config = require(Modules:WaitForChild("Config"))
const AnimationIDs = require(Modules:WaitForChild("AnimationIDs"))
const Util = require(Modules:WaitForChild("Util"))
const Preload = require(Modules:WaitForChild("Preload"))
const BarrelRoll = require(Modules:WaitForChild("BarrelRoll"))
const DampedSpring = require(Modules:WaitForChild("DampedSpring"))
const Trails = require(Modules:WaitForChild("Trails"))
const VFXReplication = require(Modules:WaitForChild("VFXReplication"))
const SoundHandler = require(Modules:WaitForChild("SoundHandler"))
const InputActionService = require(Modules:WaitForChild("InputActionService"))
const Trove = require(Packages:WaitForChild("Trove"))
const Signal = require(Packages:WaitForChild("Signal"))
const Shake = require(Packages:WaitForChild("Shake"))
const Spring = require(Packages:WaitForChild("Spring"))
const Log = require(Packages:WaitForChild("Log"))

task.spawn(Preload.Run)

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const Character = script.Parent :: Model
const Humanoid = Character:WaitForChild("Humanoid") :: Humanoid
const RootPart = Character:WaitForChild("HumanoidRootPart") :: BasePart
const Animator = Humanoid:WaitForChild("Animator") :: Animator
const Camera = workspace.CurrentCamera :: Camera

const MainTrove = Trove.new()
const FlightTrove = MainTrove:Extend()
const ShakeTrove = MainTrove:Extend()

const LimbTrails = MainTrove:Construct(Trails, Character, Config.VFX.TrailLimbs) :: Trails.Trails

local TrailNetwork: VFXReplication.Trail? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.Trail, Config.VFX.TrailLimbs)
	end)

	if Success and Result then
		TrailNetwork = Result
	else
		Warn(`trail replication unavailable: {Result}`)
	end
end

local FloatVFXNetwork: VFXReplication.Float? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.Float)
	end)

	if Success and Result then
		FloatVFXNetwork = Result
	else
		Warn(`float vfx replication unavailable: {Result}`)
	end
end

local FlyForwardVFXNetwork: VFXReplication.FlyForward? = nil

do
	const Success, Result = pcall(function(): any
		return MainTrove:Construct(VFXReplication.FlyForward)
	end)

	if Success and Result then
		FlyForwardVFXNetwork = Result
	else
		Warn(`fly forward vfx replication unavailable: {Result}`)
	end
end

const SoundPlayer = MainTrove:Construct(SoundHandler, RootPart, Config.Sounds) :: SoundHandler.SoundHandler
const WindSound = SoundPlayer:Get("Wind")

local FlyEffect: any = nil
local ToggleEffect: any = nil

do
	const Success, Result = pcall(function(): any
		const ScreenEffect = require(Modules:WaitForChild("ScreenEffect")) :: any
		const Screens = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):WaitForChild("Screens")

		return {
			Fly = ScreenEffect.new(Config.VFX.ScreenEffectDepth, Screens:WaitForChild("Fly")),
			Toggle = ScreenEffect.new(Config.VFX.ScreenEffectDepth, Screens:WaitForChild("DiagonalLines")),
		}
	end)

	if Success and Result then
		FlyEffect = Result.Fly
		ToggleEffect = Result.Toggle

		MainTrove:Add(function()
			Result.Fly:Stop()
			Result.Toggle:Stop()
		end)
	else
		Warn(`screen effects unavailable: {Result}`)
	end
end

const FlightStarted = MainTrove:Construct(Signal) :: Signal.Signal<()>
const FlightEnded = MainTrove:Construct(Signal) :: Signal.Signal<boolean>

const InputService = MainTrove:Construct(InputActionService, script) :: InputActionService.InputActionService
const BarrelRollState = BarrelRoll.new()

local IsFlying = false
local FlightStartTime = 0
local CurrentSpeed = 0
local CurrentVerticalSpeed = 0
local ForwardAcceleration = 0
local PreviousVelocity = Vector3.zero
local GroundProximity = 0
local BlockedFrames = 0
local IsBoosting = false
local ForwardBlend = 0

local LastFacing = Vector3.zAxis
local FlightVelocity: LinearVelocity? = nil
local FlightOrientation: AlignOrientation? = nil
local FlightShake: Shake.Shake? = nil

const VelocitySpring = Spring.new(Vector3.zero, Config.Physics.AccelerationSmoothTime)
const FacingSpring = Spring.new(Vector3.zAxis, Config.Physics.FacingSmoothTime, Config.Physics.FacingSmoothMaxSpeed)
const TurnRateSpring = Spring.new(0, Config.Physics.TurnRateSmoothTime, math.huge)
const AccelerationSpring = Spring.new(0, Config.Physics.AccelerationLeanSmoothTime, math.huge)
const BankSpring = DampedSpring.new(0, Config.Physics.BankFrequency, Config.Physics.BankDamping)
const PitchSpring = DampedSpring.new(0, Config.Physics.PitchFrequency, Config.Physics.PitchDamping)
const BlendSpring = Spring.new(0, Config.VFX.AnimationBlendSmoothTime)

const RollSpring = Spring.new(0, Config.Camera.CameraRollSmoothTime, Config.Camera.CameraRollMaxSpeed)
const CameraOffsetSpring =
	Spring.new(Vector3.zero, Config.Camera.CameraOffsetSmoothTime, Config.Camera.CameraOffsetMaxSpeed)
const FovSpring = Spring.new(0, Config.Camera.FovSmoothTime, Config.Camera.FovMaxSpeed)
const BaseFov = Camera.FieldOfView
const FovRange = math.max(Config.Camera.MaxFov - BaseFov, 0)
const FovFloor = math.min(Config.Camera.MinFov - BaseFov, 0)

const GroundParams = RaycastParams.new()
GroundParams.FilterType = Enum.RaycastFilterType.Exclude
GroundParams.FilterDescendantsInstances = { Character }
GroundParams.IgnoreWater = true

local MutedSounds: { Sound } = {}

const function MuteCharacterSounds()
	table.clear(MutedSounds)

	for _, Child in RootPart:GetChildren() do
		if not Child:IsA("Sound") or Child.Name:sub(1, 6) == "Flight" then
			continue
		end

		const Original = Child.Volume
		Child:Stop()
		Child.Volume = 0
		table.insert(MutedSounds, Child)

		FlightTrove:Add(function()
			if Child.Parent then
				Child.Volume = Original
			end
		end)
	end
end

const function KeepCharacterSoundsMuted()
	for _, MutedSound in MutedSounds do
		if MutedSound.Playing then
			MutedSound:Stop()
		end

		if MutedSound.Volume ~= 0 then
			MutedSound.Volume = 0
		end
	end
end

local GroundDistance = math.huge

const function UpdateGroundDistance()
	const Result = workspace:Raycast(
		RootPart.Position,
		Vector3.new(0, -Config.Physics.ProximityCheckDistance, 0),
		GroundParams
	)

	GroundDistance = if Result then Result.Distance else math.huge
end

const function IsNearGround(): boolean
	return GroundDistance <= Config.Physics.GroundCheckDistance
end

const function GetGroundProximity(): number
	if GroundDistance == math.huge then
		return 0
	end

	return math.clamp(1 - GroundDistance / math.max(Config.Physics.ProximityCheckDistance, 1), 0, 1)
end

const function GetFlightDirection(): Vector3
	if InputService.AscendHeld or InputService.DescendHeld then
		const Vertical = (if InputService.AscendHeld then 1 else 0) - (if InputService.DescendHeld then 1 else 0)
		return Vector3.yAxis * Vertical
	end

	const Move = InputService:GetMoveVector()
	local Direction = Vector3.zero

	if Vector2.new(Move.X, Move.Z).Magnitude > Config.Inputs.MoveDeadzone then
		const CameraCFrame = Camera.CFrame
		Direction += CameraCFrame.LookVector * -Move.Z + CameraCFrame.RightVector * Move.X
	end

	return if Direction.Magnitude > 1e-4 then Direction.Unit else Vector3.zero
end

const function LoadAnimation(Name: string, Id: number): AnimationTrack?
	if Id == 0 then
		return nil -- no animation assigned; fly without a pose
	end

	const Track = Util.LoadAnimation(Animator, Id, Enum.AnimationPriority.Action, true)

	if not Track then
		Warn(`failed to load animation "{Name}" ({Id})`)
	end

	return Track
end

const IdleTrack = LoadAnimation("FlyIdle", AnimationIDs.FlyIdle)
const ForwardTrack = LoadAnimation("FlyForward", AnimationIDs.FlyForward)

const function StartTracks()
	if IdleTrack then
		IdleTrack:Play(Config.VFX.AnimationFadeTime)
		IdleTrack:AdjustWeight(1, Config.VFX.AnimationFadeTime)
	end

	if ForwardTrack then
		ForwardTrack:Play(Config.VFX.AnimationFadeTime)
		ForwardTrack:AdjustWeight(0.001, Config.VFX.AnimationFadeTime)
	end
end

const function StopTracks()
	if IdleTrack then
		IdleTrack:Stop(Config.VFX.AnimationFadeTime)
	end

	if ForwardTrack then
		ForwardTrack:AdjustSpeed(1)
		ForwardTrack:Stop(Config.VFX.AnimationFadeTime)
	end
end

const function UpdateTracks(DeltaTime: number)
	BlendSpring.Target = math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed * 0.6, 1), 0, 1)

	const Blend = math.clamp(BlendSpring:Update(DeltaTime), 0, 1)
	ForwardBlend = Blend

	if IdleTrack then
		IdleTrack:AdjustWeight(math.max(1 - Blend, 0.001), 0)
	end

	if ForwardTrack then
		ForwardTrack:AdjustWeight(math.max(Blend, 0.001), 0)
		ForwardTrack:AdjustSpeed(
			math.clamp(
				CurrentSpeed / Config.VFX.ForwardAnimationReferenceSpeed,
				Config.VFX.MinAnimationSpeed,
				Config.VFX.MaxAnimationSpeed
			)
		)
	end
end

local TrailsSustained = false

const function SetTrails(Enabled: boolean)
	TrailsSustained = Enabled
	LimbTrails:SetActive(Enabled)

	if TrailNetwork then
		TrailNetwork:SendActive(Enabled)
	end
end

const function BurstTrails()
	LimbTrails:Burst(Config.VFX.TrailLaunchBurstDuration)

	if TrailNetwork then
		TrailNetwork:SendBurst(Config.VFX.TrailLaunchBurstDuration)
	end
end

const function StopTrails()
	TrailsSustained = false
	LimbTrails:Stop()

	if TrailNetwork then
		TrailNetwork:SendActive(false)
	end
end

local FloatVFXActive = false

const function SetFloatVFX(Enabled: boolean)
	if FloatVFXActive == Enabled then
		return
	end

	FloatVFXActive = Enabled

	if FloatVFXNetwork then
		FloatVFXNetwork:SendActive(Enabled)
	end
end

local FlyForwardVFXActive = false

const function SetFlyForwardVFX(Enabled: boolean)
	if FlyForwardVFXActive == Enabled then
		return
	end

	FlyForwardVFXActive = Enabled

	if FlyForwardVFXNetwork then
		FlyForwardVFXNetwork:SendActive(Enabled)
	end
end

local ForwardHoldStartTime = -math.huge

const function UpdateScreenEffect()
	if not FlyEffect then
		return
	end

	if ForwardBlend >= Config.VFX.ScreenEffectStartBlend then
		if ForwardHoldStartTime == -math.huge then
			ForwardHoldStartTime = os.clock()
		end

		if os.clock() - ForwardHoldStartTime >= Config.VFX.ScreenEffectStartDelay then
			FlyEffect:Start()
			SetFlyForwardVFX(true)
		end
	elseif ForwardBlend <= Config.VFX.ScreenEffectStopBlend then
		ForwardHoldStartTime = -math.huge
		FlyEffect:Stop()
		SetFlyForwardVFX(false)
	end
end

const function StopScreenEffect()
	ForwardHoldStartTime = -math.huge
	SetFlyForwardVFX(false)

	if FlyEffect then
		FlyEffect:Stop()
	end
end

const ToggleEffectTrove = MainTrove:Extend()

const function PlayToggleEffect()
	if not ToggleEffect then
		return
	end

	ToggleEffectTrove:Clean()
	ToggleEffect:Stop()
	ToggleEffect:Start()

	ToggleEffectTrove:Add(task.delay(Config.VFX.ToggleScreenEffectDuration, function()
		ToggleEffect:Stop()
	end))
end

const CameraBindName = "FlightCameraEffects"

RunService:BindToRenderStep(CameraBindName, Enum.RenderPriority.Camera.Value + 1, function(DeltaTime: number)
	if IsFlying then
		const SpeedAlpha = math.clamp(CurrentSpeed / math.max(Config.Camera.FovMaxSpeedReference, 1), 0, 1)
		local Target = SpeedAlpha * FovRange

		const VerticalAlpha =
			math.clamp(CurrentVerticalSpeed / math.max(Config.Camera.VerticalFovReferenceSpeed, 1), -1, 1)

		if VerticalAlpha < 0 then
			Target += -VerticalAlpha * Config.Camera.DiveFovAmount
		end

		local LookUpAlpha = 0

		if ForwardBlend >= Config.Camera.LookUpFovMinForwardBlend then
			LookUpAlpha = math.clamp(
				(Camera.CFrame.LookVector.Y - Config.Camera.LookUpFovStart) / math.max(1 - Config.Camera.LookUpFovStart, 1e-3),
				0,
				1
			)
		end

		if LookUpAlpha > 0 then
			Target += (FovFloor - Target) * LookUpAlpha
		end

		Target += GroundProximity * Config.Camera.ProximityFovBonus

		if InputService.BrakeHeld then
			Target -= Config.Camera.BrakeFovPunch
		end

		FovSpring.Target = math.clamp(Target, FovFloor, FovRange)
			+ (if BarrelRollState.Active then Config.Camera.BarrelRollFovBonus else 0)
		RollSpring.Target = BankSpring.Current * Config.Camera.CameraRollFactor
			+ math.sin(BarrelRollState.Progress * math.pi)
				* Config.Camera.BarrelRollCameraRoll
				* Config.Physics.BankDirection

		const ClimbAlpha =
			math.clamp(CurrentVerticalSpeed / math.max(Config.Camera.CameraOffsetReferenceSpeed, 1), -1, 1)
		const TurnAlpha = math.clamp(BankSpring.Current / math.max(Config.Physics.MaxBankAngle, 1), -1, 1)

		const VerticalOffset = if ClimbAlpha >= 0
			then ClimbAlpha * Config.Camera.CameraOffsetClimb
			else -ClimbAlpha * Config.Camera.CameraOffsetDive

		const ThrustAlpha =
			math.clamp(ForwardAcceleration / math.max(Config.Camera.CameraThrustReference, 1), -1, 1)

		CameraOffsetSpring.Target = Vector3.new(
			TurnAlpha * Config.Camera.CameraOffsetHorizontal
				+ math.sin(BarrelRollState.Progress * math.pi) * Config.Camera.BarrelRollCameraOffset,
			VerticalOffset,
			ThrustAlpha * Config.Camera.CameraThrustPull
		)
	else
		FovSpring.Target = 0
		RollSpring.Target = 0
		CameraOffsetSpring.Target = Vector3.zero
	end

	FovSpring.SmoothTime = if FovSpring.Target >= FovSpring.Current
		then Config.Camera.FovSmoothTime
		else Config.Camera.FovReturnSmoothTime

	const Roll = RollSpring:Update(DeltaTime)
	const FovOffset = FovSpring:Update(DeltaTime)
	const CameraOffset = CameraOffsetSpring:Update(DeltaTime)

	if CameraOffset.Magnitude > 0.001 then
		Camera.CFrame = Camera.CFrame * CFrame.new(CameraOffset)
	end

	if math.abs(Roll) > 0.01 then
		Camera.CFrame = Camera.CFrame * CFrame.Angles(0, 0, math.rad(Roll))
	end

	if math.abs(FovOffset) > 0.01 then
		Camera.FieldOfView = math.clamp(
			BaseFov + FovOffset,
			math.max(math.min(Config.Camera.MinFov, BaseFov), 1),
			math.max(Config.Camera.MaxFov + Config.Camera.BarrelRollFovBonus, BaseFov)
		)
	elseif Camera.FieldOfView ~= BaseFov then
		Camera.FieldOfView = BaseFov
	end
end)

MainTrove:Add(function()
	RunService:UnbindFromRenderStep(CameraBindName)
	Camera.FieldOfView = BaseFov
end)

const function StartFlightShake()
	ShakeTrove:Clean()

	const CameraShake = Util.CreateCameraShake(Camera, {
		Amplitude = 0,
		Frequency = Config.Camera.ShakeFrequency,
		FadeInTime = Config.Camera.ShakeFadeInTime,
		FadeOutTime = Config.Camera.ShakeFadeOutTime,
		Sustain = true,
		PositionInfluence = Config.Camera.ShakePositionInfluence,
		RotationInfluence = Config.Camera.ShakeRotationInfluence,
	})

	FlightShake = CameraShake
	ShakeTrove:Add(CameraShake)
end

const LandShakeTrove = MainTrove:Extend()

const function ShakeOnLand()
	LandShakeTrove:Clean()

	const CameraShake = Util.CreateCameraShake(Camera, {
		Amplitude = Config.Camera.LandShakeAmplitude,
		Frequency = Config.Camera.LandShakeFrequency,
		FadeInTime = 0,
		FadeOutTime = Config.Camera.LandShakeFadeOutTime,
		PositionInfluence = Config.Camera.LandShakePositionInfluence,
		RotationInfluence = Config.Camera.LandShakeRotationInfluence,
	})

	LandShakeTrove:Add(CameraShake)
end

const function StopFlightShake()
	const CameraShake = FlightShake
	FlightShake = nil

	if not CameraShake then
		return
	end

	CameraShake.Amplitude = 0
	CameraShake:StopSustain()
end

const function StopFlight(Landed: boolean)
	if not IsFlying then
		return
	end

	IsFlying = false
	IsBoosting = false
	CurrentSpeed = 0
	BlockedFrames = 0
	GroundProximity = 0
	Character:SetAttribute("Flying", false)

	FlightTrove:Clean()
	FlightVelocity = nil
	FlightOrientation = nil

	BarrelRollState:Cancel()
	SetFloatVFX(false)
	StopTracks()
	StopFlightShake()
	StopScreenEffect()
	ShakeOnLand()

	if WindSound then
		WindSound:Stop()
	end

	StopTrails()
	SoundPlayer:Play("Land")

	Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)

	FlightEnded:Fire(Landed)
end

const function CanStartFlight(): boolean
	const State = Humanoid:GetState()

	return Humanoid.Health > 0
		and not Humanoid.Sit
		and not Humanoid.PlatformStand
		and State ~= Enum.HumanoidStateType.Dead
end

local _Players = game:GetService("Players")
local _LocalPlayer = _Players.LocalPlayer
local function HasSeraph(): boolean
	return _LocalPlayer:GetAttribute("CurrentKit") == "Seraph"
end

const function StartFlight()
	if IsFlying or not CanStartFlight() or not HasSeraph() then
		return
	end

	IsFlying = true
	FlightStartTime = os.clock()
	BlockedFrames = 0
	PreviousVelocity = RootPart.AssemblyLinearVelocity
	Character:SetAttribute("Flying", true)

	const Existing = RootPart.AssemblyLinearVelocity
	const FlatLook = Util.Flatten(RootPart.CFrame.LookVector)
	LastFacing = if FlatLook.Magnitude > 1e-3 then FlatLook.Unit else Vector3.zAxis

	VelocitySpring:Reset(Existing + Vector3.yAxis * Config.Physics.LaunchUpwardImpulse)
	VelocitySpring.Target = Vector3.zero
	FacingSpring:Reset(LastFacing)
	BankSpring:Reset(0)
	PitchSpring:Reset(0)
	BlendSpring:Reset(0)

	Humanoid.AutoRotate = false
	FlightTrove:Add(function()
		Humanoid.AutoRotate = true
	end)

	const DisabledStates = {
		Enum.HumanoidStateType.Jumping,
		Enum.HumanoidStateType.Climbing,
		Enum.HumanoidStateType.GettingUp,
		Enum.HumanoidStateType.FallingDown,
		Enum.HumanoidStateType.Ragdoll,
	}

	for _, State in DisabledStates do
		Humanoid:SetStateEnabled(State, false)
	end

	FlightTrove:Add(function()
		for _, State in DisabledStates do
			Humanoid:SetStateEnabled(State, true)
		end
	end)

	Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	const FlightAttachment = FlightTrove:Construct(Instance, "Attachment") :: Attachment
	FlightAttachment.Name = "FlightAttachment"
	FlightAttachment.Parent = RootPart

	const Velocity = FlightTrove:Construct(Instance, "LinearVelocity") :: LinearVelocity
	Velocity.Attachment0 = FlightAttachment
	Velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	Velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	Velocity.ForceLimitsEnabled = false
	Velocity.MaxForce = math.huge
	Velocity.MaxAxesForce = Vector3.new(math.huge, math.huge, math.huge)
	Velocity.VectorVelocity = Existing
	Velocity.Parent = RootPart
	FlightVelocity = Velocity

	const Orientation = FlightTrove:Construct(Instance, "AlignOrientation") :: AlignOrientation
	Orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Orientation.Attachment0 = FlightAttachment
	Orientation.MaxTorque = math.huge
	Orientation.MaxAngularVelocity = math.huge
	Orientation.Responsiveness = Config.Physics.OrientationResponsiveness
	Orientation.CFrame = CFrame.lookAt(RootPart.Position, RootPart.Position + LastFacing)
	Orientation.Parent = RootPart
	FlightOrientation = Orientation

	StartTracks()
	StartFlightShake()
	MuteCharacterSounds()
	PlayToggleEffect()
	SetFloatVFX(true)

	FovSpring:Impulse(Config.Camera.FovLaunchImpulse)
	BurstTrails()
	SoundPlayer:Play("Launch")

	if WindSound then
		WindSound.Volume = 0
		SoundPlayer:Play("Wind")
	end

	FlightStarted:Fire()
end

const function UpdateFlight(DeltaTime: number)
	KeepCharacterSoundsMuted()

	local Direction = GetFlightDirection()
	const HasInput = Direction.Magnitude > 0.5
	const Boosting = InputService.BoostHeld and HasInput

	if Boosting and not IsBoosting then
		SoundPlayer:Play("Boost")
		FovSpring:Impulse(Config.Camera.FovLaunchImpulse * 0.5)
		BurstTrails()
	end
	IsBoosting = Boosting

	VelocitySpring.SmoothTime = if not HasInput
		then Config.Physics.DecelerationSmoothTime
		elseif Boosting then Config.Physics.BoostAccelerationSmoothTime
		else Config.Physics.AccelerationSmoothTime

	const BaseSpeed = if Boosting then Config.Physics.BoostSpeed else Config.Physics.CruiseSpeed

	const EnergyTrade = if Direction.Y < 0
		then -Direction.Y * Config.Physics.DiveSpeedBonus
		else -Direction.Y * Config.Physics.ClimbSpeedPenalty

	VelocitySpring.Target = if HasInput
		then Direction * (BaseSpeed * (1 + EnergyTrade))
		else Vector3.zero

	if InputService.BrakeHeld then
		VelocitySpring.SmoothTime = Config.Physics.BrakeSmoothTime
		VelocitySpring.Target = Vector3.zero
	end

	BarrelRollState:Update()

	if BarrelRollState.Active then
		const RollDirection = if HasInput then Direction else LastFacing
		VelocitySpring.SmoothTime = Config.Physics.BarrelRollAccelerationSmoothTime
		VelocitySpring.Target = RollDirection * Config.Physics.BarrelRollSpeed
	end

	const Velocity = VelocitySpring:Update(DeltaTime)
	CurrentSpeed = Velocity.Magnitude
	CurrentVerticalSpeed = Velocity.Y

	if DeltaTime > 0 and CurrentSpeed > 1e-3 then
		AccelerationSpring.Target = ((Velocity - PreviousVelocity) / DeltaTime):Dot(Velocity.Unit)
	else
		AccelerationSpring.Target = 0
	end

	PreviousVelocity = Velocity
	ForwardAcceleration = AccelerationSpring:Update(DeltaTime)

	const HoverPhase = (os.clock() - FlightStartTime) * Config.Physics.HoverBobFrequency * math.pi * 2
	const HoverStrength =
		math.clamp(1 - CurrentSpeed / math.max(Config.Physics.HoverSpeedThreshold, 1e-3), 0, 1)
	const Bob = math.sin(HoverPhase) * Config.Physics.HoverBobSpeed * HoverStrength

	const SwayPhase = os.clock() * Config.Physics.ForwardSwayFrequency * math.pi * 2
	const SwayStrength = if BarrelRollState.Active then 0 else ForwardBlend
	local Sway = Vector3.zero

	if SwayStrength > 0 then
		const SwayRight = LastFacing:Cross(Vector3.yAxis)

		if SwayRight.Magnitude > 1e-3 then
			const SwayAmount = Config.Physics.ForwardSwaySpeed * SwayStrength

			Sway = SwayRight.Unit * (math.cos(SwayPhase) * SwayAmount)
				+ Vector3.yAxis * (math.sin(SwayPhase) * SwayAmount)
		end
	end

	local Centrifugal = Vector3.zero

	if Config.Physics.CentrifugalDrift > 0 and CurrentSpeed > 1e-3 then
		const DriftRight = LastFacing:Cross(Vector3.yAxis)

		if DriftRight.Magnitude > 1e-3 then
			Centrifugal = DriftRight.Unit
				* (
					-TurnRateSpring.Current
					* Config.Physics.CentrifugalDrift
					* math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed, 1), 0, 1)
				)
		end
	end

	if FlightVelocity then
		FlightVelocity.VectorVelocity = Velocity + Vector3.new(0, Bob, 0) + Sway + Centrifugal
	end

	const FlatVelocity = Util.Flatten(Velocity)
	const IsIdling = FlatVelocity.Magnitude <= Config.Physics.OrientationSpeedThreshold
	local FacingTarget: Vector3

	if not IsIdling then
		FacingTarget = FlatVelocity.Unit
	else
		const CameraFlat = Util.Flatten(Camera.CFrame.LookVector)
		FacingTarget = if CameraFlat.Magnitude > 1e-3 then CameraFlat.Unit else LastFacing
	end

	const FloatExitSpeed = Config.Physics.OrientationSpeedThreshold * Config.VFX.FloatVFXExitSpeedFactor
	SetFloatVFX(
		if FloatVFXActive
			then FlatVelocity.Magnitude <= FloatExitSpeed
			else FlatVelocity.Magnitude <= Config.Physics.OrientationSpeedThreshold
	)

	FacingSpring.Target = FacingTarget
	FacingSpring.SmoothTime = Config.Physics.FacingSmoothTime
		+ math.clamp(CurrentSpeed / math.max(Config.Physics.BoostSpeed, 1), 0, 1)
			* Config.Physics.TurnAgilitySmoothTime

	const Smoothed = FacingSpring:Update(DeltaTime)
	const Facing = if Smoothed.Magnitude > 1e-4 then Smoothed.Unit else FacingTarget

	local TurnRate = 0
	if DeltaTime > 0 then
		TurnRate = math.asin(math.clamp(LastFacing:Cross(Facing).Y, -1, 1)) / DeltaTime
	end
	LastFacing = Facing

	TurnRateSpring.Target = TurnRate
	const SmoothedTurnRate = TurnRateSpring:Update(DeltaTime)

	const SpeedAlpha = math.clamp(CurrentSpeed / math.max(Config.Physics.CruiseSpeed, 1), 0, 1)
	const TurbulencePhase = os.clock() * Config.Physics.TurbulenceFrequency
	const TurbulenceAlpha = 0.3 + 0.7 * SpeedAlpha

	BankSpring.Target = math.clamp(
		SmoothedTurnRate * Config.Physics.BankPerTurnRate * Config.Physics.BankDirection * SpeedAlpha,
		-Config.Physics.MaxBankAngle,
		Config.Physics.MaxBankAngle
	) + math.noise(TurbulencePhase, 0) * Config.Physics.TurbulenceBankAmount * TurbulenceAlpha
		+ math.cos(SwayPhase) * Config.Physics.ForwardSwayBankAmount * Config.Physics.BankDirection * SwayStrength
		+ math.cos(HoverPhase) * Config.Physics.HoverRockAmount * HoverStrength

	local PitchTarget: number

	if not IsIdling then
		const ClimbAlpha = if CurrentSpeed > 1e-3 then math.clamp(Velocity.Unit.Y, -1, 1) else 0
		PitchTarget = ClimbAlpha * Config.Physics.MaxPitchAngle
	else
		const CameraPitch = math.deg(math.asin(math.clamp(Camera.CFrame.LookVector.Y, -1, 1)))
		PitchTarget = math.clamp(CameraPitch, -Config.Physics.MaxPitchAngle, Config.Physics.MaxPitchAngle)
	end

	if InputService.AscendHeld then
		PitchTarget = Config.Physics.AscendPitchAngle
	else
		PitchTarget += math.noise(0, TurbulencePhase) * Config.Physics.TurbulencePitchAmount * TurbulenceAlpha
			+ math.sin(SwayPhase) * Config.Physics.ForwardSwayPitchAmount * SwayStrength
			- math.clamp(ForwardAcceleration / math.max(Config.Physics.AccelerationReference, 1), -1, 1)
				* Config.Physics.AccelerationPitchAmount
	end

	PitchSpring.Target = PitchTarget

	const Bank = BankSpring:Update(DeltaTime)
	const Pitch = PitchSpring:Update(DeltaTime)

	if FlightOrientation then
		FlightOrientation.Responsiveness = if BarrelRollState.Active
			then Config.Physics.BarrelRollOrientationResponsiveness
			else Config.Physics.OrientationResponsiveness

		const Yaw = math.noise(TurbulencePhase, 100) * Config.Physics.TurbulenceYawAmount * TurbulenceAlpha

		FlightOrientation.CFrame = CFrame.lookAt(RootPart.Position, RootPart.Position + Facing)
			* CFrame.Angles(math.rad(Pitch), math.rad(Yaw), math.rad(Bank + BarrelRollState.Angle))
	end

	UpdateTracks(DeltaTime)
	UpdateScreenEffect()

	UpdateGroundDistance()
	GroundProximity = GetGroundProximity()

	if FlightShake then
		const ShakeAlpha = math.clamp(
			(CurrentSpeed - Config.Camera.ShakeSpeedThreshold) / math.max(Config.Physics.BoostSpeed - Config.Camera.ShakeSpeedThreshold, 1),
			0,
			1
		)
		FlightShake.Amplitude = ShakeAlpha
			* (Config.Camera.ShakeMaxAmplitude + GroundProximity * Config.Camera.ProximityShakeBonus)
	end

	if WindSound then
		const Loudness = math.clamp(CurrentSpeed / math.max(Config.Physics.BoostSpeed, 1), 0, 1)
		WindSound.Volume = Config.Sounds.Wind.Volume * Loudness
		WindSound.PlaybackSpeed = 0.8 + Loudness * 0.6
	end

	const TrailThreshold = if TrailsSustained
		then Config.VFX.TrailSpeedThreshold * Config.VFX.TrailStopSpeedFactor
		else Config.VFX.TrailSpeedThreshold

	SetTrails(CurrentSpeed >= TrailThreshold)

	if
		Config.Physics.AutoLandOnGround
		and not InputService.AscendHeld
		and Velocity.Y <= 0.5
		and os.clock() - FlightStartTime > Config.Physics.LandGraceTime
		and IsNearGround()
	then
		StopFlight(true)
		return
	end

	const Airborne = os.clock() - FlightStartTime > Config.Physics.LandGraceTime
	const Blocked = Airborne
		and CurrentSpeed >= Config.Physics.ImpactMinSpeed
		and RootPart.AssemblyLinearVelocity.Magnitude < CurrentSpeed * Config.Physics.ImpactSpeedRatio

	BlockedFrames = if Blocked then BlockedFrames + 1 else 0

	if BlockedFrames >= Config.Physics.ImpactFrames then
		const Knockback = -LastFacing * Config.Physics.ImpactKnockback + Vector3.yAxis * (Config.Physics.ImpactKnockback * 0.3)

		StopFlight(false)
		FovSpring:Impulse(Config.Camera.FovLaunchImpulse)
		RootPart.AssemblyLinearVelocity = Knockback
		SoundPlayer:Play("Land")
	end
end

InputService.Toggled:Connect(function()
	if IsFlying then
		StopFlight(false)
	else
		StartFlight()
	end
end)

InputService.BarrelRollTriggered:Connect(function()
	if not IsFlying or ForwardBlend < Config.Physics.BarrelRollMinForwardBlend then
		return
	end

	if not BarrelRollState:Trigger() then
		return
	end

	SoundPlayer:Play("Boost")
	FovSpring:Impulse(Config.Camera.FovLaunchImpulse * 0.5)
	BurstTrails()
end)

InputService.MobileHoldTriggered:Connect(StartFlight)

InputService.MobileDoubleTap:Connect(function()
	if IsFlying then
		StopFlight(false)
	end
end)

MainTrove:Connect(RunService.Heartbeat, function(DeltaTime: number)
	if IsFlying then
		UpdateFlight(DeltaTime)
	end
end)

_LocalPlayer:GetAttributeChangedSignal("CurrentKit"):Connect(function()
	if IsFlying and not HasSeraph() then
		StopFlight(false)
	end
end)

Humanoid.Died:Once(function()
	StopFlight(false)
	MainTrove:Destroy()
end)
