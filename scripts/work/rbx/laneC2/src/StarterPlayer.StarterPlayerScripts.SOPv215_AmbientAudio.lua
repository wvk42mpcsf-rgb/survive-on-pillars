-- SOPv215_AmbientAudio (client): quiet looping ocean ambience + occasional distant seagulls. Visual/gameplay untouched.
-- Sounds: 2255466737 "OceanAmbience" (looped), 9112870623 / 9112870701 "Seagulls 1/2 (SFX)" (ProSoundEffects).
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer

-- Kept under this script (not SoundService): the Settings music slider rewrites every looped Sound inside SoundService.
local group = Instance.new("SoundGroup")
group.Name = "SOPAmbience"
group.Parent = script
local function applyGameVolume()
	local v = player:GetAttribute("GameVolume")
	group.Volume = (type(v) == "number") and math.clamp(v, 0, 1) or 1
end
applyGameVolume()
player:GetAttributeChangedSignal("GameVolume"):Connect(applyGameVolume)

local WAVES_VOL = 0.2
local GULL_VOL = 0.6 -- the gull clips are mastered ~20 dB quieter than the ocean loop; this still sits well under the waves

local function muted()
	return player:GetAttribute("AmbienceMuted") == true
end

local waves = Instance.new("Sound")
waves.Name = "OceanWaves"
waves.SoundId = "rbxassetid://2255466737"
waves.Looped = true
waves.Volume = 0
waves.SoundGroup = group
waves.Parent = group
waves:Play()
TweenService:Create(waves, TweenInfo.new(4), { Volume = muted() and 0 or WAVES_VOL }):Play()

player:GetAttributeChangedSignal("AmbienceMuted"):Connect(function()
	TweenService:Create(waves, TweenInfo.new(1), { Volume = muted() and 0 or WAVES_VOL }):Play()
end)

local gullIds = { "rbxassetid://9112870623", "rbxassetid://9112870701" }
local gulls = {}
for i, id in ipairs(gullIds) do
	local s = Instance.new("Sound")
	s.Name = "DistantSeagulls" .. i
	s.SoundId = id
	s.Looped = false
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = group
	gulls[i] = s
end

task.spawn(function()
	local rng = Random.new()
	task.wait(rng:NextNumber(15, 30))
	while true do
		local s = gulls[rng:NextInteger(1, #gulls)]
		if not muted() and s.IsLoaded and s.TimeLength > 12 then
			local dur = rng:NextNumber(6, 10)
			s.TimePosition = rng:NextNumber(0, s.TimeLength - dur - 1)
			s.Volume = 0
			s:Play()
			TweenService:Create(s, TweenInfo.new(1.5), { Volume = GULL_VOL }):Play()
			task.wait(dur - 1.5)
			local t = TweenService:Create(s, TweenInfo.new(1.5), { Volume = 0 })
			t:Play()
			t.Completed:Wait()
			s:Stop()
		end
		task.wait(rng:NextNumber(40, 90))
	end
end)
