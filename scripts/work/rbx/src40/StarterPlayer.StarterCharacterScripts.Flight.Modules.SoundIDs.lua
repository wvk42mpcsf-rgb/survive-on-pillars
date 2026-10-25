--!strict

export type SoundDefinition = {
	Id: number,
	Volume: number,
	PitchVariance: number?,
	MaxDistance: number?,
	Looped: boolean?,
}

export type SoundIDs = { [string]: SoundDefinition }

local SoundIDs: SoundIDs = {
	Wind = { Id = 596046130, Volume = 0.5, Looped = true, MaxDistance = 60 },
	Launch = { Id = 14950556619, Volume = 0.6 },
	Boost = { Id = 14950556619, Volume = 0.7 },
	Land = { Id = 14950556619, Volume = 0.45, PitchVariance = 0.06 },
}

return SoundIDs
