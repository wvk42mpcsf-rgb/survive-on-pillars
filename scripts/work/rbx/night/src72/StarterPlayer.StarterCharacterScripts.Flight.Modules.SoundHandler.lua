--!strict

const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))
const Util = require(script.Parent:WaitForChild("Util"))
const Log = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Log"))
const Trove = require(script.Parent.Parent:WaitForChild("Packages"):WaitForChild("Trove"))

const Logger = Log.new()

const function Warn(Message: string)
	Logger:AtWarning():Log(Message:lower())
end

const SoundHandler = {}
SoundHandler.__index = SoundHandler

export type SoundHandler = typeof(setmetatable(
	{} :: {
		Parent: BasePart,
		Definitions: { [string]: SoundIDs.SoundDefinition },
		Registry: { [string]: Sound },
		Trove: Trove.Trove,
	},
	SoundHandler
))

function SoundHandler.new(Parent: BasePart, Definitions: { [string]: SoundIDs.SoundDefinition }): SoundHandler
	const self = setmetatable({}, SoundHandler)

	self.Parent = Parent
	self.Definitions = Definitions
	self.Registry = {}
	self.Trove = Trove.new()

	for Name, Definition in Definitions do
		if Definition.Id == 0 then
			Warn(`sound "{Name}" has no asset id set, skipped`)
			continue
		end

		const SoundInstance = Util.CreateSound(Parent, Definition.Id, Definition.Volume, Definition.Looped, Definition.MaxDistance)
		SoundInstance.Name = `Flight{Name}`

		self.Registry[Name] = SoundInstance
		self.Trove:Add(SoundInstance)
	end

	return self
end

function SoundHandler.Get(self: SoundHandler, Name: string): Sound?
	return self.Registry[Name]
end

function SoundHandler.Play(self: SoundHandler, Name: string)
	const SoundInstance = self.Registry[Name]
	const Definition = self.Definitions[Name]

	if not SoundInstance or not Definition then
		Warn(`no sound registered under "{Name}"`)
		return
	end

	if not SoundInstance.IsLoaded then
		Warn(`sound "{Name}" is not loaded yet, id {Definition.Id} may be invalid or still downloading`)
	end

	Util.PlaySound(SoundInstance, Definition.PitchVariance)
end

function SoundHandler.Stop(self: SoundHandler, Name: string)
	const SoundInstance = self.Registry[Name]
	if SoundInstance then
		SoundInstance:Stop()
	end
end

function SoundHandler.Destroy(self: SoundHandler)
	self.Trove:Destroy()
	table.clear(self.Registry)
end

return SoundHandler
