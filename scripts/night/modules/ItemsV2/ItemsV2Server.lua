-- ItemsV2Server (ServerScriptService Script) — Tab, lane C2, Oct 14 2026. The 14-item rebuild (night/ITEMS-REBUILD.md).
-- The v229 ItemHandler stays the ENGINE (its push / hit detection / cooldown / kill-credit code is unchanged and runs
-- every item from ItemDefs). This script adds what the roster needs on top:
--   * GIVING (rule from ITEMS-REBUILD "grant pacing"): one item every 10 s (RoundSystem's existing ITEM_INTERVAL = 10),
--     at most 6 held (ItemCap.MAX = 6, the starter Sword not counted), WEIGHTED by rarity (Common 10, Rare 6, Epic 3).
--     A duplicate tops the one you hold back up ("+REFILL") instead of a second Tool. Everyone gets the SWORD at GO!.
--     RoundSystem calls _G.SOPItemsV2.givePlayer / giveToModel (2-line patch, see INSTALL.md); without it RoundSystem
--     still hands out the 14 tools uniformly and this script still does the cap, the refill and the receive card.
--   * the RECEIVE CARD event (client draws it) and the USED-UP moment (a used-up item breaks in the hand, with a toast,
--     before the Tool goes; nothing just vanishes)
--   * the meter items' in-use effects: PHOENIX FEATHER (glide + flaps, fuel), GUST FAN (cone of wind, fuel). The meter
--     itself (and the Shield) is ServerScriptService.MeterItemServer.
--   * BOTS: ItemHandler hands every v2 item a bot uses to ItemHandler.v2Perform (patch), answered here: Shield = raise
--     for 1.5-2.5 s, Gust Fan = blow at the target 1-1.6 s, Phoenix Feather = BotAI's knock-recovery call: flap back
--     toward the pillar and glide.
-- AOE never hits its owner (CombatUtil.inRadius excludes the user). Every push goes through ItemHandler.push, so
-- protection, kill credit (KnockTag, last hitter) and the Tank's 35 % are exactly the game's.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Defs = require(RS:WaitForChild("ItemSystem"):WaitForChild("ItemDefs"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local ItemCap = nil
pcall(function() ItemCap = require(SSS:WaitForChild("ItemCap", 5)) end)
local BB = nil
pcall(function() BB = require(SSS:WaitForChild("BotBackpack", 5)) end)

local ItemsV2 = { rng = Random.new() }

local ev = RS:FindFirstChild("ItemsV2Event")
if not ev then
	ev = Instance.new("RemoteEvent")
	ev.Name = "ItemsV2Event"
	ev.Parent = RS
end
ItemsV2.event = ev

local function IH() return _G.SOPItemHandler end
local function meterApi() return _G.SOPMeterItem end
local function fxRemote()
	local r = RS:FindFirstChild("ItemRemotes")
	return r and r:FindFirstChild("ItemFX")
end
local function fxAll(...) local f = fxRemote() if f then f:FireAllClients(...) end end
local function now() return os.clock() end

-- ===================== GIVING =====================
local function templates()
	return SS:FindFirstChild("Items")
end
local function templateFor(id)
	local f = templates()
	if not f then return nil end
	for _, t in ipairs(f:GetChildren()) do
		if t:IsA("Tool") and t:GetAttribute("ItemId") == id then return t end
	end
	local d = Defs.Items[id]
	local t = d and f:FindFirstChild(d.tool)
	return (t and t:IsA("Tool")) and t or nil
end

-- the weighted pool: every roster item that isn't the starter, with a template present
function ItemsV2.pool()
	local list, total = {}, 0
	for _, id in ipairs(Defs.Order or {}) do
		local d = Defs.Items[id]
		local w = d and not d.starter and d.ui and Defs.RarityWeight[d.ui.rarity]
		if w and w > 0 and templateFor(id) then
			table.insert(list, { id = id, w = w })
			total += w
		end
	end
	return list, total
end
function ItemsV2.pick(rng)
	local list, total = ItemsV2.pool()
	if total <= 0 then return nil end
	local x = (rng or ItemsV2.rng):NextNumber() * total
	for _, e in ipairs(list) do
		x -= e.w
		if x < 0 then return e.id end
	end
	return list[#list].id
end

local function containersOf(model)
	local out = { model }
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp then table.insert(out, bp) end
	elseif BB and model:GetAttribute("IsBot") then
		local bp = BB.get(model, false)
		if bp then table.insert(out, bp) end
	end
	return out
end
function ItemsV2.held(model, id)
	for _, c in ipairs(containersOf(model)) do
		for _, t in ipairs(c:GetChildren()) do
			if t:IsA("Tool") and t:GetAttribute("ItemId") == id and not t:GetAttribute("UsedUp") then return t end
		end
	end
	return nil
end

-- top a held item back up: charges to full, meter to 100 %
function ItemsV2.refill(tool)
	local id = tool:GetAttribute("ItemId")
	local d = Defs.Items[id]
	if not d then return end
	if (d.uses or 0) > 0 then
		tool:SetAttribute("Uses", tool:GetAttribute("MaxUses") or d.uses)
	end
	if d.kind == "meter" and meterApi() then meterApi().refill(tool) end
end

local function prepTool(t, id)
	local d = Defs.Items[id]
	t:SetAttribute("ItemId", id)
	if d and (d.uses or 0) > 0 and t:GetAttribute("Uses") == nil then -- (a partly used tool that was dropped keeps its count)
		t:SetAttribute("Uses", d.uses)
		t:SetAttribute("MaxUses", d.uses)
	end
	if d and d.starter then
		t:SetAttribute("SOPStarter", true)
		t.CanBeDropped = false
	end
	t:SetAttribute("SOPGivenV2", true) -- (the duplicate watcher leaves our own grants alone)
end

local function card(player, id, refill)
	if player then ev:FireClient(player, "card", id, refill == true) end
end

-- give `id` to a fighter (player character or bot model). Returns "given" | "refill" | "full" | nil
function ItemsV2.giveId(model, id)
	if not model or not Defs.Items[id] then return nil end
	local plr = Players:GetPlayerFromCharacter(model)
	local have = ItemsV2.held(model, id)
	if have then
		ItemsV2.refill(have)
		card(plr, id, true)
		return "refill"
	end
	local d = Defs.Items[id]
	if not d.starter and ItemCap then
		local full = plr and ItemCap.isFull(plr) or (not plr and ItemCap.isModelFull and ItemCap.isModelFull(model))
		if full then
			if plr and ItemCap.toast then ItemCap.toast(plr) end
			return "full"
		end
	end
	local tpl = templateFor(id)
	if not tpl then return nil end
	local clone = tpl:Clone()
	prepTool(clone, id)
	if model:GetAttribute("IsBot") then
		local bp = BB and BB.get(model, true)
		if bp then clone.Parent = bp else clone:Destroy() return nil end
	else
		-- same as v229 RoundSystem: the new item goes straight into your hand (except the starter Sword: backpack)
		local bp = plr and plr:FindFirstChildOfClass("Backpack")
		if d.starter and bp then
			clone.Parent = bp
		else
			clone.Parent = model
			local hum = model:FindFirstChildOfClass("Humanoid")
			if hum then pcall(function() hum:EquipTool(clone) end) end
		end
	end
	card(plr, id, false)
	return "given"
end

function ItemsV2.giveToModel(model)
	if not model then return nil end
	local id = ItemsV2.pick()
	if not id then return nil end
	return ItemsV2.giveId(model, id), id
end
function ItemsV2.givePlayer(player)
	local char = player and player.Character
	if not char then return nil end
	return ItemsV2.giveToModel(char)
end

-- the starter Sword at GO! (players: RoundFrozen cleared while InRound; bots: Frozen cleared)
local function starterId()
	for id, d in pairs(Defs.Items) do if d.starter then return id end end
	return nil
end
function ItemsV2.giveStarter(model)
	local sid = starterId()
	if not sid or not model or ItemsV2.held(model, sid) then return nil end
	return ItemsV2.giveId(model, sid)
end
local function hookPlayerStarter(plr)
	plr:GetAttributeChangedSignal("RoundFrozen"):Connect(function()
		if plr:GetAttribute("RoundFrozen") or not plr:GetAttribute("InRound") then return end
		task.defer(function() if plr.Character then ItemsV2.giveStarter(plr.Character) end end)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayerStarter(p) end
Players.PlayerAdded:Connect(hookPlayerStarter)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hookBot(m)
		if not m:IsA("Model") then return end
		m:GetAttributeChangedSignal("Frozen"):Connect(function()
			if not m:GetAttribute("Frozen") and m.Parent == bots then task.defer(ItemsV2.giveStarter, m) end
		end)
	end
	for _, m in ipairs(bots:GetChildren()) do hookBot(m) end
	bots.ChildAdded:Connect(hookBot)
end)

-- ===================== USED-UP + DUPLICATES + CARD for tools from elsewhere =====================
local watched = setmetatable({}, { __mode = "k" })
local function holderOf(tool)
	local p = tool.Parent
	if not p then return nil, nil end
	if p:IsA("Backpack") then local plr = p.Parent return plr and plr:IsA("Player") and plr.Character or nil, plr end
	if p:IsA("Model") then return p, Players:GetPlayerFromCharacter(p) end
	return nil, nil
end
function ItemsV2.usedUp(tool, why)
	if tool:GetAttribute("SOPBroke") then return end
	tool:SetAttribute("SOPBroke", true)
	local id = tool:GetAttribute("ItemId")
	local model, plr = holderOf(tool)
	local h = tool:FindFirstChild("Handle")
	local pos = (h and h:IsA("BasePart")) and h.Position or (model and model:FindFirstChild("HumanoidRootPart") and model.HumanoidRootPart.Position) or Vector3.zero
	ev:FireAllClients("usedUp", id, model, pos, why)
end
local function watchTool(tool)
	if watched[tool] or not tool:IsA("Tool") then return end
	local id = tool:GetAttribute("ItemId")
	local d = id and Defs.Items[id]
	if not d then return end
	watched[tool] = true
	tool:GetAttributeChangedSignal("UsedUp"):Connect(function()
		if tool:GetAttribute("UsedUp") then ItemsV2.usedUp(tool, "uses") end
	end)
	if d.hidePart then -- the Hookshot's claw flies off the gun: its prongs hide and come back with the claw base
		local base = tool:FindFirstChild(d.hidePart, true)
		if base and base:IsA("BasePart") then
			local pre = d.hidePart:match("^(.-)_[^_]+_%x+$") or ""
			base:GetPropertyChangedSignal("Transparency"):Connect(function()
				for _, p in ipairs(tool:GetDescendants()) do
					if p:IsA("BasePart") and p ~= base and p.Name:find("_prong", 1, true) and p.Name:sub(1, #pre) == pre then p.Transparency = base.Transparency end
				end
			end)
		end
	end
	if d.kind == "meter" then
		local last = tool:GetAttribute("MeterState")
		tool:GetAttributeChangedSignal("MeterState"):Connect(function()
			local st = tool:GetAttribute("MeterState")
			if st == last then return end
			last = st
			ItemsV2.onMeterState(tool, d, st)
		end)
	end
end
ItemsV2.watchTool = watchTool
local function onToolArrived(container, tool)
	if not tool:IsA("Tool") then return end
	local id = tool:GetAttribute("ItemId")
	if not id or not Defs.Items[id] then return end
	watchTool(tool)
	if tool:GetAttribute("SOPGivenV2") then return end
	-- a tool from somewhere else (RoundSystem's own grant without the patch, the centre loot...): same rules
	tool:SetAttribute("SOPGivenV2", true)
	local model, plr = holderOf(tool)
	if not model then return end
	for _, c in ipairs(containersOf(model)) do
		for _, other in ipairs(c:GetChildren()) do
			if other ~= tool and other:IsA("Tool") and other:GetAttribute("ItemId") == id and not other:GetAttribute("UsedUp") then
				ItemsV2.refill(other)
				card(plr, id, true)
				task.defer(function() tool:Destroy() end)
				return
			end
		end
	end
	prepTool(tool, id)
	card(plr, id, false)
end
local function hookContainer(c)
	if not c then return end
	for _, t in ipairs(c:GetChildren()) do onToolArrived(c, t) end
	c.ChildAdded:Connect(function(t) onToolArrived(c, t) end)
end
local function hookPlayer(plr)
	hookContainer(plr:FindFirstChildOfClass("Backpack"))
	plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hookContainer(c) end end)
	if plr.Character then hookContainer(plr.Character) end
	plr.CharacterAdded:Connect(hookContainer)
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
Players.PlayerAdded:Connect(hookPlayer)
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hb(m) if m:IsA("Model") then hookContainer(m) end end
	for _, m in ipairs(bots:GetChildren()) do hb(m) end
	bots.ChildAdded:Connect(hb)
	local f = SS:FindFirstChild("BotBackpacks")
	local function hf(folder) if folder:IsA("Folder") then
		-- a bot's backpack folder: tools here belong to the bot whose BotBackpackId matches
		folder.ChildAdded:Connect(function(t) watchTool(t) end)
		for _, t in ipairs(folder:GetChildren()) do watchTool(t) end
	end end
	if not f then f = SS:WaitForChild("BotBackpacks", 600) end
	if f then for _, c in ipairs(f:GetChildren()) do hf(c) end f.ChildAdded:Connect(hf) end
end)

-- ===================== METER ITEMS' EFFECTS =====================
local feathers = {} -- [tool] = { char, root, hum, d, glideBV, lastFlap }
local fans = {} -- [tool] = { char, root, d, fixed, hitOnce, nextPulse, knocker, ownerId }
local botHolds = setmetatable({}, { __mode = "k" }) -- [tool] = token

local function knockerOf(char)
	local plr = Players:GetPlayerFromCharacter(char)
	return plr or char, plr and plr.UserId or 0
end
local function airborne(hum, root)
	return hum.FloorMaterial == Enum.Material.Air
end

local function clearGlide(f)
	if f.glideBV then f.glideBV:Destroy() f.glideBV = nil end
end
local function flap(tool, f, dir)
	local api = meterApi()
	if not api then return false end
	local t = now()
	if f.lastFlap and t - f.lastFlap < (f.d.flapGap or 0.35) then return false end
	local took = api.spend(tool, f.d.flapCost or 20)
	if not took or took <= 0 then return false end
	f.lastFlap = t
	clearGlide(f)
	local up = (f.d.flapSpeed or 50) * math.clamp(took / (f.d.flapCost or 20), 0, 1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFeatherFlap"
	local horiz = Vector3.zero
	if typeof(dir) == "Vector3" then
		local h = Vector3.new(dir.X, 0, dir.Z)
		if h.Magnitude > 0.1 then horiz = h.Unit * 24 end -- (bots aim the flap at their pillar; players steer with the stick)
	end
	bv.MaxForce = horiz.Magnitude > 0 and Vector3.new(4e4, 4e4, 4e4) or Vector3.new(0, 4e4, 0)
	bv.Velocity = horiz + Vector3.new(0, up, 0)
	bv.Parent = f.root
	game:GetService("Debris"):AddItem(bv, 0.18)
	ev:FireAllClients("flap", f.char, took)
	return true
end

local function featherOn(tool, d, char)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then return end
	local f = feathers[tool]
	if not f then
		f = { char = char, root = root, hum = hum, d = d }
		feathers[tool] = f
	end
	-- pressing in the air is a FLAP (and holding keeps gliding); pressing on the ground just readies it (no drain)
	-- (bots flap explicitly through v2Perform, with a direction)
	if not airborne(hum, root) then
		if meterApi() then meterApi().setPaused(tool, true) end
	elseif Players:GetPlayerFromCharacter(char) then
		flap(tool, f)
	end
end
local function featherOff(tool)
	local f = feathers[tool]
	if f then clearGlide(f) feathers[tool] = nil ev:FireAllClients("glide", f.char, false) end
end

local function fanOn(tool, d, char, fixed)
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local knocker, ownerId = knockerOf(char)
	fans[tool] = { char = char, root = root, d = d, fixed = fixed, hitOnce = {}, nextPulse = now(), knocker = knocker, ownerId = ownerId }
	local api = meterApi()
	local left = api and api.value(tool) or 100
	fxAll("gust", d.id, char, (left / 100) * 3, d.range)
end
local function fanOff(tool)
	local fa = fans[tool]
	if fa then fans[tool] = nil fxAll("gustEnd", fa.d.id, fa.char) end
end
-- one pulse of wind = the v229 Wind Fan's gust() maths exactly (cone, falloff, lift), through ItemHandler.push
function ItemsV2.fanPulse(fa)
	local ih = IH()
	local d, char, root = fa.d, fa.char, fa.root
	local look = fa.fixed or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude <= 0.1 then return 0 end
	look = look.Unit
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, d.range + 1.5)) do
		local to = e.root.Position - root.Position
		local f = Vector3.new(to.X, 0, to.Z)
		if f.Magnitude > 0.3 and f.Unit:Dot(look) >= d.coneDot and math.abs(to.Y) < 9 then
			if CombatUtil.isProtected(e.model) then
				if not fa.hitOnce[e.model] then
					fa.hitOnce[e.model] = true
					if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, fa.knocker) end
					fxAll("block", e.root.Position, e.model)
				end
			elseif ih and ih.push then
				local k = math.clamp(f.Magnitude / d.range, 0, 1)
				local power = d.gustMax + (d.gustMin - d.gustMax) * k
				if ih.push(e.root, look:Lerp(f.Unit, 0.35), power, d.lift, fa.knocker) then
					n += 1
					if not fa.hitOnce[e.model] then
						fa.hitOnce[e.model] = true
						fxAll("hit", d.id, e.root.Position, e.model, fa.ownerId, power)
					end
				end
			end
		end
	end
	return n
end

function ItemsV2.onMeterState(tool, d, st)
	local char = tool.Parent
	if st == "active" then
		if d.id == "PhoenixFeather" then featherOn(tool, d, char)
		elseif d.id == "GustFan" then if not fans[tool] then fanOn(tool, d, char, nil) end end
	else
		if d.id == "PhoenixFeather" then featherOff(tool) end
		if d.id == "GustFan" then fanOff(tool) end
		if st == "empty" and not tool:GetAttribute("UsedUp") then
			-- fuel gone: the used-up moment (burns / sputters out in the hand), then the Tool goes
			tool:SetAttribute("UsedUp", true)
			task.delay(0.4, function() if tool.Parent then tool:Destroy() end end)
		end
	end
end

RunService.Heartbeat:Connect(function()
	local t = now()
	local api = meterApi()
	for tool, f in pairs(feathers) do
		if not tool.Parent or tool.Parent ~= f.char or not f.root.Parent or f.hum.Health <= 0 then
			featherOff(tool)
		else
			local vy = f.root.AssemblyLinearVelocity.Y
			local flapping = f.lastFlap and t - f.lastFlap < 0.2
			local gliding = airborne(f.hum, f.root) and (vy < -1 or f.glideBV ~= nil) and not flapping
			if api then api.setPaused(tool, not (gliding or flapping)) end -- drains only while gliding / flapping
			if gliding then
				if not f.glideBV then
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPFeatherGlide"
					bv.MaxForce = Vector3.new(0, 4e4, 0)
					bv.Velocity = Vector3.new(0, -(f.d.fallCap or 9), 0)
					bv.Parent = f.root
					f.glideBV = bv
					ev:FireAllClients("glide", f.char, true)
				end
			elseif f.glideBV and not airborne(f.hum, f.root) then
				clearGlide(f)
				ev:FireAllClients("glide", f.char, false)
			end
		end
	end
	for tool, fa in pairs(fans) do
		if not tool.Parent or tool.Parent ~= fa.char or not fa.root.Parent then
			fanOff(tool)
		elseif t >= fa.nextPulse then
			fa.nextPulse = t + (fa.d.pulse or 0.45)
			pcall(ItemsV2.fanPulse, fa)
		end
	end
end)

-- ===================== BOTS (ItemHandler.v2Perform) =====================
function ItemsV2.v2Perform(key, player, char, knocker, id, a, tool, def)
	if player ~= nil then return false end -- players use their meter items through the meter remote
	local api = meterApi()
	if not api or not char:GetAttribute("IsBot") then return false end
	local st = api.state(tool)
	if def.id == "Shield" then
		local v = api.value(tool) or 0
		if st == "active" or v < ((def.bot and def.bot.minMeter) or 40) then return false end
		local ok = api.start(tool, char)
		if not ok then return false end
		local tok = {}
		botHolds[tool] = tok
		local h = def.bot and def.bot.hold or { 1.5, 2.5 }
		task.delay(ItemsV2.rng:NextNumber(h[1], h[2]), function() if botHolds[tool] == tok then api.stop(tool) end end)
		return true
	elseif def.id == "GustFan" then
		if st == "active" then return false end
		local fixed = nil
		if typeof(a.dir) == "Vector3" then
			local f = Vector3.new(a.dir.X, 0, a.dir.Z)
			if f.Magnitude > 0.1 then fixed = f.Unit end
		end
		local ok = api.start(tool, char)
		if not ok then return false end
		if fans[tool] then fans[tool].fixed = fixed else fanOn(tool, def, char, fixed) end
		local tok = {}
		botHolds[tool] = tok
		local h = def.bot and def.bot.hold or { 1.0, 1.6 }
		task.delay(ItemsV2.rng:NextNumber(h[1], h[2]), function() if botHolds[tool] == tok then api.stop(tool) end end)
		return true
	elseif def.id == "PhoenixFeather" then
		-- BotAI's knock-recovery (the Jetpack branch) calls this with a dir toward its pillar, up to twice ~1 s apart
		if st ~= "active" then
			local ok = api.start(tool, char)
			if not ok then return false end
		end
		local f = feathers[tool]
		if not f then featherOn(tool, def, char) f = feathers[tool] end
		if not f then return false end
		local did = flap(tool, f, a.dir)
		local tok = {}
		botHolds[tool] = tok
		task.delay(2.5, function() if botHolds[tool] == tok and api.state(tool) == "active" then api.stop(tool) end end)
		return did
	end
	return false
end

-- ===================== wiring =====================
task.spawn(function()
	for _ = 1, 600 do
		local ih = IH()
		if ih then ih.v2Perform = ItemsV2.v2Perform return end
		task.wait(0.1)
	end
	warn("[ItemsV2] ItemHandler not found: bots can't use meter items")
end)

ItemsV2.feathers, ItemsV2.fans = feathers, fans
_G.SOPItemsV2 = ItemsV2
return nil
