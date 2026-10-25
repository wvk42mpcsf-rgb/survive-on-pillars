--!strict

const ContentProvider = game:GetService("ContentProvider")

const AnimationIDs = require(script.Parent:WaitForChild("AnimationIDs"))
const SoundIDs = require(script.Parent:WaitForChild("SoundIDs"))

const Flight = script.Parent.Parent

const Preload = {}

function Preload.Run()
	local PreloadList: { Instance } = {}
	local TempInstances: { Instance } = {}

	for _, Id in AnimationIDs do
		if Id == 0 then
			continue -- nothing assigned for this slot; don't preload id 0
		end

		const AnimationInstance = Instance.new("Animation")
		AnimationInstance.AnimationId = `rbxassetid://{Id}`
		table.insert(PreloadList, AnimationInstance)
		table.insert(TempInstances, AnimationInstance)
	end

	for _, Definition in SoundIDs do
		if Definition.Id == 0 then
			continue
		end

		const SoundInstance = Instance.new("Sound")
		SoundInstance.SoundId = `rbxassetid://{Definition.Id}`
		table.insert(PreloadList, SoundInstance)
		table.insert(TempInstances, SoundInstance)
	end

	const FX = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):FindFirstChild("FX")
	if FX then
		for _, Descendant in FX:GetDescendants() do
			table.insert(PreloadList, Descendant)
		end
	end

	const Screens = game:GetService("ReplicatedStorage"):WaitForChild("FlightAssets"):FindFirstChild("Screens")
	if Screens then
		for _, Descendant in Screens:GetDescendants() do
			table.insert(PreloadList, Descendant)
		end
	end

	const Success, Result = pcall(function()
		ContentProvider:PreloadAsync(PreloadList)
	end)

	for _, TempInstance in TempInstances do
		TempInstance:Destroy()
	end

	if not Success then
		warn(`Preload: PreloadAsync failed: {Result}`)
	end
end

return Preload
