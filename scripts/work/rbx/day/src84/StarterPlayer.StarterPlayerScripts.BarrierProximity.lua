-- BarrierProximity (v42, Tab, Oct 10 2026) — out-of-bounds barrier warning, CLIENT VISUALS ONLY.
-- The barrier walls (Workspace.Arena.ArenaBarrier + anything tagged "SOP_Barrier") stay exactly as they
-- are physically. Their big tiled "BarrierSigns"/"BarrierFlash" SurfaceGuis are switched OFF, and instead a
-- small local "warning patch" of red barrier icons appears on the wall right where the player is, only when
-- they are super close. Tune with this script's attributes:
--   FullDist   (6)   studs: fully visible at or inside this distance
--   FadeDist   (12)  studs: starts fading in at this distance (invisible beyond)
--   PatchSize  (24)  studs: width/height of the warning patch
--   IconStuds  (6)   studs: size of one icon cell in the patch
--   ScanHz     (10)  distance checks per second while nothing is close
--   MaxOpacity (0.9) icon opacity at full visibility (0..1)
-- Distance is to the CLOSEST POINT of each barrier part (walls are 700+ studs, so never the centre).
-- Handles walls streaming in/out (StreamingEnabled) and barriers added/removed mid-round.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local TAG = "SOP_Barrier"
local ICON = "rbxassetid://135836561793492"
local plr = Players.LocalPlayer
local me = script

local function attr(name, default)
	local v = me:GetAttribute(name)
	if type(v) == "number" then return v end
	return default
end

local cfg = {}
local function readConfig()
	cfg.full = math.max(0, attr("FullDist", 6))
	cfg.fade = math.max(cfg.full + 0.01, attr("FadeDist", 12))
	cfg.patch = math.max(4, attr("PatchSize", 24))
	cfg.icon = math.max(1, attr("IconStuds", 6))
	cfg.hz = math.clamp(attr("ScanHz", 10), 1, 60)
	cfg.maxOp = math.clamp(attr("MaxOpacity", 0.9), 0, 1)
end
readConfig()

local holder = Instance.new("Folder")
holder.Name = "BarrierWarnings_Local"
holder.Parent = workspace

local walls = {}   -- [BasePart] = entry
local nWalls = 0

local function hideOriginal(part)
	for _, n in ipairs({ "BarrierSigns", "BarrierFlash" }) do
		local g = part:FindFirstChild(n)
		if g and g:IsA("SurfaceGui") then g.Enabled = false end
	end
end

local function buildPatch(entry)
	if entry.patch then entry.patch:Destroy() end
	local size = cfg.patch
	local p = Instance.new("Part")
	p.Name = "BarrierWarningPatch"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(size, size, 0.05)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Warning"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 12
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.MaxDistance = cfg.fade + 40
	sg.ResetOnSpawn = false
	sg.Adornee = p
	sg.Parent = p
	local n = math.max(1, math.floor(size / cfg.icon + 0.5))
	local cell = 1 / n
	local cells = {}
	local R = 0.5 * math.sqrt(2) * 0.92
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local cx, cy = (i + 0.5) * cell - 0.5, (j + 0.5) * cell - 0.5
			local r = math.sqrt(cx * cx + cy * cy) / R
			local w = math.clamp(1.1 - r * r, 0, 1)   -- soft round edge: centre strongest
			if w > 0.02 then
				local bg = Instance.new("Frame")
				bg.BorderSizePixel = 0
				bg.BackgroundColor3 = Color3.fromRGB(235, 40, 50)
				bg.BackgroundTransparency = 1
				bg.Size = UDim2.fromScale(cell, cell)
				bg.Position = UDim2.fromScale(i * cell, j * cell)
				bg.Parent = sg
				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.Image = ICON
				img.ScaleType = Enum.ScaleType.Fit
				img.ImageTransparency = 1
				img.Size = UDim2.fromScale(0.86, 0.86)
				img.Position = UDim2.fromScale(0.07, 0.07)
				img.Parent = bg
				table.insert(cells, { bg = bg, img = img, w = w })
			end
		end
	end
	entry.patch, entry.gui, entry.cells, entry.builtSize, entry.builtIcon = p, sg, cells, size, cfg.icon
	entry.shownAlpha = -1
end

local function addWall(part)
	if walls[part] or not part:IsA("BasePart") then return end
	local entry = { part = part, alpha = 0, target = 0, dist = math.huge, conns = {} }
	walls[part] = entry
	nWalls += 1
	hideOriginal(part)
	table.insert(entry.conns, part.ChildAdded:Connect(function(c)
		if c.Name == "BarrierSigns" or c.Name == "BarrierFlash" then hideOriginal(part) end
	end))
	table.insert(entry.conns, part.AncestryChanged:Connect(function(_, parent)
		if parent == nil or not part:IsDescendantOf(workspace) then
			local e = walls[part]
			if e then
				for _, c in ipairs(e.conns) do c:Disconnect() end
				if e.patch then e.patch:Destroy() end
				walls[part] = nil
				nWalls -= 1
			end
		end
	end))
end

local function removeWall(part)
	local e = walls[part]
	if not e then return end
	for _, c in ipairs(e.conns) do c:Disconnect() end
	if e.patch then e.patch:Destroy() end
	walls[part] = nil
	nWalls -= 1
end

local function isBarrierPart(inst)
	if not inst:IsA("BasePart") then return false end
	if CollectionService:HasTag(inst, TAG) then return true end
	local par = inst.Parent
	return par ~= nil and par.Name == "ArenaBarrier"
end

-- sources: the tag (works for anything a round clones in) + any "ArenaBarrier" folder's children
for _, p in ipairs(CollectionService:GetTagged(TAG)) do if p:IsDescendantOf(workspace) then addWall(p) end end
CollectionService:GetInstanceAddedSignal(TAG):Connect(function(p) if p:IsDescendantOf(workspace) then addWall(p) end end)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(p)
	if not (p.Parent and p.Parent.Name == "ArenaBarrier") then removeWall(p) end
end)

local hooked = {}
local function hookFolder(f)
	if hooked[f] then return end
	hooked[f] = true
	for _, c in ipairs(f:GetChildren()) do if c:IsA("BasePart") then addWall(c) end end
	f.ChildAdded:Connect(function(c) if c:IsA("BasePart") then addWall(c) end end)
	f.ChildRemoved:Connect(function(c) if not CollectionService:HasTag(c, TAG) then removeWall(c) end end)
end
for _, d in ipairs(workspace:GetDescendants()) do
	if d.Name == "ArenaBarrier" and not d:IsA("BasePart") then hookFolder(d) end
end
workspace.DescendantAdded:Connect(function(d)
	if d.Name == "ArenaBarrier" and not d:IsA("BasePart") then hookFolder(d) end
end)

-- geometry ------------------------------------------------------------------------------------
local function closest(part, pos)
	local cf, half = part.CFrame, part.Size * 0.5
	local lp = cf:PointToObjectSpace(pos)
	local c = Vector3.new(math.clamp(lp.X, -half.X, half.X), math.clamp(lp.Y, -half.Y, half.Y), math.clamp(lp.Z, -half.Z, half.Z))
	return (pos - cf:PointToWorldSpace(c)).Magnitude, lp, c, half
end

-- the patch sits on the face of the wall the player is on, centred on the closest point
local function placePatch(entry, pos)
	local part = entry.part
	local _, lp, c, half = closest(part, pos)
	local ax = "X"
	if half.Y <= half.X and half.Y <= half.Z then ax = "Y" elseif half.Z <= half.X and half.Z <= half.Y then ax = "Z" end
	local hs = entry.builtSize * 0.5
	local function along(v, h) if h > hs then return math.clamp(v, -h + hs, h - hs) end return 0 end
	local x, y, z = along(c.X, half.X), along(c.Y, half.Y), along(c.Z, half.Z)
	local nrm
	if ax == "X" then local s = (lp.X >= 0) and 1 or -1; x = s * (half.X + 0.12); nrm = Vector3.new(s, 0, 0)
	elseif ax == "Y" then local s = (lp.Y >= 0) and 1 or -1; y = s * (half.Y + 0.12); nrm = Vector3.new(0, s, 0)
	else local s = (lp.Z >= 0) and 1 or -1; z = s * (half.Z + 0.12); nrm = Vector3.new(0, 0, s) end
	local cf = part.CFrame
	local world = cf:PointToWorldSpace(Vector3.new(x, y, z))
	local n = cf:VectorToWorldSpace(nrm)
	local up = Vector3.new(0, 1, 0)
	if math.abs(n.Y) > 0.9 then
		local camf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.LookVector or Vector3.new(0, 0, -1)
		up = Vector3.new(camf.X, 0, camf.Z)
		if up.Magnitude < 0.1 then up = Vector3.new(0, 0, -1) else up = up.Unit end
	end
	-- explicit basis (same result as CFrame.lookAt(world, world + n, up)); Front face = n, toward the player
	local right = n:Cross(up).Unit
	entry.patch.CFrame = CFrame.fromMatrix(world, right, right:Cross(n), -n)
end

local function targetFor(d)
	if d <= cfg.full then return 1 end
	if d >= cfg.fade then return 0 end
	local t = 1 - (d - cfg.full) / (cfg.fade - cfg.full)
	return t * t * (3 - 2 * t)   -- smoothstep
end

-- update loop: cheap scan at ScanHz; per-frame work only for walls that are actually showing ---------
local acc, pulse = 0, 0
local anyActive = false

local function scan(pos)
	readConfig()
	anyActive = false
	for _, e in pairs(walls) do
		if pos then
			e.dist = closest(e.part, pos)
			e.target = targetFor(e.dist)
		else
			e.dist, e.target = math.huge, 0
		end
		if e.target > 0 or e.alpha > 0.001 then anyActive = true end
	end
end

local function render(e, pos, dt)
	local k = math.clamp(dt * 12, 0, 1)
	e.alpha = e.alpha + (e.target - e.alpha) * k
	if math.abs(e.alpha - e.target) < 0.01 then e.alpha = e.target end
	if e.alpha <= 0 then
		if e.patch and e.patch.Parent then e.patch.Parent = nil end
		return
	end
	if not e.patch or e.builtSize ~= cfg.patch or e.builtIcon ~= cfg.icon then buildPatch(e) end
	if pos then placePatch(e, pos) end
	if e.patch.Parent ~= holder then e.patch.Parent = holder end
	local close = (e.dist <= cfg.full) and 1 or 0
	local glow = close * (0.55 + 0.45 * math.sin(pulse * math.pi * 2 * 2.2))
	for _, cell in ipairs(e.cells) do
		local a = e.alpha * cell.w
		cell.img.ImageTransparency = 1 - cfg.maxOp * a
		cell.bg.BackgroundTransparency = 1 - (0.12 + 0.18 * glow) * a
	end
end

RunService.Heartbeat:Connect(function(dt)
	if nWalls == 0 then return end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local pos = (root and (not hum or hum.Health > 0)) and root.Position or nil
	acc += dt
	if acc >= 1 / cfg.hz then
		acc = 0
		scan(pos)
	end
	if not anyActive then return end
	pulse += dt
	local still = false
	for _, e in pairs(walls) do
		if e.target > 0 or e.alpha > 0 then
			if pos then e.dist = closest(e.part, pos); e.target = targetFor(e.dist) end
			render(e, pos, dt)
			if e.alpha > 0 or e.target > 0 then still = true end
		end
	end
	anyActive = still
end)
