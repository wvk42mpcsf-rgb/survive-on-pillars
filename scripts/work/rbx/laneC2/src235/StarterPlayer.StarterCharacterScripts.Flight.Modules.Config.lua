--!strict

const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))

local Inputs = require(script:WaitForChild("Inputs"))
local Physics = require(script:WaitForChild("Physics"))
local Camera = require(script:WaitForChild("Camera"))
local VFX = require(script:WaitForChild("VFX"))

export type ConfigType = {
	Inputs: Inputs.InputsConfig,
	Physics: Physics.PhysicsConfig,
	Camera: Camera.CameraConfig,
	VFX: VFX.VFXConfig,

	Sounds: SoundIDs.SoundIDs,
}

local Config: ConfigType = {
	Inputs = Inputs,
	Physics = Physics,
	Camera = Camera,
	VFX = VFX,

	Sounds = SoundIDs,
}

return Config
