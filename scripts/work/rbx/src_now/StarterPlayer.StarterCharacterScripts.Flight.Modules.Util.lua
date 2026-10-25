--!strict

const Shake = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Shake"))

const Util = {}

function Util.Flatten(Vector: Vector3): Vector3
	return Vector3.new(Vector.X, 0, Vector.Z)
end

function Util.RaycastDown(Origin: Vector3, Distance: number, Params: RaycastParams): boolean
	return workspace:Raycast(Origin, Vector3.new(0, -Distance, 0), Params) ~= nil
end

export type CameraShakeOptions = {
	Amplitude: number,
	Frequency: number,
	FadeInTime: number,
	FadeOutTime: number,
	Sustain: boolean?,
	PositionInfluence: Vector3,
	RotationInfluence: Vector3,
}

function Util.CreateCameraShake(Camera: Camera, Options: CameraShakeOptions): Shake.Shake
	const CameraShake = Shake.new()
	CameraShake.Amplitude = Options.Amplitude
	CameraShake.Frequency = Options.Frequency
	CameraShake.FadeInTime = Options.FadeInTime
	CameraShake.FadeOutTime = Options.FadeOutTime
	CameraShake.Sustain = Options.Sustain == true
	CameraShake.PositionInfluence = Options.PositionInfluence
	CameraShake.RotationInfluence = Options.RotationInfluence
	CameraShake:Start()
	CameraShake:BindToRenderStep(Shake.NextRenderName(), Enum.RenderPriority.Last.Value, function(Position, Rotation)
		Camera.CFrame = Camera.CFrame * CFrame.new(Position) * CFrame.Angles(Rotation.X, Rotation.Y, Rotation.Z)
	end)

	return CameraShake
end

function Util.CreateSound(Parent: Instance, Id: number, Volume: number, Looped: boolean?, MaxDistance: number?): Sound
	const SoundInstance = Instance.new("Sound")
	SoundInstance.SoundId = `rbxassetid://{Id}`
	SoundInstance.Volume = Volume
	SoundInstance.Looped = Looped == true
	SoundInstance.RollOffMaxDistance = MaxDistance or 120
	SoundInstance.Parent = Parent

	return SoundInstance
end

function Util.PlaySound(SoundInstance: Sound, PitchVariance: number?)
	if SoundInstance.Looped then
		if not SoundInstance.IsPlaying then
			SoundInstance:Play()
		end
		return
	end

	if PitchVariance then
		SoundInstance.PlaybackSpeed = 1 + (math.random() * 2 - 1) * PitchVariance
	end

	SoundInstance.TimePosition = 0
	SoundInstance:Play()
end

function Util.LoadAnimation(
	Animator: Animator,
	Id: number,
	Priority: Enum.AnimationPriority,
	Looped: boolean
): AnimationTrack?
	const AnimationInstance = Instance.new("Animation")
	AnimationInstance.AnimationId = `rbxassetid://{Id}`
	AnimationInstance.Parent = Animator

	const Success, Result = pcall(function()
		return Animator:LoadAnimation(AnimationInstance)
	end)

	if not Success then
		AnimationInstance:Destroy()
		return nil
	end

	const Track = Result :: AnimationTrack
	Track.Priority = Priority
	Track.Looped = Looped

	return Track
end

return Util
