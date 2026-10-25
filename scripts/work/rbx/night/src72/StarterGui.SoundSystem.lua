-- SoundSystem: music & SFX driven by round state and settings
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundManager = require(ReplicatedStorage:WaitForChild("SoundManager", 5))

local player = Players.LocalPlayer
SoundManager:init(player)

-- === MUSIC BY ROUND STATE ===
local roundEvent = ReplicatedStorage:WaitForChild("RoundUIEvent", 5)
if roundEvent then
	roundEvent.OnClientEvent:Connect(function(eventType, data)
		if eventType == "Intermission" or eventType == "ResetToLobby" then
			SoundManager:playMusic("Lobby", 2)
		elseif eventType == "RoundBanner" or eventType == "RoundStart" or eventType == "TimerUpdate" or eventType == "SuddenDeath" then
			SoundManager:playMusic("Battle", 1.5)
		elseif eventType == "Victory" then
			SoundManager:playMusic("Victory", 1)
		end
	end)
end

-- Start lobby music
SoundManager:playMusic("Lobby", 1)

-- === VOLUME CHANGE HOOKS ===
player:GetAttributeChangedSignal("MusicVolume"):Connect(function()
	local v = player:GetAttribute("MusicVolume") or 1
	SoundManager:setMusicVolume(v)
end)

-- === UI CLICK SOUNDS (light tap) ===
local function attachClickSound(guiObj)
	if guiObj:IsA("GuiButton") then
		guiObj.MouseButton1Click:Connect(function()
			SoundManager:playSFX("Click", 0.4)
		end)
	end
end

local playerGui = player:WaitForChild("PlayerGui", 5)
if playerGui then
	playerGui.DescendantAdded:Connect(attachClickSound)
	for _, d in ipairs(playerGui:GetDescendants()) do
		attachClickSound(d)
	end
end

-- === PRELOAD SFX ASSETS (click, roll, etc.) ===
-- Use a table of preloaded sounds to avoid lag on first play
local sfxPreload = {}
local function preload(id, name)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0
	s.Parent = SoundManager:init(player) and nil -- won't work; just store
	-- Instead store in a folder
	if not sfxPreload[name] then
		s.Parent = playerGui or player
		sfxPreload[name] = s
	end
end

-- Preload common sounds (use roblox asset IDs later, placeholder)
-- preload("rbxassetid://", "Click")
