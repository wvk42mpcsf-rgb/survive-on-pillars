-- test_swap.luau (ItemsV2, Tab lane C2): checks ItemsV2-Tools-mesh.rbxm, the output of mesh/swap_meshes.luau.
local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local HERE = "/home/user/tab/files/game/night/modules/ItemsV2/"
local pass, fail = 0, 0
local function check(c, m) if c then pass += 1 print("PASS " .. m) else fail += 1 print("FAIL " .. m) end end
local tools = roblox.deserializeModel(fs.readFile(HERE .. "ItemsV2-Tools-mesh.rbxm"))
local ph = roblox.deserializeModel(fs.readFile(HERE .. "ItemsV2-Tools.rbxm"))
check(#tools == 14, "14 tools")
local function union(t, pred)
	local mn = { math.huge, math.huge, math.huge } local mx = { -math.huge, -math.huge, -math.huge }
	for _, c in ipairs(t:GetChildren()) do if pred(c) then
		local p, s = c.CFrame.Position, c.Size
		for i, ax in ipairs({ "X", "Y", "Z" }) do mn[i] = math.min(mn[i], p[ax] - s[ax] / 2) mx[i] = math.max(mx[i], p[ax] + s[ax] / 2) end
	end end
	return { mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3] }
end
local phCount, phBox = {}, {}
for _, t in ipairs(ph) do local n = 0 for _, c in ipairs(t:GetChildren()) do if c:GetAttribute("MeshName") then n += 1 end end phCount[t.Name] = n
	phBox[t:GetAttribute("ItemId")] = union(t, function(c) return c:GetAttribute("MeshName") ~= nil end) end
-- README "measured bounding boxes" (X x height x depth, studs)
local BOX = { Shield = { 2.7, 3.38, 0.77 }, Sword = { 1.46, 4.37, 0.4 }, Longbow = { 1.04, 4.38, 0.32 }, Fireball = { 1.6, 2.2, 1.7 },
	SlamHammer = { 1.92, 4.29, 1.18 }, Hookshot = { 0.58, 1.6, 2.67 }, PhoenixFeather = { 0.86, 2.3, 0.14 }, LaunchPad = { 4.0, 0.63, 4.0 },
	GustFan = { 1.6, 2.58, 0.55 }, SwapBlaster = { 0.98, 1.52, 2.35 }, TurboSoda = { 0.81, 1.49, 0.84 }, BlackHoleBomb = { 2.26, 1.99, 1.98 },
	BananaPeel = { 2.43, 1.15, 2.34 }, FreezeRay = { 0.54, 1.55, 2.61 } }
local total = 0
for _, t in ipairs(tools) do
	local id = t:GetAttribute("ItemId")
	local meshes, plain, okWeld, okFlags, okUri = 0, 0, true, true, true
	local holder = t:FindFirstChild("HoldRoot") or t:FindFirstChild("Handle")
	local lo, hi = Vector3 and nil, nil
	local mn = { math.huge, math.huge, math.huge } local mx = { -math.huge, -math.huge, -math.huge }
	for _, c in ipairs(t:GetChildren()) do
		if c:IsA("MeshPart") then
			meshes += 1
			local w = c:FindFirstChildOfClass("WeldConstraint")
			if not (w and w.Part1 == c and w.Part0 == holder) then okWeld = false end
			if c.Anchored or c.CanCollide or c.CanTouch or c.CanQuery or not c.Massless then okFlags = false end
			if not tostring(c.MeshContent.Uri):match("^rbxassetid://%d+$") then okUri = false end
			local p, s = c.CFrame.Position, c.Size
			for i, ax in ipairs({ "X", "Y", "Z" }) do mn[i] = math.min(mn[i], p[ax] - s[ax] / 2) mx[i] = math.max(mx[i], p[ax] + s[ax] / 2) end
		elseif c:IsA("BasePart") and c.Name ~= "Handle" and c.Name ~= "HoldRoot" then plain += 1 end
	end
	total += meshes
	check(meshes == phCount[t.Name] and plain == 0, ("%s: %d placeholders -> %d MeshParts, none left over"):format(id, phCount[t.Name] or -1, meshes))
	check(okWeld and okFlags and okUri, id .. ": every mesh welded to its holder, unanchored/non-collidable/massless, real mesh asset")
	check(t:GetAttribute("ModelSource") == "mesh" and t:GetAttribute("ModelAsset") ~= nil, id .. ": ModelSource=mesh + its model asset id")
	local b, q = BOX[id], phBox[id]
	local dims = { mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3] }
	local within = math.abs(dims[1] - q[1]) < 0.06 and math.abs(dims[2] - q[2]) < 0.06 and math.abs(dims[3] - q[3]) < 0.06
	check(within, ("%s: mesh size %.2f x %.2f x %.2f studs = the placeholder's %.2f x %.2f x %.2f (README: %.2f x %.2f x %.2f)"):format(id, dims[1], dims[2], dims[3], q[1], q[2], q[3], b[1], b[2], b[3]))
	check(math.max(dims[1], dims[2], dims[3]) >= 1.45, id .. ": BIG, about 1.5 studs or more on its longest side")
	if id == "SwapBlaster" or id == "FreezeRay" or id == "Hookshot" then
		local barrel = nil for _, c in ipairs(t:GetChildren()) do if c.Name:match("_barrel_") or c.Name:match("_tip_") then barrel = barrel or c end end
		local tip = t:FindFirstChild("RodTip", true)
		check(barrel and barrel.CFrame.Position.Z < -0.5 and tip and tip.Parent:IsA("MeshPart"), id .. ": barrel points forward (-Z) and RodTip rides the mesh barrel")
	end
	if id == "Shield" then
		local em, hd = t:FindFirstChild("Shield_emblem_1EC8D2"), t:FindFirstChild("Shield_handle_603C24")
		check(em and hd and em.CFrame.Position.Z < 0 and hd.CFrame.Position.Z > 0, "Shield: emblem faces out (-Z), handle on the arm side (+Z)")
	end
	if id == "Sword" or id == "SlamHammer" then
		local tr = t:FindFirstChild("SlashTrail", true)
		check(tr and tr.Attachment0 and tr.Attachment1 and tr.Attachment0.Parent == tr.Parent and tr.Parent:IsA("MeshPart"), id .. ": swing trail kept on the mesh (every swing shows)")
	end
	if id == "Longbow" then
		local s = t:FindFirstChild("Longbow_string_FAF8EC")
		check(t:GetAttribute("LeftHold") and s and s:IsA("MeshPart") and s:FindFirstChild("StringTipA") and s:FindFirstChild("Nock"), "Longbow: left-hand HoldRoot + string attachments on the mesh string")
	end
	if t:GetAttribute("MaxUses") then check(t:GetAttribute("Uses") == t:GetAttribute("MaxUses"), id .. ": Uses attributes intact") end
end
check(total == 111, "111 meshes in all")
print(("== swap_meshes output: %d passed, %d failed"):format(pass, fail))
if fail > 0 then error("TESTS FAILED") end
