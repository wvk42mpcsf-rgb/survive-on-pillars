-- ProjectileFX (Tab, v96): draws projectiles on every client along the shared Ballistics path. The server decides hits;
-- this only shows them. The shooter's own shot appears instantly (local nonce) and is linked to the server's copy.
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local Ballistics = require(script.Parent:WaitForChild("Ballistics"))
local Defs = require(script.Parent:WaitForChild("ItemDefs"))

local ProjectileFX = {}
local live = {}        -- [key] = { model, origin, v0, g, t0, life, ended }
local byServer = {}    -- server id -> key
local byNonce = {}     -- local nonce -> key
local fxFolder

local function folder()
	if fxFolder and fxFolder.Parent then return fxFolder end
	fxFolder = Workspace:FindFirstChild("SOPItemFX")
	if not fxFolder then
		fxFolder = Instance.new("Folder")
		fxFolder.Name = "SOPItemFX"
		fxFolder.Parent = Workspace
	end
	return fxFolder
end
ProjectileFX.folder = folder

local function prep(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false d.CastShadow = false end
	end
	if m:IsA("BasePart") then m.Anchored = true m.CanCollide = false m.CanQuery = false m.CanTouch = false end
end

local function fallback(itemId)
	local d = Defs.Items[itemId]
	local p = Instance.new("Part")
	if d and d.proj and d.proj.ball then -- pebbles etc.
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(d.proj.ball, d.proj.ball, d.proj.ball)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = d.proj.ballColor or d.color
		return p
	end
	p.Size = Vector3.new(0.18, 0.18, 2.4)
	p.Material = Enum.Material.SmoothPlastic
	p.Color = d and d.color or Color3.new(1, 1, 1)
	return p
end

local function makeVisual(itemId)
	local d = Defs.Items[itemId]
	local assets = script.Parent:FindFirstChild("Assets")
	local tpl = d and d.proj and assets and assets:FindFirstChild(d.proj.visual)
	local m = tpl and tpl:Clone() or fallback(itemId)
	prep(m)
	-- a faint white trail behind every projectile
	local main = m:IsA("BasePart") and m or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if main then
		local ta = Instance.new("Attachment") ta.Position = Vector3.new(0, 0.07, 0.6) ta.Parent = main
		local tb = Instance.new("Attachment") tb.Position = Vector3.new(0, -0.07, 0.6) tb.Parent = main
		local tr = Instance.new("Trail")
		tr.Attachment0 = ta tr.Attachment1 = tb
		tr.Lifetime = 0.18
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Color = ColorSequence.new((d and d.proj and d.proj.trail) or Color3.new(1, 1, 1))
		tr.Transparency = NumberSequence.new(0.55, 1)
		tr.WidthScale = NumberSequence.new(1, 0)
		tr.Parent = main
	end
	if main and d and d.proj and d.proj.glow then
		local l = Instance.new("PointLight")
		l.Color = d.proj.glow l.Range = 10 l.Brightness = 2.5 l.Shadows = false
		l.Parent = main
		local fa = Instance.new("Attachment") fa.Parent = main
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 40 pe.Lifetime = NumberRange.new(0.2, 0.35) pe.Speed = NumberRange.new(0.5, 1.5)
		pe.LightEmission = 1 pe.Color = ColorSequence.new(d.proj.glow)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		pe.Parent = fa
	end
	m.Parent = folder()
	return m
end

local function place(m, cf, rotDeg)
	if rotDeg then cf = cf * CFrame.Angles(math.rad(rotDeg), 0, 0) end
	if m:IsA("BasePart") then m.CFrame = cf else m:PivotTo(cf) end
end
local function rotOf(itemId) local d = Defs.Items[itemId] return d and d.proj and d.proj.visualRot end

-- v107: a boomerang flies flat and spins about the vertical (its flat side faces up), centred on its balance point
local function boomerangCF(pos, t, proj)
	return CFrame.new(pos) * CFrame.Angles(0, -math.rad(proj.spinY or 1080) * t, 0) * CFrame.Angles(math.rad(-90), 0, 0)
end
-- v107 Fishing Rod: the line runs from the rod tip of whoever cast it to the bobber
local function attachLine(m, shooter, proj)
	local tool = shooter and shooter:FindFirstChildOfClass("Tool")
	local tip = tool and tool:FindFirstChild("RodTip", true)
	local main = m:IsA("BasePart") and m or m.PrimaryPart
	if not (tip and tip:IsA("Attachment") and main) then return end
	local eye = Instance.new("Attachment")
	eye.Name = "LineEye"
	local pivot = m:IsA("Model") and m:GetPivot() or main.CFrame
	eye.Position = main.CFrame:PointToObjectSpace(pivot:PointToWorldSpace((proj and proj.lineEye) or Vector3.new(0, 0.47, 0))) -- v111: + lineEye (grapple claw's rope loop)
	eye.Parent = main
	local b = Instance.new("Beam")
	b.Name = "FishingLine"
	b.Attachment0 = tip
	b.Attachment1 = eye
	b.Width0 = 0.05 b.Width1 = 0.05
	b.FaceCamera = true
	b.Segments = 2
	b.LightEmission = 0.3
	b.Color = ColorSequence.new((proj and proj.lineColor) or Color3.fromRGB(245, 245, 245))
	if proj and proj.lineWidth then b.Width0 = proj.lineWidth b.Width1 = proj.lineWidth end
	b.Transparency = NumberSequence.new(0.1)
	b.Parent = main
end

local seq = 0
function ProjectileFX.spawn(itemId, origin, v0, gravity, life, shooter)
	seq += 1
	local key = seq
	local m = makeVisual(itemId)
	local d = Defs.Items[itemId]
	local proj = (d and d.proj) or { gravity = gravity }
	if proj.path then life = Ballistics.pathLife(proj, v0) end
	live[key] = { model = m, origin = origin, v0 = v0, g = gravity, t0 = os.clock(), life = life or 3, itemId = itemId, proj = proj }
	if proj.path == "boomerang" then place(m, boomerangCF(origin, 0, proj)) else place(m, CFrame.lookAt(origin, origin + v0), rotOf(itemId)) end
	if proj.line then pcall(attachLine, m, shooter, proj) end
	return key
end

function ProjectileFX.linkServer(serverId, key) byServer[serverId] = key end
function ProjectileFX.linkNonce(nonce, key) byNonce[nonce] = key end
function ProjectileFX.keyForNonce(nonce) return byNonce[nonce] end
function ProjectileFX.keyForServer(id) return byServer[id] end
function ProjectileFX.itemOf(key) local p = live[key] return p and p.itemId end

-- stop a projectile at pos; arrows stick in what they hit for a moment
function ProjectileFX.finish(key, pos, how)
	local p = live[key]
	if not p or p.ended then return end
	p.ended = true
	live[key] = nil
	for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
	for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
	local d = Defs.Items[p.itemId]
	local stick = d and d.proj and d.proj.stick and (how == "world")
	if stick and pos then
		local t = math.min(os.clock() - p.t0, p.life)
		local vel = p.proj and Ballistics.pathVel(p.proj, p.origin, p.v0, t) or Ballistics.velocity(p.v0, p.g, t)
		place(p.model, CFrame.lookAt(pos, pos + vel) * CFrame.new(0, 0, 0.5))
		Debris:AddItem(p.model, 2.5)
	else
		p.model:Destroy()
	end
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for key, p in pairs(live) do
		local t = now - p.t0
		if t > p.life + 0.5 then
			p.model:Destroy()
			live[key] = nil
			for k2, v in pairs(byServer) do if v == key then byServer[k2] = nil end end
			for k2, v in pairs(byNonce) do if v == key then byNonce[k2] = nil end end
		elseif p.proj and p.proj.path == "boomerang" then
			place(p.model, boomerangCF(Ballistics.pathPos(p.proj, p.origin, p.v0, math.min(t, p.life)), t, p.proj))
		else
			local pos = Ballistics.position(p.origin, p.v0, p.g, t)
			local vel = Ballistics.velocity(p.v0, p.g, t)
			if vel.Magnitude > 0.01 then
				local d = Defs.Items[p.itemId]
				local spin = d and d.proj and d.proj.spin -- v103: tumbling throwables (Throwing Axe)
				place(p.model, CFrame.lookAt(pos, pos + vel), spin and ((rotOf(p.itemId) or 0) - spin * t) or rotOf(p.itemId))
			end
		end
	end
end)

return ProjectileFX
