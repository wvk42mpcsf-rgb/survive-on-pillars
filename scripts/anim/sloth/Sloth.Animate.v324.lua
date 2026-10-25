-- humanoidAnimatePlayEmote.lua

local Figure = script.Parent
local Torso = Figure:WaitForChild("Torso")
local RightShoulder = Torso:WaitForChild("Right Shoulder")
local LeftShoulder = Torso:WaitForChild("Left Shoulder")
local RightHip = Torso:WaitForChild("Right Hip")
local LeftHip = Torso:WaitForChild("Left Hip")
local Neck = Torso:WaitForChild("Neck")
local Humanoid = Figure:WaitForChild("Humanoid")
local pose = "Standing"
local sopMoveAnim = "walk" -- SOP v322: "walk" or "run" (see onRunning)
local sopSleeping = false -- SOP v322: true while Sloth's Hibernate anim plays
local sopWakeTrack = nil -- SOP v323: the groggy wake-up track while it plays (cut short as soon as he moves or jumps)
local sopPlayer = game:GetService("Players"):GetPlayerFromCharacter(Figure) -- SOP v324
local sopAirSince = 0 -- SOP v324: when the current free fall started (a short step-off never shows the fall pose)
local sopLastSpeed = 0 -- SOP v324: last Humanoid.Running speed (move() re-picks walk/run with it)

local FFlagUserAnimateRemoveEmoteChatHook
do
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled("UserAnimateRemoveEmoteChatHook")
	end)
	FFlagUserAnimateRemoveEmoteChatHook = success and result
end

local EMOTE_TRANSITION_TIME = 0.1

local function getRigScale()
	return Figure:GetScale()
end

local currentAnim = ""
local currentAnimInstance = nil
local currentAnimTrack = nil
local currentAnimKeyframeHandler = nil
local currentAnimSpeed = 1.0
local animTable = {}
local animNames = { 
	-- SOP v322: the Sloth's own lazy animations (uploaded by the game owner). The rig has no idle/walk/run/jump/fall config
	-- objects any more, so these defaults are what plays. idle: the dozing idle, now and then (1 in 5 loops) the big lazy yawn.
	idle = 	{	
				{ id = "rbxassetid://83767823334500", weight = 4 },
				{ id = "rbxassetid://134295316681303", weight = 1 }
			},
	walk = 	{ 	
				{ id = "rbxassetid://102256921274431", weight = 10 } 
			}, 
	run = 	{
				{ id = "rbxassetid://86541816915146", weight = 10 } 
			}, 
	walktool = { -- SOP v324: same walk/run with calm arms while an item is held (an item's own hold anim owns the arms)
				{ id = "rbxassetid://124882704968546", weight = 10 } 
			}, 
	runtool = {
				{ id = "rbxassetid://128673192356218", weight = 10 } 
			}, 
	jump = 	{
				{ id = "rbxassetid://72184833406885", weight = 10 } 
			}, 
	fall = 	{
				{ id = "rbxassetid://71355321891001", weight = 10 } 
			}, 
	climb = {
				{ id = "http://www.roblox.com/asset/?id=180436334", weight = 10 } 
			}, 
	sit = 	{
				{ id = "http://www.roblox.com/asset/?id=178130996", weight = 10 } 
			},	
	toolnone = {
				{ id = "http://www.roblox.com/asset/?id=182393478", weight = 10 } 
			},
	toolslash = {
				{ id = "http://www.roblox.com/asset/?id=129967390", weight = 10 } 
--				{ id = "slash.xml", weight = 10 } 
			},
	toollunge = {
				{ id = "http://www.roblox.com/asset/?id=129967478", weight = 10 } 
			},
	wave = {
				{ id = "http://www.roblox.com/asset/?id=128777973", weight = 10 } 
			},
	point = {
				{ id = "http://www.roblox.com/asset/?id=128853357", weight = 10 } 
			},
	dance1 = {
				{ id = "http://www.roblox.com/asset/?id=182435998", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491037", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491065", weight = 10 } 
			},
	dance2 = {
				{ id = "http://www.roblox.com/asset/?id=182436842", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491248", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491277", weight = 10 } 
			},
	dance3 = {
				{ id = "http://www.roblox.com/asset/?id=182436935", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491368", weight = 10 }, 
				{ id = "http://www.roblox.com/asset/?id=182491423", weight = 10 } 
			},
	laugh = {
				{ id = "http://www.roblox.com/asset/?id=129423131", weight = 10 } 
			},
	cheer = {
				{ id = "http://www.roblox.com/asset/?id=129423030", weight = 10 } 
			},
}
local dances = {"dance1", "dance2", "dance3"}

-- Existance in this list signifies that it is an emote, the value indicates if it is a looping emote
local emoteNames = { wave = false, point = false, dance1 = true, dance2 = true, dance3 = true, laugh = false, cheer = false}

function configureAnimationSet(name, fileList)
	if (animTable[name] ~= nil) then
		for _, connection in pairs(animTable[name].connections) do
			connection:disconnect()
		end
	end
	animTable[name] = {}
	animTable[name].count = 0
	animTable[name].totalWeight = 0	
	animTable[name].connections = {}

	-- check for config values
	local config = script:FindFirstChild(name)
	if (config ~= nil) then
--		print("Loading anims " .. name)
		table.insert(animTable[name].connections, config.ChildAdded:connect(function(child) configureAnimationSet(name, fileList) end))
		table.insert(animTable[name].connections, config.ChildRemoved:connect(function(child) configureAnimationSet(name, fileList) end))
		local idx = 1
		for _, childPart in pairs(config:GetChildren()) do
			if (childPart:IsA("Animation")) then
				table.insert(animTable[name].connections, childPart.Changed:connect(function(property) configureAnimationSet(name, fileList) end))
				animTable[name][idx] = {}
				animTable[name][idx].anim = childPart
				local weightObject = childPart:FindFirstChild("Weight")
				if (weightObject == nil) then
					animTable[name][idx].weight = 1
				else
					animTable[name][idx].weight = weightObject.Value
				end
				animTable[name].count = animTable[name].count + 1
				animTable[name].totalWeight = animTable[name].totalWeight + animTable[name][idx].weight
	--			print(name .. " [" .. idx .. "] " .. animTable[name][idx].anim.AnimationId .. " (" .. animTable[name][idx].weight .. ")")
				idx = idx + 1
			end
		end
	end

	-- fallback to defaults
	if (animTable[name].count <= 0) then
		for idx, anim in pairs(fileList) do
			animTable[name][idx] = {}
			animTable[name][idx].anim = Instance.new("Animation")
			animTable[name][idx].anim.Name = name
			animTable[name][idx].anim.AnimationId = anim.id
			animTable[name][idx].weight = anim.weight
			animTable[name].count = animTable[name].count + 1
			animTable[name].totalWeight = animTable[name].totalWeight + anim.weight
--			print(name .. " [" .. idx .. "] " .. anim.id .. " (" .. anim.weight .. ")")
		end
	end
end

-- Setup animation objects
function scriptChildModified(child)
	local fileList = animNames[child.Name]
	if (fileList ~= nil) then
		configureAnimationSet(child.Name, fileList)
	end	
end

script.ChildAdded:connect(scriptChildModified)
script.ChildRemoved:connect(scriptChildModified)

-- Clear any existing animation tracks
-- Fixes issue with characters that are moved in and out of the Workspace accumulating tracks
local animator = if Humanoid then Humanoid:FindFirstChildOfClass("Animator") else nil
if animator then
	local animTracks = animator:GetPlayingAnimationTracks()
	for i,track in ipairs(animTracks) do
		track:Stop(0)
		track:Destroy()
	end
end


for name, fileList in pairs(animNames) do 
	configureAnimationSet(name, fileList)
end	

-- ANIMATION

-- declarations
local toolAnim = "None"
local toolAnimTime = 0

local jumpAnimTime = 0
local jumpAnimDuration = 0.3

local toolTransitionTime = 0.1
local fallTransitionTime = 0.3
local jumpMaxLimbVelocity = 0.75

-- functions

function stopAllAnimations()
	local oldAnim = currentAnim

	-- return to idle if finishing an emote
	if (emoteNames[oldAnim] ~= nil and emoteNames[oldAnim] == false) then
		oldAnim = "idle"
	end

	currentAnim = ""
	currentAnimInstance = nil
	if (currentAnimKeyframeHandler ~= nil) then
		currentAnimKeyframeHandler:disconnect()
	end

	if (currentAnimTrack ~= nil) then
		currentAnimTrack:Stop()
		currentAnimTrack:Destroy()
		currentAnimTrack = nil
	end
	return oldAnim
end

function setAnimationSpeed(speed)
	if speed ~= currentAnimSpeed then
		currentAnimSpeed = speed
		currentAnimTrack:AdjustSpeed(currentAnimSpeed)
	end
end

function keyFrameReachedFunc(frameName)
	if (frameName == "End") then

		local repeatAnim = currentAnim
		-- return to idle if finishing an emote
		if (emoteNames[repeatAnim] ~= nil and emoteNames[repeatAnim] == false) then
			repeatAnim = "idle"
		end
		
		local animSpeed = currentAnimSpeed
		playAnimation(repeatAnim, 0.0, Humanoid)
		setAnimationSpeed(animSpeed)
	end
end

-- Preload animations
function playAnimation(animName, transitionTime, humanoid) 
		
	local roll = math.random(1, animTable[animName].totalWeight) 
	local origRoll = roll
	local idx = 1
	while (roll > animTable[animName][idx].weight) do
		roll = roll - animTable[animName][idx].weight
		idx = idx + 1
	end
--		print(animName .. " " .. idx .. " [" .. origRoll .. "]")
	local anim = animTable[animName][idx].anim

	-- switch animation		
	if (anim ~= currentAnimInstance) then
		
		if (currentAnimTrack ~= nil) then
			currentAnimTrack:Stop(transitionTime)
			currentAnimTrack:Destroy()
		end

		currentAnimSpeed = 1.0
	
		-- load it to the humanoid; get AnimationTrack
		currentAnimTrack = humanoid:LoadAnimation(anim)
		currentAnimTrack.Priority = Enum.AnimationPriority.Core
		 
		-- play the animation
		currentAnimTrack:Play(transitionTime)
		currentAnim = animName
		currentAnimInstance = anim

		-- set up keyframe name triggers
		if (currentAnimKeyframeHandler ~= nil) then
			currentAnimKeyframeHandler:disconnect()
		end
		currentAnimKeyframeHandler = currentAnimTrack.KeyframeReached:connect(keyFrameReachedFunc)
		
	end

end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------

local toolAnimName = ""
local toolAnimTrack = nil
local toolAnimInstance = nil
local currentToolAnimKeyframeHandler = nil

function toolKeyFrameReachedFunc(frameName)
	if (frameName == "End") then
--		print("Keyframe : ".. frameName)	
		playToolAnimation(toolAnimName, 0.0, Humanoid)
	end
end


function playToolAnimation(animName, transitionTime, humanoid, priority)	 
		
		local roll = math.random(1, animTable[animName].totalWeight) 
		local origRoll = roll
		local idx = 1
		while (roll > animTable[animName][idx].weight) do
			roll = roll - animTable[animName][idx].weight
			idx = idx + 1
		end
--		print(animName .. " * " .. idx .. " [" .. origRoll .. "]")
		local anim = animTable[animName][idx].anim

		if (toolAnimInstance ~= anim) then
			
			if (toolAnimTrack ~= nil) then
				toolAnimTrack:Stop()
				toolAnimTrack:Destroy()
				transitionTime = 0
			end
					
			-- load it to the humanoid; get AnimationTrack
			toolAnimTrack = humanoid:LoadAnimation(anim)
			if priority then
				toolAnimTrack.Priority = priority
			end
			 
			-- play the animation
			toolAnimTrack:Play(transitionTime)
			toolAnimName = animName
			toolAnimInstance = anim

			currentToolAnimKeyframeHandler = toolAnimTrack.KeyframeReached:connect(toolKeyFrameReachedFunc)
		end
end

function stopToolAnimations()
	local oldAnim = toolAnimName

	if (currentToolAnimKeyframeHandler ~= nil) then
		currentToolAnimKeyframeHandler:disconnect()
	end

	toolAnimName = ""
	toolAnimInstance = nil
	if (toolAnimTrack ~= nil) then
		toolAnimTrack:Stop()
		toolAnimTrack:Destroy()
		toolAnimTrack = nil
	end


	return oldAnim
end

-------------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------------


-- SOP v322 (Sloth custom animations, looks only): sprinting plays the lazy "run", normal movement plays the lazy "walk".
-- SOP v323: walk 12 / sprint 16.5 (12 x 22/16).
-- SOP v324 (Nguyen's phone playtest, Oct 18: "the sprinting running animation doesn't activate"): the run used to switch on only
-- above 14.7 studs/s of real movement, and a phone thumbstick that isn't pushed all the way gives less than the full 16.5, so it
-- stayed on the walk. Now the run follows the sprint itself (the player's "Sprinting" attribute, set by SprintServer) whenever he
-- is actually moving; the old speed rule stays as a fallback (speed boosts). New whole-body walk/run, natural at 12 / 16.5.
local SOP_RUN_ON, SOP_RUN_OFF = 14.7, 13.7
local function sopIsSprinting()
	return sopPlayer ~= nil and sopPlayer:GetAttribute("Sprinting") == true
end
local function sopPickMove(speed)
	local sprint = sopIsSprinting()
	if sopMoveAnim == "run" then
		if speed < 2.5 or (not sprint and speed < SOP_RUN_OFF) then sopMoveAnim = "walk" end
	elseif (sprint and speed > 3) or speed > SOP_RUN_ON then
		sopMoveAnim = "run"
	end
	local name = sopMoveAnim
	if getTool and getTool() then name = name .. "tool" end
	return name
end
local function sopMoveSpeed(speed)
	if sopMoveAnim == "run" then
		return math.clamp(speed / 16.5, 0.55, 1.5) -- 1.0x at 16.5 (the run's natural pace)
	end
	return math.clamp(speed / 12, 0.45, 1.5) -- 1.0x at 12 (the walk's natural pace)
end
function onRunning(speed)
	speed /= getRigScale()
	sopLastSpeed = speed

	if speed > 0.01 then
		if sopWakeTrack and speed > 1 then -- SOP v323/v324: moving right after Hibernate blends out of the get-up (was a 0.25 s pop)
			local w = sopWakeTrack
			sopWakeTrack = nil
			pcall(function() w:Stop(0.45) end)
		end
		playAnimation(sopPickMove(speed), 0.2, Humanoid)
		setAnimationSpeed(sopMoveSpeed(speed))
		pose = "Running"
	else
		if emoteNames[currentAnim] == nil then
			playAnimation("idle", 0.3, Humanoid) -- SOP v322: slower settle into the lazy idle (was 0.1)
			pose = "Standing"
		end
	end
end

function onDied()
	pose = "Dead"
end

function onJumping()
	sopAirSince = os.clock()
	if sopWakeTrack then local w = sopWakeTrack sopWakeTrack = nil pcall(function() w:Stop(0.2) end) end -- SOP v323
	playAnimation("jump", 0.15, Humanoid) -- SOP v322: was 0.1
	jumpAnimTime = jumpAnimDuration
	pose = "Jumping"
end

function onClimbing(speed)
	speed /= getRigScale()
	
	playAnimation("climb", 0.1, Humanoid)
	setAnimationSpeed(speed / 12.0)
	pose = "Climbing"
end

function onGettingUp()
	pose = "GettingUp"
end

function onFreeFall(active)
	-- SOP v324 (Nguyen: "when I walk off the side ... it's bugged"): stepping off a ledge used to start the fall pose at once with a
	-- 0.3 s blend, so a short drop only ever showed half of it (legs splayed out sideways), then snapped back on landing. Now the
	-- fall pose waits 0.2 s (short step-offs keep walking), the new fall keeps the legs together, and a landing after a real drop
	-- plays a short squash (see sopLanded).
	if active == false then return end
	if pose ~= "FreeFall" then sopAirSince = os.clock() end
	pose = "FreeFall"
end

function onFallingDown()
	pose = "FallingDown"
end

function onSeated()
	pose = "Seated"
end

function onPlatformStanding()
	pose = "PlatformStanding"
end

function onSwimming(speed)
	if speed > 0 then
		pose = "Running"
	else
		pose = "Standing"
	end
end

function getTool()	
	for _, kid in ipairs(Figure:GetChildren()) do
		if kid.className == "Tool" then return kid end
	end
	return nil
end

function getToolAnim(tool)
	for _, c in ipairs(tool:GetChildren()) do
		if c.Name == "toolanim" and c.className == "StringValue" then
			return c
		end
	end
	return nil
end

function animateTool()
	
	if (toolAnim == "None") then
		playToolAnimation("toolnone", toolTransitionTime, Humanoid, Enum.AnimationPriority.Idle)
		return
	end

	if (toolAnim == "Slash") then
		playToolAnimation("toolslash", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end

	if (toolAnim == "Lunge") then
		playToolAnimation("toollunge", 0, Humanoid, Enum.AnimationPriority.Action)
		return
	end
end

function moveSit()
	RightShoulder.MaxVelocity = 0.15
	LeftShoulder.MaxVelocity = 0.15
	RightShoulder:SetDesiredAngle(3.14 /2)
	LeftShoulder:SetDesiredAngle(-3.14 /2)
	RightHip:SetDesiredAngle(3.14 /2)
	LeftHip:SetDesiredAngle(-3.14 /2)
end

local lastTick = 0
-- SOP v324 (bug list #14: "turning in place is stiff"): turning on the spot (aiming, shift-lock, camera-locked turns) shuffles his
-- feet with a slow walk instead of spinning him like a statue; back to the idle once the turn stops.
local sopLastYaw, sopTurnUntil = nil, 0
local function sopTurnCheck(time, deltaTime)
	local hrp = Figure:FindFirstChild("HumanoidRootPart")
	if not hrp or deltaTime <= 0 then return end
	local lv = hrp.CFrame.LookVector
	local yaw = math.atan2(-lv.X, -lv.Z)
	if sopLastYaw then
		local d = (yaw - sopLastYaw + math.pi) % (2 * math.pi) - math.pi
		if math.abs(d) / deltaTime > 2.2 then sopTurnUntil = time + 0.3 end
	end
	sopLastYaw = yaw
	if pose ~= "Standing" or sopSleeping or sopWakeTrack ~= nil or emoteNames[currentAnim] ~= nil then return end
	if time < sopTurnUntil then
		local nm = (getTool() and "walktool" or "walk")
		if currentAnim ~= nm then playAnimation(nm, 0.15, Humanoid) setAnimationSpeed(0.6) end
	elseif currentAnim == "walk" or currentAnim == "walktool" then
		playAnimation("idle", 0.3, Humanoid)
	end
end

function move(time)
	local amplitude = 1
	local frequency = 1
  	local deltaTime = time - lastTick
  	lastTick = time

	local climbFudge = 0
	local setAngles = false

  	if (jumpAnimTime > 0) then
  		jumpAnimTime = jumpAnimTime - deltaTime
  	end
	pcall(sopTurnCheck, time, deltaTime) -- SOP v324

	if (pose == "FreeFall" and jumpAnimTime <= 0) then
		if os.clock() - sopAirSince > 0.2 or currentAnim == "fall" or currentAnim == "jump" then
			playAnimation("fall", if currentAnim == "jump" then fallTransitionTime else 0.25, Humanoid)
		end
	elseif (pose == "Seated") then
		playAnimation("sit", 0.5, Humanoid)
		return
	elseif (pose == "Running") then
		local nm = sopPickMove(sopLastSpeed) -- SOP v324: re-picks walk/run (sprint can start without a speed change) and the item variant
		if nm ~= currentAnim then
			playAnimation(nm, 0.2, Humanoid)
			setAnimationSpeed(sopMoveSpeed(sopLastSpeed))
		end
	elseif (pose == "Dead" or pose == "GettingUp" or pose == "FallingDown" or pose == "Seated" or pose == "PlatformStanding") then
--		print("Wha " .. pose)
		stopAllAnimations()
		amplitude = if sopSleeping then 0 else 0.1 -- SOP v322: no limb wobble while Hibernate's sleep anim plays
		frequency = 1
		setAngles = true
	end

	if (setAngles) then
		local desiredAngle = amplitude * math.sin(time * frequency)

		RightShoulder:SetDesiredAngle(desiredAngle + climbFudge)
		LeftShoulder:SetDesiredAngle(desiredAngle - climbFudge)
		RightHip:SetDesiredAngle(-desiredAngle)
		LeftHip:SetDesiredAngle(-desiredAngle)
	end

	-- Tool Animation handling
	local tool = getTool()
	if tool and tool:FindFirstChild("Handle") then
	
		local animStringValueObject = getToolAnim(tool)

		if animStringValueObject then
			toolAnim = animStringValueObject.Value
			-- message recieved, delete StringValue
			animStringValueObject.Parent = nil
			toolAnimTime = time + .3
		end

		if time > toolAnimTime then
			toolAnimTime = 0
			toolAnim = "None"
		end

		animateTool()		
	else
		stopToolAnimations()
		toolAnim = "None"
		toolAnimInstance = nil
		toolAnimTime = 0
	end
end

-- connect events
Humanoid.Died:connect(onDied)
Humanoid.Running:connect(onRunning)
Humanoid.Jumping:connect(onJumping)
Humanoid.Climbing:connect(onClimbing)
Humanoid.GettingUp:connect(onGettingUp)
Humanoid.FreeFalling:connect(onFreeFall)
Humanoid.FallingDown:connect(onFallingDown)
Humanoid.Seated:connect(onSeated)
Humanoid.PlatformStanding:connect(onPlatformStanding)
Humanoid.Swimming:connect(onSwimming)

if not FFlagUserAnimateRemoveEmoteChatHook then
	---- setup emote chat hook
	game:GetService("Players").LocalPlayer.Chatted:connect(function(msg)
		local emote = ""
		if msg == "/e dance" then
			emote = dances[math.random(1, #dances)]
		elseif (string.sub(msg, 1, 3) == "/e ") then
			emote = string.sub(msg, 4)
		elseif (string.sub(msg, 1, 7) == "/emote ") then
			emote = string.sub(msg, 8)
		end
		
		if (pose == "Standing" and emoteNames[emote] ~= nil) then
			playAnimation(emote, 0.1, Humanoid)
		end
	end)
end

-- emote bindable hook
script:WaitForChild("PlayEmote").OnInvoke = function(emote)
	-- Only play emotes when idling
	if pose ~= "Standing" then
		return
	end
	if emoteNames[emote] ~= nil then
		-- Default emotes
		playAnimation(emote, EMOTE_TRANSITION_TIME, Humanoid)

		return true, currentAnimTrack
	end

	-- Return false to indicate that the emote could not be played
	return false
end
-- SOP v322: Sloth's blessing Hibernate (KitAbilityHandler sets the player's SlothImmune attribute for its 6 s):
-- big yawn, flop back onto the pillow, sleep (breathing loop), groggy sit-up when it ends. Looks only; it reads the attribute, never sets anything.
do
	local plr = game:GetService("Players"):GetPlayerFromCharacter(Figure)
	-- SOP v324 (Nguyen: "I want him to lay fully down like actual sleeping"): new lie-flat set, and they play at Action4 now. Holding an
	-- item, its hold anim (Action priority, some key the torso + head) used to BLEND 50/50 with these, so he only reclined ~45 deg.
	local IDS = { Hibernate = "rbxassetid://104550811992446", Sleep = "rbxassetid://70912145995293", Wake = "rbxassetid://140586036384467" }
	local HIB_LEN, WAKE_LEN = 1.8, 1.2
	local tracks = {}
	local function track(k)
		if not tracks[k] then
			local a = Instance.new("Animation")
			a.AnimationId = IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then
				t.Priority = Enum.AnimationPriority.Action4
				tracks[k] = t
			end
		end
		return tracks[k]
	end
	local serial = 0
	local function onSloth()
		local on = plr ~= nil and plr:GetAttribute("SlothImmune") == true
		if on and not sopSleeping then
			sopSleeping = true
			serial += 1
			local my = serial
			local w = tracks.Wake
			if w then w:Stop(0.1) end
			sopWakeTrack = nil
			local h, sl = track("Hibernate"), track("Sleep")
			if h then
				h.Looped = false
				h:Play(0.15)
				-- SOP v324: hand over to the sleep loop when the flop has really reached its end (it waits for the track's own clock, so a
				-- slow first load can't freeze him half way down), at most 4 s
				task.spawn(function()
					local t0 = os.clock()
					while sopSleeping and serial == my and os.clock() - t0 < 4 do
						if h.Length > 0 and (h.TimePosition >= h.Length - 0.1 or (not h.IsPlaying and os.clock() - t0 > 0.5)) then break end
						task.wait()
					end
					if sopSleeping and serial == my then
						pcall(function() h:AdjustSpeed(0) end) -- hold the lying pose while the sleep loop fades in over it
						if sl then sl.Looped = true sl:Play(0.3) end
						task.delay(0.45, function() if serial == my then h:Stop(0.25) end end)
					end
				end)
			elseif sl then
				sl.Looped = true
				sl:Play(0.3)
			end
		elseif not on and sopSleeping then
			sopSleeping = false
			serial += 1
			if Humanoid.Health <= 0 or pose == "Dead" or Figure.Parent == nil then
				for _, t in tracks do t:Stop(0.1) end
				return
			end
			local my = serial
			for _, k in { "Hibernate", "Sleep" } do
				local t = tracks[k]
				if t then t:Stop(0.2) end
			end
			for _, m in { RightShoulder, LeftShoulder, RightHip, LeftHip } do m:SetDesiredAngle(0) end
			local w = track("Wake")
			if w then
				w.Looped = false
				w:Play(0.15)
				sopWakeTrack = w
				task.delay(WAKE_LEN - 0.25, function() if serial == my then w:Stop(0.3) if sopWakeTrack == w then sopWakeTrack = nil end end end)
			end
		end
	end
	if plr then
		local conn = plr:GetAttributeChangedSignal("SlothImmune"):Connect(onSloth)
		local function cleanup()
			sopSleeping = false
			sopWakeTrack = nil
			serial += 1
			if conn then conn:Disconnect() conn = nil end
			for _, t in tracks do pcall(function() t:Stop(0.1) end) end
		end
		Humanoid.Died:Connect(cleanup)
		Figure.AncestryChanged:Connect(function(_, parent) if parent == nil then cleanup() end end)
		task.defer(onSloth)
	end
end

-- SOP v324: landing squash after a real drop (upper body only, Movement priority, so the legs keep walking)
do
	local landAnim = Instance.new("Animation")
	landAnim.AnimationId = "rbxassetid://110173450969990"
	local landTrack = nil
	Humanoid.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Landed and not sopSleeping and os.clock() - sopAirSince > 0.35 then
			if not landTrack then
				local ok, t = pcall(function() return Humanoid:LoadAnimation(landAnim) end)
				if ok and t then t.Priority = Enum.AnimationPriority.Movement t.Looped = false landTrack = t end
			end
			if landTrack then
				landTrack:Play(0.05)
				task.delay(0.33, function() pcall(function() landTrack:Stop(0.17) end) end)
			end
		end
	end)
end

-- SOP v324 (Nguyen: "the legs move weirdly but my head stays in place"): some items' hold anims (bows, sling, spear, sword, box) key
-- the torso and head at rest at Action priority, which froze his body and head while the legs walked. While one of those plays,
-- a body-only copy of the current walk/run/idle (torso + head, authored at 2x) plays at the same priority and blends 50/50 with
-- it, which gives back the normal body motion. Items that only hold with the arms are left alone.
do
	local FREEZERS = {
		["rbxassetid://123584864271717"] = true, -- LBowIdle
		["rbxassetid://77104442528547"] = true,  -- LSlingIdle
		["rbxassetid://97088117549244"] = true,  -- SpearIdle
		["rbxassetid://99341584175309"] = true,  -- BoxIdle
		["rbxassetid://106947771345217"] = true, -- SwordIdle
	}
	local BODY_IDS = { walk = "rbxassetid://126621908277048", run = "rbxassetid://124477849080527", idle = "rbxassetid://108531707518395" }
	local bodyTracks = {}
	local freezers = {}
	local animator = Humanoid:FindFirstChildOfClass("Animator")
	if animator then
		animator.AnimationPlayed:Connect(function(track)
			local ok, id = pcall(function() return track.Animation.AnimationId end)
			if ok and FREEZERS[id] then freezers[track] = true end
		end)
	end
	local function bodyTrack(k)
		if bodyTracks[k] == nil then
			local a = Instance.new("Animation")
			a.AnimationId = BODY_IDS[k]
			local ok, t = pcall(function() return Humanoid:LoadAnimation(a) end)
			if ok and t then t.Priority = Enum.AnimationPriority.Action t.Looped = true bodyTracks[k] = t else bodyTracks[k] = false end
		end
		return bodyTracks[k] or nil
	end
	local active = nil
	local function stopBody(fade)
		if active then local t = active active = nil pcall(function() t:Stop(fade or 0.2) end) end
	end
	local function freezing()
		local any = false
		for t in freezers do
			if t.IsPlaying then any = true else freezers[t] = nil end
		end
		if not any then return false end
		if animator then -- an item's own draw / swing / fire (Action2+) owns the body while it plays
			for _, t in animator:GetPlayingAnimationTracks() do
				if t.Priority == Enum.AnimationPriority.Action2 or t.Priority == Enum.AnimationPriority.Action3 then return false end
			end
		end
		return true
	end
	task.spawn(function()
		while Figure.Parent ~= nil and Humanoid.Health > 0 do
			local want = nil
			if not sopSleeping and sopWakeTrack == nil and freezing() then
				if currentAnim == "walk" or currentAnim == "walktool" then want = "walk"
				elseif currentAnim == "run" or currentAnim == "runtool" then want = "run"
				elseif currentAnim == "idle" and currentAnimInstance == animTable.idle[1].anim then want = "idle" end
			end
			local t = want and bodyTrack(want)
			if t then
				if active ~= t then stopBody(0.15) t:Play(0.2) active = t end
				pcall(function()
					if currentAnimTrack then
						t:AdjustSpeed(currentAnimSpeed)
						if currentAnimTrack.Length > 0 and t.Length > 0 and math.abs(t.TimePosition - currentAnimTrack.TimePosition) > 0.06 then
							t.TimePosition = currentAnimTrack.TimePosition % t.Length
						end
					end
				end)
			else
				stopBody(0.2)
			end
			task.wait(0.1)
		end
		stopBody(0.1)
	end)
end

-- main program

-- initialize to idle
playAnimation("idle", 0.1, Humanoid)
pose = "Standing"

while Figure.Parent ~= nil do
	local _, time = wait(0.1)
	move(time)
end


