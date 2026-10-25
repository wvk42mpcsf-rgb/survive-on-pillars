-- build_tools.luau (ItemsV2, Tab lane C2): builds the 14 roster Tools from lane B's real model part list
-- (night/models/*.obj -> ItemsV2/models/geo.json: every mesh object's name, centre, size, colour, neon) and writes them
-- to ItemsV2/ItemsV2-Tools.rbxm for lane A to drop into ServerStorage.Items.
-- Until the meshes are uploaded each mesh is a PLACEHOLDER Part with the mesh's exact name, bounding box, centre and flat
-- colour (so the blocky stand-in already has the real size and silhouette); swap_meshes.luau later turns each one into
-- the uploaded MeshPart of the same name in place (same CFrame and Size). The 180-degree turn (file front +Z -> Roblox
-- front -Z, lane B README) is baked into the part positions here, so v229's Tool.Grip conventions still apply.
-- usage: lune run build_tools.luau [geo.json] [out.rbxm] [ItemDefs.lua]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local serde = require("@lune/serde")
local process = require("@lune/process"); local luau = require("@lune/luau")
local Vector3, CFrame, Color3, Instance, Enum = roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Instance, roblox.Enum
local here = "/home/user/tab/files/game/night/modules/ItemsV2/"
local GEO = process.args[1] or (here .. "models/geo.json")
local OUT = process.args[2] or (here .. "ItemsV2-Tools.rbxm")
local DEFS = process.args[3] or (here .. "ItemDefs.lua")
local geo = serde.decode("json", fs.readFile(GEO))
local Defs = luau.load(fs.readFile(DEFS), { environment = setmetatable({ Vector3 = Vector3, CFrame = CFrame, Color3 = Color3, Enum = Enum }, { __index = _G }) })()

-- v229 grips: identity for most (blade +Y, barrel -Z); the held "hold" items (soda, pad, peel) tilt like v229's
local TILT = CFrame.fromMatrix(Vector3.new(0, 0, 0), Vector3.new(1, 0, 0), Vector3.new(0, 0.82, -0.57), Vector3.new(0, 0.57, 0.82))
local GRIP = { TurboSoda = TILT, LaunchPad = TILT, BananaPeel = TILT }
-- named attachments the engine looks for
local function hex(h) return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)) end

local tools = {}
for _, id in ipairs(Defs.Order) do
	local d = Defs.Items[id]
	local g = geo[id]
	assert(d and g, "missing " .. id)
	local t = Instance.new("Tool")
	t.Name = d.tool
	t.RequiresHandle = true
	t.CanBeDropped = false -- (v229: every item tool was non-droppable)
	t.ToolTip = (d.ui and d.ui.verb) and (d.ui.verb:sub(1, 1):upper() .. d.ui.verb:sub(2)) or d.desc
	t.Grip = GRIP[id] or CFrame.new()
	t:SetAttribute("ItemId", id)
	t:SetAttribute("ActionIcon", d.action)
	t:SetAttribute("Rarity", d.ui and d.ui.rarity or "Common")
	t:SetAttribute("ModelSource", "placeholder") -- swap_meshes.luau sets "mesh"
	if (d.uses or 0) > 0 then t:SetAttribute("Uses", d.uses) t:SetAttribute("MaxUses", d.uses) end
	if d.starter then t:SetAttribute("SOPStarter", true) end
	local h = Instance.new("Part")
	h.Name = "Handle"
	h.Size = Vector3.new(0.8, 0.8, 0.8)
	h.Transparency = 1
	h.CanCollide = false h.CanTouch = false h.CanQuery = false h.Massless = true h.Anchored = false
	h.CFrame = CFrame.new()
	h.Parent = t
	local holder = h
	if d.leftHold then -- the Longbow hangs off a HoldRoot that ItemHandler welds to the LEFT hand (v101)
		t:SetAttribute("LeftHold", true)
		local hr = Instance.new("Part")
		hr.Name = "HoldRoot"
		hr.Size = Vector3.new(0.2, 0.2, 0.2) hr.Transparency = 1
		hr.CanCollide = false hr.CanTouch = false hr.CanQuery = false hr.Massless = true
		hr.CFrame = CFrame.new()
		local w = Instance.new("Weld") w.Name = "HandleHold" w.Part0 = h w.Part1 = hr w.C0 = CFrame.new() w.C1 = CFrame.new() w.Parent = hr
		hr.Parent = t
		holder = hr
	end
	local byName = {}
	for _, p in ipairs(g.parts) do
		local part = Instance.new("Part")
		part.Name = p.name
		part.Size = Vector3.new(p.s[1], p.s[2], p.s[3])
		part.CFrame = CFrame.new(p.c[1], p.c[2], p.c[3])
		part.Color = hex(p.hex)
		part.Material = p.neon and Enum.Material.Neon or Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth part.BottomSurface = Enum.SurfaceType.Smooth
		part.CanCollide = false part.CanTouch = false part.CanQuery = false part.Massless = true part.Anchored = false
		part.CastShadow = true
		part:SetAttribute("MeshName", p.name)
		local wc = Instance.new("WeldConstraint") wc.Part0 = holder wc.Part1 = part wc.Parent = part
		part.Parent = t
		byName[p.name] = part
	end
	local function find(prefix) for n, part in pairs(byName) do if n:sub(1, #prefix) == prefix then return part end end return nil end
	local function att(part, name, pos) local a = Instance.new("Attachment") a.Name = name a.Position = pos a.Parent = part return a end
	if id == "Sword" or id == "SlamHammer" then -- swing trail (every swing shows, even a miss)
		local blade = find(id == "Sword" and "Sword_blade" or "SlamHammer_head")
		if blade then
			local half = blade.Size.Y / 2
			local a0 = att(blade, "TrailBase", Vector3.new(0, id == "Sword" and -half * 0.7 or 0, 0))
			local a1 = att(blade, "TrailTip", Vector3.new(0, id == "Sword" and half or 0, id == "SlamHammer" and 0.5 or 0))
			local tr = Instance.new("Trail") tr.Name = "SlashTrail" tr.Attachment0 = a0 tr.Attachment1 = a1
			tr.Lifetime = 0.15 tr.MinLength = 0.05 tr.FaceCamera = true tr.LightEmission = 0.4
			tr.Color = roblox.ColorSequence.new(Color3.new(1, 1, 1))
			tr.Transparency = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.2), roblox.NumberSequenceKeypoint.new(1, 1) })
			tr.Parent = blade
		end
	end
	if id == "FreezeRay" or id == "SwapBlaster" or id == "Hookshot" then -- the beam / claw comes out of the barrel tip
		local tip = find(id .. "_barrel") or find(id .. "_tip")
		if tip then att(tip, "RodTip", Vector3.new(0, 0, -tip.Size.Z / 2)) end
	end
	if d.leftHold then
		local s = find("Longbow_string")
		if s then att(s, "StringTipA", Vector3.new(0, s.Size.Y / 2, 0)) att(s, "StringTipB", Vector3.new(0, -s.Size.Y / 2, 0)) att(s, "Nock", Vector3.new(0, 0, 0)) end
	end
	table.insert(tools, t)
end
fs.writeFile(OUT, roblox.serializeModel(tools))
print("wrote " .. #tools .. " tools -> " .. OUT)
