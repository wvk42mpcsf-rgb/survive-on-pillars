--!strict

export type VFXConfig = {
	AnimationFadeTime: number,
	AnimationBlendSmoothTime: number,
	ForwardAnimationReferenceSpeed: number,
	MinAnimationSpeed: number,
	MaxAnimationSpeed: number,

	ScreenEffectDepth: number,
	ScreenEffectStartBlend: number,
	ScreenEffectStopBlend: number,
	ScreenEffectStartDelay: number,
	ToggleScreenEffectDuration: number,

	TrailSpeedThreshold: number,
	TrailStopSpeedFactor: number,
	FloatVFXExitSpeedFactor: number,
	TrailStateAttribute: string,
	FloatVFXStateAttribute: string,
	FlyForwardVFXStateAttribute: string,
	FlyForwardVFXDistance: number,
	TrailMaxEventsPerSecond: number,
	TrailMaxBurstDuration: number,
	TrailLaunchBurstDuration: number,
	TrailLimbs: { string },
}

local VFX: VFXConfig = {
	AnimationFadeTime = 0.25,
	AnimationBlendSmoothTime = 0.18,
	ForwardAnimationReferenceSpeed = 95,
	MinAnimationSpeed = 0.7,
	MaxAnimationSpeed = 1.6,

	ScreenEffectDepth = 0,
	ScreenEffectStartBlend = 0.6,
	ScreenEffectStopBlend = 0.35,
	ScreenEffectStartDelay = 1.5,
	ToggleScreenEffectDuration = 0.65,

	TrailSpeedThreshold = 35,
	TrailStopSpeedFactor = 0.8,
	FloatVFXExitSpeedFactor = 1.6,

	TrailStateAttribute = "FlightTrailActive",
	FloatVFXStateAttribute = "FlightFloatVFXActive",
	FlyForwardVFXStateAttribute = "FlightForwardVFXActive",
	FlyForwardVFXDistance = 4,
	TrailMaxEventsPerSecond = 12,
	TrailMaxBurstDuration = 3,
	TrailLaunchBurstDuration = 0.7,
	TrailLimbs = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" },
}

return VFX
