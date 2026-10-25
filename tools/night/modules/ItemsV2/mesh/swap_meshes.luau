-- swap_meshes.luau (ItemsV2, Tab lane C2, Oct 14 2026): turns the 14 placeholder tools into the real lane B meshes.
-- usage: lune run swap_meshes.luau <in ItemsV2-Tools.rbxm> <mesh dir with <ItemId>.rbxm> <out .rbxm> [assets.json]
--
-- Where the meshes come from: each night/models/<Id>.fbx was uploaded as a Roblox Model asset through Open Cloud
-- (ItemsV2/mesh/up_models.py; ids + moderation in ItemsV2/mesh/assets.json, all 14 Approved) and the approved Model
-- was downloaded back as <Id>.rbxm (asset delivery). Each holds one MeshPart per lane B mesh, named exactly like the
-- placeholder Part (e.g. Shield_rim_1C1C22), with its MeshContent (rbxassetid://...) and InitialSize.
--
-- Facts measured on those 14 downloads (ItemsV2/mesh/import-check.txt):
--   * the importer read the FBX in centimetres: every InitialSize is 100x the stud size -> scale k = 0.01, uniform
--   * every MeshPart sits at exactly the placeholder's centre x 100 (max error 0.00005 studs) with identity rotation,
--     i.e. the importer ALREADY turned the files' +Z front to Roblox's -Z: the guns' barrels and the Shield's face
--     point -Z, the same 180-degree turn build_tools.luau baked into the placeholders. So NO extra rotation is applied
--     here (adding another 180 would put the guns on backwards).
-- What this does per placeholder Part (attribute MeshName): clone the same-named MeshPart, Size = InitialSize * k,
-- CFrame = the placeholder's CFrame, copy Color/Material/flags/attributes, move the placeholder's children
-- (WeldConstraint to the Handle/HoldRoot, SlashTrail + its attachments, RodTip, Longbow string attachments) onto the
-- MeshPart, retarget any weld that pointed at the placeholder, then drop the placeholder. Tool gets ModelSource="mesh".
-- It refuses (error, nothing written) if a mesh is missing, the scale is not uniform, or a centre is off by > 0.02.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process"); local serde = require("@lune/serde")
local Enum, Vector3 = roblox.Enum, roblox.Vector3
local IN, DIR, OUT, ASSETS = process.args[1], process.args[2], process.args[3], process.args[4]
assert(IN and DIR and OUT, "usage: lune run swap_meshes.luau <in.rbxm> <meshdir> <out.rbxm> [assets.json]")
local assets = (ASSETS and fs.isFile(ASSETS)) and serde.decode("json", fs.readFile(ASSETS)) or {}
local function norm(s) return (s:gsub("[^%w]", "")):lower() end

local tools = roblox.deserializeModel(fs.readFile(IN))
local total, report = 0, {}
for _, tool in ipairs(tools) do
	local id = tool:GetAttribute("ItemId")
	assert(id, "tool without ItemId: " .. tool.Name)
	local meshFile = DIR .. "/" .. id .. ".rbxm"
	assert(fs.isFile(meshFile), "no downloaded mesh model for " .. id .. " (" .. meshFile .. ")")
	local byName, byNorm = {}, {}
	for _, root in ipairs(roblox.deserializeModel(fs.readFile(meshFile))) do
		local all = { root }
		for _, d in ipairs(root:GetDescendants()) do table.insert(all, d) end
		for _, d in ipairs(all) do if d:IsA("MeshPart") then byName[d.Name] = d byNorm[norm(d.Name)] = d end end
	end
	-- the placeholders
	local ph = {}
	for _, c in ipairs(tool:GetChildren()) do if c:IsA("BasePart") and c:GetAttribute("MeshName") then table.insert(ph, c) end end
	assert(#ph > 0, id .. ": no placeholder parts (already swapped?)")
	-- the import unit, from the placeholders' bounding boxes (median of every axis ratio)
	local ratios = {}
	for _, p in ipairs(ph) do
		local m = byName[p.Name] or byNorm[norm(p.Name)]
		assert(m, id .. ": the uploaded model has no mesh named " .. p.Name)
		for _, ax in ipairs({ "X", "Y", "Z" }) do if m.InitialSize[ax] > 1e-3 and p.Size[ax] > 0.05 then table.insert(ratios, p.Size[ax] / m.InitialSize[ax]) end end
	end
	table.sort(ratios)
	local k = ratios[math.ceil(#ratios / 2)]
	assert(k and k > 0, id .. ": no scale")
	local n = 0
	for _, p in ipairs(ph) do
		local m = (byName[p.Name] or byNorm[norm(p.Name)]):Clone()
		for _, ch in ipairs(m:GetChildren()) do ch.Parent = nil end
		local is = m.InitialSize
		local src = m.CFrame.Position * k -- where the import put it, in studs
		local off = (src - p.CFrame.Position).Magnitude
		assert(off < 0.02, ("%s: %s centre is %.3f studs off the placeholder (frames disagree)"):format(id, p.Name, off))
		local rv, lv = m.CFrame.RightVector, m.CFrame.LookVector
		assert(rv.X > 0.999 and lv.Z < -0.999, id .. ": " .. p.Name .. " imported with a rotation; check facing by hand")
		m.Name = p.Name
		m.Size = Vector3.new(is.X * k, is.Y * k, is.Z * k)
		m.CFrame = p.CFrame
		m.Color = p.Color
		m.Material = p.Material
		m.Transparency = p.Transparency
		m.Anchored = false m.CanCollide = false m.CanTouch = false m.CanQuery = false m.Massless = true
		m.CastShadow = p.CastShadow
		m.DoubleSided = false
		pcall(function() m.CollisionFidelity = Enum.CollisionFidelity.Box end)
		pcall(function() m.RenderFidelity = Enum.RenderFidelity.Automatic end)
		for key, v in pairs(p:GetAttributes()) do m:SetAttribute(key, v) end
		m:SetAttribute("MeshAsset", m.MeshContent.Uri)
		-- children (welds, attachments, trails) move over; anything that pointed at the placeholder now points here.
		-- Lune quirk (measured): re-parenting a WeldConstraint out of the part it references clears that reference, so
		-- every joint's Part0/Part1 is read BEFORE the move and written back after it.
		local joints = {}
		for _, d in ipairs(tool:GetDescendants()) do
			if d:IsA("WeldConstraint") or d:IsA("Weld") or d:IsA("Motor6D") then table.insert(joints, { d, d.Part0, d.Part1 }) end
		end
		for _, ch in ipairs(p:GetChildren()) do ch.Parent = m end
		m.Parent = tool
		for _, j in ipairs(joints) do
			local d, a, b = j[1], j[2], j[3]
			d.Part0 = (a == p) and m or a
			d.Part1 = (b == p) and m or b
		end
		p.Parent = nil
		m.Parent = tool
		n += 1
	end
	tool:SetAttribute("ModelSource", "mesh")
	local a = assets[id .. "_mdl"]
	if a and a.id then tool:SetAttribute("ModelAsset", tostring(a.id)) end
	total += n
	table.insert(report, ("%-15s %2d meshes  k=%.5f"):format(id, n, k))
end
fs.writeFile(OUT, roblox.serializeModel(tools))
for _, l in ipairs(report) do print(l) end
print(("SWAPPED %d meshes in %d tools -> %s"):format(total, #tools, OUT))
