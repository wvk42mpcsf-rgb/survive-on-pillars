-- MeterItemServer (ServerScriptService Script) — Tab, lane C, Oct 14 2026.
-- Runs every "meter item" (ReplicatedStorage.SOPMeterItem.Items, active when ItemDefs.Items[id].kind == "meter").
-- The client only ASKS (RemoteEvent SOPMeterItemAction: tool, "start" | "stop"); the server owns the meter.
-- SHIELD while raised (all through existing systems, nothing new in knockback):
--   * a ForceField named "SOPShield" (Visible = false) in the character = CombatUtil.isProtected = immune to every push,
--     pull, swap, freeze, slip and launch from every side (the game's existing protection path)
--   * CombatUtil.setMod(hum, "meter_shield", {mult = 0.6, jumpMult = 0.8}) = slower walk, lower jump (the ONE speed system)
--   * character attributes SOPShieldUp + SprintBlocked (sprint refuses), white Highlight outline so everyone SEES it
--   * a blocked hit costs meter: ItemHandler's push() calls CombatUtil.onShieldBlock (1-line patch); 8 %, heavy 15 %
-- Published on the Tool for the client GUI: MeterValue (0-100), MeterState, MeterBrokenLeft, MeterBlockSeq.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

local Meter = require(RS:WaitForChild("SOPMeterItem"))
local CombatUtil = require(SSS:WaitForChild("CombatUtil"))
local AntiCheat = nil
pcall(function() AntiCheat = require(SSS:WaitForChild("AntiCheat", 5)) end)
local ItemDefs = nil
pcall(function()
	local is = RS:FindFirstChild("ItemSystem")
	local m = is and is:WaitForChild("ItemDefs", 5)
	if m then ItemDefs = require(m) end
end)

local remote = RS:FindFirstChild("SOPMeterItemAction")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SOPMeterItemAction"
	remote.Parent = RS
end

local MOD = "meter_shield"
if CombatUtil.SHADE_OK then CombatUtil.SHADE_OK[MOD] = true end -- our own slow is never "harmful" (Sombrero shade)

local meters = setmetatable({}, { __mode = "k" }) -- [Tool] = { m, cfg, id, owner, fx = {}, lastPub, lastBlock = {} }
local live = {} -- tools whose meter is changing (active / recharging / broken) -> ticked

local function now() return os.clock() end

local function cfgFor(tool)
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return nil end
	local id = tool:GetAttribute("ItemId")
	local cfg = Meter.config(id)
	if not cfg then return nil end
	if ItemDefs and ItemDefs.Items and ItemDefs.Items[id] and ItemDefs.Items[id].kind ~= "meter" then return nil end -- old v229 items stay theirs
	return cfg, id
end

local function rec(tool)
	local r = meters[tool]
	if r then return r end
	local cfg, id = cfgFor(tool)
	if not cfg then return nil end
	r = { m = Meter.new(cfg, now()), cfg = cfg, id = id, fx = {}, lastPub = -1, lastBlock = {}, blockSeq = 0 }
	meters[tool] = r
	return r
end

local function publish(tool, r, force)
	local t = now()
	local st = r.m:state(t)
	local pct = math.floor(r.m:percent() * 10 + 0.5) / 10
	if force or st ~= tool:GetAttribute("MeterState") or math.abs(pct - (tool:GetAttribute("MeterValue") or -1)) >= 0.5 or t - r.lastPub > 0.5 then
		r.lastPub = t
		tool:SetAttribute("MeterValue", pct)
		tool:SetAttribute("MeterState", st)
		tool:SetAttribute("MeterBrokenLeft", r.m.brokenUntil and (r.m.brokenUntil - t) or 0)
	end
	if st == "ready" or st == "empty" then live[tool] = nil else live[tool] = true end
end

-- ===== effects of "in use" =====
local function effectsOn(tool, r, char)
	local cfg = r.cfg
	local hum = char:FindFirstChildOfClass("Humanoid")
	r.char = char
	if cfg.protect then
		if not char:FindFirstChild(CombatUtil.SHIELD_NAME) then
			local ff = Instance.new("ForceField")
			ff.Name = CombatUtil.SHIELD_NAME
			ff.Visible = false
			ff:SetAttribute("MeterItem", true)
			ff.Parent = char
			r.fx.ff = ff
		end -- (a Fortify / Sloth shield already there: leave it, never remove it later)
		local h = Instance.new("Highlight")
		h.Name = "SOPMeterHighlight"
		h.FillTransparency = 1
		h.OutlineColor = Color3.new(1, 1, 1)
		h.OutlineTransparency = 0.15
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Parent = char
		r.fx.hl = h
		char:SetAttribute("SOPShieldUp", true)
	end
	if cfg.noSprint then char:SetAttribute("SprintBlocked", true) end
	if hum and (cfg.walkMult or cfg.jumpMult) then
		CombatUtil.setMod(hum, MOD, { mult = cfg.walkMult, jumpMult = cfg.jumpMult })
		r.fx.hum = hum
	end
end

local function effectsOff(tool, r)
	local char = r.char
	if r.fx.ff then r.fx.ff:Destroy() end
	if r.fx.hl then r.fx.hl:Destroy() end
	if r.fx.hum and r.fx.hum.Parent then CombatUtil.clearMod(r.fx.hum, MOD) end
	if char then
		char:SetAttribute("SOPShieldUp", nil)
		char:SetAttribute("SprintBlocked", nil)
	end
	r.fx = {}
	r.char = nil
end

local function stopUse(tool, r)
	r.m:stop(now())
	effectsOff(tool, r)
	publish(tool, r, true)
end

local function ownerOf(tool)
	local char = tool.Parent
	local plr = char and Players:GetPlayerFromCharacter(char)
	return plr, char
end

local function canUse(plr, char)
	if plr:GetAttribute("RoundFrozen") then return false end -- nothing before GO!
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0
end

remote.OnServerEvent:Connect(function(plr, tool, action)
	if AntiCheat and not AntiCheat:isSane(plr) then return end
	if AntiCheat and not AntiCheat:rateLimit(plr, "MeterItem", 20, 1) then return end
	if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return end
	local owner, char = ownerOf(tool)
	if owner ~= plr then return end -- only the tool in YOUR hands
	local r = rec(tool)
	if not r then return end
	if action == "start" then
		if r.m.active or not canUse(plr, char) then return end
		local ok, why = r.m:start(now())
		if ok then effectsOn(tool, r, char) end
		if not ok then tool:SetAttribute("MeterRefused", why) end
		publish(tool, r, true)
	elseif action == "stop" then
		if r.m.active then stopUse(tool, r) end
	end
end)

-- blocked hits (called by ItemHandler's push when the target is protected; see patches/)
CombatUtil.onShieldBlock = function(model, knocker, power, heavy)
	if typeof(model) ~= "Instance" then return end
	local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if not ff or not ff:GetAttribute("MeterItem") then return end -- someone else's shield (Fortify etc.): free
	for tool, r in pairs(meters) do
		if r.m.active and r.char == model then
			local t = now()
			-- one hit = one cost: the push hook and the block effect of the same hit arrive together
			if r.lastBlockT and t - r.lastBlockT < 0.25 then return end
			r.lastBlockT = t
			if heavy == nil and knocker and ItemDefs then -- (ItemsV2) a hit from a Slam Hammer (ItemDefs heavy = true) is heavy
				local kc = typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker) or nil
				if kc and typeof(kc) == "Instance" then
					for _, c in ipairs(kc:GetChildren()) do
						local d = c:IsA("Tool") and ItemDefs.Items[c:GetAttribute("ItemId") or ""]
						if d and d.heavy then heavy = true break end
					end
				end
			end
			if heavy == nil then heavy = type(power) == "number" and power >= (r.cfg.heavyPower or math.huge) end
			local _, ev = r.m:hit(t, heavy)
			r.blockSeq += 1
			tool:SetAttribute("MeterBlockSeq", r.blockSeq)
			if ev then effectsOff(tool, r) end
			publish(tool, r, true)
			return
		end
	end
end

-- tick: only meters that are changing; also drop use when the tool leaves the hand or the body dies
RunService.Heartbeat:Connect(function()
	local t = now()
	for tool in pairs(live) do
		local r = meters[tool]
		if not r or not tool.Parent then
			if r and r.m.active then effectsOff(tool, r) end
			live[tool] = nil
		else
			if r.m.active then
				local _, char = ownerOf(tool)
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if char ~= r.char or not hum or hum.Health <= 0 then
					stopUse(tool, r)
				end
			end
			local ev = r.m:step(t)
			if ev and r.char then effectsOff(tool, r) end
			publish(tool, r, ev ~= nil)
		end
	end
end)

-- a fresh meter shows 100 % the moment the tool exists; leaving the hand while raised lowers it
local function watchTool(tool)
	if not tool:IsA("Tool") then return end
	local r = rec(tool)
	if not r then return end
	publish(tool, r, true)
	tool.AncestryChanged:Connect(function()
		local rr = meters[tool]
		if rr and rr.m.active and rr.char and tool.Parent ~= rr.char then stopUse(tool, rr) end
	end)
end
local function hookContainer(c)
	for _, ch in ipairs(c:GetChildren()) do watchTool(ch) end
	c.ChildAdded:Connect(function(ch) task.defer(watchTool, ch) end)
end
local function hookPlayer(plr)
	local bp = plr:FindFirstChild("Backpack")
	if bp then hookContainer(bp) end
	plr.ChildAdded:Connect(function(c) if c:IsA("Backpack") then hookContainer(c) end end)
	plr.CharacterAdded:Connect(function(ch) hookContainer(ch) end)
	if plr.Character then hookContainer(plr.Character) end
end
Players.PlayerAdded:Connect(hookPlayer)
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end

-- API for the item worker (ItemsV2: refill on a duplicate grant, bots, fuel items' own effects)
local function botOwner(tool)
	local char = tool.Parent
	if typeof(char) ~= "Instance" or not char:IsA("Model") or not char:GetAttribute("IsBot") then return nil end
	return char
end
_G.SOPMeterItem = {
	refill = function(tool) local r = rec(tool) if r then r.m:refill(now()) publish(tool, r, true) end end,
	isActive = function(char) return typeof(char) == "Instance" and char:GetAttribute("SOPShieldUp") == true end,
	percent = function(tool) local r = meters[tool] return r and r.m:percent() or nil end,
	-- (ItemsV2) a BOT raises / lowers the meter item it holds (players use the remote). Returns ok, why.
	start = function(tool, char)
		if typeof(tool) ~= "Instance" or not tool:IsA("Tool") then return false, "tool" end
		local bot = botOwner(tool)
		if not bot or bot ~= char or bot:GetAttribute("Frozen") then return false, "owner" end
		local hum = bot:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return false, "dead" end
		local r = rec(tool)
		if not r then return false, "not meter" end
		if r.m.active then return false, "active" end
		local ok, why = r.m:start(now())
		if ok then effectsOn(tool, r, bot) end
		publish(tool, r, true)
		return ok, why
	end,
	stop = function(tool) local r = meters[tool] if r and r.m.active then stopUse(tool, r) return true end return false end,
	-- (ItemsV2) Phoenix Feather: no drain while held on the ground; a flap costs a lump
	setPaused = function(tool, paused)
		local r = meters[tool]
		if r and (r.m.paused == true) ~= (paused == true) then r.m:setPaused(now(), paused) publish(tool, r, true) end
	end,
	spend = function(tool, amount)
		local r = meters[tool]
		if not r then return 0 end
		local took, ev = r.m:spend(now(), amount)
		if ev and r.char then effectsOff(tool, r) end
		publish(tool, r, true)
		return took, ev
	end,
	state = function(tool) local r = rec(tool) return r and r.m:state(now()) or nil end,
	value = function(tool) local r = rec(tool) if r then r.m:step(now()) end return r and r.m.value or nil end,
}
