--!strict

const Players = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const Packages = script.Parent.Parent:WaitForChild("Packages")

const Config = require(script.Parent:WaitForChild("Config"))
const Trove = require(Packages:WaitForChild("Trove"))
const Trails = require(script.Parent:WaitForChild("Trails"))

const NetModule = ReplicatedStorage:WaitForChild("Net", 10)

if not NetModule then
	error("VFXReplication: ReplicatedStorage.Net is missing")
end

const Net = require(NetModule)

const _FlightAssets = ReplicatedStorage:WaitForChild("FlightAssets")

const FloatTemplate = _FlightAssets
	:WaitForChild("FX")
	:WaitForChild("FloatVFX")
	:WaitForChild("Attachment") :: Attachment

const FlyForwardTemplate = _FlightAssets:WaitForChild("FX"):WaitForChild("FlyForwardVFX") :: BasePart

const LocalPlayer = Players.LocalPlayer

const VFXReplication = {}

const Trail = {}
Trail.__index = Trail

type TrailEntry = {
	Character: Model,
	Trails: Trails.Trails,
}

export type Trail = typeof(setmetatable(
	{} :: {
		Limbs: { string },
		Entries: { [Player]: TrailEntry },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	Trail
))

const TrailSetRemote = "FlightTrailSet"
const TrailBurstRemote = "FlightTrailBurst"

function Trail.new(Limbs: { string }): Trail
	const self = setmetatable({}, Trail)

	self.Limbs = Limbs
	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Add(Net:Connect(TrailBurstRemote, function(Player: Player, Duration: number)
		const Remote = self:_Resolve(Player)
		if Remote then
			Remote:Burst(Duration)
		end
	end))

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function Trail._Observe(self: Trail, Player: Player)
	if Player == LocalPlayer then
		return
	end

	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			const Remote = self:_Resolve(Player)
			if Remote then
				Remote:SetActive(Character:GetAttribute(Config.VFX.TrailStateAttribute) == true)
			end
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.TrailStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function Trail._Resolve(self: Trail, Player: Player): Trails.Trails?
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") or Player == LocalPlayer then
		return nil
	end

	const Character = Player.Character
	if not Character or not Character.Parent then
		return nil
	end

	const Entry = self.Entries[Player]

	if Entry and Entry.Character == Character then
		return Entry.Trails
	end

	if Entry then
		Entry.Trails:Destroy()
	end

	const Built = Trails.new(Character, self.Limbs)
	self.Entries[Player] = { Character = Character, Trails = Built }

	return Built
end

function Trail._Clear(self: Trail, Player: Player)
	const Entry = self.Entries[Player]
	if not Entry then
		return
	end

	self.Entries[Player] = nil
	Entry.Trails:Destroy()
end

function Trail.SendActive(self: Trail, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(TrailSetRemote):FireServer(Enabled)
end

function Trail.SendBurst(self: Trail, Duration: number)
	Net:RemoteEvent(TrailBurstRemote):FireServer(Duration)
end

function Trail.Destroy(self: Trail)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(TrailSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.Trail = Trail

const Float = {}
Float.__index = Float

export type Float = typeof(setmetatable(
	{} :: {
		Entries: { [Player]: Attachment },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	Float
))

const FloatSetRemote = "FlightFloatVFXSet"

function Float.new(): Float
	const self = setmetatable({}, Float)

	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function Float._Observe(self: Float, Player: Player)
	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			self:_Set(Player, Character:GetAttribute(Config.VFX.FloatVFXStateAttribute) == true)
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.FloatVFXStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function Float._Set(self: Float, Player: Player, Enabled: boolean)
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") then
		return
	end

	const Existing = self.Entries[Player]

	if not Enabled then
		if Existing then
			self.Entries[Player] = nil
			Existing:Destroy()
		end
		return
	end

	if Existing and Existing.Parent then
		return
	end

	const Character = Player.Character
	const RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
	if not RootPart or not RootPart:IsA("BasePart") then
		return
	end

	const Clone = FloatTemplate:Clone()
	Clone.Parent = RootPart
	self.Entries[Player] = Clone
end

function Float._Clear(self: Float, Player: Player)
	const Existing = self.Entries[Player]
	if not Existing then
		return
	end

	self.Entries[Player] = nil
	Existing:Destroy()
end

function Float.SendActive(self: Float, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(FloatSetRemote):FireServer(Enabled)
end

function Float.Destroy(self: Float)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(FloatSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.Float = Float

const FlyForward = {}
FlyForward.__index = FlyForward

export type FlyForward = typeof(setmetatable(
	{} :: {
		Entries: { [Player]: BasePart },
		LastSent: boolean,
		Trove: Trove.Trove,
	},
	FlyForward
))

const FlyForwardSetRemote = "FlightForwardVFXSet"

function FlyForward.new(): FlyForward
	const self = setmetatable({}, FlyForward)

	self.Entries = {}
	self.LastSent = false
	self.Trove = Trove.new()

	self.Trove:Connect(Players.PlayerRemoving, function(Player: Player)
		self:_Clear(Player)
	end)

	for _, Player in Players:GetPlayers() do
		self:_Observe(Player)
	end

	self.Trove:Connect(Players.PlayerAdded, function(Player: Player)
		self:_Observe(Player)
	end)

	return self
end

function FlyForward._Observe(self: FlyForward, Player: Player)
	const CharacterTrove = self.Trove:Extend()

	const function Bind(Character: Model)
		CharacterTrove:Clean()

		const function Sync()
			self:_Set(Player, Character:GetAttribute(Config.VFX.FlyForwardVFXStateAttribute) == true)
		end

		Sync()
		CharacterTrove:Connect(Character:GetAttributeChangedSignal(Config.VFX.FlyForwardVFXStateAttribute), Sync)
	end

	if Player.Character then
		Bind(Player.Character)
	end

	self.Trove:Connect(Player.CharacterAdded, Bind)
end

function FlyForward._Set(self: FlyForward, Player: Player, Enabled: boolean)
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") then
		return
	end

	const Existing = self.Entries[Player]

	if not Enabled then
		if Existing then
			self.Entries[Player] = nil
			Existing:Destroy()
		end
		return
	end

	if Existing and Existing.Parent then
		return
	end

	const Character = Player.Character
	const RootPart = Character and Character:FindFirstChild("HumanoidRootPart")
	if not RootPart or not RootPart:IsA("BasePart") then
		return
	end

	const Clone = FlyForwardTemplate:Clone()
	Clone.Anchored = false
	Clone.CanCollide = false
	Clone.CanQuery = false
	Clone.CanTouch = false
	Clone.Massless = true
	Clone.CFrame = RootPart.CFrame * CFrame.new(0, 0, -Config.VFX.FlyForwardVFXDistance)
	Clone.Parent = RootPart

	const Weld = Instance.new("WeldConstraint")
	Weld.Part0 = RootPart
	Weld.Part1 = Clone
	Weld.Parent = Clone

	self.Entries[Player] = Clone
end

function FlyForward._Clear(self: FlyForward, Player: Player)
	const Existing = self.Entries[Player]
	if not Existing then
		return
	end

	self.Entries[Player] = nil
	Existing:Destroy()
end

function FlyForward.SendActive(self: FlyForward, Enabled: boolean)
	if self.LastSent == Enabled then
		return
	end

	self.LastSent = Enabled
	Net:RemoteEvent(FlyForwardSetRemote):FireServer(Enabled)
end

function FlyForward.Destroy(self: FlyForward)
	if self.LastSent then
		self.LastSent = false
		pcall(function()
			Net:RemoteEvent(FlyForwardSetRemote):FireServer(false)
		end)
	end

	for Player in self.Entries do
		self:_Clear(Player)
	end

	self.Trove:Destroy()
end

VFXReplication.FlyForward = FlyForward

return VFXReplication
