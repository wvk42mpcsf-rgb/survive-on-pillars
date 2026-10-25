-- BarrierAlert — barrier + signs fade in on approach; nearest wall's INSIDE face
-- flashes red. Flash is a SurfaceGui overlay so a 3rd-person camera behind the
-- wall never sees a red plane.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local plr = Players.LocalPlayer
local arena = workspace:WaitForChild("Arena", 10)
local barrier = arena and arena:WaitForChild("ArenaBarrier", 10)
if not barrier then return end

local walls = {}
local allSigns = {}
for _, p in ipairs(barrier:GetChildren()) do
	if p:IsA("BasePart") then
		local entry = { part = p, signs = {}, flash = nil }
		local sg = p:FindFirstChild("BarrierSigns")
		if sg then
			for _, c in ipairs(sg:GetChildren()) do
				if c:IsA("ImageLabel") then
					-- signs ship at ImageTransparency 1 (invisible). A fixed fade TARGET is used
					-- instead of the current value, or the fade math can never make them appear.
					table.insert(entry.signs, { img = c, baseT = 0.15 })
					table.insert(allSigns, { img = c, baseT = 0.15 })
				end
			end
		end
		local fg = p:FindFirstChild("BarrierFlash")
		if fg then
			local fr = fg:FindFirstChild("Flash")
			if fr then entry.flash = fr end
		end
		table.insert(walls, entry)
	end
end

local SHOW = 90
local FULL = 30
local FLASH_HZ = 9

local flashPhase = 0
local shown = 0

local function distToPart(pos, part)
	local localPos = part.CFrame:PointToObjectSpace(pos)
	local half = part.Size * 0.5
	local clamped = Vector3.new(
		math.clamp(localPos.X, -half.X, half.X),
		math.clamp(localPos.Y, -half.Y, half.Y),
		math.clamp(localPos.Z, -half.Z, half.Z)
	)
	local world = part.CFrame:PointToWorldSpace(clamped)
	return (pos - world).Magnitude
end

RunService.RenderStepped:Connect(function(dt)
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local inArena = root.Position.Y < 300  -- lobby is above the ceiling (Y320)
	local minD, nearest = math.huge, nil
	for _, w in ipairs(walls) do
		local d = distToPart(root.Position, w.part)
		if d < minD then minD = d; nearest = w end
	end

	local target = 0
	if inArena and minD < SHOW then
		target = 1 - math.clamp((minD - FULL) / math.max(SHOW - FULL, 0.01), 0, 1)
	end
	shown = shown + (target - shown) * math.clamp(dt * 8, 0, 1)
	if math.abs(shown - target) < 0.004 then shown = target end

	local closeness = 0
	if inArena and minD < FULL then closeness = 1 - math.clamp(minD / FULL, 0, 1) end
	local flashing = inArena and minD < FULL
	if flashing then flashPhase += dt * FLASH_HZ end
	local on = math.sin(flashPhase * math.pi * 2) > 0

	-- signs fade with 'shown'
	for _, s in ipairs(allSigns) do
		s.img.ImageTransparency = 1 - (1 - s.baseT) * shown
	end

	-- only the nearest wall's inside face flashes
	for _, w in ipairs(walls) do
		if w.flash then
			if w == nearest and flashing and on then
				w.flash.BackgroundTransparency = 1 - (0.8 * closeness)
			else
				w.flash.BackgroundTransparency = 1
			end
		end
	end
end)
