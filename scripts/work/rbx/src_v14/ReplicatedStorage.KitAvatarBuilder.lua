-- KitAvatarBuilder — welds themed armor onto a normal R6 character (overlay, never replaces).
local KitAvatarDefs = require(game:GetService("ReplicatedStorage"):WaitForChild("KitAvatarDefs"))

-- Kits that use a full MESH avatar (from ServerStorage.KitAvatarMeshes) instead of block armor.
local MESH_KITS = { Kangaroo = true }
local MESH_FOLDER_NAME = "KitAvatarMeshes"

local KitAvatarBuilder = {}

local FOLDER_NAME = "KitAvatarRig"
local BODY = { "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function shapeEnum(s)
	if s == "Ball" then return Enum.PartType.Ball end
	if s == "Wedge" then return Enum.PartType.Wedge end
	if s == "Cylinder" then return Enum.PartType.Cylinder end
	return Enum.PartType.Block
end

local function roleColor(pal, role)
	if role == "skin" then return Color3.fromRGB(232, 192, 152) end
	local c = pal[role] or pal.primary or { 120, 120, 130 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function makeArmorPart(piece, pal, parentPart, parentFolder, anchor)
	local part = Instance.new("Part")
	part.Name = "KA_" .. piece.p
	part.Shape = shapeEnum(piece.s)
	part.Size = Vector3.new(piece.z[1], piece.z[2], piece.z[3])
	part.Color = roleColor(pal, piece.c)
	part.Material = KitAvatarDefs.Materials[piece.m] or Enum.Material.SmoothPlastic
	part.Anchored = anchor and true or false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	local cf = parentPart.CFrame * CFrame.new(piece.o[1], piece.o[2], piece.o[3])
	if piece.r then
		cf = cf * CFrame.Angles(math.rad(piece.r[1]), math.rad(piece.r[2]), math.rad(piece.r[3]))
	end
	part.CFrame = cf
	part.Parent = parentFolder
	local w = Instance.new("WeldConstraint")
	w.Part0 = part
	w.Part1 = parentPart
	w.Parent = part
	return part
end

local function buildWings(char, folder, wingType, pal, anchor)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local accent = roleColor(pal, "accent")
	local secondary = roleColor(pal, "secondary")
	local feathers = wingType == "feather"
	local energy = wingType == "energy"
	for side = -1, 1, 2 do
		for i = 1, 4 do
			local part = Instance.new("Part")
			part.Name = "KA_Wing" .. side .. "_" .. i
			part.Size = feathers and Vector3.new(0.25, 1.6, 0.55) or Vector3.new(0.3, 1.4, 0.6)
			part.Color = energy and accent or (feathers and Color3.fromRGB(245, 245, 250) or secondary)
			part.Material = energy and Enum.Material.Neon or Enum.Material.SmoothPlastic
			if energy then part.Transparency = 0.25 end
			part.Anchored = anchor and true or false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			part.CFrame = torso.CFrame
				* CFrame.new(side * (0.9 + i * 0.28), 0.7 + i * 0.22, 0.7)
				* CFrame.Angles(math.rad(-18 - i * 9), 0, math.rad(side * (30 + i * 12)))
			part.Parent = folder
			local w = Instance.new("WeldConstraint")
			w.Part0 = part
			w.Part1 = torso
			w.Parent = part
		end
	end
end

local function buildAura(char, folder, pal, anchor)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local accent = roleColor(pal, "accent")
	for i = 0, 5 do
		local ang = math.rad(i * 60)
		local orb = Instance.new("Part")
		orb.Name = "KA_AuraOrb" .. i
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(0.45, 0.45, 0.45)
		orb.Color = accent
		orb.Material = Enum.Material.Neon
		orb.Transparency = 0.15
		orb.Anchored = anchor and true or false
		orb.CanCollide = false
		orb.CanTouch = false
		orb.CanQuery = false
		orb.Massless = true
		orb.CFrame = torso.CFrame * CFrame.new(math.sin(ang) * 1.9, 1.4, math.cos(ang) * 1.4)
		orb.Parent = folder
		local w = Instance.new("WeldConstraint")
		w.Part0 = orb
		w.Part1 = torso
		w.Parent = orb
	end
end

function KitAvatarBuilder.clear(char)
	local f = char:FindFirstChild(FOLDER_NAME)
	if f then f:Destroy() end
	-- restore any base body part colours changed by build()
	for _, name in ipairs(BODY) do
		local bp = char:FindFirstChild(name)
		if bp and bp:IsA("BasePart") then
			local saved = bp:GetAttribute("KA_OrigColor")
			if typeof(saved) == "Color3" then
				bp.Color = saved
				bp:SetAttribute("KA_OrigColor", nil)
			end
			local savedT = bp:GetAttribute("KA_OrigTrans")
			if typeof(savedT) == "number" then
				bp.Transparency = savedT
				bp:SetAttribute("KA_OrigTrans", nil)
			end
		end
	end
end

-- opts.anchor = true -> static preview on a display rig; otherwise welds to a live character.
function KitAvatarBuilder.build(char, kitName, opts)
	opts = opts or {}
	if not char or not char:FindFirstChild("Torso") then return false end
	KitAvatarBuilder.clear(char)

	-- MESH avatar path (full character mesh split into R6 parts)
	if MESH_KITS[kitName] then
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = char
		local meshes = game:GetService("ServerStorage"):FindFirstChild(MESH_FOLDER_NAME)
		local rig = meshes and meshes:FindFirstChild(kitName .. "_Mesh")
		if rig then
			for _, name in ipairs(BODY) do
				local bp = char:FindFirstChild(name)
				if bp and bp:IsA("BasePart") then
					if bp:GetAttribute("KA_OrigTrans") == nil then bp:SetAttribute("KA_OrigTrans", bp.Transparency) end
					bp.Transparency = 1
				end
			end
			local ok = false
			for _, mp in ipairs(rig:GetChildren()) do
				if mp:IsA("MeshPart") then
					local r6Name = mp:GetAttribute("R6Part")
					local host = r6Name and char:FindFirstChild(r6Name)
					if host and host:IsA("BasePart") then
						local clone = mp:Clone()
						clone.Anchored = opts.anchor and true or false
						clone.CanCollide = false
						clone.CanTouch = false
						clone.CanQuery = false
						clone.Massless = true
						clone.CFrame = host.CFrame * mp.CFrame
						clone.Parent = folder
						local w = Instance.new("WeldConstraint")
						w.Part0 = clone
						w.Part1 = host
						w.Parent = clone
						ok = true
					end
				end
			end
			folder:SetAttribute("KitName", kitName)
			return ok
		end
	end

	local spec = KitAvatarDefs.resolve(kitName)
	local arch = KitAvatarDefs.Archetypes[spec.arch] or KitAvatarDefs.Archetypes.knight
	local pal = spec.pal
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = char
	for _, name in ipairs(BODY) do
		local bp = char:FindFirstChild(name)
		if bp and bp:IsA("BasePart") then
			if bp:GetAttribute("KA_OrigColor") == nil then
				bp:SetAttribute("KA_OrigColor", bp.Color)
			end
			if bp:GetAttribute("KA_OrigTrans") == nil then
				bp:SetAttribute("KA_OrigTrans", bp.Transparency)
			end
			bp.Color = roleColor(pal, "primary")
			bp.Transparency = 1
		end
	end
	for _, piece in ipairs(arch) do
		local parentPart = char:FindFirstChild(piece.p)
		if parentPart and parentPart:IsA("BasePart") then
			makeArmorPart(piece, pal, parentPart, folder, opts.anchor)
		end
	end
	if spec.wings then buildWings(char, folder, spec.wings, pal, opts.anchor) end
	if spec.aura then buildAura(char, folder, pal, opts.anchor) end
	folder:SetAttribute("KitName", kitName)
	return true
end

return KitAvatarBuilder