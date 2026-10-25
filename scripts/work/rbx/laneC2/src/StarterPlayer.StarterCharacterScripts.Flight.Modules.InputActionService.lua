--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const Packages = script.Parent.Parent:WaitForChild("Packages")

const Config = require(script.Parent:WaitForChild("Config"))
const Signal = require(Packages:WaitForChild("Signal"))
const Trove = require(Packages:WaitForChild("Trove"))

const LocalPlayer = Players.LocalPlayer

const MoveKeys: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.W] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.S] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
}

const InputActionService = {}
InputActionService.__index = InputActionService

export type InputActionService = typeof(setmetatable(
	{} :: {
		AscendHeld: boolean,
		DescendHeld: boolean,
		BoostHeld: boolean,
		BrakeHeld: boolean,
		Toggled: Signal.Signal<()>,
		BarrelRollTriggered: Signal.Signal<()>,
		MobileHoldTriggered: Signal.Signal<()>,
		MobileDoubleTap: Signal.Signal<()>,
		_LastToggleTime: number,
		_MobileHoldHeld: boolean,
		_MobileHoldStartTime: number,
		_MobileHoldConsumed: boolean,
		_LastTapTime: number,
		Trove: Trove.Trove,
	},
	InputActionService
))

const function CreateAction(
	Context: InputContext,
	Name: string,
	KeyCode: Enum.KeyCode,
	GamepadKeyCode: Enum.KeyCode
): InputAction
	const Action = Instance.new("InputAction")
	Action.Name = Name
	Action.Type = Enum.InputActionType.Bool
	Action.Parent = Context

	const KeyboardBinding = Instance.new("InputBinding")
	KeyboardBinding.Name = "Keyboard"
	KeyboardBinding.KeyCode = KeyCode
	KeyboardBinding.Parent = Action

	const GamepadBinding = Instance.new("InputBinding")
	GamepadBinding.Name = "Gamepad"
	GamepadBinding.KeyCode = GamepadKeyCode
	GamepadBinding.Parent = Action

	return Action
end

function InputActionService.new(Parent: Instance): InputActionService
	const self = setmetatable({}, InputActionService)

	self.AscendHeld = false
	self.DescendHeld = false
	self.BoostHeld = false
	self.BrakeHeld = false
	self._LastToggleTime = -math.huge
	self._MobileHoldHeld = false
	self._MobileHoldStartTime = -math.huge
	self._MobileHoldConsumed = false
	self._LastTapTime = -math.huge
	self.Trove = Trove.new()

	self.Toggled = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.BarrelRollTriggered = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.MobileHoldTriggered = self.Trove:Construct(Signal) :: Signal.Signal<()>
	self.MobileDoubleTap = self.Trove:Construct(Signal) :: Signal.Signal<()>

	const FlightContext = self.Trove:Construct(Instance, "InputContext") :: InputContext
	FlightContext.Name = "FlightContext"
	FlightContext.Enabled = true
	FlightContext.Parent = Parent

	const ToggleAction =
		CreateAction(FlightContext, "FlightToggle", Config.Inputs.ToggleKey, Config.Inputs.ToggleGamepadKey)
	const AscendAction =
		CreateAction(FlightContext, "FlightAscend", Config.Inputs.AscendKey, Config.Inputs.AscendGamepadKey)
	const DescendAction =
		CreateAction(FlightContext, "FlightDescend", Config.Inputs.DescendKey, Config.Inputs.DescendGamepadKey)
	const BoostAction =
		CreateAction(FlightContext, "FlightBoost", Config.Inputs.BoostKey, Config.Inputs.BoostGamepadKey)
	const BarrelRollAction = CreateAction(
		FlightContext,
		"FlightBarrelRoll",
		Config.Inputs.BarrelRollKey,
		Config.Inputs.BarrelRollGamepadKey
	)
	const BrakeAction =
		CreateAction(FlightContext, "FlightBrake", Config.Inputs.BrakeKey, Config.Inputs.BrakeGamepadKey)

	const MobileFlightStartAction = Instance.new("InputAction")
	MobileFlightStartAction.Name = "MobileFlightStart"
	MobileFlightStartAction.Type = Enum.InputActionType.Bool
	MobileFlightStartAction.Parent = FlightContext

	if UserInputService.TouchEnabled then
		task.spawn(function()
			const PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
			const TouchGui = PlayerGui:WaitForChild("TouchGui", 10)
			if not TouchGui then
				return
			end

			const JumpButton = TouchGui:FindFirstChild("JumpButton", true)
			if JumpButton and JumpButton:IsA("GuiButton") then
				const TouchBinding = Instance.new("InputBinding")
				TouchBinding.Name = "Touch"
				TouchBinding.UIButton = JumpButton
				TouchBinding.Parent = MobileFlightStartAction
			else
				warn("InputActionService: touchgui found but no jumpbutton inside, mobile flight will not trigger")
			end
		end)

		self.Trove:Connect(UserInputService.TouchTap, function(_Positions: { Vector2 }, GameProcessedEvent: boolean)
			if GameProcessedEvent then
				return
			end

			const Now = os.clock()

			if Now - self._LastTapTime <= Config.Inputs.MobileDoubleTapWindow then
				self._LastTapTime = -math.huge
				self.MobileDoubleTap:Fire()
			else
				self._LastTapTime = Now
				self.BarrelRollTriggered:Fire()
			end
		end)
	end

	self.Trove:Connect(ToggleAction.Pressed, function()
		if os.clock() - self._LastToggleTime < Config.Inputs.ToggleCooldown then
			return
		end

		self._LastToggleTime = os.clock()
		self.Toggled:Fire()
	end)

	self.Trove:Connect(AscendAction.Pressed, function()
		self.AscendHeld = true
	end)

	self.Trove:Connect(AscendAction.Released, function()
		self.AscendHeld = false
	end)

	self.Trove:Connect(DescendAction.Pressed, function()
		self.DescendHeld = true
	end)

	self.Trove:Connect(DescendAction.Released, function()
		self.DescendHeld = false
	end)

	self.Trove:Connect(BarrelRollAction.Pressed, function()
		self.BarrelRollTriggered:Fire()
	end)

	self.Trove:Connect(BrakeAction.Pressed, function()
		self.BrakeHeld = true
	end)

	self.Trove:Connect(BrakeAction.Released, function()
		self.BrakeHeld = false
	end)

	self.Trove:Connect(BoostAction.Pressed, function()
		self.BoostHeld = true
	end)

	self.Trove:Connect(BoostAction.Released, function()
		self.BoostHeld = false
	end)

	self.Trove:Connect(MobileFlightStartAction.Pressed, function()
		self._MobileHoldHeld = true
		self._MobileHoldStartTime = os.clock()
		self._MobileHoldConsumed = false
	end)

	self.Trove:Connect(MobileFlightStartAction.Released, function()
		self._MobileHoldHeld = false
		self._MobileHoldConsumed = false
	end)

	self.Trove:Connect(RunService.Heartbeat, function()
		if not self._MobileHoldHeld or self._MobileHoldConsumed then
			return
		end

		if os.clock() - self._MobileHoldStartTime < Config.Inputs.MobileFlightHoldDuration then
			return
		end

		self._MobileHoldConsumed = true
		self.MobileHoldTriggered:Fire()
	end)

	return self
end

function InputActionService.GetMoveVector(self: InputActionService): Vector3
	if UserInputService:GetFocusedTextBox() then
		return Vector3.zero
	end

	local Keyboard = Vector3.zero

	for Key, Direction in MoveKeys do
		if UserInputService:IsKeyDown(Key) then
			Keyboard += Direction
		end
	end

	if Keyboard.Magnitude > 1e-3 then
		return Keyboard.Unit
	end

	for _, Gamepad in UserInputService:GetConnectedGamepads() do
		for _, State in UserInputService:GetGamepadState(Gamepad) do
			if State.KeyCode ~= Enum.KeyCode.Thumbstick1 then
				continue
			end

			const Stick = Vector2.new(State.Position.X, State.Position.Y)

			if Stick.Magnitude > Config.Inputs.MoveDeadzone then
				return Vector3.new(Stick.X, 0, -Stick.Y)
			end
		end
	end

	const Character = LocalPlayer.Character
	const Humanoid = Character and Character:FindFirstChildWhichIsA("Humanoid")
	const CurrentCamera = workspace.CurrentCamera

	if Humanoid and CurrentCamera and Humanoid.MoveDirection.Magnitude > Config.Inputs.MoveDeadzone then
		const Relative = CurrentCamera.CFrame:VectorToObjectSpace(Humanoid.MoveDirection)
		return Vector3.new(Relative.X, 0, Relative.Z)
	end

	return Vector3.zero
end

function InputActionService.Destroy(self: InputActionService)
	self.Trove:Destroy()
end

return InputActionService
