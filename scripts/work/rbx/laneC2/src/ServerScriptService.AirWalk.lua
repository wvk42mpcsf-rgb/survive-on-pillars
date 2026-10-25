-- AirWalk — Keyboard Warrior's passive air-walk.
-- Auto-activates when falling (all devices). Builds a smooth field of keycaps the
-- player stands on: keys fade in/out by DISTANCE (no cell popping), the keys under
-- the player press DOWN with a smooth eased wave, every key faces the walk
-- direction, and the letters roll through the alphabet as you move. Black & white.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local AirWalk = {}

AirWalk.METER_MAX = 4
AirWalk.DRAIN_PER_SEC = 1
AirWalk.REGEN_PER_SEC = 0.6
AirWalk.FALL_TRIGGER = -2
AirWalk.KIT = "Keyboard Warrior"

-- ---- field tuning --------------------------------------------------------
AirWalk.CELL = 3.2          -- distance between keycap centers
AirWalk.CAP_SIZE = 3.0      -- keycap width
AirWalk.RADIUS = 3          -- cells kept around the player (7x7)
AirWalk.FADE_IN_DIST = 6.5  -- fully opaque within this many studs
AirWalk.FADE_OUT_DIST = 10.5-- fully transparent beyond this many studs
AirWalk.PRESS_DIST = 4.2    -- how far the "press wave" reaches
AirWalk.PRESS_DEPTH = 0.55  -- how far a key sinks when fully pressed
AirWalk.FADE_SPEED = 7      -- alpha easing speed
AirWalk.PRESS_SPEED = 9     -- press easing speed
AirWalk.ROT_SPEED = 8       -- how fast keys turn to face the walk direction
AirWalk.LETTER_SCROLL = 1.2 -- letters roll faster as you move
AirWalk.LETTER_MAX_RATE = 8 -- cap: max letters cycled per second (prevents blur/flicker)
AirWalk.BOB = 0.06          -- gentle idle up/down so the field feels alive
AirWalk.RIPPLE = 0.35       -- how much neighbors react to a pressed key (wave feel)
AirWalk.SQUASH = 0.08       -- pressed keys squash slightly (compress like real keycaps)

local active = {}

-- v74 (Tab night shift): AirMeter is a player attribute, so every write goes to EVERY client. It was written every server
-- frame (60/s) while a Keyboard Warrior air-walks or refills. The meter now lives here and the attribute is written at most
-- ~12 times a second (and always at empty/full); the HUD bar already eases between values, so it looks the same.
local meterVal, meterSent = {}, {}
local function getMeter(player)
	local v = meterVal[player]
	if v == nil then v = player:GetAttribute("AirMeter") end
	return type(v) == "number" and v or 0
end
local function setMeter(player, v)
	meterVal[player] = v
	local now = os.clock()
	if v <= 0 or v >= AirWalk.METER_MAX or now - (meterSent[player] or 0) >= 0.08 then
		meterSent[player] = now
		if player:GetAttribute("AirMeter") ~= v then player:SetAttribute("AirMeter", v) end
	end
end

local ALPHABET = {}
for i = 1, 26 do ALPHABET[i] = string.char(64 + i) end

-- hoisted so we don't rebuild it for every key every frame
local NEIGHBORS = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

local function smoothstep(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerpAngle(a, b, t)
	local diff = (b - a + math.pi) % (2 * math.pi) - math.pi
	return a + diff * t
end

local function makeKeycap()
	local tmpl = ServerStorage:FindFirstChild("KeycapTemplate")
	local part
	if tmpl then
		part = tmpl:Clone()
		local s = AirWalk.CAP_SIZE
		part.Size = Vector3.new(s, s * (4/6), s)
	else
		part = Instance.new("Part")
		part.Size = Vector3.new(AirWalk.CAP_SIZE, AirWalk.CAP_SIZE * 0.66, AirWalk.CAP_SIZE)
		part.Color = Color3.fromRGB(245, 245, 250)
		part.Material = Enum.Material.SmoothPlastic
	end
	part.Name = "Keycap"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth

	-- one-time text UI, reused for the lifetime of the keycap
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Cap"
	sg.Face = Enum.NormalId.Top
	sg.CanvasSize = Vector2.new(64, 64)
	sg.LightInfluence = 0
	sg.Parent = part

	local tl = Instance.new("TextLabel")
	tl.Name = "Letter"
	tl.Size = UDim2.fromScale(1, 1)
	tl.BackgroundTransparency = 1
	tl.Font = Enum.Font.GothamBold
	tl.Text = "A"
	tl.TextScaled = true
	tl.TextTransparency = 1
	tl.TextColor3 = Color3.fromRGB(20, 20, 24)
	tl.Parent = sg

	return part
end

-- Acquire a keycap for a cell. Reuses a pooled (hidden) keycap if available so we
-- never create/destroy parts while the player moves (that churn caused hitching).
local function spawnKey(a, cx, cz)
	local part = table.remove(a.pool) or makeKeycap()
	if part.Parent ~= a.model then part.Parent = a.model end
	part.Transparency = 1
	part.Size = a.capBaseSize -- reset size (a recycled cap may have been squashed)
	local tl = part:FindFirstChild("Letter", true)
	if tl then tl.TextTransparency = 1 end

	a.keys[cx .. "|" .. cz] = {
		part = part, label = tl, cx = cx, cz = cz,
		alpha = 0, at = 0, press = 0, yaw = a.lastYaw or 0, letter = nil,
	}
end

function AirWalk:isActive(player)
	return active[player] ~= nil
end

function AirWalk:start(player)
	if active[player] then return false end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return false end
	if getMeter(player) <= 0.1 then return false end
	if hrp.AssemblyLinearVelocity.Y < 0 then
		hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
	end

	local lockedY = hrp.Position.Y

	-- measure feet so caps sit AT the soles
	local lowest = hrp.Position.Y
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			local b = d.Position.Y - d.Size.Y * 0.5
			if b < lowest then lowest = b end
		end
	end
	local feetOffset = math.clamp(hrp.Position.Y - lowest, 1.5, 4.5)
	local halfH = AirWalk.CAP_SIZE * (4/6) * 0.5
	local baseY = lockedY - feetOffset - halfH + 0.08

	local model = Instance.new("Model")
	model.Name = "AirKeycaps"
	model.Parent = workspace

	local bp = Instance.new("BodyPosition")
	bp.Position = Vector3.new(hrp.Position.X, lockedY, hrp.Position.Z)
	bp.MaxForce = Vector3.new(0, 200000, 0)
	bp.P = 20000
	bp.D = 1200
	bp.Parent = hrp

	local s = AirWalk.CAP_SIZE
	active[player] = {
		model = model, keys = {}, pool = {}, bodyPos = bp,
		y = lockedY, baseY = baseY, lastYaw = 0, scroll = 0,
		capBaseSize = Vector3.new(s, s * (4/6), s),
	}
	player:SetAttribute("AirWalking", true)
	return true
end

function AirWalk:stop(player)
	local a = active[player]
	if not a then return end
	if a.model then a.model:Destroy() end
	if a.bodyPos then a.bodyPos:Destroy() end
	active[player] = nil
	player:SetAttribute("AirWalking", false)
end

local KitManager
pcall(function() KitManager = require(game.ServerScriptService:WaitForChild("KitManager", 5)) end)

RunService.Heartbeat:Connect(function(dt)
	local CELL = AirWalk.CELL
	local R = AirWalk.RADIUS
	local MAX_POOL = (2 * R + 1) * (2 * R + 1) -- constant; never keep more spare keys than the grid
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local inRound = player:GetAttribute("InRound") == true
		local kit = KitManager and KitManager:getKitName(player)

		if not active[player] and inRound and kit == AirWalk.KIT and hrp and hum and hum.Health > 0 then
			local vy = hrp.AssemblyLinearVelocity.Y
			if vy < AirWalk.FALL_TRIGGER and getMeter(player) > 0.1 then
				AirWalk:start(player)
			end
		end

		if active[player] then
			local a = active[player]
			local m = getMeter(player) - AirWalk.DRAIN_PER_SEC * dt
			setMeter(player, math.max(0, m))

			local grounded = false
			if hrp and hum then
				grounded = (hrp.AssemblyLinearVelocity.Y > -0.5) and hum.FloorMaterial ~= Enum.Material.Air
			end
			if not hrp or not hum or hum.Health <= 0 or not inRound or m <= 0 or grounded then
				AirWalk:stop(player)
			else
				if a.bodyPos and a.bodyPos.Parent then
					a.bodyPos.Position = Vector3.new(hrp.Position.X, a.y, hrp.Position.Z)
				end

				local px, pz = hrp.Position.X, hrp.Position.Z
				local pcx = math.floor(px / CELL + 0.5)
				local pcz = math.floor(pz / CELL + 0.5)

				local hvel = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
				local speed = hvel.Magnitude
				if speed > 1.5 then
					a.lastYaw = math.atan2(-hvel.X, -hvel.Z)
				end
				local yaw = a.lastYaw or 0
				local rate = math.min(speed * AirWalk.LETTER_SCROLL, AirWalk.LETTER_MAX_RATE)
				a.scroll = a.scroll + rate * dt
				local scrollInt = math.floor(a.scroll)

				-- ensure every cell within RADIUS exists
				for dx = -R, R do
					for dz = -R, R do
						local k = (pcx + dx) .. "|" .. (pcz + dz)
						if not a.keys[k] then spawnKey(a, pcx + dx, pcz + dz) end
					end
				end

				local toRemove = {}
				-- First pass: compute each key's own targets (alpha + raw press).
				local rawPress = {}
				for k, key in pairs(a.keys) do
					local wx = key.cx * CELL
					local wz = key.cz * CELL
					local ddx, ddz = wx - px, wz - pz
					local dist = math.sqrt(ddx*ddx + ddz*ddz)

					-- smooth alpha by distance (soft circular edge -> no popping)
					local at = 1 - smoothstep((dist - AirWalk.FADE_IN_DIST) / (AirWalk.FADE_OUT_DIST - AirWalk.FADE_IN_DIST))
					-- smooth press bell by distance
					local pt = 1 - smoothstep(dist / AirWalk.PRESS_DIST)
					key.at = at
					key.alpha = key.alpha + (at - key.alpha) * math.min(1, dt * AirWalk.FADE_SPEED)
					rawPress[k] = pt
				end

				-- Second pass: blend each key's press with its 4 neighbors (ripple).
				for k, key in pairs(a.keys) do
					local pt = rawPress[k] or 0
					local nsum, ncount = 0, 0
					for _, off in ipairs(NEIGHBORS) do
						local nk = (key.cx + off[1]) .. "|" .. (key.cz + off[2])
						local np = rawPress[nk]
						if np then nsum = nsum + np; ncount = ncount + 1 end
					end
					local ripple = (ncount > 0) and (nsum / ncount) or 0
					local target = pt + ripple * AirWalk.RIPPLE
					key.press = key.press + (target - key.press) * math.min(1, dt * AirWalk.PRESS_SPEED)
				end

				-- Third pass: place, orient, label.
				for k, key in pairs(a.keys) do
					local wx = key.cx * CELL
					local wz = key.cz * CELL
					key.yaw = lerpAngle(key.yaw, yaw, math.min(1, dt * AirWalk.ROT_SPEED))

					if key.alpha < 0.02 and (key.at or 0) < 0.02 then
						table.insert(toRemove, k)
					else
						-- gentle idle bob so the field breathes even when standing still
						local bob = math.sin(now * 1.6 + (key.cx + key.cz) * 0.7) * AirWalk.BOB
						local y = a.baseY - key.press * AirWalk.PRESS_DEPTH + bob
						key.part.CFrame = CFrame.new(wx, y, wz) * CFrame.Angles(0, key.yaw, 0)
						-- compress the cap slightly while pressed (real-keycap squash)
						if key.squash == nil then key.squash = 1 end
						local targetSquash = 1 - key.press * AirWalk.SQUASH
						key.squash = key.squash + (targetSquash - key.squash) * math.min(1, dt * AirWalk.PRESS_SPEED)
						-- grow in as the key fades in (keys scale up into place, not pop at full size)
						local appear = 0.35 + 0.65 * key.alpha
						local scale = key.squash * appear
						local base = a.capBaseSize
						key.part.Size = Vector3.new(base.X * scale, base.Y * scale, base.Z * scale)
						key.part.Transparency = 1 - key.alpha
						key.label.TextTransparency = 1 - key.alpha

						local idx = ((key.cx * 7 + key.cz * 3 + scrollInt) % 26 + 26) % 26 + 1
						local letter = ALPHABET[idx]
						if key.letter ~= letter then
							key.letter = letter
							key.label.Text = letter
						end
					end
				end
				for _, k in ipairs(toRemove) do
					local key = a.keys[k]
					if key then
						key.part.Transparency = 1
						if key.label then key.label.TextTransparency = 1 end
						if #a.pool < MAX_POOL then
							table.insert(a.pool, key.part) -- reuse later
						else
							key.part:Destroy() -- pool full; drop surplus
						end
						a.keys[k] = nil
					end
				end
			end
		else
			local cur = player:GetAttribute("AirMeter")
			if type(cur) == "number" then
				cur = getMeter(player)
				if cur < AirWalk.METER_MAX then setMeter(player, math.min(AirWalk.METER_MAX, cur + AirWalk.REGEN_PER_SEC * dt)) end
			end
		end
	end
end)

local function initPlayer(player)
	if type(player:GetAttribute("AirMeter")) ~= "number" then
		player:SetAttribute("AirMeter", AirWalk.METER_MAX)
	end
	player.CharacterAdded:Connect(function() AirWalk:stop(player) end)
end
for _, p in ipairs(Players:GetPlayers()) do initPlayer(p) end
Players.PlayerAdded:Connect(initPlayer)
Players.PlayerRemoving:Connect(function(player) AirWalk:stop(player) meterVal[player] = nil meterSent[player] = nil end)

return AirWalk
