-- SoundManager: handles all music and SFX playback
-- Respects player volume attributes set in Settings

local SoundManager = {}
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

-- ===== STATE =====
local currentMusic = nil
local musicTween = nil
local sfxFolder = nil
local musicFolder = nil

-- ===== MUSIC TRACKS (asset IDs - will be set up by SoundSystem) =====
SoundManager.Tracks = {
	Lobby = "rbxassetid://15689444712",
	Battle = "rbxassetid://105105608518242",
	Victory = "rbxassetid://15689444712",
	-- v224: Intermission (rbxassetid://132319769870114) removed: the asset is gone from Roblox and nothing ever played it.
}

SoundManager.SFX = {
	Click    = "rbxassetid://87437544236708",
	Roll     = "rbxassetid://78639523732426",
	Whoosh   = "rbxassetid://9126229255",
	Equip    = "rbxassetid://105224765745546",
	Claim    = "rbxassetid://93529351909119",
	Unlock   = "rbxassetid://93529351909119",
	Success  = "rbxassetid://83905358972606",
	Rare     = "rbxassetid://134464238316794",
	Hit      = "rbxassetid://96359585058783",
	KO       = "rbxassetid://79476956608476",
	Beep     = "rbxassetid://7743999789",
	Victory  = "rbxassetid://3454671965",
	Splash   = "rbxassetid://126105529228330",
}

-- ===== INIT =====
function SoundManager:init(player)
	sfxFolder = Instance.new("Folder")
	sfxFolder.Name = "SFX"
	sfxFolder.Parent = player:WaitForChild("PlayerGui", 5) or player

	musicFolder = Instance.new("Folder")
	musicFolder.Name = "Music"
	musicFolder.Parent = sfxFolder.Parent

	-- Create music player
	local music = Instance.new("Sound")
	music.Name = "MusicPlayer"
	music.Looped = true
	music.Volume = player:GetAttribute("MusicVolume") or 1
	music.Parent = musicFolder
	currentMusic = music
end

-- ===== MUSIC CONTROLS =====
function SoundManager:playMusic(trackName, fadeTime)
	if not currentMusic then return end
	fadeTime = fadeTime or 1.5
	local assetId = self.Tracks[trackName]
	if not assetId then return end
	
	if currentMusic.IsPlaying and currentMusic.SoundId == assetId then return end
	
	if currentMusic.IsPlaying then
		-- Fade out current
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
		musicTween:Play()
		musicTween.Completed:Wait()
		currentMusic:Stop()
	end
	
	currentMusic.SoundId = assetId
	currentMusic.Volume = 0
	local player = Players.LocalPlayer
	local targetVol = player:GetAttribute("MusicVolume") or 1
	currentMusic:Play()
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = targetVol})
	musicTween:Play()
end

function SoundManager:stopMusic(fadeTime)
	if not currentMusic or not currentMusic.IsPlaying then return end
	fadeTime = fadeTime or 1
	musicTween = TweenService:Create(currentMusic, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = 0})
	musicTween:Play()
	task.delay(fadeTime, function() currentMusic:Stop() end)
end

function SoundManager:setMusicVolume(v)
	if currentMusic then
		if musicTween then musicTween:Cancel() end
		musicTween = TweenService:Create(currentMusic, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Volume = v})
		musicTween:Play()
	end
end

-- ===== SFX CONTROLS =====
function SoundManager:playSFX(sfxName, volume)
	if not sfxFolder then return end
	local assetId = self.SFX[sfxName]
	if not assetId then return end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.Name = sfxName
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	return sfx
end

function SoundManager:playSFXFromId(assetId, volume)
	if not sfxFolder then return end
	local player = Players.LocalPlayer
	local masterVol = player:GetAttribute("GameVolume") or 1
	local sfx = Instance.new("Sound")
	sfx.SoundId = assetId
	sfx.Volume = (volume or 1) * masterVol
	sfx.Parent = sfxFolder
	sfx:Play()
	sfx.Ended:Connect(function() sfx:Destroy() end)
	return sfx
end

return SoundManager
