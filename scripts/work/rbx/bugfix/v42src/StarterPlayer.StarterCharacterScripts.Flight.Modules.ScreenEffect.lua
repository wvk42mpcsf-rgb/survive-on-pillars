const ReplicatedStorage = game:GetService("ReplicatedStorage")

const ForgeVFX = script.Parent.ForgeVFX

if not ForgeVFX then
	error("ScreenEffect: could not find ForgeVFX in ReplicatedStorage or alongside this module")
end

const Forge = require(ForgeVFX)
const effects = require(ForgeVFX.services.effects)

const ScreenEffect = {}
ScreenEffect.__index = ScreenEffect

function ScreenEffect.init()
	Forge.init()
end

function ScreenEffect.new(Depth: number, Object: Instance)
	const self = setmetatable({}, ScreenEffect)
	self.Depth = Depth
	self.SourceObject = Object
	self._active = false
	self._object = nil :: Instance?
	self._env = nil
	return self
end

function ScreenEffect.emit(Depth: number, Object: Instance)
	const self = ScreenEffect.new(Depth, Object)
	self:Start()
	return self
end

function ScreenEffect:FetchFolder()
	const function CreateFolder()
		const Folder = Instance.new("Folder")
		Folder.Name = "ScreenEffects"
		Folder.Parent = workspace
		return Folder
	end

	self.Folder = workspace:FindFirstChild("ScreenEffects") or CreateFolder()
	return self.Folder
end

function ScreenEffect:Start()
	if self._active then return end
	self._active = true

	self._object = self.SourceObject:Clone()
	self._object.Parent = self:FetchFolder()

	self._env = effects.emit(self.Depth, self._object)
end

function ScreenEffect:Stop()
	if not self._active then return end
	self._active = false

	if self._object and self._object.Parent then
		self._object:Destroy()
		self._object = nil
	end

	if self._env and self._env.Finished and self._env.Finished.cancel then
		self._env.Finished:cancel()
	end

	self._env = nil
end

ScreenEffect.init()

return ScreenEffect