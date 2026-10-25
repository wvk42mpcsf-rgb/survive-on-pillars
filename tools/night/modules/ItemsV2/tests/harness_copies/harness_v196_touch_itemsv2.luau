-- ItemsV2 copy (lane C2, Oct 14 2026): identical to harness_v196_touch.luau except the aimed-item floor is 4 (the 14-item roster has 4 charge/throw items; was 40 of 326).
-- harness_v196_touch.luau (Tab, v196 touch aim). Runs the REAL AimInput + AimController + Ballistics + ItemDefs in a
-- small mock world (camera with a real projection, a floor at y=0, one bot) and plays the inputs a player makes:
-- touch tap, touch hold-drag-release, a camera drag, the joystick corner, gamepad R2, PC mouse. The "client" glue below
-- copies ItemClient's onDown/onUp/fire path (aim:begin / aim:release -> ItemAction:FireServer phase "fire"), and the
-- fired shot is flown with the server's charge clamp + Ballistics to check it reaches the aimed point.
-- args: [srcdir]
local fs = require("@lune/fs"); local roblox = require("@lune/roblox"); local process = require("@lune/process"); local luau = require("@lune/luau")
local V3, V2, CF, Enum = roblox.Vector3, roblox.Vector2, roblox.CFrame, roblox.Enum
local SRC = (process.args[1] or "/tmp/v196/src") .. "/"
local function s(n) return fs.readFile(SRC .. n .. ".lua") end
local FAILS = 0
local function check(c, m) if c then print("PASS", m) else FAILS += 1 print("FAIL", m) end return c end

local NOW = 100
local fakeOs = setmetatable({ clock = function() return NOW end }, { __index = os })
local function signal() local hs = {} return { Connect = function(_, f) table.insert(hs, f) return { Disconnect = function() end } end, fire = function(...) for _, f in ipairs(hs) do f(...) end end } end

-- permissive mock instance (beam / attachments / ring)
local function mockInst() return setmetatable({}, { __index = function(t, k) if k == "FindFirstChild" then return function() return nil end end return nil end }) end

-- world: camera, floor y=0, bot
local VP = V2.new(1024, 768)
local camera = { FieldOfView = 70, ViewportSize = VP, CameraType = Enum.CameraType.Custom }
local function setCam(pos, at) -- explicit basis (CFrame.lookAt is unreliable in this runtime)
	local look = (at - pos).Unit
	local right = look:Cross(V3.new(0, 1, 0)).Unit
	local up = right:Cross(look).Unit
	camera.CFrame = CF.fromMatrix(pos, right, up, -look)
end
setCam(V3.new(0, 14, 16), V3.new(0, 4, -30))
function camera.ViewportPointToRay(self, x, y)
	local th = math.tan(math.rad(self.FieldOfView) / 2)
	local asp = VP.X / VP.Y
	local nx = (x / VP.X) * 2 - 1
	local ny = 1 - (y / VP.Y) * 2
	local d = self.CFrame.RightVector * (nx * th * asp) + self.CFrame.UpVector * (ny * th) + self.CFrame.LookVector
	return { Origin = self.CFrame.Position, Direction = d.Unit }
end
local function project(p) -- world -> screen
	local cf = camera.CFrame
	local rel = cf:PointToObjectSpace(p)
	local th = math.tan(math.rad(camera.FieldOfView) / 2)
	local asp = VP.X / VP.Y
	local nx = (rel.X / -rel.Z) / (th * asp)
	local ny = (rel.Y / -rel.Z) / th
	return V2.new((nx + 1) / 2 * VP.X, (1 - ny) / 2 * VP.Y)
end

local botModel, botRoot, botHum
local function mkBot(pos)
	botHum = { Health = 100, ClassName = "Humanoid" }
	botRoot = { Name = "HumanoidRootPart", Position = pos }
	botModel = { Name = "Bot", ClassName = "Model" }
	function botModel:FindFirstChild(n) if n == "HumanoidRootPart" then return botRoot end return nil end
	function botModel:FindFirstChildOfClass(c) if c == "Humanoid" then return botHum end return nil end
	function botRoot:FindFirstAncestorOfClass(c) if c == "Model" then return botModel end return nil end
	function botRoot:IsDescendantOf(m) return m == botModel end
end
local floorPart = { Name = "Floor" }
function floorPart:FindFirstAncestorOfClass() return nil end
function floorPart:IsDescendantOf() return false end

local myRoot = { Name = "HumanoidRootPart", Position = V3.new(0, 3, 8), CFrame = CF.new(0, 3, 8) }
local myHum = { Health = 100, AutoRotate = true, CameraOffset = V3.zero }
local myChar = { Name = "Me" }
function myChar:FindFirstChild(n) if n == "HumanoidRootPart" then return myRoot end return nil end
function myChar:FindFirstChildOfClass(c) if c == "Humanoid" then return myHum end return nil end

local function raySphere(o, d, c, r)
	local f = o - c
	local a = d:Dot(d); local b = 2 * f:Dot(d); local cc = f:Dot(f) - r * r
	local disc = b * b - 4 * a * cc
	if disc < 0 then return nil end
	local t = (-b - math.sqrt(disc)) / (2 * a)
	if t >= 0 and t <= 1 then return t end
	return nil
end
local Workspace = { CurrentCamera = camera, Terrain = mockInst() }
function Workspace:Raycast(o, d, _params)
	local best, inst, n = 2, nil, nil
	if botRoot and botHum.Health > 0 then local t = raySphere(o, d, botRoot.Position, 1.6) if t and t < best then best, inst = t, botRoot n = (o + d * t - botRoot.Position).Unit end end
	if d.Y < 0 and o.Y > 0 then local t = -o.Y / d.Y if t <= 1 and t < best then best, inst, n = t, floorPart, V3.new(0, 1, 0) end end
	if not inst then return nil end
	return { Position = o + d * best, Instance = inst, Normal = n }
end
local bots = { GetChildren = function() return { botModel } end }
function Workspace:FindFirstChild(n) if n == "Bots" then return bots end return nil end

local UISs = { TouchEnabled = true, MouseEnabled = false, MouseBehavior = Enum.MouseBehavior.Default, last = Enum.UserInputType.Touch, mouse = V2.new(0, 0) }
local UIS = { InputBegan = signal(), InputChanged = signal(), InputEnded = signal() }
setmetatable(UIS, { __index = function(_, k) return UISs[k] end })
function UIS:GetLastInputType() return UISs.last end
function UIS:GetMouseLocation() return UISs.mouse end
local LocalPlayer = { Character = myChar }
local Players = { LocalPlayer = LocalPlayer, GetPlayers = function() return { LocalPlayer } end }
local TweenService = { Create = function() return { Play = function() end, Cancel = function() end } end }
local services = { Players = Players, Workspace = Workspace, UserInputService = UIS, TweenService = TweenService }
local fakeGame = { GetService = function(_, n) return services[n] end }

local function load(name, extra)
	local env = setmetatable(extra or {}, { __index = function(_, k)
		if k == "game" then return fakeGame elseif k == "workspace" then return Workspace elseif k == "os" then return fakeOs end
		return roblox[k] or _G[k] end })
	for _, k in ipairs({ "Vector3", "Vector2", "CFrame", "Color3", "Enum", "ColorSequence", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "UDim2", "UDim", "TweenInfo", "BrickColor" }) do env[k] = roblox[k] end
	env.game, env.workspace, env.os = fakeGame, Workspace, fakeOs
	env.Instance = { new = function() return mockInst() end }
	env.TweenInfo = env.TweenInfo or { new = function() return {} end }
	env.RaycastParams = { new = function() return {} end }
	return luau.load(s(name), { environment = env, injectGlobals = true, debugName = name })()
end
local Ballistics = load("ReplicatedStorage.ItemSystem.Ballistics")
local Defs = load("ReplicatedStorage.ItemSystem.ItemDefs")
local AimController = load("ReplicatedStorage.ItemSystem.AimController", { script = { Parent = { WaitForChild = function() return "Ballistics" end } }, require = function() return Ballistics end })
local AimInput = load("ReplicatedStorage.ItemSystem.AimInput")

-- ===== the ItemClient glue (same calls as ItemClient onDown / onUp / fire) =====
local sent, frozen = {}, {}
local cur
local function aimOrigin() return myRoot.Position + V3.new(0, 1.5, 0) end
local function equip(id) cur = { id = id, def = Defs.Items[id], hum = myHum } cur.aim = AimController.new(cur.def, aimOrigin) end
local function onDown()
	if not cur or not cur.aim then return end
	if cur.aim.charging then return end
	cur.aim:begin()
	cur.startAt = NOW
	table.insert(sent, { phase = "start" })
end
local function onUp()
	if not cur or not cur.aim or not cur.aim.charging then return end
	local origin, dir, charge = cur.aim:release()
	if origin then table.insert(sent, { phase = "fire", origin = origin, dir = dir, charge = charge, held = NOW - cur.startAt }) end
end
local ai = AimInput.new({
	uis = UIS, camera = function() return camera end, clock = function() return NOW end, AimController = AimController,
	def = function() return cur and cur.def end,
	active = function() return cur ~= nil and cur.aim ~= nil and cur.hum.Health > 0 end,
	charging = function() return cur ~= nil and cur.aim ~= nil and cur.aim.charging == true end,
	down = onDown, up = onUp, freeze = function(on) table.insert(frozen, on) end, menuOpen = function() return false end,
})
local function touchObj(p) return { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown, Position = V3.new(p.X, p.Y, 0) } end
local function advance(dt) local steps = math.max(1, math.floor(dt / (1 / 60) + 0.5)) for _ = 1, steps do NOW += dt / steps ai:step() if cur and cur.aim and cur.aim.charging then cur.aim:update() end end end
local function lastFire() for i = #sent, 1, -1 do if sent[i].phase == "fire" then return sent[i] end end return nil end
local function nFires() local n = 0 for _, e in ipairs(sent) do if e.phase == "fire" then n += 1 end end return n end

-- fly the shot like the server does (charge clamped by how long it was held)
local function fly(f, def, target)
	local maxCharge = math.clamp(f.held / def.chargeTime + 0.2, 0, 1)
	local charge = math.clamp(f.charge, def.minCharge or 0, math.max(def.minCharge or 0, maxCharge))
	local speed = Ballistics.speedFor(def.proj, charge)
	local v0 = f.dir.Unit * speed
	local best, land = math.huge, nil
	local t, prev = 0, f.origin
	while t <= (def.proj.life or 3) do
		local p = Ballistics.position(f.origin, v0, def.proj.gravity or 0, t)
		local d = (p - target).Magnitude
		if d < best then best = d end
		if p.Y <= 0 and prev.Y > 0 and not land then land = p end
		prev = p
		t += 1 / 240
	end
	return best, land, charge
end
local function yawErr(dir, a, b)
	local want = V3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	local got = V3.new(dir.X, 0, dir.Z).Unit
	return math.deg(math.acos(math.clamp(want:Dot(got), -1, 1)))
end

-- pick items
local aimed, straightId, arcId = {}, nil, nil
for id, d in pairs(Defs.Items) do
	if (d.kind == "charge" or d.kind == "throw") and d.proj then
		table.insert(aimed, id)
	end
end
table.sort(aimed, function(a, b) return tostring(a) < tostring(b) end)
for _, id in ipairs(aimed) do
	local d = Defs.Items[id]
	if not d.proj.path and (d.proj.gravity or 0) > 1e-3 and (d.proj.assist or 1) >= 0.95 and not straightId and string.find(string.lower(d.tool or ""), "bow") then straightId = id end
	if not d.proj.path and (d.proj.gravity or 0) > 20 and (d.proj.assist or 1) < 0.7 and not arcId then arcId = id end
end
straightId = straightId or aimed[1]
print("aimed items:", #aimed, "bow-like:", Defs.Items[straightId].tool, "arc:", arcId and Defs.Items[arcId].tool)
check(#aimed >= 4, "found the aimed (charge / throw) items: " .. #aimed)

-- ===== T1 touch TAP on the bot (bow) =====
mkBot(V3.new(4, 3, -32))
equip(straightId)
do
	sent = {}
	local p = project(botRoot.Position)
	local t = touchObj(p)
	UIS.InputBegan.fire(t, false)
	advance(0.08)
	UIS.InputEnded.fire(t, false)
	local f = lastFire()
	check(f ~= nil and nFires() == 1, "touch tap: exactly one fire sent (" .. Defs.Items[straightId].tool .. ")")
	if f then
		local miss = fly(f, cur.def, botRoot.Position)
		check(miss < 1.6, string.format("touch tap on the bot 40 studs away hits it (closest %.2f studs)", miss))
		check(yawErr(f.dir, f.origin, botRoot.Position) < 1, "touch tap: shot leaves toward the tapped bot")
	end
	check(#frozen == 0, "touch tap: camera never frozen")
	check(not AimController.hasOverride(), "touch tap: aim override cleared")
end

-- ===== T2 touch TAP every aimed item at a bot 22 studs away (tap = minimum power) =====
mkBot(V3.new(-3, 3, -14))
do
	local bad = {}
	local hits, total = 0, 0
	for _, id in ipairs(aimed) do
		equip(id)
		sent = {}
		NOW += 30
		local t = touchObj(project(botRoot.Position))
		UIS.InputBegan.fire(t, false)
		advance(0.06)
		UIS.InputEnded.fire(t, false)
		local f = lastFire()
		local d = cur.def
		if not f then table.insert(bad, d.tool .. ":nofire")
		else
			total += 1
			local miss = fly(f, d, botRoot.Position)
			local yaw = yawErr(f.dir, f.origin, botRoot.Position)
			if d.proj.path then
				if yaw > 3 then table.insert(bad, d.tool .. ":yaw" .. math.floor(yaw)) end
			else
				local reach = Ballistics.solve(f.origin, botRoot.Position, Ballistics.speedFor(d.proj, math.max(d.minCharge or 0, f.charge)), d.proj.gravity or 0)
				if reach and miss > 2 then table.insert(bad, string.format("%s:miss%.1f", d.tool, miss)) end
				if yaw > 1.5 then table.insert(bad, d.tool .. ":yaw" .. math.floor(yaw)) end
				if miss < 2 then hits += 1 end
			end
		end
	end
	print("tap-at-22 hits:", hits, "of", total, "bad:", table.concat(bad, ", "))
	check(#bad == 0, "touch tap: every aimed item fires toward the tapped bot, and lands on it whenever its tap power can reach")
end

-- ===== T3 touch HOLD, drag onto the bot, release (bow + arc item) =====
for _, id in ipairs({ straightId, arcId }) do
	if id then
		mkBot(V3.new(10, 3, -28))
		equip(id)
		sent, frozen = {}, {}
		NOW += 30
		local start = V2.new(700, 300)
		local t = touchObj(start)
		UIS.InputBegan.fire(t, false)
		advance(0.25)
		check(cur.aim.charging == true, Defs.Items[id].tool .. ": hold a finger still -> the aim (arc + ring) starts")
		check(frozen[1] == true, Defs.Items[id].tool .. ": camera holds its angle while the finger aims")
		local target = project(botRoot.Position)
		for k = 1, 10 do
			local p = start:Lerp(target, k / 10)
			t.Position = V3.new(p.X, p.Y, 0)
			UIS.InputChanged.fire(t, false)
			advance(0.05)
		end
		local o, dir = cur.aim:update()
		check(dir ~= nil and yawErr(dir, o, botRoot.Position) < 1, Defs.Items[id].tool .. ": the arc follows the finger onto the bot")
		advance(0.6)
		UIS.InputEnded.fire(t, false)
		local f = lastFire()
		check(f ~= nil and nFires() == 1, Defs.Items[id].tool .. ": let go -> one fire sent")
		if f then
			local miss, land, ch = fly(f, cur.def, botRoot.Position)
			local d = cur.def
			if (d.proj.assist or 1) >= 0.95 then
				check(miss < 1.6, string.format("%s: hold-drag-release hits the bot (closest %.2f, charge %.2f)", d.tool, miss, ch))
			else
				check(yawErr(f.dir, f.origin, botRoot.Position) < 1, string.format("%s: arc item thrown at the bot's line (lands %.1f studs from it, real drop by design)", d.tool, land and (V3.new(land.X, 0, land.Z) - V3.new(botRoot.Position.X, 0, botRoot.Position.Z)).Magnitude or -1))
			end
		end
		check(frozen[#frozen] == false, Defs.Items[id].tool .. ": camera released after the shot")
	end
end

-- ===== T4 camera drag never fires; joystick corner and GUI taps are ignored =====
do
	equip(straightId)
	sent, frozen = {}, {}
	NOW += 30
	local t = touchObj(V2.new(700, 300))
	UIS.InputBegan.fire(t, false)
	t.Position = V3.new(760, 310, 0) UIS.InputChanged.fire(t, false)
	advance(0.4)
	t.Position = V3.new(860, 330, 0) UIS.InputChanged.fire(t, false)
	UIS.InputEnded.fire(t, false)
	check(nFires() == 0 and #frozen == 0 and not cur.aim.charging, "camera drag (finger moving at once): no fire, camera not frozen")
	local js = touchObj(V2.new(120, 650))
	UIS.InputBegan.fire(js, false) advance(0.5) UIS.InputEnded.fire(js, false)
	check(nFires() == 0, "thumbstick corner (bottom-left) never aims or fires")
	local gb = touchObj(V2.new(980, 700))
	UIS.InputBegan.fire(gb, true) advance(0.5) UIS.InputEnded.fire(gb, true)
	check(nFires() == 0, "touch on a button / hotbar / jump (gameProcessed) never aims or fires")
	-- a thumbstick finger held while another finger taps: the tap still fires
	local js2 = touchObj(V2.new(140, 640))
	UIS.InputBegan.fire(js2, false)
	local tap = touchObj(project(V3.new(0, 3, -30)))
	UIS.InputBegan.fire(tap, false) advance(0.05) UIS.InputEnded.fire(tap, false)
	UIS.InputEnded.fire(js2, false)
	check(nFires() == 1, "moving with the stick + tapping with the other thumb still throws")
	-- unequip mid-aim: reset releases the camera
	sent, frozen = {}, {}
	NOW += 30
	local h = touchObj(V2.new(600, 300))
	UIS.InputBegan.fire(h, false) advance(0.3)
	check(frozen[1] == true, "hold aim started")
	cur.aim:cancel() ai:reset()
	check(frozen[#frozen] == false and not AimController.hasOverride(), "unequip / death mid-aim: camera released, override cleared")
	UIS.InputEnded.fire(h, false)
	check(nFires() == 0, "...and nothing fires afterwards")
end


-- ===== T4b 1st person and far-zoomed 3rd person on touch (Nguyen: "aim and throw in 3rd and 1st person") =====
for _, mode in ipairs({ { "1st person", V3.new(0, 4.6, 8), 0 }, { "3rd person zoomed far out", V3.new(0, 30, 40), 0 } }) do
	setCam(mode[2], V3.new(0, 3, -30))
	mkBot(V3.new(5, 3, -30))
	equip(straightId)
	sent, frozen = {}, {}
	NOW += 30
	local t = touchObj(project(botRoot.Position))
	UIS.InputBegan.fire(t, false) advance(0.06) UIS.InputEnded.fire(t, false)
	local f = lastFire()
	check(f ~= nil, mode[1] .. ": tap fires")
	if f then local miss = fly(f, cur.def, botRoot.Position) check(miss < 1.6, string.format("%s: tap on the bot hits it (closest %.2f)", mode[1], miss)) end
	sent = {}
	NOW += 30
	local h2 = touchObj(V2.new(300, 250))
	UIS.InputBegan.fire(h2, false) advance(0.25)
	check(cur.aim.charging, mode[1] .. ": hold shows the arc")
	local tg = project(botRoot.Position)
	h2.Position = V3.new(tg.X, tg.Y, 0) UIS.InputChanged.fire(h2, false) advance(0.6)
	UIS.InputEnded.fire(h2, false)
	local f2 = lastFire()
	if f2 then local miss = fly(f2, cur.def, botRoot.Position) check(miss < 1.6, string.format("%s: hold-drag-release hits the bot (closest %.2f)", mode[1], miss)) else check(false, mode[1] .. ": hold fire") end
end
setCam(V3.new(0, 14, 16), V3.new(0, 4, -30))

-- ===== T5 gamepad R2 (Xbox): centre aim =====
do
	UISs.TouchEnabled, UISs.MouseEnabled, UISs.last = false, false, Enum.UserInputType.Gamepad1
	setCam(V3.new(0, 14, 16), V3.new(2, 3, -30))
	mkBot(V3.new(2, 3, -30))
	equip(straightId)
	sent = {}
	NOW += 30
	local sx, sy, centred = AimController.screenPoint()
	check(centred and math.abs(sx - 512) < 1 and math.abs(sy - 384) < 1, "gamepad aims from the screen centre")
	local r2 = { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.ButtonR2, Position = V3.zero }
	UIS.InputBegan.fire(r2, false)
	onDown() -- the tool's own Activated arriving too must not start a second draw
	advance(0.7)
	UIS.InputEnded.fire(r2, false)
	onUp() -- Deactivated after it: no second shot
	local f = lastFire()
	check(nFires() == 1, "gamepad R2 hold/release: exactly one fire (R2 + the tool's own Activated de-duplicated)")
	if f then local miss = fly(f, cur.def, botRoot.Position) check(miss < 1.6, string.format("gamepad: centre shot hits the bot in the middle of the screen (closest %.2f)", miss)) end
	-- PC with a gamepad: centre too
	UISs.MouseEnabled = true
	local _, _, c2 = AimController.screenPoint()
	check(c2 == true, "PC with a controller in hand aims from the centre")
end

-- ===== T6 PC mouse unchanged =====
do
	UISs.TouchEnabled, UISs.MouseEnabled, UISs.last = false, true, Enum.UserInputType.MouseButton1
	setCam(V3.new(0, 14, 16), V3.new(0, 4, -30))
	mkBot(V3.new(-6, 3, -36))
	equip(straightId)
	sent = {}
	NOW += 30
	UISs.mouse = project(botRoot.Position)
	local sx, sy, centred = AimController.screenPoint()
	check(not centred and math.abs(sx - UISs.mouse.X) < 0.01, "PC aims with the mouse cursor")
	local mb = { UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, Position = V3.new(sx, sy, 0) }
	UIS.InputBegan.fire(mb, false) -- AimInput ignores the mouse
	check(#sent == 0, "AimInput ignores mouse clicks (the tool's Activated drives PC, as before)")
	onDown() advance(0.7) onUp()
	local f = lastFire()
	check(f ~= nil, "PC click-hold-release fires")
	if f then local miss = fly(f, cur.def, botRoot.Position) check(miss < 1.6, string.format("PC: mouse on the bot hits it (closest %.2f)", miss)) end
end

-- ===== T7 the real ItemClient is wired this way =====
do
	local ic = s("StarterPlayer.StarterPlayerScripts.ItemClient")
	local has = function(x) return string.find(ic, x, 1, true) ~= nil end
	check(has('require(ItemSystem:WaitForChild("AimInput"))') and has("aimInput = AimInput.new({") and has("aimInput:step()"), "ItemClient creates AimInput and steps it every frame")
	check(has("UIS:GetLastInputType() == Enum.UserInputType.Touch") and has("if not touchOwned() then onDown() end"), "ItemClient: the tool's own tap activation no longer fires aimed items on touch")
	check(has("if aimInput then aimInput:reset() end"), "ItemClient: unequip releases a touch aim")
	check(has("if cur.aim.charging then return end"), "ItemClient: a second press while drawing is ignored")
	check(has("actionEv:FireServer(id, { phase = \"fire\", origin = origin, dir = dir, charge = charge, nonce = nonceSeq })"), "ItemClient: fire() still sends the same ItemAction fire")
	check(has("dot.Visible = centred and c.aim ~= nil and c.aim.charging and not AimController.hasOverride()"), "ItemClient: the tiny centre dot only shows while drawing from the centre (touch ITEM button / gamepad)")
	local ac = s("ReplicatedStorage.ItemSystem.AimController")
	check(not string.find(ac, "Crosshair", 1, true), "no crosshair in AimController")
	-- client error reporter: rate limit + truncation on the server side
	local log = luau.load(s("ServerScriptService.ClientErrorLog"), { environment = setmetatable({ Instance = roblox.Instance,
		game = { GetService = function(_, n)
			if n == "Players" then return { PlayerRemoving = signal() } end
			return { FindFirstChild = function() return { OnServerEvent = signal() } end }
		end }, warn = function() end, os = os }, { __index = function(_, k) return roblox[k] or _G[k] end }), injectGlobals = true })()
	local p = { UserId = 7, Name = "Nguyen" }
	local ok = 0
	for i = 1, 30 do if log.add(p, string.rep("x", 900) .. i, 123, nil, "touch") then ok += 1 end end
	check(ok == 20, "error log: 20 per player per minute (" .. ok .. " of 30 kept)")
	local e = log.recent(1)[1]
	check(e and #e.msg == 300 and e.trace == "" and e.device == "touch", "error log: strings cut to 300, non-strings dropped")
	check(log.add({ UserId = 8, Name = "B" }, "boom\nline2", "trace", "x", "evil") == true and log.recent(1)[1].device == "?" and not string.find(log.recent(1)[1].msg, "\n"), "error log: unknown device / control characters cleaned")
end

print(FAILS == 0 and "ALL PASS" or ("FAILS: " .. FAILS))
