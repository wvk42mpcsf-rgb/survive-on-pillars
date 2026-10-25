-- ItemHandler (Tab, v96 ITEM OVERHAUL, Oct 12 2026). Nguyen 8:18 PM Oct 11: delete the old items, keep Shield + Swapper,
-- Speed Boost -> Energy Drink, new cliche balanced items, a BedWars-style aiming system and real melee.
-- Server side of every round item. Items are defined in ReplicatedStorage.ItemSystem.ItemDefs; this script validates and
-- performs them for players (ItemRemotes.ItemAction) and bots (SSS.BotUseItem, same code path, same checks).
--  * charge/throw items fire a server-simulated projectile on the shared Ballistics path; hits are decided HERE
--    (spherecast along the path) and clients only draw it (ItemRemotes.ItemFX).
--  * melee swings are checked here: range + a front arc from the attacker's root, max targets, cooldown.
--  * every push goes through push(): KnockTag credit (LastKnocker), Shield/Fortify/Sloth immunity, Tank 35% less.
-- Old v95 ItemHandler = TEST-v95backup.rbxl (rollback).
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local SSS = game:GetService("ServerScriptService")
local AntiCheat = require(SSS:WaitForChild("AntiCheat", 5))
local KnockTag = require(SSS:WaitForChild("KnockTag", 5))
local CombatUtil = require(SSS:WaitForChild("CombatUtil", 5))
do -- v200 self-affect: an item that catches its own owner never tags them with their own knock (no self kill credit)
	local KT = KnockTag
	KnockTag = setmetatable({ tag = function(self, model, knocker)
		if CombatUtil.isSelfKnock(model, knocker) then return end
		return KT.tag(KT, model, knocker)
	end }, { __index = KT })
end
local ItemSystem = RS:WaitForChild("ItemSystem", 10)
local Defs = require(ItemSystem:WaitForChild("ItemDefs"))
local Ballistics = require(ItemSystem:WaitForChild("Ballistics"))

local function remote(parent, name, class)
	local r = parent:FindFirstChild(name)
	if not r then r = Instance.new(class or "RemoteEvent") r.Name = name r.Parent = parent end
	return r
end
local remotes = RS:FindFirstChild("ItemRemotes")
if not remotes then remotes = Instance.new("Folder") remotes.Name = "ItemRemotes" remotes.Parent = RS end
local actionEvent = remote(remotes, "ItemAction")
local fxEvent = remote(remotes, "ItemFX")
do -- [lane C] meter item: every "block" effect the server shows is a blocked hit, so a raised Shield pays meter for it
	local realFx = fxEvent
	fxEvent = {
		FireAllClients = function(_, kind, a, b, ...)
			if kind == "block" and CombatUtil.onShieldBlock and typeof(b) == "Instance" then pcall(CombatUtil.onShieldBlock, b, nil, nil) end
			return realFx:FireAllClients(kind, a, b, ...)
		end,
		FireClient = function(_, ...) return realFx:FireClient(...) end,
	}
end
local cooldownEvent = remote(RS, "ItemCooldown")
local usedEvent = remote(RS, "ItemUsed")

local ItemHandler = {}
ItemHandler.lastBy = setmetatable({}, { __mode = "k" }) -- v142 Karma Bell: who knocked whom last
local WATER_Y = -1 -- WaterDeath's water line (projectiles splash there; no pearl teleports into it)
local lastUse = {}      -- [key][id] = os.clock()
local chargeStart = {}  -- [key][id] = os.clock()
local swingCount = {}   -- [key] = n
local stats = { uses = 0, hits = 0, projectiles = 0 }

-- a Vector3 from a client is only used if every component is a real, sane number (NaN / inf / huge never get through)
local function finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

local function fighterOf(part)
	local m = part
	while m and m ~= Workspace do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then return m end
		m = m.Parent
	end
	return nil
end

local function isFighter(model)
	if not model then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then return pl:GetAttribute("InRound") == true end
	local bots = Workspace:FindFirstChild("Bots")
	return bots ~= nil and model.Parent == bots
end

-- the game's standard push (same numbers as the old knockback(): 0.4 s BodyVelocity, MaxForce 1e5, P 3000)
local function push(targetRoot, dir, power, lift, knocker, ignoreShield)
	if not targetRoot or not targetRoot.Parent then return false end
	local model = targetRoot.Parent
	if knocker and CombatUtil.isSelfKnock(model, knocker) then knocker = nil end -- v200: your own trap/blast got you: no credit, no tag
	if CombatUtil.isProtected(model) then
		-- v134: the Paper Airplane sneaks past a raised Shield, but never past other immunity
		local onlyShield = ignoreShield and model:FindFirstChild(CombatUtil.SHIELD_NAME) and not model:GetAttribute("SlothImmune")
			and not (Players:GetPlayerFromCharacter(model) and Players:GetPlayerFromCharacter(model):GetAttribute("SlothImmune"))
		if not onlyShield and CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, knocker, power) end -- [lane C] meter item: a blocked hit costs Shield meter
		if not onlyShield then return false end
	end
	if knocker then KnockTag:tag(model, knocker) end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	do -- v147 Magic Wand: a hexed fighter's hits backfire onto themselves
		local hc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if hc and hc ~= model and typeof(hc) == "Instance" and hc:IsA("Model") and (hc:GetAttribute("SOPHexUntil") or 0) > os.clock() and not ItemHandler._hexing then
			local hr = hc:FindFirstChild("HumanoidRootPart")
			if hr then
				ItemHandler._hexing = true
				local ok2 = pcall(push, hr, -dir, power, lift, ItemHandler.hexBy and ItemHandler.hexBy[hc] or nil)
				ItemHandler._hexing = false
				fxEvent:FireAllClients("backfire", hc, hr.Position)
				return false
			end
		end
	end
	do -- v155 Cuckoo Clock: while the clock is wound, your hits are BOOKED and land later, all at once
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPCuckooUntil") or 0) > os.clock()
			and not ItemHandler._cuckooing and ItemHandler.cuckooBook and ItemHandler.cuckooBook(kc, model, dir, power, lift, knocker) then
			return true
		end
	end
	if (model:GetAttribute("SOPSpinUntil") or 0) > os.clock() and not ItemHandler._spinning then -- v157 Ice Skate: pirouette, hits from close by spin the attacker away
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		local kr = kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and kc:FindFirstChild("HumanoidRootPart")
		if kr and (kr.Position - targetRoot.Position).Magnitude <= (model:GetAttribute("SOPSpinRange") or 14) then
			ItemHandler._spinning = true
			local away = kr.Position - targetRoot.Position
			pcall(push, kr, Vector3.new(away.X, 0, away.Z), math.abs(power) * (model:GetAttribute("SOPSpinMult") or 1.2), 0.5, Players:GetPlayerFromCharacter(model) or model)
			ItemHandler._spinning = false
			fxEvent:FireAllClients("spinCounter", model, kc, kr.Position)
			return false
		end
	end
	if (model:GetAttribute("SOPBurrowUntil") or 0) > os.clock() then return false end -- v149 Shovel: underground
	if (model:GetAttribute("SOPPreyUntil") or 0) > os.clock() and ItemHandler.preyBy and ItemHandler.preyBy[model] then -- v152 Pumpkin: only the hunter can hit their prey
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc ~= ItemHandler.preyBy[model] then return false end
	end
	if (model:GetAttribute("SOPHoverUntil") or 0) > os.clock() and ItemHandler.hoverOff then ItemHandler.hoverOff(model) end -- v172 Hoverboard: a hit knocks you off
	if (model:GetAttribute("SOPRollUntil") or 0) > os.clock() then return false end -- v169 Kayak Paddle: mid-roll, untouchable
	if (model:GetAttribute("SOPWellUntil") or 0) > os.clock() then return false end -- v169 Wishing Well: down the well
	if (model:GetAttribute("SOPIglooUntil") or 0) > os.clock() then return false end -- v167 Igloo: sealed inside, untouchable
	if (model:GetAttribute("SOPForwardUntil") or 0) > os.clock() and (model:GetAttribute("SOPForwardLeft") or 0) > 0 and not ItemHandler._forwarding and ItemHandler.forwardHit and ItemHandler.forwardHit(model, dir, power, lift, knocker) then return false end -- v168 Rotary Phone: call forwarding
	if (model:GetAttribute("SOPHatUntil") or 0) > os.clock() then return false end -- v148 Top Hat: hidden in the hat
	if ItemHandler.teddyOf and ItemHandler.teddyOf[model] and ItemHandler.teddySwap and ItemHandler.teddySwap(model, flat, power, knocker) then return false end -- v150 Teddy Bear: substitute
	if (model:GetAttribute("SOPForesightUntil") or 0) > os.clock() and ItemHandler.foresightDodge and ItemHandler.foresightDodge(model, dir, knocker) then return false end -- v145 Crystal Ball
	if knocker and typeof(knocker) == "Instance" then -- v142 Karma Bell
		local kc = knocker:IsA("Player") and knocker.Character or knocker
		if kc and kc ~= model then ItemHandler.lastBy[model] = { kc = kc, t = os.clock() } end
	end
	do -- v173 Stopwatch: TIME BANK, your hits are banked (no knock yet) and all land at once at the DING
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPBankUntil") or 0) > os.clock() and not ItemHandler._banking and ItemHandler.bankHit then
			if ItemHandler.bankHit(kc, model, targetRoot, flat, power, lift, knocker) then return false end
		end
	end
	if (model:GetAttribute("SOPPuppetUntil") or 0) > os.clock() and ItemHandler.puppetFree then ItemHandler.puppetFree(model, targetRoot) end -- v173 Magic Lamp: a hit knocks the puppet free
	if (model:GetAttribute("SOPLitUntil") or 0) > os.clock() and not ItemHandler._lit and ItemHandler.litBurst then -- v169 Paper Lantern: a hit on them bursts sparks on everyone near them
		ItemHandler._lit = true
		pcall(ItemHandler.litBurst, model, targetRoot)
		ItemHandler._lit = false
	end
	do -- v168 Gramophone: while your record plays, every hit you land ECHOES 1.2 s later at 0.7x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPEchoUntil") or 0) > os.clock() and not ItemHandler._echoing then
			local gen = ItemHandler.roundGen
			local mult = kc:GetAttribute("SOPEchoMult") or 0.7
			task.delay(kc:GetAttribute("SOPEchoDelay") or 1.2, function()
				if ItemHandler.roundGen ~= gen or not targetRoot.Parent then return end
				ItemHandler._echoing = true
				local okE, landed = pcall(push, targetRoot, dir, power * mult, lift, knocker)
				ItemHandler._echoing = false
				if okE and landed then fxEvent:FireAllClients("echoHit", kc, model, targetRoot.Position) end
			end)
		end
	end
	do -- v160 Dartboard: while your board is up, your hits fly AT the board
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPDartUntil") or 0) > os.clock() and ItemHandler.dartAim then
			local nd = ItemHandler.dartAim(kc, model, targetRoot)
			if nd then flat = nd end
		end
	end
	if (model:GetAttribute("SOPOffCourseUntil") or 0) > os.clock() and flat.Magnitude > 1e-3 then -- v178 Compass: OFF COURSE, hits on them are turned 90 deg
		local sgn = math.random() < 0.5 and -1 or 1
		flat = Vector3.new(-flat.Z * sgn, 0, flat.X * sgn)
		fxEvent:FireAllClients("offCourse", model, targetRoot.Position, flat.Unit)
	end
	if flat.Magnitude < 1e-3 or flat.X ~= flat.X then flat = Vector3.new(1, 0, 0) end
	flat = flat.Unit
	local s = CombatUtil.knockbackScale(model) -- v67: Tank takes 35% less
	if (model:GetAttribute("SOPKnockVulnUntil") or 0) > os.clock() then -- v113: shrunk by the Shrink Ray
		s *= math.clamp(model:GetAttribute("SOPKnockVuln") or 1, 1, 2)
	end
	do -- v185 Gavel: remember who last hit each player (for VERDICT)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") then
			ItemHandler.lastHitBy = ItemHandler.lastHitBy or setmetatable({}, { __mode = "k" })
			ItemHandler.lastHitBy[model] = { m = kc, t = os.clock() }
		end
	end
	if (model:GetAttribute("SOPThermalUntil") or 0) > os.clock() then -- v190 Thermos THERMAL: floating in hot air, hits go 1.4x
		s *= 1.4
		fxEvent:FireAllClients("thermalHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPBlubberUntil") or 0) > os.clock() then -- v188 Walrus BLUBBER: hits barely move a blubbery walrus
		s *= math.clamp(model:GetAttribute("SOPBlubberMult") or 0.4, 0.2, 1)
		fxEvent:FireAllClients("blubberWobble", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPCrepeUntil") or 0) > os.clock() then -- v187 Pancake ROLL-UP: rolled up, they roll along the ground 1.5x
		s *= math.clamp(model:GetAttribute("SOPCrepeMult") or 1.5, 1, 2)
		lift = (lift or 0) * 0.3
		fxEvent:FireAllClients("crepeHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPPaperUntil") or 0) > os.clock() then -- v185 Paper Fan PAPER-LIGHT: paper flies 1.6x as far
		s *= math.clamp(model:GetAttribute("SOPPaperMult") or 1.6, 1, 2)
		fxEvent:FireAllClients("paperHit", model, targetRoot.Position)
	end
	if (model:GetAttribute("SOPSweetUntil") or 0) > os.clock() then -- v184 Gumdrop SWEET SPOT: hits from behind (pushing them the way they face) 2x, from the front 0.6x
		local lk = targetRoot.CFrame.LookVector
		local fl = Vector3.new(lk.X, 0, lk.Z)
		if fl.Magnitude > 0.1 then
			local behind = flat:Dot(fl.Unit) > 0.3
			s *= behind and math.clamp(model:GetAttribute("SOPSweetMult") or 2, 1, 2.5) or math.clamp(model:GetAttribute("SOPSweetFront") or 0.6, 0.3, 1)
			fxEvent:FireAllClients("sweetHit", model, targetRoot.Position, behind)
		end
	end
	if (model:GetAttribute("SOPFrozenUntil") or 0) > os.clock() then -- v115: frozen by the Freeze Ray: the hit shatters the ice
		s *= math.clamp(model:GetAttribute("SOPShatter") or 1.4, 1, 2)
		model:SetAttribute("SOPFrozenUntil", nil)
		local hm = model:FindFirstChildOfClass("Humanoid")
		if hm then CombatUtil.clearMod(hm, "item_freeze") end
		fxEvent:FireAllClients("shatter", model)
	end
	if (model:GetAttribute("SOPKnockResistUntil") or 0) > os.clock() then -- v103: Golden Apple
		s *= math.clamp(model:GetAttribute("SOPKnockResist") or 1, 0.2, 1)
	end
	local gummed = (model:GetAttribute("SOPGumUntil") or 0) > os.clock() -- v121 Bubblegum: half knock while the bubble holds
	if gummed then s *= 0.5 end
	if (model:GetAttribute("SOPSpongeUntil") or 0) > os.clock() and ItemHandler.spongeSoak then s *= ItemHandler.spongeSoak(model) end -- v135 Sponge
	if (model:GetAttribute("SOPGrowUntil") or 0) > os.clock() then s *= 0.6 end -- v125 Super Mushroom: a giant barely budges
	do -- v125: a giant's hits send you 1.3x as far
		local kc = knocker and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and (kc:GetAttribute("SOPGrowUntil") or 0) > os.clock() then s *= 1.3 end
	end
	if (model:GetAttribute("SOPSunUntil") or 0) > os.clock() then s *= 0.7 end -- v145 Sunflower: hits on you 0.7x
	if (model:GetAttribute("SOPPreyUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPPreyMult") or 1.6, 1, 2) end -- v152 Pumpkin: the hunter's hits
	if (model:GetAttribute("SOPFlatUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPFlatMult") or 1.7, 1, 2) end -- v152 Paint Roller: flat and light
	if (model:GetAttribute("SOPMarkedUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPMarkMult") or 1.4, 1, 2) end -- v148 Spyglass
	do -- v176 Shuriken BACKSTAB / Easel PAINT BY NUMBERS
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") then
			if (kc:GetAttribute("SOPBackstabUntil") or 0) > os.clock() then
				kc:SetAttribute("SOPBackstabUntil", nil)
				s *= kc:GetAttribute("SOPBackstabMult") or 1.8
				fxEvent:FireAllClients("backstab", kc, model, targetRoot.Position)
			end
			if (kc:GetAttribute("SOPNumbersUntil") or 0) > os.clock() and ItemHandler.numbersHit then
				s *= ItemHandler.numbersHit(kc, model, targetRoot)
			end
		end
	end
	do -- v173 Horseshoe: LUCKY STREAK, every hit in a row +25% (up to 2x); getting hit yourself breaks the streak
		if (model:GetAttribute("SOPStreakUntil") or 0) > os.clock() and (model:GetAttribute("SOPStreak") or 0) > 0 then
			model:SetAttribute("SOPStreak", 0)
			fxEvent:FireAllClients("streakLost", model, targetRoot.Position)
		end
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPStreakUntil") or 0) > os.clock() then
			local n = kc:GetAttribute("SOPStreak") or 0
			s *= math.min(kc:GetAttribute("SOPStreakCap") or 2, 1 + n * (kc:GetAttribute("SOPStreakStep") or 0.25))
			kc:SetAttribute("SOPStreak", n + 1)
			fxEvent:FireAllClients("streakHit", kc, targetRoot.Position, n + 1)
		end
	end
	do -- v172 Telescope: LONG SHOT, the farther your hit lands from you, the harder (up to x2)
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPLongShotUntil") or 0) > os.clock() then
			local kr = kc:FindFirstChild("HumanoidRootPart")
			if kr then s *= math.clamp(1 + (kr.Position - targetRoot.Position).Magnitude / (kc:GetAttribute("SOPLongShotPer") or 40), 1, 2) end
		end
	end
	do -- v165 Maracas: on the beat x1.8, off the beat x0.85
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPRhythmUntil") or 0) > os.clock() then
			local beat = 0.6
			local ph = (os.clock() - (kc:GetAttribute("SOPRhythmT0") or 0)) % beat
			if ph <= 0.15 or ph >= beat - 0.15 then
				s *= 1.8
				fxEvent:FireAllClients("onBeat", kc, targetRoot.Position)
			else
				s *= 0.85
			end
		end
	end
	do -- v164 Treasure Map: gold rush, the next 3 hits knock 1.6x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPGoldUntil") or 0) > os.clock() and (kc:GetAttribute("SOPGoldHits") or 0) > 0 then
			s *= math.clamp(kc:GetAttribute("SOPGoldMult") or 1.6, 1, 2)
			local n = (kc:GetAttribute("SOPGoldHits") or 1) - 1
			kc:SetAttribute("SOPGoldHits", n)
			if n <= 0 then kc:SetAttribute("SOPGoldUntil", nil) end
			fxEvent:FireAllClients("goldHit", kc, targetRoot.Position, n)
		end
	end
	do -- v163 Harmonica: the blues, your hits knock half as far
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPBluesUntil") or 0) > os.clock() then
			s *= math.clamp(kc:GetAttribute("SOPBluesMult") or 0.5, 0.2, 1)
		end
	end
	do -- v145 Sunflower: your hits 1.35x
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and (kc:GetAttribute("SOPSunUntil") or 0) > os.clock() then s *= 1.35 end
	end
	do -- v150 Foam Finger: GO TEAM, every hit you land pumps the crowd up
		local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
		if kc and kc ~= model and typeof(kc) == "Instance" and kc:IsA("Model") and (kc:GetAttribute("SOPHypeUntil") or 0) > os.clock() then
			local hy = kc:GetAttribute("SOPHype") or 0
			s *= 1 + 0.2 * math.min(hy, 5)
			kc:SetAttribute("SOPHype", math.min(hy + 1, 5))
			fxEvent:FireAllClients("hype", kc, math.min(hy + 1, 5))
		end
	end
	if (model:GetAttribute("SOPSleepUntil") or 0) > os.clock() and ItemHandler.wakeUp then s *= ItemHandler.wakeUp(model) end -- v145 Pillow: woken up flying
	if (model:GetAttribute("SOPFloatyUntil") or 0) > os.clock() then s *= math.clamp(model:GetAttribute("SOPFloatyMult") or 1.35, 1, 2) end -- v122 Gravity Remote
	if (model:GetAttribute("SOPLayersUntil") or 0) > os.clock() and (model:GetAttribute("SOPLayers") or 0) > 0 then -- v155 Sandwich: a layer takes the hit
		local n = (model:GetAttribute("SOPLayers") or 1) - 1
		model:SetAttribute("SOPLayers", n)
		if n <= 0 then model:SetAttribute("SOPLayersUntil", nil) end
		s *= math.clamp(model:GetAttribute("SOPLayerAbsorb") or 0.35, 0.1, 1)
		fxEvent:FireAllClients("layerOff", model, n, flat)
	end
	local old = targetRoot:FindFirstChild("SOPItemKnock")
	if old then old:Destroy() end
	-- v108: a hit mid Jump Pad launch takes over the flight (the pad's carry would otherwise fight the knock)
	for _, n in ipairs({ "SOPPadFwd", "SOPPadUp", "SOPGrapple", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPBalloon", "SOPCarpet", "SOPKite", "SOPFear", "SOPIceSlide", "SOPPogoUp", "SOPTrampUp", "SOPRocketUp", "SOPRocketDive", "SOPBalloonFall", "SOPJet", "SOPUmbrella", "SOPVacuum", "SOPLure", "SOPRecoil", "SOPDizzy", "SOPDance", "SOPDough", "SOPPuff", "SOPUfo", "SOPChute", "SOPCheese", "SOPMimic", "SOPSlimeHop", "SOPFrosting", "SOPDryer", "SOPSpike", "SOPWhirl", "SOPHypno", "SOPKnight", "SOPRobot", "SOPBelt", "SOPFoamJet", "SOPBoard", "SOPWave", "SOPHotAir", "SOPSkyFloat", "SOPSkyUp", "SOPSugar", "SOPOom", "SOPTentacle", "SOPHamBounce", "SOPTrain", "SOPYarn", "SOPDartStick", "SOPHose", "SOPFrogHop", "SOPFling", "SOPTongue", "SOPEagle", "SOPIgloo", "SOPWindsock", "SOPPluck", "SOPPinned", "SOPSweep", "SOPMosh", "SOPWell", "SOPKayak", "SOPSnowball", "SOPTraffic", "SOPPendulum", "SOPSimon", "SOPSled", "SOPPassenger", "SOPPuppet", "SOPHula", "SOPRumble", "SOPFetch", "SOPAbacus", "SOPCourt", "SOPPolar", "SOPConga", "SOPHammock", "SOPNip", "SOPPianoRide", "SOPKnot", "SOPZip", "SOPMelody", "SOPStack", "SOPPlow", "SOPRope", "SOPFlutter", "SOPCrepe", "SOPGottaGo", "SOPSlosh", "SOPClaw", "SOPTopsy", "SOPRunaway", "SOPThermal", "SOPLeapfrog", "SOPTumble", "SOPLeash", "SOPOwl" }) do -- (v114-v118 movers: the knock takes over) -- v111: + grapple / bubble / gravity (v113: + lasso, balloon)
		local pv = targetRoot:FindFirstChild(n)
		if pv then pv:Destroy() end
	end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPItemKnock"
	local sideK, liftK = 1, (lift or 0.35)
	if (model:GetAttribute("SOPFloatieUntil") or 0) > os.clock() then -- v164 Flamingo Float: bounced UP like a pool toy
		sideK = math.clamp(model:GetAttribute("SOPFloatieSide") or 0.3, 0, 1)
		liftK = math.max(liftK, model:GetAttribute("SOPFloatieLift") or 1.1)
		fxEvent:FireAllClients("floatieBob", model, targetRoot.Position)
	end
	bv.Velocity = (flat * math.abs(power) * sideK + Vector3.new(0, math.abs(power) * liftK, 0)) * s
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Parent = targetRoot
	Debris:AddItem(bv, 0.4)
	model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	if ItemHandler.balloonPop and model:GetAttribute("SOPBalloons") then ItemHandler.balloonPop(model) end -- v114: every hit pops a balloon
	if ItemHandler.ghostOff and (model:GetAttribute("SOPGhostUntil") or 0) > 0 then ItemHandler.ghostOff(model) end -- v120: a hit shows a ghost
	if gummed and ItemHandler.gumHit then ItemHandler.gumHit(model) end -- v121: each hit wears the bubble down
	return true
end
ItemHandler.push = push

-- ===== tools / uses =====
local function heldTool(model, id)
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("Tool") and Defs.idForTool(c) == id then return c end
	end
	return nil
end

local function consume(tool, def, delay)
	if not tool or (def.uses or 0) <= 0 then return end
	local left = (tool:GetAttribute("Uses") or def.uses) - 1
	tool:SetAttribute("Uses", math.max(0, left))
	if left <= 0 then
		tool:SetAttribute("UsedUp", true)
		task.delay(delay or 0.35, function() if tool.Parent then tool:Destroy() end end)
	end
end

local function onCooldown(key, id, def)
	local t = lastUse[key] and lastUse[key][id]
	local cd = def.cooldown or 0.5
	-- v110: a player's client times its cooldown from when it SENT the last action; network jitter can bring the next
	-- one in a little early. Without a grace, holding the swing button (or quick slingshot shots) had about half the
	-- swings animate on screen but get refused here. A small grace (<= 0.12 s) fixes that; bots (keyed by their model)
	-- use the exact cooldown.
	local grace = (type(key) == "number") and math.min(0.12, cd * 0.25) or 0
	return t ~= nil and os.clock() - t < cd - grace
end
local function startCooldown(key, id, def, player, dur)
	lastUse[key] = lastUse[key] or {}
	local cd = def.cooldown or 0.5
	do -- v147 Cymbals: a RATTLED fighter's items take twice as long to recharge
		local pl = type(key) == "number" and Players:GetPlayerByUserId(key)
		local who = pl and pl.Character or (typeof(key) == "Instance" and key or nil)
		if who and (who:GetAttribute("SOPRattledUntil") or 0) > os.clock() then dur = math.max(dur or cd, cd) * 2 + 0.5 end
	end
	local coffee = false
	do -- v154 Coffee Mug: espresso, every item recharges twice as fast
		local pl = type(key) == "number" and Players:GetPlayerByUserId(key)
		local who = pl and pl.Character or (typeof(key) == "Instance" and key or nil)
		if who and (who:GetAttribute("SOPCoffeeUntil") or 0) > os.clock() then coffee = true end
	end
	if coffee then
		local full = math.max(cd, dur or 0) * 0.5
		lastUse[key][id] = os.clock() - cd + full
		if player then cooldownEvent:FireClient(player, id, full) end
		return
	end
	-- v108: dur (longer than the item's cooldown) holds it longer, e.g. a Boomerang can't be thrown again while it's still out
	lastUse[key][id] = os.clock() + math.max(0, (dur or cd) - cd)
	if player then cooldownEvent:FireClient(player, id, math.max(cd, dur or 0)) end
end

-- ===== bot animations (players animate themselves on their client; a bot's Animator replicates from here) =====
local botTracks = setmetatable({}, { __mode = "k" }) -- [model] = { [name] = track }
local function rigOf(hum) return (hum and hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15" end
local function botAnim(model, name, stopName)
	if not name then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return nil end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then return nil end
	local idv = Defs.Anims[rigOf(hum)][name]
	if not idv then return nil end
	botTracks[model] = botTracks[model] or {}
	local tr = botTracks[model][name]
	if not tr then
		local a = Instance.new("Animation")
		a.AnimationId = idv
		local ok, t = pcall(function() return animator:LoadAnimation(a) end)
		if not ok then return nil end
		tr = t
		botTracks[model][name] = tr
	end
	if stopName and botTracks[model][stopName] then botTracks[model][stopName]:Stop(0.15) end
	tr:Play(0.1)
	return tr
end
local function botStopAll(model)
	local t = botTracks[model]
	if t then for _, tr in pairs(t) do pcall(function() tr:Stop(0.15) end) end end
end

-- ===== projectiles =====
local projFolder = Workspace:FindFirstChild("SOPProjectiles")
if not projFolder then projFolder = Instance.new("Folder") projFolder.Name = "SOPProjectiles" projFolder.Parent = Workspace end
local active = {}
local nextId = 0
local MAX_PER_SHOOTER = 6

local function castParams(shooter)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { shooter, projFolder }
	p.IgnoreWater = true
	return p
end

-- a blast that pushes everyone in the radius away from pos (strongest at the centre). `owner` is left out (v200: nil = the owner too).
-- p = { blastRadius, blastMax, blastMin, lift }; fallbackDir = push direction for someone standing right on it
local function blast(itemId, p, pos, owner, knocker, ownerId, fallbackDir)
	local R = p.blastRadius or 10
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(pos, owner, R + 1.5)) do
		local to = e.root.Position - pos
		local dist = to.Magnitude
		if CombatUtil.isProtected(e.model) then
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, nil, true) end -- [ItemsV2] a blocked blast is heavy
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			local k = math.clamp(dist / R, 0, 1)
			local power = (p.blastMax or 55) + ((p.blastMin or 25) - (p.blastMax or 55)) * k
			local dir = Vector3.new(to.X, 0, to.Z)
			if dir.Magnitude < 0.3 then dir = fallbackDir or Vector3.new(1, 0, 0) end
			if push(e.root, dir, power, p.lift, knocker) then
				if not CombatUtil.isSelfKnock(e.model, knocker) then hits += 1 end -- v200: catching yourself is no hit (no hitmarker)
				fxEvent:FireAllClients("hit", itemId, e.root.Position, e.model, ownerId, power)
			end
		end
	end
	fxEvent:FireAllClients("boom", itemId, pos, R, ownerId, hits)
	return hits
end
ItemHandler.blast = blast
local function explode(pr, pos)
	return blast(pr.def.id, pr.def.proj, pos, CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, Ballistics.velocity(pr.v0, pr.def.proj.gravity, pr.t))
end
ItemHandler.explode = explode

-- Teleport Pearl: the thrower lands where the pearl hit (a little off the surface), if they are still in the fight.
local function teleportTo(pr, pos, normal, hitModel)
	local char = pr.shooter
	if not (char and char.Parent and isFighter(char)) then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
	local dest
	if hitModel then
		dest = pos + n * 2.5 + Vector3.new(0, 1.5, 0)
	elseif n.Y > 0.6 then
		dest = pos + Vector3.new(0, 3, 0) -- landed on top of something: stand on it
	else
		dest = pos + n * 2 + Vector3.new(0, 1, 0) -- hit a side or a ceiling: appear just off it
	end
	if dest.Y < WATER_Y + 2.5 then -- landed on the water surface: no teleport into a drowning
		fxEvent:FireAllClients("projEnd", 0, pos, n, "water")
		return
	end
	local from = root.Position
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	root.CFrame = CFrame.lookAt(dest, dest + look)
	root.AssemblyLinearVelocity = Vector3.zero
	char:SetAttribute("LastTeleport", os.clock())
	fxEvent:FireAllClients("warp", from, dest, char)
end
ItemHandler.teleportTo = teleportTo

-- ===== v111 batch E =====
-- Grappling Hook: the claw bites where it lands and reels its thrower in (up onto the top if it bit a pillar's side,
-- or right up next to a person it hooked). A hit on you mid-reel (or a bubble) takes over, like the Jump Pad.
local grapples = {} -- [char] = { bv, dest, untilT, speed }
ItemHandler.grapples = grapples
local function grappleTo(pr, pos, normal, hitModel)
	local char = pr.shooter
	if not (char and char.Parent and isFighter(char)) then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local p = pr.def.proj
	local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
	local dest
	if hitModel then
		local tr = hitModel:FindFirstChild("HumanoidRootPart")
		local tp = tr and tr.Position or pos
		local back = Vector3.new(root.Position.X - tp.X, 0, root.Position.Z - tp.Z)
		dest = tp + (back.Magnitude > 0.1 and back.Unit * 4 or Vector3.zero) + Vector3.new(0, 1, 0)
	elseif n.Y > 0.6 then
		dest = pos + Vector3.new(0, 3.5, 0)
	else
		-- a pillar's side: look for its top just past the rim and land on it
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char, projFolder }
		params.IgnoreWater = true
		local climb = p.climb or 14
		local res = Workspace:Raycast(pos - n * 2.5 + Vector3.new(0, climb, 0), Vector3.new(0, -climb - 3, 0), params)
		if res and res.Normal.Y > 0.6 then dest = res.Position + Vector3.new(0, 3.5, 0)
		else dest = pos + n * 2.5 + Vector3.new(0, 1, 0) end
	end
	if dest.Y < WATER_Y + 3 then return false end
	for _, nm in ipairs({ "SOPGrapple", "SOPBubble", "SOPItemKnock" }) do -- reeling in beats a knock or a bubble already on you
		local old = root:FindFirstChild(nm)
		if old then old:Destroy() end
	end
	local speed = p.pullSpeed or 80
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPGrapple"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 5000
	bv.Velocity = (dest - root.Position).Unit * speed
	bv.Parent = root
	local dur = math.min((dest - root.Position).Magnitude / speed + 0.25, p.pullMax or 1.4)
	grapples[char] = { bv = bv, dest = dest, untilT = os.clock() + dur, speed = speed }
	fxEvent:FireAllClients("grapple", char, dest, pos, dur)
	return true
end
ItemHandler.grappleTo = grappleTo
RunService.Heartbeat:Connect(function()
	if next(grapples) == nil then return end
	local now = os.clock()
	for char, g in pairs(grapples) do
		local root = char.Parent and char:FindFirstChild("HumanoidRootPart")
		local to = root and (g.dest - root.Position)
		if not root or not g.bv.Parent or now > g.untilT or to.Magnitude < 2.5 then
			if g.bv.Parent then
				g.bv:Destroy()
				-- arrive gently (a small hop onto the rim) instead of flying on past it
				if root and to.Magnitude < 8 then
					local hop = Instance.new("BodyVelocity")
					hop.Name = "SOPGrapple"
					hop.MaxForce = Vector3.new(1e5, 1e5, 1e5)
					hop.P = 3000
					local f = Vector3.new(to.X, 0, to.Z)
					hop.Velocity = (f.Magnitude > 0.1 and f.Unit * 6 or Vector3.zero) + Vector3.new(0, 14, 0)
					hop.Parent = root
					Debris:AddItem(hop, 0.12)
				end
			end
			grapples[char] = nil
		else
			-- ease in over the last few studs
			g.bv.Velocity = to.Unit * math.min(g.speed, to.Magnitude * 6 + 10)
		end
	end
end)

-- Gravity Bomb: where it lands a little black hole pulls everyone around it in for a moment, then pops them all out.
local wells = {} -- { pos, untilT, R, speed, pr, bvs = {[root] = bv} }
ItemHandler.wells = wells
local function gravityWell(pr, pos)
	local p = pr.def.proj
	local spot = (pos.Y < WATER_Y + 1) and Vector3.new(pos.X, WATER_Y + 1, pos.Z) or pos
	table.insert(wells, { pos = spot, untilT = os.clock() + (p.pullTime or 1.1), R = p.pullRadius or 16, speed = p.pullSpeed or 22, pr = pr, bvs = {} })
	fxEvent:FireAllClients("gravity", pr.def.id, spot, p.pullRadius or 16, p.pullTime or 1.1)
end
RunService.Heartbeat:Connect(function()
	if #wells == 0 then return end
	local now = os.clock()
	for i = #wells, 1, -1 do
		local w = wells[i]
		local ok, err = pcall(function()
			local pr = w.pr
			if now >= w.untilT then
				table.remove(wells, i)
				for r, bv in pairs(w.bvs) do if bv.Parent then bv:Destroy() end end
				blast(pr.def.id, pr.def.proj, w.pos, CombatUtil.blastEx(pr), pr.knocker, pr.ownerId)
				return
			end
			local seen = {}
			for _, e in ipairs(CombatUtil.inRadius(w.pos, CombatUtil.blastEx(pr), w.R)) do
				local to = w.pos - e.root.Position
				local f = Vector3.new(to.X, 0, to.Z)
				if not CombatUtil.isProtected(e.model) and math.abs(to.Y) < 12 and f.Magnitude > 1.2 then
					seen[e.root] = true
					local bv = w.bvs[e.root]
					if not (bv and bv.Parent) then
						if e.root:FindFirstChild("SOPItemKnock") or e.root:FindFirstChild("SOPGrapple") then continue end -- a knock already moving them wins
						bv = Instance.new("BodyVelocity")
						bv.Name = "SOPGravPull"
						bv.MaxForce = Vector3.new(1e5, 0, 1e5)
						bv.P = 3000
						bv.Parent = e.root
						w.bvs[e.root] = bv
						if pr.knocker then KnockTag:tag(e.model, pr.knocker) end
					end
					local k = math.clamp(f.Magnitude / w.R, 0, 1)
					bv.Velocity = f.Unit * w.speed * (0.55 + 0.45 * (1 - k))
				end
			end
			for r, bv in pairs(w.bvs) do -- left the pull (or reached the middle): let go
				if not seen[r] then if bv.Parent then bv:Destroy() end w.bvs[r] = nil end
			end
		end)
		if not ok then
			warn("[ItemHandler] gravity well: " .. tostring(err))
			if wells[i] == w then table.remove(wells, i) end
			for _, bv in pairs(w.bvs) do pcall(function() bv:Destroy() end) end
		end
	end
end)

-- Bubble Wand: a slow floaty bubble. Whoever it catches is trapped inside, floats up a little and drifts the way the
-- bubble was going for a couple of seconds (helpless), then it pops. Any hit (or their own Grappling Hook) pops it early.
local function bubbleTrap(pr, model, root, vel)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPBubble", "SOPItemKnock", "SOPGravPull" }) do
		local old = root:FindFirstChild(nm)
		if old then old:Destroy() end
	end
	local oldBall = model:FindFirstChild("SOPBubbleBall")
	if oldBall then oldBall:Destroy() end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local drift = Vector3.new(vel.X, 0, vel.Z)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPBubble"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 3000
	bv.Velocity = drift * (p.drift or 7) + Vector3.new(0, p.rise or 7, 0)
	bv.Parent = root
	local ball = Instance.new("Part")
	ball.Name = "SOPBubbleBall"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(7, 7, 7)
	ball.Material = Enum.Material.Glass
	ball.Color = Color3.fromRGB(190, 240, 255)
	ball.Transparency = 0.65
	ball.Reflectance = 0.25
	ball.CanCollide = false ball.CanQuery = false ball.CanTouch = false ball.Massless = true ball.CastShadow = false
	ball.CFrame = root.CFrame
	local wc = Instance.new("WeldConstraint")
	wc.Part0 = ball wc.Part1 = root wc.Parent = ball
	ball.Parent = model
	local dur = p.trapTime or 2.2
	local popped = false
	local function pop()
		if popped then return end
		popped = true
		if bv.Parent then bv:Destroy() end
		local at = ball.Parent and ball.Position or root.Position
		if ball.Parent then ball:Destroy() end
		if model.Parent then model:SetAttribute("Bubbled", nil) end
		fxEvent:FireAllClients("bubblePop", at, model)
	end
	bv.Destroying:Connect(pop)
	model:SetAttribute("Bubbled", true)
	fxEvent:FireAllClients("bubble", model, dur)
	task.delay(p.riseTime or 0.45, function() if bv.Parent then bv.Velocity = drift * (p.drift or 7) + Vector3.new(0, 0.6, 0) end end)
	task.delay(dur, pop)
	Debris:AddItem(ball, dur + 1)
end
ItemHandler.bubbleTrap = bubbleTrap

-- Wind Fan: switch it on and a gust blows out of it for a couple of seconds: everyone in front of you (a cone) is pushed
-- away in small steady pulses. You aim it by turning (a player's own screen turns them with the camera while it blows).
local gustTok = setmetatable({}, { __mode = "k" })
local function gust(char, root, tool, def, knocker, ownerId, fixedLook)
	local tok = {}
	gustTok[char] = tok
	fxEvent:FireAllClients("gust", def.id, char, def.duration, def.range)
	task.spawn(function()
		local t0 = os.clock()
		local hitOnce = {}
		while os.clock() - t0 < def.duration and gustTok[char] == tok do
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and root.Parent and hum and hum.Health > 0 and tool.Parent == char and isFighter(char)) then break end
			local look = fixedLook or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if look.Magnitude > 0.1 then
				look = look.Unit
				for _, e in ipairs(CombatUtil.inRadius(root.Position, char, def.range + 1.5)) do
					local to = e.root.Position - root.Position
					local f = Vector3.new(to.X, 0, to.Z)
					if f.Magnitude > 0.3 and f.Unit:Dot(look) >= def.coneDot and math.abs(to.Y) < 9 then
						if CombatUtil.isProtected(e.model) then
							if not hitOnce[e.model] then hitOnce[e.model] = true fxEvent:FireAllClients("block", e.root.Position, e.model) end
						else
							local k = math.clamp(f.Magnitude / def.range, 0, 1)
							local power = def.gustMax + (def.gustMin - def.gustMax) * k
							if push(e.root, look:Lerp(f.Unit, 0.35), power, def.lift, knocker) and not hitOnce[e.model] then
								hitOnce[e.model] = true
								fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, power)
							end
						end
					end
				end
			end
			task.wait(def.pulse or 0.45)
		end
		if gustTok[char] == tok then gustTok[char] = nil end
		fxEvent:FireAllClients("gustEnd", def.id, char)
	end)
end
ItemHandler.gust = gust

-- ===== v112 batch E2 =====
-- Mirror Shield: raised for a few seconds, shots that hit you from the FRONT bounce straight back at whoever fired them
-- (now they're yours). Melee still hits; a Boomerang or a grapple claw isn't reflected.
local function mirrorReflect(pr, model, pos)
	if (model:GetAttribute("MirrorUntil") or 0) <= os.clock() then return false end
	local def = pr.def
	if def.proj.path == "boomerang" or def.proj.onHit == "grapple" then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
	local inc = Vector3.new(-vel.X, 0, -vel.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 or inc.Unit:Dot(look.Unit) < 0.2 then return false end
	local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
	local from = pos + inc.Unit * 2.5 + Vector3.new(0, 0.5, 0)
	local dir
	if sr and (sr.Position - from).Magnitude < 160 then
		local sp = Ballistics.speedFor(def.proj, pr.charge)
		dir = Ballistics.solve(from, sr.Position + Vector3.new(0, 0.5, 0), sp, def.proj.gravity)
	end
	dir = dir or (-vel).Unit
	local holder = Players:GetPlayerFromCharacter(model)
	fxEvent:FireAllClients("projEnd", pr.id, pos, Vector3.new(0, 1, 0), "reflect", model)
	fxEvent:FireAllClients("reflect", pos, model)
	ItemHandler._launch(def, model, holder or model, holder and holder.UserId or 0, from, dir, pr.charge, 0)
	return true
end
ItemHandler.mirrorReflect = mirrorReflect
local mirrorTok = setmetatable({}, { __mode = "k" })
local function mirrorUp(char, def)
	local tok = {}
	mirrorTok[char] = tok
	char:SetAttribute("MirrorUntil", os.clock() + def.duration)
	fxEvent:FireAllClients("mirror", char, def.duration)
	task.delay(def.duration, function()
		if mirrorTok[char] == tok and char.Parent then char:SetAttribute("MirrorUntil", nil) end
	end)
end

-- Portal Pads: each throw opens a portal where it lands (blue, then orange). Step into one, come out of the other.
-- Anyone can use them (yes, your enemies too). They close after a while.
local portals = {} -- [owner] = { entry, entry }
local function portalModel(color, cf)
	local assets = ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PortalPad")
	local m
	if tpl then
		m = tpl:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false
				if d.Name == "PortalPad_Ring" then d.Color = color end
			end
		end
		m:PivotTo(cf)
	else
		m = Instance.new("Model")
		local d = Instance.new("Part")
		d.Name = "PortalPad_Ring" d.Shape = Enum.PartType.Cylinder d.Size = Vector3.new(0.3, 2.4, 2.4)
		d.Material = Enum.Material.Neon d.Color = color d.Anchored = true d.CanCollide = false d.CanQuery = false d.CanTouch = false
		d.CFrame = cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90))
		d.Parent = m
	end
	m.Name = "SOPPortal"
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	return m
end
local function openPortal(pr, pos)
	local owner = pr.shooter
	local p = pr.def.proj
	local mine = portals[owner] or {}
	for i = #mine, 1, -1 do if mine[i].dead then table.remove(mine, i) end end
	if #mine >= 2 then -- a new pair starts: the old two close
		for _, e in ipairs(mine) do e.dead = true if e.model.Parent then e.model:Destroy() end end
		mine = {}
	end
	local blue = #mine == 0
	local color = blue and Color3.fromRGB(70, 160, 255) or Color3.fromRGB(255, 150, 40)
	local m = portalModel(color, CFrame.new(pos))
	local e = { kind = "portal", model = m, owner = owner, knocker = pr.knocker, ownerId = pr.ownerId, pos = pos, t0 = os.clock(),
		def = pr.def, cool = {}, color = color }
	table.insert(mine, e)
	portals[owner] = mine
	if #mine == 2 then mine[1].link = mine[2] mine[2].link = mine[1] mine[1].t0 = os.clock() end -- the pair's clock starts now
	table.insert(ItemHandler.placed, e) -- (the placed list is declared further down)
	fxEvent:FireAllClients("portal", pr.def.id, pos, m, blue and "blue" or "orange", (#mine == 2) and mine[1].pos or nil)
	return e
end
ItemHandler.portals = portals
local function portalLand(pr, pos, normal, hitModel)
	local n = (typeof(normal) == "Vector3") and normal or Vector3.new(0, 1, 0)
	local spot = nil
	if n.Y > 0.6 and not hitModel then
		spot = pos
	else
		-- hit a person or a wall: open it on the ground just below / in front, if there is ground
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex = { projFolder, Workspace:FindFirstChild("SOPPlaced") }
		if hitModel then table.insert(ex, hitModel) end
		if pr.shooter then table.insert(ex, pr.shooter) end
		params.FilterDescendantsInstances = ex
		params.IgnoreWater = true
		local res = Workspace:Raycast(pos + n * 1.5 + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), params)
		if res and res.Normal.Y > 0.6 then spot = res.Position end
	end
	if not spot or spot.Y < WATER_Y + 0.5 then
		local pl = pr.ownerId ~= 0 and Players:GetPlayerByUserId(pr.ownerId)
		if pl then fxEvent:FireClient(pl, "miss", pr.def.id, "A portal needs ground") end
		return false
	end
	openPortal(pr, spot)
	return true
end

-- Lightning Staff: a bolt strikes who you point at (no travel time) and JUMPS to up to 2 more people standing close to
-- them, weaker each jump. Each one is pushed away from where the bolt came from.
local function zapChain(char, origin, first, def, knocker, ownerId)
	local pts = { origin }
	local hit = { [char] = true }
	local cur = first
	local from = origin
	local n = 0
	while cur and n < (def.chain or 3) do
		n += 1
		hit[cur.model] = true
		table.insert(pts, cur.root.Position)
		if CombatUtil.isProtected(cur.model) then
			fxEvent:FireAllClients("block", cur.root.Position, cur.model)
		else
			local power = (def.zapPower or { 30, 22, 16 })[n] or 14
			if (cur.model:GetAttribute("SOPWetUntil") or 0) > os.clock() then power *= 1.5 end -- v128: lightning + water
			local d = cur.root.Position - from
			push(cur.root, Vector3.new(d.X, 0, d.Z), power, def.lift or 0.4, knocker)
			fxEvent:FireAllClients("hit", def.id, cur.root.Position, cur.model, ownerId, power)
		end
		from = cur.root.Position
		local best, bd = nil, def.chainRange or 14
		for _, e in ipairs(CombatUtil.inRadius(from, char, def.chainRange or 14)) do
			if not hit[e.model] then
				local dd = (e.root.Position - from).Magnitude
				if dd < bd then best, bd = e, dd end
			end
		end
		cur = best
	end
	fxEvent:FireAllClients("zap", def.id, pts, char)
	return n
end

-- Magnet: point it at someone: they get yanked a little toward you AND the item they're holding flies into your
-- backpack (if they hold nothing, a random one from their backpack).
local function itemTools(container)
	local out = {}
	if not container then return out end
	for _, c in ipairs(container:GetChildren()) do
		if c:IsA("Tool") and Defs.idForTool(c) and not c:GetAttribute("UsedUp") then table.insert(out, c) end
	end
	return out
end
local function backpackFor(model, create)
	local pl = Players:GetPlayerFromCharacter(model)
	if pl then return pl:FindFirstChildOfClass("Backpack") end
	local mod = SSS:FindFirstChild("BotBackpack")
	if not mod then return nil end
	local ok, BB = pcall(require, mod)
	return ok and BB and BB.get and BB.get(model, create) or nil
end
local function magnetSteal(char, victim)
	local held = itemTools(victim)[1]
	if not held then
		local list = itemTools(backpackFor(victim, false))
		if #list > 0 then held = list[math.random(1, #list)] end
	end
	if not held then return nil end
	local id = Defs.idForTool(held)
	local dest = backpackFor(char, true)
	held.Parent = dest or char
	return id
end
ItemHandler.magnetSteal = magnetSteal

-- ===== v113 batch F1 =====
-- Lasso: rope someone and for a couple of seconds they're on a LEASH: if they're farther than the rope from you they're
-- dragged back toward you (so walk away and they come with you). Any hit on either end doesn't cut it; the clock does.
local lassos = {} -- [victim] = { caster, untilT, L, knocker, bv }
ItemHandler.lassos = lassos
local function lassoOn(pr, victim)
	local caster = pr.shooter
	if not (caster and caster.Parent) then return false end
	local old = lassos[victim]
	if old and old.bv and old.bv.Parent then old.bv:Destroy() end
	local p = pr.def.proj
	lassos[victim] = { caster = caster, untilT = os.clock() + (p.leashTime or 2.2), L = p.leash or 12, knocker = pr.knocker, maxPull = p.maxPull or 34 }
	if pr.knocker then KnockTag:tag(victim, pr.knocker) end
	fxEvent:FireAllClients("lasso", pr.def.id, caster, victim, p.leashTime or 2.2)
	return true
end
RunService.Heartbeat:Connect(function()
	if next(lassos) == nil then return end
	local now = os.clock()
	for victim, l in pairs(lassos) do
		local vr = victim.Parent and victim:FindFirstChild("HumanoidRootPart")
		local cr = l.caster.Parent and l.caster:FindFirstChild("HumanoidRootPart")
		local vh = victim:FindFirstChildOfClass("Humanoid")
		local ch = l.caster:FindFirstChildOfClass("Humanoid")
		if not (vr and cr and vh and ch and vh.Health > 0 and ch.Health > 0) or now > l.untilT or CombatUtil.isProtected(victim) then
			if l.bv and l.bv.Parent then l.bv:Destroy() end
			lassos[victim] = nil
			fxEvent:FireAllClients("lassoEnd", l.caster, victim)
		else
			local d = cr.Position - vr.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude > l.L and not vr:FindFirstChild("SOPItemKnock") then
				if not (l.bv and l.bv.Parent) then
					l.bv = Instance.new("BodyVelocity")
					l.bv.Name = "SOPLasso"
					l.bv.MaxForce = Vector3.new(1e5, 0, 1e5)
					l.bv.P = 3000
					l.bv.Parent = vr
				end
				l.bv.Velocity = f.Unit * math.clamp((f.Magnitude - l.L) * 5, 8, l.maxPull)
			elseif l.bv and l.bv.Parent then
				l.bv:Destroy()
				l.bv = nil
			end
		end
	end
end)

-- Shrink Ray: zap someone small for a few seconds: tiny (harder to hit) but every push sends them 1.5x as far.
local shrinkTok = setmetatable({}, { __mode = "k" })
local function shrinkOn(model, def)
	if model:GetAttribute("SOPGrowFrom") then -- v125: a giant (Super Mushroom) can't be shrunk
		local r = model:FindFirstChild("HumanoidRootPart")
		fxEvent:FireAllClients("block", r and r.Position or Vector3.zero, model)
		return
	end
	local tok = {}
	local prev = shrinkTok[model]
	shrinkTok[model] = tok
	model:SetAttribute("SOPKnockVuln", def.vuln or 1.5)
	model:SetAttribute("SOPKnockVulnUntil", os.clock() + (def.duration or 6))
	if not prev then
		local okS, sc = pcall(function() return model:GetScale() end)
		model:SetAttribute("SOPShrinkFrom", okS and sc or 1)
		ItemHandler.scaleChar(model, (okS and sc or 1) * (def.scale or 0.55))
	end
	fxEvent:FireAllClients("shrink", model, def.duration or 6)
	task.delay(def.duration or 6, function()
		if shrinkTok[model] ~= tok then return end
		shrinkTok[model] = nil
		if not model.Parent then return end
		model:SetAttribute("SOPKnockVuln", nil)
		model:SetAttribute("SOPKnockVulnUntil", nil)
		local from = model:GetAttribute("SOPShrinkFrom") or 1
		model:SetAttribute("SOPShrinkFrom", nil)
		ItemHandler.scaleChar(model, from)
		fxEvent:FireAllClients("unshrink", model)
	end)
end
ItemHandler.shrinkOn = shrinkOn

-- Glue Bomb: splats a puddle of glue; anyone standing in it is slowed to 40% and can't jump while they're in it.
local glues = {} -- { pos, R, untilT, owner, knocker }
ItemHandler.glues = glues
local glueAcc = 0
local function glueSplat(pr, pos)
	local p = pr.def.proj
	local spot = pos
	if spot.Y < WATER_Y + 0.5 then return end -- a splash, nothing sticks to water
	table.insert(glues, { pos = spot, R = p.glueRadius or 6, untilT = os.clock() + (p.glueTime or 6), owner = pr.shooter, knocker = pr.knocker, def = pr.def,
		t0 = os.clock(), selfLeaveR = (p.glueRadius or 6) + 1.5 }) -- v200: t0/selfLeaveR = the self-affect grace
	fxEvent:FireAllClients("glue", pr.def.id, spot, p.glueRadius or 6, p.glueTime or 6)
end
RunService.Heartbeat:Connect(function(dt)
	glueAcc += dt
	if glueAcc < 0.15 or #glues == 0 then return end
	glueAcc = 0
	local now = os.clock()
	for i = #glues, 1, -1 do
		local g = glues[i]
		if now > g.untilT then
			table.remove(glues, i)
		else
			local ok = pcall(function()
				for _, e in ipairs(CombatUtil.inRadius(g.pos, CombatUtil.selfEx(g), g.R + 2)) do
					local d = e.root.Position - g.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= g.R and d.Y > -1 and d.Y < 4.5 and not CombatUtil.isProtected(e.model) then
						local first = not e.model:GetAttribute("SOPGlued")
						CombatUtil.setMod(e.hum, "item_glue", { mult = g.def.proj.glueSlow or 0.4, noJump = true }, 0.35)
						e.model:SetAttribute("SOPGlued", now)
						if first and g.knocker then KnockTag:tag(e.model, g.knocker) end
					elseif e.model:GetAttribute("SOPGlued") and now - e.model:GetAttribute("SOPGlued") > 0.4 then
						e.model:SetAttribute("SOPGlued", nil)
					end
				end
			end)
			if not ok then table.remove(glues, i) end
		end
	end
end)

-- Thunder Drum: BOOM: a shockwave around you stuns everyone close for a moment and knocks them back a little.
local function drumPulse(char, root, def, knocker, ownerId)
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, def.radius + 1.5)) do
		local to = e.root.Position - root.Position
		local f = Vector3.new(to.X, 0, to.Z)
		if f.Magnitude <= def.radius and math.abs(to.Y) < 8 then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				if push(e.root, f.Magnitude > 0.3 and f or root.CFrame.LookVector, def.knock or 16, def.lift or 0.5, knocker) then
					local wet = (e.model:GetAttribute("SOPWetUntil") or 0) > os.clock() -- v128: soaked = stunned twice as long
					CombatUtil.setMod(e.hum, "item_drum", { freeze = true, noJump = true }, (def.stun or 0.8) * (wet and 2 or 1))
					fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 16)
					hits += 1
				end
			end
		end
	end
	fxEvent:FireAllClients("drum", def.id, char, root.Position, def.radius)
	return hits
end

-- Frying Pan: holding it (equipped) blocks direct shots that come from the front half
local function panBlocks(model, root, vel)
	local holds = false
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("Tool") then
			local d = Defs.Items[Defs.idForTool(c) or ""]
			if d and d.blocksFront and not c:GetAttribute("UsedUp") then holds = true break end
		end
	end
	if (model:GetAttribute("SOPUmbrellaUntil") or 0) > os.clock() then holds = true end -- v121: an open Umbrella
	if not holds then return false end
	local inc = Vector3.new(-vel.X, 0, -vel.Z) -- from the target toward where the shot came from
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 then return false end
	return inc.Unit:Dot(look.Unit) > 0.25
end
ItemHandler.panBlocks = panBlocks

-- v104 Smoke Bomb clouds: fighters inside are marked (InSmokeUntil) so bots know they can't see; clients draw the cloud
local smokes = {}
ItemHandler.smokes = smokes
local smokeAcc = 0
RunService.Heartbeat:Connect(function(dt)
	smokeAcc += dt
	if smokeAcc < 0.2 or #smokes == 0 then return end
	smokeAcc = 0
	local now = os.clock()
	for i = #smokes, 1, -1 do
		local s = smokes[i]
		if now > s.untilT then
			table.remove(smokes, i)
		else
			local ok = pcall(function()
				for _, e in ipairs(CombatUtil.inRadius(s.pos, nil, s.radius)) do e.model:SetAttribute("InSmokeUntil", now + 0.35) end
			end)
			if not ok then table.remove(smokes, i) end
		end
	end
end)

local function onProjectileHit(pr, result)
	local def = pr.def
	local pos = result.Position
	local model = fighterOf(result.Instance)
	local onHit = def.proj.onHit or "push"
	local hitChar = model and model ~= pr.shooter and isFighter(model)
	if onHit == "hookshot" then onHit = hitChar and "hook" or "grapple" end -- [ItemsV2] Hookshot: a fighter = yank them, the world = reel in
	local sneaky = onHit == "paper" -- v134 Paper Airplane: sneaks past mirrors and nets
	if hitChar and not sneaky and mirrorReflect(pr, model, pos) then return end -- v112 Mirror Shield
	if hitChar and not sneaky and ItemHandler.netCatch and ItemHandler.netCatch(pr, model, pos) then return end -- v132 Fishing Net
	if onHit == "kernels" then -- v197 Corn: it lands (on a person: at their feet) and the kernels start popping
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 0.5 then return end -- into the water: fizzled
		if ItemHandler.cornPop then ItemHandler.cornPop(pr, spot) end
		return
	end
	if onHit == "mine" then -- v139 Bomb Bag: it lands and sits there as a land mine (on a person: at their feet)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 0.5 then return end -- into the water: fizzled
		ItemHandler.mineAt(pr, spot)
		return
	end
	if onHit == "paper" then -- v134 Paper Airplane: nudges whoever it hits (Shield or not) and flies on through them
		if not hitChar then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
			return
		end
		local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
		local r = model:FindFirstChild("HumanoidRootPart")
		local kn = def.proj.knockMin + (def.proj.knockMax - def.proj.knockMin) * (pr.charge or 0.5)
		if r and push(r, Vector3.new(v.X, 0, v.Z), kn, def.proj.lift or 0.3, pr.knocker, true) then
			fxEvent:FireAllClients("hit", def.id, r.Position, model, pr.ownerId, kn)
		end
		pr.pierceLeft = (pr.pierceLeft or def.proj.pierce or 4) - 1
		if pr.pierceLeft <= 0 then
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			return
		end
		local ex = pr.params.FilterDescendantsInstances
		table.insert(ex, model)
		pr.params.FilterDescendantsInstances = ex
		return true -- flies on through them
	end
	if onHit == "explode" then
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		explode(pr, pos)
		return
	elseif onHit == "smoke" then -- v104 Smoke Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		local p = def.proj
		local spot = (pos.Y < WATER_Y + 1) and Vector3.new(pos.X, WATER_Y + 1, pos.Z) or pos
		table.insert(smokes, { pos = spot, radius = p.smokeRadius or 14, untilT = os.clock() + (p.smokeTime or 6) })
		fxEvent:FireAllClients("smoke", spot, p.smokeRadius or 14, p.smokeTime or 6)
		return
	elseif onHit == "teleport" then
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		teleportTo(pr, pos, result.Normal, hitChar and model or nil)
		return
	elseif onHit == "gravity" then -- v111 Gravity Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		gravityWell(pr, pos)
		return
	elseif onHit == "potato" and not hitChar then -- v120 Hot Potato missed: it pops where it lands (weaker)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		blast(def.id, { blastRadius = 5, blastMax = 28, blastMin = 14, lift = 0.5 }, pos + Vector3.new(0, 1, 0), pr.shooter, pr.knocker, pr.ownerId, nil)
		return
	elseif onHit == "saw" and not hitChar then -- v125 Buzzsaw: ricochet off the world
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		sawBounce(pr, pos, result.Normal, nil)
		return
	elseif onHit == "caltrops" then -- v123 Caltrops: the bag bursts and spikes scatter
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		caltropsAt(pr, spot)
		return
	elseif onHit == "dome" then -- v121 Snow Globe: a glass dome rises where it smashes (on a person: around them)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if spot.Y < WATER_Y + 1 then spot = Vector3.new(spot.X, WATER_Y + 1, spot.Z) end
		domeAt(spot, def)
		return
	elseif onHit == "icefloor" then -- v117 Slippery Potion: an ice patch where it smashes
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		if ItemHandler.icePatch then ItemHandler.icePatch(pr, spot) end
		return
	elseif onHit == "soak" then -- v128 Water Balloon: a splash that soaks everyone near it
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.soakAt(pr, spot)
		return
	elseif onHit == "dice" then -- v128 Lucky Dice: it lands, tumbles, and the number decides
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.diceRoll(pr, spot)
		return
	elseif onHit == "firework" and not hitChar then -- v128 Firework missed everyone: it bursts where it hits
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		ItemHandler.fireworkBurst(pr, pos, nil)
		return
	elseif onHit == "melon" then -- v132 Watermelon: SMASH + 4 slices fly out in a cross
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.5, 0) end end
		ItemHandler.melonSmash(pr, spot)
		return
	elseif onHit == "crystal" then -- v129 Crystal Shard: a crystal wall bursts up where it lands
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, hitChar and "char" or "world", hitChar and model or result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		local v = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
		ItemHandler.crystalWall(pr, spot, v)
		return
	elseif onHit == "glue" then -- v113 Glue Bomb
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		local spot = pos
		if hitChar then local r = model:FindFirstChild("HumanoidRootPart") if r then spot = r.Position - Vector3.new(0, 2.8, 0) end end
		glueSplat(pr, spot)
		return
	elseif onHit == "portal" then -- v112 Portal Pads
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		portalLand(pr, pos, result.Normal, hitChar and model or nil)
		return
	elseif onHit == "grapple" then -- v111 Grappling Hook (a hooked person isn't pushed: you fly to them)
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
		grappleTo(pr, pos, result.Normal, hitChar and model or nil)
		return
	end
	if hitChar then
		local root = model:FindFirstChild("HumanoidRootPart")
		local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
		if CombatUtil.isProtected(model) then
			if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, model, pr.knocker, nil) end -- [ItemsV2] a blocked shot costs Shield meter
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "block", model)
			return
		end
		if root and panBlocks(model, root, vel) then -- a held Frying Pan facing the shot
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "pan", model)
			return
		end
		if onHit == "lasso" and root then -- v113 Lasso
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			lassoOn(pr, model)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 12)
			stats.hits += 1
			return
		end
		if onHit == "bubble" and root then -- v111 Bubble Wand
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			bubbleTrap(pr, model, root, vel)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 20)
			stats.hits += 1
			return
		end
		local power = def.proj.knockMin + (def.proj.knockMax - def.proj.knockMin) * pr.charge
		if onHit == "hook" and root then -- v107 Fishing Rod: hooked and YANKED toward whoever cast it
			local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
			local toward = sr and (sr.Position - root.Position) or -vel
			-- v108: reel them IN, don't fling them past you: up close the yank is only as strong as the distance needs
			-- (~0.67 studs of travel per point of power), so the full yank only happens from ~28+ studs (across a gap)
			local flatDist = Vector3.new(toward.X, 0, toward.Z).Magnitude
			if sr then power = math.min(power, math.max(12, flatDist * 1.3)) end
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if push(root, toward, power, def.proj.lift, pr.knocker) then
				fxEvent:FireAllClients("hook", def.id, pr.shooter, model)
				fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			end
			return
		end
		if onHit == "honey" and root then -- v115 Honey Pot: sticky hands (no items) + a small push
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			if ItemHandler.honeyOn then ItemHandler.honeyOn(model, def.proj.honeyTime or 4) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "scoop" and root then -- v131 Ice Cream: a scoop stacks on their head
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.scoopOn(model, root, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "harpoon" and root then -- v129 Harpoon Gun: skewered, carried along, then pinned
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.harpoonCarry(pr, model, root, vel)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, 30)
			stats.hits += 1
			return
		end
		if onHit == "firework" and root then -- v128 Firework: they ride it up into the sky, then it bursts
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.fireworkRide(pr, model, root)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, def.proj.burstKnock or 36)
			stats.hits += 1
			return
		end
		if onHit == "puff" and root then -- v135 Pufferfish: they puff up and float away, prickly
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.puffOn(model, root, vel, def, pr.knocker, pr.shooter)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "puck" and root then -- v135 Hockey Stick: hit, then ricochet to the next nearest person
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			pr.puckHit = pr.puckHit or {}
			pr.puckHit[model] = true
			local left = (pr.puckLeft or def.proj.bounces or 3) - 1
			if left > 0 then
				local best, bd = nil, def.proj.bounceRange or 28
				for _, t in ipairs(CombatUtil.inRadius(pos, pr.shooter, def.proj.bounceRange or 28)) do
					if not pr.puckHit[t.model] and t.model ~= model then
						local dd = (t.root.Position - pos).Magnitude
						if dd < bd then best, bd = t, dd end
					end
				end
				if best then
					local from = pos + Vector3.new(0, 0.3, 0)
					local dir = (best.root.Position - Vector3.new(0, 0.6, 0) - from)
					local np = ItemHandler._launch(def, pr.shooter, pr.knocker, pr.ownerId, from, dir.Unit, 1, 0)
					if np then
						np.puckLeft = left np.puckHit = pr.puckHit
						local ex = np.params.FilterDescendantsInstances table.insert(ex, model) np.params.FilterDescendantsInstances = ex
						fxEvent:FireAllClients("ricochet", pos, best.root.Position)
					end
				end
			end
			return
		end
		if onHit == "cheese" and root then -- v142 Pizza Slice: cheese-strings them to the nearest other person
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			ItemHandler.cheeseLink(pr, model, root, vel, power)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "frisbee" and root then -- v143 Frisbee: hit = it comes back to you
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.frisbeeReturn(pr, pos)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "slime" and root then -- v143 Slime: rides their head, forced hops
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.slimeOn(model, root, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "chain" and root then -- v144 Kettlebell: ball and chain
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.chainOn(model, def)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "bucket" and root then -- v150 Bucket: over their head, wild aim
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			model:SetAttribute("SOPBucketUntil", os.clock() + (def.proj.bucketTime or 5))
			model:SetAttribute("SOPBucketWild", def.proj.wild or 75)
			fxEvent:FireAllClients("bucketOn", model, def.proj.bucketTime or 5)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "donut" and root then -- v151 Donut: ring toss, eats their next item use
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			model:SetAttribute("SOPDonutUntil", os.clock() + (def.proj.donutTime or 6))
			fxEvent:FireAllClients("donutOn", model, def.proj.donutTime or 6)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "golf" and root then -- v152 Golf Club: the longer the drive, the harder the hit
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local dist = pr.origin and (pos - pr.origin).Magnitude or 0
			local pw = math.clamp((def.proj.knockMin or 14) + dist * (def.proj.perStud or 0.75), def.proj.knockMin or 14, def.proj.knockMax or 72)
			push(root, vel, pw, def.proj.lift, pr.knocker)
			fxEvent:FireAllClients("golfHit", model, pos, math.floor(dist + 0.5), pw >= (def.proj.knockMax or 72) - 0.5)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, pw)
			stats.hits += 1
			return
		end
		if onHit == "forget" and root then -- v152 Fishbowl: goldfish memory
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			if ItemHandler.forgetOn then ItemHandler.forgetOn(model, def.proj.forgetTime or 3) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "alarm" and root then -- v145 Alarm Clock: clings on; every item they use sets it off
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			ItemHandler.alarmOn(model, def, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "volley" and root then -- v164 Beach Ball: a gentle boing, or a SPIKE if you threw it mid-jump
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local g = pr.origin and ItemHandler.groundClear(pr.origin, 40)
			local spike = pr.origin ~= nil and (not g or (pr.origin.Y - g.Position.Y) > (def.proj.spikeHeight or 6.2))
			local pw = spike and power * (def.proj.spikeMult or 2.2) or power
			push(root, vel, pw, spike and (def.proj.spikeLift or 0.25) or def.proj.lift, pr.knocker)
			fxEvent:FireAllClients(spike and "volleySpike" or "volleyBoing", model, pos)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, pw)
			stats.hits += 1
			return
		end
		if onHit == "yarn" and root then -- v160 Yarn Ball: tied to the nearest other enemy
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			if ItemHandler.yarnTie then ItemHandler.yarnTie(model, root, def.proj, pr.knocker, pr.shooter) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "sugar" and root then -- v159 Cotton Candy: sugar rush, then the crash
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			push(root, vel, power, def.proj.lift, pr.knocker)
			if ItemHandler.sugarRush then ItemHandler.sugarRush(model, root, def.proj, pr.knocker) end
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "staple" and root then -- v197 Stapler: stapled to the floor (can't move or jump) for a moment
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if CombatUtil.isProtected(model) then fxEvent:FireAllClients("block", pos, model) return end
			local hum = model:FindFirstChildOfClass("Humanoid")
			push(root, vel, power, def.proj.lift, pr.knocker)
			local pin = def.proj.pinTime or 1.2
			if hum then CombatUtil.setMod(hum, "item_staple", { freeze = true, noJump = true }, pin) end
			model:SetAttribute("SOPStapledUntil", os.clock() + pin)
			fxEvent:FireAllClients("stapled", model, pos, pin)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			stats.hits += 1
			return
		end
		if onHit == "bolas" and root then -- v126 Bolas: wrapped round the legs: topple
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			bolasOn(model, root, def)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "pie" and root then -- v126 Pie: splat + the held item goes flying
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			local lostName = pieHit(model, root, def)
			push(root, vel, lostName and power or power * 1.6, def.proj.lift, pr.knocker)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "saw" and root then -- v125 Buzzsaw: hit once each, and the blade flies on
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if not (pr.sawHit and pr.sawHit[model]) then
				if push(root, vel, power, def.proj.lift, pr.knocker) then fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power) end
			end
			sawBounce(pr, pos, result.Normal, model)
			return
		end
		if onHit == "dizzy" and root then -- v123 Sticky Hand: splat on the face: dizzy + a tug toward the thrower
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			local sr = pr.shooter and pr.shooter.Parent and pr.shooter:FindFirstChild("HumanoidRootPart")
			local toward = sr and (sr.Position - root.Position) or -vel
			push(root, toward, power, def.proj.lift, pr.knocker)
			dizzyOn(model, def.proj.dizzyTime or 3)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "ink" and root then -- v120 Ink Bottle: ink over their screen + a small push
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			push(root, vel, power, def.proj.lift, pr.knocker)
			model:SetAttribute("SOPInkUntil", os.clock() + (def.proj.inkTime or 3))
			fxEvent:FireAllClients("ink", model, def.proj.inkTime or 3)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		if onHit == "potato" and root then -- v120 Hot Potato: it sticks to them
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			if ItemHandler.potatoOn then ItemHandler.potatoOn(pr, model) end
			return
		end
		if onHit == "pass" then -- v107 Boomerang: push and keep flying; each person is hit once per throw
			local ex = pr.params.FilterDescendantsInstances
			table.insert(ex, model)
			pr.params.FilterDescendantsInstances = ex
			if root and push(root, vel, power, def.proj.lift, pr.knocker) then
				fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			end
			return true
		end
		if root and push(root, vel, power, def.proj.lift, pr.knocker) then
			if onHit == "ice" then -- v104 Ice Wand: slowed for a moment (blue tint everyone sees)
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum then CombatUtil.setMod(hum, "item_ice", { mult = def.proj.slow or 0.6 }, def.proj.slowTime or 2.5) end
				local hl = model:FindFirstChild("SOPIceTint")
				if hl then hl:Destroy() end
				hl = Instance.new("Highlight")
				hl.Name = "SOPIceTint"
				hl.FillColor = Color3.fromRGB(150, 220, 255)
				hl.OutlineColor = Color3.fromRGB(200, 240, 255)
				hl.FillTransparency = 0.55
				hl.OutlineTransparency = 0.3
				hl.DepthMode = Enum.HighlightDepthMode.Occluded
				hl.Parent = model
				Debris:AddItem(hl, def.proj.slowTime or 2.5)
			end
			fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
			fxEvent:FireAllClients("hit", def.id, pos, model, pr.ownerId, power)
			return
		end
		fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "char", model)
		return
	end
	fxEvent:FireAllClients("projEnd", pr.id, pos, result.Normal, "world", result.Instance)
end

local function stepOne(id, pr, now)
	if not pr.homed and now - pr.t0 >= 0.15 and ItemHandler.uplinkHome and typeof(pr.shooter) == "Instance" and (pr.shooter:GetAttribute("SOPUplinkUntil") or 0) > now then -- v155 Satellite Dish
		pr.homed = true
		if ItemHandler.uplinkHome(id, pr, now) then return true end
	end
	local life = pr.life or pr.def.proj.life
	local t = math.min(now - pr.t0, life)
	local p = Ballistics.pathPos(pr.def.proj, pr.origin, pr.v0, t)
	local d = p - pr.prev
	if d.Magnitude > 1e-3 then
		local res = Workspace:Spherecast(pr.prev, pr.def.proj.radius, d, pr.params)
		if res then
			pr.t = t
			if not onProjectileHit(pr, res) then return true end
			-- v107 Boomerang: it flew on through the person it hit (they're now ignored by this throw)
		end
	end
	if p.Y < WATER_Y and pr.prev.Y >= WATER_Y then -- into the arena water: it splashes and is gone (a pearl or fireball fizzles)
		local f = (pr.prev.Y - WATER_Y) / math.max(pr.prev.Y - p.Y, 1e-3)
		fxEvent:FireAllClients("projEnd", id, pr.prev:Lerp(p, f), Vector3.new(0, 1, 0), "water")
		return true
	end
	if t >= life or p.Y < -120 then
		fxEvent:FireAllClients("projEnd", id, p, Vector3.new(0, 1, 0), pr.def.proj.path == "boomerang" and "catch" or "expire")
		return true
	end
	pr.prev = p
	return false
end
local function stepProjectiles(dt)
	if next(active) == nil then return end
	local now = os.clock()
	for id, pr in pairs(active) do
		local ok, done = pcall(stepOne, id, pr, now)
		if not ok then
			warn("[ItemHandler] projectile " .. tostring(pr.def.id) .. ": " .. tostring(done))
			pcall(function() fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "expire") end)
			active[id] = nil -- only the broken one goes
		elseif done then
			active[id] = nil
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, e = pcall(stepProjectiles, dt)
	if not ok then warn("[ItemHandler] projectile step: " .. tostring(e)) end
end)

local function launch(def, shooter, knocker, ownerId, origin, dir, charge, nonce)
	local count = 0
	for _, pr in pairs(active) do if pr.shooter == shooter then count += 1 end end
	if count >= MAX_PER_SHOOTER then return false end
	nextId += 1
	local speed = Ballistics.speedFor(def.proj, charge)
	local v0 = dir.Unit * speed
	local pr = { id = nextId, def = def, shooter = shooter, knocker = knocker, ownerId = ownerId, origin = origin, v0 = v0,
		charge = charge, t0 = os.clock(), prev = origin, params = castParams(shooter), t = 0,
		life = Ballistics.pathLife(def.proj, v0) } -- v107: a boomerang's flight ends when it is back
	active[nextId] = pr
	stats.projectiles += 1
	fxEvent:FireAllClients("proj", nextId, def.id, origin, v0, def.proj.gravity, shooter, ownerId, nonce or 0)
	return pr
end
ItemHandler._active = active
ItemHandler._launch = launch -- v112: the Mirror Shield (defined above) re-launches reflected shots

-- ===== targeting for "target" items (Swapper) =====
local function pickTarget(char, origin, dir, range, coneDeg)
	local best, bestScore = nil, math.huge
	for _, e in ipairs(CombatUtil.getTargets(char)) do
		local to = (e.root.Position - origin)
		local dist = to.Magnitude
		-- v108: never swap into someone who is already falling away below you (knocked off): that only trades places
		-- with a KO (you'd fall instead of them)
		local fallingAway = to.Y < -10 and e.root.AssemblyLinearVelocity.Y < -20
		if dist > 0.5 and dist <= range and not fallingAway then
			local along = to:Dot(dir)
			if along > 0 then
				local perp = (to - dir * along).Magnitude
				local ang = math.deg(math.acos(math.clamp(along / dist, -1, 1)))
				if ang <= coneDeg or perp <= 3.5 then
					local p = RaycastParams.new()
					p.FilterType = Enum.RaycastFilterType.Exclude
					p.FilterDescendantsInstances = { char, e.model, projFolder }
					p.IgnoreWater = true
					local blocked = Workspace:Raycast(origin, to, p)
					if not blocked then
						local score = ang + dist * 0.02
						if score < bestScore then best, bestScore = e, score end
					end
				end
			end
		end
	end
	return best
end
ItemHandler.pickTarget = pickTarget

-- ===== shield bubble (the ForceField named SOPShield is what makes CombatUtil.isProtected true) =====
local function shieldUp(char, root, duration)
	local ff = CombatUtil.addShield(char, duration)
	ff.Visible = false
	local old = char:FindFirstChild("SOPShieldBubble")
	if old then old:Destroy() end
	local b = Instance.new("Part")
	b.Name = "SOPShieldBubble"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(7.5, 7.5, 7.5)
	b.Material = Enum.Material.ForceField
	b.Color = Color3.fromRGB(110, 200, 255)
	b.Transparency = 0
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.Massless = true
	b.CastShadow = false
	b.CFrame = root.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0 = b
	w.Part1 = root
	w.Parent = b
	b.Parent = char
	ff.Destroying:Connect(function() if b.Parent then b:Destroy() end end)
	Debris:AddItem(b, duration + 0.5)
end

local function energyFx(root, duration)
	local att = Instance.new("Attachment")
	att.Name = "SOPEnergyFX"
	att.Position = Vector3.new(0, -2.4, 0)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 26
	pe.Lifetime = NumberRange.new(0.35, 0.6)
	pe.Speed = NumberRange.new(2, 4)
	pe.SpreadAngle = Vector2.new(70, 70)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(170, 255, 90), Color3.fromRGB(255, 240, 120))
	pe.LightEmission = 0.8
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = att
	att.Parent = root
	Debris:AddItem(att, duration)
end

-- ===== Feather: slow fall + mid-air flaps. A player's own client runs the physics (it owns its character); the server
-- marks the time window and runs the same slow fall for bots (server-owned). =====
local featherBots = {} -- [model] = { untilT, cap }
local function featherUp(char, root, def)
	local untilT = os.clock() + def.duration
	char:SetAttribute("FeatherUntil", untilT)
	char:SetAttribute("FeatherFlaps", def.flaps or 2)
	local old = root:FindFirstChild("SOPFeatherFX")
	if old then old:Destroy() end
	local att = Instance.new("Attachment")
	att.Name = "SOPFeatherFX"
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.6, 1)
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, -2, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	pe.LightEmission = 0.5
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = att
	att.Parent = root
	Debris:AddItem(att, def.duration)
	if not Players:GetPlayerFromCharacter(char) then featherBots[char] = { untilT = untilT, cap = def.fallCap or 16 } end
	fxEvent:FireAllClients("feather", char, def.duration, def.flaps or 2)
end
ItemHandler.featherUp = featherUp
RunService.Heartbeat:Connect(function()
	if next(featherBots) == nil then return end
	local now = os.clock()
	for m, f in pairs(featherBots) do
		local r = m.Parent and m:FindFirstChild("HumanoidRootPart")
		if not r or now > f.untilT then
			featherBots[m] = nil
		else
			local v = r.AssemblyLinearVelocity
			if v.Y < -f.cap and not r:FindFirstChild("SOPItemKnock") then r.AssemblyLinearVelocity = Vector3.new(v.X, -f.cap, v.Z) end
		end
	end
end)

-- ===== placed items (Bear Trap, TNT): a copy of the held model is set on the ground in front of you =====
local placedFolder = Workspace:FindFirstChild("SOPPlaced")
if not placedFolder then placedFolder = Instance.new("Folder") placedFolder.Name = "SOPPlaced" placedFolder.Parent = Workspace end

-- v103 Golden Apple: item hits push you half as far for a few seconds (gold outline + sparkles everyone can see)
local appleTok = setmetatable({}, { __mode = "k" })
local function appleUp(char, def)
	local untilT = os.clock() + def.duration
	char:SetAttribute("SOPKnockResist", def.knockResist or 0.5)
	char:SetAttribute("SOPKnockResistUntil", untilT)
	local tok = {}
	appleTok[char] = tok
	local hl = char:FindFirstChild("SOPAppleGlow")
	if hl then hl:Destroy() end
	hl = Instance.new("Highlight")
	hl.Name = "SOPAppleGlow"
	hl.FillColor = Color3.fromRGB(255, 205, 60)
	hl.OutlineColor = Color3.fromRGB(255, 225, 120)
	hl.FillTransparency = 0.82
	hl.OutlineTransparency = 0.15
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = char
	local root = char:FindFirstChild("HumanoidRootPart")
	local pe
	if root then
		pe = Instance.new("ParticleEmitter")
		pe.Name = "SOPAppleSparkle"
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 14 pe.Lifetime = NumberRange.new(0.5, 0.9) pe.Speed = NumberRange.new(1, 2.5)
		pe.SpreadAngle = Vector2.new(180, 180) pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 215, 90))
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = root
	end
	fxEvent:FireAllClients("apple", char, def.duration)
	task.delay(def.duration, function()
		if appleTok[char] ~= tok then return end
		appleTok[char] = nil
		if hl.Parent then hl:Destroy() end
		if pe and pe.Parent then pe:Destroy() end
		if char.Parent then char:SetAttribute("SOPKnockResist", nil) char:SetAttribute("SOPKnockResistUntil", nil) end
	end)
end
local placed = {} -- list of { kind, model, owner, knocker, ownerId, pos, t0, def }
local function groundAhead(char, root, look, ahead)
	local ex = { char, projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, e.model) end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ex
	params.IgnoreWater = true
	for _, dist in ipairs({ ahead, ahead * 0.5, 0 }) do
		local from = root.Position + look * dist + Vector3.new(0, 1, 0)
		local res = Workspace:Raycast(from, Vector3.new(0, -9, 0), params)
		if res and res.Normal.Y > 0.6 and res.Position.Y > WATER_Y + 0.5 then return res.Position end
	end
	return nil
end
local function buildPlaced(tool, cf, name)
	local m = Instance.new("Model")
	m.Name = name
	local h = tool:FindFirstChild("Handle")
	for _, p in ipairs(tool:GetChildren()) do
		if p:IsA("BasePart") and p ~= h then
			local c = p:Clone()
			for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
			c.CFrame = cf * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
			c.Parent = m
		end
	end
	m.Parent = placedFolder
	return m
end
local function removePlaced(entry, delay)
	entry.dead = true
	if delay and delay > 0 then Debris:AddItem(entry.model, delay) elseif entry.model.Parent then entry.model:Destroy() end
end
-- v201 TNT countdown: a server-made BillboardGui (so every player sees the same number) with whole seconds left.
-- stepPlaced sets the number each second; the last 3 go red (ItemClient adds a local pop + beep). Gone with the TNT.
local TNT_WHITE, TNT_RED = Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 52, 52)
function ItemHandler.tntCountdownSet(bb, n)
	local lbl = bb and bb:FindFirstChild("Num")
	if not lbl then return end
	lbl.Text = tostring(n)
	lbl.TextColor3 = n <= 3 and TNT_RED or TNT_WHITE
	bb:SetAttribute("Left", n)
end
function ItemHandler.tntCountdown(m, spot, fuse)
	local host = Instance.new("Part") -- its own invisible anchor above the bundle (works whatever parts the TNT model has)
	host.Name = "SOPFuseCountdownHost"
	host.Size = Vector3.new(0.2, 0.2, 0.2)
	host.Transparency = 1
	host.Anchored = true host.CanCollide = false host.CanQuery = false host.CanTouch = false host.CastShadow = false host.Massless = true
	host.CFrame = CFrame.new(spot + Vector3.new(0, 4.6, 0))
	host.Parent = m
	local bb = Instance.new("BillboardGui")
	bb.Name = "SOPFuseCountdown"
	bb.Adornee = host
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.MaxDistance = 160
	bb.Size = UDim2.new(3.2, 46, 3.2, 46) -- grows up close, never smaller than ~46 px far away (phone-readable at 60+ studs)
	bb.ClipsDescendants = false
	local lbl = Instance.new("TextLabel")
	lbl.Name = "Num"
	lbl.BackgroundTransparency = 1
	lbl.AnchorPoint = Vector2.new(0.5, 0.5)
	lbl.Position = UDim2.fromScale(0.5, 0.5)
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextScaled = true
	lbl.TextStrokeTransparency = 1
	lbl.Parent = bb
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(28, 16, 12)
	st.Thickness = 4
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = lbl
	local sc = Instance.new("UIScale") -- ItemClient pops this locally on each new number
	sc.Name = "Pop"
	sc.Parent = lbl
	ItemHandler.tntCountdownSet(bb, math.max(1, math.ceil(fuse - 1e-6)))
	bb.Parent = host
	return bb
end
local function place(char, root, knocker, ownerId, def, tool, look)
	if def.place.kind == "cloud" then return ItemHandler.placeCloud(char, root, knocker, ownerId, def, look) end -- v115 Cloud Jar
	local spot = groundAhead(char, root, look, def.place.ahead or 3)
	if not spot then return false end
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then flat = Vector3.new(0, 0, -1) end
	local kind = def.place.kind
	local cf = CFrame.lookAt(spot, spot + flat.Unit)
	if kind == "tnt" then cf = cf * CFrame.new(0, 0.6, 0) end -- the bundle is centred on its origin
	if kind == "boombox" then cf = cf * CFrame.new(0, 0.98, 0) end -- v122: the box hangs under its carry handle
	if kind == "clock" then cf = cf * CFrame.new(0, 0.4, 0) end -- v128: the bomb is centred on its origin, feet 0.4 below
	local m
	local spots
	if kind == "paint" then -- v129 Paint Bucket: a row of paint puddles, not the bucket
		m, spots = ItemHandler.paintTrail(char, spot, flat.Unit, def)
	else
		m = buildPlaced(tool, cf, "SOP" .. def.id)
	end
	m:SetAttribute("Owner", ownerId)
	if kind == "mimic" then -- v142 Treasure Chest: set down big, mouth facing where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.2) end)
	end
	if kind == "frost" then -- v143 Snowman: set down big, smiling back at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "rain" then -- v143 Rain Cloud: floats up, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 3.2) end)
		m:PivotTo(CFrame.lookAt(spot, spot - flat.Unit) + Vector3.new(0, def.place.height or 6, 0))
	end
	if kind == "sun" then -- v145 Sunflower: planted big, smiling at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "top" then -- v145 Spinning Top: big, on its tip
		m.WorldPivot = CFrame.new(spot)
		pcall(function() m:ScaleTo(def.place.scale or 3.0) end)
	end
	if kind == "tape" then -- v148 Traffic Cones: two cones with caution tape between them, across where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		local right = Vector3.new(-flat.Unit.Z, 0, flat.Unit.X)
		local w = def.place.width or 7
		local cfA = CFrame.lookAt(spot - right * w / 2, spot - right * w / 2 + flat.Unit)
		m:PivotTo(cfA)
		local m2 = m:Clone()
		m2:PivotTo(cfA + right * w)
		for _, c in ipairs(m2:GetChildren()) do c.Parent = m end
		m2:Destroy()
		local tape = Instance.new("Part")
		tape.Name = "Tape" tape.Anchored = true tape.CanCollide = false tape.CanQuery = false tape.CanTouch = false tape.CastShadow = false
		tape.Material = Enum.Material.Neon tape.Color = Color3.fromRGB(255, 220, 40)
		tape.Size = Vector3.new(w, 0.25, 0.08)
		tape.CFrame = CFrame.lookAt(spot + Vector3.new(0, 1.2, 0), spot + Vector3.new(0, 1.2, 0) + flat.Unit)
		tape.Parent = m
		m:SetAttribute("SOPTapeA", spot - right * w / 2)
		m:SetAttribute("SOPTapeB", spot + right * w / 2)
	end
	if kind == "crab" then -- v155 Crab: set down big, smiling back at you (it scuttles sideways)
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dish" then -- v155 Satellite Dish: set up big, dish aimed where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "penguin" then -- v156 Penguin: a plush bodyguard
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "windmill" then -- v156 Pinwheel: planted big, wheel facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 3.0) end)
	end
	if kind == "gumball" or kind == "catapult" then -- v157 Gumball Machine / Catapult: set down big, facing where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "octopus" then -- v159 Octopus: a big plush, looking at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "train" then -- v160 Toy Train: set down big, facing the way it will chug
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dartboard" or kind == "lighthouse" then -- v160 Dartboard / Lighthouse: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hedgehog" or kind == "volcano" then -- v161 Hedgehog / Volcano: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "mower" then -- v161 Lawnmower: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "scarecrow" then -- v163 Scarecrow: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hydrant" then -- v163 Fire Hydrant: front nozzle points the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "cauldron" then -- v164 Cauldron: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "telescope" then -- v172 Telescope: set down big, looking out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "easel" then -- v176 Easel: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "dreamcatcher" then -- v176 Dreamcatcher: set down big; v177: it HANGS in the air (its origin is the hoop centre, so it was half in the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		local up = spot + Vector3.new(0, def.place.hover or 3.8, 0)
		m:PivotTo(CFrame.lookAt(up, up - flat.Unit))
	end
	if kind == "sprinkler" then -- v197 Sprinkler: set down big, its fan of spray facing the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "tent" or kind == "radio" then -- v197 Tent / Radio: set down big, door / speakers toward you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "llama" then -- v190 Llama: set down big, looking out the way you face (its back to you)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "robotArm" then -- v188 Robot Arm: set down big, reaching out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "mushroomLamp" then -- v188 Mushroom Lamp: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "toilet" or kind == "bathtub" then -- v187 Toilet / Bathtub: set down big, front toward you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "harp" then -- v184 Harp: set down big, strings fanning out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "microscope" or kind == "tetherball" then -- v182 Microscope / Tetherball: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "piano" then -- v181 Piano: set down big, keyboard lane out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "hammock" then -- v179 Hammock: set down big, strung across in front of you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "typewriter" then -- v175 Typewriter: set down big, keys firing out the way you face
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "sled" then -- v172 Sled: set down big, rope toward you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "traffic" or kind == "metronome" then -- v170 Traffic Light / Metronome: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "jukebox" or kind == "well" then -- v169 Jukebox / Wishing Well: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "gramophone" or kind == "phone" or kind == "seesaw" then -- v168 Gramophone / Rotary Phone / Seesaw: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "ship" then -- v167 Toy Ship: set down facing the way it will sail
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "igloo" or kind == "bonsai" or kind == "windsock" then -- v167 Igloo / Bonsai / Windsock: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "mouse" then -- v165 Wind-up Mouse: set down big, facing the way you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "tiki" or kind == "totem" then -- v165 Tiki Torch / Totem Pole: set down big, facing you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "robot" then -- v149 Toy Robot: set down big, facing the way it will march
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "belt" then -- v149 Hot Dog: the hot dog lies at the start of a mustard conveyor stripe
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.2) end)
		local back = spot - flat.Unit * 1.2 + Vector3.new(0, 0.45, 0)
		m:PivotTo(CFrame.lookAt(back, back + flat.Unit) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0))
		spots = {}
		local pl = def.place
		local n = math.floor((pl.length or 18) / (pl.seg or 3))
		for k = 0, n - 1 do
			local c = spot + flat.Unit * ((pl.seg or 3) * (k + 0.5))
			local g = ItemHandler.groundClear and ItemHandler.groundClear(c + Vector3.new(0, 4, 0), 10)
			if g then
				local gp = g.Position
				local b = Instance.new("Part")
				b.Name = "Belt" .. k
				b.Anchored = true b.CanCollide = false b.CanQuery = false b.CanTouch = false b.CastShadow = false
				b.Material = Enum.Material.SmoothPlastic b.Color = Color3.fromRGB(255, 200, 40)
				b.Size = Vector3.new(pl.width or 3.2, 0.14, (pl.seg or 3) + 0.05)
				b.CFrame = CFrame.lookAt(gp + Vector3.new(0, 0.08, 0), gp + Vector3.new(0, 0.08, 0) + flat.Unit)
				b.Parent = m
				table.insert(spots, gp)
			end
		end
	end
	if kind == "teddy" then -- v150 Teddy Bear: sits there smiling back at you
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "board" then -- v151 Skateboard: lying there, nose where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "lava" or kind == "pin" then -- v148 Lava Lamp / Bowling Pin: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot - flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "shroom" then -- v141 Bounce Shroom: set down full size
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.6) end)
	end
	if kind == "flipper" then -- v139 Pinball Flipper: set down big, paddle pointing right of where you look
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "snail" or kind == "jelly" then -- v138 Snail / Jelly: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "cactus" then -- v134 Cactus: planted big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.6) end)
	end
	if kind == "rake" then -- v134 Garden Rake: lying flat in the grass, tines down, handle pointing away from you
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.6) end)
		m:PivotTo(CFrame.lookAt(spot + Vector3.new(0, 0.12, 0), spot + Vector3.new(0, 0.12, 0) + flat.Unit) * CFrame.Angles(-math.pi / 2, 0, 0))
	end
	if kind == "disco" then -- v134 Disco Ball: floats up over the spot and hangs there
		m.WorldPivot = CFrame.new(spot)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
		m:PivotTo(CFrame.new(spot + Vector3.new(0, def.place.height or 7, 0)))
	end
	if kind == "duck" then -- v132 Rubber Duck: set down big and cute
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.9) end)
	end
	if kind == "gong" then -- v131 Gong: set down big
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.0) end)
	end
	if kind == "clock" then -- v128 Clock Bomb: set down big enough to read (scaled up from the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 2.4) end)
	end
	if kind == "boombox" then -- v122 polish: set down it's a big speaker box (scaled up from the ground)
		m.WorldPivot = CFrame.lookAt(spot, spot + flat.Unit)
		pcall(function() m:ScaleTo(def.place.scale or 1.8) end)
	end
	if kind == "pad" then -- v107 Jump Pad: a glowing chevron on top shows which way it launches
		for i, side in ipairs({ -1, 1 }) do
			local c = Instance.new("Part")
			c.Name = "PadArrow" .. i
			c.Size = Vector3.new(0.16, 0.06, 0.95)
			c.Material = Enum.Material.Neon
			c.Color = Color3.fromRGB(235, 255, 225)
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false c.CastShadow = false
			c.CFrame = cf * CFrame.new(side * 0.28, 0.9, -0.15) * CFrame.Angles(0, math.rad(side * 38), 0) -- front ends meet: a ^ pointing the launch way
			c.Parent = m
		end
	end
	if kind == "decoy" then -- v114: your name over its head, so it reads as you
		m:SetAttribute("Decoy", true)
		m:SetAttribute("OwnerName", char.Name)
		local big
		for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and (not big or p.Size.Magnitude > big.Size.Magnitude) then big = p end end
		m.PrimaryPart = big
		local hum0 = char:FindFirstChildOfClass("Humanoid")
		if big then
		local bb = Instance.new("BillboardGui")
		bb.Name = "DecoyTag"
		bb.Size = UDim2.fromOffset(160, 30)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 5.6, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 120
		local tl = Instance.new("TextLabel")
		tl.Size = UDim2.fromScale(1, 1)
		tl.BackgroundTransparency = 1
		tl.Text = hum0 and hum0.DisplayName ~= "" and hum0.DisplayName or char.Name
		tl.TextColor3 = Color3.new(1, 1, 1)
		tl.TextStrokeTransparency = 0.4
		tl.Font = Enum.Font.GothamBold
		tl.TextScaled = true
		tl.Parent = bb
		local at = Instance.new("Attachment") at.Name = "DecoyTagAt" at.Parent = big
		at.WorldPosition = spot
		bb.Adornee = at
		bb.Parent = big
		end
	end
	if kind == "trap" or kind == "banana" or kind == "pad" or kind == "decoy" or kind == "cannon" or kind == "tramp" or kind == "pinata" or kind == "boombox" then
		local mine = {}
		for _, e in ipairs(placed) do if not e.dead and e.kind == kind and e.owner == char then table.insert(mine, e) end end
		while #mine >= (def.place.maxPerOwner or 2) do removePlaced(table.remove(mine, 1)) end
	end
	if kind == "tnt" then ItemHandler.tntCountdown(m, spot, def.place.fuse or 5) end -- v201: big 5-4-3-2-1 over the TNT, everyone sees it
	table.insert(placed, { kind = kind, model = m, owner = char, knocker = knocker, ownerId = ownerId, pos = spot, t0 = os.clock(), def = def,
		dir = flat.Unit, cool = {}, spots = spots })
	fxEvent:FireAllClients("placed", def.id, spot, m, def.place.fuse or 0)
	return true
end
ItemHandler.placed = placed
-- v200 self-affect: where a fighter's own ARMED self-affect things are (BotAI steps around them). { pos, r, key }
function CombatUtil.ownHazards(model)
	local out = {}
	if not model then return out end
	for _, e in ipairs(placed) do
		if not e.dead and e.owner == model and e.def and e.def.selfAffect and typeof(e.pos) == "Vector3" and e.model and e.model.Parent
			and CombatUtil.selfEx(e) == nil then
			local p = e.def.place or {}
			local r = math.max(CombatUtil.selfLeaveR(e), (p.blastRadius or p.radius or p.trigger or p.reach or p.popR or 3) + 1.5)
			local at = e.cpos and Vector3.new(e.cpos.X, e.pos.Y, e.cpos.Z) or e.pos
			table.insert(out, { pos = at, r = math.clamp(r, 3.5, 16), key = e })
		end
	end
	for _, g in ipairs(ItemHandler.glues or {}) do
		if g.owner == model and g.def and g.def.selfAffect and CombatUtil.selfEx(g) == nil then table.insert(out, { pos = g.pos, r = g.R + 1.5, key = g }) end
	end
	for _, g in ipairs(ItemHandler.caltrops or {}) do
		if g.owner == model and g.def and g.def.selfAffect and CombatUtil.selfEx(g) == nil then
			for _, s in ipairs(g.spikes) do table.insert(out, { pos = s.pos, r = 2.6, key = s }) end
		end
	end
	return out
end
local placeAcc = 0
local function stepPlaced(dt)
	placeAcc += dt
	if placeAcc < 0.05 then return end
	placeAcc = 0
	local now = os.clock()
	for i = #placed, 1, -1 do
		local e = placed[i]
		local p = e.def.place
		if e.def.selfAffect and not e.ownerFree and not e.dead then CombatUtil.selfEx(e) end -- v200: notice the owner stepping out (even between beats/bongs)
		if e.dead or not e.model.Parent then
			table.remove(placed, i)
		elseif e.kind == "tnt" then
			local fuseT = p.fuse or 5
			if now - e.t0 < fuseT then -- v201: whole seconds left on the billboard (5,4,3,2,1)
				local left = math.max(1, math.ceil(fuseT - (now - e.t0) - 1e-6))
				if e.cdLeft ~= left then
					e.cdLeft = left
					local bb = e.model:FindFirstChild("SOPFuseCountdown", true)
					if bb then ItemHandler.tntCountdownSet(bb, left) end
				end
			end
			if now - e.t0 >= fuseT then
				removePlaced(e)
				table.remove(placed, i)
				blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
			end
		elseif e.kind == "mimic" then -- v142 Treasure Chest: a mimic. CHOMP the first enemy who walks up, spit them out
			if not e.announced then e.announced = true fxEvent:FireAllClients("mimicSet", e.model) end
			if e.done then
				removePlaced(e, 0.6)
				table.remove(placed, i)
			elseif e.chomping then
				-- (the chomp runs on its own clock)
			elseif now - e.t0 > (p.life or 25) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.2) and d.Y > -1 and d.Y < 6 then
						if CombatUtil.isProtected(t.model) then
							if now - (e.lastBlock or 0) > 1 then e.lastBlock = now fxEvent:FireAllClients("block", t.root.Position, t.model) end
						elseif ItemHandler.mimicChomp then
							e.chomping = true
							ItemHandler.mimicChomp(e, t)
							break
						end
					end
				end
			end
		elseif e.kind == "frost" then -- v143 Snowman: a freezing aura; stay too long and you freeze solid
			if not e.announced then e.announced = true fxEvent:FireAllClients("frostOn", e.model, e.pos, p.radius or 12, p.life or 10) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.frostStep then
				ItemHandler.frostStep(e, now)
			end
		elseif e.kind == "rain" then -- v143 Rain Cloud: chases the nearest enemy, rains on them, ZAP at the end
			if not e.announced then e.announced = true fxEvent:FireAllClients("rainOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.5)
				table.remove(placed, i)
				if ItemHandler.rainZap then ItemHandler.rainZap(e) end
			elseif ItemHandler.rainStep then
				ItemHandler.rainStep(e, now)
			end
		elseif e.kind == "sun" then -- v145 Sunflower: the owner basks near it
			if not e.announced then e.announced = true fxEvent:FireAllClients("sunOn", e.model, e.owner, e.pos, p.radius or 9, p.life or 15) end
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif e.owner and e.owner.Parent and now - (e.lastT or 0) >= 0.2 then
				e.lastT = now
				local r = e.owner:FindFirstChild("HumanoidRootPart")
				if r then
					local d = r.Position - e.pos
					local inside = Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 9) and math.abs(d.Y) < 10
					if inside then e.owner:SetAttribute("SOPSunUntil", now + 0.45) end
					if inside ~= (e.inside == true) then e.inside = inside fxEvent:FireAllClients("sunIn", e.owner, inside) end
				end
			end
		elseif e.kind == "top" then -- v145 Spinning Top: a whirlpool, then everyone flung off
			if not e.announced then e.announced = true fxEvent:FireAllClients("topSpin", e.model, e.pos, p.life or 3.5, p.radius or 10) end
			if now - e.t0 > (p.life or 3.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
				if ItemHandler.topFling then ItemHandler.topFling(e) end
			elseif ItemHandler.topStep then
				ItemHandler.topStep(e, now)
			end
		elseif e.kind == "tape" then -- v148 Traffic Cones: run into the tape and you trip
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) and ItemHandler.tapeStep then
				ItemHandler.tapeStep(e, now)
			end
		elseif e.kind == "lava" then -- v148 Lava Lamp: lobs lava blobs around
			if not e.announced then e.announced = true fxEvent:FireAllClients("lavaOn", e.model, p.life or 4.5) end
			if now - e.t0 > (p.life or 4.5) then
				removePlaced(e, 0.8)
				table.remove(placed, i)
			elseif now - (e.lastBlob or 0) >= (p.every or 0.35) and ItemHandler.lavaBlob then
				e.lastBlob = now
				ItemHandler.lavaBlob(e)
			end
		elseif e.kind == "robot" then -- v149 Toy Robot: marches straight on, bulldozing
			if not e.announced then e.announced = true fxEvent:FireAllClients("robotOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 2.5) then
				fxEvent:FireAllClients("robotOff", e.model, e.rpos or e.pos)
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.robotStep then
				ItemHandler.robotStep(e, now)
			end
		elseif e.kind == "belt" then -- v149 Hot Dog: mustard conveyor
			if not e.announced then e.announced = true fxEvent:FireAllClients("beltOn", e.model, e.dir, p.life or 10, p.speed or 21) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.beltStep then
				ItemHandler.beltStep(e, now)
			end
		elseif e.kind == "teddy" then -- v150 Teddy Bear: a substitute for its owner's next hit
			if not e.announced then
				e.announced = true
				ItemHandler.teddyOf = ItemHandler.teddyOf or setmetatable({}, { __mode = "k" })
				if e.owner then ItemHandler.teddyOf[e.owner] = e end
				fxEvent:FireAllClients("teddySet", e.model, e.owner, p.life or 15)
			end
			if now - e.t0 > (p.life or 15) then
				if ItemHandler.teddyOf and e.owner and ItemHandler.teddyOf[e.owner] == e then ItemHandler.teddyOf[e.owner] = nil end
				removePlaced(e)
				table.remove(placed, i)
			end
		elseif e.kind == "board" then -- v151 Skateboard: the first enemy to step on rides it away
			if e.rideDone or now - e.t0 > (p.life or 20) then
				removePlaced(e, e.rideDone and 0.3 or 0)
				table.remove(placed, i)
			elseif e.rider then
				if ItemHandler.boardStep then ItemHandler.boardStep(e, now) end
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.7) and d.Y > 0 and d.Y < 5.5 and not CombatUtil.isProtected(t.model) then
						e.rider = t
						e.rideT = now
						e.lastT = now
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						fxEvent:FireAllClients("boardRide", t.model, e.model, p.rideTime or 1.8)
						stats.hits += 1
						break
					end
				end
			end
		elseif e.kind == "pin" then -- v148 Bowling Pin: the first enemy who bumps it topples, domino chain
			if e.done then
				removePlaced(e, 0.8)
				table.remove(placed, i)
			elseif now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) then
						e.done = true
						if ItemHandler.pinStrike then ItemHandler.pinStrike(e, t) end
						break
					end
				end
			end
		elseif e.kind == "shroom" then -- v141 Bounce Shroom: bounce whoever steps on it onto the nearest other person
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 1.9) + 6)) do -- (3D distance: the root is ~3 above the cap)
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.9) and d.Y > 0 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 1.5)
						if ItemHandler.shroomBounce then ItemHandler.shroomBounce(e, t) end
					end
				end
			end
		elseif e.kind == "mine" then -- v139 Bomb Bag land mine
			if now - e.t0 > (p.mineLife or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.5) and d.Y > -2 and d.Y < 6 then
						removePlaced(e)
						table.remove(placed, i)
						blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
						fxEvent:FireAllClients("mineBoom", e.pos)
						break
					end
				end
			end
		elseif e.kind == "flipper" then -- v139 Pinball Flipper: flips whoever comes close, swats shots back
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				e.cd = e.cd or {}
				local fwd = e.model:GetPivot().LookVector
				local side = Vector3.new(-fwd.Z, 0, fwd.X) -- the flick goes sideways across the paddle
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 4.5) and d.Y > -2 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 0.8)
						local dir = (side + fwd * 0.6)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, dir, p.knock or 50, p.lift or 0.45, e.knocker) then
							fxEvent:FireAllClients("flip", e.pos, t.model, e.model)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 50)
						end
					end
				end
				local act = ItemHandler._active
				if act and ItemHandler._launch then
					local swats = {}
					for id, pr in pairs(act) do
						if pr.shooter ~= e.owner and pr.prev and (pr.prev - (e.pos + Vector3.new(0, 1.5, 0))).Magnitude <= (p.swat or 6) and pr.def.proj.path ~= "boomerang" then
							table.insert(swats, { id = id, pr = pr })
						end
					end
					for _, sw in ipairs(swats) do
						local pr = sw.pr
						act[sw.id] = nil
						fxEvent:FireAllClients("projEnd", sw.id, pr.prev, Vector3.new(0, 1, 0), "reflect", e.model)
						local back = pr.origin - pr.prev
						if back.Magnitude > 0.5 then
							ItemHandler._launch(pr.def, e.owner, e.knocker, e.ownerId, pr.prev + back.Unit * 1.5, (back.Unit + Vector3.new(0, 0.05, 0)).Unit, 1, 0)
						end
						fxEvent:FireAllClients("flip", e.pos, nil, e.model)
					end
				end
			end
		elseif e.kind == "snail" then -- v138 Snail: creeps after the nearest enemy; touch = BOOM
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.8) then
				e.lastT = e.lastT or now
				local best, bd = nil, p.sight or 60
				for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
					local dd = (t.root.Position - e.pos).Magnitude
					if dd < bd then best, bd = t, dd end
				end
				if best then
					local to = best.root.Position - e.pos
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= (p.touch or 2.4) and math.abs(to.Y) < 5 then
						removePlaced(e)
						table.remove(placed, i)
						blast(e.def.id, p, e.pos + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
						fxEvent:FireAllClients("snailBoom", e.pos)
					elseif fl.Magnitude > 0.5 then
						local sdt = math.min(0.2, now - (e.lastT or now)) -- (stepPlaced runs every ~0.05 s; dt is one frame)
						local np = e.pos + fl.Unit * math.min((p.speed or 4.5) * sdt, fl.Magnitude)
						local g = ItemHandler.groundUnderAny and ItemHandler.groundUnderAny(e.model, np + Vector3.new(0, 2.5, 0), 6)
						if g then -- only crawl where there is ground (it won't follow you off a pillar edge)
							e.pos = g.Position
							e.model:PivotTo(CFrame.lookAt(e.pos, e.pos + fl.Unit))
						end
						e.lastT = now
					end
				end
			end
		elseif e.kind == "jelly" then -- v138 Jelly: anyone flying through it is caught and stops dead
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			else
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 3.4) + 4)) do
					local d = t.root.Position - e.pos
					local v = t.root.AssemblyLinearVelocity
					local fast = Vector3.new(v.X, 0, v.Z).Magnitude >= (p.speedMin or 22) or t.root:FindFirstChild("SOPItemKnock") ~= nil
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 3.4) and d.Y > -2 and d.Y < 6 and fast and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + 0.5
						for _, n in ipairs({ "SOPItemKnock", "SOPDough", "SOPPuff", "SOPRecoil", "SOPIceSlide" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
						pcall(function() t.root.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0) * 0.2, 0) end)
						fxEvent:FireAllClients("jellyCatch", e.pos, t.model, e.model)
					end
				end
			end
		elseif e.kind == "cactus" then -- v134 Cactus: a prickly bumper; touch it and you bounce off (anyone but the owner)
			if now - e.t0 > (p.life or 15) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				e.cd = e.cd or {}
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					local fl = Vector3.new(d.X, 0, d.Z)
					if fl.Magnitude <= (p.radius or 2.3) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + (p.rearm or 0.7)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, fl.Magnitude > 0.2 and fl or Vector3.new(1, 0, 0), p.knock or 36, p.lift or 0.35, e.knocker) then
							fxEvent:FireAllClients("prick", e.pos, t.model, e.model)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 36)
						end
					end
				end
			end
		elseif e.kind == "rake" then -- v134 Garden Rake: step on it, WHACK, dizzy
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						fxEvent:FireAllClients("rake", e.pos, t.model, e.model)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif ItemHandler.dizzyOn then
							ItemHandler.dizzyOn(t, p.dizzy or 2.5, e.knocker)
							stats.hits += 1
						end
						removePlaced(e, 0.8)
						table.remove(placed, i)
						break
					end
				end
			end
		elseif e.kind == "disco" then -- v134 Disco Ball: everyone under it sways side to side on the beat
			if now - e.t0 > (p.life or 5) then
				removePlaced(e)
				table.remove(placed, i)
			else
				e.beats = e.beats or 0
				if now - e.t0 >= e.beats * (p.beat or 0.5) then
					e.beats += 1
					if ItemHandler.discoBeat then ItemHandler.discoBeat(e) end
				end
			end
		elseif e.kind == "crab" then -- v155 Crab: scuttles sideways back and forth, pinching
			if not e.announced then e.announced = true fxEvent:FireAllClients("crabOn", e.model, p.life or 14) end
			if now - e.t0 > (p.life or 14) then
				fxEvent:FireAllClients("crabOff", e.model, e.pos)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.crabStep then
				ItemHandler.crabStep(e, now)
			end
		elseif e.kind == "dish" then -- v155 Satellite Dish: the owner's shots get a satellite lock
			if not e.announced then
				e.announced = true
				fxEvent:FireAllClients("dishOn", e.model, e.owner, p.life or 14)
			end
			if now - e.t0 > (p.life or 14) then
				if ItemHandler.uplinkOf and e.owner and ItemHandler.uplinkOf[e.owner] == e then ItemHandler.uplinkOf[e.owner] = nil end
				if e.owner and e.owner.Parent then e.owner:SetAttribute("SOPUplinkUntil", nil) end
				fxEvent:FireAllClients("dishOff", e.model)
				removePlaced(e, 0.2)
				table.remove(placed, i)
			elseif e.owner and e.owner.Parent and now - e.t0 >= (p.armTime or 0.4) then
				ItemHandler.uplinkOf = ItemHandler.uplinkOf or setmetatable({}, { __mode = "k" })
				ItemHandler.uplinkOf[e.owner] = e
				e.owner:SetAttribute("SOPUplinkUntil", now + 0.3)
			end
		elseif e.kind == "penguin" then -- v156 Penguin: bodyguard, belly-slides into anyone who gets close
			if not e.announced then e.announced = true fxEvent:FireAllClients("penguinOn", e.model, e.owner, p.life or 15) end
			if now - e.t0 > (p.life or 15) or (e.slamsDone or 0) >= (p.slams or 3) or not (e.owner and e.owner.Parent) then
				fxEvent:FireAllClients("penguinOff", e.model, e.pos)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.penguinStep then
				ItemHandler.penguinStep(e, now)
			end
		elseif e.kind == "windmill" then -- v156 Pinwheel: a wind arm sweeps round
			if not e.announced then e.announced = true fxEvent:FireAllClients("windmillOn", e.model, e.pos, p.radius or 12, p.period or 2.2, p.life or 10) end
			if now - e.t0 > (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.windmillStep then
				ItemHandler.windmillStep(e, now)
			end
		elseif e.kind == "gumball" then -- v157 Gumball Machine: random flavours at the nearest enemy
			if not e.announced then e.announced = true fxEvent:FireAllClients("gumballOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) and now - (e.lastShot or 0) >= (p.every or 0.9) and ItemHandler.gumballShot then
				ItemHandler.gumballShot(e, now)
			end
		elseif e.kind == "catapult" then -- v157 Catapult: sky trap
			if e.fired or now - e.t0 > (p.life or 20) then
				removePlaced(e, e.fired and 0.8 or 0)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.trigger or 3.4) and d.Y > -1 and d.Y < 6 then
						if CombatUtil.isProtected(t.model) then
							if now - (e.lastBlock or 0) > 1 then e.lastBlock = now fxEvent:FireAllClients("block", t.root.Position, t.model) end
						elseif ItemHandler.catapultFling then
							e.fired = true
							ItemHandler.catapultFling(e, t)
							break
						end
					end
				end
			end
		elseif e.kind == "octopus" then -- v159 Octopus: grab, reel in, hurl toward the edge
			if not e.announced then e.announced = true fxEvent:FireAllClients("octoOn", e.model, p.life or 12) end
			if now - e.t0 > (p.life or 12) or (e.thrown or 0) >= (p.throws or 3) and not e.busy then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif not e.busy and now - e.t0 >= (p.armTime or 0.5) and now - (e.lastGrab or 0) >= (p.every or 1.6) and ItemHandler.octoGrab then
				ItemHandler.octoGrab(e, now)
			end
		elseif e.kind == "train" then -- v160 Toy Train: chugs on, hitching carriages; derails at the end of the line
			if not e.announced then e.announced = true fxEvent:FireAllClients("trainOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 2.0) then
				if ItemHandler.trainDerail then ItemHandler.trainDerail(e) end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.trainStep then
				ItemHandler.trainStep(e, now)
			end
		elseif e.kind == "dartboard" then -- v160 Dartboard: the owner's hits fly at it
			if not e.announced then
				e.announced = true
				e.endT = e.t0 + (p.life or 12)
				if e.owner then
					local old = ItemHandler.dartOf[e.owner]
					if old and old ~= e then old.dead = true end
					ItemHandler.dartOf[e.owner] = e
					e.owner:SetAttribute("SOPDartUntil", e.endT)
				end
				fxEvent:FireAllClients("dartOn", e.model, e.owner, p.life or 12)
			end
			if e.dead or now - e.t0 > (p.life or 12) then
				if e.owner and ItemHandler.dartOf[e.owner] == e then
					ItemHandler.dartOf[e.owner] = nil
					if e.owner.Parent then e.owner:SetAttribute("SOPDartUntil", nil) end
				end
				e.dead = true
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.dartStep then
				ItemHandler.dartStep(e, now)
			end
		elseif e.kind == "lighthouse" then -- v160 Lighthouse: a sweeping searchlight that dazzles
			if not e.announced and now - e.t0 >= (p.armTime or 0.6) then e.announced = true e.beamT0 = now fxEvent:FireAllClients("lighthouseOn", e.model, p.life or 12, p.rev or 3.2, p.beam or 34) end
			if now - e.t0 > (p.life or 12) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.lighthouseStep then
				ItemHandler.lighthouseStep(e, now)
			end
		elseif e.kind == "hedgehog" then -- v161 Hedgehog: spiky ball, kickable by its owner
			if not e.announced then e.announced = true fxEvent:FireAllClients("hogOn", e.model, p.life or 15) end
			if now - e.t0 > (p.life or 15) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.hogStep then
				ItemHandler.hogStep(e, now)
			end
		elseif e.kind == "mower" then -- v161 Lawnmower: mows an outward spiral
			if not e.announced then e.announced = true fxEvent:FireAllClients("mowerOn", e.model, p.life or 10) end
			if now - e.t0 > (p.life or 10) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.mowerStep then
				ItemHandler.mowerStep(e, now)
			end
		elseif e.kind == "volcano" then -- v161 Volcano: rumble, erupt, lava pool
			if not e.announced then e.announced = true fxEvent:FireAllClients("volcanoOn", e.model, p.rumble or 1.5) end
			if now - e.t0 > (p.life or 8.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.volcanoStep then
				ItemHandler.volcanoStep(e, now)
			end
		elseif e.kind == "scarecrow" then -- v163 Scarecrow: don't turn your back on it
			if not e.announced then e.announced = true fxEvent:FireAllClients("scarecrowOn", e.model, p.life or 14) end
			if now - e.t0 > (p.life or 14) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.scarecrowStep then
				ItemHandler.scarecrowStep(e, now)
			end
		elseif e.kind == "hydrant" then -- v163 Fire Hydrant: three water jets
			if not e.announced and now - e.t0 >= (p.armTime or 0.6) then
				e.announced = true
				local f = e.dir
				local right = Vector3.new(-f.Z, 0, f.X)
				fxEvent:FireAllClients("hydrantOn", e.model, e.pos, { right, -right, f }, (p.life or 7) - (p.armTime or 0.6), p.length or 16)
			end
			if now - e.t0 > (p.life or 7) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.hydrantStep then
				ItemHandler.hydrantStep(e, now)
			end
		elseif e.kind == "cauldron" then -- v164 Cauldron: brew, then RIBBIT
			if not e.announced then e.announced = true fxEvent:FireAllClients("cauldronOn", e.model, p.brew or 2) end
			if not e.cursed and now - e.t0 >= (p.brew or 2) then
				e.cursed = true
				if ItemHandler.frogCurse then ItemHandler.frogCurse(e) end
			end
			if now - e.t0 > (p.life or 3) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			end
		elseif e.kind == "mouse" then -- v165 Wind-up Mouse: zips enemy to enemy
			if not e.announced then e.announced = true fxEvent:FireAllClients("mouseOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.flips or 0) >= (p.hits or 5) or (e.falling and now - (e.fallT or now) > 2) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.mouseStep then
				ItemHandler.mouseStep(e, now)
			end
		elseif e.kind == "tiki" then -- v165 Tiki Torch: ring of fire
			if now - e.t0 > (p.life or 5) or e.noTarget then
				removePlaced(e, e.noTarget and 1.5 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.tikiStep then
				ItemHandler.tikiStep(e, now)
			end
		elseif e.kind == "totem" then -- v165 Totem Pole: three spirits
			if not e.announced then e.announced = true fxEvent:FireAllClients("totemOn", e.model, p.life or 7) end
			if now - e.t0 > (p.life or 7) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.totemStep then
				ItemHandler.totemStep(e, now)
			end
		elseif e.kind == "telescope" then -- v172 Telescope: long shot
			if now - e.t0 > (p.life or 10) or not e.owner.Parent then
				e.owner:SetAttribute("SOPLongShotUntil", nil)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			else
				if not e.announced then
					e.announced = true
					e.owner:SetAttribute("SOPLongShotPer", p.per or 40)
					fxEvent:FireAllClients("longShotOn", e.model, e.owner, p.life or 10)
				end
				e.owner:SetAttribute("SOPLongShotUntil", now + 0.4)
			end
		elseif e.kind == "dreamcatcher" then -- v176 Dreamcatcher: catches enemy shots, fires them back
			if now - e.t0 > (p.life or 12) or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.dreamStep then
				ItemHandler.dreamStep(e, now)
			end
		elseif e.kind == "easel" then -- v176 Easel: paint by numbers
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				if ItemHandler.numbersOf[e.owner] then ItemHandler.numbersOf[e.owner] = nil e.owner:SetAttribute("SOPNumbersUntil", nil) fxEvent:FireAllClients("numbersOff", e.owner) end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.easelStep then
				ItemHandler.easelStep(e, now)
			end
		elseif e.kind == "sprinkler" or e.kind == "tent" or e.kind == "radio" then -- v197 Sprinkler / Tent / Radio
			if now - e.t0 > (p.life or 9) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			else
				local fn = ({ sprinkler = ItemHandler.sprinklerStep, tent = ItemHandler.tentStep, radio = ItemHandler.radioStep })[e.kind]
				if fn then fn(e, now) end
			end
		elseif e.kind == "llama" then -- v190 Llama: spit + buck kick
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.llamaStep then
				ItemHandler.llamaStep(e, now)
			end
		elseif e.kind == "robotArm" then -- v188 Robot Arm: claw machine
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				if ItemHandler.clawRelease then ItemHandler.clawRelease(e, "end") end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.clawStep then
				ItemHandler.clawStep(e, now)
			end
		elseif e.kind == "mushroomLamp" then -- v188 Mushroom Lamp: topsy-turvy
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.topsyStep then
				ItemHandler.topsyStep(e, now)
			end
		elseif e.kind == "toilet" then -- v187 Toilet: gotta go
			if now - e.t0 > (p.life or 12) or e.done or not e.owner.Parent then
				if e.cur and e.cur.t.root.Parent then for _, n in ipairs({ "SOPGottaGo", "SOPPinned" }) do local o = e.cur.t.root:FindFirstChild(n) if o then o:Destroy() end end end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.toiletStep then
				ItemHandler.toiletStep(e, now)
			end
		elseif e.kind == "bathtub" then -- v187 Bathtub: slosh
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.bathStep then
				ItemHandler.bathStep(e, now)
			end
		elseif e.kind == "harp" then -- v184 Harp: strings
			if now - e.t0 > (p.life or 10) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.harpStep then
				ItemHandler.harpStep(e, now)
			end
		elseif e.kind == "microscope" then -- v182 Microscope: outbreak
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.microscopeStep then
				ItemHandler.microscopeStep(e, now)
			end
		elseif e.kind == "tetherball" then -- v182 Tetherball: wind up
			if now - e.t0 > (p.life or 8) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.tetherStep then
				ItemHandler.tetherStep(e, now)
			end
		elseif e.kind == "piano" then -- v181 Piano: glissando
			if now - e.t0 > (p.life or 9) or e.done or not e.owner.Parent then
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.pianoStep then
				ItemHandler.pianoStep(e, now)
			end
		elseif e.kind == "hammock" then -- v179 Hammock: lullaby, then FLIP
			if now - e.t0 > (p.life or 14) or e.done or not e.owner.Parent then
				for _, s in ipairs(e.sleepers or {}) do local o = s.t.root.Parent and s.t.root:FindFirstChild("SOPHammock") if o then o:Destroy() end end
				removePlaced(e, 0.4)
				table.remove(placed, i)
			elseif ItemHandler.hammockStep then
				ItemHandler.hammockStep(e, now)
			end
		elseif e.kind == "typewriter" then -- v175 Typewriter: clackety-clack, then DING
			if now - e.t0 > (p.life or 7.5) or e.done or not e.owner.Parent then
				removePlaced(e, 0.6)
				table.remove(placed, i)
			elseif ItemHandler.typewriterStep then
				ItemHandler.typewriterStep(e, now)
			end
		elseif e.kind == "sled" then -- v172 Sled: passenger
			if now - e.t0 > (p.life or 14) or e.done then
				if e.rider and e.rider.root.Parent then local o = e.rider.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end end
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.sledStep then
				ItemHandler.sledStep(e, now)
			end
		elseif e.kind == "traffic" then -- v170 Traffic Light
			if now - e.t0 > (p.life or 9) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.trafficStep then
				ItemHandler.trafficStep(e, now)
			end
		elseif e.kind == "metronome" then -- v170 Metronome: pendulum
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.metronomeStep then
				ItemHandler.metronomeStep(e, now)
			end
		elseif e.kind == "jukebox" then -- v169 Jukebox: mosh pit
			if not e.announced then e.announced = true fxEvent:FireAllClients("moshOn", e.model, e.pos, p.radius or 14, p.life or 8) end
			if now - e.t0 > (p.life or 8) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.moshStep then
				ItemHandler.moshStep(e, now)
			end
		elseif e.kind == "well" then -- v169 Wishing Well: bottomless
			if now - e.t0 > (p.life or 12) or ((e.eaten or 0) >= (p.max or 3) and not e.busy) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.wellStep then
				ItemHandler.wellStep(e, now)
			end
		elseif e.kind == "gramophone" then -- v168 Gramophone: echo
			if now - e.t0 > (p.life or 10) or not e.owner.Parent then
				e.owner:SetAttribute("SOPEchoUntil", nil)
				removePlaced(e, 0.3)
				table.remove(placed, i)
			else
				if not e.announced then
					e.announced = true
					e.owner:SetAttribute("SOPEchoMult", p.mult or 0.7)
					e.owner:SetAttribute("SOPEchoDelay", p.delay or 1.2)
					fxEvent:FireAllClients("echoOn", e.model, e.owner, p.life or 10)
				end
				e.owner:SetAttribute("SOPEchoUntil", now + 0.4)
			end
		elseif e.kind == "phone" then -- v168 Rotary Phone: call forwarding
			if not e.announced then
				e.announced = true
				e.owner:SetAttribute("SOPForwardUntil", now + (p.life or 8))
				e.owner:SetAttribute("SOPForwardLeft", p.forwards or 2)
				ItemHandler.phoneOf = ItemHandler.phoneOf or setmetatable({}, { __mode = "k" })
				ItemHandler.phoneOf[e.owner] = e
				fxEvent:FireAllClients("phoneOn", e.model, e.owner, p.life or 8)
			end
			if now - e.t0 > (p.life or 8) or (e.owner:GetAttribute("SOPForwardLeft") or 0) <= 0 or not e.owner.Parent then
				e.owner:SetAttribute("SOPForwardUntil", nil) e.owner:SetAttribute("SOPForwardLeft", nil)
				if ItemHandler.phoneOf and ItemHandler.phoneOf[e.owner] == e then ItemHandler.phoneOf[e.owner] = nil end
				removePlaced(e, 0.3)
				table.remove(placed, i)
			end
		elseif e.kind == "seesaw" then -- v168 Seesaw: what goes down...
			if now - e.t0 > (p.life or 8) or e.noTarget then
				removePlaced(e, e.noTarget and 1 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.seesawStep then
				ItemHandler.seesawStep(e, now)
			end
		elseif e.kind == "igloo" then -- v167 Igloo: snowed in
			if now - e.t0 > (e.def.place.life or 6) or e.done then
				if ItemHandler.iglooFree then ItemHandler.iglooFree(e) end
				removePlaced(e, e.noTarget and 1 or 0.2)
				table.remove(placed, i)
			elseif ItemHandler.iglooStep then
				ItemHandler.iglooStep(e, now)
			end
		elseif e.kind == "ship" then -- v167 Toy Ship: broadside
			if not e.announced then e.announced = true fxEvent:FireAllClients("shipOn", e.model, p.life or 8) end
			if now - e.t0 > (p.life or 8) or (e.falling and now - (e.fallT or now) > 1.5) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.shipStep then
				ItemHandler.shipStep(e, now)
			end
		elseif e.kind == "windsock" then -- v167 Windsock: changing winds
			if now - e.t0 > (p.life or 10) then
				removePlaced(e, 0.3)
				table.remove(placed, i)
			elseif ItemHandler.windsockStep then
				ItemHandler.windsockStep(e, now)
			end
		elseif e.kind == "bonsai" then -- v167 Bonsai: whiplash branch
			if now - e.t0 > (p.life or 14) or e.snapped then
				removePlaced(e, e.snapped and 0.6 or 0.3)
				table.remove(placed, i)
			elseif ItemHandler.bonsaiStep then
				ItemHandler.bonsaiStep(e, now)
			end
		elseif e.kind == "duck" then -- v132 Rubber Duck: SQUEAK x3, every squeak lures everyone near it to waddle over
			e.squeaks = e.squeaks or 0
			local due = (p.first or 0.6) + e.squeaks * (p.every or 1.3)
			if e.squeaks >= (p.squeaks or 3) then
				if now - e.t0 >= due - (p.every or 1.3) + 0.8 then removePlaced(e) table.remove(placed, i) end
			elseif now - e.t0 >= due then
				e.squeaks += 1
				if ItemHandler.duckSqueak then ItemHandler.duckSqueak(e) end
			end
		elseif e.kind == "gong" then -- v131 Gong: BONG x3, each one silences everyone near it
			e.bongs = e.bongs or 0
			local due = (p.first or 0.5) + e.bongs * (p.every or 1.3)
			if e.bongs >= (p.bongs or 3) then
				if now - e.t0 >= due - (p.every or 1.3) + 0.6 then removePlaced(e) table.remove(placed, i) end
			elseif now - e.t0 >= due then
				e.bongs += 1
				if ItemHandler.gongBong then ItemHandler.gongBong(e) end
			end
		elseif e.kind == "paint" then -- v129 Paint Bucket: owner zooms on it, everyone else is bogged down
			if now - e.t0 >= (p.life or 10) then
				removePlaced(e)
				table.remove(placed, i)
			elseif ItemHandler.paintStep then
				ItemHandler.paintStep(e)
			end
		elseif e.kind == "clock" then -- v128 Clock Bomb: when the fuse runs out, time stops around it
			if now - e.t0 >= (p.fuse or 3) then
				removePlaced(e)
				table.remove(placed, i)
				if ItemHandler.timeStop then ItemHandler.timeStop(e) end
			end
		elseif e.kind == "banana" then
			-- v103 Banana Peel: the first enemy to step on it slips and slides on in the direction they were going
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.5) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", e.pos, t.model)
						else
							local v = t.root.AssemblyLinearVelocity
							local dir = Vector3.new(v.X, 0, v.Z)
							if dir.Magnitude < 2 then dir = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z) end
							if dir.Magnitude < 0.1 then dir = Vector3.new(d.X, 0, d.Z) end
							push(t.root, dir, p.slip or 38, p.lift or 0.15, e.knocker)
							CombatUtil.setMod(t.hum, "item_banana", { noJump = true }, p.stun or 0.9)
							fxEvent:FireAllClients("trap", e.def.id, e.pos, t.model, e.ownerId, p.stun or 0.9)
						end
						removePlaced(e, 0.1)
						table.remove(placed, i)
						break
					end
				end
			end
		elseif e.kind == "pad" then
			-- v107 Jump Pad: ANYONE who steps on it (the owner too) is launched the way it faces: a short strong lift
			-- plus a forward carry that lasts most of the flight, so the distance (~50 studs) doesn't depend on air control
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 1.7) + 3)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 1.7) and d.Y > -0.5 and d.Y < 4.5
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1
						if t.model ~= e.owner and CombatUtil.isProtected(t.model) then -- v108: a raised Shield isn't launched by an enemy pad
							fxEvent:FireAllClients("block", e.pos, t.model)
							continue
						end
						for _, n in ipairs({ "SOPPadUp", "SOPPadFwd", "SOPItemKnock" }) do
							local old = t.root:FindFirstChild(n)
							if old then old:Destroy() end
						end
						local up = Instance.new("BodyVelocity")
						up.Name = "SOPPadUp"
						up.MaxForce = Vector3.new(0, 1e5, 0)
						up.Velocity = Vector3.new(0, p.up or 66, 0)
						up.P = 3000
						up.Parent = t.root
						Debris:AddItem(up, p.upTime or 0.18)
						local fw = Instance.new("BodyVelocity")
						fw.Name = "SOPPadFwd"
						fw.MaxForce = Vector3.new(1e5, 0, 1e5)
						fw.Velocity = e.dir * (p.fwd or 54)
						fw.P = 3000
						fw.Parent = t.root
						Debris:AddItem(fw, p.fwdTime or 0.95)
						if t.model ~= e.owner then KnockTag:tag(t.model, e.knocker) end -- launched off by your pad = your knock
						t.model:SetAttribute("LastPadLaunch", os.clock())
						fxEvent:FireAllClients("pad", e.def.id, e.pos, t.model, e.model)
					end
				end
			end
		elseif e.kind == "portal" then
			-- v112 Portal Pads: step in one, come out of the other (anyone); a short per-person cooldown at both ends
			local pp = e.def.proj
			if now - e.t0 > (pp.portalLife or 25) then
				removePlaced(e)
				table.remove(placed, i)
				fxEvent:FireAllClients("portalClose", e.pos)
			elseif e.link and not e.link.dead and now - e.t0 >= 0.3 then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, 4.5)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (pp.portalRadius or 1.6) and d.Y > -0.5 and d.Y < 4.5
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1.5
						e.link.cool[t.model] = now + 1.5
						local from = t.root.Position
						local dest = e.link.pos + Vector3.new(0, 3, 0)
						local look = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z)
						if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
						t.root.CFrame = CFrame.lookAt(dest, dest + look.Unit)
						t.model:SetAttribute("LastTeleport", os.clock())
						fxEvent:FireAllClients("warp", from, dest, t.model)
					end
				end
			end
		elseif e.kind == "trap" then
			if now - e.t0 > (p.life or 30) then
				removePlaced(e)
				table.remove(placed, i)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -1 and d.Y < 5 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", e.pos, t.model)
						else
							CombatUtil.setMod(t.hum, "item_trap", { freeze = true, noJump = true, noExtend = true }, p.root or 1.6)
							pcall(function() t.root.AssemblyLinearVelocity = Vector3.new(0, math.min(t.root.AssemblyLinearVelocity.Y, 0), 0) end)
							KnockTag:tag(t.model, e.knocker) -- stuck in your trap and pushed off = your knock until someone else hits them
							fxEvent:FireAllClients("trap", e.def.id, e.pos, t.model, e.ownerId, p.root or 1.6)
						end
						removePlaced(e, 0.9)
						table.remove(placed, i)
						break
					end
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(stepPlaced, dt)
	if not ok then warn("[ItemHandler] placed step: " .. tostring(err)) end
end)

-- ===== v114 Balloons: 3 balloons carry you up; every hit you take pops one =====
local freezeOn, rewindTo, pogoOn, rocketOn, beesOut, anvilDrop, groundUnderAny, fearOn, carpetOn, kiteOn, ghostOn, ghostOff, bowl -- v115-v120 (defined below)
local balloons = {} -- [char] = { root, model, n, untilT, startY, def }
ItemHandler.balloons = balloons
local BALLOON_ORDER = { "BalloonBunch_Blue", "BalloonBunch_Yellow", "BalloonBunch_Red" }
local function balloonEnd(char, popped)
	local b = balloons[char]
	if not b then return end
	balloons[char] = nil
	pcall(function() char:SetAttribute("SOPBalloons", nil) end)
	local bv = b.root and b.root:FindFirstChild("SOPBalloon")
	if bv then bv:Destroy() end
	if b.model and b.model.Parent then b.model:Destroy() end
	if not popped and b.root and b.root.Parent then
		-- the time ran out: let them down gently for a beat instead of dropping them
		local f = Instance.new("BodyVelocity")
		f.Name = "SOPBalloonFall"
		f.MaxForce = Vector3.new(0, 6e4, 0)
		f.Velocity = Vector3.new(0, b.def.endFall or -9, 0)
		f.P = 2000
		f.Parent = b.root
		Debris:AddItem(f, 1.6)
	end
	fxEvent:FireAllClients("balloonEnd", char, popped == true)
end
ItemHandler.balloonEnd = balloonEnd
local function balloonPop(model)
	local b = balloons[model]
	if not b then return end
	b.n -= 1
	local name = BALLOON_ORDER[3 - b.n] -- blue, then yellow, then red
	local part = b.model and b.model:FindFirstChild(name)
	local at = part and part.Position or (b.root.Position + Vector3.new(0, 5, 0))
	if part then part:Destroy() end
	if b.n == 2 and b.model then local sh = b.model:FindFirstChild("BalloonBunch_Shine") if sh then sh:Destroy() end end
	model:SetAttribute("SOPBalloons", math.max(0, b.n))
	fxEvent:FireAllClients("balloonPop", model, at, b.n)
	if b.n <= 0 then balloonEnd(model, true) end
end
ItemHandler.balloonPop = balloonPop
local function balloonUp(char, root, def, tool)
	balloonEnd(char, true)
	local m = Instance.new("Model")
	m.Name = "SOPBalloons"
	local h = tool and tool:FindFirstChild("Handle")
	-- the bunch is held up from the right shoulder: strings from the hand, balloons over the head
	local base = root.CFrame * CFrame.new(1.1, 0.4, 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h and p.Name ~= "BalloonBunch_Ribbon" then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	balloons[char] = { root = root, model = m, n = 3, untilT = os.clock() + (def.duration or 7), startY = root.Position.Y, def = def }
	char:SetAttribute("SOPBalloons", 3)
	fxEvent:FireAllClients("balloons", char, def.duration or 7)
end
ItemHandler.balloonUp = balloonUp
local balloonAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(balloons) == nil then return end
	balloonAcc += dt
	if balloonAcc < 0.05 then return end
	balloonAcc = 0
	local now = os.clock()
	for char, b in pairs(balloons) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not b.root.Parent or not hum or hum.Health <= 0 or now > b.untilT then
			balloonEnd(char, not (char.Parent and hum and hum.Health > 0))
		elseif not b.root:FindFirstChild("SOPItemKnock") then -- a knock in progress owns the flight
			local bv = b.root:FindFirstChild("SOPBalloon")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPBalloon"
				bv.MaxForce = Vector3.new(0, 4e4, 0) -- vertical only: walking still steers you through the air
				bv.P = 2500
				bv.Parent = b.root
			end
			local vy = (b.def.rise or { 9, 3, -4 })[4 - math.clamp(b.n, 1, 3)]
			if b.root.Position.Y > b.startY + (b.def.maxRise or 16) then vy = math.min(vy, 0) end
			bv.Velocity = Vector3.new(0, vy, 0)
		end
	end
end)

-- ===== v114 Decoy / Cannon / Trampoline step (placed kinds, run beside stepPlaced) =====
local function decoyPop(e)
	removePlaced(e, 0)
	blast(e.def.id, e.def.place, e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
	fxEvent:FireAllClients("decoyPop", e.pos + Vector3.new(0, 2.5, 0))
end
local function moveModel(m, cf0, cf1)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CFrame = cf1 * cf0:ToObjectSpace(p.CFrame) end
	end
end
local extraAcc = 0
local function stepExtra(dt)
	extraAcc += dt
	if extraAcc < 0.05 then return end
	extraAcc = 0
	local now = os.clock()
	for i = #placed, 1, -1 do
		local e = placed[i]
		local p = e.def.place
		if e.dead or not e.model.Parent then
			-- stepPlaced tidies the list
		elseif e.kind == "decoy" then
			if now - e.t0 >= (p.life or 8) then
				decoyPop(e)
			elseif now - e.t0 >= (p.armTime or 0.6) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), e.owner, p.trigger or 5)) do
					decoyPop(e)
					break
				end
			end
		elseif e.kind == "cannon" then
			e.shots = e.shots or 0
			e.nextShot = e.nextShot or (e.t0 + (p.armTime or 0.9))
			local ownerGone = not (e.owner and e.owner.Parent) or not (e.owner:FindFirstChildOfClass("Humanoid") and e.owner:FindFirstChildOfClass("Humanoid").Health > 0)
			if ownerGone or e.shots >= (p.shots or 3) or now - e.t0 > (p.life or 7.5) then -- v116: a dead owner's cannon stops (it'd aim at their respawn)
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("cannonDone", e.model)
			elseif now >= e.nextShot then
				local muzzleLocal = CFrame.new(0, 1.18, -1.35)
				local best, bd = nil, p.range or 110
				for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
					local dd = (t.root.Position - e.pos).Magnitude
					if dd < bd and dd > 4 and not (t.player and e.ownerId ~= 0 and t.player.UserId == e.ownerId) then best, bd = t, dd end
				end
				if best then
					e.nextShot = now + (p.interval or 1.8)
					local proj = e.def.proj
					local speed = proj.speedMax or 92
					local aim = best.root.Position
					local v = best.root.AssemblyLinearVelocity
					aim += Vector3.new(v.X, 0, v.Z) * math.clamp(bd / speed, 0, 1.2) * 0.6 -- leads a little
					local flat = Vector3.new(aim.X - e.pos.X, 0, aim.Z - e.pos.Z)
					if flat.Magnitude > 0.5 then
						local cf1 = CFrame.lookAt(e.pos, e.pos + flat.Unit)
						e.cf = e.cf or CFrame.lookAt(e.pos, e.pos + e.dir)
						moveModel(e.model, e.cf, cf1)
						e.cf = cf1
					end
					local muzzle = (e.cf or CFrame.new(e.pos)) * muzzleLocal
					local dir = Ballistics.solve(muzzle.Position, aim, speed, proj.gravity, false)
					if dir then
						dir = Ballistics.jitter(dir, (math.random() - 0.5) * 3, (math.random() - 0.5) * 2)
						local launched = launch(e.def, e.owner, e.knocker, e.ownerId, muzzle.Position, dir, 1, 0)
						if launched then
							e.shots += 1
							fxEvent:FireAllClients("cannon", e.model, muzzle.Position, dir)
						end
					end
				else
					e.nextShot = now + 0.3
				end
			end
		elseif e.kind == "jack" then -- v117 Jack-in-the-Box: punches whoever walks in front of it
			e.punches = e.punches or 0
			if now - e.t0 > (p.life or 20) or e.punches >= (p.punches or 3) then
				removePlaced(e, 0.5)
			elseif now - e.t0 >= (p.armTime or 0.6) and now >= (e.rearmAt or 0) then
				for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), (p.reach or 7) + 3)) do
					local d = t.root.Position - e.pos
					local fwd = d:Dot(e.dir)
					local side = (Vector3.new(d.X, 0, d.Z) - e.dir * fwd).Magnitude
					if fwd > 0.5 and fwd <= (p.reach or 7) and side <= (p.width or 3.5) and d.Y > -1 and d.Y < 6 then
						e.punches += 1
						e.rearmAt = now + (p.rearm or 1.2)
						fxEvent:FireAllClients("jack", e.model, e.dir, t.model)
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, e.dir, p.knock or 48, p.lift or 0.4, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 48)
						end
						break
					end
				end
			end
		elseif e.kind == "icefloor" then -- v117 Slippery Potion patch: keep sliding the way you were going
			local pp = e.def.proj
			if now - e.t0 > (pp.iceTime or 8) then
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("iceGone", e.model)
			else
				e.slide = e.slide or {}
				local R = pp.iceRadius or 3.2
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, R + 4)) do
					local d = t.root.Position - e.pos
					local on = Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -0.5 and d.Y < 4.5
					local bv = t.root:FindFirstChild("SOPIceSlide")
					if on and not t.root:FindFirstChild("SOPItemKnock") then
						local v = t.root.AssemblyLinearVelocity
						local hv = Vector3.new(v.X, 0, v.Z)
						local s = e.slide[t.model]
						if not s then
							-- first touch: whatever way you were moving (or facing), you're going that way now
							local dir = hv.Magnitude > 2 and hv.Unit or Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z).Unit
							s = { v = dir * math.max(hv.Magnitude, 18) }
							e.slide[t.model] = s
							fxEvent:FireAllClients("slip", t.model)
						end
						-- barely steer: 10% of your own movement blends in each tick
						if hv.Magnitude > 1 then s.v = s.v:Lerp(hv.Unit * s.v.Magnitude, 0.1) end
						if not bv then
							bv = Instance.new("BodyVelocity")
							bv.Name = "SOPIceSlide"
							bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
							bv.P = 2000
							bv.Parent = t.root
							Debris:AddItem(bv, 0.3) -- short-lived and re-made while you're on the ice: nothing lingers if the patch goes
						end
						bv.Velocity = s.v
					else
						if bv then bv:Destroy() end
						if not on then e.slide[t.model] = nil end
					end
				end
			end
		elseif e.kind == "tornado" then -- v118 Tornado: wanders forward, flings anyone it touches
			if now - e.t0 > (p.life or 6) then
				removePlaced(e, 0.4)
				fxEvent:FireAllClients("tornadoGone", e.model)
			else
				e.cf = e.cf or CFrame.new(e.pos)
				local wob = math.sin((now - e.t0) * 1.7) * 0.6
				local dir = (e.dir + Vector3.new(e.dir.Z, 0, -e.dir.X) * wob).Unit
				local np = e.pos + dir * (p.speed or 7) * 0.05
				local cf1 = CFrame.new(np) * CFrame.Angles(0, (now - e.t0) * 9, 0)
				moveModel(e.model, e.cf, cf1)
				e.cf = cf1
				e.pos = np
				for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), nil, (p.radius or 4.5) + 2)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 4.5) and d.Y > -2 and d.Y < 8 and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 1.2
						if CombatUtil.isProtected(t.model) then -- v200: the owner's own Shield blocks their Tornado too
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = dir end
							local side = Vector3.new(-fl.Z, 0, fl.X) -- spun out sideways as well as away
							if push(t.root, fl.Unit + side.Unit * 0.6, p.knock or 44, p.lift or 1.1, t.model ~= e.owner and e.knocker or nil) then
								fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 44)
							end
						end
					end
				end
			end
		elseif e.kind == "pinata" then -- v116 Pinata
			if now - e.t0 >= (p.fuse or 1.6) then ItemHandler.pinataBurst(e) end
		elseif e.kind == "cloud" then -- v115 Cloud Jar
			if now - e.t0 > (p.life or 7) then
				local f = e.model:FindFirstChild("CloudFloor")
				if f then f:Destroy() end
				removePlaced(e, 0.6)
				fxEvent:FireAllClients("cloudGone", e.model)
			end
		elseif e.kind == "boombox" then -- v122 Boombox: every beat makes everyone near it (not the owner) HOP and stumble out
			e.beats = e.beats or 0
			if e.beats >= (p.beats or 4) then
				fxEvent:FireAllClients("boomboxGone", e.pos, e.model)
				removePlaced(e, 0.4)
			elseif now - e.t0 >= (p.first or 0.8) + e.beats * (p.every or 1.5) then
				e.beats += 1
				for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), (p.radius or 13) + 3)) do
					local d = t.root.Position - e.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 13) and math.abs(d.Y) < 8 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, d, p.knock or 14, p.lift or 2.4, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 14)
						end
					end
				end
				fxEvent:FireAllClients("beat", e.pos, e.model, e.beats, p.radius or 13)
			end
		elseif e.kind == "tramp" then
			if now - e.t0 > (p.life or 20) then
				removePlaced(e)
			elseif now - e.t0 >= (p.armTime or 0.4) then
				e.combo = e.combo or {}
				for _, t in ipairs(CombatUtil.inRadius(e.pos, nil, (p.radius or 2) + 5)) do
					local d = t.root.Position - e.pos
					local vy = t.root.AssemblyLinearVelocity.Y
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2) and d.Y > -0.5 and d.Y < 4.6 and vy < 4
						and (e.cool[t.model] or 0) < now then
						e.cool[t.model] = now + 0.45
						local c = e.combo[t.model]
						local n = (c and now - c.t < (p.combo or 1.6)) and math.min(c.n + 1, #(p.bounce or { 70 })) or 1
						e.combo[t.model] = { n = n, t = now }
						for _, nm in ipairs({ "SOPTrampUp", "SOPBalloonFall" }) do local o = t.root:FindFirstChild(nm) if o then o:Destroy() end end
						local up = Instance.new("BodyVelocity")
						up.Name = "SOPTrampUp"
						up.MaxForce = Vector3.new(0, 1e5, 0) -- straight up: your sideways speed carries on
						up.Velocity = Vector3.new(0, (p.bounce or { 70 })[n], 0)
						up.P = 3000
						up.Parent = t.root
						Debris:AddItem(up, 0.14)
						if t.model ~= e.owner and e.knocker then KnockTag:tag(t.model, e.knocker) end -- v229: bounced by an enemy's trampoline = their hit (attribution only, like the Jump Pad)
						t.model:SetAttribute("LastPadLaunch", os.clock())
						fxEvent:FireAllClients("tramp", e.def.id, e.pos, t.model, e.model, n)
					end
				end
			end
		end
	end
end
RunService.Heartbeat:Connect(function(dt)
	local ok, err = pcall(stepExtra, dt)
	if not ok then warn("[ItemHandler] placed v114 step: " .. tostring(err)) end
end)

-- ===== v115 batch G1 helpers =====
-- Freeze Ray: frozen solid (no moving, jumping or items); the next hit shatters the ice for extra knockback (push())
local freezeTok = setmetatable({}, { __mode = "k" })
function freezeOn(model, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local r = model:FindFirstChild("HumanoidRootPart")
	if not hum or not r then return end
	local dur = def.duration or 1.5
	if (model:GetAttribute("SOPWetUntil") or 0) > os.clock() then dur *= 2 end -- v128: soaked people freeze solid for twice as long
	local tok = {}
	freezeTok[model] = tok
	CombatUtil.setMod(hum, "item_freeze", { freeze = true, noJump = true, noExtend = true }, dur)
	model:SetAttribute("SOPFrozenUntil", os.clock() + dur)
	model:SetAttribute("SOPShatter", def.shatter or 1.4)
	pcall(function() local v = r.AssemblyLinearVelocity r.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0) end)
	fxEvent:FireAllClients("freeze", model, dur)
	task.delay(dur, function()
		if freezeTok[model] ~= tok then return end
		freezeTok[model] = nil
		if model.Parent and (model:GetAttribute("SOPFrozenUntil") or 0) > 0 then
			model:SetAttribute("SOPFrozenUntil", nil)
			fxEvent:FireAllClients("thaw", model)
		end
	end)
end
ItemHandler.freezeOn = freezeOn
-- Honey Pot: sticky hands, no items for a few seconds (perform() refuses)
function ItemHandler.honeyOn(model, dur)
	model:SetAttribute("SOPHoneyUntil", os.clock() + dur)
	fxEvent:FireAllClients("honey", model, dur)
end
-- Hourglass: where everyone was over the last few seconds (5 Hz), to rewind to
local trail = setmetatable({}, { __mode = "k" }) -- [model] = { {t, cf}, ... } oldest first
ItemHandler.trail = trail
local trailAcc = 0
RunService.Heartbeat:Connect(function(dt)
	trailAcc += dt
	if trailAcc < 0.2 then return end
	trailAcc = 0
	local now = os.clock()
	local ok = pcall(function()
		for _, e in ipairs(CombatUtil.getTargets(nil)) do
			local list = trail[e.model]
			if not list then list = {} trail[e.model] = list end
			table.insert(list, { t = now, cf = e.root.CFrame })
			while #list > 0 and now - list[1].t > 5 do table.remove(list, 1) end
		end
	end)
	if not ok then table.clear(trail) end
end)
function rewindTo(char, root, def)
	local list = trail[char]
	if not list or #list == 0 then return false end
	local want = os.clock() - (def.rewind or 3)
	local pick = list[1]
	for _, s in ipairs(list) do if s.t <= want then pick = s else break end end
	local from = root.Position
	for _, n in ipairs({ "SOPItemKnock", "SOPPadUp", "SOPPadFwd", "SOPGrapple", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPTrampUp", "SOPBalloonFall" }) do
		local o = root:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local p = pick.cf.Position + Vector3.new(0, 0.3, 0)
	local look = Vector3.new(pick.cf.LookVector.X, 0, pick.cf.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	root.CFrame = CFrame.lookAt(p, p + look.Unit)
	pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	char:SetAttribute("LastTeleport", os.clock())
	table.clear(list) -- no double rewinds into the same past
	fxEvent:FireAllClients("rewind", char, from, p)
	return true
end
ItemHandler.rewindTo = rewindTo
-- Cloud Jar: a solid cloud at your feet in front of you, even over the void; falling = right under you
function ItemHandler.placeCloud(char, root, knocker, ownerId, def, look)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local feet = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	local vy = root.AssemblyLinearVelocity.Y
	local spot
	if vy < -12 then
		spot = root.Position - Vector3.new(0, feet + 1.6, 0) -- you'll land on it in a moment
	else
		spot = root.Position + look * (def.place.ahead or 5) - Vector3.new(0, feet + 1.0, 0) -- top level with your feet
	end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CloudPlatform")
	local cf = CFrame.lookAt(spot, spot + look)
	local m = Instance.new("Model")
	m.Name = "SOPCloud"
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.CFrame = cf * tpl:GetPivot():ToObjectSpace(p.CFrame)
				c.Parent = m
			end
		end
	end
	local col = Instance.new("Part")
	col.Name = "CloudFloor"
	col.Size = Vector3.new(4.8, 1, 2.6)
	col.Transparency = 1
	col.Anchored = true col.CanCollide = true col.CanQuery = false col.CanTouch = false col.CastShadow = false
	col.CFrame = cf * CFrame.new(0, 0.6, 0)
	col.Parent = m
	m.Parent = placedFolder
	m:SetAttribute("Owner", ownerId)
	local mine = {}
	for _, e in ipairs(placed) do if not e.dead and e.kind == "cloud" and e.owner == char then table.insert(mine, e) end end
	while #mine >= (def.place.maxPerOwner or 2) do removePlaced(table.remove(mine, 1)) end
	table.insert(placed, { kind = "cloud", model = m, owner = char, knocker = knocker, ownerId = ownerId, pos = spot, t0 = os.clock(), def = def,
		dir = look, cool = {} })
	fxEvent:FireAllClients("placed", def.id, spot + Vector3.new(0, 0.8, 0), m, 0)
	fxEvent:FireAllClients("cloud", spot, m, def.place.life or 7)
	return true
end

-- ===== v116 batch G2 helpers =====
local function feetOf(char, root)
	local hum = char:FindFirstChildOfClass("Humanoid")
	return (hum and hum.HipHeight or 2) + root.Size.Y / 2
end
local function groundUnder(char, pos, depth)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, projFolder }
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- Pogo Stick: bounce non-stop for a few seconds; land on someone to stomp them
local pogos = {}
ItemHandler.pogos = pogos
function pogoOn(char, root, def, knocker, tool)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	pogos[char] = { root = root, hum = hum, def = def, knocker = knocker, untilT = os.clock() + (def.duration or 6), nextBounce = 0 }
	CombatUtil.setMod(hum, "item_pogo", { mult = def.speedMult or 1.25 }, def.duration or 6)
	fxEvent:FireAllClients("pogo", char, def.duration or 6)
end
local function pogoBounce(p, vy)
	local o = p.root:FindFirstChild("SOPPogoUp")
	if o then o:Destroy() end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPPogoUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, vy, 0)
	up.P = 3000
	up.Parent = p.root
	Debris:AddItem(up, 0.12)
end
local pogoAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(pogos) == nil then return end
	pogoAcc += dt
	if pogoAcc < 0.05 then return end
	pogoAcc = 0
	local now = os.clock()
	for char, p in pairs(pogos) do
		local ok, err = pcall(function()
			if not char.Parent or not p.root.Parent or p.hum.Health <= 0 or now > p.untilT then
				pogos[char] = nil
				fxEvent:FireAllClients("pogoEnd", char)
				return
			end
			if p.root:FindFirstChild("SOPItemKnock") then return end -- knocked: no bouncing out of it
			local v = p.root.AssemblyLinearVelocity
			if v.Y < -8 then -- coming down: anyone right under us gets stomped
				for _, t in ipairs(CombatUtil.inRadius(p.root.Position - Vector3.new(0, 4, 0), char, 4.5)) do
					local d = t.root.Position - p.root.Position
					p.stomped = p.stomped or {}
					if d.Y < -2 and d.Y > -7.5 and Vector3.new(d.X, 0, d.Z).Magnitude < 3.4 and (p.stomped[t.model] or 0) < now then
						p.stomped[t.model] = now + 0.6
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local fl = Vector3.new(d.X, 0, d.Z)
							if fl.Magnitude < 0.3 then fl = Vector3.new(p.root.CFrame.LookVector.X, 0, p.root.CFrame.LookVector.Z) end
							if push(t.root, fl, p.def.stomp or 42, p.def.stompLift or 0.6, p.knocker) then
								fxEvent:FireAllClients("hit", p.def.id, t.root.Position + Vector3.new(0, 2, 0), t.model, 0, p.def.stomp or 42)
								fxEvent:FireAllClients("stomp", char, t.model)
							end
						end
						pogoBounce(p, (p.def.bounce or 58) * 1.15)
						p.nextBounce = now + 0.35
						break
					end
				end
			end
			if now >= p.nextBounce and v.Y <= 2 and groundUnder(char, p.root.Position, feetOf(char, p.root) + 0.9) then
				pogoBounce(p, p.def.bounce or 58)
				p.nextBounce = now + 0.35
				fxEvent:FireAllClients("pogoBoing", char)
			end
		end)
		if not ok then pogos[char] = nil warn("[ItemHandler] pogo: " .. tostring(err)) end
	end
end)
-- Rocket Boots: up, then a dive-slam ahead with a shockwave where you land
local rockets = {}
ItemHandler.rockets = rockets
function rocketOn(char, root, def, knocker, ownerId, tool)
	local h = tool and tool:FindFirstChild("Handle")
	local m = Instance.new("Model")
	m.Name = "SOPRocketBoots"
	local base = root.CFrame * CFrame.new(0, -feetOf(char, root), 0)
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * (h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new())
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	for _, n in ipairs({ "SOPItemKnock", "SOPRocketUp", "SOPRocketDive" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPRocketUp"
	up.MaxForce = Vector3.new(0, 1e5, 0)
	up.Velocity = Vector3.new(0, def.upSpeed or 78, 0)
	up.P = 3000
	up.Parent = root
	Debris:AddItem(up, def.upTime or 0.45)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	rockets[char] = { root = root, def = def, knocker = knocker, ownerId = ownerId, model = m, t0 = os.clock(), phase = "up", look = look.Unit }
	fxEvent:FireAllClients("rocketUp", char)
end
local function rocketEnd(char, r)
	rockets[char] = nil
	local o = r.root and r.root:FindFirstChild("SOPRocketDive")
	if o then o:Destroy() end
	if r.model and r.model.Parent then Debris:AddItem(r.model, 0.4) end
end
local rocketAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(rockets) == nil then return end
	rocketAcc += dt
	if rocketAcc < 0.03 then return end
	rocketAcc = 0
	local now = os.clock()
	for char, r in pairs(rockets) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not r.root.Parent or not hum or hum.Health <= 0 or now - r.t0 > 3 then
				rocketEnd(char, r)
				return
			end
			if r.root:FindFirstChild("SOPItemKnock") then rocketEnd(char, r) return end -- shot out of the sky
			if r.phase == "up" and now - r.t0 >= (r.def.upTime or 0.45) + 0.15 then
				-- pick the landing spot: ground up to `reach` ahead (nearest first), else straight down
				local pos = r.root.Position
				local target
				for _, dist in ipairs({ r.def.reach or 18, 13, 8 }) do
					local g = groundUnder(char, pos + r.look * dist, 70)
					if g then target = g.Position break end
				end
				local g0 = target == nil and groundUnder(char, pos, 70)
				target = target or (g0 and g0.Position) or (pos + r.look * 6 - Vector3.new(0, 30, 0))
				r.target = target
				r.phase = "dive"
				r.tDive = now
				local o = r.root:FindFirstChild("SOPRocketUp") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPRocketDive"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.Velocity = (target + Vector3.new(0, feetOf(char, r.root), 0) - pos).Unit * (r.def.diveSpeed or 120)
				bv.P = 4000
				bv.Parent = r.root
				fxEvent:FireAllClients("rocketDive", char, target)
			elseif r.phase == "dive" then
				local feet = feetOf(char, r.root)
				local landed = groundUnder(char, r.root.Position, feet + 1.6) ~= nil
				local close = (r.root.Position - (r.target + Vector3.new(0, feet, 0))).Magnitude < 2.5
				if landed or close or now - r.tDive > 1.1 then
					local at = r.root.Position - Vector3.new(0, feet - 0.5, 0)
					rocketEnd(char, r)
					pcall(function() local v = r.root.AssemblyLinearVelocity r.root.AssemblyLinearVelocity = Vector3.new(v.X * 0.2, math.max(v.Y, -20), v.Z * 0.2) end)
					if landed or close then
						blast(r.def.id, r.def, at, char, r.knocker, r.ownerId, r.look)
						fxEvent:FireAllClients("slam", r.def.id, at, r.def.blastRadius or 11, char)
					end
				end
			end
		end)
		if not ok then rocketEnd(char, r) warn("[ItemHandler] rocket: " .. tostring(err)) end
	end
end)
-- Pinata: shakes, then bursts into candy bombs all around it
local function pinataBurst(e)
	removePlaced(e, 0)
	local p = e.def.place
	local n = p.candies or 5
	local origin = e.pos + Vector3.new(0, 2, 0)
	local a0 = math.random() * math.pi * 2
	for i = 1, n do
		local a = a0 + (i - 1) * (math.pi * 2 / n)
		local dir = Vector3.new(math.cos(a) * 0.57, 0.82, math.sin(a) * 0.57).Unit
		launch(e.def, e.owner, e.knocker, e.ownerId, origin, dir, 1, 0)
	end
	fxEvent:FireAllClients("pinataBurst", origin)
end
ItemHandler.pinataBurst = pinataBurst

-- ===== v117 batch H1 helpers =====
function groundUnderAny(exclude, pos, depth)
	-- (v138: also ItemHandler.groundUnderAny for code above the forward declaration)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { exclude, projFolder, placedFolder }
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- Anvil: drops on the marked spot; whoever is still standing there is stunned and knocked away
function anvilDrop(spot, def, owner, knocker, ownerId)
	local hits = 0
	for _, t in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 3, 0), owner, (def.radius or 4) + 1)) do
		local d = t.root.Position - spot
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.radius or 4) and d.Y > -2 and d.Y < 9 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude < 0.3 then fl = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
				if push(t.root, fl, def.knock or 40, def.lift or 0.25, knocker) then
					local hum = t.model:FindFirstChildOfClass("Humanoid")
					if hum then CombatUtil.setMod(hum, "item_anvil", { freeze = true, noJump = true }, def.stun or 1) end
					hits += 1
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
				end
			end
		end
	end
	fxEvent:FireAllClients("anvilDrop", spot, hits)
end
ItemHandler.anvilDrop = anvilDrop
-- Slippery Potion: an ice patch on the ground
function ItemHandler.icePatch(pr, spot)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("IceFloor")
	local m = Instance.new("Model")
	m.Name = "SOPIceFloor"
	local cf = CFrame.new(spot + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.CFrame = cf * tpl:GetPivot():ToObjectSpace(p.CFrame)
				c.Parent = m
			end
		end
		pcall(function() m:ScaleTo(((pr.def.proj.iceRadius or 3.2) * 2) / 6) end)
	end
	m.Parent = placedFolder
	table.insert(placed, { kind = "icefloor", model = m, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, pos = spot, t0 = os.clock(),
		def = pr.def, dir = Vector3.new(0, 0, -1), cool = {} })
	fxEvent:FireAllClients("ice", spot, pr.def.proj.iceRadius or 3.2)
end
-- Bee Hive: bees that hunt the nearest enemies (server-moved models everyone sees)
local bees = {}
ItemHandler.bees = bees
function beesOut(char, root, def, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bee")
	for i = 1, (def.bees or 3) do
		local a = (i / (def.bees or 3)) * math.pi * 2
		local p0 = root.Position + Vector3.new(math.cos(a) * 1.5, 2.5, math.sin(a) * 1.5)
		local m
		if tpl then
			m = tpl:Clone()
			for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
			pcall(function() m:ScaleTo(1.6) end)
		else
			m = Instance.new("Model")
			local p = Instance.new("Part") p.Size = Vector3.new(0.5, 0.5, 0.8) p.Color = Color3.fromRGB(250, 200, 40) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
			m.PrimaryPart = p
		end
		m.Name = "SOPBee"
		m:PivotTo(CFrame.new(p0))
		m.Parent = placedFolder
		table.insert(bees, { model = m, pos = p0, vel = Vector3.new(math.cos(a), 1, math.sin(a)) * 12, owner = char, knocker = knocker, ownerId = ownerId,
			def = def, t0 = os.clock(), wob = math.random() * 6 })
	end
	fxEvent:FireAllClients("bees", char)
end
-- v131 Spiked Shell: one big spinning shell in the bee system, hunting the farthest enemy
function ItemHandler.shellOut(char, root, def, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("SpikedShell")
	local p0 = root.Position + root.CFrame.LookVector * 2 + Vector3.new(0, 0.5, 0)
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
		pcall(function() m:ScaleTo(2.2) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Size = Vector3.new(2, 1, 2) p.Color = Color3.fromRGB(60, 90, 200) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPShell"
	m:PivotTo(CFrame.new(p0))
	m.Parent = placedFolder
	local b = { model = m, pos = p0, vel = root.CFrame.LookVector * 20 + Vector3.new(0, 4, 0), owner = char, knocker = knocker, ownerId = ownerId,
		def = def, t0 = os.clock(), wob = 0 }
	table.insert(bees, b)
	fxEvent:FireAllClients("shell", char, m)
	return b
end
local beeAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #bees == 0 then return end
	beeAcc += dt
	if beeAcc < 1 / 30 then return end
	local step = beeAcc
	beeAcc = 0
	local now = os.clock()
	local ok, err = pcall(function()
		for i = #bees, 1, -1 do
			local b = bees[i]
			local def = b.def
			if not b.model.Parent or now - b.t0 > (def.beeLife or 4.5) then
				if b.model.Parent then fxEvent:FireAllClients("beeGone", b.pos) b.model:Destroy() end
				table.remove(bees, i)
				continue
			end
			-- the nearest enemy (not the owner); each bee keeps its own target once it has one
			if not (b.target and b.target.root.Parent and b.target.hum.Health > 0) then
				b.target = nil
				local bd = def.seek or 60
				local far = -1 -- v131 Spiked Shell: hunts the FARTHEST one (from where it was let go) instead
				for _, t in ipairs(CombatUtil.getTargets(b.owner)) do
					local dd = (t.root.Position - b.pos).Magnitude
					if not (t.player and b.ownerId ~= 0 and t.player.UserId == b.ownerId) then
						if def.seekFar then
							if dd < bd and dd > far then b.target, far = t, dd end
						elseif dd < bd then b.target, bd = t, dd end
					end
				end
			end
			local want
			if b.target then
				want = ((b.target.root.Position + Vector3.new(0, 1, 0)) - b.pos).Unit * (def.beeSpeed or 34)
			else
				want = Vector3.new(math.sin(now * 3 + b.wob), 0.2, math.cos(now * 3 + b.wob)) * 8
			end
			b.vel = b.vel:Lerp(want, math.clamp(step * 4, 0, 1))
			b.pos += b.vel * step + Vector3.new(0, math.sin(now * 12 + b.wob) * 0.05, 0)
			local look = b.vel.Magnitude > 0.5 and b.vel.Unit or Vector3.new(0, 0, -1)
			if def.seekFar then -- v131: the shell stays flat and spins
				b.model:PivotTo(CFrame.new(b.pos) * CFrame.Angles(0, now * 14, 0))
			else
				b.model:PivotTo(CFrame.lookAt(b.pos, b.pos + look))
			end
			if b.target and (b.target.root.Position - b.pos).Magnitude < 2.6 then
				local t = b.target
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					local fl = Vector3.new(b.vel.X, 0, b.vel.Z)
					if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.sting or 18, def.stingLift or 0.3, b.knocker) then
						CombatUtil.setMod(t.hum, "item_bee", { mult = def.stingSlow or 0.7 }, def.slowTime or 1)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, b.ownerId, def.sting or 18)
						fxEvent:FireAllClients("sting", t.model)
					end
				end
				b.model:Destroy()
				table.remove(bees, i)
			end
		end
	end)
	if not ok then warn("[ItemHandler] bees: " .. tostring(err)) end
end)

-- ===== v118 batch H2 helpers =====
-- Megaphone: feared targets run away from you for a moment (no control)
function fearOn(t, away, def, knocker)
	local dur = def.fearTime or 1.4
	for _, n in ipairs({ "SOPFear" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFear"
	bv.MaxForce = Vector3.new(3e4, 0, 3e4)
	bv.Velocity = away * (def.fearSpeed or 20)
	bv.P = 2500
	bv.Parent = t.root
	Debris:AddItem(bv, dur)
	pcall(function() t.root.CFrame = CFrame.lookAt(t.root.Position, t.root.Position + away) end)
	CombatUtil.setMod(t.hum, "item_fear", { noJump = true }, dur)
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("fear", t.model, dur)
end
ItemHandler.fearOn = fearOn
ItemHandler.groundUnderAny = groundUnderAny -- v138
-- Magic Carpet: level flight forward wherever you face; a knock ends it
local carpets = {}
ItemHandler.carpets = carpets
local function carpetEnd(char, c)
	carpets[char] = nil
	local o = c.root and c.root:FindFirstChild("SOPCarpet")
	if o then o:Destroy() end
	if c.model and c.model.Parent then c.model:Destroy() end
	fxEvent:FireAllClients("carpetEnd", char)
end
function carpetOn(char, root, def, tool)
	local old = carpets[char]
	if old then carpetEnd(char, old) end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CarpetFlat")
	local m = Instance.new("Model")
	m.Name = "SOPCarpetRide"
	local feet = (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").HipHeight or 2) + root.Size.Y / 2
	local base = root.CFrame * CFrame.new(0, -feet - 0.05, 0)
	if tpl then
		for _, p in ipairs(tpl:GetDescendants()) do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.CFrame = base * tpl:GetPivot():ToObjectSpace(p.CFrame)
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	carpets[char] = { root = root, model = m, def = def, untilT = os.clock() + (def.duration or 6), y = root.Position.Y + 1.5 }
	fxEvent:FireAllClients("carpet", char, def.duration or 6)
end
local carpetAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(carpets) == nil then return end
	carpetAcc += dt
	if carpetAcc < 0.05 then return end
	carpetAcc = 0
	local now = os.clock()
	for char, c in pairs(carpets) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not char.Parent or not c.root.Parent or not hum or hum.Health <= 0 or now > c.untilT or c.root:FindFirstChild("SOPItemKnock") then
			carpetEnd(char, c)
		else
			local bv = c.root:FindFirstChild("SOPCarpet")
			if not bv then
				bv = Instance.new("BodyVelocity")
				bv.Name = "SOPCarpet"
				bv.MaxForce = Vector3.new(3e4, 6e4, 3e4)
				bv.P = 2500
				bv.Parent = c.root
			end
			local look = Vector3.new(c.root.CFrame.LookVector.X, 0, c.root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local vy = math.clamp((c.y - c.root.Position.Y) * 3, -10, 10)
			bv.Velocity = look * (c.def.speed or 30) + Vector3.new(0, vy, 0)
		end
	end
end)
-- Kite: whenever you're in the air: slow sink + a forward sail
local kites = {}
ItemHandler.kites = kites
function kiteOn(char, root, def)
	kites[char] = { root = root, def = def, untilT = os.clock() + (def.duration or 8) }
	fxEvent:FireAllClients("kite", char, def.duration or 8)
end
local kiteAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(kites) == nil then return end
	kiteAcc += dt
	if kiteAcc < 0.05 then return end
	kiteAcc = 0
	local now = os.clock()
	for char, k in pairs(kites) do
		local hum = char:FindFirstChildOfClass("Humanoid")
		local bv = k.root:FindFirstChild("SOPKite")
		if not char.Parent or not k.root.Parent or not hum or hum.Health <= 0 or now > k.untilT then
			kites[char] = nil
			if bv then bv:Destroy() end
			fxEvent:FireAllClients("kiteEnd", char)
		else
			local feet = (hum.HipHeight or 2) + k.root.Size.Y / 2
			local airborne = groundUnderAny(char, k.root.Position, feet + 1.2) == nil
			local v = k.root.AssemblyLinearVelocity
			if airborne and v.Y < 2 and not k.root:FindFirstChild("SOPItemKnock") then
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "SOPKite"
					bv.MaxForce = Vector3.new(1.5e4, 5e4, 1.5e4)
					bv.P = 2000
					bv.Parent = k.root
				end
				local look = Vector3.new(k.root.CFrame.LookVector.X, 0, k.root.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				bv.Velocity = look * (k.def.glideSpeed or 34) + Vector3.new(0, -(k.def.glideFall or 6), 0)
			elseif bv then
				bv:Destroy()
			end
		end
	end
end)

-- ===== v120 batch I1 helpers =====
-- Ghost Potion: nearly invisible; bots skip you (BotAI reads SOPGhostUntil); ends early on a hit or an item use
local ghosts = {}
ItemHandler.ghosts = ghosts
function ghostOff(char)
	local g = ghosts[char]
	ghosts[char] = nil
	pcall(function() char:SetAttribute("SOPGhostUntil", nil) end)
	if not g then return end
	for p, t in pairs(g.parts) do if p.Parent then p.Transparency = t end end
	if g.hum and g.hum.Parent then g.hum.DisplayDistanceType = g.ddt end
	fxEvent:FireAllClients("ghostOff", char)
end
ItemHandler.ghostOff = ghostOff
function ghostOn(char, def)
	if ghosts[char] then ghostOff(char) end
	local g = { parts = {}, hum = char:FindFirstChildOfClass("Humanoid") }
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		elseif p:IsA("Decal") and p.Transparency < 1 then
			g.parts[p] = p.Transparency
			p.Transparency = 0.92
		end
	end
	if g.hum then g.ddt = g.hum.DisplayDistanceType g.hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local untilT = os.clock() + (def.duration or 5)
	g.untilT = untilT
	ghosts[char] = g
	char:SetAttribute("SOPGhostUntil", untilT)
	fxEvent:FireAllClients("ghost", char, def.duration or 5)
	task.delay(def.duration or 5, function() if ghosts[char] == g then ghostOff(char) end end)
end
-- Hot Potato: stuck to a holder; touch someone to pass it; boom when the fuse runs out
local potatoes = {}
ItemHandler.potatoes = potatoes
local function potatoModel(holder)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("HotPotato")
	local r = holder:FindFirstChild("HumanoidRootPart")
	if not r then return nil end
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.3) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Size = Vector3.new(1, 0.8, 0.8) p.Color = Color3.fromRGB(190, 130, 70) p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPHotPotato"
	m:PivotTo(r.CFrame * CFrame.new(0, 2.95, 0) * CFrame.Angles(0, math.rad(30), 0)) -- polish: sits on the head (was floating above it)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = r w.Parent = p end
	end
	m.Parent = holder
	return m
end
local function potatoGive(pt, holder)
	if pt.model and pt.model.Parent then pt.model:Destroy() end
	pt.prev, pt.prevUntil = pt.holder, os.clock() + 1.5 -- no instant pass-back to whoever just gave it to you
	pt.holder = holder
	pt.model = potatoModel(holder)
	pt.passCool = os.clock() + 0.6
	fxEvent:FireAllClients("potato", holder, math.max(0, pt.boomAt - os.clock()))
end
function ItemHandler.potatoOn(pr, victim)
	for _, pt in ipairs(potatoes) do if pt.holder == victim then return end end -- one at a time
	local pt = { def = pr.def, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, boomAt = os.clock() + (pr.def.proj.fuse or 4) }
	table.insert(potatoes, pt)
	potatoGive(pt, victim)
end
local potAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #potatoes == 0 then return end
	potAcc += dt
	if potAcc < 0.05 then return end
	potAcc = 0
	local now = os.clock()
	for i = #potatoes, 1, -1 do
		local pt = potatoes[i]
		local ok, err = pcall(function()
			local h = pt.holder
			local r = h and h.Parent and h:FindFirstChild("HumanoidRootPart")
			local hum = h and h:FindFirstChildOfClass("Humanoid")
			if not r or not hum or hum.Health <= 0 then
				if pt.model and pt.model.Parent then pt.model:Destroy() end
				table.remove(potatoes, i)
				return
			end
			local p = pt.def.proj
			if now >= pt.boomAt then
				if pt.model and pt.model.Parent then pt.model:Destroy() end
				table.remove(potatoes, i)
				local fl = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				push(r, fl.Magnitude > 0.05 and fl or Vector3.new(1, 0, 0), p.holderKnock or 62, p.lift or 0.6, pt.knocker ~= h and pt.knocker or nil)
				blast(pt.def.id, p, r.Position, h, pt.knocker, pt.ownerId, nil)
				fxEvent:FireAllClients("potatoBoom", r.Position, h)
				return
			end
			if now >= pt.passCool then
				for _, t in ipairs(CombatUtil.inRadius(r.Position, h, p.passRange or 3.6)) do
					local busy = false
					for _, o in ipairs(potatoes) do if o.holder == t.model then busy = true end end
					if t.model == pt.prev and now < (pt.prevUntil or 0) then busy = true end
					if not busy then potatoGive(pt, t.model) break end
				end
			end
		end)
		if not ok then table.remove(potatoes, i) warn("[ItemHandler] potato: " .. tostring(err)) end
	end
end)
-- Bowling Ball: rolls along the ground (follows the floor, drops off edges), bowls over everyone in its lane once
local balls = {}
ItemHandler.balls = balls
function bowl(char, root, def, look, knocker, ownerId)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BowlingBall")
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false end end
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(1.4, 1.4, 1.4) p.Color = Color3.fromRGB(40, 70, 170) p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPBowlingBall"
	local feet = (char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").HipHeight or 2) + root.Size.Y / 2
	local pos = root.Position + look * 2.5 - Vector3.new(0, feet - 0.7, 0)
	m:PivotTo(CFrame.new(pos))
	m.Parent = placedFolder
	table.insert(balls, { model = m, pos = pos, dir = look, vy = 0, owner = char, knocker = knocker, ownerId = ownerId, def = def, t0 = os.clock(), hit = {}, spin = 0 })
end
local ballAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #balls == 0 then return end
	ballAcc += dt
	if ballAcc < 1 / 30 then return end
	local step = ballAcc
	ballAcc = 0
	local now = os.clock()
	for i = #balls, 1, -1 do
		local b = balls[i]
		local ok, err = pcall(function()
			if not b.model.Parent or now - b.t0 > (b.def.rollTime or 2.6) or b.pos.Y < -200 then
				if b.model.Parent then fxEvent:FireAllClients("ballGone", b.pos) b.model:Destroy() end
				table.remove(balls, i)
				return
			end
			local np = b.pos + b.dir * (b.def.rollSpeed or 46) * step
			local g = groundUnderAny(b.owner, np + Vector3.new(0, 1.5, 0), 3.2)
			if g and b.vy <= 0 then
				np = Vector3.new(np.X, g.Position.Y + 0.7, np.Z)
				b.vy = 0
			else
				b.vy -= 120 * step -- off the edge: it drops
				np += Vector3.new(0, b.vy * step, 0)
			end
			b.pos = np
			b.spin += (b.def.rollSpeed or 46) * step / 0.7
			local axis = Vector3.new(b.dir.Z, 0, -b.dir.X)
			b.model:PivotTo(CFrame.new(np) * CFrame.fromAxisAngle(axis, -b.spin))
			for _, t in ipairs(CombatUtil.inRadius(np, b.owner, (b.def.radius or 2.4) + 2.5)) do
				local d = t.root.Position - np
				if not b.hit[t.model] and Vector3.new(d.X, 0, d.Z).Magnitude <= (b.def.radius or 2.4) and d.Y > -1.5 and d.Y < 5 then
					b.hit[t.model] = true
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, b.dir, b.def.knock or 50, b.def.lift or 0.3, b.knocker) then
						fxEvent:FireAllClients("hit", b.def.id, t.root.Position, t.model, b.ownerId, b.def.knock or 50)
						fxEvent:FireAllClients("strike", t.model, np)
					end
				end
			end
		end)
		if not ok then pcall(function() b.model:Destroy() end) table.remove(balls, i) warn("[ItemHandler] bowl: " .. tostring(err)) end
	end
end)

-- ===== v121 batch I2 helpers =====
-- Jetpack: each blast throws you hard the way you LOOK (up included), even in mid-air; the pack shows on your back
ItemHandler.jets = {}
function jetDash(char, root, def, dir)
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1 and dir.X == dir.X) and dir.Unit or Vector3.new(0, 1, 0)
	if d.Y < 0.15 then d = (d + Vector3.new(0, 0.15 - d.Y, 0)).Unit end -- never straight down into the void
	for _, n in ipairs({ "SOPJet", "SOPItemKnock", "SOPKite", "SOPBalloon", "SOPBalloonFall" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPJet"
	bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
	bv.P = 4000
	bv.Velocity = d * (def.dashSpeed or 64)
	bv.Parent = root
	Debris:AddItem(bv, def.dashTime or 0.35)
	-- the pack on your back while it fires (the Jetpack asset: up +Y, sticks out +Z = behind you, origin = the strap plate)
	local old = char:FindFirstChild("SOPJetpack")
	if old then old:Destroy() end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Jetpack")
	if tpl and torso then
		local m = tpl:Clone()
		m.Name = "SOPJetpack"
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.25) end)
		m:PivotTo(torso.CFrame * CFrame.new(0, 0.15, torso.Size.Z / 2))
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = torso w.Parent = p end
		end
		m.Parent = char
		Debris:AddItem(m, 1.1)
	end
	ItemHandler.jets[char] = os.clock() + (def.dashTime or 0.35)
	fxEvent:FireAllClients("jet", char, d, def.dashTime or 0.35)
end

-- Umbrella: open for 4 s: you PLOW through people (anyone you walk into is shoved along ahead of you), shots from the
-- front bounce off the canopy (panBlocks reads SOPUmbrellaUntil), and in the air you drift down slowly
local umbrellas = {}
ItemHandler.umbrellas = umbrellas
function umbrellaEnd(char)
	local u = umbrellas[char]
	umbrellas[char] = nil
	pcall(function() char:SetAttribute("SOPUmbrellaUntil", nil) end)
	if u and u.root then local o = u.root:FindFirstChild("SOPUmbrella") if o then o:Destroy() end end
	if u and u.model and u.model.Parent then u.model:Destroy() end
	fxEvent:FireAllClients("umbrellaEnd", char)
end
ItemHandler.umbrellaEnd = umbrellaEnd
function umbrellaUp(char, root, def, knocker, ownerId)
	local untilT = os.clock() + (def.duration or 4)
	-- polish: the open umbrella is held up OVER you, big (the hand-held copy hides while it's open)
	local tool = heldTool(char, "Umbrella")
	local m
	if tool then
		local h = tool:FindFirstChild("Handle")
		m = Instance.new("Model")
		m.Name = "SOPUmbrellaOpen"
		local base = root.CFrame * CFrame.new(0.45, 0.6, -0.15) * CFrame.Angles(0, 0, math.rad(-5))
		local sc = def.openScale or 1.5
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				c.Size = c.Size * sc
				local rel = h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new()
				c.CFrame = base * CFrame.new(rel.Position * sc) * rel.Rotation
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = root w.Parent = c
				c.Parent = m
				p.Transparency = 1
			end
		end
		m.Parent = char
	end
	umbrellas[char] = { root = root, def = def, untilT = untilT, knocker = knocker, ownerId = ownerId, last = {}, model = m }
	char:SetAttribute("SOPUmbrellaUntil", untilT)
	fxEvent:FireAllClients("umbrella", char, def.duration or 4)
end
local umbAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(umbrellas) == nil then return end
	umbAcc += dt
	if umbAcc < 0.05 then return end
	umbAcc = 0
	local now = os.clock()
	for char, u in pairs(umbrellas) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not u.root.Parent or not hum or hum.Health <= 0 or now > u.untilT then umbrellaEnd(char) return end
			local look = Vector3.new(u.root.CFrame.LookVector.X, 0, u.root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			-- plow: whoever is right in front of the canopy gets shoved along
			for _, t in ipairs(CombatUtil.inRadius(u.root.Position, char, (u.def.plowRange or 4.6) + 1)) do
				local d = t.root.Position - u.root.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				if flat.Magnitude <= (u.def.plowRange or 4.6) and math.abs(d.Y) < 4 and flat.Magnitude > 0.1 and flat.Unit:Dot(look) > 0.35 then
					if not u.last[t.model] or now - u.last[t.model] > (u.def.plowEvery or 0.4) then
						u.last[t.model] = now
						if push(t.root, look + flat.Unit * 0.4, u.def.plowKnock or 30, u.def.plowLift or 0.15, u.knocker) then
							fxEvent:FireAllClients("hit", "Umbrella", t.root.Position, t.model, u.ownerId, u.def.plowKnock or 30)
						end
					end
				end
			end
			-- parachute: in the air, fall slowly (a knock in progress owns the flight)
			local feet = (hum.HipHeight or 2) + u.root.Size.Y / 2
			local airborne = groundUnderAny(char, u.root.Position, feet + 1.2) == nil
			local bv = u.root:FindFirstChild("SOPUmbrella")
			if airborne and u.root.AssemblyLinearVelocity.Y < -(u.def.fallSpeed or 7) and not u.root:FindFirstChild("SOPItemKnock") then
				if not bv then
					bv = Instance.new("BodyVelocity")
					bv.Name = "SOPUmbrella"
					bv.MaxForce = Vector3.new(0, 4e4, 0) -- vertical only: you still steer through the air
					bv.P = 2500
					bv.Parent = u.root
				end
				bv.Velocity = Vector3.new(0, -(u.def.fallSpeed or 7), 0)
			elseif bv and not airborne then
				bv:Destroy()
			end
		end)
		if not ok then umbrellas[char] = nil warn("[ItemHandler] umbrella: " .. tostring(err)) end
	end
end)

-- Bubblegum: blow a big gum bubble round yourself: anyone who touches it BOUNCES off hard, and hits on you are halved
-- (push reads SOPGumUntil). It pops after 2 hits or 5 s
local gums = {}
ItemHandler.gums = gums
function gumPop(char)
	local g = gums[char]
	gums[char] = nil
	pcall(function() char:SetAttribute("SOPGumUntil", nil) end)
	if g and g.model and g.model.Parent then g.model:Destroy() end
	local r = char:FindFirstChild("HumanoidRootPart")
	fxEvent:FireAllClients("gumPop", char, r and r.Position or nil)
end
ItemHandler.gumPop = gumPop
function gumUp(char, root, def, knocker, ownerId)
	if gums[char] then gumPop(char) end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("GumBubble")
	local m
	if tpl then
		m = tpl:Clone()
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false end end
		for _, nm in ipairs({ "GumBubble_Nub", "GumBubble_Shine" }) do local q = m:FindFirstChild(nm, true) if q and q ~= m.PrimaryPart then q:Destroy() end end -- (a body bubble: no mouth nub)
		pcall(function() m:ScaleTo(3.9) end)
	else
		m = Instance.new("Model")
		local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.new(7, 7, 7) p.Color = Color3.fromRGB(255, 128, 196)
		p.Transparency = 0.5 p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true p.CastShadow = false p.Parent = m
		m.PrimaryPart = p
	end
	m.Name = "SOPGumBubble"
	m:PivotTo(root.CFrame * CFrame.new(0, 0.3, 0))
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = root w.Parent = p end
	end
	m.Parent = char
	local untilT = os.clock() + (def.duration or 5)
	gums[char] = { root = root, def = def, model = m, untilT = untilT, hits = def.gumHits or 2, knocker = knocker, ownerId = ownerId, last = {} }
	char:SetAttribute("SOPGumUntil", untilT)
	fxEvent:FireAllClients("gum", char, def.duration or 5)
end
function ItemHandler.gumHit(model) -- push() calls this when a gum-bubbled fighter is hit
	local g = gums[model]
	if not g then return end
	g.hits -= 1
	fxEvent:FireAllClients("gumBounce", model)
	if g.hits <= 0 then gumPop(model) end
end
local gumAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(gums) == nil then return end
	gumAcc += dt
	if gumAcc < 0.05 then return end
	gumAcc = 0
	local now = os.clock()
	for char, g in pairs(gums) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not g.root.Parent or not hum or hum.Health <= 0 or now > g.untilT then gumPop(char) return end
			for _, t in ipairs(CombatUtil.inRadius(g.root.Position, char, (g.def.bounceRange or 5) )) do
				if not g.last[t.model] or now - g.last[t.model] > 0.7 then
					g.last[t.model] = now
					local away = t.root.Position - g.root.Position
					if push(t.root, away, g.def.bounceKnock or 42, g.def.bounceLift or 0.45, g.knocker) then
						fxEvent:FireAllClients("gumBounce", char, t.model)
						fxEvent:FireAllClients("hit", "Bubblegum", t.root.Position, t.model, g.ownerId, g.def.bounceKnock or 42)
					end
				end
			end
		end)
		if not ok then gums[char] = nil warn("[ItemHandler] gum: " .. tostring(err)) end
	end
end)

-- Snow Globe: where it smashes, a glass dome wall rises (radius 9, too tall to jump) for 6 s: nobody gets in or out,
-- and shots bounce off it. A fortress or a cage.
local domes = {}
ItemHandler.domes = domes
local domeFolder = Workspace:FindFirstChild("SOPDomes")
if not domeFolder then domeFolder = Instance.new("Folder") domeFolder.Name = "SOPDomes" domeFolder.Parent = Workspace end
function domeAt(spot, def)
	local p = def.proj or def
	local R, H, N = p.domeRadius or 9, p.domeHeight or 13, 20
	for i = #domes, 1, -1 do -- one dome per spot: a second one replaces an overlapping one
		local o = domes[i]
		if (o.pos - spot).Magnitude < R * 1.5 then pcall(function() o.model:Destroy() end) table.remove(domes, i) end
	end
	local m = Instance.new("Model")
	m.Name = "SOPSnowDome"
	local seg = 2 * math.pi * R / N + 0.4
	for i = 1, N do
		local ang = (i / N) * math.pi * 2
		local w = Instance.new("Part")
		w.Name = "DomeWall"
		w.Size = Vector3.new(seg, H, 0.6)
		w.Anchored = true w.CanCollide = true w.CanQuery = true w.CanTouch = false w.CastShadow = false
		w.Material = Enum.Material.Glass
		w.Color = Color3.fromRGB(205, 235, 255)
		w.Transparency = 0.65 -- polish: see who is trapped inside
		local at = spot + Vector3.new(math.cos(ang) * R, H / 2 - 1.5, math.sin(ang) * R)
		w.CFrame = CFrame.lookAt(at, Vector3.new(spot.X, at.Y, spot.Z))
		w.Parent = m
	end
	local rim = Instance.new("Part") -- a gold base ring so it reads as a snow globe
	rim.Name = "DomeRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Size = Vector3.new(0.8, R * 2 + 1.6, R * 2 + 1.6)
	rim.CFrame = CFrame.new(spot + Vector3.new(0, -0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	rim.Anchored = true rim.CanCollide = false rim.CanQuery = false rim.CanTouch = false rim.CastShadow = false
	rim.Material = Enum.Material.Metal rim.Color = Color3.fromRGB(240, 182, 52) rim.Transparency = 0.2
	rim.Parent = m
	m.Parent = domeFolder
	local d = { model = m, pos = spot, untilT = os.clock() + (p.domeTime or 6) }
	table.insert(domes, d)
	fxEvent:FireAllClients("dome", spot, R, H, p.domeTime or 6, m)
	task.delay(p.domeTime or 6, function()
		for i, o in ipairs(domes) do if o == d then table.remove(domes, i) break end end
		if m.Parent then
			fxEvent:FireAllClients("domeGone", spot, m)
			task.delay(0.35, function() if m.Parent then m:Destroy() end end)
		end
	end)
	return m
end

-- ===== v122 batch I3 helpers =====
-- Yo-Yo: flick it out 15 studs the way you look: whoever it hits on the way OUT is knocked away; on the way BACK it
-- drags whoever is in its line toward you
function yoyoThrow(char, root, def, dir, knocker, ownerId)
	local d = (typeof(dir) == "Vector3" and dir.Magnitude > 0.1 and dir.X == dir.X) and dir or root.CFrame.LookVector
	d = Vector3.new(d.X, math.clamp(d.Y, -0.35, 0.35), d.Z)
	d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, -1)
	local from = root.Position + Vector3.new(0, 0.6, 0)
	local reach = def.reach or 15
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char, projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, e.model) end
	rp.FilterDescendantsInstances = ex
	local wall = Workspace:Raycast(from, d * reach, rp)
	if wall then reach = math.max(2, (wall.Position - from).Magnitude - 0.5) end
	local outT, backT = def.outTime or 0.2, def.backTime or 0.25
	fxEvent:FireAllClients("yoyo", char, from, d, reach, outT, backT)
	local function inLine(t)
		local v = t.root.Position - from
		local along = v:Dot(d)
		if along < 0 or along > reach + 1 then return false end
		return (v - d * along).Magnitude <= (def.width or 2.6)
	end
	local hitOut = {}
	task.delay(outT * 0.7, function()
		if not char.Parent then return end
		for _, t in ipairs(CombatUtil.inRadius(from, char, reach + 3)) do
			if inLine(t) then
				hitOut[t.model] = true
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, d, def.knock or 34, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
				end
			end
		end
	end)
	task.delay(outT + backT * 0.5, function()
		if not char.Parent then return end
		for _, t in ipairs(CombatUtil.inRadius(from, char, reach + 3)) do
			if not hitOut[t.model] and inLine(t) and not CombatUtil.isProtected(t.model) then
				local back = from - t.root.Position
				local pull = math.min(def.pull or 28, math.max(10, Vector3.new(back.X, 0, back.Z).Magnitude * 1.2)) -- reel in, never fling past
				if push(t.root, back, pull, def.pullLift or 0.35, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pull)
					fxEvent:FireAllClients("yoyoPull", t.model)
				end
			end
		end
	end)
end

-- Gravity Remote: everyone within 25 (not you) goes FLOATY for 5 s: most of gravity switched off (jumps float, falls
-- drift) and every hit sends them 1.35x as far (push reads SOPFloatyUntil)
local floaties = {}
ItemHandler.floaties = floaties
function floatyOff(model)
	local f = floaties[model]
	floaties[model] = nil
	if f and f.vf then pcall(function() f.vf:Destroy() end) end
	if f and f.at then pcall(function() f.at:Destroy() end) end
	pcall(function() model:SetAttribute("SOPFloatyUntil", nil) end)
	fxEvent:FireAllClients("floatyOff", model)
end
ItemHandler.floatyOff = floatyOff
function floatyOn(model, def)
	local r = model:FindFirstChild("HumanoidRootPart")
	if not r then return end
	if floaties[model] then floatyOff(model) end
	local at = Instance.new("Attachment")
	at.Name = "SOPFloatyAt"
	at.Parent = r
	local vf = Instance.new("VectorForce")
	vf.Name = "SOPFloaty"
	vf.Attachment0 = at
	vf.RelativeTo = Enum.ActuatorRelativeTo.World
	vf.ApplyAtCenterOfMass = true
	local mass = 0
	pcall(function() mass = r.AssemblyMass end)
	if not mass or mass <= 0 then mass = 15 end
	vf.Force = Vector3.new(0, mass * Workspace.Gravity * (def.antiGrav or 0.7), 0)
	vf.Parent = r
	local untilT = os.clock() + (def.duration or 5)
	floaties[model] = { vf = vf, at = at, untilT = untilT }
	model:SetAttribute("SOPFloatyUntil", untilT)
	model:SetAttribute("SOPFloatyMult", def.knockMult or 1.35)
	fxEvent:FireAllClients("floaty", model, def.duration or 5)
	task.delay(def.duration or 5, function() local f = floaties[model] if f and f.untilT == untilT then floatyOff(model) end end)
end
function gravityRemote(char, root, def)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 25)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			floatyOn(t.model, def)
			n += 1
		end
	end
	fxEvent:FireAllClients("gravWave", char, root.Position, def.range or 25)
	return n
end

-- Mystery Box: open it and take your chances: one of 5 surprises, good or (rarely) silly
function mysteryOpen(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local roll = math.random(1, 100)
	local what
	if roll <= 22 then what = "boom" -- everyone near you blasted away
		blast(def.id, { blastRadius = 12, blastMax = 46, blastMin = 26, lift = 0.5 }, root.Position, char, knocker, ownerId, nil)
	elseif roll <= 42 then what = "ghost"
		ghostOn(char, { duration = 4 })
	elseif roll <= 62 then what = "bubble"
		gumUp(char, root, Defs.Items.Bubblegum or { duration = 5 }, knocker, ownerId)
	elseif roll <= 82 then what = "speed"
		if hum then CombatUtil.setMod(hum, "item_energy", { mult = 1.4, jumpMult = 1.5 }, 6) end
		energyFx(root, 6)
		fxEvent:FireAllClients("energy", char, 6)
	else what = "rocket" -- whoosh! straight up (a silly one, but it can save you too)
		jetDash(char, root, { dashSpeed = 72, dashTime = 0.45 }, Vector3.new(0, 1, 0))
	end
	char:SetAttribute("SOPLastMystery", what)
	fxEvent:FireAllClients("mystery", char, what, root.Position)
	return what
end

-- ===== v123 batch I4 helpers =====
-- Caltrops: a scatter of little spikes where the bag lands. Step on one and you TRIP: flung stumbling the way you were
-- going (careful near the edge) and slowed for a moment; that spike is used up. The thrower's own spikes don't trip them.
local caltrops = {}
ItemHandler.caltrops = caltrops
function caltropsAt(pr, spot)
	local p = pr.def.proj
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Caltrop")
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { projFolder, placedFolder }
	for _, e in ipairs(CombatUtil.getTargets(nil)) do table.insert(ex, e.model) end
	rp.FilterDescendantsInstances = ex
	local n = p.count or 7
	local group = { untilT = os.clock() + (p.spikeLife or 12), owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, def = pr.def, spikes = {},
		pos = spot, t0 = os.clock(), selfLeaveR = (p.spread or 6) + 1.5 } -- v200: pos/t0/selfLeaveR = the self-affect grace
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + math.random() * 0.6
		local rr = (i == 1) and 0 or (1.5 + math.random() * ((p.spread or 6) - 1.5))
		local at = spot + Vector3.new(math.cos(ang) * rr, 3, math.sin(ang) * rr)
		local res = Workspace:Raycast(at, Vector3.new(0, -8, 0), rp)
		if res and res.Position.Y > WATER_Y + 0.5 then
			local m
			if tpl then
				m = tpl:Clone()
				for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() m:ScaleTo(2) end)
			else
				m = Instance.new("Model")
				local q = Instance.new("Part") q.Size = Vector3.new(0.8, 0.6, 0.8) q.Color = Color3.fromRGB(156, 160, 170) q.Material = Enum.Material.Metal
				q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = m m.PrimaryPart = q
			end
			m.Name = "SOPCaltrop"
			m:PivotTo(CFrame.new(res.Position + Vector3.new(0, 0.18, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
			m.Parent = placedFolder
			table.insert(group.spikes, { model = m, pos = res.Position })
		end
	end
	if #group.spikes > 0 then table.insert(caltrops, group) end
	fxEvent:FireAllClients("caltrops", spot, #group.spikes)
	return #group.spikes
end
local calAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if #caltrops == 0 then return end
	calAcc += dt
	if calAcc < 0.05 then return end
	calAcc = 0
	local now = os.clock()
	for gi = #caltrops, 1, -1 do
		local g = caltrops[gi]
		local ok, err = pcall(function()
			if now > g.untilT or #g.spikes == 0 then
				for _, s in ipairs(g.spikes) do if s.model.Parent then s.model:Destroy() end end
				table.remove(caltrops, gi)
				return
			end
			local p = g.def.proj
			for si = #g.spikes, 1, -1 do
				local s = g.spikes[si]
				for _, t in ipairs(CombatUtil.inRadius(s.pos, CombatUtil.selfEx(g), 4.5)) do
					local d = t.root.Position - s.pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.stepRange or 1.5) and d.Y > -0.5 and d.Y < 4 then
						local v = t.root.AssemblyLinearVelocity
						local dir = Vector3.new(v.X, 0, v.Z)
						if dir.Magnitude < 2 then dir = Vector3.new(t.root.CFrame.LookVector.X, 0, t.root.CFrame.LookVector.Z) end
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, dir, p.tripKnock or 34, p.tripLift or 0.35, g.knocker) then
							local hum = t.model:FindFirstChildOfClass("Humanoid")
							if hum then CombatUtil.setMod(hum, "item_caltrop", { mult = p.slowMult or 0.55 }, p.slowTime or 1.2) end
							fxEvent:FireAllClients("hit", g.def.id, t.root.Position, t.model, g.ownerId, p.tripKnock or 34)
							fxEvent:FireAllClients("trip", t.model, s.pos)
						end
						if s.model.Parent then s.model:Destroy() end
						table.remove(g.spikes, si)
						break
					end
				end
			end
		end)
		if not ok then table.remove(caltrops, gi) warn("[ItemHandler] caltrops: " .. tostring(err)) end
	end
end)

-- Sticky Hand: SPLAT, it sticks to their face: dizzy for 3 s (their controls go backwards; a bot stumbles about),
-- plus a little tug toward you
function dizzyOn(model, dur)
	local untilT = os.clock() + (dur or 3)
	model:SetAttribute("SOPDizzyUntil", untilT)
	fxEvent:FireAllClients("dizzy", model, dur or 3)
	task.delay(dur or 3, function()
		if model.Parent and model:GetAttribute("SOPDizzyUntil") == untilT then model:SetAttribute("SOPDizzyUntil", nil) end
	end)
end
ItemHandler.dizzyOn = dizzyOn

-- Teleport Remote: click once to drop a beacon. Click again (within 25 s) to BEAM the nearest enemy (within 40 of you)
-- onto the beacon. Put it at your pillar's edge, or right next to your trap
local beacons = {}
ItemHandler.beacons = beacons
function beaconDrop(char, root, def, tool)
	local old = beacons[char]
	if old and old.model.Parent then old.model:Destroy() end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char, projFolder, placedFolder }
	local res = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), rp)
	if not res or res.Position.Y < WATER_Y + 0.5 then return false end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BeaconPad")
	local m
	if tpl then
		m = tpl:Clone()
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
		pcall(function() m:ScaleTo(1.8) end)
	else
		m = Instance.new("Model")
		local q = Instance.new("Part") q.Size = Vector3.new(2, 0.3, 2) q.Color = Color3.fromRGB(70, 236, 255) q.Material = Enum.Material.Neon
		q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Parent = m m.PrimaryPart = q
	end
	m.Name = "SOPBeacon"
	m:PivotTo(CFrame.new(res.Position))
	m:SetAttribute("Owner", Players:GetPlayerFromCharacter(char) and Players:GetPlayerFromCharacter(char).UserId or 0)
	m.Parent = placedFolder
	beacons[char] = { model = m, pos = res.Position, untilT = os.clock() + (def.beaconLife or 25) }
	if tool then tool:SetAttribute("SOPBeaconDown", true) end
	fxEvent:FireAllClients("beacon", char, res.Position, m)
	local b = beacons[char]
	task.delay(def.beaconLife or 25, function()
		if beacons[char] == b then
			beacons[char] = nil
			if b.model.Parent then fxEvent:FireAllClients("beaconGone", b.pos) b.model:Destroy() end
			if tool and tool.Parent then tool:SetAttribute("SOPBeaconDown", nil) end
		end
	end)
	return true
end
function beaconBeam(char, root, def, tool)
	local b = beacons[char]
	if not b or not b.model.Parent then return false, "No beacon" end
	local best, bestD = nil, def.range or 40
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bestD and not CombatUtil.isProtected(t.model) then best, bestD = t, dd end
	end
	if not best then return false, "No one in range" end
	local from = best.root.Position
	local dest = b.pos + Vector3.new(0, 3, 0)
	for _, n in ipairs({ "SOPItemKnock", "SOPGrapple", "SOPLasso", "SOPBubble", "SOPCarpet", "SOPKite", "SOPJet" }) do local o = best.root:FindFirstChild(n) if o then o:Destroy() end end
	local look = Vector3.new(best.root.CFrame.LookVector.X, 0, best.root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	best.root.CFrame = CFrame.lookAt(dest, dest + look)
	best.root.AssemblyLinearVelocity = Vector3.zero
	best.model:SetAttribute("LastTeleport", os.clock())
	KnockTag:tag(best.model, Players:GetPlayerFromCharacter(char) or char)
	beacons[char] = nil
	fxEvent:FireAllClients("warp", from, dest, best.model)
	fxEvent:FireAllClients("beamed", best.model, from, dest)
	task.delay(0.3, function() if b.model.Parent then b.model:Destroy() end end)
	return true
end

-- ===== v125 batch K1 helpers =====
-- Super Mushroom: eat it and GROW to 1.5x for 6 s: knocks on you are 0.6x, and everything you hit goes 1.3x as far.
-- Eating it while shrunk puts you back to normal first; a Shrink Ray can't shrink a giant (shrinkOn checks SOPGrowFrom)
local growTok = setmetatable({}, { __mode = "k" })
function growOn(model, def)
	local tok = {}
	local was = growTok[model]
	growTok[model] = tok
	local base = model:GetAttribute("SOPGrowFrom")
	if not base then
		base = model:GetAttribute("SOPShrinkFrom") -- shrunk: the mushroom cures it
		if base then
			shrinkTok[model] = nil
			model:SetAttribute("SOPShrinkFrom", nil) model:SetAttribute("SOPKnockVuln", nil) model:SetAttribute("SOPKnockVulnUntil", nil)
			fxEvent:FireAllClients("unshrink", model)
		else
			local okS, sc = pcall(function() return model:GetScale() end)
			base = okS and sc or 1
		end
		model:SetAttribute("SOPGrowFrom", base)
		ItemHandler.scaleChar(model, base * (def.scale or 1.5))
	end
	local untilT = os.clock() + (def.duration or 6)
	model:SetAttribute("SOPGrowUntil", untilT)
	fxEvent:FireAllClients("grow", model, def.duration or 6)
	task.delay(def.duration or 6, function()
		if growTok[model] ~= tok then return end
		growTok[model] = nil
		if not model.Parent then return end
		local from = model:GetAttribute("SOPGrowFrom") or 1
		model:SetAttribute("SOPGrowFrom", nil) model:SetAttribute("SOPGrowUntil", nil)
		ItemHandler.scaleChar(model, from)
		fxEvent:FireAllClients("ungrow", model)
	end)
end
ItemHandler.growOn = growOn

-- Whistle: TWEEEET! Red light: after a short warning, everyone within 30 (not you) must FREEZE for 1.8 s. Whoever
-- moves gets blown away. Bots stand still (BotAI reads SOPRedLightUntil), mostly
function whistleBlow(char, root, def, knocker, ownerId)
	local R = def.range or 30
	local warn_ = def.warn or 0.6
	local watch = def.watch or 1.8
	local marked = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		marked[t.model] = t
		t.model:SetAttribute("SOPRedLightUntil", os.clock() + warn_ + watch)
	end
	fxEvent:FireAllClients("whistle", char, root.Position, R, warn_, watch)
	task.delay(warn_, function()
		local start = {}
		for m, t in pairs(marked) do if t.root.Parent then start[m] = t.root.Position end end
		local t0 = os.clock()
		local caught = {}
		while os.clock() - t0 < watch do
			task.wait(0.05)
			for m, t in pairs(marked) do
				local p0 = start[m]
				if p0 and not caught[m] and t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local dv = t.root.Position - p0
					if Vector3.new(dv.X, 0, dv.Z).Magnitude > (def.moveLimit or 2.2) then
						caught[m] = true
						local away = t.root.Position - (root.Parent and root.Position or p0)
						if CombatUtil.isProtected(m) then
							fxEvent:FireAllClients("block", t.root.Position, m)
						elseif push(t.root, away, def.knock or 48, def.lift or 0.45, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, m, ownerId, def.knock or 48)
							fxEvent:FireAllClients("caught", m)
						end
					elseif t.root:FindFirstChild("SOPItemKnock") then
						start[m] = t.root.Position -- (a knock from someone else isn't "moving")
					end
				end
			end
		end
		for m in pairs(marked) do pcall(function() m:SetAttribute("SOPRedLightUntil", nil) end) end
		fxEvent:FireAllClients("greenLight", char)
	end)
end

-- Lantern: light it: every buff on enemies within 22 is snuffed out (Ghost, Shield, Mirror, Bubblegum, Umbrella,
-- Balloons, Golden Apple, speed), and every curse on YOU is cleared (ink, dizzy, honey, floaty, frozen, slowed)
function lanternFlash(char, root, def)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 22)) do
		local m = t.model
		local any = false
		if (m:GetAttribute("SOPGhostUntil") or 0) > 0 then ghostOff(m) any = true end
		if ItemHandler.gums[m] then gumPop(m) any = true end
		if ItemHandler.umbrellas[m] then umbrellaEnd(m) any = true end
		if m:GetAttribute("SOPBalloons") then pcall(balloonEnd, m, true) any = true end
		local ff = m:FindFirstChild(CombatUtil.SHIELD_NAME)
		local sb = m:FindFirstChild("SOPShieldBubble") -- v132 fix: look the bubble up first (destroying ff first could leave nothing to index)
		if ff and sb then ff:Destroy() if sb.Parent then sb:Destroy() end any = true end
		if m:GetAttribute("MirrorUntil") then m:SetAttribute("MirrorUntil", nil) any = true end
		if ItemHandler.spicy and ItemHandler.spicy[m] then ItemHandler.spicy[m].untilT = 0 any = true end -- v131: chili fire put out
		if ItemHandler.anchors and ItemHandler.anchors[m] then ItemHandler.anchors[m].untilT = 0 any = true end -- v132: anchor chain snapped
		if (m:GetAttribute("SOPNetUntil") or 0) > os.clock() then m:SetAttribute("SOPNetUntil", nil) any = true end -- v132: net down
		if ItemHandler.sponges and ItemHandler.sponges[m] then ItemHandler.sponges[m] = nil m:SetAttribute("SOPSpongeUntil", nil) m:SetAttribute("SOPSpongeN", nil) any = true end -- v135: sponge wrung out (no splash)
		if m:GetAttribute("SOPKnockResistUntil") then m:SetAttribute("SOPKnockResistUntil", nil) m:SetAttribute("SOPKnockResist", nil) any = true end
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum and CombatUtil.hasMod and CombatUtil.hasMod(hum, "item_energy") then CombatUtil.clearMod(hum, "item_energy") any = true end
		if any then n += 1 fxEvent:FireAllClients("snuffed", m) end
	end
	-- and a clean slate for you
	char:SetAttribute("SOPInkUntil", nil) char:SetAttribute("SOPDizzyUntil", nil) char:SetAttribute("SOPHoneyUntil", nil)
	if char:GetAttribute("SOPSlimeUntil") then char:SetAttribute("SOPSlimeUntil", nil) fxEvent:FireAllClients("unslimed", char) end -- v144: the Lantern cures the Slime too
	for _, an in ipairs({ "SOPRattledUntil", "SOPHexUntil", "SOPAlarmUntil" }) do char:SetAttribute(an, nil) end -- v147: and rattles, hexes, alarm clocks
	char:SetAttribute("SOPWetUntil", nil) -- v128: dried off
	do -- v140: the rake's dizziness and the disco's dance end too
		local rr = char:FindFirstChild("HumanoidRootPart")
		for _, n in ipairs({ "SOPDizzy", "SOPDance" }) do local o = rr and rr:FindFirstChild(n) if o then o:Destroy() end end
	end
	if ItemHandler.floaties[char] then floatyOff(char) end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		for _, mod in ipairs({ "item_freeze", "item_caltrop", "item_glue", "item_ice", "item_anvil", "item_wet", "item_dice" }) do pcall(function() CombatUtil.clearMod(hum, mod) end) end
	end
	if (char:GetAttribute("SOPFrozenUntil") or 0) > 0 then char:SetAttribute("SOPFrozenUntil", nil) end
	fxEvent:FireAllClients("lantern", char, root.Position, def.range or 22)
	return n
end

-- Buzzsaw: the saw blade flies flat and fast and RICOCHETS off walls and floors (3 bounces); it hits each person once
function sawBounce(pr, pos, normal, hitModel)
	local b = (pr.bounces or 0)
	if b >= (pr.def.proj.bounces or 3) then return end
	local v = Ballistics.pathVel(pr.def.proj, pr.origin, pr.v0, pr.t)
	if not v or v.Magnitude < 1 then return end
	local dir
	local from
	if hitModel then
		dir = v.Unit
		from = pos + dir * 3.2
	else
		local n = (typeof(normal) == "Vector3" and normal.Magnitude > 0.5) and normal.Unit or Vector3.new(0, 1, 0)
		dir = (v - 2 * v:Dot(n) * n).Unit
		if n.Y > 0.6 then dir = Vector3.new(dir.X, math.clamp(dir.Y * 0.35, 0.04, 0.2), dir.Z).Unit end -- skims off the floor, staying low
		from = pos + n * 0.9
	end
	local np = ItemHandler._launch(pr.def, pr.shooter, pr.knocker, pr.ownerId, from, dir, pr.charge, 0)
	if np then
		np.bounces = b + 1
		np.sawHit = pr.sawHit or {}
		if hitModel then np.sawHit[hitModel] = true end
	end
	fxEvent:FireAllClients("sawBounce", pos)
end

-- ===== v126 batch K2 helpers =====
-- Spring Shoes: 10 s of spring shoes: 3 extra jumps IN THE AIR (double jump). A player's own client does the hops
-- (ItemClient reads SOPSpringJumps); a bot hops itself back toward where it last stood when it falls off
local springs = {}
ItemHandler.springs = springs
-- v127: worn shoes sit on the feet and the Humanoid stands on the springs (HipHeight + spring length);
-- ScaleTo on a character (mushroom / shrink ray) goes through scaleChar so that extra height scales with it
local function springHip(char, d)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and d and d ~= 0 and type(hum.HipHeight) == "number" then hum.HipHeight = math.max(0, hum.HipHeight + d) end
end
function ItemHandler.scaleChar(model, s)
	local sp = springs[model]
	local old = 1
	pcall(function() old = model:GetScale() end)
	if sp and sp.hip then springHip(model, -sp.hip) end
	pcall(function() model:ScaleTo(s) end)
	if sp and sp.hip then
		sp.hip = sp.hip * s / math.max(old, 0.05)
		springHip(model, sp.hip)
	end
end
function springEnd(char)
	local sp = springs[char]
	springs[char] = nil
	if sp and sp.hip and char.Parent then springHip(char, -sp.hip) end
	if sp and sp.model and sp.model.Parent then sp.model:Destroy() end
	pcall(function() char:SetAttribute("SOPSpringJumps", nil) end)
	fxEvent:FireAllClients("springEnd", char)
end
function springOn(char, root, def, tool)
	if springs[char] then springEnd(char) end
	local h = tool and tool:FindFirstChild("Handle")
	local m = Instance.new("Model")
	m.Name = "SOPSpringShoes"
	-- v127: each shoe goes ON its own foot (sole at the bottom of the foot), sized up to fit round a blocky foot;
	-- the Humanoid then stands taller by the spring length so the springs reach the floor
	local cs = 1
	pcall(function() cs = char:GetScale() end)
	local SX, SY, SZ = 1.5 * cs, 1.1 * cs, 1.0 * cs
	if tool then
		for _, p in ipairs(tool:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = false c.CanCollide = false c.CanQuery = false c.CanTouch = false c.Massless = true
				local left = string.find(p.Name, "Left") ~= nil
				local foot = char:FindFirstChild(left and "LeftFoot" or "RightFoot") or char:FindFirstChild(left and "Left Leg" or "Right Leg") or root
				local rel = h and h.CFrame:ToObjectSpace(p.CFrame) or CFrame.new()
				local cx = left and -0.5 or 0.5 -- each shoe's centre in the model
				local bottom = foot.CFrame * CFrame.new((left and -0.18 or 0.18) * cs, -foot.Size.Y / 2, 0) -- a little apart: two soles, not one slab
				if foot == root then bottom = root.CFrame * CFrame.new(left and -0.5 or 0.5, -feetOf(char, root), 0) end
				c.Size = p.Size * Vector3.new(SX, SY, SZ)
				c.CFrame = bottom * CFrame.new((rel.X - cx) * SX, rel.Y * SY, rel.Z * SZ) * rel.Rotation
				local w = Instance.new("WeldConstraint") w.Part0 = c w.Part1 = foot w.Parent = c
				c.Parent = m
			end
		end
	end
	m.Parent = char
	local jumps = def.airJumps or 3
	local hip = 0.74 * SY
	springHip(char, hip)
	springs[char] = { hip = hip, root = root, def = def, model = m, untilT = os.clock() + (def.duration or 10), jumps = jumps, lastGround = root.Position, nextHop = 0,
		bot = Players:GetPlayerFromCharacter(char) == nil }
	char:SetAttribute("SOPSpringJumps", jumps)
	fxEvent:FireAllClients("spring", char, def.duration or 10, jumps)
end
local sprAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(springs) == nil then return end
	sprAcc += dt
	if sprAcc < 0.05 then return end
	sprAcc = 0
	local now = os.clock()
	for char, sp in pairs(springs) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not char.Parent or not sp.root.Parent or not hum or hum.Health <= 0 or now > sp.untilT then springEnd(char) return end
			if not sp.bot then return end
			local feet = feetOf(char, sp.root)
			if groundUnderAny(char, sp.root.Position, feet + 1.2) then sp.lastGround = sp.root.Position return end
			local v = sp.root.AssemblyLinearVelocity
			if sp.jumps > 0 and now >= sp.nextHop and v.Y < -6 and sp.root.Position.Y < sp.lastGround.Y - 1.5 and not sp.root:FindFirstChild("SOPItemKnock") then
				sp.jumps -= 1
				sp.nextHop = now + 0.45
				char:SetAttribute("SOPSpringJumps", sp.jumps)
				local to = sp.lastGround - sp.root.Position
				local flat = Vector3.new(to.X, 0, to.Z)
				local hv = flat.Magnitude > 0.5 and flat.Unit * math.min(24, flat.Magnitude * 2.2) or Vector3.zero
				sp.root.AssemblyLinearVelocity = hv + Vector3.new(0, sp.def.hopSpeed or 58, 0)
				fxEvent:FireAllClients("springHop", char)
			end
		end)
		if not ok then springs[char] = nil warn("[ItemHandler] spring: " .. tostring(err)) end
	end
end)

-- Bolas: wraps round their legs: they TOPPLE over (PlatformStand) for 1.4 s, then scramble up
local tangles = setmetatable({}, { __mode = "k" })
function bolasOn(model, root, def)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	tangles[model] = tok
	local dur = def.proj.tangleTime or 1.4
	model:SetAttribute("SOPTangledUntil", os.clock() + dur)
	local old = model:FindFirstChild("SOPBolasWrap")
	if old then old:Destroy() end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("Bolas")
	if tpl then
		local m = tpl:Clone()
		m.Name = "SOPBolasWrap"
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
		-- v127: big enough to show round both legs, plus two rope loops lashing the legs together
		local cs = 1
		pcall(function() cs = model:GetScale() end)
		local feet = feetOf(model, root)
		pcall(function() m:ScaleTo(2.1 * cs) end)
		m:PivotTo(root.CFrame * CFrame.new(0, -feet + 0.95 * cs, 0))
		local loopT = assets:FindFirstChild("LassoLoop")
		if loopT then
			for i, y in ipairs({ 0.55, 1.3 }) do
				local l = loopT:Clone()
				l.Name = "Loop" .. i
				for _, q in ipairs(l:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
				pcall(function() l:ScaleTo(2.05 * cs) end)
				l:PivotTo(root.CFrame * CFrame.new(0, -feet + y * cs, 0) * CFrame.Angles(0, math.rad(i == 1 and 0 or 40), 0))
				l.Parent = m
			end
		end
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = root w.Parent = q end end
		m.Parent = model
		Debris:AddItem(m, dur + 0.2)
	end
	hum.PlatformStand = true
	fxEvent:FireAllClients("tangled", model, dur)
	task.delay(dur, function()
		if tangles[model] ~= tok then return end
		tangles[model] = nil
		if hum.Parent then
			hum.PlatformStand = false
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
		end
		if model.Parent then model:SetAttribute("SOPTangledUntil", nil) end
	end)
end

-- Drill: 1.5 s of drilling: whoever is right in front of the bit is ground backward, a shove every 0.18 s
function drillOn(char, root, def, knocker, ownerId)
	local t0 = os.clock()
	fxEvent:FireAllClients("drill", char, def.duration or 1.5)
	task.spawn(function()
		local hits = 0
		while os.clock() - t0 < (def.duration or 1.5) do
			if not (char.Parent and root.Parent) then break end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then break end
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			local best, bestD = nil, (def.range or 5.5)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 5.5) + 1)) do
				local dv = t.root.Position - root.Position
				local flat = Vector3.new(dv.X, 0, dv.Z)
				if flat.Magnitude < bestD and math.abs(dv.Y) < 4 and flat.Magnitude > 0.1 and flat.Unit:Dot(look) > 0.45 then best, bestD = t, flat.Magnitude end
			end
			if best then
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", best.root.Position, best.model)
				elseif push(best.root, look, def.knock or 13, def.lift or 0.04, knocker) then
					hits += 1
					fxEvent:FireAllClients("drillHit", best.model, best.root.Position)
					if hits == 1 then fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 13) end
				end
			end
			task.wait(def.every or 0.18)
		end
		fxEvent:FireAllClients("drillEnd", char)
	end)
end

-- Pie: SPLAT in the face: cream on their face for 3 s, and the item in their hand goes flying (it's gone)
function pieHit(model, root, def)
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PieSplat")
	local head = model:FindFirstChild("Head")
	if tpl and head then
		local old = model:FindFirstChild("SOPPieSplat")
		if old then old:Destroy() end
		local m = tpl:Clone()
		m.Name = "SOPPieSplat"
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = false q.CanCollide = false q.CanQuery = false q.CanTouch = false q.Massless = true end end
		pcall(function() m:ScaleTo(1.5) end)
		m:PivotTo(head.CFrame * CFrame.new(0, 0, -head.Size.Z / 2 - 0.05))
		for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = q w.Part1 = head w.Parent = q end end
		m.Parent = model
		Debris:AddItem(m, def.proj.splatTime or 3)
	end
	local lost
	for _, t in ipairs(model:GetChildren()) do
		if t:IsA("Tool") and Defs.idForTool(t) and not t:GetAttribute("UsedUp") then lost = t break end
	end
	local lostName
	if lost then
		lostName = lost.Name
		local h = lost:FindFirstChild("Handle")
		local at = h and h.Position or root.Position
		lost:SetAttribute("UsedUp", true)
		fxEvent:FireAllClients("pieDisarm", model, lostName, at)
		task.defer(function() if lost.Parent then lost:Destroy() end end)
	end
	model:SetAttribute("SOPPiedUntil", os.clock() + (def.proj.splatTime or 3))
	fxEvent:FireAllClients("pied", model, def.proj.splatTime or 3, lostName)
	return lostName
end

-- Leaf Blower (vacuum mode first): 2 s of SUCK: everyone in front (24 studs, a wide cone) is pulled toward you,
-- then it flips to BLOW: one big blast that sends whoever is close in front flying
function vacuumOn(char, root, def, look, knocker, ownerId)
	local t0 = os.clock()
	local suckT = def.duration or 2
	fxEvent:FireAllClients("vacuum", char, suckT)
	task.spawn(function()
		while os.clock() - t0 < suckT do
			if not (char.Parent and root.Parent) then return end
			local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			lk = lk.Magnitude > 0.1 and lk.Unit or look
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 24)) do
				local dv = t.root.Position - root.Position
				local flat = Vector3.new(dv.X, 0, dv.Z)
				if flat.Magnitude > 3 and flat.Unit:Dot(lk) > math.cos(math.rad(def.coneDeg or 30)) and math.abs(dv.Y) < 10 and not CombatUtil.isProtected(t.model) then
					local bv = t.root:FindFirstChild("SOPVacuum")
					if not bv then
						bv = Instance.new("BodyVelocity")
						bv.Name = "SOPVacuum"
						bv.MaxForce = Vector3.new(2.2e4, 0, 2.2e4)
						bv.P = 2000
						bv.Parent = t.root
						Debris:AddItem(bv, 0.25)
						if knocker then KnockTag:tag(t.model, knocker) end
					end
					bv.Velocity = -flat.Unit * (def.pull or 15)
				end
			end
			task.wait(0.1)
		end
		if not (char.Parent and root.Parent) then return end
		local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		lk = lk.Magnitude > 0.1 and lk.Unit or look
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.blastRange or 9) + 1)) do
			local o = t.root:FindFirstChild("SOPVacuum") if o then o:Destroy() end
			local dv = t.root.Position - root.Position
			local flat = Vector3.new(dv.X, 0, dv.Z)
			if flat.Magnitude <= (def.blastRange or 9) and flat.Magnitude > 0.1 and flat.Unit:Dot(lk) > 0.3 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, lk, def.knock or 50, def.lift or 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 50)
				end
			end
		end
		fxEvent:FireAllClients("blowBlast", char, root.Position, lk)
	end)
end

-- ===== the one place items happen =====
-- key = player.UserId or the bot Model; player = Player or nil; char = the fighter's model; knocker = Player or bot Model.
-- a = action table: { phase = "start"|"fire"|"swing"|"use"|"cancel", origin, dir, charge, nonce }
-- v106: a thrown item (snowball, fireball, axe, pearl, smoke bomb) leaves the hand for EVERYONE, not only on the
-- thrower's own screen; a fresh one shows again a beat later if any are left. Each part's resting transparency is kept
-- in an attribute so overlapping throws can never leave the item invisible.

-- ===== v128 batch L1 helpers =====
-- Water Balloon: everyone in the splash is SOAKED for a while: a bit slower, and cold/electric things hit them harder
-- (freezeOn, drumPulse and zapChain read SOPWetUntil)
function ItemHandler.soakAt(pr, spot)
	local p = pr.def.proj
	local R = p.soakRadius or 7
	local dur = p.wetTime or 6
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), R + 1)) do
		if CombatUtil.isProtected(e.model) then
			fxEvent:FireAllClients("block", e.root.Position, e.model)
		else
			n += 1
			e.model:SetAttribute("SOPWetUntil", os.clock() + dur)
			CombatUtil.setMod(e.hum, "item_wet", { mult = p.wetSpeed or 0.8 }, dur)
			local away = e.root.Position - spot
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude < 0.3 then away = Vector3.new(1, 0, 0) end
			if push(e.root, away, p.knockMin or 10, p.lift or 0.2, pr.knocker) then
				fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, p.knockMin or 10)
			end
			fxEvent:FireAllClients("wet", e.model, dur)
		end
	end
	fxEvent:FireAllClients("soak", spot, R)
	return n
end

-- Lucky Dice: lands, tumbles, shows a number; 1 = a dud, 2-5 = a blast that grows, 6 = a huge blast + stun
function ItemHandler.diceRoll(pr, spot, forced)
	local n = forced or math.random(1, 6)
	local rt = pr.def.proj.rollTime or 0.7
	fxEvent:FireAllClients("dice", spot, n, rt)
	local function go()
		if n == 1 then fxEvent:FireAllClients("diceDud", spot) return 0 end
		local bp = { blastRadius = 3 + n * 1.5, blastMax = 12 + n * 8, blastMin = 8 + n * 4, lift = 0.3 + n * 0.05 }
		if n == 6 then bp = { blastRadius = 13, blastMax = 70, blastMin = 36, lift = 0.6 } end
		local hits = blast(pr.def.id, bp, spot + Vector3.new(0, 1, 0), CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, nil)
		if n == 6 then
			for _, e in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), bp.blastRadius + 1)) do
				if not CombatUtil.isProtected(e.model) then CombatUtil.setMod(e.hum, "item_dice", { freeze = true, noJump = true }, 1.0) end
			end
		end
		return hits
	end
	if rt <= 0 then return go() end
	task.delay(rt, function()
		local ok, err = pcall(go)
		if not ok then warn("[ItemHandler] dice: " .. tostring(err)) end
	end)
	return n
end

-- Firework: the one it hits rides it up into the sky, then it bursts: they're flung off sideways and anyone near
-- the burst is knocked back
function ItemHandler.fireworkBurst(pr, pos, rider)
	local p = pr.def.proj
	local hits = 0
	for _, e in ipairs(CombatUtil.inRadius(pos, pr.shooter, (p.burstRadius or 8) + 1)) do
		if e.model ~= rider then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				local d = e.root.Position - pos
				d = Vector3.new(d.X, 0, d.Z)
				if d.Magnitude < 0.3 then d = Vector3.new(0, 0, 1) end
				if push(e.root, d, (p.burstKnock or 36) * 0.75, 0.4, pr.knocker) then
					hits += 1
					fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, (p.burstKnock or 36) * 0.75)
				end
			end
		end
	end
	fxEvent:FireAllClients("fireworkBurst", pos)
	return hits
end
local riding = setmetatable({}, { __mode = "k" })
function ItemHandler.fireworkRide(pr, model, root)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local tok = {}
	riding[model] = tok
	local vel = Ballistics.pathVel(p, pr.origin, pr.v0, pr.t) or Vector3.new(0, 0, -1)
	local drift = Vector3.new(vel.X, 0, vel.Z)
	drift = drift.Magnitude > 0.1 and drift.Unit or Vector3.new(0, 0, -1)
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPFirework"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 4000
	bv.Velocity = Vector3.new(0, p.rideSpeed or 62, 0) + drift * 6
	bv.Parent = root
	local ride = p.rideTime or 1.0
	model:SetAttribute("SOPFireworkUntil", os.clock() + ride)
	fxEvent:FireAllClients("fireworkRide", model, ride)
	task.delay(ride, function()
		if riding[model] ~= tok then return end
		riding[model] = nil
		local wasOn = bv.Parent ~= nil
		if bv.Parent then bv:Destroy() end
		if model.Parent then model:SetAttribute("SOPFireworkUntil", nil) end
		if not (wasOn and root.Parent) then return end
		local a = math.random() * math.pi * 2
		push(root, Vector3.new(math.cos(a), 0, math.sin(a)), p.burstKnock or 36, 0.15, pr.knocker)
		ItemHandler.fireworkBurst(pr, root.Position, model)
	end)
end

-- Clock Bomb: TIME STOPS around it: everyone within the radius (not its owner) is frozen in time for a moment,
-- even in mid-air, then carries on with exactly the velocity they had
local stopped = setmetatable({}, { __mode = "k" })
ItemHandler.stopped = stopped
function ItemHandler.timeStop(e)
	local p = e.def.place
	local R = p.radius or 13
	local dur = p.stopTime or 2.5
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif not stopped[t.model] then
			n += 1
			local v = Vector3.zero
			pcall(function() v = t.root.AssemblyLinearVelocity end)
			local tok = { v = v }
			stopped[t.model] = tok
			t.model:SetAttribute("SOPTimeStopUntil", os.clock() + dur)
			t.root.Anchored = true
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			fxEvent:FireAllClients("timeFrozen", t.model, dur)
			local model, root = t.model, t.root
			task.delay(dur, function()
				if stopped[model] ~= tok then return end
				stopped[model] = nil
				pcall(function()
					if model.Parent then model:SetAttribute("SOPTimeStopUntil", nil) end
					if root.Parent then
						root.Anchored = false
						root.AssemblyLinearVelocity = tok.v
					end
				end)
				fxEvent:FireAllClients("timeResume", model)
			end)
		end
	end
	fxEvent:FireAllClients("timeStop", e.def.id, e.pos, R, dur)
	return n
end

-- Plunger: suction on, hoist them over your head (helpless), then THROW them the way you face
function ItemHandler.plungerGrab(char, root, e, def, knocker, ownerId, aim)
	local vr, vm, vh = e.root, e.model, e.hum
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework", "SOPGrab" }) do
		local o = vr:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if knocker then KnockTag:tag(vm, knocker) end
	local hold = def.holdTime or 0.7
	vm:SetAttribute("SOPGrabbedUntil", os.clock() + hold + 0.1)
	if vh then vh.PlatformStand = true end
	local bp = Instance.new("BodyPosition")
	bp.Name = "SOPGrab"
	bp.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	bp.P = 20000
	bp.D = 900
	bp.Position = root.Position + Vector3.new(0, 6.6, 0)
	bp.Parent = vr
	fxEvent:FireAllClients("grab", char, vm, hold)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < hold do
			if not (bp.Parent and root.Parent and vr.Parent) then break end
			bp.Position = root.Position + Vector3.new(0, 6.6, 0)
			task.wait(0.03)
		end
		local held = bp.Parent ~= nil
		if bp.Parent then bp:Destroy() end
		if vh and vh.Parent then vh.PlatformStand = false end
		if vm.Parent then vm:SetAttribute("SOPGrabbedUntil", nil) end
		if not (held and vr.Parent and root.Parent) then return end
		local lk = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		if lk.Magnitude < 0.1 and aim then lk = Vector3.new(aim.X, 0, aim.Z) end
		if lk.Magnitude < 0.1 then lk = Vector3.new(0, 0, -1) end
		if push(vr, lk, def.knock or 56, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, vr.Position, vm, ownerId, def.knock or 56)
		end
		fxEvent:FireAllClients("grabThrow", char, vm)
	end)
end


-- ===== v129 batch L2 helpers =====
ItemHandler.combos = setmetatable({}, { __mode = "k" }) -- Squeaky Hammer combo per target: { by, n, t }
-- Harpoon Gun: skewered: carried straight and flat along the shot, then pinned in place (no moving/jumping)
local harpooned = setmetatable({}, { __mode = "k" })
function ItemHandler.harpoonCarry(pr, model, root, vel)
	local p = pr.def.proj
	for _, nm in ipairs({ "SOPItemKnock", "SOPBubble", "SOPGravPull", "SOPLasso", "SOPFirework", "SOPGrab", "SOPHarpoon" }) do
		local o = root:FindFirstChild(nm)
		if o then o:Destroy() end
	end
	if pr.knocker then KnockTag:tag(model, pr.knocker) end
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	local tok = {}
	harpooned[model] = tok
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPHarpoon"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 5000
	bv.Velocity = flat * (p.carrySpeed or 70) + Vector3.new(0, 3, 0)
	bv.Parent = root
	fxEvent:FireAllClients("harpooned", model, (p.carryTime or 0.45) + (p.pinTime or 1.2))
	task.delay(p.carryTime or 0.45, function()
		if harpooned[model] ~= tok then return end
		if bv.Parent then bv:Destroy() end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not (hum and root.Parent) then harpooned[model] = nil return end
		local pin = p.pinTime or 1.2
		model:SetAttribute("SOPPinnedUntil", os.clock() + pin)
		CombatUtil.setMod(hum, "item_pin", { freeze = true, noJump = true }, pin)
		pcall(function() root.AssemblyLinearVelocity = Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0) end)
		fxEvent:FireAllClients("pinned", model, pin)
		task.delay(pin, function()
			if harpooned[model] ~= tok then return end
			harpooned[model] = nil
			if model.Parent then model:SetAttribute("SOPPinnedUntil", nil) end
		end)
	end)
end

-- Crystal Shard: a wall of crystals bursts up out of the ground across the throw; whoever stood there is launched up.
-- It blocks people and shots (an invisible solid box inside the crystal meshes) for a few seconds
function ItemHandler.crystalWall(pr, spot, vel)
	local p = pr.def.proj
	local sc = p.wallScale or 1.6
	local flat = Vector3.new(vel.X, 0, vel.Z)
	flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	if spot.Y < WATER_Y + 1 then return nil end
	local g = groundUnderAny(pr.shooter, spot + Vector3.new(0, 2, 0), 6)
	if g then spot = g.Position end
	local cf = CFrame.lookAt(spot, spot + flat) -- the wall runs along its X: across the throw
	local W, H, Dp = 4.1 * sc, 2.95 * sc, 1.2 * sc
	local m = Instance.new("Model")
	m.Name = "SOPCrystalWall"
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("CrystalWall")
	if tpl then
		local vis = tpl:Clone()
		for _, q in ipairs(vis:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
		pcall(function() vis:ScaleTo(sc) end)
		vis:PivotTo(cf)
		vis.Parent = m
	end
	local box = Instance.new("Part")
	box.Name = "CrystalBlock"
	box.Size = Vector3.new(W, H, Dp)
	box.CFrame = cf * CFrame.new(0, H / 2, 0)
	box.Anchored = true box.CanCollide = true box.CanQuery = true box.CanTouch = false box.CastShadow = false
	box.Transparency = 1
	box.Parent = m
	-- whoever stands where it bursts up is launched into the air
	local n = 0
	for _, e in ipairs(CombatUtil.inRadius(spot, nil, W / 2 + 2)) do
		local lp = cf:PointToObjectSpace(e.root.Position)
		if math.abs(lp.X) <= W / 2 + 0.6 and math.abs(lp.Z) <= Dp / 2 + 1.4 and lp.Y > -2 and lp.Y < H + 4 then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			else
				n += 1
				for _, nm in ipairs({ "SOPItemKnock", "SOPCrystalUp" }) do local o = e.root:FindFirstChild(nm) if o then o:Destroy() end end
				if pr.knocker then KnockTag:tag(e.model, pr.knocker) end
				local side = lp.Z >= 0 and 1 or -1 -- thrown off to whichever side of the wall they were on
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPCrystalUp"
				bv.MaxForce = Vector3.new(1e5, 1e6, 1e5)
				bv.Velocity = Vector3.new(0, p.launch or 72, 0) + cf:VectorToWorldSpace(Vector3.new(0, 0, side * 10))
				bv.Parent = e.root
				Debris:AddItem(bv, 0.25)
				fxEvent:FireAllClients("hit", pr.def.id, e.root.Position, e.model, pr.ownerId, p.launch or 72)
			end
		end
	end
	m.Parent = domeFolder
	fxEvent:FireAllClients("crystalWall", spot, m, p.wallTime or 6)
	task.delay(p.wallTime or 6, function()
		if m.Parent then
			fxEvent:FireAllClients("crystalGone", spot, m)
			task.delay(0.3, function() if m.Parent then m:Destroy() end end)
		end
	end)
	return m, n
end

-- Paint Bucket: a row of paint puddles ahead; on your own paint you zoom, everyone else is bogged down
function ItemHandler.paintTrail(char, spot, dir, def)
	local pl = def.place
	local m = Instance.new("Model")
	m.Name = "SOP" .. def.id
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("PaintSplat")
	local spots = {}
	for i = 1, (pl.count or 3) do
		local at = spot + dir * ((i - 1) * (pl.spacing or 3.6))
		local g = (i == 1) and { Position = spot } or groundUnderAny(char, at + Vector3.new(0, 3, 0), 7)
		if g then
			local p0 = g.Position
			table.insert(spots, p0)
			if tpl then
				local s0 = tpl:Clone()
				for _, q in ipairs(s0:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
				pcall(function() s0:ScaleTo(pl.scale or 1.35) end)
				s0:PivotTo(CFrame.new(p0 + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
				s0.Parent = m
			end
		end
	end
	m.Parent = placedFolder or Workspace
	return m, spots
end
function ItemHandler.paintStep(e)
	local pl = e.def.place
	local R = pl.radius or 2.3
	for _, spot in ipairs(e.spots or {}) do
		for _, t in ipairs(CombatUtil.inRadius(spot, nil, R + 3)) do
			local d = t.root.Position - spot
			if Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -1 and d.Y < 5 then
				if t.model == e.owner then
					CombatUtil.setMod(t.hum, "item_paintfast", { mult = pl.fast or 1.6, jumpMult = pl.jump or 1.3 }, 0.3)
				else
					CombatUtil.setMod(t.hum, "item_paintslow", { mult = pl.slow or 0.5 }, 0.3)
				end
			end
		end
	end
end


-- ===== v131 batch M1 helpers =====
-- Chili Pepper: on fire for a few seconds: anyone close is burned and blown away (melee on you burns the attacker:
-- see the melee hit loop)
local spicy = {}
ItemHandler.spicy = spicy
function ItemHandler.spicyOn(char, def)
	local dur = def.duration or 5
	char:SetAttribute("SOPSpicyUntil", os.clock() + dur)
	spicy[char] = { def = def, untilT = os.clock() + dur, cool = {} }
	fxEvent:FireAllClients("spicy", char, dur)
end
local spicyAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(spicy) == nil then return end
	spicyAcc += dt
	if spicyAcc < 0.1 then return end
	spicyAcc = 0
	local now = os.clock()
	for char, sp in pairs(spicy) do
		local ok, err = pcall(function()
			local root = char:FindFirstChild("HumanoidRootPart")
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and root and hum and hum.Health > 0) or now > sp.untilT then
				spicy[char] = nil
				if char.Parent then char:SetAttribute("SOPSpicyUntil", nil) end
				fxEvent:FireAllClients("spicyEnd", char)
				return
			end
			local R = sp.def.auraRadius or 3.6
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R + 1)) do
				local d = t.root.Position - root.Position
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 5 and now >= (sp.cool[t.model] or 0) then
					sp.cool[t.model] = now + 0.6
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), sp.def.auraKnock or 26, 0.4, Players:GetPlayerFromCharacter(char) or char) then
						fxEvent:FireAllClients("burn", t.model, t.root.Position)
						fxEvent:FireAllClients("hit", "ChiliPepper", t.root.Position, t.model, 0, sp.def.auraKnock or 26)
					end
				end
			end
		end)
		if not ok then spicy[char] = nil warn("[ItemHandler] spicy: " .. tostring(err)) end
	end
end)

-- Ice Cream: each hit stacks a scoop (8 s): 1 = slower, 2 = slower + no jump, 3 = topple, then the stack resets
local scoops = setmetatable({}, { __mode = "k" })
ItemHandler.scoops = scoops
function ItemHandler.scoopOn(model, root, def, knocker)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local st = scoops[model]
	local now = os.clock()
	local T = def.proj.stackTime or 8
	if not st or now > st.untilT then st = { n = 0 } end
	st.n += 1
	st.untilT = now + T
	scoops[model] = st
	local n = st.n
	model:SetAttribute("SOPScoops", n)
	if n >= 3 then
		scoops[model] = nil
		model:SetAttribute("SOPScoops", nil)
		pcall(function() CombatUtil.clearMod(hum, "item_scoop") end)
		hum.PlatformStand = true
		model:SetAttribute("SOPTangledUntil", now + 1.2)
		fxEvent:FireAllClients("scoop", model, 3, 1.2)
		task.delay(1.2, function()
			if hum.Parent then
				hum.PlatformStand = false
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			end
			if model.Parent then model:SetAttribute("SOPTangledUntil", nil) end
		end)
	else
		CombatUtil.setMod(hum, "item_scoop", n == 1 and { mult = 0.8 } or { mult = 0.6, noJump = true }, T)
		fxEvent:FireAllClients("scoop", model, n, T)
		task.delay(T + 0.05, function()
			if scoops[model] == st and os.clock() >= st.untilT then
				scoops[model] = nil
				if model.Parent then model:SetAttribute("SOPScoops", nil) end
				fxEvent:FireAllClients("scoop", model, 0, 0)
			end
		end)
	end
	return n
end

-- Gong: each bong silences everyone near it (not its owner): no items for a moment
function ItemHandler.gongBong(e)
	local p = e.def.place
	local R = p.radius or 15
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			t.model:SetAttribute("SOPSilenceUntil", os.clock() + (p.silence or 2))
			fxEvent:FireAllClients("silenced", t.model, p.silence or 2)
		end
	end
	fxEvent:FireAllClients("bong", e.pos, R, e.model)
	return n
end

-- Magnifying Glass: the beam locks on and heats them up; if they're still in range and in sight when it's hot: POP
function ItemHandler.sunbeam(char, e, def, knocker, ownerId)
	local heat = def.heatTime or 1.3
	fxEvent:FireAllClients("sunbeam", char, e.model, heat)
	task.spawn(function()
		local t0 = os.clock()
		local broke = false
		while os.clock() - t0 < heat do
			task.wait(0.1)
			local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
			if not (char.Parent and head and e.root.Parent and e.hum and e.hum.Health > 0) then broke = true break end
			local to = e.root.Position - head.Position
			if to.Magnitude > (def.range or 42) + 6 then broke = true break end
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { char, e.model, projFolder, placedFolder }
			local hit = Workspace:Raycast(head.Position, to, rp)
			if hit and not (hit.Instance and hit.Instance:IsDescendantOf(e.model)) then broke = true break end
		end
		if broke then fxEvent:FireAllClients("sunbeamOff", char, e.model) return end
		if CombatUtil.isProtected(e.model) then
			fxEvent:FireAllClients("block", e.root.Position, e.model)
			fxEvent:FireAllClients("sunbeamOff", char, e.model)
			return
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local d = root and (e.root.Position - root.Position) or Vector3.new(0, 0, -1)
		if push(e.root, Vector3.new(d.X, 0, d.Z), def.knock or 52, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 52)
		end
		fxEvent:FireAllClients("sunPop", e.model, e.root.Position)
	end)
end


-- ===== v132 batch M2 helpers =====
-- Watermelon: SMASH (a small blast) and 4 slices fly out in a cross: anyone near a slice's line within range is bowled over
function ItemHandler.melonSmash(pr, spot)
	local p = pr.def.proj
	local hits = blast(pr.def.id, { blastRadius = p.blastRadius or 5, blastMax = p.blastMax or 36, blastMin = p.blastMin or 20, lift = p.lift or 0.4 },
		spot + Vector3.new(0, 1, 0), CombatUtil.blastEx(pr), pr.knocker, pr.ownerId, nil)
	local a0 = math.random() * math.pi * 2
	local dirs = {}
	for i = 1, (p.slices or 4) do
		local a = a0 + (i - 1) * (math.pi * 2 / (p.slices or 4))
		table.insert(dirs, Vector3.new(math.cos(a), 0, math.sin(a)))
	end
	local done = {}
	for _, t in ipairs(CombatUtil.inRadius(spot, CombatUtil.blastEx(pr), (p.sliceRange or 15) + 1)) do
		local d = t.root.Position - spot
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > (p.blastRadius or 5) and math.abs(d.Y) < 7 and not done[t.model] then
			for _, sd in ipairs(dirs) do
				local along = fl:Dot(sd)
				local off = (fl - sd * along).Magnitude
				if along > 0 and along <= (p.sliceRange or 15) and off <= 2.2 then
					done[t.model] = true
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, sd, p.sliceKnock or 34, 0.35, pr.knocker) then
						hits += 1
						fxEvent:FireAllClients("hit", pr.def.id, t.root.Position, t.model, pr.ownerId, p.sliceKnock or 34)
					end
					break
				end
			end
		end
	end
	fxEvent:FireAllClients("melonSmash", spot, dirs, p.sliceRange or 15)
	return hits
end

-- Fishing Net: held up, it catches shots from the front; the catcher gets that item (one use)
local netTok = setmetatable({}, { __mode = "k" })
function ItemHandler.netUp(char, def)
	local tok = {}
	netTok[char] = tok
	char:SetAttribute("SOPNetUntil", os.clock() + (def.duration or 3.5))
	fxEvent:FireAllClients("netUp", char, def.duration or 3.5)
	task.delay(def.duration or 3.5, function()
		if netTok[char] == tok and char.Parent then char:SetAttribute("SOPNetUntil", nil) end
	end)
end
function ItemHandler.netCatch(pr, model, pos)
	if (model:GetAttribute("SOPNetUntil") or 0) <= os.clock() then return false end
	local def = pr.def
	if def.proj.path == "boomerang" then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, pr.t)
	local inc = Vector3.new(-vel.X, 0, -vel.Z)
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if inc.Magnitude < 0.1 or look.Magnitude < 0.1 or inc.Unit:Dot(look.Unit) < 0.2 then return false end
	fxEvent:FireAllClients("projEnd", pr.id, pos, Vector3.new(0, 1, 0), "reflect", model)
	local gotName
	local items = game:GetService("ServerStorage"):FindFirstChild("Items")
	local tpl = items and def.tool and items:FindFirstChild(def.tool)
	if tpl then
		local t = tpl:Clone()
		t:SetAttribute("Uses", 1)
		t:SetAttribute("UsedUp", nil)
		t.Parent = backpackFor(model, true) or model
		gotName = def.tool
	end
	fxEvent:FireAllClients("netCatch", model, pos, gotName)
	return true
end

-- Confetti Cannon: a cone of confetti blows everyone in front away; the kick throws you backward (and up)
function ItemHandler.confettiPop(char, root, def, look, aim, knocker, ownerId)
	local hits = 0
	local cosA = math.cos(math.rad(def.coneDeg or 40))
	for _, e in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 11) + 1.5)) do
		local to = e.root.Position - root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude <= (def.range or 11) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(look) >= cosA) then
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
			elseif push(e.root, fl.Magnitude > 0.3 and fl or look, def.knock or 42, def.lift or 0.45, knocker) then
				hits += 1
				fxEvent:FireAllClients("hit", def.id, e.root.Position, e.model, ownerId, def.knock or 42)
			end
		end
	end
	-- the kick: opposite to where you aimed (aiming down kicks you up more)
	for _, n in ipairs({ "SOPItemKnock", "SOPRecoil" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local back = -Vector3.new(aim.X, 0, aim.Z)
	back = back.Magnitude > 0.1 and back.Unit or -look
	local up = (def.recoilUp or 30) + math.max(0, -aim.Y) * 35
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPRecoil"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	local kick = (ownerId == 0) and 0.45 or 1 -- bots (beginners) get a gentler kick so they don't launch themselves off
	bv.Velocity = (back * (def.recoil or 52) * (1 - math.max(0, -aim.Y) * 0.5) + Vector3.new(0, up, 0)) * kick
	bv.Parent = root
	Debris:AddItem(bv, 0.22)
	fxEvent:FireAllClients("confetti", char, root.Position, look)
	return hits
end

-- Anchor: chained to a spot for a few seconds: knocked past the chain's length, you're stopped and hauled back
local anchors = {}
ItemHandler.anchors = anchors
function ItemHandler.anchorOn(char, root, def)
	local old = anchors[char]
	if old and old.model and old.model.Parent then old.model:Destroy() end
	local g = groundUnderAny(char, root.Position, 12)
	local spot = g and g.Position or (root.Position - Vector3.new(0, feetOf(char, root), 0))
	local m
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local items = game:GetService("ServerStorage"):FindFirstChild("Items")
	local tpl = items and items:FindFirstChild(def.tool)
	m = Instance.new("Model")
	m.Name = "SOPAnchor"
	if tpl then
		local h = tpl:FindFirstChild("Handle")
		for _, p in ipairs(tpl:GetChildren()) do
			if p:IsA("BasePart") and p ~= h then
				local c = p:Clone()
				for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
				c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
				c.Parent = m
			end
		end
	end
	-- the anchor hangs down from its grip ring (origin) about 1.8: stand it on the ground, scaled up a bit
	m.WorldPivot = CFrame.new()
	pcall(function() m:ScaleTo(1.5) end)
	m:PivotTo(CFrame.new(spot + Vector3.new(0, 1.82 * 1.5 - 0.3, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	m.Parent = placedFolder
	anchors[char] = { root = root, spot = spot, untilT = os.clock() + (def.duration or 6), L = def.chain or 7, model = m }
	char:SetAttribute("SOPAnchorUntil", os.clock() + (def.duration or 6))
	fxEvent:FireAllClients("anchorOn", char, m, spot, def.duration or 6)
end
local function anchorEnd(char)
	local a = anchors[char]
	anchors[char] = nil
	if a then
		if a.model and a.model.Parent then a.model:Destroy() end
		local pull = a.root and a.root:FindFirstChild("SOPAnchorPull")
		if pull then pull:Destroy() end
	end
	if char.Parent then char:SetAttribute("SOPAnchorUntil", nil) end
	fxEvent:FireAllClients("anchorEnd", char)
end
local anchorAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(anchors) == nil then return end
	anchorAcc += dt
	if anchorAcc < 0.05 then return end
	anchorAcc = 0
	local now = os.clock()
	for char, a in pairs(anchors) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and a.root.Parent and hum and hum.Health > 0) or now > a.untilT then anchorEnd(char) return end
			local d = a.root.Position - (a.spot + Vector3.new(0, 3, 0))
			local dist = d.Magnitude
			if dist > 45 then anchorEnd(char) return end -- teleported / rewound far away: the chain lets go
			local pull = a.root:FindFirstChild("SOPAnchorPull")
			if dist > a.L then
				local k = a.root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end -- the chain snaps tight: the knock ends here
				if not pull then
					pull = Instance.new("BodyVelocity")
					pull.Name = "SOPAnchorPull"
					pull.MaxForce = Vector3.new(1e5, 1e5, 1e5)
					pull.P = 4000
					pull.Parent = a.root
					fxEvent:FireAllClients("anchorTug", char)
				end
				pull.Velocity = -d.Unit * math.clamp(dist * 5, 18, 60)
			elseif pull and dist < a.L - 1.5 then
				pull:Destroy()
			end
		end)
		if not ok then anchors[char] = nil warn("[ItemHandler] anchor: " .. tostring(err)) end
	end
end)

-- ===== v141 Bounce Shroom: a ballistic launch that lands on the nearest other fighter, then a stomp =====
function ItemHandler.shroomBounce(e, t)
	local p = e.def.place
	local best, bd = nil, p.sight or 50
	for _, o in ipairs(CombatUtil.inRadius(t.root.Position, t.model, p.sight or 50)) do
		local dd = (o.root.Position - t.root.Position).Magnitude
		if dd < bd and dd > 4 then best, bd = o, dd end
	end
	local T = p.flight or 1.1
	local g = Workspace.Gravity
	local v
	if best then
		local to = best.root.Position - t.root.Position
		v = Vector3.new(to.X / T, (to.Y + 0.5 * g * T * T) / T, to.Z / T)
	else
		v = Vector3.new(0, 0.5 * g * T, 0) -- nobody around: straight up and back down
	end
	for _, n in ipairs({ "SOPItemKnock", "SOPShroom" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPShroom"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 1e4
	bv.Velocity = v
	bv.Parent = t.root
	Debris:AddItem(bv, 0.12)
	pcall(function() t.root.AssemblyLinearVelocity = v end)
	if e.knocker and t.model ~= e.owner then KnockTag:tag(t.model, e.knocker) end
	fxEvent:FireAllClients("shroom", e.pos, t.model, e.model)
	if best then
		local gen = ItemHandler.roundGen
		task.delay(T * 0.95, function()
			if ItemHandler.roundGen ~= gen or not (t.root.Parent and best.root.Parent) then return end
			local dd = best.root.Position - t.root.Position
			if dd.Magnitude <= (p.stompRadius or 5) then
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", best.root.Position, best.model)
				else
					local kn = Players:GetPlayerFromCharacter(t.model) or t.model
					if push(best.root, Vector3.new(dd.X, 0, dd.Z), p.stompKnock or 44, 0.45, kn) then
						fxEvent:FireAllClients("stomp", best.root.Position, best.model)
						fxEvent:FireAllClients("hit", e.def.id, best.root.Position, best.model, 0, p.stompKnock or 44)
					end
				end
			end
		end)
	end
end

-- ===== v139 batch O2 helpers =====
-- Bubble Tea: auto-spit boba pearls at the nearest enemy
local bobas = {}
ItemHandler.bobas = bobas
function ItemHandler.bobaOn(char, root, def, knocker, ownerId)
	local tok = {}
	bobas[char] = tok
	char:SetAttribute("SOPBobaUntil", os.clock() + (def.duration or 8))
	fxEvent:FireAllClients("boba", char, def.duration or 8)
	task.spawn(function()
		local t0 = os.clock()
		while bobas[char] == tok and os.clock() - t0 < (def.duration or 8) do
			task.wait(def.every or 0.8)
			local hum = char:FindFirstChildOfClass("Humanoid")
			local head = char:FindFirstChild("Head")
			if not (char.Parent and root.Parent and hum and hum.Health > 0 and head) then break end
			local best, bd = nil, def.sight or 42
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local dd = (t.root.Position - head.Position).Magnitude
				if dd < bd and (t.model:GetAttribute("SOPGhostUntil") or 0) <= os.clock() then best, bd = t, dd end
			end
			if best and ItemHandler._launch then
				local o = head.Position + Vector3.new(0, -0.3, 0)
				local spd = Ballistics.speedFor(def.proj, 1)
				local dir = Ballistics.solve(o, best.root.Position, spd, def.proj.gravity, false) or (best.root.Position - o).Unit
				ItemHandler._launch(def, char, knocker, ownerId, o, dir, 1, 0)
			end
		end
		if bobas[char] == tok then bobas[char] = nil if char.Parent then char:SetAttribute("SOPBobaUntil", nil) end end
	end)
end

-- Spray Can: everyone in the mist sneezes 3 times; each ACHOO jolts them backward
function ItemHandler.sprayOut(char, root, def, look, knocker, ownerId)
	local cosA = math.cos(math.rad(def.coneDeg or 32))
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 13) + 1)) do
		local to = t.root.Position - root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude <= (def.range or 13) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(look) >= cosA) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				KnockTag:tag(t.model, knocker)
				t.model:SetAttribute("SOPSneezeUntil", os.clock() + (def.sneezes or 3) * (def.sneezeEvery or 0.7) + 0.2)
				fxEvent:FireAllClients("sprayed", t.model)
				local gen = ItemHandler.roundGen
				task.spawn(function()
					for k = 1, def.sneezes or 3 do
						task.wait(def.sneezeEvery or 0.7)
						if not (t.root.Parent and t.hum and t.hum.Health > 0) or ItemHandler.roundGen ~= gen then break end
						local lk = t.root.CFrame.LookVector
						push(t.root, -Vector3.new(lk.X, 0, lk.Z), def.sneezeKnock or 26, def.sneezeLift or 0.3, knocker)
						fxEvent:FireAllClients("sneeze", t.model, k)
					end
					if t.model.Parent then t.model:SetAttribute("SOPSneezeUntil", nil) end
				end)
			end
		end
	end
	fxEvent:FireAllClients("spray", char, root.Position, look, def.range or 13)
	return n
end

-- Trumpet: a ring of sound rolls out in every direction; jump over it to dodge
function ItemHandler.trumpetWave(char, root, def, knocker, ownerId)
	local center = root.Position
	local floorY = center.Y
	local R, T = def.range or 30, def.waveTime or 1.5
	fxEvent:FireAllClients("wave", char, center, R, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local done = {}
		local t0 = os.clock()
		while os.clock() - t0 < T and ItemHandler.roundGen == gen do
			task.wait(0.05)
			local r = R * math.min(1, (os.clock() - t0) / T)
			for _, t in ipairs(CombatUtil.inRadius(center, char, R + 2)) do
				if not done[t.model] then
					local d = t.root.Position - center
					local fl = Vector3.new(d.X, 0, d.Z).Magnitude
					if math.abs(fl - r) <= 2.2 then
						done[t.model] = true
						if d.Y > (def.jumpClear or 2.6) then
							fxEvent:FireAllClients("waveDodge", t.model)
						elseif CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 36, def.lift or 0.4, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 36)
						end
					end
				end
			end
		end
	end)
end

-- Bomb Bag: a land mine where it lands (owner's placed item; the first enemy close sets it off)
function ItemHandler.mineAt(pr, spot)
	local pl = ItemHandler.placed
	if not pl then return end
	local def = pr.def
	local mine = {}
	for _, e in ipairs(pl) do if e.kind == "mine" and e.owner == pr.shooter and not e.dead then table.insert(mine, e) end end
	while #mine >= 2 do local old = table.remove(mine, 1) old.dead = true if old.model and old.model.Parent then old.model:Destroy() end end
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("BombBag")
	local m = tpl and tpl:Clone() or Instance.new("Model")
	m.Name = "SOPMine"
	for _, q in ipairs(m:GetDescendants()) do if q:IsA("BasePart") then q.Anchored = true q.CanCollide = false q.CanQuery = false q.CanTouch = false end end
	pcall(function() m:ScaleTo(1.6) end)
	m:PivotTo(CFrame.new(spot + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	m:SetAttribute("Owner", pr.ownerId)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	table.insert(pl, { kind = "mine", model = m, owner = pr.shooter, knocker = pr.knocker, ownerId = pr.ownerId, pos = spot, t0 = os.clock(),
		def = { id = def.id, place = def.proj, selfAffect = def.selfAffect, selfLeaveR = def.selfLeaveR } }) -- v200: Bomb Bag mines catch their owner too
	fxEvent:FireAllClients("mineSet", spot, m)
end

-- ===== v142 batch P1 helpers =====
-- Karma Bell: whoever knocked you last (10 s) gets a ghost bell slammed down on them, wherever they are
function ItemHandler.karmaBell(char, root, def, knocker, ownerId)
	local foeModel
	local rec = ItemHandler.lastBy[char]
	if rec and os.clock() - rec.t <= (def.karmaWindow or 10) and rec.kc and rec.kc.Parent and rec.kc ~= char then foeModel = rec.kc end
	if not foeModel then
		local pl = KnockTag:getLast(char, KnockTag.LEGACY_WINDOW or 6) -- v229: kill credit lost its time limit; the bell keeps its old 6 s
		if pl and pl.Character and pl.Character ~= char then foeModel = pl.Character end
	end
	local foe
	if foeModel then
		for _, t in ipairs(CombatUtil.getTargets(char)) do if t.model == foeModel then foe = t break end end
	end
	local karma = foe ~= nil
	if not foe then foe = CombatUtil.nearest(root.Position, char, def.fallbackRange or 35) end
	fxEvent:FireAllClients("bellRing", char, root.Position, foe and foe.model or nil, karma)
	if not foe then return 0 end
	local kn = karma and (def.karmaKnock or 56) or (def.fallbackKnock or 28)
	local lf = karma and (def.karmaLift or 0.55) or 0.35
	local gen = ItemHandler.roundGen
	task.delay(0.4, function()
		if ItemHandler.roundGen ~= gen or not (foe.root.Parent and foe.hum.Health > 0) then return end
		if CombatUtil.isProtected(foe.model) then fxEvent:FireAllClients("block", foe.root.Position, foe.model) return end
		local away = foe.root.Position - (root.Parent and root.Position or foe.root.Position)
		away = Vector3.new(away.X, 0, away.Z)
		if away.Magnitude < 0.5 then local lk = foe.root.CFrame.LookVector away = -Vector3.new(lk.X, 0, lk.Z) end
		if push(foe.root, away, kn, lf, knocker) then
			fxEvent:FireAllClients("karmaHit", foe.model, foe.root.Position, karma)
			fxEvent:FireAllClients("hit", def.id, foe.root.Position, foe.model, ownerId, kn)
			stats.hits += 1
		end
	end)
	return 1
end

-- Pizza Slice: a cheese string links the victim to the nearest other person; yanked together, BONK
function ItemHandler.cheeseLink(pr, model, root, vel, power)
	local p = pr.def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	local pos = root.Position
	local best, bd = nil, p.linkRange or 30
	for _, t in ipairs(CombatUtil.inRadius(pos, pr.shooter, p.linkRange or 30)) do
		if t.model ~= model and not CombatUtil.isProtected(t.model) then
			local d = (t.root.Position - pos).Magnitude
			if d < bd then best, bd = t, d end
		end
	end
	if not best or not hum or CombatUtil.isProtected(model) then
		push(root, vel, p.knockMax or 28, p.lift or 0.3, pr.knocker)
		fxEvent:FireAllClients("cheeseSplat", model, pos)
		return false
	end
	local a = { model = model, root = root, hum = hum }
	local b = best
	fxEvent:FireAllClients("cheeseLink", a.model, b.model, p.pullTime or 0.8)
	local bvs = {}
	for _, t in ipairs({ a, b }) do
		local o = t.root:FindFirstChild("SOPCheese") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPCheese"
		bv.MaxForce = Vector3.new(4e4, 0, 4e4)
		bv.P = 3000
		bv.Velocity = Vector3.zero
		bv.Parent = t.root
		Debris:AddItem(bv, (p.pullTime or 0.8) + 0.2)
		bvs[t] = bv
		t.model:SetAttribute("LastItemHit", os.clock())
	end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (p.pullTime or 0.8) and ItemHandler.roundGen == gen do
			if not (a.root.Parent and b.root.Parent and bvs[a].Parent and bvs[b].Parent) then break end
			local d = b.root.Position - a.root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude < 3.2 then break end
			local u = fl.Unit * (p.pullSpeed or 34)
			bvs[a].Velocity = u
			bvs[b].Velocity = -u
			task.wait(0.05)
		end
		local pulled = bvs[a].Parent ~= nil and bvs[b].Parent ~= nil
		for _, bv in pairs(bvs) do if bv.Parent then bv:Destroy() end end
		if ItemHandler.roundGen ~= gen or not pulled then return end
		if not (a.root.Parent and b.root.Parent and a.hum.Health > 0 and b.hum.Health > 0) then return end
		local d = b.root.Position - a.root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude < 0.2 then fl = Vector3.new(1, 0, 0) end
		local mid = (a.root.Position + b.root.Position) / 2
		push(a.root, -fl, p.bonk or 46, p.bonkLift or 0.5, pr.knocker)
		push(b.root, fl, p.bonk or 46, p.bonkLift or 0.5, pr.knocker)
		fxEvent:FireAllClients("cheeseBonk", mid, a.model, b.model)
		fxEvent:FireAllClients("hit", pr.def.id, b.root.Position, b.model, pr.ownerId, p.bonk or 46)
		stats.hits += 1
	end)
	return true
end

-- Water Gun: a 3 s stream that follows the way you face; the longer it stays on someone, the harder it pushes
function ItemHandler.hoseOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 3
	fxEvent:FireAllClients("hose", char, dur, def.range or 28)
	local press, lastWet, lastBlock = {}, {}, {}
	task.spawn(function()
		local t0 = os.clock()
		local first = true
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local dir = look
			if not first then
				local lk = root.CFrame.LookVector
				dir = Vector3.new(lk.X, 0, lk.Z)
				dir = dir.Magnitude > 0.1 and dir.Unit or look
			end
			first = false
			local origin = root.Position
			local best, bAlong = nil, (def.range or 28)
			for _, t in ipairs(CombatUtil.inRadius(origin, char, (def.range or 28) + 2)) do
				local to = t.root.Position - origin
				local along = to:Dot(dir)
				if along > 0 and along <= (def.range or 28) and math.abs(to.Y) < 6 then
					local perp = to - dir * along
					perp = Vector3.new(perp.X, 0, perp.Z)
					if perp.Magnitude <= (def.beam or 2.2) + along * 0.04 and along < bAlong then best, bAlong = t, along end
				end
			end
			if best then
				local now = os.clock()
				if CombatUtil.isProtected(best.model) then
					if now - (lastBlock[best.model] or 0) > 0.6 then lastBlock[best.model] = now fxEvent:FireAllClients("block", best.root.Position, best.model) end
				else
					press[best.model] = (press[best.model] or 0) + 1
					local kn = math.min((def.knockStart or 6) + (def.knockStep or 3.5) * (press[best.model] - 1), def.knockMax or 32)
					push(best.root, dir, kn, def.lift or 0.06, knocker)
					if now - (lastWet[best.model] or 0) > 1 then
						lastWet[best.model] = now
						best.model:SetAttribute("SOPWetUntil", now + (def.wetTime or 4))
						CombatUtil.setMod(best.hum, "item_wet", { mult = def.wetSpeed or 0.85 }, def.wetTime or 4)
						fxEvent:FireAllClients("wet", best.model, def.wetTime or 4)
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, kn)
					end
					stats.hits += 1
				end
			end
			task.wait(def.tick or 0.15)
		end
	end)
	return 1
end

-- Feather Duster: every swing sweeps the same way for everyone (alternating left / right)
ItemHandler.sweepSide = setmetatable({}, { __mode = "k" })
function ItemHandler.sweepDir(char, root, look)
	local side = -(ItemHandler.sweepSide[char] or -1)
	ItemHandler.sweepSide[char] = side
	local right = Vector3.new(-look.Z, 0, look.X)
	local d = right * side * 0.85 + look * 0.4
	fxEvent:FireAllClients("sweep", char, root.Position, look, side)
	return d.Magnitude > 0.1 and d.Unit or look
end

-- Treasure Chest (mimic): CHOMP, hold them in its jaws, then spit them out the way the chest faces
function ItemHandler.mimicChomp(e, t)
	local p = e.def.place
	local hold = p.hold or 1.4
	local gen = ItemHandler.roundGen
	local fwd = e.model:GetPivot().LookVector
	fwd = Vector3.new(fwd.X, 0, fwd.Z)
	if fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 0, -1) end
	fxEvent:FireAllClients("chomp", e.pos, t.model, e.model, hold)
	CombatUtil.setMod(t.hum, "item_mimic", { freeze = true, noJump = true }, hold)
	local o = t.root:FindFirstChild("SOPMimic") if o then o:Destroy() end
	local bp = Instance.new("BodyPosition")
	bp.Name = "SOPMimic"
	bp.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bp.P = 2e4
	bp.D = 900
	bp.Position = e.pos + Vector3.new(0, 2.2, 0)
	bp.Parent = t.root
	Debris:AddItem(bp, hold)
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	task.delay(hold, function()
		if bp.Parent then bp:Destroy() end
		e.done = true
		if ItemHandler.roundGen ~= gen or not (t.root.Parent and t.hum.Health > 0) then return end
		CombatUtil.clearMod(t.hum, "item_mimic")
		push(t.root, fwd, p.spit or 64, p.spitLift or 0.7, e.knocker)
		fxEvent:FireAllClients("spit", e.pos, t.model, e.model)
		fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.spit or 64)
	end)
end
-- ===== v143 batch P2 helpers =====
-- Snowman: the longer you stand in its cold, the slower you get; 2.5 s and you freeze solid
function ItemHandler.frostStep(e, now)
	local p = e.def.place
	if now - (e.lastT or e.t0) < 0.2 then return end
	local dt = math.min(0.4, now - (e.lastT or e.t0))
	e.lastT = now
	e.chill = e.chill or {}
	e.immune = e.immune or {}
	local R, F = p.radius or 12, p.freezeAt or 2.5
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local inside = Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 9
		local c = e.chill[t.model] or 0
		if inside and now >= (e.immune[t.model] or 0) and not CombatUtil.isProtected(t.model) then
			if c == 0 then fxEvent:FireAllClients("frosty", t.model) end
			c += dt
			if c >= F then
				c = 0
				e.immune[t.model] = now + (p.freezeTime or 1.6) + 2
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				CombatUtil.clearMod(t.hum, "item_frost")
				freezeOn(t.model, { duration = p.freezeTime or 1.6, shatter = p.shatter or 1.5 })
				fxEvent:FireAllClients("frostFreeze", t.model, t.root.Position)
				stats.hits += 1
			else
				CombatUtil.setMod(t.hum, "item_frost", { mult = math.max(0.3, 1 - (c / F) * 0.7) }, 0.35)
			end
		else
			c = math.max(0, c - dt * 1.5)
		end
		e.chill[t.model] = c
	end
end

-- Frisbee: a hit sends it right back to you (the throw isn't used up)
function ItemHandler.frisbeeReturn(pr, pos)
	local def = pr.def
	local shooter = pr.shooter
	if not (shooter and shooter.Parent) then return end
	local sr = shooter:FindFirstChild("HumanoidRootPart")
	fxEvent:FireAllClients("frisbeeBack", pos, shooter)
	local gen = ItemHandler.roundGen
	task.delay(0.45, function()
		if ItemHandler.roundGen ~= gen or not shooter.Parent then return end
		local hum = shooter:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local bp = backpackFor(shooter, true)
		local tool
		for _, where in ipairs({ shooter, bp }) do
			if where then
				for _, c in ipairs(where:GetChildren()) do
					if c:IsA("Tool") and c.Name == def.tool and not c:GetAttribute("UsedUp") then tool = c break end
				end
			end
			if tool then break end
		end
		if tool then
			tool:SetAttribute("Uses", math.min((tool:GetAttribute("Uses") or 0) + 1, def.uses or 2))
		else
			local items = game:GetService("ServerStorage"):FindFirstChild("Items")
			local tpl = items and items:FindFirstChild(def.tool)
			if tpl then
				local t = tpl:Clone()
				t:SetAttribute("Uses", 1)
				t:SetAttribute("UsedUp", nil)
				t.Parent = bp or shooter
			end
		end
		fxEvent:FireAllClients("frisbeeCaught", shooter)
	end)
end

-- Slime: rides their head and makes them hop around at random
local slimeTok = setmetatable({}, { __mode = "k" })
function ItemHandler.slimeOn(model, root, def, knocker)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	slimeTok[model] = tok
	local dur = p.slimeTime or 4
	model:SetAttribute("SOPSlimeUntil", os.clock() + dur)
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("slimed", model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and slimeTok[model] == tok and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			task.wait(p.hopEvery or 0.6)
			if slimeTok[model] ~= tok or not root.Parent or (model:GetAttribute("SOPSlimeUntil") or 0) <= os.clock() then break end
			if not root:FindFirstChild("SOPItemKnock") then
				local a = math.random() * math.pi * 2
				local o = root:FindFirstChild("SOPSlimeHop") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPSlimeHop"
				bv.MaxForce = Vector3.new(2.5e4, 6e4, 2.5e4)
				bv.P = 4000
				bv.Velocity = Vector3.new(math.cos(a) * (p.hopSide or 10), p.hopUp or 30, math.sin(a) * (p.hopSide or 10))
				bv.Parent = root
				Debris:AddItem(bv, 0.16)
				if knocker then KnockTag:tag(model, knocker) end
				fxEvent:FireAllClients("slimeHop", model)
			end
		end
		if slimeTok[model] == tok and model.Parent then
			model:SetAttribute("SOPSlimeUntil", nil)
			fxEvent:FireAllClients("unslimed", model)
		end
	end)
end

-- Rain Cloud: chases the nearest enemy (slower than walking), rains on whoever's under it
function ItemHandler.rainStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	local cf = e.model:GetPivot()
	e.cpos = e.cpos or (e.pos + Vector3.new(0, p.height or 6, 0))
	local cpos = e.cpos
	local best, bd = nil, p.sight or 60
	for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
		local d = t.root.Position - cpos
		local fd = Vector3.new(d.X, 0, d.Z).Magnitude
		if fd < bd then best, bd = t, fd end
	end
	local goal = cpos
	if best then
		local tp = best.root.Position
		local fl = Vector3.new(tp.X - cpos.X, 0, tp.Z - cpos.Z)
		local step = math.min(fl.Magnitude, (p.speed or 11) * dt)
		local ny = cpos.Y + math.clamp(tp.Y + (p.height or 6) - 1 - cpos.Y, -8 * dt, 8 * dt)
		goal = Vector3.new(cpos.X, ny, cpos.Z) + (fl.Magnitude > 0.05 and fl.Unit * step or Vector3.zero)
		e.cpos = goal
		e.model:PivotTo(cf.Rotation + goal)
	end
	e.pos = Vector3.new(goal.X, goal.Y - (p.height or 6), goal.Z)
	e.wetT = e.wetT or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - goal
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 3.6) and d.Y < 0 and d.Y > -14 and not CombatUtil.isProtected(t.model) then
			CombatUtil.setMod(t.hum, "item_rain", { mult = p.slow or 0.65, noJump = true }, 0.3)
			if now - (e.wetT[t.model] or 0) > 1 then
				e.wetT[t.model] = now
				t.model:SetAttribute("SOPWetUntil", now + 3)
				fxEvent:FireAllClients("wet", t.model, 3)
				fxEvent:FireAllClients("rained", t.model)
			end
		end
	end
end
function ItemHandler.rainZap(e)
	local p = e.def.place
	local cpos = e.cpos or e.model:GetPivot().Position
	fxEvent:FireAllClients("rainZap", cpos, p.radius or 3.6)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - cpos
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (p.radius or 3.6) + 0.8 and d.Y < 0 and d.Y > -14 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = fl.Magnitude > 0.3 and fl or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
				if push(t.root, dir, p.zapKnock or 48, p.zapLift or 0.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.zapKnock or 48)
					stats.hits += 1
				end
			end
		end
	end
end

-- Cupcake: sticky frosting: anyone you bump into is stuck to you and dragged along, then flung off
function ItemHandler.frostingOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 5
	char:SetAttribute("SOPFrostingUntil", os.clock() + dur)
	fxEvent:FireAllClients("frosting", char, dur)
	local stuck = {}
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local n = 0
			for _, s in pairs(stuck) do if s.bp.Parent then n += 1 end end
			if n < (def.maxStuck or 3) then
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.grabRadius or 3.6)) do
					if not stuck[t.model] and not CombatUtil.isProtected(t.model) and n < (def.maxStuck or 3) then
						local off = t.root.Position - root.Position
						off = Vector3.new(off.X, 0, off.Z)
						off = (off.Magnitude > 0.3 and off.Unit or Vector3.new(1, 0, 0)) * 2.6
						local bp = Instance.new("BodyPosition")
						bp.Name = "SOPFrosting"
						bp.MaxForce = Vector3.new(6e4, 6e4, 6e4)
						bp.P = 1.5e4
						bp.D = 700
						bp.Position = root.Position + off
						bp.Parent = t.root
						stuck[t.model] = { t = t, bp = bp, off = off }
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", os.clock())
						fxEvent:FireAllClients("stuck", t.model, char)
						n += 1
					end
				end
			end
			for _, s in pairs(stuck) do
				if s.bp.Parent then s.bp.Position = root.Position + s.off end
			end
			task.wait(0.05)
		end
		char:SetAttribute("SOPFrostingUntil", nil)
		fxEvent:FireAllClients("unfrosting", char)
		for _, s in pairs(stuck) do
			local held = s.bp.Parent ~= nil
			if held then s.bp:Destroy() end
			if held and ItemHandler.roundGen == gen and s.t.root.Parent and s.t.hum.Health > 0 then
				local dir = s.t.root.Position - (root.Parent and root.Position or s.t.root.Position)
				dir = Vector3.new(dir.X, 0, dir.Z)
				if dir.Magnitude < 0.3 then dir = s.off end
				if push(s.t.root, dir, def.fling or 44, def.flingLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, s.t.root.Position, s.t.model, ownerId, def.fling or 44)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- ===== v144 batch Q1 helpers =====
ItemHandler.FLY_ITEMS = { TeleportPearl = true, Feather = true, GrapplingHook = true, PortalPads = true, BalloonBunch = true, PogoStick = true,
	RocketBoots = true, MagicCarpet = true, Kite = true, Jetpack = true, Umbrella = true, SpringShoes = true, ParachutePack = true, JumpPad = true }

-- Hair Dryer: the first person in the stream is lifted off their feet and floated along while it stays on them
function ItemHandler.dryerOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 2.5
	fxEvent:FireAllClients("dryer", char, dur, def.range or 18)
	local held = {} -- model -> { bv, y0, last }
	task.spawn(function()
		local t0 = os.clock()
		local first = true
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local dir = look
			if not first then
				local lk = root.CFrame.LookVector
				dir = Vector3.new(lk.X, 0, lk.Z)
				dir = dir.Magnitude > 0.1 and dir.Unit or look
			end
			first = false
			local origin = root.Position
			local best, bAlong = nil, (def.range or 18)
			for _, t in ipairs(CombatUtil.inRadius(origin, char, (def.range or 18) + 8)) do
				local to = t.root.Position - origin
				local along = to:Dot(dir)
				if along > 0 and along <= (def.range or 18) and to.Y > -6 and to.Y < 10 then
					local perp = to - dir * along
					perp = Vector3.new(perp.X, 0, perp.Z)
					if perp.Magnitude <= (def.beam or 2.6) + along * 0.05 and along < bAlong then best, bAlong = t, along end
				end
			end
			local now = os.clock()
			if best and not CombatUtil.isProtected(best.model) then
				local hd = held[best.model]
				if not hd or not hd.bv.Parent then
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPDryer"
					bv.MaxForce = Vector3.new(1.6e4, 4.5e4, 1.6e4)
					bv.P = 3000
					bv.Velocity = Vector3.zero
					bv.Parent = best.root
					hd = { bv = bv, y0 = best.root.Position.Y, t = best }
					held[best.model] = hd
					if knocker then KnockTag:tag(best.model, knocker) end
					best.model:SetAttribute("LastItemHit", now)
					fxEvent:FireAllClients("dried", best.model)
					stats.hits += 1
				end
				hd.last = now
				local vy = math.clamp((hd.y0 + (def.hover or 6) - best.root.Position.Y) * 3, -4, 16)
				hd.bv.Velocity = dir * (def.drift or 9) + Vector3.new(0, vy, 0)
			end
			for m, hd in pairs(held) do -- out of the stream for a moment: they drop
				if hd.bv.Parent and now - (hd.last or 0) > 0.25 then hd.bv:Destroy() end
			end
			task.wait(def.tick or 0.1)
		end
		for _, hd in pairs(held) do if hd.bv.Parent then hd.bv:Destroy() end end
	end)
	return 1
end

-- Kettlebell: ball and chain: slow, no jumping, and too heavy to fly for 5 s
local chainTok = setmetatable({}, { __mode = "k" })
function ItemHandler.chainOn(model, def)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local dur = p.chainTime or 5
	local tok = {}
	chainTok[model] = tok
	model:SetAttribute("SOPChainUntil", os.clock() + dur)
	model:SetAttribute("LastItemHit", os.clock())
	CombatUtil.setMod(hum, "item_chain", { mult = p.chainSlow or 0.5, noJump = true }, dur)
	fxEvent:FireAllClients("chained", model, dur)
	task.delay(dur, function()
		if chainTok[model] == tok and model.Parent then
			model:SetAttribute("SOPChainUntil", nil)
			fxEvent:FireAllClients("unchained", model)
		end
	end)
end

-- Roller Skates: fast for 8 s; skate into someone and they're rammed (harder the faster you go)
function ItemHandler.skateOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPSkateUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_skate", { mult = def.speedMult or 1.55 }, dur)
	fxEvent:FireAllClients("skate", char, dur)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			task.wait(0.08)
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			if fv.Magnitude >= (def.ramMin or 18) then
				local dir = fv.Unit
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, 4.5)) do
					local to = t.root.Position - root.Position
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= 3.6 and math.abs(to.Y) < 4 and (fl.Magnitude < 0.5 or fl.Unit:Dot(dir) > 0.2) and os.clock() >= (cd[t.model] or 0) then
						cd[t.model] = os.clock() + 0.8
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local kn = math.min(fv.Magnitude * (def.ramMul or 1.7), def.ramMax or 52)
							if push(t.root, dir + fl.Unit * 0.3, kn, 0.4, knocker) then
								fxEvent:FireAllClients("ram", t.model, t.root.Position)
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
								stats.hits += 1
							end
						end
					end
				end
			end
		end
		if char.Parent then char:SetAttribute("SOPSkateUntil", nil) end
		fxEvent:FireAllClients("unskate", char)
	end)
	return 1
end

-- Fly Swatter: anyone airborne is spiked straight down; on the ground they're squashed flat for a moment
function ItemHandler.swat(e, pdir, def, knocker)
	local sw = def.swat or {}
	local airborne = groundUnderAny(e.model, e.root.Position, 4.2) == nil -- nothing under their feet = in the air
	if airborne then
		for _, n in ipairs({ "SOPItemKnock", "SOPJet", "SOPBalloon", "SOPKite", "SOPCarpet", "SOPPogoUp", "SOPRocketUp", "SOPUmbrella", "SOPDryer", "SOPChute", "SOPPadUp", "SOPTrampUp" }) do
			local o = e.root:FindFirstChild(n) if o then o:Destroy() end
		end
		if knocker then KnockTag:tag(e.model, knocker) end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPSpike"
		bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
		bv.P = 5000
		bv.Velocity = pdir.Unit * (sw.spikeFwd or 26) + Vector3.new(0, -(sw.spikeDown or 75), 0)
		bv.Parent = e.root
		Debris:AddItem(bv, 0.35)
		e.model:SetAttribute("LastItemHit", os.clock())
		fxEvent:FireAllClients("spiked", e.model, e.root.Position)
	else
		push(e.root, pdir, def.knock or 14, 0, knocker)
		CombatUtil.setMod(e.hum, "item_squash", { freeze = true, noJump = true }, sw.squash or 1.0)
		fxEvent:FireAllClients("squashed", e.model, sw.squash or 1.0)
	end
end

-- Birthday Cake: 5 candle flames orbit you for 7 s; touch one and you're burned away
function ItemHandler.cakeOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 7
	local N = def.flames or 5
	char:SetAttribute("SOPCakeUntil", os.clock() + dur)
	fxEvent:FireAllClients("cake", char, dur, N, def.orbit or 4.2, def.spin or 3.2)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then break end
			local ang0 = (os.clock() - t0) * (def.spin or 3.2)
			local c = root.Position
			for _, t in ipairs(CombatUtil.inRadius(c, char, (def.orbit or 4.2) + (def.hitR or 1.8) + 2)) do
				if os.clock() >= (cd[t.model] or 0) then
					for k = 0, N - 1 do
						local a = ang0 + k * (2 * math.pi / N)
						local fp = c + Vector3.new(math.cos(a) * (def.orbit or 4.2), 0, math.sin(a) * (def.orbit or 4.2))
						local d = t.root.Position - fp
						if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.hitR or 1.8) and math.abs(d.Y) < 4 then
							cd[t.model] = os.clock() + 0.7
							if CombatUtil.isProtected(t.model) then
								fxEvent:FireAllClients("block", t.root.Position, t.model)
							else
								local away = t.root.Position - c
								away = Vector3.new(away.X, 0, away.Z)
								if push(t.root, away.Magnitude > 0.2 and away or Vector3.new(1, 0, 0), def.knock or 34, def.lift or 0.4, knocker) then
									fxEvent:FireAllClients("burn", t.model, t.root.Position)
									fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
									stats.hits += 1
								end
							end
							break
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPCakeUntil", nil) end
		fxEvent:FireAllClients("uncake", char)
	end)
	return 1
end
-- ===== v145 batch Q2 helpers =====
-- Crystal Ball: the first knock on you is dodged: you blink sideways onto solid ground
function ItemHandler.foresightDodge(model, dir, knocker)
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	if kc == model then return false end -- your own recoil isn't a hit
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	model:SetAttribute("SOPForesightUntil", nil)
	local fl = Vector3.new(dir.X, 0, dir.Z)
	if fl.Magnitude < 0.1 then fl = Vector3.new(1, 0, 0) end
	fl = fl.Unit
	local side = Vector3.new(-fl.Z, 0, fl.X)
	local B = 5
	local pick
	for _, cand in ipairs({ side, -side, -fl }) do
		local to = root.Position + cand * B
		if groundUnderAny(model, to + Vector3.new(0, 2, 0), 14) then pick = to break end
	end
	local from = root.Position
	if pick then
		root.CFrame = CFrame.new(pick) * root.CFrame.Rotation
		pcall(function() root.AssemblyLinearVelocity = Vector3.zero end)
	end
	local o = root:FindFirstChild("SOPItemKnock") if o then o:Destroy() end
	fxEvent:FireAllClients("foresee", model, from, pick or from)
	return true
end

-- Pillow: drowsy, then asleep on the floor; a hit wakes them up flying
local sleepTok = setmetatable({}, { __mode = "k" })
function ItemHandler.drowsyOn(e, sp, knocker)
	if (e.model:GetAttribute("SOPSleepUntil") or 0) > os.clock() or (e.model:GetAttribute("SOPDrowsyUntil") or 0) > os.clock() then return end
	local tok = {}
	sleepTok[e.model] = tok
	e.model:SetAttribute("SOPDrowsyUntil", os.clock() + (sp.delay or 1.2))
	fxEvent:FireAllClients("drowsy", e.model, sp.delay or 1.2)
	CombatUtil.setMod(e.hum, "item_drowsy", { mult = 0.7 }, sp.delay or 1.2)
	local gen = ItemHandler.roundGen
	task.delay(sp.delay or 1.2, function()
		if sleepTok[e.model] ~= tok or ItemHandler.roundGen ~= gen or not (e.root.Parent and e.hum.Health > 0) then return end
		e.model:SetAttribute("SOPDrowsyUntil", nil)
		if CombatUtil.isProtected(e.model) then return end
		local dur = sp.time or 2
		e.model:SetAttribute("SOPSleepUntil", os.clock() + dur)
		e.model:SetAttribute("SOPWake", sp.wake or 1.5)
		if knocker then KnockTag:tag(e.model, knocker) end
		CombatUtil.setMod(e.hum, "item_sleep", { freeze = true, noJump = true, platformStand = true }, dur)
		fxEvent:FireAllClients("asleep", e.model, dur)
		task.delay(dur, function()
			if sleepTok[e.model] == tok and e.model.Parent and (e.model:GetAttribute("SOPSleepUntil") or 0) > 0 then
				e.model:SetAttribute("SOPSleepUntil", nil)
				fxEvent:FireAllClients("awake", e.model)
			end
		end)
	end)
end
function ItemHandler.wakeUp(model)
	local m = math.clamp(model:GetAttribute("SOPWake") or 1.5, 1, 2)
	model:SetAttribute("SOPSleepUntil", nil)
	sleepTok[model] = nil
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.clearMod(hum, "item_sleep") end
	fxEvent:FireAllClients("awake", model, true)
	return m
end

-- Alarm Clock: clings on for 6 s; every item they use sets it off and jolts them
function ItemHandler.alarmOn(model, def, knocker)
	local p = def.proj
	model:SetAttribute("SOPAlarmUntil", os.clock() + (p.alarmTime or 6))
	ItemHandler.alarmBy = ItemHandler.alarmBy or setmetatable({}, { __mode = "k" })
	ItemHandler.alarmBy[model] = { knocker = knocker, def = def, last = 0 }
	fxEvent:FireAllClients("alarmOn", model, p.alarmTime or 6)
end
function ItemHandler.alarmJolt(char)
	local rec = ItemHandler.alarmBy and ItemHandler.alarmBy[char]
	local root = char:FindFirstChild("HumanoidRootPart")
	if not rec or not root or os.clock() - rec.last < 0.6 then return end
	rec.last = os.clock()
	local p = rec.def.proj
	task.defer(function()
		if not root.Parent then return end
		local lk = root.CFrame.LookVector
		local a = math.random() * math.pi * 2
		local dir = -Vector3.new(lk.X, 0, lk.Z) * 0.6 + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.6
		push(root, dir, p.joltKnock or 34, p.joltLift or 0.45, rec.knocker)
		fxEvent:FireAllClients("alarmRing", char, root.Position)
		stats.hits += 1
	end)
end

-- Spinning Top: everyone near is swept round it in a whirlpool, then flung off
function ItemHandler.topStep(e, now)
	local p = e.def.place
	e.swept = e.swept or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local inside = fl.Magnitude <= (p.radius or 10) and d.Y > -3 and d.Y < 8
		local sw = e.swept[t.model]
		if inside and not CombatUtil.isProtected(t.model) then
			if not sw or not sw.bv.Parent then
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPWhirl"
				bv.MaxForce = Vector3.new(3e4, 0, 3e4)
				bv.P = 3000
				bv.Velocity = Vector3.zero
				bv.Parent = t.root
				sw = { bv = bv, t = t }
				e.swept[t.model] = sw
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				fxEvent:FireAllClients("whirled", t.model)
			end
			local u = fl.Magnitude > 0.3 and fl.Unit or Vector3.new(1, 0, 0)
			local tang = Vector3.new(-u.Z, 0, u.X)
			sw.bv.Velocity = tang * (p.swirl or 20) + u * math.clamp(((p.orbit or 5) - fl.Magnitude) * 3, -14, 10)
		elseif sw and sw.bv.Parent and fl.Magnitude > (p.radius or 10) + 3 then
			sw.bv:Destroy()
		end
	end
end
function ItemHandler.topFling(e)
	local p = e.def.place
	fxEvent:FireAllClients("topFling", e.pos, p.radius or 10)
	for m, sw in pairs(e.swept or {}) do
		local held = sw.bv.Parent ~= nil
		if held then sw.bv:Destroy() end
		local t = sw.t
		if held and t.root.Parent and t.hum.Health > 0 then
			local d = t.root.Position - e.pos
			local u = Vector3.new(d.X, 0, d.Z)
			u = u.Magnitude > 0.3 and u.Unit or Vector3.new(1, 0, 0)
			local tang = Vector3.new(-u.Z, 0, u.X)
			if push(t.root, u * 0.7 + tang * 0.7, p.fling or 52, p.flingLift or 0.45, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.fling or 52)
				stats.hits += 1
			end
		end
	end
end
-- ===== v147 batch R1 helpers =====
-- Cymbals: CRASH, everyone near staggers back and is rattled (slow recharge, see startCooldown)
function ItemHandler.cymbalCrash(char, root, def, knocker, ownerId)
	local n = 0
	fxEvent:FireAllClients("crash", char, root.Position, def.range or 10)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 10) + 1)) do
		local d = t.root.Position - root.Position
		if math.abs(d.Y) < 7 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local fl = Vector3.new(d.X, 0, d.Z)
				push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.knock or 24, def.lift or 0.3, knocker)
				t.model:SetAttribute("SOPRattledUntil", os.clock() + (def.rattleTime or 6))
				fxEvent:FireAllClients("rattled", t.model, def.rattleTime or 6)
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
				n += 1
				stats.hits += 1
			end
		end
	end
	return n
end

-- Magic Wand: hexed for 5 s: every hit they land backfires (see push())
ItemHandler.hexBy = setmetatable({}, { __mode = "k" })
function ItemHandler.hexOn(model, def, knocker, caster)
	model:SetAttribute("SOPHexUntil", os.clock() + (def.duration or 5))
	ItemHandler.hexBy[model] = knocker
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("hexed", model, def.duration or 5, caster)
	stats.hits += 1
end

-- Hypno Pop: everyone looking at you copies your steps for 3 s
function ItemHandler.hypnoSpin(char, root, def, knocker)
	local list = {}
	fxEvent:FireAllClients("hypno", char, root.Position)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 25)) do
		local to = root.Position - t.root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		local lk = t.root.CFrame.LookVector
		lk = Vector3.new(lk.X, 0, lk.Z)
		if fl.Magnitude > 0.5 and lk.Magnitude > 0.1 and lk.Unit:Dot(fl.Unit) >= (def.lookDot or 0.5) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local o = t.root:FindFirstChild("SOPHypno") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPHypno"
				bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
				bv.P = 3000
				bv.Velocity = Vector3.zero
				bv.Parent = t.root
				Debris:AddItem(bv, def.duration or 3)
				if knocker then KnockTag:tag(t.model, knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				t.model:SetAttribute("SOPHypnoUntil", os.clock() + (def.duration or 3))
				CombatUtil.setMod(t.hum, "item_hypno", { noJump = true }, def.duration or 3)
				table.insert(list, { t = t, bv = bv })
				fxEvent:FireAllClients("hypnotized", t.model, def.duration or 3)
				stats.hits += 1
			end
		end
	end
	if #list == 0 then return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 3) and root.Parent and ItemHandler.roundGen == gen do
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			for _, h in ipairs(list) do if h.bv.Parent then h.bv.Velocity = fv end end
			task.wait(0.05)
		end
		for _, h in ipairs(list) do
			if h.bv.Parent then h.bv:Destroy() end
			if h.t.model.Parent then h.t.model:SetAttribute("SOPHypnoUntil", nil) end
		end
	end)
	return #list
end

-- Piggy Bank: saved-up power, +18% per second since your last swing (x2.5 max)
ItemHandler.piggyLast = setmetatable({}, { __mode = "k" })
function ItemHandler.piggyMul(char, def)
	local sv = def.saveup or {}
	local last = ItemHandler.piggyLast[char] or (os.clock() - 3)
	return math.clamp(1 + (os.clock() - last) * (sv.per or 0.18), 1, sv.max or 2.5)
end

-- Chess Knight: hop in an L (2 forward, 1 to the side toward the nearest enemy), land with a stomp
function ItemHandler.knightHop(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local side = 1
	local foe = CombatUtil.nearest(root.Position, char, 40)
	if foe then
		local to = foe.root.Position - root.Position
		side = (to:Dot(right) >= 0) and 1 or -1
	end
	local start = root.Position
	local goal = start + fwd * (def.fwd or 9) + right * side * (def.side or 4.5)
	local T = def.hopTime or 0.55
	for _, n in ipairs({ "SOPItemKnock", "SOPKnight" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPKnight"
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.P = 6000
	bv.Velocity = Vector3.zero
	bv.Parent = root
	Debris:AddItem(bv, T + 0.1)
	fxEvent:FireAllClients("knightHop", char, start, goal, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local H = def.hopHeight or 5
		while bv.Parent and os.clock() - t0 < T and ItemHandler.roundGen == gen do
			local k = (os.clock() - t0) / T
			local horiz = (goal - start) / T
			local vy = H * math.pi * math.cos(math.pi * k) / T
			bv.Velocity = Vector3.new(horiz.X, vy, horiz.Z)
			task.wait(0.03)
		end
		local landed = bv.Parent ~= nil
		if bv.Parent then bv:Destroy() end
		if not landed or ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("knightLand", char, root.Position)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.stompRadius or 4.5) + 1)) do
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.stompRadius or 4.5) and math.abs(d.Y) < 5 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or fwd, def.stompKnock or 46, def.stompLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.stompKnock or 46)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- ===== v148 batch R2 helpers =====
-- Top Hat: hide in the hat (untouchable, see push()), then pop out with a burst
function ItemHandler.hatHide(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 2.5
	char:SetAttribute("SOPHatUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_hat", { freeze = true, noJump = true }, dur)
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	fxEvent:FireAllClients("hatIn", char, root.Position, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if not char.Parent then return end
		char:SetAttribute("SOPHatUntil", nil)
		if ItemHandler.roundGen ~= gen or not root.Parent or hum.Health <= 0 then fxEvent:FireAllClients("hatOut", char, root.Position) return end
		fxEvent:FireAllClients("hatOut", char, root.Position, true)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.popRadius or 7) + 1)) do
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.popRadius or 7) and math.abs(d.Y) < 6 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.popKnock or 42, def.popLift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.popKnock or 42)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end

-- Traffic Cones: crossing the tape trips you (you tumble along the way you were going)
function ItemHandler.tapeStep(e, now)
	local p = e.def.place
	local A = e.model:GetAttribute("SOPTapeA")
	local B = e.model:GetAttribute("SOPTapeB")
	if typeof(A) ~= "Vector3" or typeof(B) ~= "Vector3" then return end
	e.cd = e.cd or {}
	local ab = Vector3.new(B.X - A.X, 0, B.Z - A.Z)
	local L = ab.Magnitude
	if L < 0.1 then return end
	local u = ab / L
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local rp = t.root.Position
		local ap = Vector3.new(rp.X - A.X, 0, rp.Z - A.Z)
		local along = ap:Dot(u)
		local perp = (ap - u * along).Magnitude
		local dy = rp.Y - A.Y
		if along > -0.5 and along < L + 0.5 and perp < 1.0 and dy > -1 and dy < 5.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + (p.rearm or 2)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", rp, t.model)
			else
				local v = t.root.AssemblyLinearVelocity
				local dir = Vector3.new(v.X, 0, v.Z)
				if dir.Magnitude < 2 then
					local n = Vector3.new(-u.Z, 0, u.X)
					dir = (ap - u * along).Magnitude > 0.05 and -(ap - u * along).Unit or n -- through the tape
				end
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				if ItemHandler.doughRoll then ItemHandler.doughRoll(t, dir.Unit, { time = p.tripTime or 0.9, speed = p.tripSpeed or 22 }) end
				fxEvent:FireAllClients("tripped", t.model, rp, e.model)
				stats.hits += 1
			end
		end
	end
end

-- Lava Lamp: lobs a lava blob at (or near) an enemy; it splats after its flight
function ItemHandler.lavaBlob(e)
	local p = e.def.place
	local R = p.radius or 14
	local spot
	local foes = CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)
	if #foes > 0 and math.random() < 0.7 then
		local f = foes[math.random(1, #foes)]
		local v = f.root.AssemblyLinearVelocity
		spot = f.root.Position + Vector3.new(v.X, 0, v.Z) * 0.35 + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2
	else
		local a = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * R
		spot = e.pos + Vector3.new(math.cos(a) * r, 2, math.sin(a) * r)
	end
	local g = groundUnderAny(e.owner, spot + Vector3.new(0, 4, 0), 14)
	local land = g and g.Position or Vector3.new(spot.X, e.pos.Y, spot.Z)
	local T = p.flight or 0.65
	fxEvent:FireAllClients("lavaBlob", e.pos + Vector3.new(0, 2, 0), land, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen then return end
		blast(e.def.id, p, land + Vector3.new(0, 1, 0), CombatUtil.selfEx(e), e.knocker, e.ownerId, nil)
		fxEvent:FireAllClients("lavaSplat", land)
	end)
end

-- Bowling Pin: STRIKE. The bumper topples onto everyone next to them, who topple too
function ItemHandler.pinStrike(e, first)
	local p = e.def.place
	local gen = ItemHandler.roundGen
	local done = { [first.model] = true }
	local d0 = first.root.Position - e.pos
	d0 = Vector3.new(d0.X, 0, d0.Z)
	fxEvent:FireAllClients("pinStrike", e.model, e.pos)
	task.spawn(function()
		local wave = { { t = first, dir = d0.Magnitude > 0.2 and d0.Unit or Vector3.new(1, 0, 0) } }
		local count = 0
		while #wave > 0 and count < (p.maxChain or 6) and ItemHandler.roundGen == gen do
			local nextWave = {}
			for _, w in ipairs(wave) do
				local t = w.t
				if t.root.Parent and t.hum.Health > 0 and not CombatUtil.isProtected(t.model) then
					count += 1
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					if ItemHandler.doughRoll then ItemHandler.doughRoll(t, w.dir, { time = p.rollTime or 0.9, speed = p.rollSpeed or 18 }) end
					fxEvent:FireAllClients("toppled", t.model, t.root.Position, count)
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, 30)
					stats.hits += 1
					for _, o in ipairs(CombatUtil.inRadius(t.root.Position, CombatUtil.selfEx(e), p.chain or 4.5)) do
						if not done[o.model] and count + #nextWave < (p.maxChain or 6) then
							done[o.model] = true
							local dd = o.root.Position - t.root.Position
							dd = Vector3.new(dd.X, 0, dd.Z)
							table.insert(nextWave, { t = o, dir = dd.Magnitude > 0.2 and dd.Unit or w.dir })
						end
					end
				end
			end
			wave = nextWave
			if #wave > 0 then task.wait(0.2) end
		end
	end)
end

-- Vacuum: 2 s of suction: enemy traps/gadgets and shots in front are hoovered up, then spat out as one junk blast
function ItemHandler.vacuumOn(char, root, def, look, knocker, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 2.2
	local cosA = math.cos(math.rad(def.coneDeg or 40))
	local junk = 0
	fxEvent:FireAllClients("vacuum", char, dur, def.range or 20)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local h = char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 then return end
			local lk = root.CFrame.LookVector
			local dir = Vector3.new(lk.X, 0, lk.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or look
			-- placed enemy gadgets
			for i = #placed, 1, -1 do
				local e = placed[i]
				if e and not e.dead and e.owner ~= char and e.pos then
					local to = e.pos - root.Position
					local fl = Vector3.new(to.X, 0, to.Z)
					if fl.Magnitude <= (def.range or 20) and math.abs(to.Y) < 12 and (fl.Magnitude < 1.5 or fl.Unit:Dot(dir) >= cosA) then
						fxEvent:FireAllClients("sucked", e.pos, char)
						removePlaced(e)
						table.remove(placed, i)
						junk += 1
					end
				end
			end
			-- shots flying at you
			local act = ItemHandler._active
			if act then
				local gone = {}
				for id, pr in pairs(act) do
					if pr.shooter ~= char and pr.prev then
						local to = pr.prev - root.Position
						local fl = Vector3.new(to.X, 0, to.Z)
						if to.Magnitude <= (def.range or 20) * 0.75 and (fl.Magnitude < 1.5 or fl.Unit:Dot(dir) >= cosA) then table.insert(gone, { id = id, pr = pr }) end
					end
				end
				for _, g in ipairs(gone) do
					act[g.id] = nil
					fxEvent:FireAllClients("projEnd", g.id, g.pr.prev, Vector3.new(0, 1, 0), "reflect", char)
					fxEvent:FireAllClients("sucked", g.pr.prev, char)
					junk += 1
				end
			end
			task.wait(def.tick or 0.15)
		end
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		-- spit the junk out
		local lk = root.CFrame.LookVector
		local dir = Vector3.new(lk.X, 0, lk.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or look
		local kn = math.min((def.blastBase or 20) + junk * (def.blastPer or 8), def.blastMax or 64)
		fxEvent:FireAllClients("vacSpit", char, root.Position, dir, junk)
		for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.blastRange or 13) + 1)) do
			local to = t.root.Position - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			if fl.Magnitude <= (def.blastRange or 13) and math.abs(to.Y) < 6 and (fl.Magnitude < 1 or fl.Unit:Dot(dir) >= 0.6) then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or dir, kn, 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end
-- v154: ground under a point, looking through people (a raycast that hits someone's head is not the floor)
function ItemHandler.groundClear(pos, depth)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local list = { projFolder, placedFolder }
	for _, t in ipairs(CombatUtil.getTargets(nil)) do table.insert(list, t.model) end
	rp.FilterDescendantsInstances = list
	return Workspace:Raycast(pos, Vector3.new(0, -depth, 0), rp)
end
-- ===== v149 batch S1 helpers (lead #12) =====
-- Toy Robot: marches straight ahead (following the ground, and right off the edge), bulldozing whoever is in front
function ItemHandler.robotStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	local dir = e.dir
	e.rpos = e.rpos or e.pos
	local nxt = e.rpos + dir * (p.speed or 7) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then
			nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
		else
			e.falling = true
			e.fallT = now
			e.vy = 0
		end
	end
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		nxt = nxt + Vector3.new(0, e.vy * dt, 0)
	end
	e.rpos = nxt
	e.pos = nxt
	local wob = math.sin(now * 14) * math.rad(8)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.Angles(0, wob, 0))
	if e.falling then return end
	e.held = e.held or {}
	e.cd = e.cd or {}
	local right = Vector3.new(-dir.Z, 0, dir.X)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = math.abs(d:Dot(right))
		local inFront = along > -0.4 and along < (p.reach or 2.8) and lat < (p.width or 1.9) and d.Y > -1 and d.Y < 6
		if inFront and now >= (e.cd[t.model] or 0) and not CombatUtil.isProtected(t.model) then
			if not e.held[t.model] then
				e.held[t.model] = now
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				fxEvent:FireAllClients("bulldozed", t.model, t.root.Position, e.model)
				stats.hits += 1
			end
			if now - e.held[t.model] > 1.6 then -- caught for 1.6 s: let go for a second (get out of the way!)
				e.held[t.model] = nil
				e.cd[t.model] = now + 1.0
			else
				local old = t.root:FindFirstChild("SOPRobot")
				if old then old:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPRobot"
				bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
				bv.P = 3000
				bv.Velocity = dir * (p.push or 9.5)
				bv.Parent = t.root
				Debris:AddItem(bv, 0.15)
			end
		elseif e.held[t.model] and not inFront then
			e.held[t.model] = nil
		end
	end
end

-- Shovel: burrow underground to the nearest enemy, then erupt under their feet
function ItemHandler.burrow(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local start = root.Position
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local foe = CombatUtil.nearest(start, char, def.sight or 45)
	local T = def.digTime or 1.0
	local goal0 = foe and foe.root.Position or (start + fwd * (def.fallback or 12))
	char:SetAttribute("SOPBurrowUntil", os.clock() + T + 0.2)
	CombatUtil.setMod(hum, "item_burrow", { freeze = true, noJump = true }, T)
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	fxEvent:FireAllClients("burrowIn", char, start, goal0, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if not char.Parent or not root.Parent then return end
		if ItemHandler.roundGen ~= gen or hum.Health <= 0 then char:SetAttribute("SOPBurrowUntil", nil) fxEvent:FireAllClients("burrowOut", char, root.Position) return end
		local tp = (foe and foe.root.Parent and foe.hum.Health > 0) and foe.root.Position or goal0
		local g = ItemHandler.groundClear(tp + Vector3.new(0, 4, 0), 16)
		local out
		if g then
			out = g.Position
		else
			local g0 = groundUnderAny(char, start + Vector3.new(0, 1, 0), 10)
			out = g0 and g0.Position or (start - Vector3.new(0, 3, 0))
		end
		local face = Vector3.new(tp.X - start.X, 0, tp.Z - start.Z)
		face = face.Magnitude > 0.5 and face.Unit or fwd
		root.CFrame = CFrame.lookAt(out + Vector3.new(0, 3, 0), out + Vector3.new(0, 3, 0) + face)
		char:SetAttribute("SOPBurrowUntil", nil)
		fxEvent:FireAllClients("burrowOut", char, out, true)
		for _, t in ipairs(CombatUtil.inRadius(out + Vector3.new(0, 3, 0), char, (def.splashRadius or 5) + 1)) do
			local d = t.root.Position - out
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= (def.splashRadius or 5) and d.Y > -2 and d.Y < 8 then
				local main = foe and t.model == foe.model
				local pw = main and (def.eruptKnock or 30) or (def.splashKnock or 26)
				local lf = main and (def.eruptLift or 2.0) or (def.splashLift or 0.9)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or face, pw, lf, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw)
					stats.hits += 1
				end
			end
		end
	end)
	return 1
end

-- Saxophone: a contagious earworm; when it wears off, BWAMP (harder the more people caught it)
function ItemHandler.earworm(first, def, knocker, ownerChar, ownerId)
	local gen = ItemHandler.roundGen
	local dur = def.duration or 4
	local had, infected = {}, {}
	local count = 0
	local function infect(t)
		if had[t.model] or count >= (def.maxInfected or 6) or CombatUtil.isProtected(t.model) then return end
		had[t.model] = true
		count += 1
		infected[t.model] = { t = t, untilT = os.clock() + dur }
		t.model:SetAttribute("SOPEarwormUntil", os.clock() + dur)
		CombatUtil.setMod(t.hum, "item_earworm", { mult = def.slow or 0.75 }, dur)
		if knocker then KnockTag:tag(t.model, knocker) end
		fxEvent:FireAllClients("earworm", t.model, dur, count)
		stats.hits += 1
	end
	infect(first)
	task.spawn(function()
		while next(infected) ~= nil and ItemHandler.roundGen == gen do
			task.wait(def.every or 0.6)
			local now = os.clock()
			local list = {}
			for m, inf in pairs(infected) do table.insert(list, inf) end
			for _, inf in ipairs(list) do
				local t = inf.t
				if not t.root.Parent or t.hum.Health <= 0 then
					infected[t.model] = nil
				elseif now >= inf.untilT then
					infected[t.model] = nil
					t.model:SetAttribute("SOPEarwormUntil", nil)
					local pw = math.min(def.knockMax or 54, (def.knockBase or 24) + (def.knockPer or 6) * (count - 1))
					local oc = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
					local d = oc and (t.root.Position - oc.Position) or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
					d = Vector3.new(d.X, 0, d.Z)
					if d.Magnitude < 0.3 then d = Vector3.new(1, 0, 0) end
					fxEvent:FireAllClients("earwormDrop", t.model, t.root.Position, count)
					if not CombatUtil.isProtected(t.model) and push(t.root, d, pw, def.lift or 0.45, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw)
					end
				else
					for _, o in ipairs(CombatUtil.inRadius(t.root.Position, ownerChar, def.spread or 8)) do
						if not had[o.model] then
							infect(o)
							fxEvent:FireAllClients("earwormJump", t.model, o.model)
						end
					end
				end
			end
		end
	end)
end

-- Glow Stick: a neon light trail behind you; anyone who touches it is zapped
function ItemHandler.glowOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 6
	local life = def.trailLife or 2.6
	char:SetAttribute("SOPGlowUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_glow", { mult = def.speedMult or 1.15 }, dur)
	fxEvent:FireAllClients("glowOn", char, dur, life)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local pts, cd = {}, {}
		local t0 = os.clock()
		while ItemHandler.roundGen == gen do
			local now = os.clock()
			local alive = now - t0 < dur and root.Parent ~= nil and hum.Health > 0
			if alive then table.insert(pts, { p = root.Position - Vector3.new(0, 2.6, 0), t = now }) end
			while #pts > 0 and now - pts[1].t > life do table.remove(pts, 1) end
			if not alive and #pts == 0 then break end
			for _, f in ipairs(CombatUtil.getTargets(char)) do
				if now >= (cd[f.model] or 0) then
					local fp = f.root.Position
					for k = 1, #pts - 1 do
						local a, b = pts[k].p, pts[k + 1].p
						local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
						local L = ab.Magnitude
						if L < 7 then
							local ap = Vector3.new(fp.X - a.X, 0, fp.Z - a.Z)
							local u = L > 0.05 and ab / L or Vector3.new(1, 0, 0)
							local s = math.clamp(ap:Dot(u), 0, L)
							local off = ap - u * s
							local dy = fp.Y - (a.Y + (b.Y - a.Y) * (L > 0.05 and s / L or 0))
							if off.Magnitude <= (def.touch or 1.4) and dy > -1 and dy < 6 then
								cd[f.model] = now + (def.rearm or 0.8)
								local dir = off.Magnitude > 0.2 and off or Vector3.new(-u.Z, 0, u.X)
								fxEvent:FireAllClients("glowZap", fp, f.model)
								if CombatUtil.isProtected(f.model) then
									fxEvent:FireAllClients("block", fp, f.model)
								elseif push(f.root, dir, def.zapKnock or 34, def.zapLift or 0.4, knocker) then
									fxEvent:FireAllClients("hit", def.id, fp, f.model, ownerId, def.zapKnock or 34)
								end
								break
							end
						end
					end
				end
			end
			task.wait(def.every or 0.12)
		end
		if char.Parent then char:SetAttribute("SOPGlowUntil", nil) end
	end)
	return 1
end

-- Hot Dog: the mustard stripe is a conveyor belt for enemies
function ItemHandler.beltStep(e, now)
	local p = e.def.place
	local dir = e.dir
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local half = (p.seg or 3) / 2 + 0.2
	local hw = (p.width or 3.2) / 2 + 0.3
	e.cd = e.cd or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local rp = t.root.Position
		for _, c in ipairs(e.spots or {}) do
			local d = rp - c
			if math.abs(d.X * dir.X + d.Z * dir.Z) <= half and math.abs(d:Dot(right)) <= hw and d.Y > 0 and d.Y < 5.5 then
				if not CombatUtil.isProtected(t.model) then
					local old = t.root:FindFirstChild("SOPBelt")
					if old then old:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPBelt"
					bv.MaxForce = Vector3.new(1.6e4, 0, 1.6e4)
					bv.P = 2500
					bv.Velocity = dir * (p.speed or 21)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
					if now >= (e.cd[t.model] or 0) then
						e.cd[t.model] = now + 2
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						fxEvent:FireAllClients("belted", t.model, rp)
						stats.hits += 1
					end
				end
				break
			end
		end
	end
end
-- ===== v150 batch S2 helpers (lead #12) =====
-- Teddy Bear: the owner's next knock lands on the teddy instead; the owner pops up where it sat
function ItemHandler.teddySwap(model, flat, power, knocker)
	local e = ItemHandler.teddyOf and ItemHandler.teddyOf[model]
	if not e then return false end
	if e.dead or not e.model.Parent then ItemHandler.teddyOf[model] = nil return false end
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	if kc == model then return false end -- your own recoil doesn't use it up
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	ItemHandler.teddyOf[model] = nil
	e.dead = true
	local from = root.Position
	local lk = root.CFrame.LookVector
	for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
	root.CFrame = CFrame.lookAt(e.pos + Vector3.new(0, 3, 0), e.pos + Vector3.new(0, 3, 0) + Vector3.new(lk.X, 0, lk.Z + 1e-3))
	fxEvent:FireAllClients("teddySwap", model, from, e.pos)
	local dir = (flat and flat.Magnitude > 0.1) and flat.Unit or Vector3.new(1, 0, 0)
	local m = e.model
	local cf0 = m:GetPivot()
	local v = dir * math.clamp(math.abs(power or 40), 25, 80) * 0.8
	task.spawn(function()
		local t0 = os.clock()
		while m.Parent and os.clock() - t0 < 0.9 do
			local t = os.clock() - t0
			m:PivotTo(CFrame.new(cf0.Position + v * t + Vector3.new(0, 18 * t - 30 * t * t, 0)) * cf0.Rotation * CFrame.Angles(t * 9, 0, t * 5))
			task.wait(0.03)
		end
		if m.Parent then m:Destroy() end
	end)
	stats.hits += 1
	return true
end

-- Accordion: the bellows clap shut on whoever is at your sides and squeeze them out forward
function ItemHandler.accordionClap(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local n = 0
	fxEvent:FireAllClients("accordionClap", char, root.Position, fwd)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.sideMax or 7.5) + 2)) do
		local d = t.root.Position - root.Position
		local lat = d:Dot(right)
		local along = d.X * fwd.X + d.Z * fwd.Z
		if math.abs(lat) >= (def.sideMin or 0.8) and math.abs(lat) <= (def.sideMax or 7.5) and math.abs(along) <= (def.depth or 3.6) and math.abs(d.Y) < 5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = fwd - right * (lat > 0 and 1 or -1) * 0.25
				if push(t.root, dir, def.knock or 46, def.lift or 0.5, knocker) then
					n += 1
					fxEvent:FireAllClients("squeezed", t.model, t.root.Position)
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		end
	end
	return n
end

-- Watering Can: a beanstalk shoots you up onto a leafy platform
function ItemHandler.beanstalk(char, root, def, knocker, ownerId)
	local g = groundUnderAny(char, root.Position, 8)
	local base = g and g.Position or (root.Position - Vector3.new(0, 3, 0))
	local H = def.height or 14
	local sz = def.size or 6
	local lk = root.CFrame.LookVector
	local face = Vector3.new(lk.X, 0, lk.Z)
	face = face.Magnitude > 0.1 and face.Unit or Vector3.new(0, 0, -1)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.flingRadius or 4.5) + 1)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (def.flingRadius or 4.5) and math.abs(d.Y) < 5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, fl.Magnitude > 0.3 and fl or face, def.flingKnock or 40, def.flingLift or 0.6, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.flingKnock or 40)
			end
		end
	end
	local m = Instance.new("Model")
	m.Name = "SOPBeanstalk"
	local plat = Instance.new("Part")
	plat.Name = "Leaf" plat.Anchored = true plat.CanCollide = true plat.CanQuery = true plat.CanTouch = false
	plat.Material = Enum.Material.Grass plat.Color = Color3.fromRGB(80, 170, 70)
	plat.Size = Vector3.new(sz, 0.8, sz)
	plat.Parent = m
	local stalk = Instance.new("Part")
	stalk.Name = "Stalk" stalk.Anchored = true stalk.CanCollide = false stalk.CanQuery = false stalk.CanTouch = false
	stalk.Shape = Enum.PartType.Cylinder stalk.Material = Enum.Material.SmoothPlastic stalk.Color = Color3.fromRGB(60, 140, 60)
	stalk.Size = Vector3.new(0.2, 1.6, 1.6)
	stalk.Parent = m
	m:SetAttribute("Owner", ownerId)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	fxEvent:FireAllClients("beanstalk", char, base, H, def.life or 8, m)
	local gen = ItemHandler.roundGen
	local T = def.growTime or 0.6
	local function setH(h)
		plat.CFrame = CFrame.new(base + Vector3.new(0, h, 0)) * CFrame.Angles(0, math.atan2(face.X, face.Z), 0)
		stalk.Size = Vector3.new(math.max(0.2, h), 1.6, 1.6)
		stalk.CFrame = CFrame.new(base + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end
	setH(0.1)
	char:SetAttribute("SOPStalkUntil", os.clock() + (def.life or 8))
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < T and ItemHandler.roundGen == gen and root.Parent do
			local k = math.min(1, (os.clock() - t0) / T)
			setH(H * k)
			root.CFrame = CFrame.lookAt(base + Vector3.new(0, H * k + 3.4, 0), base + Vector3.new(0, H * k + 3.4, 0) + face)
			task.wait(0.03)
		end
		if ItemHandler.roundGen == gen and root.Parent then
			setH(H)
			root.CFrame = CFrame.lookAt(base + Vector3.new(0, H + 3.4, 0), base + Vector3.new(0, H + 3.4, 0) + face)
		end
		local t1 = os.clock()
		while os.clock() - t1 < (def.life or 8) and ItemHandler.roundGen == gen and m.Parent do task.wait(0.2) end
		if char.Parent then char:SetAttribute("SOPStalkUntil", nil) end
		fxEvent:FireAllClients("beanstalkEnd", base + Vector3.new(0, H, 0))
		if m.Parent then m:Destroy() end
	end)
	return 1
end
-- ===== v151 batch T1 helpers (lead #12) =====
-- Fire Extinguisher: foam shoves whoever is in front; the kick pushes you backward (a backwards rocket)
function ItemHandler.foamOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 2.5
	local gen = ItemHandler.roundGen
	local cosA = math.cos(math.rad(def.coneDeg or 32))
	fxEvent:FireAllClients("foamOn", char, dur)
	task.spawn(function()
		local t0 = os.clock()
		local cd = {}
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then break end
			local lk = root.CFrame.LookVector
			local fwd = Vector3.new(lk.X, 0, lk.Z)
			fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
			if root:FindFirstChild("SOPItemKnock") == nil then
				local old = root:FindFirstChild("SOPFoamJet")
				if old then old:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPFoamJet"
				bv.MaxForce = Vector3.new(2.2e4, 6e3, 2.2e4)
				bv.P = 3000
				bv.Velocity = -fwd * (def.thrust or 26) + Vector3.new(0, def.glide or -3, 0)
				bv.Parent = root
				Debris:AddItem(bv, (def.tick or 0.1) + 0.08)
			end
			local now = os.clock()
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 13)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude > 0.3 and fl.Unit:Dot(fwd) >= cosA and math.abs(d.Y) < 6 and now >= (cd[t.model] or 0) then
					cd[t.model] = now + 0.3
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, fwd, def.push or 16, def.pushLift or 0.15, knocker) then
						fxEvent:FireAllClients("foamed", t.model, t.root.Position)
					end
				end
			end
			task.wait(def.tick or 0.1)
		end
	end)
end

-- Guitar: a shockwave rips along the ground in a straight line ahead
function ItemHandler.powerChord(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local start = root.Position
	local L = def.length or 16
	local spd = def.speed or 40
	fxEvent:FireAllClients("chordSmash", char, start - Vector3.new(0, 2.8, 0), fwd, L, spd)
	local gen = ItemHandler.roundGen
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(start, char, L + 3)) do
		local d = t.root.Position - start
		local along = d.X * fwd.X + d.Z * fwd.Z
		if along > 0.5 and along <= L + 1 and math.abs(d:Dot(right)) <= (def.width or 1.9) and math.abs(d.Y) < 6 then
			table.insert(list, { t = t, along = along })
		end
	end
	for _, x in ipairs(list) do
		task.delay(x.along / spd, function()
			if ItemHandler.roundGen ~= gen or not x.t.root.Parent then return end
			if CombatUtil.isProtected(x.t.model) then
				fxEvent:FireAllClients("block", x.t.root.Position, x.t.model)
			elseif push(x.t.root, fwd, def.knock or 44, def.lift or 0.7, knocker) then
				fxEvent:FireAllClients("hit", def.id, x.t.root.Position, x.t.model, ownerId, def.knock or 44)
				stats.hits += 1
			end
		end)
	end
	return #list
end

-- Wrench: bonk whoever is in front, re-wire every enemy gadget nearby to work for you
local REWIRE_SKIP = { teddy = true, cloud = true }
function ItemHandler.wrenchRewire(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local foe = nil
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.bonkRange or 6.5)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude > 0.2 and fl.Unit:Dot(fwd) > 0.3 and math.abs(d.Y) < 5 then
			if not foe or fl.Magnitude < (foe.root.Position - root.Position).Magnitude then foe = t end
		end
	end
	if foe then
		if CombatUtil.isProtected(foe.model) then
			fxEvent:FireAllClients("block", foe.root.Position, foe.model)
		elseif push(foe.root, fwd, def.bonkKnock or 30, def.bonkLift or 0.4, knocker) then
			fxEvent:FireAllClients("hit", def.id, foe.root.Position, foe.model, ownerId, def.bonkKnock or 30)
			stats.hits += 1
		end
	end
	local n = 0
	for _, e in ipairs(ItemHandler.placed) do
		if not e.dead and e.model and e.model.Parent and e.owner ~= char and not REWIRE_SKIP[e.kind] then
			local pos = e.cpos or e.rpos or e.pos
			if pos and (pos - root.Position).Magnitude <= (def.radius or 14) then
				e.owner = char
				e.knocker = knocker
				e.ownerId = ownerId
				e.ownerFree = nil e.ownerLeft = nil -- v200: the new owner gets the step-out-once grace too
				e.cd = {}
				e.held = nil
				if e.rider then e.rider = nil e.rideDone = true end
				e.model:SetAttribute("Owner", ownerId)
				n += 1
				fxEvent:FireAllClients("rewired", e.model, pos, char)
			end
		end
	end
	fxEvent:FireAllClients("wrenchUse", char, root.Position, n)
	return n
end

-- Skateboard: the rider is carried straight ahead at top speed
function ItemHandler.boardStep(e, now)
	local p = e.def.place
	local t = e.rider
	local dt = math.min(0.2, now - (e.lastT or now))
	e.lastT = now
	if not t.root.Parent or t.hum.Health <= 0 or now - e.rideT > (p.rideTime or 1.8) or t.root:FindFirstChild("SOPItemKnock") then
		e.rideDone = true
		if t.root.Parent and t.hum.Health > 0 and not t.root:FindFirstChild("SOPItemKnock") and ItemHandler.doughRoll then
			ItemHandler.doughRoll(t, e.dir, { time = 0.6, speed = 18 })
		end
		fxEvent:FireAllClients("boardOff", t.model, t.root.Position)
		return
	end
	local old = t.root:FindFirstChild("SOPBoard")
	if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPBoard"
	bv.MaxForce = Vector3.new(3e4, 0, 3e4)
	bv.P = 3000
	bv.Velocity = e.dir * (p.speed or 34)
	bv.Parent = t.root
	Debris:AddItem(bv, 0.15)
	local rp = t.root.Position
	e.pos = rp - Vector3.new(0, 3, 0)
	e.model:PivotTo(CFrame.lookAt(e.pos, e.pos + e.dir))
end
-- ===== v152 batch T2 helpers (lead #12) =====
-- Fishbowl: goldfish memory: no items for a moment, whatever they held is put away, the hotbar is shuffled
function ItemHandler.forgetOn(model, dur)
	model:SetAttribute("SOPForgetUntil", os.clock() + dur)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:UnequipTools() end) end
	local plr = Players:GetPlayerFromCharacter(model)
	local bp = plr and plr:FindFirstChildOfClass("Backpack")
	local shuffled = 0
	if bp then
		local tools = {}
		for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then table.insert(tools, t) end end
		for k = #tools, 2, -1 do local j = math.random(1, k) tools[k], tools[j] = tools[j], tools[k] end
		for _, t in ipairs(tools) do t.Parent = nil end
		for _, t in ipairs(tools) do t.Parent = bp shuffled += 1 end
	end
	fxEvent:FireAllClients("forgot", model, dur, shuffled)
end

-- Paint Roller: flattened (light: hits x1.7) and slow for a few seconds
function ItemHandler.flattenOn(e, cfg, knocker)
	local dur = cfg.time or 4
	e.model:SetAttribute("SOPFlatUntil", os.clock() + dur)
	e.model:SetAttribute("SOPFlatMult", cfg.mult or 1.7)
	CombatUtil.setMod(e.hum, "item_flat", { mult = cfg.slow or 0.8 }, dur)
	fxEvent:FireAllClients("flattened", e.model, dur)
end

-- Mailbox: return to sender: boxed up and shipped back to where they were a few seconds ago
function ItemHandler.mailBack(t, def, knocker, sender)
	local list = ItemHandler.trail and ItemHandler.trail[t.model]
	local want = os.clock() - (def.back or 4)
	local pick = list and list[1]
	if list then for _, s in ipairs(list) do if s.t <= want then pick = s else break end end end
	if not pick then fxEvent:FireAllClients("block", t.root.Position, t.model) return false end
	local from = t.root.Position
	for _, n in ipairs({ "SOPItemKnock", "SOPPadUp", "SOPPadFwd", "SOPGrapple", "SOPJet", "SOPKnight", "SOPFoamJet", "SOPBoard", "SOPBalloon", "SOPKite", "SOPCarpet" }) do
		local o = t.root:FindFirstChild(n)
		if o then o:Destroy() end
	end
	local p = pick.cf.Position + Vector3.new(0, 0.3, 0)
	local look = Vector3.new(pick.cf.LookVector.X, 0, pick.cf.LookVector.Z)
	if look.Magnitude < 0.1 then look = Vector3.new(0, 0, -1) end
	t.root.CFrame = CFrame.lookAt(p, p + look.Unit)
	pcall(function() t.root.AssemblyLinearVelocity = Vector3.zero end)
	t.model:SetAttribute("LastTeleport", os.clock())
	if knocker then KnockTag:tag(t.model, knocker) end
	CombatUtil.setMod(t.hum, "item_mail", { freeze = true, noJump = true }, def.boxTime or 0.8)
	fxEvent:FireAllClients("mailed", t.model, from, p, def.boxTime or 0.8)
	stats.hits += 1
	return true
end
-- ===== v154 batch U1 helpers (lead #12) =====
-- Butterfly Net: steal the power-ups of whoever is in front of you
local STEAL_ATTRS = { { "SOPKnockResistUntil", "SOPKnockResist" }, { "SOPForesightUntil" }, { "SOPHypeUntil", "SOPHype" }, { "SOPSunUntil" }, { "SOPCoffeeUntil" } }
function ItemHandler.netSnatch(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.range or 8
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, (def.range or 8) + 1)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= bd and fl.Magnitude > 0.1 and fl.Unit:Dot(fwd) >= (def.coneDot or 0.35) and math.abs(d.Y) < 5 then best, bd = t, fl.Magnitude end
	end
	fxEvent:FireAllClients("netSwipe", char, root.Position, fwd)
	if not best then return 0 end
	local now = os.clock()
	local got = {}
	local ff = best.model:FindFirstChild(CombatUtil.SHIELD_NAME)
	if ff then
		local left = 4
		ff:Destroy()
		CombatUtil.addShield(char, left)
		table.insert(got, "Shield")
	end
	for _, pair in ipairs(STEAL_ATTRS) do
		local untilT = best.model:GetAttribute(pair[1])
		if untilT and untilT > now then
			char:SetAttribute(pair[1], untilT)
			if pair[2] then char:SetAttribute(pair[2], best.model:GetAttribute(pair[2])) end
			best.model:SetAttribute(pair[1], nil)
			table.insert(got, (pair[1]:gsub("^SOP", ""):gsub("Until$", "")))
		end
	end
	local mods = { "item_energy" }
	for _, mid in ipairs(mods) do
		if CombatUtil.hasMod(best.hum, mid) then
			CombatUtil.clearMod(best.hum, mid)
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then CombatUtil.setMod(hum, mid, { mult = 1.3 }, 5) end
			if mid == "item_energy" then table.insert(got, "Speed") end
		end
	end
	if knocker then KnockTag:tag(best.model, knocker) end
	fxEvent:FireAllClients("netStole", best.model, char, best.root.Position, #got, table.concat(got, ", "))
	if #got > 0 then stats.hits += 1 end
	return #got
end

-- Seashell: a wave rolls out and surfs everyone it reaches along to its end
function ItemHandler.tsunami(char, root, def, look, knocker, ownerId)
	local start = root.Position
	local right = Vector3.new(-look.Z, 0, look.X)
	local L, W, spd = def.length or 20, def.width or 10, def.speed or 22
	local T = L / spd
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("tsunami", char, start - Vector3.new(0, 2.8, 0), look, L, W, spd)
	task.spawn(function()
		local t0 = os.clock()
		local caught = {}
		while os.clock() - t0 < T and ItemHandler.roundGen == gen do
			local front = (os.clock() - t0) * spd + 1.5
			for _, t in ipairs(CombatUtil.inRadius(start, char, L + W)) do
				local d = t.root.Position - start
				local along = d.X * look.X + d.Z * look.Z
				if math.abs(d:Dot(right)) <= W / 2 and along > 0 and along <= front + 1 and along >= front - 3.5 and math.abs(d.Y) < 7 and not CombatUtil.isProtected(t.model) then
					if not caught[t.model] then
						caught[t.model] = true
						if knocker then KnockTag:tag(t.model, knocker) end
						fxEvent:FireAllClients("surfed", t.model, t.root.Position)
						stats.hits += 1
					end
					local old = t.root:FindFirstChild("SOPWave")
					if old then old:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPWave"
					bv.MaxForce = Vector3.new(3e4, 1e4, 3e4)
					bv.P = 3000
					bv.Velocity = look * (def.carry or 26) + Vector3.new(0, 3, 0)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
				end
			end
			task.wait(0.06)
		end
	end)
end

-- Tambourine: skims along the ground, bonking whoever is where it lands
function ItemHandler.tambourineSkip(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local gen = ItemHandler.roundGen
	local pts = {}
	local p = root.Position - Vector3.new(0, 2.6, 0)
	for k = 1, def.hops or 4 do
		local q = p + fwd * (def.hopLen or 6)
		local g = ItemHandler.groundClear(q + Vector3.new(0, 2.5, 0), 10)
		q = g and g.Position or Vector3.new(q.X, p.Y, q.Z)
		table.insert(pts, q)
		p = q
	end
	fxEvent:FireAllClients("tambSkip", char, root.Position - Vector3.new(0, 1, 0), pts, def.hopTime or 0.28)
	for k, q in ipairs(pts) do
		task.delay(k * (def.hopTime or 0.28), function()
			if ItemHandler.roundGen ~= gen then return end
			for _, t in ipairs(CombatUtil.inRadius(q + Vector3.new(0, 3, 0), CombatUtil.selfBlast(def, char), (def.radius or 2.8) + 1.5)) do -- v200: a skip lands on you too
				local d = t.root.Position - q
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.radius or 2.8) and d.Y > -3 and d.Y < 6 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, fwd + (fl.Magnitude > 0.2 and fl.Unit * 0.4 or Vector3.zero), def.knock or 30, def.lift or 0.6, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
						stats.hits += 1
					end
				end
			end
		end)
	end
	return #pts
end
-- ===== v155 batch U2 helpers (lead #13) =====
-- Crab: scuttles sideways along its line (turning back at the end of its beat or at a ledge), pinching
function ItemHandler.crabStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.home = e.home or e.pos
	e.side = e.side or 1
	e.off = e.off or 0
	local right = Vector3.new(-e.dir.Z, 0, e.dir.X)
	local noff = e.off + (p.speed or 6) * dt * e.side
	local nxt = e.home + right * noff
	local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
	if math.abs(noff) > (p.span or 7) or not g then
		e.side = -e.side -- crabs are careful: back the other way
		return
	end
	nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
	e.off = noff
	e.pos = nxt
	local wig = math.sin(now * 22) * math.rad(7)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt - e.dir) * CFrame.Angles(0, 0, wig))
	e.cd = e.cd or {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 2.1) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.5
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				fxEvent:FireAllClients("pinch", e.model, t.model, t.root.Position)
				if push(t.root, right * e.side, p.knock or 22, p.lift or 0.3, e.knocker) then
					t.model:SetAttribute("SOPCrabUntil", now + (p.crabTime or 4))
					if not Players:GetPlayerFromCharacter(t.model) and t.hum then CombatUtil.setMod(t.hum, "item_crab", { mult = 0.55 }, p.crabTime or 4) end
					fxEvent:FireAllClients("crabbed", t.model, p.crabTime or 4)
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 22)
				end
			end
		end
	end
end
-- Battery: static charge from running; touch someone to discharge it all
function ItemHandler.staticOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 10
	local gen = ItemHandler.roundGen
	local tok = (char:GetAttribute("SOPStaticTok") or 0) + 1
	char:SetAttribute("SOPStaticTok", tok)
	char:SetAttribute("SOPStaticUntil", os.clock() + dur)
	char:SetAttribute("SOPStatic", 0)
	fxEvent:FireAllClients("staticOn", char, dur, def.maxKnock or 72)
	task.spawn(function()
		local t0 = os.clock()
		local last = root.Position
		local studs = 0
		while ItemHandler.roundGen == gen and char:GetAttribute("SOPStaticTok") == tok do
			task.wait(0.1)
			if not root.Parent or hum.Health <= 0 or os.clock() - t0 > dur then break end
			local p = root.Position
			local d = Vector3.new(p.X - last.X, 0, p.Z - last.Z).Magnitude
			last = p
			if d < 8 then studs += d end -- (a teleport is not running)
			local knock = math.min(def.maxKnock or 72, (def.base or 14) + (def.perStud or 0.9) * studs)
			char:SetAttribute("SOPStatic", math.floor(knock))
			if studs >= (def.minStuds or 3) then
				local best, bd = nil, def.touch or 3.6
				for _, t in ipairs(CombatUtil.inRadius(p, char, (def.touch or 3.6) + 0.5)) do
					local dd = (t.root.Position - p).Magnitude
					if dd <= bd then best, bd = t, dd end
				end
				if best then
					char:SetAttribute("SOPStaticTok", tok + 1)
					fxEvent:FireAllClients("staticZap", char, p, best.model, best.root.Position, knock)
					if CombatUtil.isProtected(best.model) then
						fxEvent:FireAllClients("block", best.root.Position, best.model)
					elseif push(best.root, best.root.Position - p, knock, def.lift or 0.45, knocker) then
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, knock)
					end
					break
				end
			end
		end
		if char.Parent then char:SetAttribute("SOPStaticUntil", nil) char:SetAttribute("SOPStatic", nil) end
		fxEvent:FireAllClients("staticOff", char)
	end)
	return 1
end
-- Cuckoo Clock: your hits are booked, then all land at once when the bird pops out
ItemHandler.cuckooBooks = setmetatable({}, { __mode = "k" })
function ItemHandler.cuckooBook(kc, model, dir, power, lift, knocker)
	local book = ItemHandler.cuckooBooks[kc]
	if not book then return false end
	local b = book[model]
	if not b then b = { vec = Vector3.zero, power = 0, lift = 0, n = 0, knocker = knocker } book[model] = b end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 1e-3 and flat.X == flat.X then b.vec += flat.Unit * math.abs(power) end
	b.power += math.abs(power)
	b.lift += (lift or 0.35)
	b.n += 1
	fxEvent:FireAllClients("cuckooBooked", model, b.n, kc)
	return true
end
function ItemHandler.cuckooOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	local book = {}
	ItemHandler.cuckooBooks[char] = book
	char:SetAttribute("SOPCuckooUntil", os.clock() + dur)
	fxEvent:FireAllClients("cuckooOn", char, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if ItemHandler.cuckooBooks[char] == book then
			ItemHandler.cuckooBooks[char] = nil
			if char.Parent then char:SetAttribute("SOPCuckooUntil", nil) end
		end
		if ItemHandler.roundGen ~= gen then return end
		local r = char:FindFirstChild("HumanoidRootPart")
		fxEvent:FireAllClients("cuckoo", char, r and r.Position or nil)
		for model, b in pairs(book) do
			local tr = model.Parent and model:FindFirstChild("HumanoidRootPart")
			local hm = model:FindFirstChildOfClass("Humanoid")
			if tr and hm and hm.Health > 0 then
				local dir = b.vec.Magnitude > 0.1 and b.vec or (r and (tr.Position - r.Position) or Vector3.new(1, 0, 0))
				local power = math.min(b.power * (def.mult or 1.25), def.maxKnock or 120)
				ItemHandler._cuckooing = true
				local ok, landed = pcall(push, tr, dir, power, math.max(b.lift / math.max(b.n, 1), 0.35), b.knocker or knocker)
				ItemHandler._cuckooing = false
				fxEvent:FireAllClients("cuckooHit", model, tr.Position, b.n, power)
				if ok and landed then fxEvent:FireAllClients("hit", def.id, tr.Position, model, ownerId, power) end
			end
		end
	end)
	return 1
end
-- Satellite Dish: a shot fired with the uplink on curves onto the nearest enemy ahead (re-launched, aimed)
function ItemHandler.uplinkHome(id, pr, now)
	local def = pr.def
	if not def.proj or def.proj.path == "boomerang" or def.id == "TeleportPearl" or def.proj.noHome then return false end
	local life = pr.life or def.proj.life or 3
	local t = math.min(now - pr.t0, life)
	if t >= life - 0.1 then return false end
	local pos = pr.prev
	local vel = Ballistics.pathVel(def.proj, pr.origin, pr.v0, t)
	local fwd = Vector3.new(vel.X, 0, vel.Z)
	if fwd.Magnitude < 1 then return false end
	fwd = fwd.Unit
	local e = ItemHandler.uplinkOf and ItemHandler.uplinkOf[pr.shooter]
	local range = e and e.def.place.lockRange or 80
	local best, bs, bdist = nil, math.huge, 0
	for _, tg in ipairs(CombatUtil.getTargets(pr.shooter)) do
		local d = tg.root.Position - pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > 3 and dist < range and fl.Unit:Dot(fwd) > 0.2 and not CombatUtil.isProtected(tg.model) then
			local score = dist * (2 - fl.Unit:Dot(fwd))
			if score < bs then best, bs, bdist = tg, score, dist end
		end
	end
	if not best then return false end
	local speed = Ballistics.speedFor(def.proj, pr.charge or 1)
	local tv = best.root.AssemblyLinearVelocity
	local aim = best.root.Position + Vector3.new(tv.X, 0, tv.Z) * math.clamp(bdist / math.max(speed, 1), 0, 0.6)
	local dir = Ballistics.solve(pos, aim, speed, def.proj.gravity or 0, false) or (aim - pos).Unit
	local act = ItemHandler._active
	act[id] = nil
	local np = ItemHandler._launch(def, pr.shooter, pr.knocker, pr.ownerId, pos, dir, pr.charge or 1, 0)
	if not np then act[id] = pr return false end
	np.homed = true
	fxEvent:FireAllClients("projEnd", id, pos, Vector3.new(0, 1, 0), "uplink")
	fxEvent:FireAllClients("uplinkLock", e and e.model or nil, pos, best.model)
	return true
end

-- ===== v156 batch V1 helpers (lead #13) =====
-- Penguin: waddles beside its owner; belly-slides into any enemy who comes close to them
function ItemHandler.penguinStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	local orr = e.owner:FindFirstChild("HumanoidRootPart")
	if not orr then return end
	e.ppos = e.ppos or e.pos
	if now - e.t0 < (p.armTime or 0.4) then return end
	local function settle(pos)
		local g = ItemHandler.groundClear(pos + Vector3.new(0, 3, 0), 8)
		return g and Vector3.new(pos.X, g.Position.Y, pos.Z) or Vector3.new(pos.X, orr.Position.Y - 3, pos.Z)
	end
	if e.slideT then -- mid belly-slide
		local tr = e.slideTo and e.slideTo.root
		local el = now - e.slideT
		if not tr or not tr.Parent or el > 0.7 then e.slideT = nil
		else
			local d = tr.Position - e.ppos
			local fl = Vector3.new(d.X, 0, d.Z)
			local dir = fl.Magnitude > 0.1 and fl.Unit or e.slideDir
			e.slideDir = dir
			local nxt = settle(e.ppos + dir * math.min((p.slide or 40) * dt, fl.Magnitude))
			e.ppos = nxt e.pos = nxt
			e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.new(0, 0.6, 0) * CFrame.Angles(-math.rad(80), 0, 0))
			if fl.Magnitude <= 2.4 then
				e.slideT = nil
				e.slamsDone = (e.slamsDone or 0) + 1
				local t = e.slideTo
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", tr.Position, t.model)
				else
					fxEvent:FireAllClients("penguinSlam", e.model, t.model, tr.Position)
					if push(tr, dir, p.knock or 36, p.lift or 0.35, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, tr.Position, t.model, e.ownerId, p.knock or 36)
					end
				end
				e.cool = e.cool or {}
				e.cool[t.model] = now + 1.2
			end
			return
		end
	end
	-- waddle to a spot beside the owner
	local lk = orr.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local right = Vector3.new(-fwd.Z, 0, fwd.X)
	local goal = orr.Position + right * 2.6 - fwd * 0.8
	local d = Vector3.new(goal.X - e.ppos.X, 0, goal.Z - e.ppos.Z)
	local nxt = e.ppos
	if d.Magnitude > 0.3 then nxt = e.ppos + d.Unit * math.min(d.Magnitude, math.max(18, d.Magnitude * 4) * dt) end
	if d.Magnitude > 30 then nxt = goal end -- (left far behind: catch up)
	nxt = settle(nxt)
	e.ppos = nxt e.pos = nxt
	local face = d.Magnitude > 0.5 and d.Unit or fwd
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + face) * CFrame.Angles(0, math.sin(now * 12) * math.rad(12), 0))
	-- anyone close to the owner? slide!
	e.cool = e.cool or {}
	local best, bd = nil, p.guard or 7
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - orr.Position).Magnitude
		local dp = (t.root.Position - nxt).Magnitude
		if dd < bd and dp < (p.reach or 16) and now >= (e.cool[t.model] or 0) then best, bd = t, dd end
	end
	if best then
		e.slideT = now
		e.slideTo = best
		local dd = best.root.Position - nxt
		e.slideDir = Vector3.new(dd.X, 0, dd.Z).Magnitude > 0.1 and Vector3.new(dd.X, 0, dd.Z).Unit or fwd
		fxEvent:FireAllClients("penguinSlide", e.model, best.model)
	end
end
-- Pinwheel: an arm of wind sweeps round the pinwheel; whoever it sweeps is shoved along (jump over it)
function ItemHandler.windmillStep(e, now)
	local p = e.def.place
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then e.lastA = nil return end
	local w = 2 * math.pi / (p.period or 2.2)
	local a1 = t * w
	local a0 = e.lastA or a1
	e.lastA = a1
	if a1 - a0 <= 0 then return end
	e.cd = e.cd or {}
	local c = e.pos
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - c
		local fl = Vector3.new(d.X, 0, d.Z)
		if fl.Magnitude <= (p.radius or 12) and fl.Magnitude > 0.8 and d.Y > -1 and d.Y < 8 and now >= (e.cd[tg.model] or 0) then
			local ang = math.atan2(fl.Z, fl.X) % (2 * math.pi)
			local s0 = a0 % (2 * math.pi)
			local sw = a1 - a0
			local rel = (ang - s0) % (2 * math.pi)
			if rel <= sw + 0.08 then
				e.cd[tg.model] = now + 0.8
				local tang = Vector3.new(-math.sin(ang), 0, math.cos(ang)) -- the way the arm is turning
				if d.Y > (p.jumpClear or 2.6) + 0.5 + 2.6 then
					fxEvent:FireAllClients("waveDodge", tg.model)
				elseif CombatUtil.isProtected(tg.model) then
					fxEvent:FireAllClients("block", tg.root.Position, tg.model)
				elseif push(tg.root, tang + fl.Unit * 0.25, p.knock or 32, p.lift or 0.35, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, tg.root.Position, tg.model, e.ownerId, p.knock or 32)
				end
			end
		end
	end
end
-- Candle: lights out for everyone but you (the darkness itself is drawn on each screen); bots lose their aim
function ItemHandler.lightsOut(char, root, def)
	char:SetAttribute("SOPCandleUntil", os.clock() + (def.duration or 6))
	fxEvent:FireAllClients("lightsOut", char, def.duration or 6)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 80)) do
		if not Players:GetPlayerFromCharacter(t.model) then t.model:SetAttribute("SOPInkUntil", os.clock() + (def.inkTime or 2.5)) end
	end
	return 1
end
-- Firefly Jar: a glowing bridge of fireflies straight ahead at foot level
function ItemHandler.fireflyBridge(char, root, def)
	local lk = root.CFrame.LookVector
	local fwd = Vector3.new(lk.X, 0, lk.Z)
	fwd = fwd.Magnitude > 0.1 and fwd.Unit or Vector3.new(0, 0, -1)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local g = ItemHandler.groundClear(root.Position, 8)
	local y = g and g.Position.Y or (root.Position.Y - (hum and hum.HipHeight or 2) - 1)
	local m = Instance.new("Model")
	m.Name = "SOPFireflyBridge"
	local n = def.tiles or 10
	local seg = (def.length or 40) / n
	for k = 1, n do
		local c = Vector3.new(root.Position.X, y - 0.2, root.Position.Z) + fwd * (seg * (k - 0.5) + 0.5)
		local tile = Instance.new("Part")
		tile.Name = "Firefly" .. k
		tile.Anchored = true tile.CanCollide = true tile.CanQuery = true tile.CanTouch = false tile.CastShadow = false
		tile.Material = Enum.Material.Neon tile.Color = Color3.fromRGB(240, 235, 110) tile.Transparency = 0.35
		tile.Size = Vector3.new(def.width or 4.5, 0.4, seg + 0.1)
		tile.CFrame = CFrame.lookAt(c, c + fwd)
		tile.Parent = m
	end
	m.Parent = placedFolder
	Debris:AddItem(m, def.life or 8)
	local gen = ItemHandler.roundGen
	task.delay((def.life or 8) - 0.05, function() if m.Parent and ItemHandler.roundGen ~= gen then m:Destroy() end end)
	fxEvent:FireAllClients("fireflyBridge", char, m, def.life or 8)
	return 1
end

-- ===== v157 batch V2 helpers (lead #13) =====
-- Hot Air Balloon: hover up high for 7 s; a sandbag drops on any enemy below you (3 bags); a hit pops it
function ItemHandler.hotAirOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local old = root:FindFirstChild("SOPHotAir") if old then old:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPHotAir"
	bv.MaxForce = Vector3.new(0, 4e4, 0)
	bv.P = 3000
	bv.Velocity = Vector3.new(0, 8, 0)
	bv.Parent = root
	local dur = def.duration or 7
	local top = root.Position.Y + (def.height or 14)
	char:SetAttribute("SOPHotAirUntil", os.clock() + dur)
	fxEvent:FireAllClients("hotAirOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local bags, nextBag = def.bags or 3, 0
		while bv.Parent and ItemHandler.roundGen == gen and os.clock() - t0 < dur and root.Parent and hum.Health > 0 do
			local y = root.Position.Y
			bv.Velocity = Vector3.new(0, math.clamp((top - y) * 2.5, -6, 10), 0)
			local now = os.clock()
			if bags > 0 and now >= nextBag then
				local best, bd = nil, def.dropR or 6
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					local d = t.root.Position - root.Position
					local fl = Vector3.new(d.X, 0, d.Z).Magnitude
					if fl <= bd and d.Y < -4 then best, bd = t, fl end
				end
				if best then
					bags -= 1
					nextBag = now + 0.8
					local from = root.Position - Vector3.new(0, 2, 0)
					fxEvent:FireAllClients("sandbag", char, from, best.model, bags)
					local tgt = best
					task.delay(0.35, function()
						if not tgt.root.Parent then return end
						local d = tgt.root.Position - from
						local dir = Vector3.new(d.X, 0, d.Z)
						if dir.Magnitude < 0.3 then dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
						if CombatUtil.isProtected(tgt.model) then
							fxEvent:FireAllClients("block", tgt.root.Position, tgt.model)
						elseif push(tgt.root, dir, def.knock or 34, def.lift or 0.15, knocker) then
							fxEvent:FireAllClients("hit", def.id, tgt.root.Position, tgt.model, ownerId, def.knock or 34)
						end
					end)
				end
			end
			task.wait(0.1)
		end
		local popped = not bv.Parent
		if bv.Parent then bv:Destroy() end
		if char.Parent then char:SetAttribute("SOPHotAirUntil", nil) end
		fxEvent:FireAllClients("hotAirOff", char, popped)
	end)
	return 1
end
-- Gumball Machine: one random flavour at the nearest enemy
local GUM_FLAVOURS = { "red", "blue", "green", "yellow", "pink" }
function ItemHandler.gumballShot(e, now)
	local p = e.def.place
	local from = e.pos + Vector3.new(0, 2.2, 0)
	local best, bd = nil, p.range or 30
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - from).Magnitude
		if dd < bd then best, bd = t, dd end
	end
	if not best then return end
	e.lastShot = now
	e.n = (e.n or 0) + 1
	local fl = GUM_FLAVOURS[math.random(1, #GUM_FLAVOURS)]
	fxEvent:FireAllClients("gumball", e.model, from, best.model, fl, p.flight or 0.4)
	local t = best
	task.delay(p.flight or 0.4, function()
		if not t.root.Parent or not t.hum or t.hum.Health <= 0 then return end
		local pos = t.root.Position
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", pos, t.model) return end
		local d = pos - from
		local dir = Vector3.new(d.X, 0, d.Z)
		local tn = os.clock()
		if fl == "red" then
			if push(t.root, dir, 40, 0.4, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, pos, t.model, e.ownerId, 40) end
		elseif fl == "blue" then
			push(t.root, dir, 12, 0.2, e.knocker)
			CombatUtil.setMod(t.hum, "item_gumblue", { mult = 0.4 }, 2)
		elseif fl == "green" then
			push(t.root, dir, 12, 0.2, e.knocker)
			CombatUtil.setMod(t.hum, "item_gumgreen", { noJump = true }, 3)
		elseif fl == "yellow" then
			push(t.root, dir, 16, 2.4, e.knocker)
		else
			push(t.root, dir, 12, 0.2, e.knocker)
			t.model:SetAttribute("SOPKnockVulnUntil", tn + 4)
			t.model:SetAttribute("SOPKnockVuln", 1.4)
		end
		fxEvent:FireAllClients("gumHit", t.model, pos, fl)
	end)
end
-- Catapult: fling them straight up, then a slow helpless float down
function ItemHandler.catapultFling(e, t)
	local p = e.def.place
	fxEvent:FireAllClients("catapultFire", e.model, t.model, t.root.Position)
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	for _, n in ipairs({ "SOPItemKnock", "SOPSkyUp", "SOPSkyFloat" }) do local o = t.root:FindFirstChild(n) if o then o:Destroy() end end
	local up = Instance.new("BodyVelocity")
	up.Name = "SOPSkyUp"
	up.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	up.P = 3000
	up.Velocity = Vector3.new(0, p.up or 95, 0)
	up.Parent = t.root
	Debris:AddItem(up, p.upTime or 0.35)
	stats.hits += 1
	local tn = os.clock()
	t.model:SetAttribute("SOPFloatyUntil", tn + (p.upTime or 0.35) + (p.floatTime or 3))
	t.model:SetAttribute("SOPFloatyMult", p.mult or 1.35)
	t.model:SetAttribute("LastItemHit", tn)
	task.delay((p.upTime or 0.35) + 0.05, function()
		if not t.root.Parent or up.Parent then return end -- (knocked out of the launch: no float)
		local fv = Instance.new("BodyVelocity")
		fv.Name = "SOPSkyFloat"
		fv.MaxForce = Vector3.new(1.5e4, 4e4, 1.5e4)
		fv.P = 3000
		fv.Velocity = Vector3.new(0, -(p.fall or 6), 0)
		fv.Parent = t.root
		Debris:AddItem(fv, p.floatTime or 3)
		fxEvent:FireAllClients("skyFloat", t.model, p.floatTime or 3)
	end)
end
-- Teapot: everyone close sits down for tea
function ItemHandler.teaParty(char, root, def, knocker)
	local n = 0
	fxEvent:FireAllClients("teaPour", char, root.Position, def.radius or 12)
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 12)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			local dur = def.sitTime or 2
			CombatUtil.setMod(t.hum, "item_tea", { freeze = true, noJump = true }, dur)
			pcall(function() t.hum.Sit = true end)
			t.model:SetAttribute("LastItemHit", os.clock())
			fxEvent:FireAllClients("teaSit", t.model, dur)
			local hm = t.hum
			task.delay(dur, function() if hm.Parent then pcall(function() hm.Sit = false end) end end)
		end
	end
	return n
end

-- ===== v159 batch W1 helpers (lead #13) =====
-- the direction from pos to the nearest edge of the pillar it stands on (nil without an arena)
local edgeCache = nil
function ItemHandler.nearestEdgeDir(pos)
	if not edgeCache then
		edgeCache = {}
		local arena = Workspace:FindFirstChild("Arena")
		if arena then
			for _, m in ipairs(arena:GetChildren()) do
				if m:IsA("Model") and (m.Name:match("^Outer%d+$") or m.Name == "MiddlePillar") then
					local ok, cf, size = pcall(function() return m:GetBoundingBox() end)
					if ok then table.insert(edgeCache, { cx = cf.Position.X, cz = cf.Position.Z, hx = size.X / 2, hz = size.Z / 2 }) end
				end
			end
		end
	end
	local best, bd = nil, math.huge
	for _, pl in ipairs(edgeCache) do
		local dx, dz = math.max(0, math.abs(pos.X - pl.cx) - pl.hx), math.max(0, math.abs(pos.Z - pl.cz) - pl.hz)
		local d = dx * dx + dz * dz
		if d < bd then best, bd = pl, d end
	end
	if not best then return nil end
	local ex, ez = best.hx - math.abs(pos.X - best.cx), best.hz - math.abs(pos.Z - best.cz)
	if ex < ez then return Vector3.new(pos.X >= best.cx and 1 or -1, 0, 0) end
	return Vector3.new(0, 0, pos.Z >= best.cz and 1 or -1)
end
-- Octopus: grab the nearest enemy, reel them in, hurl them toward the nearest edge
function ItemHandler.octoGrab(e, now)
	local p = e.def.place
	local c = e.pos + Vector3.new(0, 1.5, 0)
	local best, bd = nil, p.grab or 10
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local dd = (t.root.Position - c).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then return end
	e.busy = true
	e.lastGrab = now
	local t = best
	if e.knocker then KnockTag:tag(t.model, e.knocker) end
	fxEvent:FireAllClients("octoGrab", e.model, t.model, p.pull + p.hold)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (p.pull or 0.5) + (p.hold or 0.6) and t.root.Parent and ItemHandler.roundGen == gen do
			local d = (c + (e.dir * -2.2)) - t.root.Position
			local o = t.root:FindFirstChild("SOPTentacle") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTentacle"
			bv.MaxForce = Vector3.new(4e4, 4e4, 4e4)
			bv.P = 3000
			bv.Velocity = d.Magnitude > 0.5 and d.Unit * math.min(30, d.Magnitude * 6) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.15)
			task.wait(0.05)
		end
		local o = t.root:FindFirstChild("SOPTentacle") if o then o:Destroy() end
		e.busy = false
		e.thrown = (e.thrown or 0) + 1
		if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local dir = ItemHandler.nearestEdgeDir(t.root.Position)
		if not dir then local d = t.root.Position - e.pos dir = Vector3.new(d.X, 0, d.Z) end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		fxEvent:FireAllClients("octoThrow", e.model, t.model, t.root.Position, dir)
		if push(t.root, dir, p.knock or 50, p.lift or 0.45, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 50)
		end
	end)
end
-- Cotton Candy: sugar rush (zoom the way they face), then the crash (asleep)
function ItemHandler.sugarRush(model, root, pj, knocker)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("sugarRush", model, pj.rushTime or 2)
	task.spawn(function()
		task.wait(0.4) -- (let the hit's knock play out)
		local t0 = os.clock()
		while os.clock() - t0 < (pj.rushTime or 2) and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			if not root:FindFirstChild("SOPItemKnock") then
				local lk = root.CFrame.LookVector
				local f = Vector3.new(lk.X, 0, lk.Z)
				f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
				local o = root:FindFirstChild("SOPSugar") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPSugar"
				bv.MaxForce = Vector3.new(2e4, 0, 2e4)
				bv.P = 3000
				bv.Velocity = f * (pj.rushSpeed or 26)
				bv.Parent = root
				Debris:AddItem(bv, 0.15)
			end
			task.wait(0.1)
		end
		if not root.Parent or hum.Health <= 0 or ItemHandler.roundGen ~= gen then return end
		CombatUtil.setMod(hum, "item_sugarcrash", { freeze = true, noJump = true }, pj.crashTime or 1.5)
		fxEvent:FireAllClients("sugarCrash", model, pj.crashTime or 1.5)
	end)
end
-- Tuba: OOM pulls everyone close in, PAH blasts them away
function ItemHandler.oomPah(char, root, def, knocker, ownerId)
	local c = root.Position
	fxEvent:FireAllClients("oom", char, c, def.pullR or 14)
	for _, t in ipairs(CombatUtil.inRadius(c, char, def.pullR or 14)) do
		if not CombatUtil.isProtected(t.model) then
			local d = c - t.root.Position
			local o = t.root:FindFirstChild("SOPOom") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPOom"
			bv.MaxForce = Vector3.new(3e4, 0, 3e4)
			bv.P = 3000
			bv.Velocity = Vector3.new(d.X, 0, d.Z).Magnitude > 0.5 and Vector3.new(d.X, 0, d.Z).Unit * (def.pull or 30) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, def.pullTime or 0.35)
			if knocker then KnockTag:tag(t.model, knocker) end
		end
	end
	local gen = ItemHandler.roundGen
	task.delay(def.gap or 0.55, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local c2 = root.Position
		fxEvent:FireAllClients("pah", char, c2, def.pushR or 9)
		for _, t in ipairs(CombatUtil.inRadius(c2, char, def.pushR or 9)) do
			local d = t.root.Position - c2
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 44, def.lift or 0.45, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 44)
			end
		end
	end)
	return 1
end
-- Rubik's Cube: everyone close (you too) swaps places at random
function ItemHandler.cubeShuffle(char, root, def, knocker)
	local group = { { model = char, root = root } }
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 40)) do
		if not CombatUtil.isProtected(t.model) then table.insert(group, t) end
	end
	fxEvent:FireAllClients("cubeTwist", char, root.Position, #group)
	if #group < 2 then return 0 end
	local spots = {}
	for k, g in ipairs(group) do spots[k] = g.root.Position end
	-- a random derangement (nobody keeps their own spot)
	local idx = {}
	for k = 1, #group do idx[k] = k end
	for k = #idx, 2, -1 do local j = math.random(1, k - 1) idx[k], idx[j] = idx[j], idx[k] end -- Sattolo's shuffle: one big cycle
	for k, g in ipairs(group) do
		local to = spots[idx[k]]
		local lk = g.root.CFrame.LookVector
		for _, n in ipairs({ "SOPItemKnock" }) do local o = g.root:FindFirstChild(n) if o then o:Destroy() end end
		g.root.AssemblyLinearVelocity = Vector3.zero
		g.root.CFrame = CFrame.lookAt(to, to + Vector3.new(lk.X, 0, lk.Z + 1e-3))
		if g.model ~= char then
			if knocker then KnockTag:tag(g.model, knocker) end
			g.model:SetAttribute("LastItemHit", os.clock())
		end
		fxEvent:FireAllClients("cubeSwap", g.model, spots[k], to)
	end
	stats.hits += #group - 1
	return #group - 1
end
-- Kazoo: everyone close gets the giggles (keeps freezing up laughing)
function ItemHandler.kazooGiggles(char, root, def, knocker)
	fxEvent:FireAllClients("kazoo", char, root.Position, def.radius or 12)
	local gen = ItemHandler.roundGen
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 12)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("SOPGiggleUntil", os.clock() + (def.duration or 3))
			fxEvent:FireAllClients("giggles", t.model, def.duration or 3)
			local hm = t.hum
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < (def.duration or 3) and hm.Parent and ItemHandler.roundGen == gen do
					CombatUtil.setMod(hm, "item_giggle", { freeze = true, noJump = true }, def.freeze or 0.35)
					task.wait(def.every or 0.8)
				end
			end)
		end
	end
	return 1
end

-- ===== v160 batch W2 helpers (lead #14) =====
-- Hamster Ball: roll in a ball; the edge of the ground is a bouncy wall for you; bump whoever you roll into
function ItemHandler.hamsterOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 6
	char:SetAttribute("SOPHamsterUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_hamster", { mult = def.speedMult or 1.3 }, dur)
	fxEvent:FireAllClients("hamsterOn", char, dur)
	local gen = ItemHandler.roundGen
	local cd = {}
	task.spawn(function()
		local t0 = os.clock()
		local lastGood, lastBounce = nil, 0
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen and (char:GetAttribute("SOPHamsterUntil") or 0) > 0 do
			local now = os.clock()
			local pos = root.Position
			local g = ItemHandler.groundClear(pos, 9)
			if g then lastGood = pos end
			local kb = root:FindFirstChild("SOPItemKnock")
			local v = kb and kb.Velocity or root.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z)
			local bounceDir = nil
			if now - lastBounce > 0.3 then
				if g and hv.Magnitude > 4 then
					local ahead = pos + hv.Unit * math.clamp(hv.Magnitude * 0.18, 2, 6)
					if not ItemHandler.groundClear(ahead + Vector3.new(0, 2, 0), 14) then bounceDir = -hv.Unit end
				elseif not g and lastGood and pos.Y > lastGood.Y - 8 then
					local back = lastGood - pos
					back = Vector3.new(back.X, 0, back.Z)
					if back.Magnitude > 0.2 then bounceDir = back.Unit end
				end
			end
			if bounceDir then
				lastBounce = now
				for _, n in ipairs({ "SOPItemKnock", "SOPHamBounce" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPHamBounce"
				bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				bv.P = 3000
				bv.Velocity = bounceDir * math.max(hv.Magnitude * 0.8, 24) + Vector3.new(0, 16, 0)
				bv.Parent = root
				Debris:AddItem(bv, 0.28)
				fxEvent:FireAllClients("hamsterBounce", char, pos)
			end
			for _, t in ipairs(CombatUtil.inRadius(pos, char, 3.6)) do
				if now >= (cd[t.model] or 0) then
					cd[t.model] = now + 0.8
					local d = t.root.Position - pos
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.bump or 24, def.bumpLift or 0.35, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.bump or 24)
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPHamsterUntil", nil) end
		fxEvent:FireAllClients("hamsterOff", char)
	end)
	return 1
end
-- Toy Train: chugs on (steering toward enemies), hitches whoever it touches behind it, derails at the end
function ItemHandler.trainStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.cars = e.cars or {}
	e.rpos = e.rpos or e.pos
	local dir = e.dir
	-- steer gently toward the nearest enemy ahead that isn't on board yet
	local onBoard = {}
	for _, c in ipairs(e.cars) do onBoard[c.model] = true end
	local best, bd = nil, p.sight or 40
	for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
		if not onBoard[t.model] then
			local d = t.root.Position - e.rpos
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude < bd and f.Magnitude > 0.5 and f.Unit:Dot(dir) > -0.2 then best, bd = f.Unit, f.Magnitude end
		end
	end
	if best and not e.falling then
		local cross = dir.X * best.Z - dir.Z * best.X
		local ang = math.atan2(cross, dir:Dot(best))
		local stepA = math.clamp(ang, -(p.turn or 1.3) * dt, (p.turn or 1.3) * dt)
		local c, s = math.cos(stepA), math.sin(stepA)
		dir = Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c).Unit
		e.dir = dir
	end
	local nxt = e.rpos + dir * (p.speed or 9) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then
			nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
		else
			e.falling = true
			e.fallT = now
			e.vy = 0
		end
	end
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		nxt = nxt + Vector3.new(0, e.vy * dt, 0)
	end
	e.rpos = nxt
	e.pos = nxt
	local bob = math.sin(now * 18) * 0.06
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) + Vector3.new(0, bob, 0))
	if e.falling then
		if not e.derailed then ItemHandler.trainDerail(e) end
		return
	end
	-- hitch whoever the engine touches
	if #e.cars < (p.maxCars or 4) then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			if not onBoard[t.model] then
				local d = t.root.Position - (nxt + dir * 1.2)
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hitch or 2.8) and d.Y > -2 and d.Y < 6 then
					if CombatUtil.isProtected(t.model) then
						if now >= (e.blockT or 0) then e.blockT = now + 1 fxEvent:FireAllClients("block", t.root.Position, t.model) end
					else
						table.insert(e.cars, t)
						onBoard[t.model] = true
						if e.knocker then KnockTag:tag(t.model, e.knocker) end
						t.model:SetAttribute("LastItemHit", now)
						stats.hits += 1
						fxEvent:FireAllClients("trainHitch", e.model, t.model, #e.cars)
						if #e.cars >= (p.maxCars or 4) then break end
					end
				end
			end
		end
	end
	-- tow the carriages in a line behind the engine
	for k = #e.cars, 1, -1 do
		local t = e.cars[k]
		if not t.root.Parent or t.hum.Health <= 0 or t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then
			table.remove(e.cars, k) -- knocked off the train (or shielded): they're free
			local o = t.root.Parent and t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
		else
			local goal = nxt - dir * (p.gap or 3.4) * k + Vector3.new(0, 3, 0)
			local d = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTrain"
			bv.MaxForce = Vector3.new(4e4, 2e4, 4e4)
			bv.P = 3000
			bv.Velocity = d.Magnitude > 0.3 and d.Unit * math.min(45, d.Magnitude * 8) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
		end
	end
end
function ItemHandler.trainDerail(e)
	if e.derailed then return end
	e.derailed = true
	local p = e.def.place
	local dir = e.dir
	local right = Vector3.new(-dir.Z, 0, dir.X)
	fxEvent:FireAllClients("trainDerail", e.model, e.rpos or e.pos, #(e.cars or {}))
	for k, t in ipairs(e.cars or {}) do
		local o = t.root.Parent and t.root:FindFirstChild("SOPTrain") if o then o:Destroy() end
		if t.root.Parent and t.hum.Health > 0 then
			local side = (k % 2 == 1) and right or -right
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, side + dir * 0.6, p.knock or 46, p.lift or 0.5, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 46)
			end
		end
	end
	e.cars = {}
end
-- Dartboard: the owner's hits fly at the board; whoever reaches it sticks like a dart
ItemHandler.dartOf = setmetatable({}, { __mode = "k" })
function ItemHandler.dartAim(kc, model, root)
	local e = ItemHandler.dartOf[kc]
	if not e or e.dead or not e.model or not e.model.Parent then return nil end
	local d = e.pos - root.Position
	local f = Vector3.new(d.X, 0, d.Z)
	if f.Magnitude < 1.5 then return nil end
	e.flying = e.flying or setmetatable({}, { __mode = "k" })
	e.flying[model] = os.clock() + 1.6
	fxEvent:FireAllClients("dartAim", model, e.model)
	return f.Unit
end
function ItemHandler.dartStep(e, now)
	local p = e.def.place
	if not e.flying then return end
	local c = e.pos + Vector3.new(0, 2.5, 0)
	for model, untilT in pairs(e.flying) do
		local root = model.Parent and model:FindFirstChild("HumanoidRootPart")
		if not root or now > untilT then
			e.flying[model] = nil
		else
			local d = root.Position - c
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.catchR or 3.4) and math.abs(d.Y) < 6 then
				e.flying[model] = nil
				local hm = model:FindFirstChildOfClass("Humanoid")
				for _, n in ipairs({ "SOPItemKnock" }) do local o = root:FindFirstChild(n) if o then o:Destroy() end end
				local face = e.model:GetPivot().LookVector
				local spot = c + Vector3.new(face.X, 0, face.Z).Unit * 1.6
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.lookAt(spot, spot + Vector3.new(face.X, 0, face.Z))
				local hold = Instance.new("BodyVelocity")
				hold.Name = "SOPDartStick"
				hold.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				hold.P = 5000
				hold.Velocity = Vector3.zero
				hold.Parent = root
				Debris:AddItem(hold, p.stick or 1.5)
				if hm then CombatUtil.setMod(hm, "item_dart", { freeze = true, noJump = true }, p.stick or 1.5) end
				model:SetAttribute("SOPKnockVulnUntil", now + (p.stick or 1.5) + 1.5)
				model:SetAttribute("SOPKnockVuln", math.max(model:GetAttribute("SOPKnockVuln") or 1, p.mult or 1.3))
				model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("bullseye", e.model, model, spot, p.stick or 1.5)
			end
		end
	end
end
-- Lighthouse: a sweeping searchlight; whoever it passes is dazzled (frozen a moment, easier to knock)
function ItemHandler.lighthouseStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.6) then return end
	e.beamT0 = e.beamT0 or now
	local a = (now - e.beamT0) / (p.rev or 3.2) * math.pi * 2
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local right = Vector3.new(-dir.Z, 0, dir.X)
	e.lit = e.lit or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = math.abs(d:Dot(right))
		if along > 0.5 and along <= (p.beam or 34) and lat <= (p.width or 2.2) + along * 0.06 and d.Y > -4 and d.Y < 10 and now >= (e.lit[t.model] or 0) then
			e.lit[t.model] = now + (p.rev or 3.2) * 0.8
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				CombatUtil.setMod(t.hum, "item_dazzle", { freeze = true, noJump = true }, p.stun or 0.9)
				t.model:SetAttribute("SOPKnockVulnUntil", now + (p.markTime or 3))
				t.model:SetAttribute("SOPKnockVuln", math.max(t.model:GetAttribute("SOPKnockVuln") or 1, p.mult or 1.3))
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("dazzled", t.model, p.stun or 0.9, e.model)
			end
		end
	end
end
-- Yarn Ball: tie the victim to the nearest other enemy; knock one away and the other is dragged along
function ItemHandler.yarnTie(model, root, pj, knocker, shooter)
	local best, bd = nil, pj.tieR or 22
	for _, t in ipairs(CombatUtil.getTargets(shooter)) do
		if t.model ~= model and not CombatUtil.isProtected(t.model) then
			local dd = (t.root.Position - root.Position).Magnitude
			if dd < bd then best, bd = t, dd end
		end
	end
	if not best then
		local hm = model:FindFirstChildOfClass("Humanoid")
		if hm then CombatUtil.setMod(hm, "item_yarn", { mult = 0.6 }, 2) end
		fxEvent:FireAllClients("yarnTangle", model, 2)
		return false
	end
	local A, Bm = { model = model, root = root }, best
	local L = pj.len or 9
	local dur = pj.tieTime or 5
	if knocker then KnockTag:tag(Bm.model, knocker) end
	model:SetAttribute("SOPYarnUntil", os.clock() + dur)
	Bm.model:SetAttribute("SOPYarnUntil", os.clock() + dur)
	fxEvent:FireAllClients("yarnTie", model, Bm.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and A.root.Parent and Bm.root.Parent and ItemHandler.roundGen == gen do
			local d = Bm.root.Position - A.root.Position
			local dist = d.Magnitude
			if dist > L and dist < 120 then
				local function speedOf(r)
					local kb = r:FindFirstChild("SOPItemKnock")
					local v = kb and kb.Velocity or r.AssemblyLinearVelocity
					return v.Magnitude, kb ~= nil
				end
				local sa, ka = speedOf(A.root)
				local sb, kbb = speedOf(Bm.root)
				local excess = dist - L
				local u = d.Unit
				local function drag(r, toward, extra)
					if CombatUtil.isProtected(r.Parent) then return end
					local o = r:FindFirstChild("SOPYarn") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPYarn"
					bv.MaxForce = Vector3.new(4e4, 3e4, 4e4)
					bv.P = 3000
					bv.Velocity = toward * math.min(70, excess * 10 + extra)
					bv.Parent = r
					Debris:AddItem(bv, 0.12)
				end
				if (kbb and not ka) or sb > sa + 6 then
					drag(A.root, u, sb * 0.8)
				elseif (ka and not kbb) or sa > sb + 6 then
					drag(Bm.root, -u, sa * 0.8)
				else
					drag(A.root, u, 0)
					drag(Bm.root, -u, 0)
				end
			end
			task.wait(0.05)
		end
		for _, r in ipairs({ A, Bm }) do
			if r.model.Parent then r.model:SetAttribute("SOPYarnUntil", nil) end
		end
		fxEvent:FireAllClients("yarnSnap", A.model, Bm.model)
	end)
	return true
end

-- ===== v161 batch X1 helpers (lead #14) =====
-- Hedgehog: a spiky ball; enemies who touch it are pricked; its owner can kick it rolling
function ItemHandler.hogStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	e.vel = e.vel or Vector3.zero
	e.rpos = e.rpos or e.pos
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	-- the owner kicks it
	local orr = e.owner and e.owner.Parent and e.owner:FindFirstChild("HumanoidRootPart")
	if orr and now >= (e.kickCd or 0) then
		local d = e.rpos - orr.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.kickR or 2.8) and math.abs(d.Y + 2.5) < 4 then
			local v = orr.AssemblyLinearVelocity
			local mv = Vector3.new(v.X, 0, v.Z)
			local dir = mv.Magnitude > 3 and mv.Unit or (f.Magnitude > 0.2 and f.Unit or Vector3.new(orr.CFrame.LookVector.X, 0, orr.CFrame.LookVector.Z).Unit)
			e.vel = dir * (p.kick or 34)
			e.kickCd = now + 0.6
			fxEvent:FireAllClients("hogKick", e.model, e.rpos)
		end
	end
	-- roll
	local sp = e.vel.Magnitude
	if sp > 0.5 then
		local nxt = e.rpos + e.vel * dt
		if not e.falling then
			local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
			if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
		end
		if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
		e.spin = (e.spin or 0) + sp * dt / 1.2
		local dir = e.vel.Unit
		e.rpos = nxt
		e.pos = nxt
		e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.new(0, 1.2, 0) * CFrame.Angles(-e.spin, 0, 0) * CFrame.new(0, -1.2, 0))
		e.vel = dir * math.max(0, sp - (p.friction or 14) * dt)
	end
	if e.falling then return end
	-- prick whoever touches it
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.rpos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.touch or 2.4) + (sp > 4 and 0.6 or 0) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.0
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = sp > 4 and (e.vel.Unit + (f.Magnitude > 0.2 and f.Unit or Vector3.zero) * 0.5) or f
				local k = (p.prick or 28) + sp * 0.6
				fxEvent:FireAllClients("prick", e.model, t.model, t.root.Position)
				if push(t.root, dir, k, p.prickLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, k)
				end
				if sp > 4 then e.vel = e.vel * 0.7 end
			end
		end
	end
end
-- Popcorn: every landing from a jump pops a burst that knocks everyone near
function ItemHandler.popcornOn(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPPopcornUntil", os.clock() + dur)
	fxEvent:FireAllClients("popcornOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local airT, lastPop = nil, 0
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			local now = os.clock()
			local g = ItemHandler.groundClear(root.Position, 4.2)
			if not g then
				airT = airT or now
			else
				if airT and now - airT >= (def.airMin or 0.25) and now - lastPop >= (def.popCd or 0.5) then
					lastPop = now
					local c = g.Position + Vector3.new(0, 1, 0)
					fxEvent:FireAllClients("popcornPop", char, c, def.radius or 7)
					for _, t in ipairs(CombatUtil.inRadius(c, char, def.radius or 7)) do
						local d = t.root.Position - c
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 34, def.lift or 0.6, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
						end
					end
				end
				airT = nil
			end
			task.wait(0.03)
		end
		if char.Parent then char:SetAttribute("SOPPopcornUntil", nil) end
		fxEvent:FireAllClients("popcornOff", char)
	end)
	return 1
end
-- Xylophone: musical chairs; when the music stops, one fewer spot than players: whoever has no spot is blasted
function ItemHandler.xyloChairs(char, root, def, knocker, ownerId)
	local players = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 24)) do
		if not CombatUtil.isProtected(t.model) then table.insert(players, t) end
	end
	fxEvent:FireAllClients("xyloMusic", char, root.Position, def.musicTime or 3, #players)
	if #players == 0 then return 0 end
	for _, t in ipairs(players) do
		if knocker then KnockTag:tag(t.model, knocker) end
		fxEvent:FireAllClients("xyloListen", t.model, def.musicTime or 3)
	end
	local gen = ItemHandler.roundGen
	task.delay(def.musicTime or 3, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local c = root.Position
		local n = math.max(1, #players - 1)
		local spots = {}
		local a0 = math.random() * math.pi * 2
		for k = 1, n do
			for _try = 1, 6 do
				local a = a0 + (k - 1) * (math.pi * 2 / n) + (math.random() - 0.5) * 0.6
				local r = (def.spotMin or 5) + math.random() * ((def.spotMax or 10) - (def.spotMin or 5))
				local q = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				local g = ItemHandler.groundClear(q + Vector3.new(0, 4, 0), 14)
				if g then table.insert(spots, g.Position) break end
			end
		end
		if #spots == 0 then table.insert(spots, (ItemHandler.groundClear(c, 8) or { Position = c - Vector3.new(0, 3, 0) }).Position) end
		fxEvent:FireAllClients("xyloStop", char, spots, def.chairTime or 1.6)
		task.delay(def.chairTime or 1.6, function()
			if ItemHandler.roundGen ~= gen then return end
			local taken = {}
			for _, t in ipairs(players) do
				if t.root.Parent and t.hum.Health > 0 then
					local safe = false
					for k, sp in ipairs(spots) do
						local d = t.root.Position - sp
						if not taken[k] and Vector3.new(d.X, 0, d.Z).Magnitude <= (def.spotR or 2.6) and d.Y > -1 and d.Y < 7 then
							taken[k] = true
							safe = true
							break
						end
					end
					if safe then
						fxEvent:FireAllClients("xyloSafe", t.model, t.root.Position)
					elseif CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						local d = t.root.Position - (root.Parent and root.Position or c)
						fxEvent:FireAllClients("xyloOut", t.model, t.root.Position)
						if push(t.root, Vector3.new(d.X, 0, d.Z), def.knock or 52, def.lift or 0.6, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 52)
						end
					end
				end
			end
		end)
	end)
	return #players
end
-- Lawnmower: mows an outward spiral; anyone it runs over is thrown out of the spiral
function ItemHandler.mowerStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.center = e.center or e.pos
	e.theta = e.theta or math.atan2(e.dir.Z, e.dir.X) - math.pi / 2
	e.th0 = e.th0 or e.theta
	local b = p.growth or 1.1
	local r = (p.r0 or 2) + b * (e.theta - e.th0)
	e.theta += (p.speed or 10) * dt / math.max(r, 1.5)
	r = (p.r0 or 2) + b * (e.theta - e.th0)
	local q = e.center + Vector3.new(math.cos(e.theta) * r, 0, math.sin(e.theta) * r)
	if not e.falling then
		local g = ItemHandler.groundClear(q + Vector3.new(0, 3, 0), 6)
		if g then q = Vector3.new(q.X, g.Position.Y, q.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	local prev = e.rpos or e.pos
	if e.falling then
		e.vy = (e.vy or 0) - 70 * dt
		q = Vector3.new(prev.X, prev.Y + e.vy * dt, prev.Z) + (e.mdir or Vector3.zero) * (p.speed or 10) * dt
	end
	local mv = Vector3.new(q.X - prev.X, 0, q.Z - prev.Z)
	if mv.Magnitude > 0.01 then e.mdir = mv.Unit end
	e.rpos = q
	e.pos = q
	if e.mdir then e.model:PivotTo(CFrame.lookAt(q, q + e.mdir)) end
	if e.falling then return end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - q
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hit or 2.4) and d.Y > -1 and d.Y < 6 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 1.0
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local out = t.root.Position - e.center
				out = Vector3.new(out.X, 0, out.Z)
				if out.Magnitude < 0.5 then out = e.mdir or Vector3.new(1, 0, 0) end
				fxEvent:FireAllClients("mowed", e.model, t.model, t.root.Position)
				if push(t.root, out, p.knock or 38, p.lift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
				end
			end
		end
	end
end
-- Volcano: rumble, ERUPT (launch everyone close), then a spreading lava pool gives hot feet
function ItemHandler.volcanoStep(e, now)
	local p = e.def.place
	local age = now - e.t0
	if not e.erupted then
		if age >= (p.rumble or 1.5) then
			e.erupted = true
			e.eruptT = now
			fxEvent:FireAllClients("erupt", e.model, e.pos, p.poolTime or 6, p.pool0 or 3, p.pool1 or 13)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local d = t.root.Position - e.pos
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.blastR or 6) and d.Y > -2 and d.Y < 10 then
					e.cd = e.cd or setmetatable({}, { __mode = "k" })
					e.cd[t.model] = now + 1.2 -- (launched: no hot feet on the way up)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.blast or 30, p.blastLift or 2.2, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.blast or 30)
					end
				end
			end
		end
		return
	end
	local k = math.clamp((now - e.eruptT) / (p.poolTime or 6), 0, 1)
	local R = (p.pool0 or 3) + ((p.pool1 or 13) - (p.pool0 or 3)) * k
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= R and d.Y > -1 and d.Y < 4.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + (p.hotCd or 0.7)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				fxEvent:FireAllClients("hotFeet", t.model, t.root.Position)
				if push(t.root, f.Magnitude > 0.3 and f or Vector3.new(1, 0, 0), p.hot or 26, p.hotLift or 0.9, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.hot or 26)
				end
			end
		end
	end
end

-- ===== v163 batch X2 helpers (lead #14) =====
-- Sombrero: siesta shade (CombatUtil.setMod refuses harmful modifiers while it lasts)
CombatUtil.onShadeBlock = function(ch, id)
	local r = ch:FindFirstChild("HumanoidRootPart")
	ItemHandler._shadeT = ItemHandler._shadeT or setmetatable({}, { __mode = "k" })
	if r and os.clock() - (ItemHandler._shadeT[ch] or 0) > 0.4 then
		ItemHandler._shadeT[ch] = os.clock()
		fxEvent:FireAllClients("shadeBlock", ch, r.Position)
	end
end
function ItemHandler.siesta(char, root, def)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 8
	char:SetAttribute("SOPShadeUntil", os.clock() + dur)
	local n = CombatUtil.clearBad and CombatUtil.clearBad(hum) or 0
	for _, a in ipairs({ "SOPFrozenUntil", "SOPSleepUntil", "SOPGiggleUntil" }) do if char:GetAttribute(a) then char:SetAttribute(a, nil) end end
	fxEvent:FireAllClients("siestaOn", char, dur, n)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		if char.Parent then char:SetAttribute("SOPShadeUntil", nil) end
		fxEvent:FireAllClients("siestaOff", char)
	end)
	return 1
end
-- Scarecrow: whoever keeps their back to it gets a BOO and leaps the way they face
function ItemHandler.scarecrowStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.6) then return end
	e.back = e.back or setmetatable({}, { __mode = "k" })
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local c = e.pos + Vector3.new(0, 2, 0)
	-- the head turns to stare at the nearest enemy
	local near, nd = nil, p.radius or 14
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - c
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < nd then near, nd = f, f.Magnitude end
		if f.Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 and now >= (e.cd[t.model] or 0) and f.Magnitude > 0.5 then
			local lk = t.root.CFrame.LookVector
			local look = Vector3.new(lk.X, 0, lk.Z)
			local away = look.Magnitude > 0.1 and look.Unit:Dot(-f.Unit) < -0.3 -- facing away from the scarecrow
			if away then
				e.back[t.model] = (e.back[t.model] or 0) + dt
				if e.back[t.model] >= (p.backTime or 0.6) then
					e.back[t.model] = 0
					e.cd[t.model] = now + (p.cd or 2.5)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						fxEvent:FireAllClients("boo", e.model, t.model, t.root.Position)
						if push(t.root, look, p.knock or 40, p.lift or 0.5, e.knocker) then
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 40)
						end
					end
				end
			else
				e.back[t.model] = 0
			end
		end
	end
	if near and near.Magnitude > 0.5 and e.model.Parent then
		local base = e.basePivot or e.model:GetPivot()
		e.basePivot = base
		local want = near.Unit
		e.model:PivotTo(CFrame.lookAt(base.Position, base.Position + want)) -- (the model's front is the pivot's -Z: it stares at the enemy)
	end
end
-- Fire Hydrant: three water jets; anyone in a jet is hosed along it
function ItemHandler.hydrantStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.6) then return end
	local f = e.facing or e.dir
	local right = Vector3.new(-f.Z, 0, f.X)
	local jets = { right, -right, f } -- (left, right, and the front nozzle: the way you looked)
	e.jetDirs = jets
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if d.Y > -1 and d.Y < 6 then
			for _, j in ipairs(jets) do
				local along = d.X * j.X + d.Z * j.Z
				local lat = math.abs(d.X * j.Z - d.Z * j.X)
				if along > 0.5 and along <= (p.length or 16) and lat <= (p.width or 2.4) then
					if CombatUtil.isProtected(t.model) then break end
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					local o = t.root:FindFirstChild("SOPHose") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPHose"
					bv.MaxForce = Vector3.new(3e4, 1e4, 3e4)
					bv.P = 3000
					bv.Velocity = j * (p.push or 30) + Vector3.new(0, 4, 0)
					bv.Parent = t.root
					Debris:AddItem(bv, 0.15)
					t.model:SetAttribute("LastItemHit", now)
					e.hosed = e.hosed or setmetatable({}, { __mode = "k" })
					if now - (e.hosed[t.model] or 0) > 1 then e.hosed[t.model] = now fxEvent:FireAllClients("hosed", t.model, t.root.Position) stats.hits += 1 end
					break
				end
			end
		end
	end
end
-- Harmonica: everyone near gets the blues (their hits knock half as far)
function ItemHandler.blues(char, root, def, knocker)
	fxEvent:FireAllClients("harmonica", char, root.Position, def.radius or 14)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("SOPBluesUntil", os.clock() + (def.duration or 6))
			t.model:SetAttribute("SOPBluesMult", def.mult or 0.5)
			t.model:SetAttribute("LastItemHit", os.clock())
			fxEvent:FireAllClients("blues", t.model, def.duration or 6)
		end
	end
	return n
end
-- Rocking Horse: ride it; every buck kicks whoever is right behind you
function ItemHandler.rodeo(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 7
	char:SetAttribute("SOPRodeoUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_rodeo", { mult = def.speedMult or 1.45 }, dur)
	fxEvent:FireAllClients("rodeoOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local nextBuck = t0 + (def.every or 1.2)
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			if os.clock() >= nextBuck then
				nextBuck = os.clock() + (def.every or 1.2)
				local lk = root.CFrame.LookVector
				local back = -Vector3.new(lk.X, 0, lk.Z)
				back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
				fxEvent:FireAllClients("buck", char, root.Position + back * 2)
				for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.reach or 6)) do
					local d = t.root.Position - root.Position
					local f = Vector3.new(d.X, 0, d.Z)
					if f.Magnitude > 0.3 and f.Unit:Dot(back) > 0.35 and math.abs(d.Y) < 5 then
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, back, def.knock or 40, def.lift or 0.55, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPRodeoUntil", nil) end
		fxEvent:FireAllClients("rodeoOff", char)
	end)
	return 1
end

-- ===== v164 batch Y1 helpers (lead #14) =====
-- Cauldron: after the brew, everyone near turns into a frog (no items, slow, keeps hopping the way they face)
function ItemHandler.frogCurse(e)
	local p = e.def.place
	fxEvent:FireAllClients("cauldronPoof", e.model, e.pos, p.radius or 14)
	local gen = ItemHandler.roundGen
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dur = p.frogTime or 4
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("SOPFrogUntil", os.clock() + dur)
				t.model:SetAttribute("SOPHoneyUntil", os.clock() + dur) -- (no items: perform() refuses)
				t.model:SetAttribute("LastItemHit", os.clock())
				CombatUtil.setMod(t.hum, "item_frog", { mult = p.slow or 0.3 }, dur)
				stats.hits += 1
				fxEvent:FireAllClients("frog", t.model, dur)
				local root, hm, model = t.root, t.hum, t.model
				task.spawn(function()
					local t0 = os.clock()
					while os.clock() - t0 < dur and root.Parent and hm.Health > 0 and ItemHandler.roundGen == gen do
						task.wait(p.hopEvery or 0.75)
						if not root.Parent or (model:GetAttribute("SOPFrogUntil") or 0) <= os.clock() then break end
						if not root:FindFirstChild("SOPItemKnock") then
							local lk = root.CFrame.LookVector
							local f = Vector3.new(lk.X, 0, lk.Z)
							f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
							local o = root:FindFirstChild("SOPFrogHop") if o then o:Destroy() end
							local bv = Instance.new("BodyVelocity")
							bv.Name = "SOPFrogHop"
							bv.MaxForce = Vector3.new(2e4, 2e4, 2e4)
							bv.P = 3000
							bv.Velocity = f * (p.hop or 18) + Vector3.new(0, p.hopUp or 28, 0)
							bv.Parent = root
							Debris:AddItem(bv, 0.2)
							fxEvent:FireAllClients("frogHop", model, root.Position)
						end
					end
					if model.Parent then model:SetAttribute("SOPFrogUntil", nil) end
					fxEvent:FireAllClients("unfrog", model)
				end)
			end
		end
	end
end
-- (v164 Beach Ball: see onHit "volley" in the projectile hit code)
-- Snowboard: shred; every hard carve sprays snow to the outside of the turn
function ItemHandler.shred(char, root, def, knocker, ownerId)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return 0 end
	local dur = def.duration or 7
	char:SetAttribute("SOPBoardUntil", os.clock() + dur)
	CombatUtil.setMod(hum, "item_snowboard", { mult = def.speedMult or 1.5 }, dur)
	fxEvent:FireAllClients("shredOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local prev, acc, accV = nil, 0, Vector3.zero
		local cd = {}
		while os.clock() - t0 < dur and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			local v = root.AssemblyLinearVelocity
			local hv = Vector3.new(v.X, 0, v.Z)
			if hv.Magnitude >= (def.minSpeed or 10) then
				local cur = hv.Unit
				if prev then
					local ang = math.acos(math.clamp(prev:Dot(cur), -1, 1))
					acc += ang
					accV += (cur - prev)
					if acc >= (def.carve or 0.5) and accV.Magnitude > 0.05 then
						local outside = -accV.Unit
						acc, accV = 0, Vector3.zero
						fxEvent:FireAllClients("carve", char, root.Position, outside)
						for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 7)) do
							local d = t.root.Position - root.Position
							local f = Vector3.new(d.X, 0, d.Z)
							if f.Magnitude > 0.3 and f.Unit:Dot(outside) > 0.2 and os.clock() >= (cd[t.model] or 0) then
								cd[t.model] = os.clock() + 0.8
								if CombatUtil.isProtected(t.model) then
									fxEvent:FireAllClients("block", t.root.Position, t.model)
								elseif push(t.root, outside + f.Unit * 0.4, def.knock or 34, def.lift or 0.4, knocker) then
									fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
								end
							end
						end
					end
				end
				prev = cur
			else
				prev, acc, accV = nil, 0, Vector3.zero
			end
			task.wait(0.1)
		end
		if char.Parent then char:SetAttribute("SOPBoardUntil", nil) end
		fxEvent:FireAllClients("shredOff", char)
	end)
	return 1
end
-- Treasure Map: an X appears; whoever stands on it first gets gold rush (next 3 hits x1.6)
function ItemHandler.treasureHunt(char, root, def)
	local c = root.Position
	local spot
	for _try = 1, 12 do
		local a = math.random() * math.pi * 2
		local r = (def.distMin or 15) + math.random() * ((def.distMax or 25) - (def.distMin or 15))
		local q = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local g = ItemHandler.groundClear(q + Vector3.new(0, 6, 0), 20)
		if g then spot = g.Position break end
	end
	if not spot then
		local g = ItemHandler.groundClear(c, 8)
		spot = (g and g.Position or c - Vector3.new(0, 3, 0)) + Vector3.new(6, 0, 0)
	end
	fxEvent:FireAllClients("treasureX", char, spot, def.life or 10)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.life or 10) and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(nil)) do
				local d = t.root.Position - spot
				if Vector3.new(d.X, 0, d.Z).Magnitude <= (def.claimR or 2.6) and d.Y > -1 and d.Y < 7 then
					t.model:SetAttribute("SOPGoldUntil", os.clock() + (def.goldTime or 10))
					t.model:SetAttribute("SOPGoldHits", def.goldHits or 3)
					t.model:SetAttribute("SOPGoldMult", def.goldMult or 1.6)
					fxEvent:FireAllClients("treasureClaim", t.model, spot, char)
					return
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("treasureGone", char, spot)
	end)
	return 1
end

-- ===== v165 batch Y2 helpers (lead #14) =====
-- Wind-up Mouse: zips enemy to enemy, flipping each one it runs under
function ItemHandler.mouseStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	e.done = e.done or setmetatable({}, { __mode = "k" })
	e.flips = e.flips or 0
	e.rpos = e.rpos or e.pos
	if not e.target or not e.target.root.Parent or e.done[e.target.model] then
		e.target = nil
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			if not e.done[t.model] then
				local dd = (t.root.Position - e.rpos).Magnitude
				if dd < bd then best, bd = t, dd end
			end
		end
		e.target = best
	end
	local dir = e.dir
	if e.target then
		local d = e.target.root.Position - e.rpos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude > 0.1 then dir = f.Unit end
	end
	e.dir = dir
	local wig = Vector3.new(-dir.Z, 0, dir.X) * math.sin(now * 25) * 0.15
	local nxt = e.rpos + (dir * (p.speed or 22) + wig) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
	e.rpos = nxt
	e.pos = nxt
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir))
	do -- v200 self-affect: it only chases enemies, but if it scurries under its owner (after the grace) it flips them too
		local oc = not e.falling and CombatUtil.selfEx(e) == nil and e.owner
		local orr = oc and oc.Parent and not e.done[oc] and oc:FindFirstChild("HumanoidRootPart")
		local oh = orr and oc:FindFirstChildOfClass("Humanoid")
		if oh and oh.Health > 0 then
			local d = orr.Position - nxt
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 1.9) and d.Y > -1 and d.Y < 6 then
				e.done[oc] = true
				if CombatUtil.isProtected(oc) then
					fxEvent:FireAllClients("block", orr.Position, oc)
				else
					fxEvent:FireAllClients("mouseFlip", e.model, oc, orr.Position)
					if push(orr, dir, p.knock or 26, p.lift or 1.6, nil) then
						fxEvent:FireAllClients("hit", e.def.id, orr.Position, oc, 0, p.knock or 26)
					end
				end
			end
		end
	end
	if e.falling or not e.target then return end
	local t = e.target
	local d = t.root.Position - nxt
	if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 1.9) and d.Y > -1 and d.Y < 6 then
		e.done[t.model] = true
		e.flips += 1
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			fxEvent:FireAllClients("mouseFlip", e.model, t.model, t.root.Position)
			if push(t.root, dir, p.knock or 26, p.lift or 1.6, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 26)
			end
		end
		e.target = nil
	end
end
-- Tiki Torch: a ring of fire closes in round the nearest enemy; the flames bounce you back in; then FWOOSH
function ItemHandler.tikiStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	if not e.ringC then
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true return end
		local g = ItemHandler.groundClear(best.root.Position, 10)
		e.ringC = g and g.Position or (best.root.Position - Vector3.new(0, 3, 0))
		e.ringT0 = now
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tikiRing", e.model, e.ringC, p.r0 or 7, p.r1 or 1.5, p.closeTime or 4)
		return
	end
	local k = math.clamp((now - e.ringT0) / (p.closeTime or 4), 0, 1)
	local R = (p.r0 or 7) + ((p.r1 or 1.5) - (p.r0 or 7)) * k
	if k >= 1 then
		if not e.blasted then
			e.blasted = true
			fxEvent:FireAllClients("tikiBlast", e.model, e.ringC)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local d = t.root.Position - e.ringC
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R + 1.5 and d.Y > -2 and d.Y < 8 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.blast or 40, p.blastLift or 1.5, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.blast or 40)
					end
				end
			end
		end
		return
	end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.ringC
		local f = Vector3.new(d.X, 0, d.Z)
		local dist = f.Magnitude
		if dist >= R - 0.9 and dist <= R + 1.2 and d.Y > -2 and d.Y < 8 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 0.4
			if not CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("tikiBurn", t.model, t.root.Position)
				push(t.root, dist > 0.2 and -f or Vector3.new(1, 0, 0), p.push or 24, 0.3, e.knocker)
			end
		end
	end
end
-- Bagpipes: highland fling (spin the nearest enemy round you, then let go the way you face)
function ItemHandler.fling(char, root, def, knocker, ownerId)
	local foe = CombatUtil.nearest(root.Position, char, def.grab or 9)
	if not foe or CombatUtil.isProtected(foe.model) then
		fxEvent:FireAllClients("flingMiss", char, root.Position)
		if foe then fxEvent:FireAllClients("block", foe.root.Position, foe.model) end
		return 0
	end
	local t = foe
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("flingGrab", char, t.model, def.spinTime or 1.2)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local d0 = t.root.Position - root.Position
		local a0 = math.atan2(d0.Z, d0.X)
		local T = def.spinTime or 1.2
		local w = (def.turns or 2) * math.pi * 2 / T
		while os.clock() - t0 < T and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then return end
			local a = a0 + w * (os.clock() - t0)
			local goal = root.Position + Vector3.new(math.cos(a), 0, math.sin(a)) * (def.orbitR or 4) + Vector3.new(0, 0.5, 0)
			local dd = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPFling") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPFling"
			bv.MaxForce = Vector3.new(5e4, 3e4, 5e4)
			bv.P = 4000
			bv.Velocity = dd.Magnitude > 0.2 and dd.Unit * math.min(70, dd.Magnitude * 12) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.12)
			task.wait(0.03)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPFling") if o then o:Destroy() end
		if not root.Parent or not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local lk = root.CFrame.LookVector
		local aim = Vector3.new(lk.X, 0, lk.Z)
		aim = aim.Magnitude > 0.1 and aim.Unit or Vector3.new(0, 0, -1)
		fxEvent:FireAllClients("flingThrow", char, t.model, t.root.Position, aim)
		if push(t.root, aim, def.knock or 58, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 58)
		end
	end)
	return 1
end
-- Totem Pole: three spirits wake one by one (frog tongue, bear roar, eagle snatch)
function ItemHandler.totemStep(e, now)
	local p = e.def.place
	local age = now - e.t0
	local c = e.pos + Vector3.new(0, 2, 0)
	if not e.frogDone and age >= (p.frogT or 1) then
		e.frogDone = true
		local best, bd = nil, p.tongueR or 16
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - c).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		fxEvent:FireAllClients("totemFrog", e.model, best and best.model)
		if best then
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			local d = c - best.root.Position
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTongue"
			bv.MaxForce = Vector3.new(4e4, 2e4, 4e4)
			bv.P = 3000
			bv.Velocity = Vector3.new(d.X, 0, d.Z).Magnitude > 0.5 and Vector3.new(d.X, 0, d.Z).Unit * math.min(50, d.Magnitude * 3) + Vector3.new(0, 6, 0) or Vector3.zero
			bv.Parent = best.root
			Debris:AddItem(bv, 0.45)
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
		end
	end
	if not e.bearDone and age >= (p.bearT or 3) then
		e.bearDone = true
		fxEvent:FireAllClients("totemBear", e.model, e.pos, p.roarR or 10)
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.roarR or 10) and math.abs(d.Y) < 8 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, Vector3.new(d.X, 0, d.Z), p.roar or 42, p.roarLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.roar or 42)
				end
			end
		end
	end
	if not e.eagleDone and age >= (p.eagleT or 5) then
		e.eagleDone = true
		local best, bd = nil, -1
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - c).Magnitude
			if dd <= (p.eagleR or 24) and dd > bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		fxEvent:FireAllClients("totemEagle", e.model, best and best.model)
		if best then
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			for _, n in ipairs({ "SOPItemKnock" }) do local o = best.root:FindFirstChild(n) if o then o:Destroy() end end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPEagle"
			bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
			bv.P = 4000
			bv.Velocity = Vector3.new(0, p.eagleUp or 90, 0)
			bv.Parent = best.root
			Debris:AddItem(bv, 0.4)
			best.model:SetAttribute("SOPFloatyUntil", now + 3)
			best.model:SetAttribute("SOPFloatyMult", 1.3)
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
		end
	end
end

-- ===== v167 batch Z1 helpers (lead #15) =====
-- Igloo: drops over the nearest enemy, seals them in, then BURSTS (blocks fly out at everyone else; they pop up)
function ItemHandler.iglooFree(e)
	local t = e.victim
	if t and t.model then
		t.model:SetAttribute("SOPIglooUntil", nil)
		local o = t.root and t.root.Parent and t.root:FindFirstChild("SOPIgloo") if o then o:Destroy() end
	end
	e.victim = nil
end
function ItemHandler.iglooStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	if not e.sealT then
		local best, bd = nil, p.sight or 24
		for _, t in ipairs(CombatUtil.getTargets(e.owner)) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true e.done = true fxEvent:FireAllClients("iglooMiss", e.model, e.pos) return end
		local g = ItemHandler.groundClear(best.root.Position, 10)
		local c = g and g.Position or (best.root.Position - Vector3.new(0, 3, 0))
		local lk = best.root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.model:PivotTo(CFrame.lookAt(c, c - f))
		e.pos = c
		e.victim = best
		e.sealT = now
		e.holdAt = best.root.Position
		if e.knocker then KnockTag:tag(best.model, e.knocker) end
		best.model:SetAttribute("SOPIglooUntil", now + (p.seal or 2.5))
		best.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("iglooDrop", e.model, best.model, c, p.seal or 2.5)
	end
	local t = e.victim
	if now - e.sealT < (p.seal or 2.5) then
		if t and t.root.Parent then
			local o = t.root:FindFirstChild("SOPIgloo") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPIgloo"
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.P = 5000
			local d = e.holdAt - t.root.Position
			bv.Velocity = d.Magnitude > 0.3 and d * 6 or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
		end
		return
	end
	-- BURST
	e.done = true
	ItemHandler.iglooFree({ victim = t })
	fxEvent:FireAllClients("iglooBurst", e.model, e.pos, p.burstR or 9)
	for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		if not t or o.model ~= t.model then
			local d = o.root.Position - e.pos
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (p.burstR or 9) and d.Y > -2 and d.Y < 9 then
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), p.burst or 42, p.burstLift or 0.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, o.root.Position, o.model, e.ownerId, p.burst or 42)
				end
			end
		end
	end
	if t and t.root.Parent and not CombatUtil.isProtected(t.model) then
		local lk = t.root.CFrame.LookVector
		if push(t.root, Vector3.new(lk.X, 0, lk.Z), p.popKnock or 14, p.popLift or 2.2, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.popKnock or 14)
		end
	end
end
-- Toy Ship: sails straight ahead; every volley its cannons fire out BOTH sides at anyone beside its course
function ItemHandler.shipStep(e, now)
	local p = e.def.place
	local dt = math.min(0.2, now - (e.lastT or e.t0))
	e.lastT = now
	if now - e.t0 < (p.armTime or 0.4) then return end
	local dir = e.dir
	e.rpos = e.rpos or e.pos
	local nxt = e.rpos + dir * (p.speed or 9) * dt
	if not e.falling then
		local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
		if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else e.falling = true e.fallT = now e.vy = 0 end
	end
	if e.falling then e.vy = (e.vy or 0) - 70 * dt nxt = nxt + Vector3.new(0, e.vy * dt, 0) end
	e.rpos = nxt
	e.pos = nxt
	local roll = math.sin(now * 3) * math.rad(7)
	e.model:PivotTo(CFrame.lookAt(nxt, nxt + dir) * CFrame.Angles(0, 0, roll))
	if e.falling then return end
	e.nextVolley = e.nextVolley or (e.t0 + (p.armTime or 0.4) + 0.5)
	if now < e.nextVolley then return end
	e.nextVolley = now + (p.every or 0.9)
	local right = Vector3.new(-dir.Z, 0, dir.X)
	local sides = {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - nxt
		local along = d.X * dir.X + d.Z * dir.Z
		local lat = d.X * right.X + d.Z * right.Z
		if math.abs(along) <= (p.span or 5) and math.abs(lat) >= 1 and math.abs(lat) <= (p.side or 14) and d.Y > -2 and d.Y < 8 then
			local s = lat > 0 and 1 or -1
			sides[s] = true
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, right * s, p.knock or 38, p.lift or 0.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
			end
		end
	end
	fxEvent:FireAllClients("broadside", e.model, nxt, right, sides[1] == true, sides[-1] == true)
end
-- Windsock: wind blows everyone (not you) within range the way the sock points; it swings round 90 degrees every few seconds
function ItemHandler.windsockStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	local k = math.floor((now - e.t0 - (p.armTime or 0.5)) / (p.turn or 2.5))
	if k ~= e.k then
		e.k = k
		local f0 = e.dir
		local r0 = Vector3.new(-f0.Z, 0, f0.X)
		local dirs = { r0, -f0, -r0, f0 } -- clockwise from the placer's right
		e.wind = dirs[(k % 4) + 1]
		e.model:PivotTo(CFrame.lookAt(e.pos, e.pos - Vector3.new(0, 1, 0):Cross(e.wind))) -- the sock is the model's -X: point it downwind
		fxEvent:FireAllClients("windsock", e.model, e.pos, e.wind, p.turn or 2.5, p.radius or 40)
	end
	local w = e.wind
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 40) and math.abs(d.Y) < 14 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
			local o = t.root:FindFirstChild("SOPWindsock") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPWindsock"
			bv.MaxForce = Vector3.new(p.force or 1400, 0, p.force or 1400)
			bv.P = 1500
			bv.Velocity = w * (p.wind or 15)
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
			if e.knocker and not (e.tagged and e.tagged[t.model]) then
				e.tagged = e.tagged or setmetatable({}, { __mode = "k" })
				e.tagged[t.model] = true
				KnockTag:tag(t.model, e.knocker)
			end
		end
	end
end
-- Bonsai: it grows for 10 s; the first enemy to come close gets WHIPPED by a springy branch, harder the longer it grew
function ItemHandler.bonsaiStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	local a = math.clamp((now - e.t0) / (p.grow or 10), 0, 1)
	local step_ = math.floor(a * 10)
	if step_ ~= e.gstep then
		e.gstep = step_
		if not e.base then local okS, sc = pcall(function() return e.model:GetScale() end) e.base = okS and sc or 1 end
		pcall(function() e.model:ScaleTo(e.base * (1 + (p.growBy or 0.8) * a)) end)
		e.model:PivotTo(CFrame.lookAt(e.pos, e.pos - e.dir))
		fxEvent:FireAllClients("bonsaiGrow", e.model, e.pos, a)
	end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (p.reach or 4.5) + 1.5 * a and d.Y > -2 and d.Y < 7 then
			e.snapped = true
			local pw = (p.k0 or 20) + ((p.k1 or 72) - (p.k0 or 20)) * a
			fxEvent:FireAllClients("bonsaiSnap", e.model, t.model, e.pos, t.root.Position, a)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), pw, p.lift or 0.5, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, pw)
			end
			return
		end
	end
end
-- Chopsticks: pinch the enemy in front, lift them up high for a moment, then DUNK them down (shockwave where they land)
function ItemHandler.pluck(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.reach or 7
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < bd and math.abs(d.Y) < 6 and (f.Magnitude < 1 or f.Unit:Dot(look) > 0.25) then best, bd = t, f.Magnitude end
	end
	if not best or CombatUtil.isProtected(best.model) then
		fxEvent:FireAllClients("pluckMiss", char, root.Position + look * 3)
		if best then fxEvent:FireAllClients("block", best.root.Position, best.model) end
		return 0
	end
	local t = best
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("pluckGrab", char, t.model, def.hold or 1.0)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local hold = def.hold or 1.0
		while os.clock() - t0 < hold and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") or CombatUtil.isProtected(t.model) then return end
			local l2 = root.CFrame.LookVector
			local f2 = Vector3.new(l2.X, 0, l2.Z)
			f2 = f2.Magnitude > 0.1 and f2.Unit or look
			local goal = root.Position + f2 * (def.front or 3.5) + Vector3.new(0, def.up or 7, 0)
			local dd = goal - t.root.Position
			local o = t.root:FindFirstChild("SOPPluck") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPPluck"
			bv.MaxForce = Vector3.new(5e4, 6e4, 5e4)
			bv.P = 4000
			bv.Velocity = dd.Magnitude > 0.2 and dd.Unit * math.min(60, dd.Magnitude * 10) or Vector3.zero
			bv.Parent = t.root
			Debris:AddItem(bv, 0.12)
			task.wait(0.03)
		end
		if not root.Parent or not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		-- DUNK
		local o = t.root:FindFirstChild("SOPPluck") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPPluck"
		bv.MaxForce = Vector3.new(3e4, 1e5, 3e4)
		bv.P = 5000
		bv.Velocity = Vector3.new(0, -(def.dunkSpeed or 90), 0)
		bv.Parent = t.root
		Debris:AddItem(bv, 0.5)
		local t1 = os.clock()
		while os.clock() - t1 < 0.5 and t.root.Parent and t.root:FindFirstChild("SOPPluck") do
			local g = ItemHandler.groundClear(t.root.Position, 4)
			if g then break end
			task.wait(0.03)
		end
		local o2 = t.root.Parent and t.root:FindFirstChild("SOPPluck") if o2 then o2:Destroy() end
		if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
		local at = t.root.Position
		fxEvent:FireAllClients("pluckDunk", char, t.model, at, def.slamR or 7)
		for _, o3 in ipairs(CombatUtil.getTargets(char)) do
			if o3.model ~= t.model then
				local d = o3.root.Position - at
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude <= (def.slamR or 7) and math.abs(d.Y) < 6 then
					if CombatUtil.isProtected(o3.model) then
						fxEvent:FireAllClients("block", o3.root.Position, o3.model)
					elseif push(o3.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.slam or 36, def.slamLift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, o3.root.Position, o3.model, ownerId, def.slam or 36)
					end
				end
			end
		end
		local l3 = root.CFrame.LookVector
		if push(t.root, Vector3.new(l3.X, 0, l3.Z), def.knock or 30, def.lift or 0.9, knocker) then
			fxEvent:FireAllClients("hit", def.id, at, t.model, ownerId, def.knock or 30)
		end
	end)
	return 1
end

-- ===== v168 batch Z2 helpers (lead #15) =====
-- Rotary Phone: a hit on you is FORWARDED to the nearest other enemy (not the one who hit you, unless nobody else is near)
function ItemHandler.forwardHit(model, dir, power, lift, knocker)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local kc = knocker and typeof(knocker) == "Instance" and (knocker:IsA("Player") and knocker.Character or knocker)
	local best, bd = nil, 40
	for _, t in ipairs(CombatUtil.getTargets(model)) do
		if t.model ~= kc and not CombatUtil.isProtected(t.model) then
			local dd = (t.root.Position - root.Position).Magnitude
			if dd < bd then best, bd = t, dd end
		end
	end
	if not best and kc and typeof(kc) == "Instance" and kc:IsA("Model") then
		local kr = kc:FindFirstChild("HumanoidRootPart")
		if kr and not CombatUtil.isProtected(kc) then best = { model = kc, root = kr } end
	end
	if not best then return false end
	model:SetAttribute("SOPForwardLeft", (model:GetAttribute("SOPForwardLeft") or 1) - 1)
	local ph = ItemHandler.phoneOf and ItemHandler.phoneOf[model]
	fxEvent:FireAllClients("forwarded", model, best.model, root.Position, best.root.Position, ph and ph.model)
	ItemHandler._forwarding = true
	local ok = pcall(push, best.root, dir, power, lift, Players:GetPlayerFromCharacter(model) or model)
	ItemHandler._forwarding = false
	return true
end
-- Seesaw: linked to the nearest enemy; every time YOU land a jump, THEY go flying up (higher the farther you fell)
function ItemHandler.seesawStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	local oroot = e.owner:FindFirstChild("HumanoidRootPart")
	if not oroot then e.noTarget = true return end
	if not e.target then
		local best, bd = nil, p.sight or 30
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - oroot.Position).Magnitude
			if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then e.noTarget = true fxEvent:FireAllClients("seesawMiss", e.model, e.pos) return end
		e.target = best
		fxEvent:FireAllClients("seesawLink", e.model, e.owner, best.model, (p.life or 8) - (now - e.t0))
	end
	local t = e.target
	if not t.root.Parent then e.noTarget = true return end
	local g = ItemHandler.groundClear(oroot.Position, 4.2)
	if not g then
		if not e.airT then e.airT = now e.topY = oroot.Position.Y end
		e.topY = math.max(e.topY or oroot.Position.Y, oroot.Position.Y)
	elseif e.airT then
		local air = now - e.airT
		local fall = (e.topY or oroot.Position.Y) - oroot.Position.Y
		e.airT = nil
		if air >= (p.minAir or 0.25) and now >= (e.cd or 0) then
			e.cd = now + (p.cd or 0.4)
			local pw = math.clamp((p.base or 30) + fall * (p.perStud or 3), p.base or 30, p.max or 75)
			fxEvent:FireAllClients("seesawTip", e.model, e.owner, t.model, t.root.Position, pw)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local d = t.root.Position - oroot.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), pw, p.lift or 1.4, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, pw)
				end
			end
		end
	end
end
-- Ladder: TIMBER! it stands up in front of you, then topples forward: everyone under it is PINNED, then flipped up
function ItemHandler.timber(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local base = root.Position + look * 1.5
	local g0 = ItemHandler.groundClear(base, 8)
	local by = g0 and g0.Position.Y or (root.Position.Y - 3)
	base = Vector3.new(base.X, by, base.Z)
	fxEvent:FireAllClients("timberUp", char, base, look, def.length or 11, def.fall or 0.8)
	local gen = ItemHandler.roundGen
	task.delay(def.fall or 0.8, function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("timberDown", char, base, look, def.length or 11)
		local right = Vector3.new(-look.Z, 0, look.X)
		local pinned = {}
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: walk under it and you're pinned too
			local d = t.root.Position - base
			local along = d.X * look.X + d.Z * look.Z
			local lat = math.abs(d.X * right.X + d.Z * right.Z)
			if along > 0 and along <= (def.length or 11) and lat <= (def.width or 2.2) and d.Y > -2 and d.Y < 6 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					stats.hits += 1
					table.insert(pinned, { t = t, at = t.root.Position })
					fxEvent:FireAllClients("pinned", t.model, t.root.Position, def.pin or 1.5)
				end
			end
		end
		if #pinned == 0 then return end
		local t0 = os.clock()
		while os.clock() - t0 < (def.pin or 1.5) and ItemHandler.roundGen == gen do
			for _, pp in ipairs(pinned) do
				local tr = pp.t.root
				if tr.Parent and not pp.free then
					if tr:FindFirstChild("SOPItemKnock") then pp.free = true
					else
						local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPPinned"
						bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
						bv.P = 5000
						local d = pp.at - tr.Position
						bv.Velocity = d.Magnitude > 0.3 and d * 6 or Vector3.zero
						bv.Parent = tr
						Debris:AddItem(bv, 0.15)
					end
				end
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen then return end
		fxEvent:FireAllClients("timberFlip", char, base, look)
		for _, pp in ipairs(pinned) do
			local tr = pp.t.root
			if tr.Parent and not pp.free then
				local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
				if push(tr, look, def.knock or 26, def.lift or 1.8, knocker) then
					fxEvent:FireAllClients("hit", def.id, tr.Position, pp.t.model, ownerId, def.knock or 26)
				end
			end
		end
	end)
	return 1
end
-- Mop: SWEEP UP: brush everyone in a wide cone in front into one heap ahead; they're stuck in the dust pile for a moment
function ItemHandler.sweepUp(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local pile = root.Position + look * (def.pileAt or 7)
	local swept = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude <= (def.range or 11) and math.abs(d.Y) < 6 and (f.Magnitude < 1 or f.Unit:Dot(look) > (def.arcDot or 0.2)) then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				if knocker then KnockTag:tag(t.model, knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				stats.hits += 1
				table.insert(swept, t)
			end
		end
	end
	fxEvent:FireAllClients("sweepUp", char, root.Position, look, pile, #swept)
	if #swept == 0 then return 1 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local n = #swept
		while os.clock() - t0 < (def.gather or 0.45) + (def.stuck or 1.2) and ItemHandler.roundGen == gen do
			for i2, t in ipairs(swept) do
				local tr = t.root
				if tr.Parent and not tr:FindFirstChild("SOPItemKnock") then
					local ang = (i2 / n) * math.pi * 2
					local spot = pile + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (n > 1 and 1.4 or 0)
					local d = Vector3.new(spot.X - tr.Position.X, 0, spot.Z - tr.Position.Z)
					local o = tr:FindFirstChild("SOPSweep") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPSweep"
					bv.MaxForce = Vector3.new(5e4, 0, 5e4)
					bv.P = 4000
					bv.Velocity = d.Magnitude > 0.3 and d.Unit * math.min(40, d.Magnitude * 8) or Vector3.zero
					bv.Parent = tr
					Debris:AddItem(bv, 0.15)
				end
			end
			task.wait(0.05)
		end
	end)
	fxEvent:FireAllClients("dustPile", char, pile, (def.gather or 0.45) + (def.stuck or 1.2))
	return 1
end

-- ===== v169 batch AA1 helpers (lead #15) =====
-- Jukebox: MOSH PIT: enemies near it bounce off EACH OTHER
function ItemHandler.moshStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 14) and math.abs(d.Y) < 10 and not CombatUtil.isProtected(t.model) then table.insert(list, t) end
	end
	for a1 = 1, #list do
		for b1 = a1 + 1, #list do
			local A, B = list[a1], list[b1]
			local d = B.root.Position - A.root.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (p.bump or 3.2) and math.abs(d.Y) < 4 and now >= (e.cd[A.model] or 0) and now >= (e.cd[B.model] or 0) then
				e.cd[A.model] = now + (p.cdT or 0.6)
				e.cd[B.model] = now + (p.cdT or 0.6)
				local u = f.Magnitude > 0.1 and f.Unit or Vector3.new(1, 0, 0)
				fxEvent:FireAllClients("moshBump", A.model, B.model, (A.root.Position + B.root.Position) / 2)
				if push(A.root, -u, p.knock or 30, p.lift or 0.35, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, A.root.Position, A.model, e.ownerId, p.knock or 30) end
				if push(B.root, u, p.knock or 30, p.lift or 0.35, e.knocker) then fxEvent:FireAllClients("hit", e.def.id, B.root.Position, B.model, e.ownerId, p.knock or 30) end
			end
		end
	end
end
-- Wishing Well: BOTTOMLESS: the first 3 enemies to come close fall in, then GEYSER out
function ItemHandler.wellStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.5) then return end
	e.inside = e.inside or {}
	e.eaten = e.eaten or 0
	if e.eaten < (p.max or 3) then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 3) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) and (t.model:GetAttribute("SOPWellUntil") or 0) < now then
				e.eaten += 1
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("SOPWellUntil", now + (p.hold or 1.5))
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				table.insert(e.inside, { t = t, out = now + (p.hold or 1.5) })
				fxEvent:FireAllClients("wellIn", e.model, t.model, e.pos, p.hold or 1.5)
				if e.eaten >= (p.max or 3) then break end
			end
		end
	end
	e.busy = #e.inside > 0
	for k = #e.inside, 1, -1 do
		local w = e.inside[k]
		local tr = w.t.root
		if not tr.Parent then
			table.remove(e.inside, k)
		elseif now < w.out then
			local o = tr:FindFirstChild("SOPWell") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPWell"
			bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
			bv.P = 5000
			local goal = e.pos + Vector3.new(0, 1, 0)
			local d = goal - tr.Position
			bv.Velocity = d.Magnitude > 0.3 and d * 8 or Vector3.zero
			bv.Parent = tr
			Debris:AddItem(bv, 0.2)
		else
			table.remove(e.inside, k)
			w.t.model:SetAttribute("SOPWellUntil", nil)
			local o = tr:FindFirstChild("SOPWell") if o then o:Destroy() end
			local ang = math.random() * math.pi * 2
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			fxEvent:FireAllClients("wellOut", e.model, w.t.model, e.pos)
			if push(tr, dir, p.knock or 30, p.lift or 2.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, w.t.model, e.ownerId, p.knock or 30)
			end
		end
	end
	e.busy = #e.inside > 0
end
-- Paper Lantern: LIT UP: a lantern floats over the nearest enemy; every hit on them bursts sparks on everyone near them
ItemHandler.litBy = setmetatable({}, { __mode = "k" })
function ItemHandler.lanternOn(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 24
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("lanternMiss", char, root.Position) return 0 end
	ItemHandler.litBy[best.model] = { owner = char, knocker = knocker, ownerId = ownerId, def = def }
	best.model:SetAttribute("SOPLitUntil", os.clock() + (def.duration or 8))
	fxEvent:FireAllClients("lanternOn", char, best.model, def.duration or 8)
	return 1
end
function ItemHandler.litBurst(model, targetRoot)
	local L = ItemHandler.litBy[model]
	if not L or not L.owner.Parent then return end
	local def = L.def
	fxEvent:FireAllClients("litBurst", model, targetRoot.Position, def.burstR or 7)
	for _, o in ipairs(CombatUtil.getTargets(L.owner)) do
		if o.model ~= model then
			local d = o.root.Position - targetRoot.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (def.burstR or 7) and math.abs(d.Y) < 6 then
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.burst or 30, def.burstLift or 0.5, L.knocker) then
					fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, L.ownerId, def.burst or 30)
				end
			end
		end
	end
end
-- Banjo: a twangy string links you to the nearest enemy; anyone ELSE who touches the string gets TWANGED
function ItemHandler.banjoString(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 20
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("banjoMiss", char, root.Position) return 0 end
	local tgt = best
	fxEvent:FireAllClients("banjoOn", char, tgt.model, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < (def.duration or 6) and root.Parent and tgt.root.Parent and ItemHandler.roundGen == gen do
			local a0, b0 = root.Position, tgt.root.Position
			local ab = Vector3.new(b0.X - a0.X, 0, b0.Z - a0.Z)
			local L = ab.Magnitude
			if L > (def.snap or 40) then break end
			if L > 0.5 then
				local u = ab.Unit
				for _, o in ipairs(CombatUtil.getTargets(char)) do
					if o.model ~= tgt.model and os.clock() >= (cd[o.model] or 0) then
						local ap = Vector3.new(o.root.Position.X - a0.X, 0, o.root.Position.Z - a0.Z)
						local s = ap:Dot(u)
						local dy = o.root.Position.Y - (a0.Y + (b0.Y - a0.Y) * math.clamp(s / L, 0, 1))
						if s > 0.5 and s < L - 0.5 and math.abs(dy) < 3.5 then
							local perp = ap - u * s
							if perp.Magnitude <= (def.width or 1.4) then
								cd[o.model] = os.clock() + 0.8
								local away = perp.Magnitude > 0.05 and perp.Unit or Vector3.new(-u.Z, 0, u.X)
								fxEvent:FireAllClients("twang", char, tgt.model, o.root.Position)
								if CombatUtil.isProtected(o.model) then
									fxEvent:FireAllClients("block", o.root.Position, o.model)
								elseif push(o.root, away, def.knock or 34, def.lift or 0.5, knocker) then
									fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 34)
								end
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("banjoOff", char, tgt.model)
	end)
	return 1
end
-- Kayak Paddle: ESKIMO ROLL: dash sideways, untouchable, splashing anyone you roll through
function ItemHandler.kayakRoll(char, root, def, knocker, ownerId)
	local v = root.AssemblyLinearVelocity
	local mv = Vector3.new(v.X, 0, v.Z)
	local dir
	if mv.Magnitude > 4 then dir = mv.Unit else
		local lk = root.CFrame.LookVector
		dir = Vector3.new(lk.Z, 0, -lk.X) -- your left
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(-1, 0, 0)
	end
	local T = def.rollTime or 0.28
	char:SetAttribute("SOPRollUntil", os.clock() + T + 0.2)
	fxEvent:FireAllClients("kayakRoll", char, root.Position, dir, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local hit = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < T and root.Parent and ItemHandler.roundGen == gen do
			local o = root:FindFirstChild("SOPKayak") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPKayak"
			bv.MaxForce = Vector3.new(4e4, 0, 4e4)
			bv.P = 4000
			bv.Velocity = dir * ((def.dist or 11) / T)
			bv.Parent = root
			Debris:AddItem(bv, 0.1)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not hit[t.model] and (t.root.Position - root.Position).Magnitude <= (def.splashR or 3.2) then
					hit[t.model] = true
					fxEvent:FireAllClients("kayakSplash", char, t.model, t.root.Position)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, def.knock or 26, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 26)
					end
				end
			end
			task.wait(0.03)
		end
		local o = root.Parent and root:FindFirstChild("SOPKayak") if o then o:Destroy() end
	end)
	return 1
end

-- ===== v170 batch AA2 helpers (lead #15) =====
-- Snow Cone: SNOWBALL EFFECT: a snowball rolls ahead, scooping up every enemy it meets and growing; then it BURSTS
function ItemHandler.snowballEffect(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local pos = root.Position + look * 3
	local g0 = ItemHandler.groundClear(pos + Vector3.new(0, 2, 0), 9)
	pos = Vector3.new(pos.X, g0 and g0.Position.Y or (root.Position.Y - 3), pos.Z)
	fxEvent:FireAllClients("snowballStart", char, pos, look)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local last = t0
		local riders = {}
		local got = setmetatable({}, { __mode = "k" })
		local vy, falling = 0, false
		local lastFx = 0
		local r = def.r0 or 1.5
		while os.clock() - t0 < (def.life or 3) and ItemHandler.roundGen == gen do
			local now = os.clock()
			local dt = math.min(0.2, now - last)
			last = now
			local nxt = pos + look * (def.speed or 16) * dt
			if not falling then
				local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 6)
				if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) else falling = true end
			end
			if falling then vy -= 70 * dt nxt += Vector3.new(0, vy * dt, 0) end
			pos = nxt
			r = (def.r0 or 1.5) + (def.grow or 0.8) * #riders
			local c = pos + Vector3.new(0, r, 0)
			if not falling then
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					if not got[t.model] and (t.root.Position - c).Magnitude <= r + 1.8 and not CombatUtil.isProtected(t.model) then
						got[t.model] = true
						table.insert(riders, t)
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", now)
						stats.hits += 1
						fxEvent:FireAllClients("snowballGot", char, t.model, c)
					end
				end
			end
			for k, t in ipairs(riders) do
				local tr = t.root
				if tr.Parent and not CombatUtil.isProtected(t.model) then
					local ang = now * 6 + k * 2.1
					local goal = c + Vector3.new(math.cos(ang) * r * 0.5, math.sin(ang) * r * 0.4, math.sin(ang) * r * 0.5)
					local d = goal - tr.Position
					local o = tr:FindFirstChild("SOPSnowball") if o then o:Destroy() end
					local bv = Instance.new("BodyVelocity")
					bv.Name = "SOPSnowball"
					bv.MaxForce = Vector3.new(6e4, 6e4, 6e4)
					bv.P = 4000
					bv.Velocity = look * (def.speed or 16) + (d.Magnitude > 0.3 and d * 6 or Vector3.zero) + Vector3.new(0, falling and vy or 0, 0)
					bv.Parent = tr
					Debris:AddItem(bv, 0.15)
				end
			end
			if now - (lastFx or 0) >= 0.12 then lastFx = now fxEvent:FireAllClients("snowballAt", char, c, r) end
			if falling and os.clock() - t0 > (def.life or 3) - 0.1 then break end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen then return end
		local c = pos + Vector3.new(0, r, 0)
		fxEvent:FireAllClients("snowballBurst", char, c, r)
		for _, t in ipairs(riders) do
			local tr = t.root
			if tr.Parent then
				local o = tr:FindFirstChild("SOPSnowball") if o then o:Destroy() end
				if not falling then
					local d = tr.Position - c
					local f = Vector3.new(d.X, 0, d.Z)
					if push(tr, f.Magnitude > 0.2 and f or look, def.knock or 44, def.lift or 0.8, knocker) then
						fxEvent:FireAllClients("hit", def.id, tr.Position, t.model, ownerId, def.knock or 44)
					end
				end
			end
		end
		-- v200 self-affect: the BURST catches the one who rolled it too, if they're standing in it (they're never scooped up)
		local orr = def.selfAffect == "blast" and not falling and char and char.Parent and char:FindFirstChild("HumanoidRootPart")
		local ohum = orr and char:FindFirstChildOfClass("Humanoid")
		if orr and ohum and ohum.Health > 0 then
			local d = orr.Position - c
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= r + 3 and math.abs(d.Y) < r + 5 then
				if CombatUtil.isProtected(char) then
					fxEvent:FireAllClients("block", orr.Position, char)
				elseif push(orr, f.Magnitude > 0.2 and f or look, def.knock or 44, def.lift or 0.8, nil) then
					fxEvent:FireAllClients("hit", def.id, orr.Position, char, 0, def.knock or 44)
				end
			end
		end
	end)
	return 1
end
-- Traffic Light: GREEN = enemies near it are forced to GO (forward), RED = forced to STOP dead
ItemHandler._TRAFFIC_ON = { TrafficLight_Red = Color3.fromRGB(255, 50, 40), TrafficLight_Yellow = Color3.fromRGB(255, 210, 40), TrafficLight_Green = Color3.fromRGB(60, 230, 90) }
function ItemHandler.trafficStep(e, now)
	local p = e.def.place
	local age = now - e.t0 - (p.armTime or 0.4)
	if age < 0 then return end
	local G, Y, Rd = p.green or 2, p.yellow or 0.8, p.red or 1.5
	local cyc = G + Y + Rd
	local ph = age % cyc
	local phase = ph < G and "green" or (ph < G + Y and "yellow" or "red")
	if phase ~= e.phase then
		e.phase = phase
		for _, q in ipairs(e.model:GetDescendants()) do
			if q:IsA("BasePart") and ItemHandler._TRAFFIC_ON[q.Name] then
				local on = (q.Name == "TrafficLight_Red" and phase == "red") or (q.Name == "TrafficLight_Yellow" and phase == "yellow") or (q.Name == "TrafficLight_Green" and phase == "green")
				q.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
				q.Color = on and ItemHandler._TRAFFIC_ON[q.Name] or ItemHandler._TRAFFIC_ON[q.Name]:Lerp(Color3.new(0.1, 0.1, 0.1), 0.75)
			end
		end
		fxEvent:FireAllClients("traffic", e.model, e.pos, phase, p.radius or 18)
	end
	if phase == "yellow" then return end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 18) and math.abs(d.Y) < 12 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
			local o = t.root:FindFirstChild("SOPTraffic") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPTraffic"
			bv.P = 3000
			if phase == "green" then
				local lk = t.root.CFrame.LookVector
				local f = Vector3.new(lk.X, 0, lk.Z)
				f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
				bv.MaxForce = Vector3.new(2e4, 0, 2e4)
				bv.Velocity = f * (p.go or 24)
			else
				bv.MaxForce = Vector3.new(4e4, 0, 4e4)
				bv.Velocity = Vector3.zero
			end
			bv.Parent = t.root
			Debris:AddItem(bv, 0.2)
			if e.knocker and not (e.tagged and e.tagged[t.model]) then
				e.tagged = e.tagged or setmetatable({}, { __mode = "k" })
				e.tagged[t.model] = true
				KnockTag:tag(t.model, e.knocker)
			end
		end
	end
end
-- Croquet Mallet: ROQUET: whack the enemy in front; whoever they fly into gets knocked on too, like billiard balls
function ItemHandler.roquet(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local look = Vector3.new(lk.X, 0, lk.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local best, bd = nil, def.range or 6.5
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if f.Magnitude < bd and math.abs(d.Y) < 5 and (f.Magnitude < 1 or f.Unit:Dot(look) > 0.3) then best, bd = t, f.Magnitude end
	end
	fxEvent:FireAllClients("roquetSwing", char, root.Position + look * 2.5, look)
	if not best then return 1 end
	if CombatUtil.isProtected(best.model) then fxEvent:FireAllClients("block", best.root.Position, best.model) return 1 end
	if not push(best.root, look, def.knock or 44, def.lift or 0.3, knocker) then return 1 end
	fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 44)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local ball = best
		local power = def.knock or 44
		local done = setmetatable({ [best.model] = true }, { __mode = "k" })
		local links = 0
		local t0 = os.clock()
		while links < (def.links or 4) and os.clock() - t0 < (def.track or 1.2) and ItemHandler.roundGen == gen and ball.root.Parent do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not done[t.model] and (t.root.Position - ball.root.Position).Magnitude <= (def.clack or 3.2) then
					done[t.model] = true
					links += 1
					power *= (def.keep or 0.85)
					local v = ball.root.AssemblyLinearVelocity
					local dir = Vector3.new(v.X, 0, v.Z)
					local d2 = t.root.Position - ball.root.Position
					local f2 = Vector3.new(d2.X, 0, d2.Z)
					dir = f2.Magnitude > 0.2 and (f2.Unit + (dir.Magnitude > 1 and dir.Unit or look)).Unit or look
					fxEvent:FireAllClients("roquetClack", ball.model, t.model, (ball.root.Position + t.root.Position) / 2, links)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, power, def.lift or 0.3, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, power)
						ball = t
						t0 = os.clock()
					end
					break
				end
			end
			task.wait(0.03)
		end
	end)
	return 1
end
-- Fortune Cookie: their future is written: an arrow over their head, and 3 s later they're flung exactly that way
function ItemHandler.fortune(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 26
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	if not best then fxEvent:FireAllClients("fortuneMiss", char, root.Position) return 0 end
	local dirs = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
	local dir = dirs[math.random(1, 4)]
	local t = best
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("fortuneTold", char, t.model, dir, def.delay or 3)
	local gen = ItemHandler.roundGen
	task.delay(def.delay or 3, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		fxEvent:FireAllClients("fortuneCome", t.model, t.root.Position, dir)
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif push(t.root, dir, def.knock or 52, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 52)
		end
	end)
	return 1
end
-- Metronome: its arm becomes a giant pendulum that swings back and forth in front of it, swatting whoever is in the way
function ItemHandler.metronomeStep(e, now)
	local p = e.def.place
	local age = now - e.t0 - (p.armTime or 0.5)
	if age < 0 then return end
	local A = math.rad(p.arc or 70)
	local w = math.pi * 2 / (p.period or 1.6)
	local ang = A * math.sin(age * w)
	local angV = A * w * math.cos(age * w)
	local f = e.dir -- the pendulum swings out AWAY from the placer
	local right = Vector3.new(-f.Z, 0, f.X)
	local armDir = (f * math.cos(ang) + right * math.sin(ang))
	local swingDir = (right * math.cos(ang) - f * math.sin(ang)) * (angV >= 0 and 1 or -1)
	e.armDir = armDir
	if not e.announced then e.announced = true fxEvent:FireAllClients("metronomeOn", e.model, e.pos, f, p.arc or 70, p.period or 1.6, p.R or 11, (p.life or 8) - (p.armTime or 0.5)) end
	e.cd = e.cd or setmetatable({}, { __mode = "k" })
	local tickN = math.floor(age * 2 / (p.period or 1.6))
	if tickN ~= e.tickN then e.tickN = tickN fxEvent:FireAllClients("metronomeTick", e.model, e.pos + armDir * (p.R or 11) * 0.6) end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist > 1 and dist <= (p.R or 11) and d.Y > -2 and d.Y < 7 and now >= (e.cd[t.model] or 0) then
			local u = fl.Unit
			local side = u:Dot(Vector3.new(-armDir.Z, 0, armDir.X))
			if u:Dot(armDir) > 0 and math.abs(side) * dist <= (p.width or 1.8) then
				e.cd[t.model] = now + (p.cdT or 0.8)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, swingDir, p.knock or 40, p.lift or 0.4, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 40)
				end
			end
		end
	end
end

-- ===== v197 batch AH2+AI (worker b466771e): the 15 parked models =====
-- Quill: FORGERY: the quill copies the item in the nearest enemy's hand: you get a 1-use forgery of it (no item? an ink flick)
function ItemHandler.quillForge(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("quillMiss", char, root.Position) return 0 end
	local T = def.flight or 0.35
	fxEvent:FireAllClients("quillOn", char, root.Position, t.model, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		local held = itemTools(t.model)[1]
		if not held then
			local list = itemTools(backpackFor(t.model, false))
			if #list > 0 then held = list[math.random(1, #list)] end
		end
		local hid = held and Defs.idForTool(held)
		local okI, items = pcall(function() return game:GetService("ServerStorage"):FindFirstChild("Items") end)
		if not okI then items = nil end
		local tpl = hid and hid ~= "Quill" and items and items:FindFirstChild(held.Name)
		local got = nil
		if tpl then
			local c = tpl:Clone()
			c:SetAttribute("Uses", 1)
			c:SetAttribute("UsedUp", nil)
			c:SetAttribute("SOPForged", true)
			c.Parent = backpackFor(char, true) or char
			got = held.Name
		end
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		local k = got and (def.knock or 10) or (def.missKnock or 16)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), k, def.lift or 0.2, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, k)
		end
		fxEvent:FireAllClients("quillForged", char, t.model, t.root.Position, got or "")
	end)
	return 1
end
-- Mitten: THUMB WAR: you lock thumbs with the nearest enemy: you're both stuck for 1.5 s ("1, 2, 3, 4..."), then you WIN and fling them
function ItemHandler.thumbWar(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 14)
	if not t then fxEvent:FireAllClients("thumbMiss", char, root.Position) return 0 end
	local T = def.hold or 1.5
	local myHum = char:FindFirstChildOfClass("Humanoid")
	CombatUtil.setMod(t.hum, "item_thumbwar", { freeze = true, noJump = true }, T)
	if myHum then CombatUtil.setMod(myHum, "item_thumbwar", { freeze = true, noJump = true }, T) end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	t.model:SetAttribute("SOPThumbUntil", os.clock() + T)
	fxEvent:FireAllClients("thumbOn", char, t.model, T)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local broke = false
		while os.clock() - t0 < T do
			task.wait(0.05)
			if root:FindFirstChild("SOPItemKnock") then broke = true break end -- you got knocked mid-war: it's off
		end
		t.model:SetAttribute("SOPThumbUntil", nil)
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		if broke then
			if t.hum then CombatUtil.clearMod(t.hum, "item_thumbwar") end
			if myHum then CombatUtil.clearMod(myHum, "item_thumbwar") end
			fxEvent:FireAllClients("thumbMiss", char, root.Position)
			return
		end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		stats.hits += 1
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or root.CFrame.LookVector, def.knock or 46, def.lift or 0.6, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
		end
		fxEvent:FireAllClients("thumbWin", char, t.model, t.root.Position)
	end)
	return 1
end
-- Frog: LEAPFROG: you vault in a big hop right over the nearest enemy; pushing off their head SQUASHES them back the way you came
function ItemHandler.leapfrog(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("frogMiss", char, root.Position) return 0 end
	local d = t.root.Position - root.Position
	local fl = Vector3.new(d.X, 0, d.Z)
	local f = fl.Magnitude > 0.3 and fl.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local dist = fl.Magnitude + (def.past or 6)
	local T = def.hopTime or 0.6
	local H = def.height or 9
	local overAt = math.clamp(fl.Magnitude / dist, 0.2, 0.9) * T
	fxEvent:FireAllClients("frogLeap", char, root.Position, f, dist, T, H)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local squashed = false
		local bv = ItemHandler.sopShove(root, "SOPLeapfrog", f * (dist / T) + Vector3.new(0, 4 * H / T, 0), T + 0.1, Vector3.new(6e4, 6e4, 6e4))
		while os.clock() - t0 < T and bv.Parent and ItemHandler.roundGen == gen do
			local u = os.clock() - t0
			bv.Velocity = f * (dist / T) + Vector3.new(0, 4 * H / T * (1 - 2 * u / T), 0)
			if not squashed and u >= overAt then
				squashed = true
				if t.root.Parent then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						stats.hits += 1
						if push(t.root, -f, def.knock or 30, def.lift or 0.2, knocker) then
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
						end
						fxEvent:FireAllClients("frogSquash", char, t.model, t.root.Position)
					end
				end
			end
			task.wait(0.03)
		end
		if bv.Parent then bv:Destroy() end
	end)
	return 1
end
-- Shark: FIN: a shark fin circles the nearest enemy for 2 s... then CHOMP (big hit). JUMP at the last moment and it misses
function ItemHandler.sharkFin(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("sharkMiss", char, root.Position, nil) return 0 end
	local T = def.circle or 2
	local y0 = t.root.Position.Y
	if knocker then KnockTag:tag(t.model, knocker) end
	fxEvent:FireAllClients("sharkOn", char, t.model, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local p = t.root.Position
		local air = (p.Y - y0) > (def.jumpClear or 2.4) -- (same jump test as the Trumpet wave: height above where they stood)
		if air then fxEvent:FireAllClients("sharkMiss", char, p, t.model) return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", p, t.model) return end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		local d = p - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 42, def.lift or 0.8, knocker) then
			fxEvent:FireAllClients("hit", def.id, p, t.model, ownerId, def.knock or 42)
		end
		fxEvent:FireAllClients("sharkChomp", char, t.model, p)
	end)
	return 1
end
-- Ukulele: ISLAND TIME: a lazy strum: every enemy near you slows to island time (half speed, low floaty jumps) for 4 s; you get a little pep
function ItemHandler.islandTime(char, root, def, knocker, ownerId)
	local R, dur = def.radius or 16, def.duration or 4
	fxEvent:FireAllClients("islandOn", char, root.Position, R, dur)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			CombatUtil.setMod(t.hum, "item_island", { mult = def.slow or 0.5, jumpMult = def.jumpMult or 0.6 }, dur)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPIslandUntil", os.clock() + dur)
			fxEvent:FireAllClients("islandIn", char, t.model, dur)
		end
	end
	if n > 0 then stats.hits += 1 end
	local myHum = char:FindFirstChildOfClass("Humanoid")
	if myHum then CombatUtil.setMod(myHum, "item_island_pep", { mult = def.pep or 1.15 }, dur) end
	return 1
end
-- Tumbleweed: TUMBLE: a big tumbleweed rolls straight ahead; everyone it rolls over gets TANGLED in it and carried along to the end
function ItemHandler.tumbleRoll(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local start = root.Position + f * 2
	local L, sp, W = def.length or 30, def.speed or 18, def.width or 3.4
	fxEvent:FireAllClients("tumbleOn", char, start, f, L, sp)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local caught = {}
		local list = {}
		while ItemHandler.roundGen == gen do
			local dist = math.min((os.clock() - t0) * sp, L)
			local pos = start + f * dist
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not caught[t.model] then
					local d = t.root.Position - pos
					if Vector3.new(d.X, 0, d.Z).Magnitude <= W and math.abs(d.Y) < 5 and not CombatUtil.isProtected(t.model) then
						caught[t.model] = true
						table.insert(list, t)
						if knocker then KnockTag:tag(t.model, knocker) end
						t.model:SetAttribute("LastItemHit", os.clock())
						stats.hits += 1
						fxEvent:FireAllClients("tumbleCatch", char, t.model)
					end
				end
			end
			for _, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local to = (pos + Vector3.new(0, 1.5, 0)) - t.root.Position
					ItemHandler.sopShove(t.root, "SOPTumble", f * sp + Vector3.new(to.X, 0, to.Z) * 6 + Vector3.new(0, math.clamp(to.Y * 4, -10, 10), 0), 0.15, Vector3.new(5e4, 5e4, 5e4))
				end
			end
			if dist >= L then break end
			task.wait(0.03)
		end
		for _, t in ipairs(list) do
			if t.root.Parent then
				local o = t.root:FindFirstChild("SOPTumble") if o then o:Destroy() end
				if push(t.root, f, def.knock or 24, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
				end
			end
		end
		fxEvent:FireAllClients("tumbleEnd", char, start + f * L)
	end)
	return 1
end
-- Lunchbox: SNACK ATTACK: it flips open and fires one snack at each of the 3 nearest enemies:
-- APPLE (bonk), SANDWICH (too full: slow for 3 s), JUICE BOX (squirt in the eyes: dizzy 2 s)
function ItemHandler.snackAttack(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < (def.sight or 22) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("lunchMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("lunchOpen", char, root.Position)
	local gen = ItemHandler.roundGen
	local T = def.flight or 0.4
	for i = 1, math.min(3, #list) do
		local t = list[i].t
		local which = ({ "apple", "sandwich", "juice" })[i]
		fxEvent:FireAllClients("lunchSnack", char, root.Position + Vector3.new(0, 1, 0), t.model, which, T + (i - 1) * 0.12)
		task.delay(T + (i - 1) * 0.12, function()
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			local dir = fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0)
			if which == "apple" then
				if push(t.root, dir, def.knock or 26, def.lift or 0.4, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 26)
				end
			elseif which == "sandwich" then
				CombatUtil.setMod(t.hum, "item_fullbelly", { mult = def.fullSlow or 0.55 }, def.fullTime or 3)
				push(t.root, dir, 8, 0.1, knocker)
			else
				ItemHandler.dizzyOn(t, def.dizzyTime or 2, knocker)
			end
			fxEvent:FireAllClients("lunchHit", t.model, t.root.Position, which)
		end)
	end
	return 1
end
-- Hairbrush: TANGLED: the brush snags in the nearest enemy's hair: for 4 s they can't get more than 7 studs from you
-- (walk them to the edge!), then you yank it out and they go flying
function ItemHandler.brushTangle(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 10)
	if not t then fxEvent:FireAllClients("brushMiss", char, root.Position) return 0 end
	local dur, len = def.duration or 4, def.leash or 7
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	t.model:SetAttribute("SOPTangledUntil", os.clock() + dur)
	stats.hits += 1
	fxEvent:FireAllClients("brushOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and t.root.Parent and root.Parent do
			if CombatUtil.isProtected(t.model) then break end
			local d = root.Position - t.root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude > len and not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPLeash", fl.Unit * math.min(40, (fl.Magnitude - len) * 8 + (def.tug or 14)), 0.12, Vector3.new(5e4, 0, 5e4))
			end
			task.wait(0.05)
		end
		t.model:SetAttribute("SOPTangledUntil", nil)
		local o = t.root:FindFirstChild("SOPLeash") if o then o:Destroy() end
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("brushOff", char, t.model, t.root.Position) return end
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or root.CFrame.LookVector, def.knock or 30, def.lift or 0.5, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
		end
		fxEvent:FireAllClients("brushOff", char, t.model, t.root.Position)
	end)
	return 1
end
-- Panda: PANDA-MONIUM: 3 baby pandas tumble out and roll after the 3 nearest enemies; each one that reaches its target bowls them over
function ItemHandler.pandaMonium(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < (def.sight or 26) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("pandaMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	for i = 1, math.min(def.count or 3, #list) do
		local t = list[i].t
		local side = Vector3.new(math.cos(i * 2.1), 0, math.sin(i * 2.1)) * 1.5
		local start = Vector3.new(root.Position.X, root.Position.Y - 2, root.Position.Z) + side
		fxEvent:FireAllClients("pandaRoll", char, start, t.model, i, def.speed or 24, def.chase or 1.8)
		task.spawn(function()
			local pos = start
			local t0 = os.clock()
			local last = t0
			while os.clock() - t0 < (def.chase or 1.8) and ItemHandler.roundGen == gen and t.root.Parent do
				local now = os.clock()
				local dt = now - last
				last = now
				local to = t.root.Position - Vector3.new(0, 2, 0) - pos
				local fl = Vector3.new(to.X, 0, to.Z)
				if fl.Magnitude <= (def.reach or 2.6) then
					if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
					if knocker then KnockTag:tag(t.model, knocker) end
					stats.hits += 1
					if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 24, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 24)
					end
					fxEvent:FireAllClients("pandaBonk", t.model, t.root.Position, i)
					return
				end
				pos = pos + fl.Unit * math.min(fl.Magnitude, (def.speed or 24) * dt) + Vector3.new(0, to.Y, 0) * math.min(1, dt * 8)
				task.wait(0.03)
			end
			fxEvent:FireAllClients("pandaTired", char, pos, i)
		end)
	end
	return 1
end
-- Owl: NIGHT WATCH: an owl perches on your shoulder for 10 s; the first 2 enemies who come close get SWOOPED:
-- grabbed in its talons, carried up and out over the side, and dropped
function ItemHandler.owlWatch(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 10, def.radius or 9
	char:SetAttribute("SOPOwlUntil", os.clock() + dur)
	fxEvent:FireAllClients("owlOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local left = def.swoops or 2
		local nextOk = 0
		local done = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and left > 0 and ItemHandler.roundGen == gen and root.Parent do
			local now = os.clock()
			if now >= nextOk then
				local best, bd = nil, R
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					local d = (t.root.Position - root.Position).Magnitude
					if d < bd and not done[t.model] and not CombatUtil.isProtected(t.model) then best, bd = t, d end
				end
				if best then
					left -= 1
					nextOk = now + (def.gap or 1)
					done[best.model] = true
					local t = best
					local d = t.root.Position - root.Position
					local out = Vector3.new(d.X, 0, d.Z)
					out = out.Magnitude > 0.3 and out.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
					local CT = def.carryTime or 0.8
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					stats.hits += 1
					fxEvent:FireAllClients("owlSwoop", char, t.model, out, CT)
					ItemHandler.sopShove(t.root, "SOPOwl", out * ((def.carry or 16) / CT) + Vector3.new(0, (def.hoist or 8) / CT, 0), CT, Vector3.new(6e4, 6e4, 6e4))
					task.delay(CT, function()
						if t.root.Parent then
							local o = t.root:FindFirstChild("SOPOwl") if o then o:Destroy() end
							if push(t.root, out, def.knock or 12, 0.05, knocker) then
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 12)
							end
							fxEvent:FireAllClients("owlDrop", char, t.model, t.root.Position)
						end
					end)
				end
			end
			task.wait(0.1)
		end
		char:SetAttribute("SOPOwlUntil", nil)
		fxEvent:FireAllClients("owlOff", char)
	end)
	return 1
end
-- Corn (thrown): KERNEL POP: wherever the cob lands it heats up and kernels POP out for 2.4 s, each one bonking someone near
function ItemHandler.cornPop(pr, spot)
	local def = pr.def
	local p = def.proj
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("cornLand", spot, p.popTime or 2.4, p.delay or 0.5)
	task.spawn(function()
		task.wait(p.delay or 0.5)
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local se = CombatUtil.selfZone(pr.shooter, def, spot, t0 - (p.delay or 0.5), (p.popRadius or 9) + 1.5) -- v200: kernels bonk the thrower too (grace)
		while os.clock() - t0 < (p.popTime or 2.4) and ItemHandler.roundGen == gen do
			local now = os.clock()
			local cands = {}
			for _, t in ipairs(CombatUtil.inRadius(spot + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(se), p.popRadius or 9)) do
				if (cd[t.model] or 0) <= now and not CombatUtil.isProtected(t.model) then table.insert(cands, t) end
			end
			if #cands > 0 then
				local t = cands[math.random(1, #cands)]
				cd[t.model] = now + (p.popCd or 0.6)
				local d = t.root.Position - spot
				local fl = Vector3.new(d.X, 0, d.Z)
				fxEvent:FireAllClients("cornPop", spot, t.model)
				t.model:SetAttribute("LastItemHit", os.clock())
				stats.hits += 1
				if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.popKnock or 14, p.popLift or 0.5, pr.knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, pr.ownerId, p.popKnock or 14)
				end
			else
				fxEvent:FireAllClients("cornPop", spot, nil)
			end
			task.wait(p.popEvery or 0.2)
		end
		fxEvent:FireAllClients("cornDone", spot)
	end)
end
-- Sprinkler (placed): TICK-TICK-TICK: the jet ticks slowly across a 140-degree fan in front of it, nudging whoever it sprays,
-- then WHOOSHES back across fast and shoves everyone in the way. Clients draw the jet from the same clock (no per-tick remotes)
function ItemHandler.sprinklerAngle(p, u)
	local per, slow = p.period or 2.4, p.slow or 2.0
	local half = math.rad((p.arc or 140) / 2)
	local k = u % per
	if k < slow then return -half + 2 * half * (k / slow), false end
	return half - 2 * half * ((k - slow) / (per - slow)), true
end
function ItemHandler.sprinklerStep(e, now)
	local p = e.def.place
	if not e.spInit then
		e.spInit = true
		local lv = e.model:GetPivot().LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		e.face = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.cd = setmetatable({}, { __mode = "k" })
		e.lastStep = now
		fxEvent:FireAllClients("sprinklerOn", e.model, e.pos, e.face, p.range or 16, (p.life or 9) - (p.armTime or 0.4), p.arc or 140, p.period or 2.4, p.slow or 2.0, p.armTime or 0.4)
	end
	local u = now - e.t0 - (p.armTime or 0.4)
	if u < 0 or now - e.lastStep < 0.05 then return end
	e.lastStep = now
	local ang, fast = ItemHandler.sprinklerAngle(p, u)
	local f = e.face
	local jet = Vector3.new(f.X * math.cos(ang) - f.Z * math.sin(ang), 0, f.X * math.sin(ang) + f.Z * math.cos(ang))
	local side = Vector3.new(-jet.Z, 0, jet.X) * (fast and -1 or 1)
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local m = fl.Magnitude
		if m > 0.5 and m <= (p.range or 16) and math.abs(d.Y) < 7 and fl.Unit:Dot(jet) > math.cos(math.rad(p.jetDeg or 11)) and (e.cd[t.model] or 0) <= now then
			e.cd[t.model] = now + (fast and (p.period or 2.4) * 0.5 or (p.tickCd or 0.45))
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local k = fast and (p.sweep or 26) or (p.tick or 9)
				local dir = (jet * 0.6 + side * 0.8).Unit
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				stats.hits += 1
				if push(t.root, dir, k, fast and (p.sweepLift or 0.3) or 0.1, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, k)
				end
				fxEvent:FireAllClients("sprinkled", t.model, t.root.Position, fast)
			end
		end
	end
end
-- Tent (placed): POP-UP TENT: it SPRINGS open with a WHOOMP and launches everyone standing on the spot; then for 8 s its
-- springy walls bounce off anyone who runs into it
function ItemHandler.tentStep(e, now)
	local p = e.def.place
	if not e.tInit then
		e.tInit = true
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tentSet", e.model, e.pos, p.armTime or 0.35)
	end
	if now - e.t0 < (p.armTime or 0.35) then return end
	if not e.popped then
		e.popped = true
		fxEvent:FireAllClients("tentPop", e.model, e.pos, p.popR or 6)
		for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.popR or 6)) do
			e.cd[t.model] = now + 1
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local d = t.root.Position - e.pos
				local fl = Vector3.new(d.X, 0, d.Z)
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				stats.hits += 1
				if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.pop or 30, p.popLift or 1.6, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.pop or 30)
				end
			end
		end
		return
	end
	for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.wallR or 4.4)) do
		if (e.cd[t.model] or 0) <= now and not CombatUtil.isProtected(t.model) then
			e.cd[t.model] = now + (p.wallCd or 0.8)
			local d = t.root.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			stats.hits += 1
			if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.wall or 22, p.wallLift or 0.4, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.wall or 22)
			end
			fxEvent:FireAllClients("tentBounce", e.model, t.model, t.root.Position)
		end
	end
end
-- Radio (placed): BASS DROP: the radio builds up for 2.6 s (rings pulse faster and faster: run!), then the BASS DROPS:
-- everyone within 15 is blasted up and away
function ItemHandler.radioStep(e, now)
	local p = e.def.place
	if not e.rInit then
		e.rInit = true
		fxEvent:FireAllClients("radioBuild", e.model, e.pos, p.build or 2.6, p.radius or 15)
	end
	if e.dropped or now - e.t0 < (p.build or 2.6) then return end
	e.dropped = true
	fxEvent:FireAllClients("radioDrop", e.model, e.pos, p.radius or 15)
	for _, t in ipairs(CombatUtil.inRadius(e.pos + Vector3.new(0, 2.5, 0), CombatUtil.selfEx(e), p.radius or 15)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			local d = t.root.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if e.knocker then KnockTag:tag(t.model, e.knocker) end
			stats.hits += 1
			if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), p.knock or 38, p.lift or 1.3, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 38)
			end
		end
	end
	e.done = true
end
-- ===== v190 batch AH1 helpers (lead #18) =====
-- Bagel: EVERYTHING BAGEL: it bonks the nearest enemy, then BOUNCES to the next nearest, and the next... up to 6, harder every bounce
function ItemHandler.bagelBounce(char, root, def, knocker, ownerId)
	local first = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not first then fxEvent:FireAllClients("bagelMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local hit = {}
		local cur = root.Position + Vector3.new(0, 1, 0)
		local t = first
		for b = 1, (def.bounces or 6) do
			if not t then break end
			hit[t.model] = true
			fxEvent:FireAllClients("bagelHop", char, cur, t.model, b, def.hopTime or 0.22)
			task.wait(def.hopTime or 0.22)
			if ItemHandler.roundGen ~= gen or not t.root.Parent then break end
			local d = t.root.Position - cur
			local fl = Vector3.new(d.X, 0, d.Z)
			local k = (def.knock or 16) * (1 + (b - 1) * (def.grow or 0.2))
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), k, def.lift or 0.4, knocker) then
				stats.hits += 1
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, k)
			end
			cur = t.root.Position
			local nxt, nd = nil, def.hop or 16
			for _, o in ipairs(CombatUtil.getTargets(char)) do
				local dd = (o.root.Position - cur).Magnitude
				if not hit[o.model] and dd < nd then nxt, nd = o, dd end
			end
			t = nxt
		end
		fxEvent:FireAllClients("bagelEnd", char, cur)
	end)
	return 1
end
-- Periscope: TORPEDO: a torpedo runs UNDER the floor straight ahead (only its bubble trail shows) and ERUPTS under the first enemy it passes
function ItemHandler.torpedoRun(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local start = root.Position
	local L, sp, W = def.length or 36, def.speed or 30, def.width or 2.8
	fxEvent:FireAllClients("torpedoOn", char, start, f, L, sp)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while ItemHandler.roundGen == gen do
			local dist = math.min((os.clock() - t0) * sp, L)
			local best, bd = nil, math.huge
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - start
				local along = Vector3.new(d.X, 0, d.Z):Dot(f)
				local side = (Vector3.new(d.X, 0, d.Z) - f * along).Magnitude
				if along > 0.5 and along <= dist and side <= W and math.abs(d.Y) < 8 and along < bd then best, bd = t, along end
			end
			if best then
				local p = best.root.Position
				fxEvent:FireAllClients("torpedoBoom", char, p, best.model)
				if CombatUtil.isProtected(best.model) then
					fxEvent:FireAllClients("block", p, best.model)
				else
					if knocker then KnockTag:tag(best.model, knocker) end
					if push(best.root, f, def.knock or 26, def.lift or 2.2, knocker) then
						stats.hits += 1
						fxEvent:FireAllClients("hit", def.id, p, best.model, ownerId, def.knock or 26)
					end
				end
				return
			end
			if dist >= L then fxEvent:FireAllClients("torpedoFizzle", char, start + f * L) return end
			task.wait(0.03)
		end
	end)
	return 1
end
-- Thermos: THERMAL: hot cocoa steam makes a rising column of hot air where you stand: enemies in it float up helplessly, and hits on floaters go 1.4x
function ItemHandler.thermalOn(char, root, def, knocker, ownerId)
	local c = root.Position
	local R, dur = def.radius or 7, def.duration or 5
	local baseY = c.Y
	fxEvent:FireAllClients("thermalOn", char, c, R, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local seen = setmetatable({}, { __mode = "k" })
		local se = CombatUtil.selfZone(char, def, c, t0, R + 1.5) -- v200: walk back into your own column and you float too
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(se))) do
				local d = t.root.Position - c
				if Vector3.new(d.X, 0, d.Z).Magnitude <= R and d.Y > -6 and d.Y < (def.height or 9) + 4 and not CombatUtil.isProtected(t.model) then
					if not seen[t.model] then
						seen[t.model] = true
						if knocker then KnockTag:tag(t.model, knocker) end
						stats.hits += 1
						fxEvent:FireAllClients("thermalIn", char, t.model)
					end
					t.model:SetAttribute("LastItemHit", os.clock())
					t.model:SetAttribute("SOPThermalUntil", os.clock() + 0.4)
					if not t.root:FindFirstChild("SOPItemKnock") then
						local vy = math.clamp((baseY + (def.height or 9) - t.root.Position.Y) * 3, -3, def.rise or 12)
						ItemHandler.sopShove(t.root, "SOPThermal", Vector3.new(0, vy, 0), 0.15, Vector3.new(0, 6e4, 0))
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("thermalOff", char, c)
	end)
	return 1
end
-- Lobster: SNIP SNIP: the lobster pinches the nearest enemy and SNIPS the item in their hand in half (half its uses gone; a last use is snipped clean)
function ItemHandler.lobsterSnip(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("snipMiss", char, root.Position) return 0 end
	local T = def.flight or 0.35
	fxEvent:FireAllClients("snipOn", char, root.Position, t.model, T)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		local tool = t.model:FindFirstChildOfClass("Tool")
		local tdef = tool and Defs.Items[Defs.idForTool(tool) or ""]
		local cut, left = 0, nil
		if tool and tdef and not tool:GetAttribute("UsedUp") and (tdef.uses or 0) > 0 then
			local u = tool:GetAttribute("Uses") or tdef.uses
			cut = math.max(1, math.ceil(u / 2))
			left = math.max(0, u - cut)
			tool:SetAttribute("Uses", left)
			if left <= 0 then
				tool:SetAttribute("UsedUp", true)
				task.delay(0.4, function() if tool.Parent then tool:Destroy() end end)
			end
		end
		fxEvent:FireAllClients("snipped", char, t.model, t.root.Position, tool and tool.Name or "", cut, left or -1)
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		if push(t.root, fl.Magnitude > 0.2 and fl.Unit or Vector3.new(1, 0, 0), def.knock or 20, def.lift or 0.35, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 20)
		end
	end)
	return 1
end
-- Llama (placed): DON'T STAND BEHIND IT: the llama SPITS at whoever's in front of it, and BUCK-KICKS anyone who sneaks up behind it
function ItemHandler.llamaStep(e, now)
	local p = e.def.place
	if not e.llInit then
		e.llInit = true
		e.kickCd = setmetatable({}, { __mode = "k" })
		e.nextSpit = e.t0 + (p.armTime or 0.5)
		local lv = e.model:GetPivot().LookVector
		local f = Vector3.new(lv.X, 0, lv.Z)
		e.face = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		fxEvent:FireAllClients("llamaOn", e.model, e.pos)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	local spitT, spitD = nil, p.spitRange or 18
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local m = fl.Magnitude
		if m > 0.1 and math.abs(d.Y) < 8 then
			local dot = fl.Unit:Dot(e.face)
			if dot < -0.3 and m <= (p.kickR or 6) and (e.kickCd[t.model] or 0) <= now then
				e.kickCd[t.model] = now + (p.kickCd or 1.2)
				fxEvent:FireAllClients("llamaKick", e.model, t.model, e.pos)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if e.knocker then KnockTag:tag(t.model, e.knocker) end
					stats.hits += 1
					if push(t.root, fl.Unit, p.kick or 50, p.kickLift or 0.7, e.knocker) then
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.kick or 50)
					end
				end
			elseif dot > 0.5 and m < spitD and not CombatUtil.isProtected(t.model) then
				spitT, spitD = t, m
			end
		end
	end
	if spitT and now >= e.nextSpit then
		e.nextSpit = now + (p.spitEvery or 1.4)
		local tr = spitT.root
		fxEvent:FireAllClients("llamaSpit", e.model, e.pos + Vector3.new(0, 3, 0) + e.face * 1.5, spitT.model)
		task.delay(0.25, function()
			if not tr.Parent or CombatUtil.isProtected(spitT.model) then return end
			if e.knocker then KnockTag:tag(spitT.model, e.knocker) end
			stats.hits += 1
			local d = tr.Position - e.pos
			local fl = Vector3.new(d.X, 0, d.Z)
			if push(tr, fl.Magnitude > 0.1 and fl.Unit or e.face, p.spit or 24, p.spitLift or 0.3, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, spitT.model, e.ownerId, p.spit or 24)
			end
		end)
	end
end

-- ===== v188 batch AG2 helpers (lead #18) =====
-- Salt Shaker: SPILLED SALT: bad luck! The 3 nearest enemies are jinxed for 8 s: every item they try to use has a 50% chance to BACKFIRE in their face
ItemHandler.jinxBy = ItemHandler.jinxBy or setmetatable({}, { __mode = "k" })
function ItemHandler.spillSalt(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 20) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	local n = 0
	for _, x in ipairs(list) do
		if n >= (def.count or 3) then break end
		local t = x.t
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			t.model:SetAttribute("SOPJinxUntil", os.clock() + (def.duration or 8))
			t.model:SetAttribute("SOPJinxChance", def.chance or 0.5)
			t.model:SetAttribute("SOPJinxKnock", def.backfire or 24)
			ItemHandler.jinxBy[t.model] = knocker
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			fxEvent:FireAllClients("jinxOn", char, root.Position, t.model, def.duration or 8)
		end
	end
	if n == 0 then fxEvent:FireAllClients("jinxMiss", char, root.Position) return 0 end
	return 1
end
-- Walrus: BLUBBER: for 6 s you're a big blubbery walrus: hits barely move you, and anyone who bumps into you BOUNCES off
function ItemHandler.blubberOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	char:SetAttribute("SOPBlubberUntil", os.clock() + dur)
	char:SetAttribute("SOPBlubberMult", def.taken or 0.4)
	fxEvent:FireAllClients("blubberOn", char, dur)
	local gen = ItemHandler.roundGen
	local cd = setmetatable({}, { __mode = "k" })
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent and (char:GetAttribute("SOPBlubberUntil") or 0) > os.clock() do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.touch or 3.6) and math.abs(d.Y) < 4.5 and (cd[t.model] or 0) < os.clock() then
					cd[t.model] = os.clock() + (def.touchCd or 0.6)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						local lv = root.CFrame.LookVector
						local dir = fl.Magnitude > 0.2 and fl.Unit or Vector3.new(lv.X, 0, lv.Z).Unit
						if push(t.root, dir, def.knock or 34, def.lift or 0.45, knocker) then
							stats.hits += 1
							fxEvent:FireAllClients("blubberBounce", char, t.model, root.Position + dir * 1.6)
							fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 34)
						end
					end
				end
			end
			task.wait(0.05)
		end
		if char.Parent then char:SetAttribute("SOPBlubberUntil", nil) end
		fxEvent:FireAllClients("blubberOff", char)
	end)
	return 1
end
-- Wheelbarrow: RUNAWAY BARROW: the nearest enemy is plopped into a runaway wheelbarrow for 5 s: it keeps rolling, it won't stop, and it barely steers
function ItemHandler.runawayBarrow(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 20)
	if not t then fxEvent:FireAllClients("barrowMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 5
	local minS, maxS = def.minSpeed or 14, def.speed or 22
	fxEvent:FireAllClients("barrowOn", char, root.Position, t.model, dur)
	local gen = ItemHandler.roundGen
	local tr = t.root
	t.model:SetAttribute("SOPRunawayUntil", os.clock() + dur)
	task.spawn(function()
		local av = tr.AssemblyLinearVelocity
		local v = Vector3.new(av.X, 0, av.Z)
		if v.Magnitude < minS then
			local away = tr.Position - root.Position
			away = Vector3.new(away.X, 0, away.Z)
			v = (away.Magnitude > 0.3 and away.Unit or Vector3.new(1, 0, 0)) * minS
		end
		local t0, last = os.clock(), os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and tr.Parent do
			local now = os.clock()
			local dt = now - last
			last = now
			if tr:FindFirstChild("SOPItemKnock") then
				local kv = tr.AssemblyLinearVelocity -- a hit: the barrow takes on the knock's speed
				local fk = Vector3.new(kv.X, 0, kv.Z)
				if fk.Magnitude > minS then v = fk.Unit * math.min(fk.Magnitude, maxS * 1.6) end
			else
				local hum = t.model:FindFirstChildOfClass("Humanoid")
				local md = hum and hum.MoveDirection
				local want = v
				if typeof(md) == "Vector3" and md.Magnitude > 0.1 then want = Vector3.new(md.X, 0, md.Z).Unit * maxS end
				v = v:Lerp(want, math.clamp((def.steer or 1.0) * dt, 0, 1))
				if v.Magnitude < minS then v = (v.Magnitude > 0.1 and v.Unit or Vector3.new(1, 0, 0)) * minS end
				ItemHandler.sopShove(tr, "SOPRunaway", v, 0.15, Vector3.new(4e4, 0, 4e4))
			end
			task.wait(0.05)
		end
		if t.model.Parent then t.model:SetAttribute("SOPRunawayUntil", nil) end
		local o = tr.Parent and tr:FindFirstChild("SOPRunaway") if o then o:Destroy() end
		fxEvent:FireAllClients("barrowOff", t.model)
	end)
	return 1
end
-- Robot Arm (placed): CLAW MACHINE: the claw grabs the nearest enemy, hoists them up, swings them out over the void... and lets go
function ItemHandler.clawRelease(e, why)
	local c = e.cur
	if not c then return end
	e.cur = nil
	local tr = c.t.root
	local o = tr.Parent and tr:FindFirstChild("SOPClaw") if o then o:Destroy() end
	fxEvent:FireAllClients("clawDrop", e.model, c.t.model, tr.Parent and tr.Position or e.pos, why)
end
function ItemHandler.clawStep(e, now)
	local p = e.def.place
	if not e.caInit then
		e.caInit = true
		e.used = setmetatable({}, { __mode = "k" })
		e.count = 0
		e.nextT = e.t0 + (p.armTime or 0.6)
		fxEvent:FireAllClients("clawOn", e.model, e.pos)
	end
	local c = e.cur
	if not c then
		if e.count >= (p.max or 2) then e.done = true return end
		if now < e.nextT then return end
		local best, bd = nil, math.huge
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if not e.used[t.model] and dd <= (p.reach or 18) and dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if not best then return end
		e.used[best.model] = true
		e.count += 1
		local from = best.root.Position
		local away = Vector3.new(from.X - e.pos.X, 0, from.Z - e.pos.Z)
		away = away.Magnitude > 0.5 and away.Unit or Vector3.new(1, 0, 0)
		-- the prize chute: the nearest spot (8 directions) with no floor under it, else straight out away from the arm
		local dropDir, dropDist = away, p.carry or 14
		local bestD = math.huge
		for k = 0, 7 do
			local ang = k * math.pi / 4
			local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
			for _, dist in ipairs({ 5, 8, 11, 14, 18 }) do
				if not ItemHandler.groundClear(from + u * dist + Vector3.new(0, 2, 0), 14) then
					if dist < bestD then bestD, dropDir, dropDist = dist, u, dist + 3 end
					break
				end
			end
		end
		local hoist = p.hoist or 10
		c = { t = best, t0 = now, phase = "grab", goal = from + dropDir * dropDist + Vector3.new(0, hoist, 0), top = from + Vector3.new(0, hoist, 0) }
		e.cur = c
		if e.knocker then KnockTag:tag(best.model, e.knocker) end
		best.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("clawGrab", e.model, best.model, e.pos, c.goal)
		return
	end
	local tr = c.t.root
	if not tr.Parent then e.cur = nil e.nextT = now + (p.gap or 1.2) return end
	if tr:FindFirstChild("SOPItemKnock") then ItemHandler.clawRelease(e, "knocked") e.nextT = now + (p.gap or 1.2) return end
	local goal
	if c.phase == "grab" then
		goal = tr.Position
		if now - c.t0 > (p.grab or 0.4) then c.phase = "lift" c.t1 = now end
	elseif c.phase == "lift" then
		goal = c.top
		if (tr.Position - c.top).Magnitude < 1.5 or now - c.t1 > (p.liftTime or 0.9) then c.phase = "carry" c.t2 = now end
	else
		goal = c.goal
		if (tr.Position - c.goal).Magnitude < 1.5 or now - c.t2 > (p.carryTime or 1.2) then
			ItemHandler.clawRelease(e, "drop")
			e.nextT = now + (p.gap or 1.2)
			return
		end
	end
	local d = goal - tr.Position
	local vel = d * 6
	if vel.Magnitude > (p.speed or 26) then vel = vel.Unit * (p.speed or 26) end
	ItemHandler.sopShove(tr, "SOPClaw", vel, 0.15, Vector3.new(6e4, 6e4, 6e4))
end
-- Mushroom Lamp (placed): TOPSY-TURVY: for 8 s, enemies in the lamp's glow get it all backwards: they walk the OPPOSITE way they try to go
function ItemHandler.topsyStep(e, now)
	local p = e.def.place
	local R = p.radius or 12
	if not e.tpInit then
		e.tpInit = true
		e.dizzy = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("topsyOn", e.model, e.pos, R, p.glow or 8)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	if t > (p.glow or 8) then e.done = true return end
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= R and math.abs(d.Y) < 8 and not CombatUtil.isProtected(tg.model) then
			if not e.dizzy[tg.model] then
				e.dizzy[tg.model] = true
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				stats.hits += 1
				fxEvent:FireAllClients("topsyIn", e.model, tg.model, p.linger or 1.5)
			end
			tg.model:SetAttribute("SOPTopsyUntil", now + (p.linger or 1.5))
			tg.model:SetAttribute("LastItemHit", now)
		end
	end
	for model in pairs(e.dizzy) do
		local r = model.Parent and model:FindFirstChild("HumanoidRootPart")
		local hum = model.Parent and model:FindFirstChildOfClass("Humanoid")
		if r and hum and (model:GetAttribute("SOPTopsyUntil") or 0) > now and not r:FindFirstChild("SOPItemKnock") then
			local md = hum.MoveDirection
			if typeof(md) == "Vector3" and Vector3.new(md.X, 0, md.Z).Magnitude > 0.1 then
				local sp = (hum.WalkSpeed or 16) * (p.mult or 1.0)
				ItemHandler.sopShove(r, "SOPTopsy", -Vector3.new(md.X, 0, md.Z).Unit * math.max(sp, 10), 0.12, Vector3.new(3e4, 0, 3e4))
			end
		end
	end
end

-- ===== v187 batch AG1 helpers (lead #17) =====
-- Pancake: ROLL-UP: the nearest enemy is rolled up in a pancake like a crepe for 3 s: stuck in place, and any hit sends them ROLLING 1.5x along the ground
function ItemHandler.pancakeRoll(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("crepeMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 3
	local T = def.flight or 0.35
	fxEvent:FireAllClients("crepeOn", char, root.Position, t.model, T, dur)
	local gen = ItemHandler.roundGen
	task.delay(T, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		t.model:SetAttribute("SOPCrepeUntil", os.clock() + dur)
		t.model:SetAttribute("SOPCrepeMult", def.mult or 1.5)
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and t.root.Parent do
			if not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPCrepe", Vector3.new(0, math.min(t.root.AssemblyLinearVelocity.Y, 0), 0), 0.12, Vector3.new(4e4, 0, 4e4))
			end
			task.wait(0.05)
		end
		if t.model.Parent then t.model:SetAttribute("SOPCrepeUntil", nil) end
		local o = t.root.Parent and t.root:FindFirstChild("SOPCrepe") if o then o:Destroy() end
		fxEvent:FireAllClients("crepeOff", t.model)
	end)
	return 1
end
-- Snowflake: KALEIDOSCOPE: the snowflake hovers over the nearest enemy, then fires 6 ice beams out from them in a star: anyone standing on a beam is blasted out along it
function ItemHandler.snowflakeStar(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("starMiss", char, root.Position) return 0 end
	local a0 = math.random() * math.pi / 3
	fxEvent:FireAllClients("flakeOn", char, root.Position, t.model, def.hover or 1.0, a0, def.beam or 18)
	local gen = ItemHandler.roundGen
	task.delay(def.hover or 1.0, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local c = t.root.Position
		fxEvent:FireAllClients("flakeBurst", t.model, c, a0, def.beam or 18)
		stats.hits += 1
		if not CombatUtil.isProtected(t.model) then
			if push(t.root, Vector3.new(0.01, 0, 0), def.selfKnock or 8, def.selfLift or 1.2, knocker) then
				fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.selfKnock or 8)
			end
		end
		for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: standing on a beam gets you too
			if o.model ~= t.model then
				local d = o.root.Position - c
				local fl = Vector3.new(d.X, 0, d.Z)
				if math.abs(d.Y) < 7 and fl.Magnitude <= (def.beam or 18) and fl.Magnitude > 0.3 then
					for k = 0, 5 do
						local ang = a0 + k * math.pi / 3
						local u = Vector3.new(math.cos(ang), 0, math.sin(ang))
						local along = fl:Dot(u)
						if along > 0 and (fl - u * along).Magnitude <= (def.width or 2.2) then
							if CombatUtil.isProtected(o.model) then
								fxEvent:FireAllClients("block", o.root.Position, o.model)
							elseif push(o.root, u, def.knock or 34, def.lift or 0.35, knocker) then
								fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 34)
							end
							break
						end
					end
				end
			end
		end
	end)
	return 1
end
-- Toilet (placed): GOTTA GO: the nearest enemy suddenly has to GO: they run to the toilet, sit stuck for a moment... then get FLUSHED sky-high
function ItemHandler.toiletStep(e, now)
	local p = e.def.place
	if not e.tlInit then
		e.tlInit = true
		e.used = setmetatable({}, { __mode = "k" })
		e.count = 0
		fxEvent:FireAllClients("toiletOn", e.model, e.pos)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	if not e.cur and e.count < (p.max or 2) then
		local best, bd = nil, math.huge
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if not e.used[t.model] and dd <= (p.reach or 30) and dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
		end
		if best then
			e.used[best.model] = true
			e.count += 1
			e.cur = { t = best, t0 = now, phase = "run" }
			if e.knocker then KnockTag:tag(best.model, e.knocker) end
			best.model:SetAttribute("LastItemHit", now)
			stats.hits += 1
			fxEvent:FireAllClients("toiletCall", e.model, best.model)
		end
	end
	local c = e.cur
	if c then
		local tr = c.t.root
		if not tr.Parent then e.cur = nil return end
		if c.phase == "run" then
			local d = (e.pos + Vector3.new(0, 3, 0)) - tr.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude < (p.arrive or 2.5) or now - c.t0 > (p.runTime or 4) then
				c.phase = "sit"
				c.t1 = now
				local o = tr:FindFirstChild("SOPGottaGo") if o then o:Destroy() end
				fxEvent:FireAllClients("toiletSit", e.model, c.t.model)
			elseif not tr:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(tr, "SOPGottaGo", fl.Unit * (p.run or 20), 0.15, Vector3.new(4e4, 0, 4e4))
			else
				e.cur = nil -- a hit knocked them off course: they got away
			end
		elseif c.phase == "sit" then
			if now - c.t1 < (p.sit or 1.2) then
				if not tr:FindFirstChild("SOPItemKnock") then
					local g = (e.pos + Vector3.new(0, 3, 0)) - tr.Position
					ItemHandler.sopShove(tr, "SOPPinned", Vector3.new(g.X * 6, 0, g.Z * 6), 0.12, Vector3.new(6e4, 0, 6e4))
				end
			else
				local o = tr:FindFirstChild("SOPPinned") if o then o:Destroy() end
				fxEvent:FireAllClients("toiletFlush", e.model, c.t.model, tr.Position)
				local ang = math.random() * math.pi * 2
				if push(tr, Vector3.new(math.cos(ang), 0, math.sin(ang)), p.knock or 30, p.lift or 2.2, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, tr.Position, c.t.model, e.ownerId, p.knock or 30)
				end
				e.cur = nil
			end
		end
	end
	if not e.cur and e.count >= (p.max or 2) then e.done = true end
end
-- Bathtub (placed): SLOSH: the bath sloshes back and forth: everyone near it is washed one way, then the other, then back, harder each time
function ItemHandler.bathStep(e, now)
	local p = e.def.place
	if not e.btInit then
		e.btInit = true
		local rv = e.model:GetPivot().RightVector
		local f = Vector3.new(rv.X, 0, rv.Z)
		e.axis = f.Magnitude > 0.1 and f.Unit or Vector3.new(1, 0, 0)
		e.lastFlip = -1
		fxEvent:FireAllClients("bathOn", e.model, e.pos, e.axis, p.slosh or 8, p.every or 1.0, p.radius or 12)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	if t > (p.slosh or 8) then e.done = true return end
	local n = math.floor(t / (p.every or 1.0))
	local sgn = (n % 2 == 0) and 1 or -1
	if n ~= e.lastFlip then e.lastFlip = n fxEvent:FireAllClients("bathWave", e.model, e.pos, e.axis * sgn) end
	local sp = (p.speed or 16) * (1 + n * (p.grow or 0.12))
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.radius or 12) and math.abs(d.Y) < 7 and not tg.root:FindFirstChild("SOPItemKnock") then
			if CombatUtil.isProtected(tg.model) then continue end
			if not e.wet then e.wet = setmetatable({}, { __mode = "k" }) end
			if not e.wet[tg.model] then
				e.wet[tg.model] = true
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				stats.hits += 1
			end
			tg.model:SetAttribute("LastItemHit", now)
			ItemHandler.sopShove(tg.root, "SOPSlosh", e.axis * sgn * sp, 0.12, Vector3.new(3e4, 0, 3e4))
		end
	end
end
-- Service Bell: LAST CALL: DING! Everyone near you has 3 s to get out... DING DING: anyone still inside gets bounced out
function ItemHandler.lastCall(char, root, def, knocker, ownerId)
	local c = root.Position
	local R = def.radius or 16
	fxEvent:FireAllClients("bellOn", char, c, R, def.fuse or 3)
	local gen = ItemHandler.roundGen
	task.delay(def.fuse or 3, function()
		if ItemHandler.roundGen ~= gen then return end
		fxEvent:FireAllClients("bellLast", char, c, R)
		for _, t in ipairs(CombatUtil.getTargets(char)) do
			local d = t.root.Position - c
			local fl = Vector3.new(d.X, 0, d.Z)
			if fl.Magnitude <= R and math.abs(d.Y) < 8 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, fl.Magnitude > 0.3 and fl or Vector3.new(1, 0, 0), def.knock or 46, def.lift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		end
	end)
	return 1
end
-- ===== v185 batch AF2 helpers (lead #17) =====
-- Origami Crane: FLOCK: 5 paper cranes circle the nearest enemy, then dive at them one by one from 5 different directions
function ItemHandler.craneFlock(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("flockMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local n = def.cranes or 5
	local a0 = math.random() * math.pi * 2
	fxEvent:FireAllClients("flockOn", char, root.Position, t.model, n, a0, def.circle or 1.0, def.gap or 0.35)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		task.wait(def.circle or 1.0)
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			local ang = a0 + (k - 1) * math.pi * 2 / n
			local from = Vector3.new(math.cos(ang), 0, math.sin(ang))
			fxEvent:FireAllClients("flockDive", t.model, k, ang)
			task.wait(def.gap or 0.35)
			if not t.root.Parent then return end
			local kn = k == n and (def.last or 30) or (def.knock or 16)
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, -from, kn, k == n and 0.45 or 0.2, knocker) then
				fxEvent:FireAllClients("flockHit", t.model, t.root.Position, k)
				if k == n then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
			end
		end
	end)
	return 1
end
-- Gavel: VERDICT: a giant gavel slams down on whoever LAST hit you (else the nearest enemy): pinned, then bounced
function ItemHandler.gavelVerdict(char, root, def, knocker, ownerId)
	local t
	local lh = ItemHandler.lastHitBy and ItemHandler.lastHitBy[char]
	if lh and lh.m and lh.m.Parent and os.clock() - lh.t <= (def.memory or 15) then
		local r = lh.m:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - root.Position).Magnitude <= (def.range or 50) then
			for _, x in ipairs(CombatUtil.getTargets(char)) do if x.model == lh.m then t = x end end
		end
	end
	local revenge = t ~= nil
	t = t or ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("gavelMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("gavelOn", char, t.model, def.windup or 0.8, revenge)
	local gen = ItemHandler.roundGen
	task.delay(def.windup or 0.8, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		fxEvent:FireAllClients("gavelSlam", t.model, t.root.Position)
		ItemHandler.sopShove(t.root, "SOPPinned", Vector3.new(0, -20, 0), def.pin or 1.0, Vector3.new(1e5, 1e5, 1e5))
		task.delay(def.pin or 1.0, function()
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			local o = t.root:FindFirstChild("SOPPinned") if o then o:Destroy() end
			local d = t.root.Position - root.Position
			local fl = Vector3.new(d.X, 0, d.Z)
			if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.knock or 40, def.lift or 1.0, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
			end
		end)
	end)
	return 1
end
-- Tuning Fork: RESONANCE: 5 pulses push everyone near you IN, OUT, IN, OUT... each one stronger, until the last one sends them flying
function ItemHandler.tuningResonance(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
		end
	end
	local models = {}
	for k, t in ipairs(list) do models[k] = t.model end
	fxEvent:FireAllClients("forkOn", char, models)
	local gen = ItemHandler.roundGen
	local pw = def.powers or { 10, 15, 22, 32, 46 }
	task.spawn(function()
		for k = 1, #pw do
			task.wait(def.every or 0.8)
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			local out = (k % 2 == 1) == (#pw % 2 == 1) -- the LAST pulse is always OUT
			fxEvent:FireAllClients("forkPulse", char, root.Position, k, out)
			for _, t in ipairs(list) do
				if t.root.Parent and (t.root.Position - root.Position).Magnitude <= (def.keep or 26) then
					local d = t.root.Position - root.Position
					local fl = Vector3.new(d.X, 0, d.Z)
					fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0)
					if push(t.root, out and fl or -fl, pw[k], k == #pw and 0.45 or 0.15, knocker) and k == #pw then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, pw[k])
					end
				end
			end
		end
	end)
	return 1
end
-- Castanets: OLE!: for 5 s you're a matador. Any enemy who rushes at you is sidestepped and sent sailing right past you
function ItemHandler.castanetsOle(char, root, def, knocker, ownerId)
	local dur = def.duration or 5
	fxEvent:FireAllClients("oleOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local done = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not done[t.model] and not t.root:FindFirstChild("SOPItemKnock") then
					local d = root.Position - t.root.Position
					local fl = Vector3.new(d.X, 0, d.Z)
					local v = t.root.AssemblyLinearVelocity
					local vf = Vector3.new(v.X, 0, v.Z)
					if fl.Magnitude <= (def.reach or 6) and fl.Magnitude > 0.1 and vf.Magnitude > (def.rush or 10) and vf.Unit:Dot(fl.Unit) > 0.6 then
						done[t.model] = true
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						else
							local p = math.max(vf.Magnitude * (def.mult or 1.8), def.min or 36)
							if push(t.root, vf, math.min(p, def.max or 60), def.lift or 0.35, knocker) then
								fxEvent:FireAllClients("oleDodge", char, t.model, t.root.Position)
								fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, p)
							end
						end
					end
				end
			end
			task.wait(0.03)
		end
		fxEvent:FireAllClients("oleOff", char)
	end)
	return 1
end
-- Paper Fan: PAPER-LIGHT: the 3 nearest enemies turn to paper for 5 s: they flutter down slowly and every hit blows them 1.6x as far
function ItemHandler.paperLight(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 18) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	if #list == 0 then fxEvent:FireAllClients("paperMiss", char, root.Position) return 0 end
	local dur = def.duration or 5
	local got = {}
	for k = 1, math.min(#list, def.count or 3) do
		local t = list[k].t
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(got, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPPaperUntil", os.clock() + dur)
			t.model:SetAttribute("SOPPaperMult", def.mult or 1.6)
			stats.hits += 1
		end
	end
	local models = {}
	for k, t in ipairs(got) do models[k] = t.model end
	fxEvent:FireAllClients("paperOn", char, root.Position, models, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(got) do
				if t.root.Parent then
					local v = t.root.AssemblyLinearVelocity
					if v.Y < -(def.fall or 6) then
						ItemHandler.sopShove(t.root, "SOPFlutter", Vector3.new(0, -(def.fall or 6), 0), 0.1, Vector3.new(0, 4e4, 0))
					end
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(got) do
			if t.model.Parent then t.model:SetAttribute("SOPPaperUntil", nil) end
			local o = t.root.Parent and t.root:FindFirstChild("SOPFlutter") if o then o:Destroy() end
		end
		fxEvent:FireAllClients("paperOff", models)
	end)
	return 1
end
-- ===== v184 batch AF1 helpers (lead #17) =====
-- Snow Shovel: PLOW: for 4 s everyone in front of your shovel is piled onto the blade and pushed along WITH you. Walk them to the edge
function ItemHandler.snowPlow(char, root, def, knocker, ownerId)
	local dur = def.duration or 4
	fxEvent:FireAllClients("plowOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local held = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local sd = Vector3.new(-f.Z, 0, f.X)
			local v = root.AssemblyLinearVelocity
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				local along, off = fl:Dot(f), fl:Dot(sd)
				if along > 1 and along < (def.reach or 5.5) and math.abs(off) < (def.width or 3.5) and math.abs(d.Y) < 5 and not t.root:FindFirstChild("SOPItemKnock") then
					if CombatUtil.isProtected(t.model) then
						if not held[t.model] then held[t.model] = "p" fxEvent:FireAllClients("block", t.root.Position, t.model) end
					elseif held[t.model] ~= "p" then
						if not held[t.model] then
							held[t.model] = true
							if knocker then KnockTag:tag(t.model, knocker) end
							stats.hits += 1
							fxEvent:FireAllClients("plowGrab", t.model, t.root.Position)
						end
						t.model:SetAttribute("LastItemHit", os.clock())
						local goal = root.Position + f * (def.blade or 3.5) + sd * math.clamp(off, -2, 2)
						local g = goal - t.root.Position
						ItemHandler.sopShove(t.root, "SOPPlow", Vector3.new(v.X + g.X * 8, 0, v.Z + g.Z * 8), 0.12, Vector3.new(6e4, 0, 6e4))
					end
				end
			end
			task.wait(0.05)
		end
		if not root.Parent then return end
		local lk = root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		for m, h in pairs(held) do
			local r = h == true and m.Parent and m:FindFirstChild("HumanoidRootPart")
			if r then
				local o = r:FindFirstChild("SOPPlow") if o then o:Destroy() end
				if (r.Position - root.Position).Magnitude < 9 and push(r, f.Magnitude > 0.1 and f or Vector3.new(0, 0, -1), def.knock or 22, def.lift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, r.Position, m, ownerId, def.knock or 22)
				end
			end
		end
		fxEvent:FireAllClients("plowOff", char)
	end)
	return 1
end
-- Rollerblade: HIP CHECK: for 6 s, any enemy who comes up beside you gets hip-checked out sideways
function ItemHandler.hipCheck(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	fxEvent:FireAllClients("skateOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen and root.Parent do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local sd = Vector3.new(-f.Z, 0, f.X)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				local along, off = fl:Dot(f), fl:Dot(sd)
				if math.abs(along) < (def.span or 2.2) and math.abs(off) > 0.4 and math.abs(off) < (def.reach or 3.6) and math.abs(d.Y) < 4 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + (def.cd or 0.8)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, (off >= 0 and sd or -sd) + f * 0.3, def.knock or 36, def.lift or 0.3, knocker) then
						fxEvent:FireAllClients("hipHit", char, t.model, t.root.Position)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 36)
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("skateOff", char)
	end)
	return 1
end
-- Gumdrop: SWEET SPOT: a gumdrop sticks to the nearest enemy's back for 6 s. Hits from BEHIND them knock 2x, from the front only 0.6x
function ItemHandler.sweetSpot(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("sweetMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local untilT = os.clock() + (def.flight or 0.35) + (def.duration or 6)
	t.model:SetAttribute("SOPSweetUntil", untilT)
	t.model:SetAttribute("SOPSweetMult", def.mult or 2)
	t.model:SetAttribute("SOPSweetFront", def.front or 0.6)
	fxEvent:FireAllClients("sweetOn", char, root.Position, t.model, def.flight or 0.35, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.delay((def.flight or 0.35) + (def.duration or 6) + 0.05, function()
		if t.model.Parent and (t.model:GetAttribute("SOPSweetUntil") or 0) <= os.clock() then
			t.model:SetAttribute("SOPSweetUntil", nil)
			fxEvent:FireAllClients("sweetOff", t.model)
		end
	end)
	return 1
end
-- Harp (placed): STRINGS: 5 glowing harp strings fan out in front of it. Any enemy who crosses a string is PLUCKED away across it
function ItemHandler.harpStep(e, now)
	local p = e.def.place
	if not e.hpInit then
		e.hpInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.strings = {}
		local n = p.strings or 5
		for k = 1, n do
			local ang = math.rad(-(p.fan or 40) + (k - 1) * 2 * (p.fan or 40) / math.max(n - 1, 1))
			local d = CFrame.Angles(0, ang, 0):VectorToWorldSpace(f)
			table.insert(e.strings, { dir = d, nrm = Vector3.new(-d.Z, 0, d.X), side = {} })
		end
		fxEvent:FireAllClients("harpOn", e.model, e.pos, f, p.length or 16, n, p.fan or 40, p.life or 10)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if math.abs(d.Y) < 7 and fl.Magnitude < (p.length or 16) + 1 then
			for k, s in ipairs(e.strings) do
				local along = fl:Dot(s.dir)
				local sgn = fl:Dot(s.nrm) >= 0 and 1 or -1
				local prev = s.side[t.model]
				s.side[t.model] = sgn
				if prev and prev ~= sgn and along > 0.5 and along < (p.length or 16) then
					s.plucked = s.plucked or setmetatable({}, { __mode = "k" })
					if not s.plucked[t.model] then
						s.plucked[t.model] = true
						if CombatUtil.isProtected(t.model) then
							fxEvent:FireAllClients("block", t.root.Position, t.model)
						elseif push(t.root, s.nrm * sgn, p.knock or 34, p.lift or 0.35, e.knocker) then
							fxEvent:FireAllClients("harpPluck", e.model, k, t.model, t.root.Position)
							fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 34)
						end
					end
				end
			end
		end
	end
end
-- Unicycle: TIGHTROPE: a tightrope shoots out 30 studs ahead and you ride across it on the unicycle, even over a gap. Anyone on the line gets bumped off
function ItemHandler.tightrope(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local a = root.Position
	local L = def.length or 30
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local ex = { char }
	for _, t in ipairs(CombatUtil.getTargets(char)) do table.insert(ex, t.model) end
	rp.FilterDescendantsInstances = ex
	local hit = workspace:Raycast(a, f * L, rp)
	if hit and hit.Instance and hit.Instance.CanCollide then L = math.max((hit.Position - a).Magnitude - 2, 2) end
	local b = a + f * L
	fxEvent:FireAllClients("ropeOn", char, a, b, L / (def.speed or 24))
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local T = L / (def.speed or 24)
		local bumped = setmetatable({}, { __mode = "k" })
		while os.clock() - t0 < T and ItemHandler.roundGen == gen and root.Parent do
			if root:FindFirstChild("SOPItemKnock") then break end
			local k = math.clamp((os.clock() - t0) / T, 0, 1)
			local goal = a:Lerp(b, k)
			local g = goal - root.Position
			ItemHandler.sopShove(root, "SOPRope", f * (def.speed or 24) + Vector3.new(g.X * 6, g.Y * 10, g.Z * 6), 0.12, Vector3.new(6e4, 6e4, 6e4))
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if not bumped[t.model] and (t.root.Position - root.Position).Magnitude < (def.bumpR or 3.5) then
					bumped[t.model] = true
					local sd = Vector3.new(-f.Z, 0, f.X)
					local off = (t.root.Position - root.Position):Dot(sd)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, (off >= 0 and sd or -sd) + f * 0.5, def.knock or 30, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
					end
				end
			end
			task.wait(0.03)
		end
		local o = root.Parent and root:FindFirstChild("SOPRope") if o then o:Destroy() end
		fxEvent:FireAllClients("ropeOff", char)
	end)
	return 1
end
-- ===== v182 batch AE2 helpers (lead #17) =====
-- Flute: MELODY LINE: for 6 s you draw a glowing line of notes on the ground where you walk. Enemies who touch it are swept back along it to where you STARTED and flung off the end
function ItemHandler.melodyLine(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	local pts = { root.Position - Vector3.new(0, 2.5, 0) }
	fxEvent:FireAllClients("melodyOn", char, dur, def.linger or 2)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local lastPt = 0
		while os.clock() - t0 < dur + (def.linger or 2) and ItemHandler.roundGen == gen do
			local now = os.clock()
			if now - t0 < dur and root.Parent and now - lastPt > 0.12 then
				local p = root.Position - Vector3.new(0, 2.5, 0)
				if (p - pts[#pts]).Magnitude > (def.step or 1.6) and #pts < (def.maxPts or 40) then
					lastPt = now
					table.insert(pts, p)
					fxEvent:FireAllClients("melodyPt", char, p, #pts)
				end
			end
			if #pts >= 2 then
				for _, t in ipairs(CombatUtil.getTargets(char)) do
					if now >= (cd[t.model] or 0) and not t.root:FindFirstChild("SOPItemKnock") then
						local tp = t.root.Position
						local best, bk, bd = nil, 0, math.huge
						for k = 1, #pts - 1 do
							local a, b = pts[k], pts[k + 1]
							local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
							local L = ab.Magnitude
							if L > 0.05 then
								local u = ab / L
								local ap = Vector3.new(tp.X - a.X, 0, tp.Z - a.Z)
								local s = math.clamp(ap:Dot(u), 0, L)
								local d = (ap - u * s).Magnitude
								if d < bd and math.abs(tp.Y - (a.Y + 2.5)) < 6 then best, bk, bd = u, k, d end
							end
						end
						if best and bd <= (def.width or 2.4) then
							if CombatUtil.isProtected(t.model) then
								cd[t.model] = now + 1
								fxEvent:FireAllClients("block", tp, t.model)
							elseif bk == 1 then
								cd[t.model] = now + 1.2
								if push(t.root, -best, def.fling or 44, def.flingLift or 0.45, knocker) then
									fxEvent:FireAllClients("melodyFling", t.model, tp)
									fxEvent:FireAllClients("hit", def.id, tp, t.model, ownerId, def.fling or 44)
								end
							else
								if knocker then KnockTag:tag(t.model, knocker) end
								t.model:SetAttribute("LastItemHit", now)
								if not cd[t.model] then stats.hits += 1 fxEvent:FireAllClients("melodyRide", t.model, tp) end
								cd[t.model] = now + 0.05
								ItemHandler.sopShove(t.root, "SOPMelody", -best * (def.ride or 32) + Vector3.new(0, 4, 0), 0.15, Vector3.new(5e4, 2e4, 5e4))
							end
						end
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("melodyOff", char)
	end)
	return 1
end
-- Microscope (placed): OUTBREAK: the first enemy near it catches a germ. Every 1.2 s they COUGH (a hop in a random direction), and anyone who gets close to them catches it too
function ItemHandler.microscopeStep(e, now)
	local p = e.def.place
	if not e.msInit then
		e.msInit = true
		e.sick = {}
		e.had = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("germOn", e.model, e.pos, p.life or 14)
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	local function infect(t, from)
		e.had[t.model] = true
		table.insert(e.sick, { t = t, untilT = now + (p.sick or 5), nextCough = now + (p.cough or 1.2) })
		if e.knocker then KnockTag:tag(t.model, e.knocker) end
		t.model:SetAttribute("LastItemHit", now)
		stats.hits += 1
		fxEvent:FireAllClients("germInfect", t.model, from, p.sick or 5)
	end
	local targets = CombatUtil.getTargets(CombatUtil.selfEx(e))
	if #e.sick == 0 and not e.started then
		for _, t in ipairs(targets) do
			if (t.root.Position - e.pos).Magnitude <= (p.reach or 8) and not CombatUtil.isProtected(t.model) then e.started = true infect(t, e.pos) break end
		end
	end
	for k = #e.sick, 1, -1 do
		local s = e.sick[k]
		local tr = s.t.root
		if not tr.Parent or now > s.untilT then
			table.remove(e.sick, k)
			fxEvent:FireAllClients("germCured", s.t.model)
		else
			if now >= s.nextCough then
				s.nextCough = now + (p.cough or 1.2)
				local ang = math.random() * math.pi * 2
				if not tr:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(s.t.model) then
					push(tr, Vector3.new(math.cos(ang), 0, math.sin(ang)), p.coughKnock or 24, p.coughLift or 0.35, e.knocker)
					fxEvent:FireAllClients("germCough", s.t.model, tr.Position)
				end
			end
			for _, o in ipairs(targets) do
				if not e.had[o.model] and o.root.Parent and (o.root.Position - tr.Position).Magnitude <= (p.spread or 5) and not CombatUtil.isProtected(o.model) then
					infect(o, tr.Position)
				end
			end
		end
	end
	if e.started and #e.sick == 0 then e.done = true end
end
-- Coconut: PALM TREE: a palm tree sprouts in front of you. For 8 s, whoever stands under it gets BONKED by falling coconuts
function ItemHandler.palmTree(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local spot = root.Position + f * (def.ahead or 5)
	local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 20)
	if not g then spot = root.Position + f * 1.5 g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 20) end
	local base = g and Vector3.new(spot.X, g.Position.Y, spot.Z) or (root.Position - Vector3.new(0, 3, 0))
	fxEvent:FireAllClients("palmOn", char, base, def.life or 8)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local se = CombatUtil.selfZone(char, def, base, t0, (def.reach or 7) + 1.5) -- v200: stand under your own palm and you get bonked too
		task.wait(def.grow or 0.6)
		while os.clock() - t0 < (def.life or 8) and ItemHandler.roundGen == gen do
			local best, bd = nil, math.huge
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(se))) do
				local d = t.root.Position - base
				local fl = Vector3.new(d.X, 0, d.Z).Magnitude
				if fl <= (def.reach or 7) and d.Y > -2 and d.Y < 10 and fl < bd then best, bd = t, fl end
			end
			if best then
				local tp = best.root.Position
				fxEvent:FireAllClients("palmDrop", base, best.model, def.fall or 0.35)
				task.delay(def.fall or 0.35, function()
					if ItemHandler.roundGen ~= gen or not best.root.Parent then return end
					if CombatUtil.isProtected(best.model) then fxEvent:FireAllClients("block", best.root.Position, best.model) return end
					local d = best.root.Position - base
					local fl = Vector3.new(d.X, 0, d.Z)
					if push(best.root, fl.Magnitude > 0.3 and fl or f, def.knock or 30, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("hit", def.id, best.root.Position, best.model, ownerId, def.knock or 30)
					end
				end)
				task.wait(def.every or 0.9)
			else
				task.wait(0.1)
			end
		end
		fxEvent:FireAllClients("palmOff", char, base)
	end)
	return 1
end
-- Waffle: SHORT STACK: a stack of waffles grows under the nearest enemy, lifting them up one waffle at a time... then it TOPPLES
function ItemHandler.shortStack(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("stackMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local foot = t.root.Position - Vector3.new(0, 3, 0)
	local n = def.waffles or 4
	local gen = ItemHandler.roundGen
	task.spawn(function()
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
			fxEvent:FireAllClients("stackGrow", t.model, foot, k, def.each or 1.6)
			local goal = foot + Vector3.new(0, 3 + k * (def.each or 1.6), 0)
			local t1 = os.clock()
			while os.clock() - t1 < (def.gap or 0.3) and t.root.Parent do
				if t.root:FindFirstChild("SOPItemKnock") then fxEvent:FireAllClients("stackTopple", t.model, foot, n) return end
				local d = goal - t.root.Position
				ItemHandler.sopShove(t.root, "SOPStack", Vector3.new(d.X * 6, d.Y * 8, d.Z * 6), 0.12, Vector3.new(4e4, 6e4, 4e4))
				task.wait(0.03)
			end
		end
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local o = t.root:FindFirstChild("SOPStack") if o then o:Destroy() end
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		fxEvent:FireAllClients("stackTopple", t.model, foot, n)
		if push(t.root, fl.Magnitude > 0.1 and fl or Vector3.new(1, 0, 0), def.knock or 40, def.lift or 0.2, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
		end
	end)
	return 1
end
-- Tetherball (placed): WIND UP: the ball swings round the pole, and every lap the rope wraps shorter and the ball goes FASTER and hits HARDER
function ItemHandler.tetherStep(e, now)
	local p = e.def.place
	if not e.tbInit then
		e.tbInit = true
		e.ang = 0
		e.lastT = now
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("tetherOn", e.model, e.pos, p.spin or 6.5, p.r0 or 9, p.r1 or 2.5, p.v0 or 18, p.v1 or 34, p.height or 3)
	end
	local dt = math.clamp(now - e.lastT, 0, 0.1)
	e.lastT = now
	local k = math.clamp((now - e.t0) / (p.spin or 6.5), 0, 1)
	if k >= 1 then e.done = true return end
	local r = (p.r0 or 9) + ((p.r1 or 2.5) - (p.r0 or 9)) * k
	local v = (p.v0 or 18) + ((p.v1 or 34) - (p.v0 or 18)) * k
	e.ang += v / r * dt
	local c, s = math.cos(e.ang), math.sin(e.ang)
	local ball = e.pos + Vector3.new(c * r, p.height or 3, s * r)
	local tang = Vector3.new(-s, 0, c)
	local kn = (p.knock0 or 28) + ((p.knock1 or 46) - (p.knock0 or 28)) * k
	for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = t.root.Position - ball
		if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.hitR or 2.6) and math.abs(d.Y) < 4.5 and now >= (e.cd[t.model] or 0) then
			e.cd[t.model] = now + 0.8
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, tang + Vector3.new(c, 0, s) * 0.4, kn, p.lift or 0.35, e.knocker) then
				fxEvent:FireAllClients("tetherHit", t.model, t.root.Position)
				fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, kn)
			end
		end
	end
end
-- ===== v181 batch AE1 helpers (lead #17) =====
-- Piano (placed): GLISSANDO: 8 big keys light up down the lane in front of it, one after another; anyone standing on the lit key surfs the wave to the end
function ItemHandler.pianoStep(e, now)
	local p = e.def.place
	if not e.pnInit then
		e.pnInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.dir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.keyLen = (p.length or 22) / (p.keys or 8)
		e.lastKey = 0
		e.cd = setmetatable({}, { __mode = "k" })
		fxEvent:FireAllClients("pianoOn", e.model, e.pos, e.dir, p.length or 22, p.width or 4, p.keys or 8)
	end
	local t = now - e.t0 - (p.armTime or 0.5)
	if t < 0 then return end
	local per = (p.sweep or 1.2) + (p.rest or 0.9)
	local n = math.floor(t / per)
	if n >= (p.sweeps or 3) then e.done = true return end
	local within = t - n * per
	if within > (p.sweep or 1.2) then return end
	local key = math.clamp(math.floor(within / (p.sweep or 1.2) * (p.keys or 8)) + 1, 1, p.keys or 8)
	local id = n * 100 + key
	if id ~= e.lastKey then
		e.lastKey = id
		fxEvent:FireAllClients("pianoKey", e.model, e.pos, e.dir, key, e.keyLen)
	end
	local lo, hi = (key - 1) * e.keyLen, key * e.keyLen + 1.5
	for _, tg in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
		local d = tg.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(e.dir)
		if along >= lo and along <= hi and (fl - e.dir * along).Magnitude <= (p.width or 4) and math.abs(d.Y) < 7 and now >= (e.cd[tg.model] or 0) then
			if CombatUtil.isProtected(tg.model) then
				e.cd[tg.model] = now + 1
				fxEvent:FireAllClients("block", tg.root.Position, tg.model)
			elseif not tg.root:FindFirstChild("SOPItemKnock") then
				e.cd[tg.model] = now + 0.1
				if e.knocker then KnockTag:tag(tg.model, e.knocker) end
				tg.model:SetAttribute("LastItemHit", now)
				if not e.rode then e.rode = setmetatable({}, { __mode = "k" }) end
				if not e.rode[tg.model] then e.rode[tg.model] = true stats.hits += 1 fxEvent:FireAllClients("pianoRide", tg.model, tg.root.Position) end
				ItemHandler.sopShove(tg.root, "SOPPianoRide", e.dir * (p.ride or 30) + Vector3.new(0, p.rideUp or 9, 0), 0.18, Vector3.new(5e4, 3e4, 5e4))
			end
		end
	end
end
-- Taco: TOO SPICY: the nearest enemy takes a bite. 1.5 s later they breathe FIRE the way they face (blasting whoever is in front of them) and the recoil throws them backward
function ItemHandler.tooSpicy(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("tacoMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("tacoBite", char, root.Position, t.model, def.flight or 0.35, def.fuse or 1.5)
	local gen = ItemHandler.roundGen
	task.delay((def.flight or 0.35) + (def.fuse or 1.5), function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		local lk = t.root.CFrame.LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		local c = t.root.Position
		fxEvent:FireAllClients("tacoFire", t.model, c, f, def.cone or 12)
		stats.hits += 1
		for _, o in ipairs(CombatUtil.getTargets(char)) do
			if o.model ~= t.model then
				local d = o.root.Position - c
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.cone or 12) and fl.Magnitude > 0.1 and fl.Unit:Dot(f) > 0.55 and math.abs(d.Y) < 7 then
					if CombatUtil.isProtected(o.model) then
						fxEvent:FireAllClients("block", o.root.Position, o.model)
					elseif push(o.root, fl, def.fireKnock or 36, def.fireLift or 0.35, knocker) then
						fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.fireKnock or 36)
					end
				end
			end
		end
		if push(t.root, -f, def.recoil or 42, def.recoilLift or 0.35, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.recoil or 42)
		end
	end)
	return 1
end
-- Sushi: FILLET: dash straight ahead; everyone you slice through is split off to the LEFT or RIGHT, whichever side they were on
function ItemHandler.sushiFillet(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-f.Z, 0, f.X)
	local a = root.Position
	local dist = 0
	for s = 2, def.dash or 12, 2 do
		if ItemHandler.groundClear(a + f * s + Vector3.new(0, 4, 0), 20) then dist = s else break end
	end
	local b = a + f * dist
	local hits = 0
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - a
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(f)
		local off = fl:Dot(side)
		if along > -1 and along <= dist + 2 and math.abs(off) <= (def.width or 3.2) and math.abs(d.Y) < 6 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				local dir = (off >= 0 and side or -side) + f * 0.25
				if push(t.root, dir, def.knock or 40, def.lift or 0.3, knocker) then
					hits += 1
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 40)
				end
			end
		end
	end
	if dist > 0 then
		root.CFrame = CFrame.lookAt(b, b + f)
		root.AssemblyLinearVelocity = f * 20
	end
	fxEvent:FireAllClients("filletDash", char, a, b, hits)
	return 1
end
-- Pretzel: TIED IN A KNOT: the 2 nearest enemies are tied together for 6 s. Knock one away and the other is dragged after them
function ItemHandler.pretzelKnot(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 24) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(x, y) return x.d < y.d end)
	if #list == 0 then fxEvent:FireAllClients("knotMiss", char, root.Position) return 0 end
	local A = list[1].t
	local B = list[2] and list[2].t
	local post = not B and (A.root.Position + Vector3.new(0, -2.5, 0)) or nil
	for _, t in ipairs({ A, B }) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	fxEvent:FireAllClients("knotOn", char, A.model, B and B.model or nil, post, def.duration or 6)
	local gen = ItemHandler.roundGen
	local L = def.rope or 7
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 6) and ItemHandler.roundGen == gen and A.root.Parent and (post or B.root.Parent) do
			local pa = A.root.Position
			local pb = post or B.root.Position
			local d = pb - pa
			local dist = d.Magnitude
			if dist > L and dist > 0.1 then
				local u = d / dist
				local pull = math.min((dist - L) * (def.pull or 12), def.maxPull or 70)
				local aK, bK = A.root:FindFirstChild("SOPItemKnock"), not post and B.root:FindFirstChild("SOPItemKnock")
				if not aK then ItemHandler.sopShove(A.root, "SOPKnot", u * pull + Vector3.new(0, 4, 0), 0.12, Vector3.new(6e4, 2e4, 6e4)) end
				if not post and not bK then ItemHandler.sopShove(B.root, "SOPKnot", -u * pull + Vector3.new(0, 4, 0), 0.12, Vector3.new(6e4, 2e4, 6e4)) end
				if (aK or bK) and not post then fxEvent:FireAllClients("knotTug", aK and B.model or A.model) end
			end
			task.wait(0.05)
		end
		for _, t in ipairs({ A, B }) do local o = t and t.root.Parent and t.root:FindFirstChild("SOPKnot") if o then o:Destroy() end end
		fxEvent:FireAllClients("knotOff", char, A.model, B and B.model or nil)
	end)
	return 1
end
-- Bellows: RASPBERRY: pump the nearest enemy full of air (they puff up and float), then let go: they ZIP around like a let-go balloon
function ItemHandler.bellowsRaspberry(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("bellowsMiss", char, root.Position) return 0 end
	if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return 1 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	fxEvent:FireAllClients("bellowsPump", char, t.model, def.pump or 1.6, def.zip or 1.6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.pump or 1.6) and ItemHandler.roundGen == gen and t.root.Parent do
			if not t.root:FindFirstChild("SOPItemKnock") then
				local v = t.root.AssemblyLinearVelocity
				ItemHandler.sopShove(t.root, "SOPZip", Vector3.new(v.X * 0.3, def.floatUp or 3, v.Z * 0.3), 0.15, Vector3.new(3e4, 3e4, 3e4))
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		fxEvent:FireAllClients("bellowsZip", t.model, t.root.Position)
		local z0 = os.clock()
		local dir = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)
		local nextTurn = 0
		while os.clock() - z0 < (def.zip or 1.6) and ItemHandler.roundGen == gen and t.root.Parent do
			if os.clock() >= nextTurn then
				nextTurn = os.clock() + (def.turn or 0.25)
				local ang = math.random() * math.pi * 2
				dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			end
			if not t.root:FindFirstChild("SOPItemKnock") then
				ItemHandler.sopShove(t.root, "SOPZip", dir * (def.speed or 42) + Vector3.new(0, def.zipUp or 6, 0), 0.12, Vector3.new(6e4, 3e4, 6e4))
			end
			task.wait(0.05)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPZip") if o then o:Destroy() end
		fxEvent:FireAllClients("bellowsDone", t.model)
	end)
	return 1
end
-- ===== v179 batch AD2 helpers (lead #16) =====
-- Snorkel: HOLD YOUR BREATH: for 5 s the enemies near you must not jump. Anyone who does is DUNKED
function ItemHandler.holdBreath(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 5, def.radius or 14
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
		end
	end
	local models = {}
	for k, t in ipairs(list) do models[k] = t.model end
	fxEvent:FireAllClients("breathOn", char, models, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local done = setmetatable({}, { __mode = "k" })
		task.wait(def.grace or 0.4)
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(list) do
				if not done[t.model] and t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") and t.root.AssemblyLinearVelocity.Y > (def.jumpV or 10) then
					done[t.model] = true
					local d = t.root.Position - root.Position
					local f = Vector3.new(d.X, 0, d.Z)
					fxEvent:FireAllClients("breathDunk", t.model, t.root.Position)
					t.root.AssemblyLinearVelocity = Vector3.new(t.root.AssemblyLinearVelocity.X, -30, t.root.AssemblyLinearVelocity.Z)
					if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 32, def.lift or 0.1, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 32)
					end
				end
			end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("breathOff", char)
	end)
	return 1
end
-- Hammock (placed): LULLABY: the first enemies to wander close are scooped in, rocked helpless, then FLIPPED out
function ItemHandler.hammockStep(e, now)
	local p = e.def.place
	if not e.hmInit then
		e.hmInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.fdir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.side = Vector3.new(-e.fdir.Z, 0, e.fdir.X)
		e.sleepers = {}
		e.count = 0
	end
	if now - e.t0 < (p.armTime or 0.5) then return end
	if e.count < (p.max or 2) and #e.sleepers == 0 then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.pos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 4) and d.Y > -1 and d.Y < 7 and not CombatUtil.isProtected(t.model) and not t.root:FindFirstChild("SOPItemKnock") then
				e.count += 1
				table.insert(e.sleepers, { t = t, t0 = now })
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("hammockIn", e.model, t.model, e.pos, p.rock or 2)
				break
			end
		end
	end
	for k = #e.sleepers, 1, -1 do
		local s = e.sleepers[k]
		local tr = s.t.root
		if not tr.Parent then
			table.remove(e.sleepers, k)
		elseif now - s.t0 < (p.rock or 2) then
			local sw = math.sin((now - s.t0) * 6) * (p.swing or 1.6)
			local goal = e.pos + Vector3.new(0, p.bed or 2.2, 0) + e.fdir * sw
			local d = goal - tr.Position
			ItemHandler.sopShove(tr, "SOPHammock", d * 8, 0.12, Vector3.new(1e5, 1e5, 1e5))
		else
			table.remove(e.sleepers, k)
			local o = tr:FindFirstChild("SOPHammock") if o then o:Destroy() end
			fxEvent:FireAllClients("hammockFlip", e.model, s.t.model, tr.Position)
			if push(tr, e.fdir, p.knock or 50, p.lift or 1.0, e.knocker) then
				fxEvent:FireAllClients("hit", e.def.id, tr.Position, s.t.model, e.ownerId, p.knock or 50)
			end
		end
	end
	if e.count >= (p.max or 2) and #e.sleepers == 0 then e.done = true end
end
-- Joystick: MIRROR MODE: every enemy near you is flipped to the opposite side of you, same distance away
function ItemHandler.mirrorMode(char, root, def, knocker, ownerId)
	local c = root.Position
	local moved = {}
	for _, t in ipairs(CombatUtil.inRadius(c, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			local p0 = t.root.Position
			local m = Vector3.new(2 * c.X - p0.X, p0.Y, 2 * c.Z - p0.Z)
			local g = ItemHandler.groundClear(m + Vector3.new(0, 6, 0), 20)
			local dest = g and Vector3.new(m.X, g.Position.Y + 3, m.Z) or Vector3.new(m.X, p0.Y, m.Z)
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			local lk = t.root.CFrame.LookVector
			t.root.CFrame = CFrame.lookAt(dest, dest - Vector3.new(lk.X, 0, lk.Z + 1e-3))
			t.root.AssemblyLinearVelocity = Vector3.new(-t.root.AssemblyLinearVelocity.X, t.root.AssemblyLinearVelocity.Y, -t.root.AssemblyLinearVelocity.Z)
			table.insert(moved, { m = t.model, a = p0, b = dest })
		end
	end
	fxEvent:FireAllClients("mirrorOn", char, c, def.radius or 16, moved)
	return 1
end
-- Acorn: NUTS!: it bonks the nearest enemy, and a squirrel chases them for 4 s, nipping at their heels so they keep hopping forward
function ItemHandler.acornNuts(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("nutsMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("nutsToss", char, root.Position, t.model, def.flight or 0.35, def.duration or 4)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.35, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local d = t.root.Position - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if CombatUtil.isProtected(t.model) then fxEvent:FireAllClients("block", t.root.Position, t.model) return end
		if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 18, def.lift or 0.3, knocker) then
			fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 18)
		end
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 4) and ItemHandler.roundGen == gen and t.root.Parent do
			task.wait(def.every or 0.7)
			if not t.root.Parent or ItemHandler.roundGen ~= gen then return end
			if not t.root:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(t.model) then
				local lk = t.root.CFrame.LookVector
				local fw = Vector3.new(lk.X, 0, lk.Z)
				fw = fw.Magnitude > 0.1 and fw.Unit or Vector3.new(0, 0, -1)
				if knocker then KnockTag:tag(t.model, knocker) end
				ItemHandler.sopShove(t.root, "SOPNip", fw * (def.hop or 20) + Vector3.new(0, def.hopUp or 18, 0), 0.18, Vector3.new(4e4, 4e4, 4e4))
				fxEvent:FireAllClients("nutsNip", t.model, t.root.Position)
			end
		end
	end)
	return 1
end
-- Burger: STACK ATTACK: the 6 layers fly at the nearest enemy one after another; if all land, the top bun is a SLAM
function ItemHandler.stackAttack(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 24)
	if not t then fxEvent:FireAllClients("burgerMiss", char, root.Position) return 0 end
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local landed = 0
		local n = def.layers or 6
		for k = 1, n do
			if ItemHandler.roundGen ~= gen or not root.Parent or not t.root.Parent then return end
			fxEvent:FireAllClients("burgerLayer", char, root.Position, t.model, k)
			task.wait(def.gap or 0.15)
			if not t.root.Parent then return end
			local d = t.root.Position - root.Position
			local f = Vector3.new(d.X, 0, d.Z)
			if f.Magnitude <= (def.sight or 24) + 6 then
				local slam = (k == n and landed == n - 1)
				local kn = slam and (def.slam or 40) or (def.knock or 9)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, slam and (def.lift or 0.6) or 0.15, knocker) then
					landed += 1
					fxEvent:FireAllClients("burgerHit", t.model, t.root.Position, k, slam)
					if slam then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
				end
			end
		end
	end)
	return 1
end
-- ===== v178 batch AD1 helpers (lead #16) =====
-- Raygun: POLARITY: zap the 2 nearest enemies + and -: they zoom into each other and CLONK
function ItemHandler.polarityRay(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd <= (def.sight or 26) and not CombatUtil.isProtected(t.model) then table.insert(list, { t = t, d = dd }) end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	if #list == 0 then fxEvent:FireAllClients("rayMiss", char, root.Position) return 0 end
	local A = list[1].t
	local B = list[2] and list[2].t
	for _, t in ipairs({ A, B }) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	fxEvent:FireAllClients("polarityOn", char, A.model, B and B.model or char)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.maxTime or 1.6) and ItemHandler.roundGen == gen do
			if not A.root.Parent then return end
			local other = B and B.root or root
			if not other.Parent then return end
			local d = Vector3.new(other.Position.X - A.root.Position.X, 0, other.Position.Z - A.root.Position.Z)
			if d.Magnitude <= (def.clonk or 3.5) then break end
			ItemHandler.sopShove(A.root, "SOPPolar", d.Unit * (def.pull or 40), 0.12)
			if B then ItemHandler.sopShove(B.root, "SOPPolar", -d.Unit * (def.pull or 40), 0.12) end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not A.root.Parent then return end
		local o = A.root:FindFirstChild("SOPPolar") if o then o:Destroy() end
		local mid = B and B.root.Parent and (A.root.Position + B.root.Position) / 2 or A.root.Position
		fxEvent:FireAllClients("polarityClonk", mid)
		local d = (B and B.root.Parent) and (B.root.Position - A.root.Position) or (root.Position - A.root.Position)
		local f = Vector3.new(d.X, 0, d.Z)
		local side = f.Magnitude > 0.1 and Vector3.new(-f.Z, 0, f.X).Unit or Vector3.new(1, 0, 0)
		if B and B.root.Parent then
			local ob = B.root:FindFirstChild("SOPPolar") if ob then ob:Destroy() end
			for k, t in ipairs({ A, B }) do
				local dir = k == 1 and side or -side
				if push(t.root, dir, def.knock or 46, def.lift or 0.5, knocker) then
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 46)
				end
			end
		else
			if push(A.root, f.Magnitude > 0.1 and -f or side, def.soloKnock or 34, def.lift or 0.5, knocker) then
				fxEvent:FireAllClients("hit", def.id, A.root.Position, A.model, ownerId, def.soloKnock or 34)
			end
		end
	end)
	return 1
end
-- Nunchucks: FLURRY: a 1.6 s whirl of tiny hits on everyone close, then a big finisher
function ItemHandler.nunchuckFlurry(char, root, def, knocker, ownerId)
	fxEvent:FireAllClients("flurryOn", char, (def.hits or 8) * (def.every or 0.2))
	local gen = ItemHandler.roundGen
	task.spawn(function()
		for k = 1, def.hits or 8 do
			task.wait(def.every or 0.2)
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			local last = k == (def.hits or 8)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 5)) do
				local d = t.root.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					local kn = last and (def.finisher or 44) or (def.tap or 6)
					if push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, last and (def.lift or 0.5) or 0.05, knocker) then
						fxEvent:FireAllClients("flurryHit", char, t.model, t.root.Position, last)
						if last then fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn) end
					end
				end
			end
		end
	end)
	return 1
end
-- Violin: CRESCENDO: a 4 s song that swells; the longer an enemy listened, the harder the final note blasts them
function ItemHandler.violinCrescendo(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 4, def.radius or 14
	fxEvent:FireAllClients("crescOn", char, dur, R)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local heard = setmetatable({}, { __mode = "k" })
		local roots = setmetatable({}, { __mode = "k" })
		local t0 = os.clock()
		local last = t0
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			task.wait(0.1)
			local now = os.clock()
			local dt = now - last
			last = now
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
				heard[t.model] = (heard[t.model] or 0) + dt
				roots[t.model] = t.root
			end
		end
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		fxEvent:FireAllClients("crescFinale", char, root.Position, R)
		for model, secs in pairs(heard) do
			local tr = roots[model]
			if tr and tr.Parent and (tr.Position - root.Position).Magnitude <= R + 4 then
				local d = tr.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				local kn = (def.base or 20) + (def.grow or 44) * math.clamp(secs / dur, 0, 1)
				if knocker then KnockTag:tag(model, knocker) end
				if CombatUtil.isProtected(model) then
					fxEvent:FireAllClients("block", tr.Position, model)
				elseif push(tr, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), kn, def.lift or 0.6, knocker) then
					fxEvent:FireAllClients("hit", def.id, tr.Position, model, ownerId, kn)
				end
			end
		end
	end)
	return 1
end
-- Compass: OFF COURSE: for 6 s every hit on the enemies near you is turned 90 degrees, left or right
function ItemHandler.compassOff(char, root, def, knocker, ownerId)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			n += 1
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			t.model:SetAttribute("SOPOffCourseUntil", os.clock() + (def.duration or 6))
			fxEvent:FireAllClients("compassMark", t.model, def.duration or 6)
		end
	end
	fxEvent:FireAllClients("compassOn", char, root.Position, def.radius or 16, n)
	return 1
end
-- Pineapple: CONGA: up to 4 enemies near you join a conga line behind you and follow your exact path for 4 s
function ItemHandler.pineConga(char, root, def, knocker, ownerId)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 14)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, { t = t, d = (t.root.Position - root.Position).Magnitude })
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	local line = {}
	for k = 1, math.min(#list, def.max or 4) do
		local t = list[k].t
		line[k] = t
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
	end
	if #line == 0 then fxEvent:FireAllClients("congaMiss", char, root.Position) return 0 end
	local models = {}
	for k, t in ipairs(line) do models[k] = t.model end
	fxEvent:FireAllClients("congaOn", char, models, def.duration or 4)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local trail = {}
		local lk = root.CFrame.LookVector
		local back = -Vector3.new(lk.X, 0, lk.Z)
		back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
		-- seed the trail straight out behind you, so the line forms at once
		for k = 40, 1, -1 do table.insert(trail, root.Position + back * (k * 0.5)) end
		local t0 = os.clock()
		while os.clock() - t0 < (def.duration or 4) and root.Parent and ItemHandler.roundGen == gen do
			local lastP = trail[#trail]
			if (root.Position - lastP).Magnitude >= 0.5 then table.insert(trail, root.Position) end
			if #trail > 200 then table.remove(trail, 1) end
			for k, t in ipairs(line) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					-- each dancer follows the trail point (k * spacing) studs behind the one in front
					local idx = math.max(1, #trail - math.floor(k * (def.spacing or 3) / 0.5))
					local goal = trail[idx]
					local d = Vector3.new(goal.X - t.root.Position.X, 0, goal.Z - t.root.Position.Z)
					local v = d * 6
					if v.Magnitude > (def.maxSpeed or 34) then v = v.Unit * (def.maxSpeed or 34) end
					ItemHandler.sopShove(t.root, "SOPConga", d.Magnitude > 0.3 and v or Vector3.zero, 0.15)
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(line) do local o = t.root.Parent and t.root:FindFirstChild("SOPConga") if o then o:Destroy() end end
		fxEvent:FireAllClients("congaOff", char)
	end)
	return 1
end
-- ===== v176 batch AC2 helpers (lead #16) =====
-- Crown: CROWNED: the crown lands on the nearest enemy. For 5 s every OTHER enemy is drawn to their new king like loyal subjects; then the crown POPS
function ItemHandler.crownKing(char, root, def, knocker, ownerId)
	local king = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not king then fxEvent:FireAllClients("crownMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(king.model, knocker) end
	king.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 5
	fxEvent:FireAllClients("crownOn", char, king.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and king.root.Parent and ItemHandler.roundGen == gen do
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				if t.model ~= king.model and not t.root:FindFirstChild("SOPItemKnock") and not CombatUtil.isProtected(t.model) then
					local d = Vector3.new(king.root.Position.X - t.root.Position.X, 0, king.root.Position.Z - t.root.Position.Z)
					if d.Magnitude <= (def.court or 30) and d.Magnitude > (def.close or 3.2) then
						if knocker then KnockTag:tag(t.model, knocker) end
						ItemHandler.sopShove(t.root, "SOPCourt", d.Unit * (def.pull or 12), 0.15)
					end
				end
			end
			task.wait(0.05)
		end
		if ItemHandler.roundGen ~= gen or not king.root.Parent then return end
		local c = king.root.Position
		fxEvent:FireAllClients("crownPop", king.model, c, def.popR or 7)
		for _, t in ipairs(CombatUtil.inRadius(c, char, def.popR or 7)) do
			local d = t.root.Position - c
			local f = Vector3.new(d.X, 0, d.Z)
			if t.model == king.model then f = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) end
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.popKnock or 40, def.popLift or 0.6, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.popKnock or 40)
			end
		end
	end)
	return 1
end
-- Dreamcatcher (placed): DREAM CATCHER: for 12 s it catches every enemy shot that flies near it, and a moment later fires each one at the nearest enemy, as yours
function ItemHandler.dreamStep(e, now)
	local p = e.def.place
	if not e.dcInit then
		e.dcInit = true
		e.queue = {}
		fxEvent:FireAllClients("dreamOn", e.model, e.pos, p.catchR or 10, p.life or 12)
	end
	local act = ItemHandler._active
	local hub = e.pos + Vector3.new(0, p.hover or 3.8, 0)
	if act then
		local caught = {}
		for id, pr in pairs(act) do
			if pr.shooter ~= e.owner and pr.prev and pr.def and pr.def.proj and (pr.prev - hub).Magnitude <= (p.catchR or 10) then
				table.insert(caught, { id = id, pr = pr })
			end
		end
		for _, c in ipairs(caught) do
			act[c.id] = nil
			fxEvent:FireAllClients("projEnd", c.id, c.pr.prev, Vector3.new(0, 1, 0), "reflect", e.model)
			fxEvent:FireAllClients("dreamCatch", e.model, c.pr.prev, hub)
			table.insert(e.queue, { def = c.pr.def, at = now + (p.delay or 0.8) })
		end
	end
	for k = #e.queue, 1, -1 do
		local q = e.queue[k]
		if now >= q.at then
			table.remove(e.queue, k)
			local best, bd = nil, p.sight or 60
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				local dd = (t.root.Position - hub).Magnitude
				if dd < bd then best, bd = t, dd end
			end
			if best and ItemHandler._launch then
				local dir = best.root.Position - hub
				fxEvent:FireAllClients("dreamFire", e.model, hub)
				pcall(ItemHandler._launch, q.def, e.owner, e.knocker, e.ownerId, hub + dir.Unit * 1.5, (dir.Unit + Vector3.new(0, 0.05, 0)).Unit, 1, 0)
			end
		end
	end
end
-- Pinecone: PINE BURST: tossed at the nearest enemy; it bonks them, then bursts into 3 seeds that pelt the 3 enemies closest to them
function ItemHandler.pineBurst(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 26)
	if not t then fxEvent:FireAllClients("pineMiss", char, root.Position) return 0 end
	fxEvent:FireAllClients("pineToss", char, root.Position, t.model, def.flight or 0.4)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.4, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent then return end
		local c = t.root.Position
		local d = c - root.Position
		local f = Vector3.new(d.X, 0, d.Z)
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", c, t.model)
		elseif push(t.root, f.Magnitude > 0.1 and f or Vector3.new(1, 0, 0), def.knock or 30, def.lift or 0.4, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.knock or 30)
		end
		local others = {}
		for _, o in ipairs(CombatUtil.getTargets(char)) do
			local dd = (o.root.Position - c).Magnitude
			if o.model ~= t.model and dd <= (def.burstR or 14) then table.insert(others, { o = o, d = dd }) end
		end
		table.sort(others, function(a, b) return a.d < b.d end)
		fxEvent:FireAllClients("pineBurst", t.model, c, math.min(#others, def.seeds or 3))
		for k = 1, math.min(#others, def.seeds or 3) do
			local o = others[k].o
			fxEvent:FireAllClients("pineSeed", c, o.model)
			task.delay(0.2, function()
				if ItemHandler.roundGen ~= gen or not o.root.Parent then return end
				local dd = o.root.Position - c
				local ff = Vector3.new(dd.X, 0, dd.Z)
				if CombatUtil.isProtected(o.model) then
					fxEvent:FireAllClients("block", o.root.Position, o.model)
				elseif push(o.root, ff.Magnitude > 0.1 and ff or Vector3.new(1, 0, 0), def.seedKnock or 24, def.seedLift or 0.3, knocker) then
					fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.seedKnock or 24)
				end
			end)
		end
	end)
	return 1
end
-- Shuriken: NINJA STEP: the star hits the enemy in front of you, you POOF to right behind them, and your next hit within 2.5 s is a BACKSTAB (x1.8)
function ItemHandler.ninjaStep(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local best, bs = nil, -1
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - root.Position
		local fl = Vector3.new(d.X, 0, d.Z)
		local dist = fl.Magnitude
		if dist <= (def.range or 30) and dist > 0.5 and math.abs(d.Y) < 12 then
			local dot = fl.Unit:Dot(f)
			if dot >= (def.cone or 0.5) then
				local score = dot * 2 - dist / (def.range or 30)
				if score > bs then best, bs = t, score end
			end
		end
	end
	if not best then fxEvent:FireAllClients("starMiss", char, root.Position, f) return 0 end
	local t = best
	fxEvent:FireAllClients("starThrow", char, root.Position, t.model, def.flight or 0.25)
	local gen = ItemHandler.roundGen
	task.delay(def.flight or 0.25, function()
		if ItemHandler.roundGen ~= gen or not t.root.Parent or not root.Parent then return end
		local c = t.root.Position
		local d = Vector3.new(c.X - root.Position.X, 0, c.Z - root.Position.Z)
		local u = d.Magnitude > 0.1 and d.Unit or f
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", c, t.model)
			return
		end
		if push(t.root, u, def.knock or 20, def.lift or 0.2, knocker) then
			fxEvent:FireAllClients("hit", def.id, c, t.model, ownerId, def.knock or 20)
		end
		-- poof: land right behind where they were (on the far side, so your backstab sends them on the way they were going)
		local spot = c + u * (def.behind or 3)
		local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12)
		if not g then spot = c - u * (def.behind or 3) g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12) end
		if g then
			fxEvent:FireAllClients("ninjaPoof", char, root.Position, spot)
			root.CFrame = CFrame.lookAt(Vector3.new(spot.X, g.Position.Y + 3, spot.Z), Vector3.new(c.X, g.Position.Y + 3, c.Z))
			root.AssemblyLinearVelocity = Vector3.zero
		end
		char:SetAttribute("SOPBackstabUntil", os.clock() + (def.window or 2.5))
		char:SetAttribute("SOPBackstabMult", def.mult or 1.8)
	end)
	return 1
end
-- Easel (placed): PAINT BY NUMBERS: the 3 enemies nearest the easel get 1, 2, 3 painted over their heads. Hit them IN ORDER: x1.5, x2, x2.5
ItemHandler.numbersOf = setmetatable({}, { __mode = "k" })
function ItemHandler.numbersHit(kc, model, troot)
	local st = ItemHandler.numbersOf[kc]
	if not st then return 1 end
	local want = st.list[st.next]
	if want and want == model then
		local m = st.mult[st.next] or 1
		fxEvent:FireAllClients("numbersHit", kc, model, troot.Position, st.next)
		st.next += 1
		if st.next > #st.list then
			fxEvent:FireAllClients("numbersDone", kc, troot.Position)
			ItemHandler.numbersOf[kc] = nil
			kc:SetAttribute("SOPNumbersUntil", nil)
		end
		return m
	end
	return 1
end
function ItemHandler.easelStep(e, now)
	local p = e.def.place
	if not e.esInit then
		if now - e.t0 < (p.armTime or 0.5) then return end
		e.esInit = true
		local cands = {}
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local dd = (t.root.Position - e.pos).Magnitude
			if dd <= (p.sight or 40) then table.insert(cands, { t = t, d = dd }) end
		end
		table.sort(cands, function(a, b) return a.d < b.d end)
		local list = {}
		for k = 1, math.min(#cands, p.count or 3) do list[k] = cands[k].t.model end
		if #list == 0 then e.done = true fxEvent:FireAllClients("easelMiss", e.model, e.pos) return end
		ItemHandler.numbersOf[e.owner] = { list = list, next = 1, mult = p.mults or { 1.5, 2, 2.5 } }
		e.owner:SetAttribute("SOPNumbersUntil", now + (p.life or 10))
		fxEvent:FireAllClients("numbersOn", e.model, e.owner, list, p.life or 10)
	end
	if not ItemHandler.numbersOf[e.owner] then e.done = true end
end
-- ===== v175 batch AC1 helpers (lead #16) =====
-- small shared mover: a horizontal BodyVelocity that lives for `life` seconds
function ItemHandler.sopShove(troot, name, vel, life, force)
	local o = troot:FindFirstChild(name) if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = name
	bv.MaxForce = force or Vector3.new(4e4, 0, 4e4)
	bv.P = 4000
	bv.Velocity = vel
	bv.Parent = troot
	if life then Debris:AddItem(bv, life) end
	return bv
end
-- Didgeridoo: RUMBLE: a deep drone; for 4 s the ground under everyone near you vibrates and keeps shoving them a little in random directions
function ItemHandler.didgeRumble(char, root, def, knocker, ownerId)
	local dur, R = def.duration or 4, def.radius or 14
	fxEvent:FireAllClients("rumbleOn", char, dur, R)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			task.wait(def.every or 0.6)
			if not root.Parent or ItemHandler.roundGen ~= gen then return end
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, R)) do
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif not t.root:FindFirstChild("SOPItemKnock") then
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					local a = math.random() * math.pi * 2
					ItemHandler.sopShove(t.root, "SOPRumble", Vector3.new(math.cos(a), 0, math.sin(a)) * (def.shove or 24), def.shoveTime or 0.18)
					fxEvent:FireAllClients("rumbleShake", t.model, t.root.Position)
				end
			end
		end
	end)
	return 1
end
-- Trophy: FETCH: the trophy flies out and lands; for 2.5 s every enemy near you can't help RUNNING to grab it. Throw it past the edge
function ItemHandler.trophyFetch(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local spot = root.Position + f * (def.range or 22)
	local g = ItemHandler.groundClear(spot + Vector3.new(0, 4, 0), 12)
	spot = Vector3.new(spot.X, g and (g.Position.Y + 0.2) or (root.Position.Y - 3), spot.Z)
	local dur = def.duration or 2.5
	fxEvent:FireAllClients("fetchOn", char, root.Position, spot, dur)
	local gen = ItemHandler.roundGen
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.sight or 26)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			if knocker then KnockTag:tag(t.model, knocker) end
			t.model:SetAttribute("LastItemHit", os.clock())
			stats.hits += 1
			table.insert(list, t)
			fxEvent:FireAllClients("fetchRun", t.model, spot)
		end
	end
	task.spawn(function()
		task.wait(def.delay or 0.35)
		local t0 = os.clock()
		while os.clock() - t0 < dur and ItemHandler.roundGen == gen do
			for _, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local d = Vector3.new(spot.X - t.root.Position.X, 0, spot.Z - t.root.Position.Z)
					if d.Magnitude > 1.5 then
						ItemHandler.sopShove(t.root, "SOPFetch", d.Unit * (def.speed or 18), 0.15)
					end
				end
			end
			task.wait(0.05)
		end
	end)
	return 1
end
-- Scooter: MOMENTUM: ride for 7 s, speeding up the whole time (1x -> 2x). Ram someone: the faster you're going, the farther they fly
function ItemHandler.scooterOn(char, root, def, knocker, ownerId)
	local dur = def.duration or 7
	local hum = char:FindFirstChildOfClass("Humanoid")
	char:SetAttribute("SOPScootUntil", os.clock() + dur)
	fxEvent:FireAllClients("scootOn", char, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		local cd = setmetatable({}, { __mode = "k" })
		local lastMod = -1
		while os.clock() - t0 < dur and root.Parent and ItemHandler.roundGen == gen do
			local k = math.clamp((os.clock() - t0) / dur, 0, 1)
			local mult = 1 + k * ((def.maxMult or 2) - 1)
			if hum and os.clock() - lastMod >= 0.5 then
				lastMod = os.clock()
				CombatUtil.setMod(hum, "item_scooter", { mult = mult }, math.max(0.1, dur - (os.clock() - t0)))
				char:SetAttribute("SOPScootMult", mult)
			end
			local v = root.AssemblyLinearVelocity
			local fv = Vector3.new(v.X, 0, v.Z)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude <= (def.ramR or 3) and math.abs(d.Y) < 4 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + 0.8
					local dir = fv.Magnitude > 2 and fv.Unit or (fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0))
					local kn = (def.knock or 16) * mult * mult
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, dir, kn, def.lift or 0.4, knocker) then
						fxEvent:FireAllClients("scootRam", char, t.model, t.root.Position, mult)
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, kn)
					end
				end
			end
			task.wait(0.05)
		end
		char:SetAttribute("SOPScootUntil", nil)
		char:SetAttribute("SOPScootMult", nil)
		if hum then pcall(CombatUtil.clearMod, hum, "item_scooter") end
		fxEvent:FireAllClients("scootOff", char)
	end)
	return 1
end
-- Abacus: LINE 'EM UP: every enemy near you slides into a neat single-file row in front of you, like beads on a wire, and is stuck there a moment
function ItemHandler.abacusLine(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local list = {}
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 16)) do
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		else
			table.insert(list, t)
		end
	end
	table.sort(list, function(a, b) return (a.root.Position - root.Position).Magnitude < (b.root.Position - root.Position).Magnitude end)
	local slots = {}
	for k, t in ipairs(list) do
		if knocker then KnockTag:tag(t.model, knocker) end
		t.model:SetAttribute("LastItemHit", os.clock())
		stats.hits += 1
		slots[k] = root.Position + f * ((def.first or 4.5) + (k - 1) * (def.gap or 2.8))
	end
	fxEvent:FireAllClients("abacusOn", char, root.Position, f, #list)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < (def.slide or 0.5) + (def.hold or 1.2) and ItemHandler.roundGen == gen do
			for k, t in ipairs(list) do
				if t.root.Parent and not t.root:FindFirstChild("SOPItemKnock") then
					local d = Vector3.new(slots[k].X - t.root.Position.X, 0, slots[k].Z - t.root.Position.Z)
					local v = d * 9
					if v.Magnitude > 60 then v = v.Unit * 60 end
					ItemHandler.sopShove(t.root, "SOPAbacus", d.Magnitude > 0.3 and v or Vector3.zero, 0.15)
				end
			end
			task.wait(0.05)
		end
		for _, t in ipairs(list) do local o = t.root.Parent and t.root:FindFirstChild("SOPAbacus") if o then o:Destroy() end end
	end)
	return 1
end
-- Typewriter (placed): CLACKETY-CLACK: for 6 s keys fire down a lane in front of it, then DING: the carriage return slams the whole lane sideways
function ItemHandler.typewriterStep(e, now)
	local p = e.def.place
	if not e.twInit then
		e.twInit = true
		local lk = e.model:GetPivot().LookVector
		local f = Vector3.new(lk.X, 0, lk.Z)
		e.dir = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
		e.side = Vector3.new(-e.dir.Z, 0, e.dir.X)
		e.cd = setmetatable({}, { __mode = "k" })
		e.nextKey = now + (p.armTime or 0.4)
		fxEvent:FireAllClients("typeOn", e.model, e.pos, e.dir, p.typeTime or 6)
	end
	local function inLane(t, w)
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(e.dir)
		return along > 0.5 and along <= (p.length or 20) and (fl - e.dir * along).Magnitude <= w and math.abs(d.Y) < 7
	end
	if now - e.t0 < (p.typeTime or 6) then
		if now >= e.nextKey then
			e.nextKey = now + (p.every or 0.25)
			fxEvent:FireAllClients("typeKey", e.model, e.pos, e.dir)
			for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
				if inLane(t, p.width or 3) and now >= (e.cd[t.model] or 0) then
					e.cd[t.model] = now + (p.keyCd or 0.5)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, e.dir, p.keyKnock or 14, p.keyLift or 0.2, e.knocker) then
						fxEvent:FireAllClients("typeHit", t.model, t.root.Position)
						fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.keyKnock or 14)
					end
				end
			end
		end
	elseif not e.dinged then
		e.dinged = true
		fxEvent:FireAllClients("typeDing", e.model, e.pos, e.dir, e.side, p.length or 20)
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			if inLane(t, (p.width or 3) + 1) then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, e.side, p.dingKnock or 50, p.dingLift or 0.5, e.knocker) then
					fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.dingKnock or 50)
				end
			end
		end
		e.done = true
	end
end
-- ===== v173 batch AB2 helpers (lead #16) =====
function ItemHandler.sopNearest(char, root, range)
	local best, bd = nil, range
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	return best
end
-- Magic Lamp: GENIE'S PUPPET: the genie lifts the nearest enemy and holds them in front of you; turn to carry them out over the void, then they drop
function ItemHandler.puppetFree(model, troot)
	model:SetAttribute("SOPPuppetUntil", nil)
	local o = troot and troot:FindFirstChild("SOPPuppet") if o then o:Destroy() end
end
function ItemHandler.geniePuppet(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 18)
	if not t then fxEvent:FireAllClients("genieMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur = def.duration or 3
	local untilT = os.clock() + dur
	t.model:SetAttribute("SOPPuppetUntil", untilT)
	fxEvent:FireAllClients("genieOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		while (t.model:GetAttribute("SOPPuppetUntil") or 0) == untilT and os.clock() < untilT and root.Parent and t.root.Parent and ItemHandler.roundGen == gen do
			local lk = root.CFrame.LookVector
			local f = Vector3.new(lk.X, 0, lk.Z)
			f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
			local goal = root.Position + f * (def.hold or 9) + Vector3.new(0, def.up or 2.5, 0)
			local o = t.root:FindFirstChild("SOPPuppet")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPPuppet"
				o.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				o.P = 5000
				o.Parent = t.root
			end
			local d = goal - t.root.Position
			local v = d * 7
			if v.Magnitude > 70 then v = v.Unit * 70 end
			o.Velocity = d.Magnitude > 0.3 and v or Vector3.zero
			task.wait(0.05)
		end
		local freed = (t.model:GetAttribute("SOPPuppetUntil") or 0) ~= untilT
		if t.root.Parent and not freed then ItemHandler.puppetFree(t.model, t.root) end
		fxEvent:FireAllClients("genieDrop", char, t.model, t.root.Position)
	end)
	return 1
end
-- Horseshoe: LUCKY STREAK: for 10 s every hit you land in a row knocks 25% harder (up to 2x); get hit and the streak resets
function ItemHandler.luckyStreak(char, root, def, knocker, ownerId)
	char:SetAttribute("SOPStreakUntil", os.clock() + (def.duration or 10))
	char:SetAttribute("SOPStreak", 0)
	char:SetAttribute("SOPStreakStep", def.step or 0.25)
	char:SetAttribute("SOPStreakCap", def.cap or 2)
	fxEvent:FireAllClients("streakOn", char, def.duration or 10)
	return 1
end
-- Trident: THROW & RECALL: it flies out (hitting anyone on the way), sticks, then flies BACK to you, dragging everyone on its path with it
function ItemHandler.tridentThrow(char, root, def, knocker, ownerId)
	local lk = root.CFrame.LookVector
	local f = Vector3.new(lk.X, 0, lk.Z)
	f = f.Magnitude > 0.1 and f.Unit or Vector3.new(0, 0, -1)
	local from = root.Position
	local range = def.range or 24
	local land = from + f * range
	local g = ItemHandler.groundClear(land + Vector3.new(0, 4, 0), 14)
	if g then land = Vector3.new(land.X, g.Position.Y + 1.5, land.Z) end
	local flight = def.flight or 0.45
	fxEvent:FireAllClients("tridentOut", char, from, land, flight)
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local d = t.root.Position - from
		local fl = Vector3.new(d.X, 0, d.Z)
		local along = fl:Dot(f)
		if along > 0 and along <= range and (fl - f * along).Magnitude <= (def.width or 3) and math.abs(d.Y) < 6 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			elseif push(t.root, f, def.knockOut or 24, def.liftOut or 0.3, knocker) then
				fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knockOut or 24)
			end
		end
	end
	local gen = ItemHandler.roundGen
	task.delay(flight + (def.stick or 1.8), function()
		if ItemHandler.roundGen ~= gen or not root.Parent then return end
		local to = root.Position
		fxEvent:FireAllClients("tridentBack", char, land, def.back or 0.35)
		local seg = Vector3.new(to.X - land.X, 0, to.Z - land.Z)
		local L = seg.Magnitude
		local u = L > 0.1 and seg.Unit or -f
		for _, t in ipairs(CombatUtil.getTargets(char)) do
			local d = t.root.Position - land
			local fl = Vector3.new(d.X, 0, d.Z)
			local along = fl:Dot(u)
			if along >= -2.5 and along <= L - 1.5 and (fl - u * along).Magnitude <= (def.widthBack or 3.5) and math.abs(t.root.Position.Y - to.Y) < 10 then
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				elseif push(t.root, u, def.knockBack or 46, def.liftBack or 0.4, knocker) then
					fxEvent:FireAllClients("tridentDrag", char, t.model, t.root.Position)
					fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knockBack or 46)
				end
			end
		end
	end)
	return 1
end
-- Stopwatch: TIME BANK: for 6 s your hits don't knock yet; they're BANKED on whoever you hit. At the DING every banked hit lands at once
ItemHandler.banks = setmetatable({}, { __mode = "k" })
function ItemHandler.bankHit(kc, model, troot, flat, power, lift, knocker)
	local b = ItemHandler.banks[kc]
	if not b then return false end
	local e = b[model]
	if not e then
		e = { root = troot, v = Vector3.zero, p = 0, lift = 0, n = 0, knocker = knocker }
		b[model] = e
	end
	local f = Vector3.new(flat.X, 0, flat.Z)
	if f.Magnitude > 1e-3 then e.v += f.Unit * math.abs(power) end
	e.p += math.abs(power)
	e.lift = math.max(e.lift, lift or 0)
	e.n += 1
	e.knocker = knocker or e.knocker
	model:SetAttribute("LastItemHit", os.clock())
	fxEvent:FireAllClients("bankTick", kc, model, troot.Position, e.n)
	return true
end
function ItemHandler.timeBank(char, root, def, knocker, ownerId)
	local dur = def.duration or 6
	ItemHandler.banks[char] = {}
	char:SetAttribute("SOPBankUntil", os.clock() + dur)
	fxEvent:FireAllClients("bankOn", char, dur)
	local gen = ItemHandler.roundGen
	task.delay(dur, function()
		char:SetAttribute("SOPBankUntil", nil)
		local b = ItemHandler.banks[char]
		ItemHandler.banks[char] = nil
		if ItemHandler.roundGen ~= gen or not b then return end
		fxEvent:FireAllClients("bankDing", char, root.Parent and root.Position or nil)
		for model, e in pairs(b) do
			if e.root.Parent then
				local dir = e.v.Magnitude > 1e-3 and e.v.Unit or Vector3.new(1, 0, 0)
				local pw = math.min(def.cap or 130, e.p * (def.bonus or 1.1))
				ItemHandler._banking = true
				local ok, landed = pcall(push, e.root, dir, pw, math.max(e.lift, def.lift or 0.5), e.knocker)
				ItemHandler._banking = false
				if ok and landed then
					fxEvent:FireAllClients("bankPay", model, e.root.Position, e.n)
					fxEvent:FireAllClients("hit", def.id, e.root.Position, model, ownerId, pw)
				end
			end
		end
	end)
	return 1
end
-- Hula Hoop: HULA LOOP: the hoop drops over the nearest enemy and they can't stop hula-ing round in a big wobbly circle for 4 s
function ItemHandler.hulaLoop(char, root, def, knocker, ownerId)
	local t = ItemHandler.sopNearest(char, root, def.sight or 22)
	if not t then fxEvent:FireAllClients("hulaMiss", char, root.Position) return 0 end
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	stats.hits += 1
	local dur, R = def.duration or 4, def.radius or 5
	local a0 = math.random() * math.pi * 2
	local sgn = math.random() < 0.5 and -1 or 1
	local w = (def.speed or 16) / R
	local p0 = t.root.Position
	local center = p0 - Vector3.new(math.cos(a0), 0, math.sin(a0)) * R
	fxEvent:FireAllClients("hulaOn", char, t.model, dur)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur and t.root.Parent and ItemHandler.roundGen == gen do
			if t.root:FindFirstChild("SOPItemKnock") then break end
			local ang = a0 + sgn * w * (os.clock() - t0 + 0.05)
			local goal = center + Vector3.new(math.cos(ang), 0, math.sin(ang)) * R
			local d = goal - t.root.Position
			local tan = Vector3.new(-math.sin(ang), 0, math.cos(ang)) * sgn * (def.speed or 16)
			local v = Vector3.new(d.X, 0, d.Z) * 6 + tan
			if v.Magnitude > 40 then v = v.Unit * 40 end
			local o = t.root:FindFirstChild("SOPHula")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPHula"
				o.MaxForce = Vector3.new(4e4, 0, 4e4)
				o.P = 4000
				o.Parent = t.root
			end
			o.Velocity = v
			task.wait(0.05)
		end
		local o = t.root.Parent and t.root:FindFirstChild("SOPHula") if o then o:Destroy() end
		fxEvent:FireAllClients("hulaOff", t.model)
	end)
	return 1
end
-- ===== v172 batch AB1 helpers (lead #15) =====
-- Microphone: SIMON SAYS: three commands every enemy near you has to obey (HOP, SPIN, BACK UP)
function ItemHandler.simonSays(char, root, def, knocker, ownerId)
	local cmds = { "HOP", "SPIN", "BACK UP" }
	for k = #cmds, 2, -1 do local j = math.random(1, k) cmds[k], cmds[j] = cmds[j], cmds[k] end
	local gen = ItemHandler.roundGen
	fxEvent:FireAllClients("simonOn", char, def.radius or 20)
	task.spawn(function()
		for n, cmd in ipairs(cmds) do
			task.wait(n == 1 and (def.first or 0.5) or (def.gap or 1.1))
			if ItemHandler.roundGen ~= gen or not root.Parent then return end
			fxEvent:FireAllClients("simonSays", char, root.Position, cmd, def.radius or 20)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.radius or 20)) do
				if CombatUtil.isProtected(t.model) then
					fxEvent:FireAllClients("block", t.root.Position, t.model)
				else
					if knocker then KnockTag:tag(t.model, knocker) end
					t.model:SetAttribute("LastItemHit", os.clock())
					local hum = t.model:FindFirstChildOfClass("Humanoid")
					if cmd == "HOP" then
						if hum then pcall(function() hum.Jump = true end) end
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPSimon"
						bv.MaxForce = Vector3.new(0, 3e4, 0)
						bv.P = 3000
						bv.Velocity = Vector3.new(0, def.hop or 34, 0)
						bv.Parent = t.root
						Debris:AddItem(bv, 0.2)
					elseif cmd == "SPIN" then
						local ang = math.random() * math.pi * 2
						t.root.CFrame = CFrame.new(t.root.Position) * CFrame.Angles(0, ang, 0)
					else
						local lk = t.root.CFrame.LookVector
						local back = -Vector3.new(lk.X, 0, lk.Z)
						back = back.Magnitude > 0.1 and back.Unit or Vector3.new(0, 0, 1)
						local bv = Instance.new("BodyVelocity")
						bv.Name = "SOPSimon"
						bv.MaxForce = Vector3.new(4e4, 0, 4e4)
						bv.P = 4000
						bv.Velocity = back * ((def.backDist or 9) / 0.35)
						bv.Parent = t.root
						Debris:AddItem(bv, 0.35)
					end
					fxEvent:FireAllClients("simonObey", t.model, t.root.Position, cmd)
				end
			end
		end
	end)
	return 1
end
-- Hoverboard: HOVER: hold your altitude for 6 s (cross gaps!), faster; your underglow zaps whoever you pass close to
function ItemHandler.hoverOff(char)
	char:SetAttribute("SOPHoverUntil", nil)
	local r = char:FindFirstChild("HumanoidRootPart")
	local o = r and r:FindFirstChild("SOPHover") if o then o:Destroy() end
	fxEvent:FireAllClients("hoverOff", char)
end
function ItemHandler.hoverOn(char, root, def, knocker, ownerId)
	local g = ItemHandler.groundClear(root.Position, 8)
	local alt = (g and g.Position.Y or (root.Position.Y - 3)) + (def.height or 4.2)
	local untilT = os.clock() + (def.duration or 6)
	char:SetAttribute("SOPHoverUntil", untilT)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then CombatUtil.setMod(hum, "item_hover", { mult = def.speed or 1.3 }, def.duration or 6) end
	fxEvent:FireAllClients("hoverOn", char, def.duration or 6)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local cd = setmetatable({}, { __mode = "k" })
		while (char:GetAttribute("SOPHoverUntil") or 0) > os.clock() and root.Parent and ItemHandler.roundGen == gen do
			local o = root:FindFirstChild("SOPHover")
			if not o then
				o = Instance.new("BodyVelocity")
				o.Name = "SOPHover"
				o.MaxForce = Vector3.new(0, 4e4, 0)
				o.P = 4000
				o.Parent = root
			end
			o.Velocity = Vector3.new(0, math.clamp((alt - root.Position.Y) * 6, -20, 20), 0)
			for _, t in ipairs(CombatUtil.getTargets(char)) do
				local d = t.root.Position - root.Position
				local f = Vector3.new(d.X, 0, d.Z)
				if f.Magnitude <= (def.zapR or 3) and math.abs(d.Y) < 5 and os.clock() >= (cd[t.model] or 0) then
					cd[t.model] = os.clock() + 0.8
					fxEvent:FireAllClients("hoverZap", char, t.model, t.root.Position)
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					elseif push(t.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.knock or 30, def.lift or 0.5, knocker) then
						fxEvent:FireAllClients("hit", def.id, t.root.Position, t.model, ownerId, def.knock or 30)
					end
				end
			end
			task.wait(0.05)
		end
		if root.Parent then ItemHandler.hoverOff(char) end
	end)
	return 1
end
-- Sled: PASSENGER: the first enemy to touch it is plopped in, YANKED to you on the rope, then flung over your head
function ItemHandler.sledStep(e, now)
	local p = e.def.place
	if now - e.t0 < (p.armTime or 0.4) then return end
	local oroot = e.owner:FindFirstChild("HumanoidRootPart")
	if not oroot then e.done = true return end
	e.spos = e.spos or e.pos
	if not e.rider then
		for _, t in ipairs(CombatUtil.getTargets(CombatUtil.selfEx(e))) do
			local d = t.root.Position - e.spos
			if Vector3.new(d.X, 0, d.Z).Magnitude <= (p.reach or 2.6) and d.Y > -1 and d.Y < 6 and not CombatUtil.isProtected(t.model) then
				e.rider = t
				e.yankT = now
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", now)
				stats.hits += 1
				fxEvent:FireAllClients("sledGot", e.model, t.model, e.spos)
				break
			end
		end
		return
	end
	local t = e.rider
	if not t.root.Parent or t.root:FindFirstChild("SOPItemKnock") then e.done = true return end
	local dt = math.min(0.2, now - (e.lastT or now))
	e.lastT = now
	local to = Vector3.new(oroot.Position.X - e.spos.X, 0, oroot.Position.Z - e.spos.Z)
	local dist = to.Magnitude
	if dist <= (p.stop or 3.2) or now - e.yankT > (p.maxYank or 3) then
		e.done = true
		local o = t.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end
		local lk = oroot.CFrame.LookVector
		local over = -Vector3.new(lk.X, 0, lk.Z) -- over your head: out behind you
		fxEvent:FireAllClients("sledFling", e.model, t.model, t.root.Position)
		if push(t.root, over.Magnitude > 0.1 and over or to.Unit, p.knock or 46, p.lift or 1.3, e.knocker) then
			fxEvent:FireAllClients("hit", e.def.id, t.root.Position, t.model, e.ownerId, p.knock or 46)
		end
		return
	end
	local u = to.Unit
	local nxt = e.spos + u * math.min(dist, (p.yank or 34) * dt)
	local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 8)
	if g then nxt = Vector3.new(nxt.X, g.Position.Y, nxt.Z) end
	e.spos = nxt
	e.pos = nxt
	e.model:PivotTo(CFrame.lookAt(nxt, nxt - u))
	local o = t.root:FindFirstChild("SOPPassenger") if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPPassenger"
	bv.MaxForce = Vector3.new(6e4, 6e4, 6e4)
	bv.P = 5000
	local goal = nxt + Vector3.new(0, 3, 0)
	local d = goal - t.root.Position
	bv.Velocity = u * (p.yank or 34) + (d.Magnitude > 0.3 and d * 6 or Vector3.zero)
	bv.Parent = t.root
	Debris:AddItem(bv, 0.2)
end
-- Dynamite: FUSE CHASE: the lit fuse spark races along the ground after the nearest enemy; if it catches them, BOOM
function ItemHandler.fuseChase(char, root, def, knocker, ownerId)
	local best, bd = nil, def.sight or 40
	for _, t in ipairs(CombatUtil.getTargets(char)) do
		local dd = (t.root.Position - root.Position).Magnitude
		if dd < bd and not CombatUtil.isProtected(t.model) then best, bd = t, dd end
	end
	local lk = root.CFrame.LookVector
	local pos = root.Position + Vector3.new(lk.X, 0, lk.Z) * 2
	local g0 = ItemHandler.groundClear(pos + Vector3.new(0, 2, 0), 9)
	pos = Vector3.new(pos.X, g0 and g0.Position.Y or (root.Position.Y - 3), pos.Z)
	if not best then fxEvent:FireAllClients("fuseFizzle", char, pos) return 0 end
	local t = best
	fxEvent:FireAllClients("fuseOn", char, t.model, pos)
	local gen = ItemHandler.roundGen
	task.spawn(function()
		local t0, last, lastFx = os.clock(), os.clock(), 0
		while os.clock() - t0 < (def.life or 7) and ItemHandler.roundGen == gen and t.root.Parent do
			local now = os.clock()
			local dt = math.min(0.2, now - last)
			last = now
			local to = Vector3.new(t.root.Position.X - pos.X, 0, t.root.Position.Z - pos.Z)
			if to.Magnitude <= (def.catch or 1.6) and math.abs(t.root.Position.Y - 3 - pos.Y) < 5 then
				fxEvent:FireAllClients("fuseBoom", char, pos, def.boomR or 6)
				for _, o in ipairs(CombatUtil.getTargets(CombatUtil.selfBlast(def, char))) do -- v200: the boom catches you too
					local d = o.root.Position - pos
					local f = Vector3.new(d.X, 0, d.Z)
					if f.Magnitude <= (def.boomR or 6) and d.Y > -2 and d.Y < 8 then
						if CombatUtil.isProtected(o.model) then
							fxEvent:FireAllClients("block", o.root.Position, o.model)
						elseif push(o.root, f.Magnitude > 0.2 and f or Vector3.new(1, 0, 0), def.knock or 60, def.lift or 0.7, knocker) then
							fxEvent:FireAllClients("hit", def.id, o.root.Position, o.model, ownerId, def.knock or 60)
						end
					end
				end
				return
			end
			local nxt = pos + to.Unit * math.min(to.Magnitude, (def.speed or 13) * dt)
			local g = ItemHandler.groundClear(nxt + Vector3.new(0, 3, 0), 8)
			if not g then break end -- the spark won't follow them over the edge
			pos = Vector3.new(nxt.X, g.Position.Y, nxt.Z)
			if now - lastFx >= 0.1 then lastFx = now fxEvent:FireAllClients("fuseAt", char, pos) end
			task.wait(0.05)
		end
		fxEvent:FireAllClients("fuseFizzle", char, pos)
	end)
	return 1
end

-- ===== v138 batch O1 helpers =====
-- Tennis Racket: every enemy shot within reach in front of you is batted back the way you swing
function ItemHandler.parry(char, root, def, look, knocker, ownerId)
	local act = ItemHandler._active
	if not act then return 0 end
	local n = 0
	local hits = {}
	for id, pr in pairs(act) do
		if pr.shooter ~= char and pr.prev then
			local to = pr.prev - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			if to.Magnitude <= (def.parry or 8) and (fl.Magnitude < 1 or fl.Unit:Dot(look) > 0.2) and pr.def.proj.path ~= "boomerang" then
				table.insert(hits, { id = id, pr = pr })
			end
		end
	end
	for _, h in ipairs(hits) do -- (launch adds to the table, so not inside the pairs loop)
		local id, pr = h.id, h.pr
		act[id] = nil
		fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "reflect", char)
		local dir = (look + Vector3.new(0, 0.08, 0)).Unit
		ItemHandler._launch(pr.def, char, knocker, ownerId, pr.prev + look * 1.5, dir, 1, 0)
		fxEvent:FireAllClients("parry", char, pr.prev)
		n += 1
	end
	return n
end

-- Popsicle: every other item you carry gets +1 use and is ready now
function ItemHandler.popsicleRefill(char, player, tool)
	local n = 0
	local bags = { char }
	local bp = player and player:FindFirstChildOfClass("Backpack")
	if bp then table.insert(bags, bp) end
	local okBp, bb = pcall(backpackFor, char, false)
	if okBp and bb and bb ~= bp then table.insert(bags, bb) end
	for _, bag in ipairs(bags) do
		for _, t in ipairs(bag:GetChildren()) do
			if t:IsA("Tool") and t ~= tool and t:GetAttribute("ItemId") and t:GetAttribute("ItemId") ~= "Popsicle" then
				local u = t:GetAttribute("Uses")
				if u then
					t:SetAttribute("Uses", u + 1)
					if (t:GetAttribute("MaxUses") or 0) < u + 1 then t:SetAttribute("MaxUses", u + 1) end
					t:SetAttribute("UsedUp", nil)
					n += 1
				end
				local iid = t:GetAttribute("ItemId")
				local key = player and player.UserId or char
				if lastUse[key] then lastUse[key][iid] = nil end
				if player then cooldownEvent:FireClient(player, iid, 0) end
			end
		end
	end
	fxEvent:FireAllClients("refill", char, n)
	return n
end

-- Lightbulb: FLASH: everyone close who is looking at you is blinded (bots can't aim)
function ItemHandler.bulbFlash(char, root, def, knocker)
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 32)) do
		local to = root.Position - t.root.Position
		local lk = t.root.CFrame.LookVector
		local fl = Vector3.new(to.X, 0, to.Z)
		if fl.Magnitude < 2 or Vector3.new(lk.X, 0, lk.Z).Unit:Dot(fl.Unit) > 0.35 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				t.model:SetAttribute("SOPInkUntil", os.clock() + (def.flashTime or 2.2))
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("blinded", t.model, def.flashTime or 2.2)
			end
		end
	end
	fxEvent:FireAllClients("flash", char, root.Position, def.range or 32)
	return n
end

-- ===== v137 Parachute: armed for 20 s; knocked off -> it opens by itself and glides you back to your last footing =====
local chutes = {}
ItemHandler.chutes = chutes
function ItemHandler.chuteArm(char, root, def)
	chutes[char] = { root = root, untilT = os.clock() + (def.duration or 20), ground = nil, acc = 0 }
	char:SetAttribute("SOPChuteUntil", os.clock() + (def.duration or 20))
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local assets = RS:FindFirstChild("ItemSystem") and RS.ItemSystem:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("ParachutePack")
	local old = char:FindFirstChild("SOPChutePack") if old then old:Destroy() end
	if tpl and torso then -- worn on the back while it's armed
		local m = tpl:Clone()
		m.Name = "SOPChutePack"
		for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.Anchored = false p.CanCollide = false p.CanQuery = false p.CanTouch = false p.Massless = true end end
		pcall(function() m:ScaleTo(1.2) end)
		m:PivotTo(torso.CFrame * CFrame.new(0, 0.1, torso.Size.Z / 2))
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then local w = Instance.new("WeldConstraint") w.Part0 = p w.Part1 = torso w.Parent = p end
		end
		m.Parent = char
		Debris:AddItem(m, (def.duration or 20) + 4)
	end
	fxEvent:FireAllClients("chuteArm", char, def.duration or 20)
end
local function chuteDisarm(char)
	chutes[char] = nil
	if char.Parent then
		char:SetAttribute("SOPChuteUntil", nil)
		local m = char:FindFirstChild("SOPChutePack") if m then m:Destroy() end
	end
end
function ItemHandler.chuteDeploy(char, c)
	chutes[char] = nil
	char:SetAttribute("SOPChuteUntil", nil)
	local root = c.root
	local target = c.ground
	if not (root and root.Parent and target) then chuteDisarm(char) return end
	local k = root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPChute"
	bv.MaxForce = Vector3.new(4e4, 6e4, 4e4)
	bv.P = 3000
	bv.Parent = root
	fxEvent:FireAllClients("chute", char, 3.2)
	task.spawn(function()
		local t0 = os.clock()
		while bv.Parent and root.Parent and char.Parent and os.clock() - t0 < 3.2 do
			local to = target - root.Position
			local fl = Vector3.new(to.X, 0, to.Z)
			local up
			if root.Position.Y < target.Y + 3 then up = 26 else up = -3 end -- lift up to above your spot, then drift down onto it
			local hv = fl.Magnitude > 0.5 and fl.Unit * math.min(20, fl.Magnitude * 3) or Vector3.zero
			bv.Velocity = hv + Vector3.new(0, up, 0)
			if fl.Magnitude < 1.5 and root.Position.Y < target.Y + 4 then break end
			task.wait(0.05)
		end
		if bv.Parent then bv:Destroy() end
		local m = char:FindFirstChild("SOPChutePack") if m then m:Destroy() end
		fxEvent:FireAllClients("chuteEnd", char)
	end)
end
local chuteAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if next(chutes) == nil then return end
	chuteAcc += dt
	if chuteAcc < 0.1 then return end
	chuteAcc = 0
	local now = os.clock()
	for char, c in pairs(chutes) do
		local ok, err = pcall(function()
			local hum = char:FindFirstChildOfClass("Humanoid")
			if not (char.Parent and c.root.Parent and hum and hum.Health > 0) or now > c.untilT then chuteDisarm(char) return end
			local feet = feetOf(char, c.root)
			local g = groundUnderAny(char, c.root.Position, feet + 1.5)
			if g then
				c.ground = c.root.Position
			elseif c.ground and c.root.Position.Y < c.ground.Y - 6 and c.root.AssemblyLinearVelocity.Y < -8 then
				ItemHandler.chuteDeploy(char, c)
			end
		end)
		if not ok then chutes[char] = nil warn("[ItemHandler] chute: " .. tostring(err)) end
	end
end)

-- ===== v135 batch N2 helpers =====
-- Rolling Pin: rolled like dough: flat on the ground, rolling along the hit for a moment (no lift)
local doughTok = setmetatable({}, { __mode = "k" })
function ItemHandler.doughRoll(e, dir, cfg)
	local hum = e.hum or e.model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local fl = Vector3.new(dir.X, 0, dir.Z)
	fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(1, 0, 0)
	local tok = {}
	doughTok[e.model] = tok
	local dur = cfg.time or 1.1
	task.delay(0.12, function() -- let the bonk's own knock start first, then the roll takes over along the ground
		if doughTok[e.model] ~= tok or not e.root.Parent then return end
		local k = e.root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPDough"
		bv.MaxForce = Vector3.new(3e4, 0, 3e4)
		bv.P = 3000
		bv.Velocity = fl * (cfg.speed or 24)
		bv.Parent = e.root
		Debris:AddItem(bv, dur)
		hum.PlatformStand = true
		e.model:SetAttribute("SOPDoughUntil", os.clock() + dur)
		fxEvent:FireAllClients("dough", e.model, dur, fl)
		task.delay(dur, function()
			if doughTok[e.model] == tok then
				doughTok[e.model] = nil
				if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
				if e.model.Parent then e.model:SetAttribute("SOPDoughUntil", nil) end
			end
		end)
	end)
end

-- Sponge: soaks up hits, then SQUEEZES them back out as a splash
local sponges = {}
ItemHandler.sponges = sponges
function ItemHandler.spongeOn(char, root, def, knocker, ownerId)
	local tok = { n = 0, def = def, root = root, knocker = knocker, ownerId = ownerId }
	sponges[char] = tok
	char:SetAttribute("SOPSpongeUntil", os.clock() + (def.duration or 6))
	char:SetAttribute("SOPSpongeN", 0)
	fxEvent:FireAllClients("spongeUp", char, def.duration or 6)
	task.delay(def.duration or 6, function()
		if sponges[char] == tok then ItemHandler.spongeSqueeze(char) end
	end)
end
function ItemHandler.spongeSoak(model)
	local sp = sponges[model]
	if not sp or sp.squeezed then return 1 end
	sp.n += 1
	model:SetAttribute("SOPSpongeN", sp.n)
	fxEvent:FireAllClients("spongeSoak", model, sp.n)
	if sp.n >= (sp.def.soakMax or 3) then task.defer(function() if sponges[model] == sp then ItemHandler.spongeSqueeze(model) end end) end
	return sp.def.soakMul or 0.25
end
function ItemHandler.spongeSqueeze(char)
	local sp = sponges[char]
	sponges[char] = nil
	if char.Parent then char:SetAttribute("SOPSpongeUntil", nil) char:SetAttribute("SOPSpongeN", nil) end
	if not sp then return 0 end
	sp.squeezed = true
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then return 0 end
	local d = sp.def
	local power = (d.squeezeBase or 18) + (d.squeezePer or 12) * sp.n
	local hits = 0
	for _, t in ipairs(CombatUtil.inRadius(root.Position, char, d.squeezeRadius or 10)) do
		local to = t.root.Position - root.Position
		if CombatUtil.isProtected(t.model) then
			fxEvent:FireAllClients("block", t.root.Position, t.model)
		elseif push(t.root, Vector3.new(to.X, 0, to.Z), power, 0.4, sp.knocker) then
			hits += 1
			fxEvent:FireAllClients("hit", d.id, t.root.Position, t.model, sp.ownerId, power)
		end
	end
	fxEvent:FireAllClients("spongeSqueeze", char, root.Position, d.squeezeRadius or 10, sp.n)
	return hits
end

-- Pufferfish: they puff up: float up and drift helplessly, pricking anyone close, then deflate and drop
local puffs = setmetatable({}, { __mode = "k" })
function ItemHandler.puffOn(model, root, vel, def, knocker, shooter)
	local p = def.proj
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local tok = {}
	puffs[model] = tok
	local dur = p.puffTime or 2
	local fl = Vector3.new(vel.X, 0, vel.Z)
	fl = fl.Magnitude > 0.1 and fl.Unit or Vector3.new(0, 0, 0)
	model:SetAttribute("SOPPuffUntil", os.clock() + dur)
	if knocker then KnockTag:tag(model, knocker) end
	fxEvent:FireAllClients("puffUp", model, dur)
	task.delay(0.1, function()
		if puffs[model] ~= tok or not root.Parent then return end
		local k = root:FindFirstChild("SOPItemKnock") if k then k:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPPuff"
		bv.MaxForce = Vector3.new(2e4, 4e4, 2e4)
		bv.P = 2500
		bv.Velocity = fl * (p.drift or 7) + Vector3.new(0, p.rise or 7, 0)
		bv.Parent = root
		Debris:AddItem(bv, dur)
		hum.PlatformStand = true
		local t0 = os.clock()
		local pricked = {}
		local gen = ItemHandler.roundGen
		while os.clock() - t0 < dur and puffs[model] == tok and root.Parent and hum.Health > 0 and ItemHandler.roundGen == gen do
			bv.Velocity = fl * (p.drift or 7) + Vector3.new(0, (p.rise or 7) * (1 - (os.clock() - t0) / dur), 0)
			for _, t in ipairs(CombatUtil.inRadius(root.Position, model, p.prickRadius or 4.5)) do
				if t.model ~= shooter and os.clock() >= (pricked[t.model] or 0) then
					pricked[t.model] = os.clock() + 0.6
					local to = t.root.Position - root.Position
					if not CombatUtil.isProtected(t.model) and push(t.root, Vector3.new(to.X, 0, to.Z), p.prickKnock or 30, 0.35, knocker) then
						fxEvent:FireAllClients("prick", root.Position, t.model, nil)
					end
				end
			end
			task.wait(0.15)
		end
		if bv.Parent then bv:Destroy() end
		if puffs[model] == tok then
			puffs[model] = nil
			if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
			if model.Parent then model:SetAttribute("SOPPuffUntil", nil) end
			fxEvent:FireAllClients("puffDown", model)
		end
	end)
end

-- UFO: beam them up, then fly them the way the owner faces, then drop
function ItemHandler.ufoAbduct(char, root, e, def, knocker, tool)
	local hum = e.hum or e.model:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local liftT, carryT = def.liftTime or 0.7, def.carryTime or 1.6
	e.model:SetAttribute("SOPUfoUntil", os.clock() + liftT + carryT)
	KnockTag:tag(e.model, knocker)
	e.model:SetAttribute("LastItemHit", os.clock())
	-- the saucer itself: a copy of the held toy, scaled up, hovering over them
	local m = Instance.new("Model")
	m.Name = "SOPUfo"
	local h = tool and tool:FindFirstChild("Handle")
	for _, q in ipairs(tool and tool:GetChildren() or {}) do
		if q:IsA("BasePart") and q ~= h then
			local c = q:Clone()
			for _, ch in ipairs(c:GetChildren()) do if not ch:IsA("DataModelMesh") then ch:Destroy() end end
			c.Anchored = true c.CanCollide = false c.CanQuery = false c.CanTouch = false
			c.CFrame = (h and h.CFrame:ToObjectSpace(q.CFrame)) or CFrame.new()
			c.Parent = m
		end
	end
	m.WorldPivot = CFrame.new()
	pcall(function() m:ScaleTo(3.3) end) -- (the held toy is already x1.6)
	m.Parent = Workspace:FindFirstChild("SOPPlaced") or Workspace
	local function above() return CFrame.new(e.root.Position + Vector3.new(0, 6.5, 0)) end
	m:PivotTo(above())
	fxEvent:FireAllClients("ufo", e.model, m, liftT + carryT)
	task.spawn(function()
		local o = e.root:FindFirstChild("SOPUfo") if o then o:Destroy() end
		local bv = Instance.new("BodyVelocity")
		bv.Name = "SOPUfo"
		bv.MaxForce = Vector3.new(4e4, 6e4, 4e4)
		bv.P = 3000
		bv.Velocity = Vector3.new(0, (def.liftHeight or 7) / liftT, 0)
		bv.Parent = e.root
		hum.PlatformStand = true
		local t0 = os.clock()
		while os.clock() - t0 < liftT + carryT and bv.Parent and e.root.Parent and hum.Health > 0 and char.Parent do
			local k = os.clock() - t0
			if k > liftT then
				local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
				look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
				bv.Velocity = look * (def.carrySpeed or 13) + Vector3.new(0, 0.5, 0)
			end
			if m.Parent then m:PivotTo(above() * CFrame.Angles(0, k * 4, 0)) end
			task.wait(0.05)
		end
		if bv.Parent then bv:Destroy() end
		if hum.Parent and hum.Health > 0 then hum.PlatformStand = false end
		if e.model.Parent then e.model:SetAttribute("SOPUfoUntil", nil) end
		fxEvent:FireAllClients("ufoDrop", e.model, m)
		if m.Parent then Debris:AddItem(m, 0.6) end
	end)
end

-- Garden Rake: DIZZY = you stumble around on your own (a drifting wobble that keeps changing direction), no jumping
local dizzyTok = setmetatable({}, { __mode = "k" })
function ItemHandler.dizzyOn(t, dur, knocker)
	local tok = {}
	dizzyTok[t.model] = tok
	local o = t.root:FindFirstChild("SOPDizzy") if o then o:Destroy() end
	local bv = Instance.new("BodyVelocity")
	bv.Name = "SOPDizzy"
	bv.MaxForce = Vector3.new(2.2e4, 0, 2.2e4)
	bv.P = 2000
	bv.Velocity = Vector3.zero
	bv.Parent = t.root
	Debris:AddItem(bv, dur)
	CombatUtil.setMod(t.hum, "item_dizzy", { noJump = true }, dur)
	if knocker then KnockTag:tag(t.model, knocker) end
	t.model:SetAttribute("LastItemHit", os.clock())
	t.model:SetAttribute("SOPDizzyUntil", os.clock() + dur)
	fxEvent:FireAllClients("dizzy", t.model, dur)
	task.spawn(function()
		local a = math.random() * math.pi * 2
		local t0 = os.clock()
		while os.clock() - t0 < dur and bv.Parent and dizzyTok[t.model] == tok do
			a += (math.random() - 0.5) * 2.4
			bv.Velocity = Vector3.new(math.cos(a), 0, math.sin(a)) * 9
			task.wait(0.3)
		end
		if dizzyTok[t.model] == tok and t.model.Parent then t.model:SetAttribute("SOPDizzyUntil", nil) end
	end)
end

-- Disco Ball: on each beat everyone near it (not the owner) is swayed sideways (alternating), no jumping
function ItemHandler.discoBeat(e)
	local p = e.def.place
	local R = p.radius or 14
	e.dancers = e.dancers or {}
	local side = (e.beats % 2 == 0) and 1 or -1
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		local d = t.root.Position - e.pos
		local fl = Vector3.new(d.X, 0, d.Z)
		if math.abs(d.Y) < 9 and not CombatUtil.isProtected(t.model) then
			local perp = fl.Magnitude > 0.3 and Vector3.new(-fl.Z, 0, fl.X).Unit or Vector3.new(1, 0, 0)
			local o = t.root:FindFirstChild("SOPDance") if o then o:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPDance"
			bv.MaxForce = Vector3.new(2.5e4, 0, 2.5e4)
			bv.P = 2500
			bv.Velocity = perp * side * (p.sway or 11)
			bv.Parent = t.root
			Debris:AddItem(bv, (p.beat or 0.5) * 0.85)
			CombatUtil.setMod(t.hum, "item_dance", { noJump = true }, (p.beat or 0.5) + 0.1)
			if not e.dancers[t.model] then
				e.dancers[t.model] = true
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("dancing", t.model, math.max(0.5, (p.life or 5) - (os.clock() - e.t0)))
			end
		end
	end
	if e.beats == 1 then fxEvent:FireAllClients("disco", e.pos, R, e.model, p.life or 5) end
end

-- Rubber Duck: SQUEAK! everyone near it (not the owner) can't help waddling over to it for a moment
function ItemHandler.duckSqueak(e)
	local p = e.def.place
	local R = p.radius or 18
	local n = 0
	for _, t in ipairs(CombatUtil.inRadius(e.pos, CombatUtil.selfEx(e), R)) do
		local to = e.pos - t.root.Position
		local fl = Vector3.new(to.X, 0, to.Z)
		if math.abs(to.Y) < 10 and fl.Magnitude > 1.5 then
			if CombatUtil.isProtected(t.model) then
				fxEvent:FireAllClients("block", t.root.Position, t.model)
			else
				n += 1
				local dir = fl.Unit
				local dur = p.lureTime or 1.0
				local o = t.root:FindFirstChild("SOPLure") if o then o:Destroy() end
				local bv = Instance.new("BodyVelocity")
				bv.Name = "SOPLure"
				bv.MaxForce = Vector3.new(3e4, 0, 3e4)
				-- never carry them past the duck: slow down as they get close
				bv.Velocity = dir * math.min(p.lureSpeed or 16, fl.Magnitude / dur)
				bv.P = 2500
				bv.Parent = t.root
				Debris:AddItem(bv, dur)
				pcall(function() t.root.CFrame = CFrame.lookAt(t.root.Position, t.root.Position + dir) end)
				CombatUtil.setMod(t.hum, "item_lure", { noJump = true }, dur)
				if e.knocker then KnockTag:tag(t.model, e.knocker) end
				t.model:SetAttribute("LastItemHit", os.clock())
				fxEvent:FireAllClients("lured", t.model, dur, e.pos)
			end
		end
	end
	fxEvent:FireAllClients("squeak", e.pos, R, e.model)
	return n
end

local function hideThrown(tool, def, delay)
	local tok = (tool:GetAttribute("SOPHideTok") or 0) + 1
	tool:SetAttribute("SOPHideTok", tok)
	for _, p in ipairs(tool:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "Handle" and p.Name ~= "HoldRoot" then
			if p:GetAttribute("SOPBaseT") == nil then p:SetAttribute("SOPBaseT", p.Transparency) end
			p.Transparency = 1
		end
	end
	task.delay(delay or math.max(0.3, (def.cooldown or 0.5) * 0.8), function()
		if not tool.Parent or tool:GetAttribute("SOPHideTok") ~= tok or tool:GetAttribute("UsedUp") then return end
		for _, p in ipairs(tool:GetDescendants()) do
			if p:IsA("BasePart") then
				local b = p:GetAttribute("SOPBaseT")
				if b ~= nil then p.Transparency = b end
			end
		end
	end)
end

local function perform(key, player, char, knocker, id, a)
	local def = Defs.Items[id]
	if not def or type(a) ~= "table" then return false end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return false end
	local tool = heldTool(char, id)
	if not tool or tool:GetAttribute("UsedUp") then return false end
	local isBot = player == nil
	local phase = a.phase
	if phase ~= "cancel" and ((char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() or (char:GetAttribute("SOPFrozenUntil") or 0) > os.clock()
		or (char:GetAttribute("SOPTimeStopUntil") or 0) > os.clock() or (char:GetAttribute("SOPGrabbedUntil") or 0) > os.clock()
		or (char:GetAttribute("SOPSilenceUntil") or 0) > os.clock()) then -- v131: silenced by a Gong -- v128: frozen in time / held up by a plunger
		-- v115: sticky hands (Honey Pot) / frozen solid (Freeze Ray): no items for a moment
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, (char:GetAttribute("SOPHoneyUntil") or 0) > os.clock() and "Sticky hands!" or "Frozen!") end
		return false
	end
	if def.v2 then -- [ItemsV2] meter items (Shield / Phoenix Feather / Gust Fan) run in ItemsV2Server (bots come through here)
		if ItemHandler.v2Perform then return ItemHandler.v2Perform(key, player, char, knocker, id, a, tool, def) == true end
		return false
	end
	if phase ~= "cancel" and id ~= "GhostPotion" and (char:GetAttribute("SOPGhostUntil") or 0) > os.clock() and ItemHandler.ghostOff then ItemHandler.ghostOff(char) end -- v120: using an item shows you
	if phase ~= "cancel" and (char:GetAttribute("SOPChainUntil") or 0) > os.clock() and ItemHandler.FLY_ITEMS[id] then -- v144 Kettlebell: too heavy to fly
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, "Too heavy to fly!") end
		return false
	end
	if phase ~= "cancel" and (char:GetAttribute("SOPForgetUntil") or 0) > os.clock() then -- v152 Fishbowl: goldfish memory
		if player and phase ~= "start" then fxEvent:FireClient(player, "miss", id, "Forgot how!") end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPDonutUntil") or 0) > os.clock() and not onCooldown(key, id, def) then -- v151 Donut: the donut eats this use
		char:SetAttribute("SOPDonutUntil", nil)
		if chargeStart[key] then chargeStart[key][id] = nil end
		startCooldown(key, id, def, player)
		consume(tool, def, 0.3)
		fxEvent:FireAllClients("donutEat", char, id)
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPJinxUntil") or 0) > os.clock() and not onCooldown(key, id, def) and math.random() < (char:GetAttribute("SOPJinxChance") or 0.5) then -- v188 Salt Shaker: jinxed, the item BACKFIRES
		if chargeStart[key] then chargeStart[key][id] = nil end
		startCooldown(key, id, def, player)
		consume(tool, def, 0.3)
		fxEvent:FireAllClients("jinxBackfire", char, id, root.Position)
		local lv = root.CFrame.LookVector
		local back = Vector3.new(-lv.X, 0, -lv.Z)
		if back.Magnitude < 0.1 then back = Vector3.new(1, 0, 0) end
		push(root, back.Unit, char:GetAttribute("SOPJinxKnock") or 24, 0.5, ItemHandler.jinxBy and ItemHandler.jinxBy[char])
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return false
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPBucketUntil") or 0) > os.clock() and finite(a.dir) and a.dir.Magnitude > 0.5 then -- v150 Bucket Head: the aim goes wild
		local w = math.rad(char:GetAttribute("SOPBucketWild") or 75)
		a.dir = CFrame.Angles(0, (math.random() * 2 - 1) * w, 0):VectorToWorldSpace(a.dir)
		fxEvent:FireAllClients("bucketWild", char)
	end
	if phase ~= "cancel" and phase ~= "start" and (char:GetAttribute("SOPAlarmUntil") or 0) > os.clock() and ItemHandler.alarmJolt then ItemHandler.alarmJolt(char) end -- v145 Alarm Clock

	if phase == "start" then
		if def.kind ~= "charge" and def.kind ~= "throw" then return false end
		-- v110: a bot doesn't start drawing something it can't fire yet (e.g. its Boomerang is still out): it used to draw,
		-- get refused at release and stand frozen in the draw pose
		if isBot and onCooldown(key, id, def) then return false end
		chargeStart[key] = chargeStart[key] or {}
		chargeStart[key][id] = os.clock()
		if isBot then botAnim(char, def.anims.charge, def.anims.idle) end
		fxEvent:FireAllClients("charge", id, char)
		return true
	elseif phase == "cancel" then
		if chargeStart[key] then chargeStart[key][id] = nil end
		if isBot then botAnim(char, def.anims.idle, def.anims.charge) end
		return true
	end

	if onCooldown(key, id, def) then return false end

	if phase == "fire" then
		if def.kind ~= "charge" and def.kind ~= "throw" then return false end
		local origin, dir = a.origin, a.dir
		if not finite(origin) or not finite(dir) then return false end
		if dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then return false end
		dir = dir.Unit
		if math.abs(dir.Y) > 0.9962 then -- v194: aim is clamped to 85 degrees up/down (the v194 aim never asks for more)
			local f = Vector3.new(dir.X, 0, dir.Z)
			if f.Magnitude < 1e-3 then f = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z) end
			if f.Magnitude < 1e-3 then f = Vector3.new(0, 0, -1) end
			dir = (f.Unit * 0.0872 + Vector3.new(0, dir.Y > 0 and 0.9962 or -0.9962, 0)).Unit
		end
		local head = char:FindFirstChild("Head") or root
		if (origin - head.Position).Magnitude > 8 then origin = head.Position end -- never fire from somewhere else
		local started = chargeStart[key] and chargeStart[key][id]
		if chargeStart[key] then chargeStart[key][id] = nil end
		local held = started and (os.clock() - started) or 0
		local maxCharge = math.clamp(held / def.chargeTime + 0.2, 0, 1)
		local charge = math.clamp(AntiCheat:validNumber(a.charge, 0, 1) or 0, def.minCharge or 0, math.max(def.minCharge or 0, maxCharge))
		local pr = launch(def, char, knocker, player and player.UserId or 0, origin, dir.Unit, charge, a.nonce)
		if not pr then return false end
		if def.proj.volley and def.proj.volley > 1 then -- v134 Toaster: extra slices in a little fan
			local sp = math.rad(def.proj.spread or 8)
			for k = 1, def.proj.volley - 1 do
				local ang = sp * (k % 2 == 1 and 1 or -1) * math.ceil(k / 2)
				local d2 = (CFrame.fromAxisAngle(Vector3.new(0, 1, 0), ang):VectorToWorldSpace(dir.Unit))
				launch(def, char, knocker, player and player.UserId or 0, origin, d2.Unit, charge, 0)
			end
		end
		startCooldown(key, id, def, player, def.proj.path == "boomerang" and (pr.life or 0) or nil)
		consume(tool, def, def.proj.path == "boomerang" and (pr.life or 1) or 0.25)
		if def.hidePart then -- v111 Grappling Hook: the claw on the gun is what flies; it's back once the reel is over
			local part = tool:FindFirstChild(def.hidePart, true)
			if part and part:IsA("BasePart") then
				if part:GetAttribute("SOPBaseT") == nil then part:SetAttribute("SOPBaseT", part.Transparency) end
				part.Transparency = 1
				local tok = (part:GetAttribute("SOPHideTok") or 0) + 1
				part:SetAttribute("SOPHideTok", tok)
				task.delay((pr.life or 1) + 0.5, function()
					local g = grapples[char]
					local wait = g and math.max(0, g.untilT - os.clock()) or 0
					task.delay(wait, function()
						if part.Parent and part:GetAttribute("SOPHideTok") == tok then part.Transparency = part:GetAttribute("SOPBaseT") or 0 end
					end)
				end)
			end
		end
		if def.kind == "throw" then -- v106: everyone sees the thrown thing leave the hand (v107: a boomerang until it's back)
			hideThrown(tool, def, def.proj.path == "boomerang" and math.max(0.3, (pr.life or 1) - 0.05) or nil)
		end
		if isBot then botAnim(char, def.anims.fire, def.anims.charge) task.delay(0.4, function() if char.Parent and tool.Parent == char then botAnim(char, def.anims.idle) end end) end
	elseif phase == "swing" then
		if def.kind ~= "melee" then return false end
		startCooldown(key, id, def, player)
		swingCount[key] = (swingCount[key] or 0) + 1
		local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
		local dir = a.dir
		if finite(dir) then
			local f = Vector3.new(dir.X, 0, dir.Z)
			if f.Magnitude > 0.1 and look.Magnitude > 0.1 and f.Unit:Dot(look.Unit) > -0.2 then look = f end
		end
		look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
		if isBot then
			local list = def.anims.swing
			botAnim(char, list[(swingCount[key] - 1) % #list + 1])
		end
		fxEvent:FireAllClients("swing", id, char, swingCount[key])
		if def.lunge then -- Boxing Glove: a short forward step into the punch (horizontal only; gravity still applies)
			local old = root:FindFirstChild("SOPItemLunge")
			if old then old:Destroy() end
			local bv = Instance.new("BodyVelocity")
			bv.Name = "SOPItemLunge"
			bv.Velocity = look * def.lunge
			bv.MaxForce = Vector3.new(1e5, 0, 1e5)
			bv.P = 3000
			bv.Parent = root
			Debris:AddItem(bv, 0.16)
		end
		if def.consumeOnSwing then consume(tool, def, 0.3 + (def.windup or 0)) end
		local function doHits()
			local cands = CombatUtil.inRadius(root.Position, char, def.range + 2.5)
			table.sort(cands, function(x, y) return (x.root.Position - root.Position).Magnitude < (y.root.Position - root.Position).Magnitude end)
			local n = 0
			local parried = (def.parry and ItemHandler.parry) and ItemHandler.parry(char, root, def, look, knocker, player and player.UserId or 0) or 0 -- v138 Tennis Racket
			local sweepDir = (def.sweep and ItemHandler.sweepDir) and ItemHandler.sweepDir(char, root, look) or nil -- v142 Feather Duster
			for _, e in ipairs(cands) do
				local to = e.root.Position - root.Position
				local flat = Vector3.new(to.X, 0, to.Z)
				local inFront = flat.Magnitude < 1.2 or flat.Unit:Dot(look) >= def.arcDot
				if inFront and math.abs(to.Y) <= 7 then
					local hitPos = e.root.Position:Lerp(root.Position, 0.3) + Vector3.new(0, 0.5, 0)
					if def.breaksShield and e.model:FindFirstChild(CombatUtil.SHIELD_NAME) then -- v116 Wrecking Ball: smash through
						e.model:FindFirstChild(CombatUtil.SHIELD_NAME):Destroy()
						fxEvent:FireAllClients("shieldBreak", hitPos, e.model)
					end
					if CombatUtil.isProtected(e.model) then
						if CombatUtil.onShieldBlock then pcall(CombatUtil.onShieldBlock, e.model, knocker, def.knock, def.heavy == true) end -- [ItemsV2] Slam Hammer = heavy
						fxEvent:FireAllClients("block", hitPos, e.model)
					elseif (e.model:GetAttribute("SOPSpicyUntil") or 0) > os.clock() then -- v131 Chili: hit someone on fire and YOU get burned away
						local back = root.Position - e.root.Position
						push(root, Vector3.new(back.X, 0, back.Z), def.knock * 0.9, 0.45, Players:GetPlayerFromCharacter(e.model) or e.model)
						fxEvent:FireAllClients("burn", char, root.Position)
					else
						local pdir = flat.Magnitude > 0.1 and flat or look
						if sweepDir then pdir = sweepDir end
						local kn, lf = def.knock, def.lift
						if def.combo then -- v129 Squeaky Hammer: back-to-back bonks on the same person hit harder and harder
							local c = ItemHandler.combos[e.model]
							local tnow = os.clock()
							if c and c.by == char and tnow - c.t <= (def.comboWindow or 2.5) then c.n = math.min(c.n + 1, #def.combo) else c = { by = char, n = 1 } end
							c.t = tnow
							ItemHandler.combos[e.model] = c
							kn = def.knock * def.combo[c.n]
							if c.n == #def.combo then lf = (def.lift or 0.3) + 0.25 ItemHandler.combos[e.model] = nil end
							fxEvent:FireAllClients("combo", e.model, c.n, #def.combo)
						end
						if def.gold and math.random() < (def.gold.chance or 0.3) then -- v154 Pickaxe: STRIKE GOLD
							kn = kn * (def.gold.mult or 2.6)
							lf = (lf or 0.35) + 0.15
							fxEvent:FireAllClients("goldStrike", e.model, hitPos)
						end
						if def.saveup and ItemHandler.piggyMul then -- v147 Piggy Bank: saved-up power
							local pm = ItemHandler.piggyMul(char, def)
							kn = kn * pm
							fxEvent:FireAllClients("piggy", e.model, hitPos, pm)
						end
						if def.toss then -- v156 Pitchfork: forked up and over your head, lands behind you
							pdir = -Vector3.new(look.X, 0, look.Z)
							fxEvent:FireAllClients("forkToss", e.model, char)
						end
						if def.swat and ItemHandler.swat then ItemHandler.swat(e, pdir, def, knocker) else -- v144 Fly Swatter
						push(e.root, pdir, kn, lf, knocker)
						end
						if def.dough and ItemHandler.doughRoll then ItemHandler.doughRoll(e, pdir, def.dough) end -- v135 Rolling Pin
						if def.flatten and ItemHandler.flattenOn then ItemHandler.flattenOn(e, def.flatten, knocker) end -- v152 Paint Roller
						if def.sleep and ItemHandler.drowsyOn then ItemHandler.drowsyOn(e, def.sleep, knocker) end -- v145 Pillow
						fxEvent:FireAllClients("hit", id, hitPos, e.model, player and player.UserId or 0, kn)
					end
					n += 1
					if n >= (def.maxTargets or 1) then break end
				end
			end
			-- limited melee items (Knockback Stick, Bat) use a charge only when they land
			if def.saveup then ItemHandler.piggyLast[char] = os.clock() end -- v147 Piggy Bank: the savings start again
			if (n > 0 or parried > 0) and not def.consumeOnSwing then consume(tool, def, 0.3) end
			if def.slam then fxEvent:FireAllClients("slam", id, root.Position - Vector3.new(0, 2.6, 0), def.range, char) end -- v104 Hammer shockwave
		end
		if (def.windup or 0) > 0 then
			-- heavy swings land a beat after the click (matches the animation); nothing if you died or dropped it meanwhile
			task.delay(def.windup, function()
				if char.Parent and hum.Health > 0 and tool.Parent == char then
					local ok, err = pcall(doHits)
					if not ok then warn("[ItemHandler] swing " .. id .. ": " .. tostring(err)) end
				end
			end)
		else
			doHits()
		end
	elseif phase == "use" then
		if def.kind == "self" then
			startCooldown(key, id, def, player)
			tool:SetAttribute("UsedUp", true) -- one drink / one shield; no double use during the animation
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			task.delay(def.useTime or 0, function()
				if not char.Parent or hum.Health <= 0 then return end
				if id == "EnergyDrink" or def.effect == "energy" then -- [ItemsV2] Turbo Soda
					CombatUtil.setMod(hum, "item_energy", { mult = def.speedMult, jumpMult = def.jumpMult }, def.duration)
					energyFx(root, def.duration)
					fxEvent:FireAllClients("energy", char, def.duration)
				elseif id == "Shield" then
					shieldUp(char, root, def.duration)
					fxEvent:FireAllClients("shield", char, def.duration)
				elseif id == "Feather" then
					featherUp(char, root, def)
				elseif id == "GoldenApple" then
					appleUp(char, def)
				elseif id == "MirrorShield" then -- v112
					mirrorUp(char, def)
				elseif id == "BalloonBunch" then -- v114
					balloonUp(char, root, def, tool)
				elseif id == "Hourglass" then -- v115
					rewindTo(char, root, def)
				elseif id == "GhostPotion" then -- v120
					ghostOn(char, def)
				elseif id == "FishingNet" then -- v132
					ItemHandler.netUp(char, def)
				elseif id == "BubbleTea" then -- v139
					ItemHandler.bobaOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Popsicle" then -- v138
					ItemHandler.popsicleRefill(char, player, tool)
				elseif id == "Lightbulb" then -- v138
					ItemHandler.bulbFlash(char, root, def, knocker)
				elseif id == "ParachutePack" then -- v137
					ItemHandler.chuteArm(char, root, def)
				elseif id == "Bell" then -- v142
					ItemHandler.karmaBell(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Cupcake" then -- v143
					ItemHandler.frostingOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "RollerSkate" then -- v144
					ItemHandler.skateOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "BirthdayCake" then -- v144
					ItemHandler.cakeOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CrystalBall" then -- v145
					char:SetAttribute("SOPForesightUntil", os.clock() + (def.duration or 10))
					fxEvent:FireAllClients("foresight", char, def.duration or 10)
				elseif id == "Lollipop" then -- v147
					ItemHandler.hypnoSpin(char, root, def, knocker)
				elseif id == "Shovel" then -- v149
					ItemHandler.burrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "GlowStick" then -- v149
					ItemHandler.glowOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FoamFinger" then -- v150
					char:SetAttribute("SOPHypeUntil", os.clock() + (def.duration or 10))
					char:SetAttribute("SOPHype", 0)
					fxEvent:FireAllClients("hypeOn", char, def.duration or 10)
				elseif id == "Accordion" then -- v150
					ItemHandler.accordionClap(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "WateringCan" then -- v150
					ItemHandler.beanstalk(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Guitar" then -- v151
					ItemHandler.powerChord(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Wrench" then -- v151
					ItemHandler.wrenchRewire(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CoffeeMug" then -- v154
					char:SetAttribute("SOPCoffeeUntil", os.clock() + (def.duration or 8))
					fxEvent:FireAllClients("coffeeOn", char, def.duration or 8)
				elseif id == "ButterflyNet" then -- v154
					ItemHandler.netSnatch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Tambourine" then -- v154
					ItemHandler.tambourineSkip(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "ChessKnight" then -- v147
					ItemHandler.knightHop(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TopHat" then -- v148
					ItemHandler.hatHide(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Battery" then -- v155
					ItemHandler.staticOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sandwich" then -- v155
					char:SetAttribute("SOPLayersUntil", os.clock() + (def.duration or 15))
					char:SetAttribute("SOPLayers", def.layers or 4)
					char:SetAttribute("SOPLayerAbsorb", def.absorb or 0.35)
					fxEvent:FireAllClients("layersOn", char, def.layers or 4, def.duration or 15)
				elseif id == "CuckooClock" then -- v155
					ItemHandler.cuckooOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Candle" then -- v156
					ItemHandler.lightsOut(char, root, def)
				elseif id == "FireflyJar" then -- v156
					ItemHandler.fireflyBridge(char, root, def)
				elseif id == "HotAirBalloon" then -- v157
					ItemHandler.hotAirOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "IceSkate" then -- v157
					char:SetAttribute("SOPSpinUntil", os.clock() + (def.duration or 2.5))
					char:SetAttribute("SOPSpinRange", def.counterRange or 14)
					char:SetAttribute("SOPSpinMult", def.counterMult or 1.2)
					fxEvent:FireAllClients("pirouette", char, def.duration or 2.5)
				elseif id == "Teapot" then -- v157
					ItemHandler.teaParty(char, root, def, knocker)
				elseif id == "Tuba" then -- v159
					ItemHandler.oomPah(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "RubiksCube" then -- v159
					ItemHandler.cubeShuffle(char, root, def, knocker)
				elseif id == "Kazoo" then -- v159
					ItemHandler.kazooGiggles(char, root, def, knocker)
				elseif id == "HamsterBall" then -- v160
					ItemHandler.hamsterOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Quill" then -- v197
					ItemHandler.quillForge(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Mitten" then -- v197
					ItemHandler.thumbWar(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Frog" then -- v197
					ItemHandler.leapfrog(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Shark" then -- v197
					ItemHandler.sharkFin(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Ukulele" then -- v197
					ItemHandler.islandTime(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Tumbleweed" then -- v197
					ItemHandler.tumbleRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lunchbox" then -- v197
					ItemHandler.snackAttack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hairbrush" then -- v197
					ItemHandler.brushTangle(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Panda" then -- v197
					ItemHandler.pandaMonium(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Owl" then -- v197
					ItemHandler.owlWatch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bagel" then -- v190
					ItemHandler.bagelBounce(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Periscope" then -- v190
					ItemHandler.torpedoRun(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Thermos" then -- v190
					ItemHandler.thermalOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lobster" then -- v190
					ItemHandler.lobsterSnip(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SaltShaker" then -- v188
					ItemHandler.spillSalt(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Walrus" then -- v188
					ItemHandler.blubberOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Wheelbarrow" then -- v188
					ItemHandler.runawayBarrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pancake" then -- v187
					ItemHandler.pancakeRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Snowflake" then -- v187
					ItemHandler.snowflakeStar(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "ServiceBell" then -- v187
					ItemHandler.lastCall(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "OrigamiCrane" then -- v185
					ItemHandler.craneFlock(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Gavel" then -- v185
					ItemHandler.gavelVerdict(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TuningFork" then -- v185
					ItemHandler.tuningResonance(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Castanets" then -- v185
					ItemHandler.castanetsOle(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PaperFan" then -- v185
					ItemHandler.paperLight(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SnowShovel" then -- v184
					ItemHandler.snowPlow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Rollerblade" then -- v184
					ItemHandler.hipCheck(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Gumdrop" then -- v184
					ItemHandler.sweetSpot(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Unicycle" then -- v184
					ItemHandler.tightrope(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Flute" then -- v182
					ItemHandler.melodyLine(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Coconut" then -- v182
					ItemHandler.palmTree(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Waffle" then -- v182
					ItemHandler.shortStack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Taco" then -- v181
					ItemHandler.tooSpicy(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sushi" then -- v181
					ItemHandler.sushiFillet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pretzel" then -- v181
					ItemHandler.pretzelKnot(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bellows" then -- v181
					ItemHandler.bellowsRaspberry(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Snorkel" then -- v179
					ItemHandler.holdBreath(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Joystick" then -- v179
					ItemHandler.mirrorMode(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Acorn" then -- v179
					ItemHandler.acornNuts(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Burger" then -- v179
					ItemHandler.stackAttack(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Raygun" then -- v178
					ItemHandler.polarityRay(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Nunchucks" then -- v178
					ItemHandler.nunchuckFlurry(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Violin" then -- v178
					ItemHandler.violinCrescendo(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Compass" then -- v178
					ItemHandler.compassOff(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pineapple" then -- v178
					ItemHandler.pineConga(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Crown" then -- v176
					ItemHandler.crownKing(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Pinecone" then -- v176
					ItemHandler.pineBurst(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Shuriken" then -- v176
					ItemHandler.ninjaStep(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Didgeridoo" then -- v175
					ItemHandler.didgeRumble(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Trophy" then -- v175
					ItemHandler.trophyFetch(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Scooter" then -- v175
					ItemHandler.scooterOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Abacus" then -- v175
					ItemHandler.abacusLine(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "MagicLamp" then -- v173
					ItemHandler.geniePuppet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Horseshoe" then -- v173
					ItemHandler.luckyStreak(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Trident" then -- v173
					ItemHandler.tridentThrow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Stopwatch" then -- v173
					ItemHandler.timeBank(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hula" then -- v173
					ItemHandler.hulaLoop(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Microphone" then -- v172
					ItemHandler.simonSays(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Hoverboard" then -- v172
					ItemHandler.hoverOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Dynamite" then -- v172
					ItemHandler.fuseChase(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SnowCone" then -- v170
					ItemHandler.snowballEffect(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "CroquetMallet" then -- v170
					ItemHandler.roquet(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FortuneCookie" then -- v170
					ItemHandler.fortune(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PaperLantern" then -- v169
					ItemHandler.lanternOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Banjo" then -- v169
					ItemHandler.banjoString(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "KayakPaddle" then -- v169
					ItemHandler.kayakRoll(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Ladder" then -- v168
					ItemHandler.timber(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Mop" then -- v168
					ItemHandler.sweepUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Chopsticks" then -- v167
					ItemHandler.pluck(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Maracas" then -- v165
					char:SetAttribute("SOPRhythmUntil", os.clock() + (def.duration or 8))
					char:SetAttribute("SOPRhythmT0", os.clock())
					fxEvent:FireAllClients("rhythmOn", char, def.duration or 8, def.beat or 0.6)
				elseif id == "Bagpipes" then -- v165
					ItemHandler.fling(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "FlamingoFloat" then -- v164
					char:SetAttribute("SOPFloatieUntil", os.clock() + (def.duration or 8))
					char:SetAttribute("SOPFloatieSide", def.sideMult or 0.3)
					char:SetAttribute("SOPFloatieLift", def.upLift or 1.1)
					fxEvent:FireAllClients("floatieOn", char, def.duration or 8)
				elseif id == "Snowboard" then -- v164
					ItemHandler.shred(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "TreasureMap" then -- v164
					ItemHandler.treasureHunt(char, root, def)
				elseif id == "Sombrero" then -- v163
					ItemHandler.siesta(char, root, def)
				elseif id == "Harmonica" then -- v163
					ItemHandler.blues(char, root, def, knocker)
				elseif id == "RockingHorse" then -- v163
					ItemHandler.rodeo(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Popcorn" then -- v161
					ItemHandler.popcornOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Xylophone" then -- v161
					ItemHandler.xyloChairs(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Sponge" then -- v135
					ItemHandler.spongeOn(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Anchor" then -- v132
					ItemHandler.anchorOn(char, root, def)
				elseif id == "ChiliPepper" then -- v131
					ItemHandler.spicyOn(char, def)
				elseif id == "SpikedShell" then -- v131
					ItemHandler.shellOut(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "SpringShoes" then -- v126
					springOn(char, root, def, tool)
				elseif id == "Mushroom" then -- v125
					growOn(char, def)
				elseif id == "Whistle" then -- v125
					whistleBlow(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Lantern" then -- v125
					lanternFlash(char, root, def)
				elseif id == "GravityRemote" then -- v122
					gravityRemote(char, root, def)
				elseif id == "MysteryBox" then -- v122
					mysteryOpen(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Umbrella" then -- v121
					umbrellaUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "Bubblegum" then -- v121
					gumUp(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "MagicCarpet" then -- v118
					carpetOn(char, root, def, tool)
				elseif id == "Kite" then -- v118
					kiteOn(char, root, def)
				elseif id == "BeeHive" then -- v117
					beesOut(char, root, def, knocker, player and player.UserId or 0)
				elseif id == "PogoStick" then -- v116
					pogoOn(char, root, def, knocker, tool)
				elseif id == "RocketBoots" then -- v116
					rocketOn(char, root, def, knocker, player and player.UserId or 0, tool)
				end
			end)
			if id == "Shield" or id == "MirrorShield" or id == "PogoStick" or id == "Umbrella" or id == "FishingNet" then -- v132: the net stays up in your hand -- v116: the pogo stays in hand while you ride
				-- the shield stays in hand (raised) while it protects, then it is used up
				tool:SetAttribute("Uses", 0)
				task.delay((def.useTime or 0) + def.duration, function() if tool.Parent then tool:Destroy() end end)
			else
				tool:SetAttribute("Uses", 0)
				task.delay((def.useTime or 0) + 0.25, function() if tool.Parent then tool:Destroy() end end)
			end
		elseif def.kind == "place" then
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local dir = a.dir
			if finite(dir) then
				local f = Vector3.new(dir.X, 0, dir.Z)
				if f.Magnitude > 0.1 then look = f end
			end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if not place(char, root, knocker, player and player.UserId or 0, def, tool, look) then
				if player then fxEvent:FireClient(player, "miss", id, "No ground there") end
				return false
			end
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			consume(tool, def, 0.25)
		elseif def.kind == "pulse" then -- v113 Thunder Drum: a beat after the hit, the shockwave
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			consume(tool, def, (def.windup or 0) + 0.3)
			task.delay(def.windup or 0, function()
				if char.Parent and hum.Health > 0 then
					local ok, err = pcall(drumPulse, char, root, def, knocker, player and player.UserId or 0)
					if not ok then warn("[ItemHandler] drum: " .. tostring(err)) end
				end
			end)
		elseif def.kind == "dash" then -- v121 Jetpack: a blast the way you look (mid-air too)
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			local dir = a.dir
			if not finite(dir) then dir = nil end
			jetDash(char, root, def, dir)
			consume(tool, def, 0.4)
		elseif def.kind == "drill" then -- v126 Drill
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			drillOn(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 1.5) + 0.2)
		elseif def.kind == "confetti" then -- v132 Confetti Cannon: a cone blast in front + recoil on you
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			local aim = look
			if finite(a.dir) and a.dir.Magnitude > 0.5 then aim = a.dir.Unit local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.confettiPop(char, root, def, look, aim, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "vacuum" then -- v126 Leaf Blower: suck, then blow
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			vacuumOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2) + 0.4)
		elseif def.kind == "remote" then -- v123 Teleport Remote: first click drops the beacon, the second beams someone onto it
			if not beacons[char] then
				if not beaconDrop(char, root, def, tool) then
					if player then fxEvent:FireClient(player, "miss", id, "No ground there") end
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
			else
				local okB, why = beaconBeam(char, root, def, tool)
				if not okB then
					if player then fxEvent:FireClient(player, "miss", id, why or "No one in range") end
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				tool:SetAttribute("Uses", 0)
				tool:SetAttribute("UsedUp", true)
				task.delay(0.35, function() if tool.Parent then tool:Destroy() end end)
			end
		elseif def.kind == "yoyo" then -- v122 Yo-Yo: out and back along where you look
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			local dir = a.dir
			if not finite(dir) then dir = nil end
			yoyoThrow(char, root, def, dir, knocker, player and player.UserId or 0)
			consume(tool, def, (def.outTime or 0.2) + (def.backTime or 0.25) + 0.1)
		elseif def.kind == "roll" then -- v120 Bowling Ball
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			bowl(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, 0.3)
		elseif def.kind == "gust" and def.effect == "dryer" then -- v144 Hair Dryer: lifts and floats the first in line
			startCooldown(key, id, def, player, (def.duration or 2.5) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.dryerOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.5) + 0.2)
		elseif def.kind == "gust" and def.effect == "crash" then -- v147 Cymbals: CRASH, everyone near is rattled
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.cymbalCrash(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "foam" then -- v151 Fire Extinguisher: foam shoves them, the kick shoves you
			startCooldown(key, id, def, player, (def.duration or 2.5) + (def.cooldown or 1))
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.foamOn(char, root, def, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.5) + 0.3)
		elseif def.kind == "gust" and def.effect == "tsunami" then -- v154 Seashell: a wave that surfs everyone along
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f2 = Vector3.new(a.dir.X, 0, a.dir.Z) if f2.Magnitude > 0.1 then look = f2 end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.tsunami(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "vac" then -- v148 Vacuum: hoover up traps and shots, then spit the junk
			startCooldown(key, id, def, player, (def.duration or 2.2) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.vacuumOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 2.2) + 0.3)
		elseif def.kind == "gust" and def.effect == "hose" then -- v142 Water Gun: a stream that builds pressure
			startCooldown(key, id, def, player, (def.duration or 3) + (def.cooldown or 1))
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			ItemHandler.hoseOn(char, root, def, look, knocker, player and player.UserId or 0)
			consume(tool, def, (def.duration or 3) + 0.2)
		elseif def.kind == "gust" and (def.effect == "sneeze" or def.effect == "wave") then -- v139 Spray Can / Trumpet
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("use", id, char)
			if def.effect == "sneeze" then ItemHandler.sprayOut(char, root, def, look, knocker, player and player.UserId or 0)
			else ItemHandler.trumpetWave(char, root, def, knocker, player and player.UserId or 0) end
			consume(tool, def, 0.4)
		elseif def.kind == "gust" and def.effect == "fear" then -- v118 Megaphone: BOO! everyone in the cone runs away
			startCooldown(key, id, def, player)
			local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			if finite(a.dir) then local f = Vector3.new(a.dir.X, 0, a.dir.Z) if f.Magnitude > 0.1 then look = f end end
			look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			fxEvent:FireAllClients("shout", char, root.Position, look, def.range or 24)
			local cosA = math.cos(math.rad(def.coneDeg or 35))
			for _, t in ipairs(CombatUtil.inRadius(root.Position, char, def.range or 24)) do
				local d = t.root.Position - root.Position
				local fl = Vector3.new(d.X, 0, d.Z)
				if fl.Magnitude > 0.5 and fl.Unit:Dot(look) >= cosA and math.abs(d.Y) < 10 then
					if CombatUtil.isProtected(t.model) then
						fxEvent:FireAllClients("block", t.root.Position, t.model)
					else
						fearOn(t, fl.Unit, def, knocker)
					end
				end
			end
			consume(tool, def, 0.3)
		elseif def.kind == "gust" then -- v111 Wind Fan: a few seconds of wind out of the front
			startCooldown(key, id, def, player, def.duration + (def.cooldown or 0.5))
			local fixed = nil
			if isBot and finite(a.dir) then -- bots point it once (a player turns with the camera while it blows)
				local f = Vector3.new(a.dir.X, 0, a.dir.Z)
				if f.Magnitude > 0.1 then fixed = f.Unit end
			end
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			gust(char, root, tool, def, knocker, player and player.UserId or 0, fixed)
			consume(tool, def, def.duration + 0.1)
			if isBot then task.delay(def.duration, function() if char.Parent and tool.Parent == char then botAnim(char, def.anims.idle, def.anims.use) end end) end
		elseif def.kind == "target" then
			local head = char:FindFirstChild("Head") or root
			local dir = a.dir
			if not finite(dir) or dir.Magnitude < 0.5 then dir = root.CFrame.LookVector end
			local e = pickTarget(char, head.Position, dir.Unit, def.range, def.coneDeg)
			if not e then
				if player then fxEvent:FireClient(player, "miss", id, def.effect and "No one in range" or nil) end
				return false
			end
			if def.effect == "sunbeam" then -- v131 Magnifying Glass: lock on, heat up, POP
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.sunbeam(char, e, def, knocker, player and player.UserId or 0)
				consume(tool, def, (def.heatTime or 1.3) + 0.2)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "ufo" then -- v135 UFO: beam them up and fly them the way you face
				if CombatUtil.isProtected(e.model) or (e.model:GetAttribute("SOPUfoUntil") or 0) > os.clock() then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return true
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.ufoAbduct(char, root, e, def, knocker, tool)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "earworm" then -- v149 Saxophone: a contagious earworm
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				fxEvent:FireAllClients("saxRiff", char, e.model)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					ItemHandler.earworm(e, def, knocker, char, player and player.UserId or 0)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "prey" or def.effect == "mail" then -- v152 Pumpkin (your prey) / Mailbox (return to sender)
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				elseif def.effect == "prey" then
					ItemHandler.preyBy = ItemHandler.preyBy or setmetatable({}, { __mode = "k" })
					ItemHandler.preyBy[e.model] = char
					e.model:SetAttribute("SOPPreyUntil", os.clock() + (def.duration or 6))
					e.model:SetAttribute("SOPPreyMult", def.mult or 1.6)
					if knocker then KnockTag:tag(e.model, knocker) end
					fxEvent:FireAllClients("preyOn", e.model, def.duration or 6, char)
					stats.hits += 1
				else
					ItemHandler.mailBack(e, def, knocker, char)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "hex" then -- v147 Magic Wand: backfire hex
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					ItemHandler.hexOn(e.model, def, knocker, char)
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "mark" then -- v148 Spyglass: spotted from afar
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					e.model:SetAttribute("SOPMarkedUntil", os.clock() + (def.duration or 8))
					e.model:SetAttribute("SOPMarkMult", def.mult or 1.4)
					if knocker then KnockTag:tag(e.model, knocker) end
					fxEvent:FireAllClients("marked", e.model, def.duration or 8, char)
					stats.hits += 1
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "grab" then -- v128 Plunger: suction on, hoist them over your head, throw them
				if CombatUtil.isProtected(e.model) or (e.model:GetAttribute("SOPGrabbedUntil") or 0) > os.clock() then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return true
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				ItemHandler.plungerGrab(char, root, e, def, knocker, player and player.UserId or 0, dir.Unit)
				consume(tool, def, (def.holdTime or 0.7) + 0.2)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if def.effect == "zap" then -- v112 Lightning Staff: strikes and chains (each link checks its own Shield)
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				fxEvent:FireAllClients("use", id, char)
				local tip = tool:FindFirstChild("LightningStaff_Bolt") or head
				zapChain(char, tip.Position, e, def, knocker, player and player.UserId or 0)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "anvil" then -- v117 Anvil: a shadow, then it drops on that spot
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local spot = e.root.Position
				local g = groundUnderAny(e.model, spot, 40)
				spot = g and g.Position or (spot - Vector3.new(0, 3, 0))
				fxEvent:FireAllClients("anvilWarn", spot, def.delay or 0.9, def.radius or 4)
				local ownerId = player and player.UserId or 0
				task.delay(def.delay or 0.9, function()
					local ok, err = pcall(anvilDrop, spot, def, char, knocker, ownerId)
					if not ok then warn("[ItemHandler] anvil: " .. tostring(err)) end
				end)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "freeze" then -- v115 Freeze Ray
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local tip = tool:FindFirstChild("RodTip", true)
				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) and Defs.VERSION and Defs.VERSION >= 300 then -- [ItemsV2] shielded = fizzle, zap kept
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					if player then fxEvent:FireClient(player, "miss", id, "Blocked by a shield") end
					return false
				end
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					freezeOn(e.model, def)
					if knocker then KnockTag:tag(e.model, knocker) end
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "shrink" then -- v113 Shrink Ray
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local tip = tool:FindFirstChild("RodTip", true)
				fxEvent:FireAllClients("ray", id, tip and tip.WorldPosition or head.Position, e.root.Position, char)
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
				else
					shrinkOn(e.model, def)
					if knocker then KnockTag:tag(e.model, knocker) end
				end
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			elseif def.effect == "magnet" then -- v112 Magnet: yank + steal their item
				if CombatUtil.isProtected(e.model) then
					fxEvent:FireAllClients("block", e.root.Position, e.model)
					startCooldown(key, id, def, player)
					return false
				end
				startCooldown(key, id, def, player)
				if isBot then botAnim(char, def.anims.use, def.anims.idle) end
				local toMe = root.Position - e.root.Position
				push(e.root, Vector3.new(toMe.X, 0, toMe.Z), def.yank or 18, def.lift or 0.3, knocker)
				local stolen = magnetSteal(char, e.model)
				fxEvent:FireAllClients("magnet", id, char, e.model, stolen)
				fxEvent:FireAllClients("hit", id, e.root.Position, e.model, player and player.UserId or 0, def.yank or 18)
				consume(tool, def, 0.3)
				stats.uses += 1
				if player then usedEvent:FireClient(player, id, root.Position) end
				return true
			end
			if CombatUtil.isProtected(e.model) then
				fxEvent:FireAllClients("block", e.root.Position, e.model)
				startCooldown(key, id, def, player)
				return false
			end
			startCooldown(key, id, def, player)
			if isBot then botAnim(char, def.anims.use, def.anims.idle) end
			local myCF, theirCF = root.CFrame, e.root.CFrame
			local myPos, theirPos = myCF.Position, theirCF.Position
			root.CFrame = CFrame.new(theirPos + Vector3.new(0, 3, 0)) * myCF.Rotation
			e.root.CFrame = CFrame.new(myPos + Vector3.new(0, 3, 0)) * theirCF.Rotation
			root.AssemblyLinearVelocity = Vector3.zero
			e.root.AssemblyLinearVelocity = Vector3.zero
			KnockTag:tag(e.model, knocker) -- swapping someone onto a crumbling pillar counts as your knock
			fxEvent:FireAllClients("swap", myPos, theirPos, char, e.model)
			consume(tool, def, 0.3)
		else
			return false
		end
	else
		return false
	end
	stats.uses += 1
	SSS:SetAttribute("ItemUsesTotal", stats.uses)
	SSS:SetAttribute("ItemHitsTotal", stats.hits)
	if player then usedEvent:FireClient(player, id, root.Position) end
	return true
end
ItemHandler.perform = perform

actionEvent.OnServerEvent:Connect(function(player, id, a)
	if not AntiCheat:isSane(player) then return end
	if not AntiCheat:rateLimit(player, "ItemAction", 14, 1) then return end
	if type(id) ~= "string" or not Defs.Items[id] or type(a) ~= "table" then return end
	if type(a.phase) ~= "string" then return end
	if not player:GetAttribute("InRound") or player:GetAttribute("RoundFrozen") then return end -- v58: nothing before GO!
	local char = player.Character
	if not char then return end
	local ok, e = pcall(perform, player.UserId, player, char, player, id, a)
	if not ok then warn("[ItemHandler] " .. player.Name .. " " .. id .. ": " .. tostring(e)) end
	-- v110: a shot the server didn't take (cooldown race, shot cap, tool gone...) is taken back on the shooter's screen
	-- too, instead of a phantom arrow that flies but can't hit anything
	if a.phase == "fire" and not (ok and e == true) and type(a.nonce) == "number" then
		fxEvent:FireClient(player, "refused", id, a.nonce)
	end
end)

-- bots use their held item through the same perform(): BotUseItem:Invoke(model, id, actionTable)
local botUse = SSS:FindFirstChild("BotUseItem")
if not botUse then
	botUse = Instance.new("BindableFunction")
	botUse.Name = "BotUseItem"
	botUse.Parent = SSS
end
botUse.OnInvoke = function(model, id, a)
	if typeof(model) ~= "Instance" or not model:IsA("Model") or not model:GetAttribute("IsBot") then return false end
	local bots = Workspace:FindFirstChild("Bots")
	if not bots or model.Parent ~= bots or model:GetAttribute("Frozen") then return false end -- nothing before GO!
	if type(id) ~= "string" or not Defs.Items[id] then return false end
	if type(a) ~= "table" then a = { phase = (Defs.Items[id].kind == "melee") and "swing" or "use" } end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local ok, used = pcall(perform, model, nil, model, model, id, a)
	if not ok then warn("[ItemHandler] bot " .. id .. ": " .. tostring(used)) end
	return ok and used == true
end


-- v101: the Bow and Slingshot are held in the LEFT hand (the right hand draws the string). The tool's visuals hang off an
-- invisible HoldRoot: at rest it is welded to the Handle (HandleHold); while the tool sits in a character it is welded to
-- the left hand's grip instead (replicates to everyone; works for R15, R6 kit morphs and bots).
local function leftHandOf(char)
	local hand = char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")
	if not hand or not hand:IsA("BasePart") then return nil end
	local att = hand:FindFirstChild("LeftGripAttachment")
	local pos = (att and att:IsA("Attachment")) and att.Position
		or (hand.Name == "LeftHand" and Vector3.new(0, -0.15, 0) or Vector3.new(0, -1, 0))
	return hand, pos
end
local lhConns = setmetatable({}, { __mode = "k" }) -- [tool] = the hand-swap watcher
local setLeftHold
function setLeftHold(tool, char)
	if lhConns[tool] then lhConns[tool]:Disconnect() lhConns[tool] = nil end
	local root = tool:FindFirstChild("HoldRoot")
	if not root or not root:IsA("BasePart") then return end
	local hw = root:FindFirstChild("HandleHold")
	local lw = root:FindFirstChild("LeftHold")
	if char then
		local hand, pos = leftHandOf(char)
		if not hand then -- no left hand (odd morph): keep it on the Handle instead of letting it fall
			if lw then lw:Destroy() end
			if hw then hw.Enabled = true end
			return
		end
		local id = Defs.idForTool(tool)
		local d = id and Defs.Items[id]
		local cant = (d and d.leftHold and d.leftHold.cant) or 0
		if not lw then lw = Instance.new("Weld") lw.Name = "LeftHold" end
		lw.Part0 = hand
		lw.Part1 = root
		lw.C0 = CFrame.new(pos) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(cant))
		lw.C1 = CFrame.new()
		lw.Parent = root
		if hw then hw.Enabled = false end
		-- v105: if the arm is swapped out while held (a morph rebuilding limbs), re-seat it on the new hand
		local conn
		local sig = hand.AncestryChanged -- (the lune harness mock has no AncestryChanged)
		if sig then conn = sig:Connect(function()
			if hand:IsDescendantOf(char) then return end
			conn:Disconnect()
			task.defer(function()
				if tool.Parent == char then setLeftHold(tool, char) else setLeftHold(tool, nil) end
			end)
		end) lhConns[tool] = conn end
	else
		if lw then lw:Destroy() end
		if hw then hw.Enabled = true end
	end
end
local function watchLeftHold(char)
	local function isLH(c) return c:IsA("Tool") and c:GetAttribute("LeftHold") == true end
	char.ChildAdded:Connect(function(c) if isLH(c) then setLeftHold(c, char) end end)
	char.ChildRemoved:Connect(function(c) if isLH(c) then setLeftHold(c, nil) end end)
	for _, c in ipairs(char:GetChildren()) do if isLH(c) then setLeftHold(c, char) end end
end
local function watchPlayer(p)
	p.CharacterAdded:Connect(watchLeftHold)
	if p.Character then watchLeftHold(p.Character) end
end
Players.PlayerAdded:Connect(watchPlayer)
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
ItemHandler.setLeftHold = setLeftHold

-- bots: hold the equipped item with its idle animation
task.spawn(function()
	local bots = Workspace:WaitForChild("Bots", 600)
	if not bots then return end
	local function hook(m)
		if not m:IsA("Model") then return end
		watchLeftHold(m)
		m.ChildAdded:Connect(function(c)
			local id = c:IsA("Tool") and Defs.idForTool(c)
			if id then
				local d = Defs.Items[id]
				task.defer(function() if c.Parent == m then botStopAll(m) botAnim(m, d.anims.equip) botAnim(m, d.anims.idle) end end)
			end
		end)
		m.ChildRemoved:Connect(function(c) if c:IsA("Tool") then botStopAll(m) end end)
	end
	for _, m in ipairs(bots:GetChildren()) do hook(m) end
	bots.ChildAdded:Connect(hook)
	bots.ChildRemoved:Connect(function(m) lastUse[m] = nil chargeStart[m] = nil swingCount[m] = nil botTracks[m] = nil end)
end)

-- v59: cooldowns start fresh each round; projectiles in flight end with the round
task.spawn(function()
	local rse = SSS:WaitForChild("RoundStateEvent", 30)
	if rse then rse.Event:Connect(function(s)
		if s == "RoundStart" or s == "Intermission" then
			ItemHandler.roundGen = (ItemHandler.roundGen or 0) + 1 -- v139: timed effects (sneezes, boba, waves, chutes, sponges) stop with the round
			table.clear(ItemHandler.bobas or {}) table.clear(ItemHandler.sponges or {}) table.clear(ItemHandler.chutes or {})
			-- v108: tell every screen the shots in flight are over too (a boomerang or fishing line could hang on otherwise)
			for id, pr in pairs(active) do pcall(function() fxEvent:FireAllClients("projEnd", id, pr.prev, Vector3.new(0, 1, 0), "expire") end) end
			table.clear(lastUse) table.clear(chargeStart) table.clear(active) table.clear(smokes)
			-- v111: gravity wells, grapples and gusts end with the round too
			for _, w in ipairs(wells) do for _, bv in pairs(w.bvs) do pcall(function() bv:Destroy() end) end end
			table.clear(wells)
			for _, g in pairs(grapples) do pcall(function() g.bv:Destroy() end) end
			table.clear(grapples)
			table.clear(gustTok)
			table.clear(portals) -- v112 (their models go with the placed list)
			for _, l in pairs(lassos) do if l.bv then pcall(function() l.bv:Destroy() end) end end
			table.clear(lassos) table.clear(glues) -- v113
			for c in pairs(balloons) do pcall(balloonEnd, c, true) end -- v114
			table.clear(pogos) for c, r in pairs(rockets) do pcall(rocketEnd, c, r) end -- v116
			for _, b in ipairs(bees) do pcall(function() b.model:Destroy() end) end table.clear(bees) -- v117
			for _, b in ipairs(balls) do pcall(function() b.model:Destroy() end) end table.clear(balls) -- v120
			for _, pt in ipairs(potatoes) do pcall(function() pt.model:Destroy() end) end table.clear(potatoes)
			for c in pairs(ghosts) do pcall(ghostOff, c) end
			for c in pairs(ItemHandler.floaties) do pcall(floatyOff, c) end -- v122
			for c in pairs(ItemHandler.springs) do pcall(springEnd, c) end -- v126
			for _, g in ipairs(ItemHandler.caltrops) do for _, sp in ipairs(g.spikes) do pcall(function() sp.model:Destroy() end) end end table.clear(ItemHandler.caltrops) -- v123
			for c, b in pairs(ItemHandler.beacons) do pcall(function() b.model:Destroy() end) end table.clear(ItemHandler.beacons)
			for c in pairs(ItemHandler.umbrellas) do pcall(umbrellaEnd, c) end for c in pairs(ItemHandler.gums) do pcall(gumPop, c) end -- v121
			for _, d in ipairs(ItemHandler.domes) do pcall(function() d.model:Destroy() end) end table.clear(ItemHandler.domes) table.clear(ItemHandler.jets)
			for c, cp in pairs(carpets) do pcall(carpetEnd, c, cp) end for c, k in pairs(kites) do pcall(function() local o = k.root:FindFirstChild("SOPKite") if o then o:Destroy() end end) end table.clear(kites) -- v118
			for _, e in ipairs(placed) do if e.model.Parent then e.model:Destroy() end end
			table.clear(placed)
		end
	end) end
end)
Players.PlayerRemoving:Connect(function(p) lastUse[p.UserId] = nil chargeStart[p.UserId] = nil swingCount[p.UserId] = nil end)

ItemHandler.stats = stats
ItemHandler.active = active
_G.SOPItemHandler = ItemHandler -- harness / live-smoke handle (read only)
