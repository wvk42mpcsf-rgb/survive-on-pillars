--!strict

export type InputsConfig = {
	ToggleKey: Enum.KeyCode,
	ToggleGamepadKey: Enum.KeyCode,
	ToggleCooldown: number,
	AscendKey: Enum.KeyCode,
	AscendGamepadKey: Enum.KeyCode,
	DescendKey: Enum.KeyCode,
	DescendGamepadKey: Enum.KeyCode,
	BoostKey: Enum.KeyCode,
	BoostGamepadKey: Enum.KeyCode,
	BarrelRollKey: Enum.KeyCode,
	BarrelRollGamepadKey: Enum.KeyCode,
	BrakeKey: Enum.KeyCode,
	BrakeGamepadKey: Enum.KeyCode,
	MoveDeadzone: number,
	MobileFlightHoldDuration: number,
	MobileDoubleTapWindow: number,
}

local Inputs: InputsConfig = {
	ToggleKey = Enum.KeyCode.Q,
	ToggleGamepadKey = Enum.KeyCode.ButtonY,
	ToggleCooldown = 0.21,
	AscendKey = Enum.KeyCode.Space,
	AscendGamepadKey = Enum.KeyCode.ButtonR1,
	DescendKey = Enum.KeyCode.LeftControl,
	DescendGamepadKey = Enum.KeyCode.ButtonL1,
	BoostKey = Enum.KeyCode.LeftShift,
	BoostGamepadKey = Enum.KeyCode.ButtonL2,
	BarrelRollKey = Enum.KeyCode.E,
	BarrelRollGamepadKey = Enum.KeyCode.ButtonX,
	BrakeKey = Enum.KeyCode.LeftAlt,
	BrakeGamepadKey = Enum.KeyCode.ButtonR2,
	MoveDeadzone = 0.05,
	MobileFlightHoldDuration = 0.21,
	MobileDoubleTapWindow = 0.3,
}

return Inputs
