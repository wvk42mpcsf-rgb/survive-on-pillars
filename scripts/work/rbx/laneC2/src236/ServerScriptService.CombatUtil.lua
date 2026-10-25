-- CombatUtil (Tab, v43 Oct 10 2026): shared server-side targeting for kit abilities and round items.
-- Bots are part of the real game (Nguyen 10:04 AM Oct 10: "give the items stuff and powers yes"), so every
-- ability/item that hits "other players" now hits bots (Workspace.Bots) too, with the same server-side checks.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CombatUtil = {}

-- Every living fighter except the one whose model is excludeModel.
-- Entry: { model = Model, root = BasePart, hum = Humanoid, player = Player|nil, isBot = bool }
function CombatUtil.getTargets(excludeModel)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local char = p.Character
		if char and char ~= excludeModel and p:GetAttribute("InRound") then
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(list, { model = char, root = root, hum = hum, player = p, isBot = false })
			end
		end
	end
	local bots = Workspace:FindFirstChild("Bots")
	if bots then
		for _, m in ipairs(bots:GetChildren()) do
			if m:IsA("Model") and m ~= excludeModel then
				local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				local hum = m:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					table.insert(list, { model = m, root = root, hum = hum, player = nil, isBot = true })
				end
			end
		end
	end
	return list
end

-- All targets within radius of pos (optional filter(entry) -> bool).
function CombatUtil.inRadius(pos, excludeModel, radius, filter)
	local out = {}
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		if (e.root.Position - pos).Magnitude <= radius and (not filter or filter(e)) then table.insert(out, e) end
	end
	return out
end

-- Nearest target strictly closer than maxDist (optional filter). Returns entry, distance.
function CombatUtil.nearest(pos, excludeModel, maxDist, filter)
	local best, bestD = nil, maxDist
	for _, e in ipairs(CombatUtil.getTargets(excludeModel)) do
		local d = (e.root.Position - pos).Magnitude
		if d < bestD and (not filter or filter(e)) then best, bestD = e, d end
	end
	return best, bestD
end

-- ===== v44: protection (Shield item, Builderman Fortify, Sloth hibernation) =====
-- Our own shields are ForceFields named SHIELD_NAME (so a spawn ForceField doesn't count). A protected fighter is
-- immune to knockback, pull, swap, freeze, slow and Judas while it lasts.
CombatUtil.SHIELD_NAME = "SOPShield"
function CombatUtil.isProtected(model)
	if not model then return false end
	if model:FindFirstChild(CombatUtil.SHIELD_NAME) then return true end
	if model:GetAttribute("SlothImmune") then return true end
	local p = Players:GetPlayerFromCharacter(model)
	if p and p:GetAttribute("SlothImmune") then return true end
	return false
end
function CombatUtil.notProtected(e) return not CombatUtil.isProtected(e.model) end
-- add a visible shield for `duration` seconds (refreshes an existing one)
function CombatUtil.addShield(model, duration)
	local ff = model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if not ff then
		ff = Instance.new("ForceField")
		ff.Name = CombatUtil.SHIELD_NAME
		ff.Visible = true
		ff.Parent = model
	end
	local token = {}
	CombatUtil._shieldTok = CombatUtil._shieldTok or setmetatable({}, { __mode = "k" })
	CombatUtil._shieldTok[ff] = token
	task.delay(duration, function()
		if CombatUtil._shieldTok[ff] == token and ff.Parent then ff:Destroy() end
	end)
	return ff
end

-- ===== v44: ONE speed system =====
-- Every speed/jump effect is a named, timed modifier on the Humanoid. The base WalkSpeed/JumpPower is captured when the first
-- modifier starts and restored when the last one ends, so effects can never overwrite each other's "saved" speed.
-- Speed = (base + sum of add) * product of mult; slows (mult < 1) never go below MIN_SLOWED; any freeze = 0.
-- Re-applying an active modifier refreshes its own timer (no stacking of the same effect); a freeze can't be extended.
CombatUtil.MIN_SLOWED = 6
local S = setmetatable({}, { __mode = "k" }) -- [Humanoid] = { base, baseJump, mods = { [id] = { spec, untilT, token } }, anchoredRoot }

local function recompute(hum)
	local st = S[hum]
	if not st then return end
	local n = 0
	for _ in pairs(st.mods) do n += 1 end
	if n == 0 then
		if hum.Parent then
			hum.WalkSpeed = st.base
			hum.JumpPower = st.baseJump
			if st.baseJumpH then hum.JumpHeight = st.baseJumpH end -- v96: Energy Drink (jumpMult) restores the jump height
			if st.platformStand then hum.PlatformStand = false end
		end
		if st.anchoredRoot and st.anchoredRoot.Parent then st.anchoredRoot.Anchored = false end
		S[hum] = nil
		hum:SetAttribute("SOP_SpeedMods", nil)
		return
	end
	local add, mult, jumpAdd, freeze, noJump, anchor, slowed, pstand = 0, 1, 0, false, false, nil, false, false
	local jumpMult = 1 -- v96: height multiplier (players use JumpHeight: StarterPlayer.CharacterUseJumpPower is false)
	for _, m in pairs(st.mods) do
		local s = m.spec
		add += s.add or 0
		if s.mult then mult *= s.mult if s.mult < 1 then slowed = true end end
		jumpAdd += s.jumpAdd or 0
		if s.jumpMult then jumpMult *= s.jumpMult end
		if s.freeze then freeze = true end
		if s.noJump then noJump = true end
		if s.anchor then anchor = s.anchor end
		if s.platformStand then pstand = true end
	end
	local speed = (st.base + add) * mult
	if slowed then speed = math.max(CombatUtil.MIN_SLOWED, speed) end
	if freeze then speed = 0 end
	hum.WalkSpeed = speed
	hum.JumpPower = noJump and 0 or ((st.baseJump + jumpAdd) * math.sqrt(jumpMult))
	if st.baseJumpH then hum.JumpHeight = st.baseJumpH * jumpMult end
	if pstand then hum.PlatformStand = true st.platformStand = true
	elseif st.platformStand then hum.PlatformStand = false st.platformStand = false end
	if anchor and anchor.Parent then
		anchor.Anchored = true
		st.anchoredRoot = anchor
	elseif st.anchoredRoot then
		if st.anchoredRoot.Parent then st.anchoredRoot.Anchored = false end
		st.anchoredRoot = nil
	end
	hum:SetAttribute("SOP_SpeedMods", n)
end

-- spec: { add = n, mult = n, jumpAdd = n, jumpMult = n (v96, jump height x), freeze = bool, noJump = bool, anchor = BasePart, platformStand = bool, noExtend = bool }
-- duration nil = until clearMod. Returns false if refused (noExtend while active).
function CombatUtil.setMod(hum, id, spec, duration)
	if not hum or not hum.Parent then return false end
	do -- v163 Sombrero: siesta shade, nothing harmful sticks
		local ch = hum.Parent
		if ch and (ch:GetAttribute("SOPShadeUntil") or 0) > os.clock() and not CombatUtil.SHADE_OK[id]
			and (spec.freeze or spec.noJump or spec.platformStand or (spec.mult and spec.mult < 1)) then
			if CombatUtil.onShadeBlock then pcall(CombatUtil.onShadeBlock, ch, id) end
			return false
		end
	end
	local st = S[hum]
	if not st then
		st = { base = hum.WalkSpeed, baseJump = hum.JumpPower, baseJumpH = hum.JumpHeight, mods = {} }
		S[hum] = st
	end
	local existing = st.mods[id]
	if existing and spec.noExtend then return false end
	local token = {}
	st.mods[id] = { spec = spec, token = token }
	recompute(hum)
	if duration then
		task.delay(duration, function()
			local s2 = S[hum]
			if s2 and s2.mods[id] and s2.mods[id].token == token then
				s2.mods[id] = nil
				recompute(hum)
			end
		end)
	end
	return true
end
CombatUtil.SHADE_OK = { item_burrow = true, item_hat = true } -- (your own freezes: digging, hiding in the hat)
-- v163 Sombrero: drop every harmful modifier already on this humanoid
function CombatUtil.clearBad(hum)
	local st = hum and S[hum]
	if not st then return 0 end
	local n = 0
	for id, m in pairs(st.mods) do
		local sp = m.spec
		if not CombatUtil.SHADE_OK[id] and (sp.freeze or sp.noJump or sp.platformStand or (sp.mult and sp.mult < 1)) then st.mods[id] = nil n += 1 end
	end
	if n > 0 then recompute(hum) end
	return n
end
function CombatUtil.clearMod(hum, id)
	local st = hum and S[hum]
	if st and st.mods[id] then st.mods[id] = nil recompute(hum) end
end
function CombatUtil.hasMod(hum, id) local st = hum and S[hum] return st ~= nil and st.mods[id] ~= nil end
function CombatUtil.hasAnyMod(hum) return hum ~= nil and S[hum] ~= nil end
-- the WalkSpeed this humanoid returns to when every modifier has ended
function CombatUtil.baseSpeed(hum) local st = S[hum] return st and st.base or hum.WalkSpeed end
-- if something else legitimately changes the base (e.g. a kit is applied), record it
function CombatUtil.setBase(hum, speed, jump)
	local st = S[hum]
	if st then if speed then st.base = speed end if jump then st.baseJump = jump end recompute(hum)
	else if speed then hum.WalkSpeed = speed end if jump then hum.JumpPower = jump end end
end
-- drop every modifier now (round reset): unanchor what we anchored, leave WalkSpeed to the caller
function CombatUtil.clearAll(hum)
	local st = hum and S[hum]
	if not st then return end
	S[hum] = nil
	if st.anchoredRoot and st.anchoredRoot.Parent then st.anchoredRoot.Anchored = false end
	if st.platformStand and hum.Parent then hum.PlatformStand = false end
	hum:SetAttribute("SOP_SpeedMods", nil)
end
-- freeze: speed 0 + anchored root for `duration`; refused while already frozen (stacks never extend a freeze)
function CombatUtil.freeze(hum, root, duration)
	return CombatUtil.setMod(hum, "freeze", { freeze = true, anchor = root, noExtend = true }, duration)
end

-- v67 (Nguyen OK'd 3:27 PM Oct 10: "do Tank"): Tank is really heavy now. Every knockback/pull/launch velocity applied to
-- someone else goes through this scale: 0.65 (35% less) for a player whose kit is Tank, 1 for everyone else (bots have no kit).
CombatUtil.TANK_KNOCKBACK = 0.65
function CombatUtil.knockbackScale(model)
	local pl = model and Players:GetPlayerFromCharacter(model)
	if pl and pl:GetAttribute("CurrentKit") == "Tank" then return CombatUtil.TANK_KNOCKBACK end
	return 1
end

-- ===== v200 SELF-AFFECT (work/rbx/SELF-AFFECT-PLAN.md) =====
-- An item flagged in ItemDefs.SelfAffect can catch its own owner. These helpers return what to pass as excludeModel:
-- the owner (still immune) or nil (everyone, owner included). Items without the flag get exactly the old answer.
CombatUtil.SELF_GRACE = 1.0 -- s after placing before a placed thing can catch its owner (ItemDefs.SelfGrace)
CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX = 4, 12 -- studs the owner must get away from it once
CombatUtil.SELF_MIN_FLIGHT = 0.06 -- a shot that bursts on its first frames (released into a wall / your feet) never catches the thrower
function CombatUtil.selfLeaveR(e)
	if e.selfLeaveR then return e.selfLeaveR end
	local d = e.def or {}
	if d.selfLeaveR then return d.selfLeaveR end
	local p = d.place or d
	local r = p.radius or p.trigger or p.reach or p.range or p.popR or p.wallR or 4.5
	if type(r) ~= "number" then r = 4.5 end
	return math.clamp(r + 1.5, CombatUtil.SELF_LEAVE_MIN, CombatUtil.SELF_LEAVE_MAX)
end
-- placed / zone entry e = { owner, def, t0, pos [, selfLeaveR] }: who to leave out right now.
-- Stepping out during the first second counts too; a chaser ("hunter") runs off after enemies, so it only has the 1 s grace.
function CombatUtil.selfEx(e)
	if not e then return nil end
	local owner = e.owner
	local sa = e.def and e.def.selfAffect
	if not sa or not owner then return owner end
	if e.ownerFree then return nil end
	local lr = sa == "hunter" and 0 or CombatUtil.selfLeaveR(e)
	if lr > 0 and not e.ownerLeft then
		local r = owner.Parent and owner:FindFirstChild("HumanoidRootPart")
		local pos = e.pos
		if not r or typeof(pos) ~= "Vector3" then
			e.ownerLeft = true
		else
			local d = r.Position - pos
			if Vector3.new(d.X, 0, d.Z).Magnitude > lr then e.ownerLeft = true end
		end
	end
	if os.clock() - (e.t0 or 0) < (e.def.selfGrace or CombatUtil.SELF_GRACE) then return owner end
	if lr <= 0 or e.ownerLeft then e.ownerFree = true return nil end
	return owner -- still standing in it since it was placed: it waits until they've stepped out once
end
-- a self-made zone (Coconut palm, Thermos column, Corn kernels, glue, caltrops): the same rule as a placed thing
function CombatUtil.selfZone(owner, def, pos, t0, leaveR)
	return { owner = owner, def = def, pos = pos, t0 = t0 or os.clock(), selfLeaveR = leaveR }
end
-- projectile pr: the area part of a shot/throw (the direct hit still never hits the shooter)
function CombatUtil.blastEx(pr)
	if not pr then return nil end
	local sa = pr.def and pr.def.selfAffect
	if (sa == "blast" or sa == "grace") and os.clock() - (pr.t0 or 0) > CombatUtil.SELF_MIN_FLIGHT then return nil end
	return pr.shooter
end
-- an area the user makes away from themselves (Dynamite boom, Snowflake beams, Tambourine skips, Ladder)
function CombatUtil.selfBlast(def, char)
	if def and def.selfAffect == "blast" then return nil end
	return char
end
-- true when `knocker` (a Player or a fighter Model) is the fighter `model` itself: no credit for hitting yourself
function CombatUtil.isSelfKnock(model, knocker)
	if not model or not knocker or typeof(knocker) ~= "Instance" then return false end
	if knocker == model then return true end
	return knocker:IsA("Player") and knocker.Character == model
end

return CombatUtil
