--!strict

const Players = game:GetService("Players")
const ReplicatedStorage = game:GetService("ReplicatedStorage")

const Flight = script.Parent.Parent
const Modules = Flight:WaitForChild("Modules")

const Config = require(Modules:WaitForChild("Config"))
const Net = require(ReplicatedStorage:WaitForChild("Net"))

const Character = script:FindFirstAncestorWhichIsA("Model")

if not Character then
	return
end

const Owner = Players:GetPlayerFromCharacter(Character)

if not Owner then
	return
end

const SetRemote = "FlightTrailSet"
const BurstRemote = "FlightTrailBurst"
const FloatVFXSetRemote = "FlightFloatVFXSet"
const ForwardVFXSetRemote = "FlightForwardVFXSet"

local IsActive = false
local IsFloatVFXActive = false
local IsForwardVFXActive = false

const function CreateRateLimiter(): () -> boolean
	local EventCount = 0
	local WindowStart = os.clock()

	return function(): boolean
		const Now = os.clock()

		if Now - WindowStart >= 1 then
			WindowStart = Now
			EventCount = 1
			return true
		end

		EventCount += 1

		return EventCount <= Config.VFX.TrailMaxEventsPerSecond
	end
end

const TrailRateLimit = CreateRateLimiter()
const BurstRateLimit = CreateRateLimiter()
const FloatRateLimit = CreateRateLimiter()
const ForwardRateLimit = CreateRateLimiter()

Character:SetAttribute(Config.VFX.TrailStateAttribute, false)
Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, false)
Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, false)

Net:Connect(SetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not TrailRateLimit() then
		return
	end

	if IsActive == Enabled then
		return
	end

	IsActive = Enabled
	Character:SetAttribute(Config.VFX.TrailStateAttribute, Enabled)
end)

Net:Connect(FloatVFXSetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not FloatRateLimit() then
		return
	end

	if IsFloatVFXActive == Enabled then
		return
	end

	IsFloatVFXActive = Enabled
	Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, Enabled)
end)

Net:Connect(ForwardVFXSetRemote, function(Player: Player, Enabled: any)
	if Player ~= Owner then
		return
	end

	if typeof(Enabled) ~= "boolean" or not ForwardRateLimit() then
		return
	end

	if IsForwardVFXActive == Enabled then
		return
	end

	IsForwardVFXActive = Enabled
	Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, Enabled)
end)

Net:Connect(BurstRemote, function(Player: Player, Duration: any)
	if Player ~= Owner then
		return
	end

	if typeof(Duration) ~= "number" or Duration ~= Duration then
		return
	end

	if Duration <= 0 or Duration > Config.VFX.TrailMaxBurstDuration then
		return
	end

	if not BurstRateLimit() then
		return
	end

	Net:RemoteEvent(BurstRemote):FireAllClients(Owner, Duration)
end)

const Humanoid = Character:FindFirstChildWhichIsA("Humanoid")

if Humanoid then
	Humanoid.Died:Once(function()
		if IsActive then
			IsActive = false
			Character:SetAttribute(Config.VFX.TrailStateAttribute, false)
		end

		if IsFloatVFXActive then
			IsFloatVFXActive = false
			Character:SetAttribute(Config.VFX.FloatVFXStateAttribute, false)
		end

		if IsForwardVFXActive then
			IsForwardVFXActive = false
			Character:SetAttribute(Config.VFX.FlyForwardVFXStateAttribute, false)
		end
	end)
end
