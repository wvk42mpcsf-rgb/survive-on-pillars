
-- fake.luau (Tab, lane C, Oct 14 2026): a tiny server/client Roblox runtime for unit-testing SOP modules in Lune.
-- Table-based Instances with properties, attributes (deferred change signals, like Workspace.SignalBehavior=Deferred),
-- children, a virtual clock (task.*), Players, RunService.Heartbeat, Remote/Bindable events. Loads module sources with
-- luau.load and an injected environment, so the SAME source that ships is the source under test.
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local F = {}
F.fails, F.passes = 0, 0
F.errors = {}
function F.check(c, m) if c then F.passes += 1 print("PASS", m) else F.fails += 1 print("FAIL", m) end return c end
function F.near(a, b, eps) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= (eps or 1e-6) end

-- ===== clock =====
local NOW = 1000
local Q, seqn = {}, 0
local function sched(at, fn, ...) seqn += 1 table.insert(Q, { at = at, fn = fn, a = table.pack(...), seq = seqn }) end
local function runCo(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	local ok, e = coroutine.resume(co, ...)
	if not ok then
		local tb = debug.traceback(co, tostring(e))
		table.insert(F.errors, tb)
		print("[script error] " .. tb)
	end
	return co
end
F.runCo = runCo
function F.now() return NOW end
function F.flush() F.advance(0) end
F.hb = nil -- Heartbeat signal, set below
function F.advance(sec, step)
	local target = NOW + sec
	step = step or (1 / 30)
	repeat
		local frameEnd = math.min(target, NOW + step)
		while true do
			table.sort(Q, function(a, b) if a.at == b.at then return a.seq < b.seq end return a.at < b.at end)
			local j = Q[1]
			if not j or j.at > frameEnd then break end
			table.remove(Q, 1)
			NOW = math.max(NOW, j.at)
			runCo(j.fn, table.unpack(j.a, 1, j.a.n))
		end
		local dt = frameEnd - NOW
		NOW = frameEnd
		if F.hb and (dt > 0 or sec == 0) then F.hb:Fire(dt > 0 and dt or step) end
		-- deferred work queued by the heartbeat
		while true do
			table.sort(Q, function(a, b) if a.at == b.at then return a.seq < b.seq end return a.at < b.at end)
			local j = Q[1]
			if not j or j.at > NOW then break end
			table.remove(Q, 1)
			runCo(j.fn, table.unpack(j.a, 1, j.a.n))
		end
	until NOW >= target
end
local task = {
	spawn = function(fn, ...) return runCo(fn, ...) end,
	defer = function(fn, ...) sched(NOW, fn, ...) end,
	delay = function(t, fn, ...) sched(NOW + (t or 0), fn, ...) end,
	wait = function(t)
		local co = coroutine.running()
		local start = NOW
		sched(NOW + (t or 1/30), function() runCo(co) end) -- (errors after a yield are reported, not swallowed)
		coroutine.yield()
		return NOW - start
	end,
	cancel = function() end,
}
F.task = task

-- ===== signals =====
local Signal = {}
Signal.__index = Signal
function Signal.new() return setmetatable({ fns = {} }, Signal) end
function Signal:Connect(fn)
	local entry = { fn = fn, on = true }
	table.insert(self.fns, entry)
	return { Connected = true, Disconnect = function(c) entry.on = false c.Connected = false end }
end
function Signal:Once(fn) local c c = self:Connect(function(...) c:Disconnect() fn(...) end) return c end
function Signal:Fire(...) for _, e in table.clone(self.fns) do if e.on then runCo(e.fn, ...) end end end
function Signal:Wait() local co = coroutine.running() local c c = self:Connect(function(...) c:Disconnect() runCo(co, ...) end) return coroutine.yield() end
function Signal:count() local n = 0 for _, e in self.fns do if e.on then n += 1 end end return n end
F.Signal = Signal

-- ===== instances =====
local Inst = {}
local CLASSES = {
	Instance = {}, Folder = {}, Model = {}, Part = { Anchored = false }, ForceField = { Visible = true },
	Humanoid = { WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, Health = 100, MaxHealth = 100, PlatformStand = false, Sit = false },
	RemoteEvent = {}, RemoteFunction = {}, BindableEvent = {}, BindableFunction = {}, ModuleScript = { Source = "" }, Script = { Source = "", Disabled = false },
	LocalScript = { Source = "", Disabled = false }, StringValue = { Value = "" }, IntValue = { Value = 0 }, NumberValue = { Value = 0 }, BoolValue = { Value = false },
	Player = { UserId = 0 }, Backpack = {}, Tool = {}, PlayerGui = {}, Sound = {},
}
local ISA = { GuiObject = { Frame = true, TextButton = true, ImageButton = true, ImageLabel = true, TextLabel = true, ScrollingFrame = true, TextBox = true, CanvasGroup = true }, BasePart = { Part = true }, LuaSourceContainer = { ModuleScript = true, Script = true, LocalScript = true }, BaseScript = { Script = true, LocalScript = true } }
local GUI_EVENT_CLASSES = { TextButton = true, ImageButton = true, Frame = true, ImageLabel = true, TextLabel = true }
local function newInst(class, props)
	local self = setmetatable({}, Inst)
	rawset(self, "__p", { ClassName = class, Name = class, Parent = nil })
	rawset(self, "__a", {})
	rawset(self, "__c", {})
	rawset(self, "__asig", {})
	rawset(self, "__psig", {})
	rawset(self, "__ev", {})
	for k, v in pairs(CLASSES[class] or {}) do self.__p[k] = v end
	if class == "RemoteEvent" then
		self.__ev.OnServerEvent = Signal.new() self.__ev.OnClientEvent = Signal.new()
		self.__ev.log = {}
	elseif class == "BindableEvent" then self.__ev.Event = Signal.new()
	elseif class == "Humanoid" then self.__ev.Died = Signal.new() self.__p.MoveDirection = roblox.Vector3.new(0, 0, 0)
	end
	if GUI_EVENT_CLASSES[class] then -- (ActionHUD tests) GUI input events
		for _, e in { "Activated", "InputBegan", "InputEnded", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click", "MouseEnter", "MouseLeave" } do
			self.__ev[e] = Signal.new()
		end
	end
	if class == "Tool" then for _, e in { "Activated", "Deactivated", "Equipped", "Unequipped" } do self.__ev[e] = Signal.new() end end
	if class == "PlayerGui" then self.__ev.DescendantAdded = Signal.new() self.__ev.DescendantRemoving = Signal.new() end
	self.__ev.ChildAdded = Signal.new() self.__ev.ChildRemoved = Signal.new() self.__ev.Changed = Signal.new()
	self.__ev.AncestryChanged = Signal.new() self.__ev.Destroying = Signal.new()
	if props then for k, v in pairs(props) do self[k] = v end end
	return self
end
F.new = newInst
Inst.__index = function(self, k)
	local ev = rawget(self, "__ev")[k]
	if ev then return ev end
	local m = Inst[k]
	if m then return m end
	local p = rawget(self, "__p")
	if p[k] ~= nil then return p[k] end
	for _, c in rawget(self, "__c") do if c.__p.Name == k then return c end end
	return nil
end
Inst.__newindex = function(self, k, v)
	local p = rawget(self, "__p")
	if k == "Parent" then
		local old = p.Parent
		if old == v then return end
		if old then
			local cs = rawget(old, "__c")
			for i, c in cs do if c == self then table.remove(cs, i) break end end
			old.__ev.ChildRemoved:Fire(self)
		end
		p.Parent = v
		if v then table.insert(rawget(v, "__c"), self) v.__ev.ChildAdded:Fire(self) end
		self.__ev.AncestryChanged:Fire(self, v)
		return
	end
	local old = p[k]
	p[k] = v
	if old ~= v then
		local s = rawget(self, "__psig")[k]
		if s then local sig = s task.defer(function() sig:Fire() end) end
		local ch = self.__ev.Changed
		task.defer(function() ch:Fire(k) end)
	end
end
Inst.__tostring = function(self) return self.__p.Name end
function Inst:IsA(c) local cn = self.__p.ClassName return cn == c or c == "Instance" or (ISA[c] and ISA[c][cn]) or false end
function Inst:GetAttribute(k) return self.__a[k] end
function Inst:GetAttributes() return table.clone(self.__a) end
function Inst:SetAttribute(k, v)
	local old = self.__a[k]
	self.__a[k] = v
	if old ~= v then
		local s = self.__asig[k]
		if s then task.defer(function() s:Fire() end) end
	end
end
function Inst:GetAttributeChangedSignal(k) self.__asig[k] = self.__asig[k] or Signal.new() return self.__asig[k] end
function Inst:GetPropertyChangedSignal(k) self.__psig[k] = self.__psig[k] or Signal.new() return self.__psig[k] end
function Inst:GetChildren() return table.clone(self.__c) end
function Inst:GetDescendants() local out = {} local function w(i) for _, c in i.__c do table.insert(out, c) w(c) end end w(self) return out end
function Inst:FindFirstChild(n, rec)
	for _, c in self.__c do if c.__p.Name == n then return c end end
	if rec then for _, c in self.__c do local r = c:FindFirstChild(n, true) if r then return r end end end
	return nil
end
function Inst:FindFirstChildOfClass(cn) for _, c in self.__c do if c.__p.ClassName == cn then return c end end return nil end
function Inst:FindFirstChildWhichIsA(cn) for _, c in self.__c do if c:IsA(cn) then return c end end return nil end
function Inst:FindFirstAncestorOfClass(cn) local p = self.__p.Parent while p do if p.__p.ClassName == cn then return p end p = p.__p.Parent end return nil end
function Inst:IsDescendantOf(a) local p = self.__p.Parent while p do if p == a then return true end p = p.__p.Parent end return false end
function Inst:WaitForChild(n, t) local c = self:FindFirstChild(n) if c then return c end
	local deadline = NOW + (t or 5)
	while NOW < deadline do task.wait(0.1) c = self:FindFirstChild(n) if c then return c end end
	return nil
end
function Inst:Destroy() self.__ev.Destroying:Fire() self.Parent = nil for _, c in self:GetChildren() do c:Destroy() end end
function Inst:Clone() local c = newInst(self.__p.ClassName) for k, v in pairs(self.__p) do if k ~= "Parent" then c.__p[k] = v end end for k, v in pairs(self.__a) do c.__a[k] = v end return c end
function Inst:GetFullName() local n = self.__p.Name local p = self.__p.Parent while p and p.__p.ClassName ~= "DataModel" do n = p.__p.Name .. "." .. n p = p.__p.Parent end return n end
-- remotes / bindables
function Inst:FireServer(...) table.insert(self.__ev.log, { "server", ... }) local plr = F.localPlayer self.__ev.OnServerEvent:Fire(plr, ...) end
function Inst:FireClient(plr, ...) table.insert(self.__ev.log, { "client", plr, ... }) self.__ev.OnClientEvent:Fire(...) end
function Inst:FireAllClients(...) table.insert(self.__ev.log, { "all", ... }) self.__ev.OnClientEvent:Fire(...) end
function Inst:Fire(...) self.__ev.Event:Fire(...) end
function Inst:Invoke(...) local f = rawget(self, "__p").OnInvoke if f then return f(...) end return nil end
function Inst:Kick() self.__p.Kicked = true end
-- humanoid helpers
function Inst:ChangeState() end
function Inst:EquipTool(t) local ch = self.__p.Parent if ch then t.Parent = ch end end

-- ===== world =====
function F.world()
	local W = {}
	local game = newInst("Instance", { Name = "game" })
	game.__p.ClassName = "DataModel"
	game.__p.JobId = "test-job"
	local services = {}
	local function svc(name) local s = services[name] if not s then s = newInst("Folder", { Name = name }) s.Parent = game services[name] = s end return s end
	W.RS = svc("ReplicatedStorage") W.SSS = svc("ServerScriptService") W.Workspace = svc("Workspace") W.SS = svc("ServerStorage")
	W.StarterPlayer = svc("StarterPlayer")
	local Players = svc("Players")
	Players.__ev.PlayerAdded = Signal.new() Players.__ev.PlayerRemoving = Signal.new()
	function Players:GetPlayers() local o = {} for _, c in self.__c do if c.__p.ClassName == "Player" then table.insert(o, c) end end return o end
	function Players:GetPlayerByUserId(id) for _, p in self:GetPlayers() do if p.__p.UserId == id then return p end end return nil end
	function Players:GetPlayerFromCharacter(ch) if not ch then return nil end for _, p in self:GetPlayers() do if p.__p.Character == ch then return p end end return nil end
	local RunService = svc("RunService")
	RunService.__ev.Heartbeat = Signal.new() RunService.__ev.RenderStepped = Signal.new() RunService.__ev.Stepped = Signal.new()
	W.isServer = true
	function RunService:IsServer() return W.isServer end
	function RunService:IsClient() return not W.isServer end
	function RunService:IsStudio() return false end
	F.hb = RunService.__ev.Heartbeat
	local MPS = svc("MarketplaceService")
	MPS.__ev.PromptGamePassPurchaseFinished = Signal.new()
	W.owned = {} -- [userId] = {[gamepassId]=true}
	W.prompts = {}
	W.mpsFail = false
	function MPS:UserOwnsGamePassAsync(uid, gid) if W.mpsFail then error("HTTP 500 (test)") end return (W.owned[uid] or {})[gid] == true end
	function MPS:PromptGamePassPurchase(plr, gid) table.insert(W.prompts, { plr, gid }) end
	local Debris = svc("Debris")
	function Debris:AddItem(i, t) task.delay(t or 10, function() if i.Parent then i:Destroy() end end) end
	function game:GetService(n) return svc(n) end
	W.game, W.Players, W.RunService, W.MPS = game, Players, RunService, MPS
	-- module loading
	local cache = {}
	local function makeEnv(scriptInst)
		local env = setmetatable({}, { __index = _G })
		env.game = game env.workspace = W.Workspace env.script = scriptInst env.task = task
		env.Instance = { new = function(cn, parent) local i = newInst(cn) if parent then i.Parent = parent end return i end }
		env.require = function(m)
			if type(m) == "table" and m.__p and m.__p.ClassName == "ModuleScript" then
				if cache[m] == nil then
					local fn = luau.load(m.__p.Source, { debugName = m:GetFullName(), environment = makeEnv(m) })
					cache[m] = fn()
				end
				return cache[m]
			end
			return require(m)
		end
		env.print = function(...) if W.verbose then print(...) end end
		env.warn = function(...) table.insert(W.warns, table.concat(table.pack(tostring(...)), " ")) if W.verbose then print("[warn]", ...) end end
		env.wait = task.wait env.spawn = task.spawn env.delay = task.delay
		env.tick = function() return NOW end env.time = function() return NOW end
		env.os = setmetatable({ clock = function() return NOW end, time = function() return W.osTime or math.floor(NOW) end }, { __index = os })
		env.typeof = function(v) if type(v) == "table" and rawget(v, "__p") then return "Instance" end return typeof(v) end
		for _, k in { "Vector3", "Vector2", "CFrame", "Color3", "UDim2", "UDim", "Enum", "NumberSequence", "ColorSequence", "NumberRange", "ColorSequenceKeypoint", "NumberSequenceKeypoint", "Rect", "TweenInfo", "PhysicalProperties", "Font", "BrickColor" } do
			env[k] = roblox[k]
		end
		env.TweenInfo = env.TweenInfo or { new = function(...) return { ... } end }
		env.shared = W.shared
		env._G = W.G
		return env
	end
	W.shared, W.G, W.warns = {}, {}, {}
	W.makeEnv = makeEnv
	function W.module(parent, name, path)
		local m = newInst("ModuleScript", { Name = name })
		m.__p.Source = fs.readFile(path)
		m.Parent = parent
		return m
	end
	function W.script(parent, name, path, class)
		local s = newInst(class or "Script", { Name = name })
		s.__p.Source = fs.readFile(path)
		s.Parent = parent
		return s
	end
	function W.run(scriptInst)
		local fn = luau.load(scriptInst.__p.Source, { debugName = scriptInst:GetFullName(), environment = makeEnv(scriptInst) })
		return runCo(fn)
	end
	function W.req(m) return makeEnv(m).require(m) end
	-- players
	local nextId = 100
	function W.addPlayer(name, opts)
		opts = opts or {}
		nextId += 1
		local p = newInst("Player", { Name = name })
		p.__p.UserId = opts.userId or nextId
		local bp = newInst("Backpack", { Name = "Backpack" }) bp.Parent = p
		local pg = newInst("PlayerGui", { Name = "PlayerGui" }) pg.Parent = p
		p.__ev.CharacterAdded = Signal.new() p.__ev.CharacterRemoving = Signal.new()
		if opts.dataLoaded ~= false then p:SetAttribute("DataLoaded", true) end
		p.Parent = Players
		Players.__ev.PlayerAdded:Fire(p)
		if opts.character ~= false then W.spawn(p) end
		return p
	end
	function W.spawn(p)
		local old = p.__p.Character
		local ch = newInst("Model", { Name = p.__p.Name })
		local root = newInst("Part", { Name = "HumanoidRootPart" })
		root.__p.AssemblyLinearVelocity = roblox.Vector3.new(0, 0, 0)
		root.__p.Position = roblox.Vector3.new(0, 10, 0)
		root.Parent = ch
		local hum = newInst("Humanoid", { Name = "Humanoid" }) hum.Parent = ch
		if old then old:Destroy() end
		p.__p.Character = ch
		ch.Parent = W.Workspace
		p.__ev.CharacterAdded:Fire(ch)
		return ch, hum, root
	end
	function W.removePlayer(p) Players.__ev.PlayerRemoving:Fire(p) p.Parent = nil end
	function W.hum(p) return p.__p.Character and p.__p.Character:FindFirstChildOfClass("Humanoid") end

	-- client mode: LocalPlayer + input / tween / camera fakes. Returns the player.
	function W.client(name, opts)
		opts = opts or {}
		local p = W.addPlayer(name or "Me", opts)
		F.localPlayer = p
		W.isServer = false
		W.Players.__p.LocalPlayer = p
		local ps = newInst("Folder", { Name = "PlayerScripts" }) ps.Parent = p
		local UIS = svc("UserInputService")
		UIS.__p.TouchEnabled = opts.touch or false
		UIS.__p.KeyboardEnabled = opts.keyboard ~= false and not opts.touch
		UIS.__p.MouseEnabled = opts.keyboard ~= false and not opts.touch
		UIS.__p.GamepadEnabled = opts.gamepad or false
		UIS.__ev.InputBegan = Signal.new() UIS.__ev.InputEnded = Signal.new() UIS.__ev.InputChanged = Signal.new()
		UIS.__ev.LastInputTypeChanged = Signal.new() UIS.__ev.TouchTap = Signal.new() UIS.__ev.TouchStarted = Signal.new() UIS.__ev.TouchEnded = Signal.new()
		function UIS:GetLastInputType() return opts.touch and roblox.Enum.UserInputType.Touch or roblox.Enum.UserInputType.Keyboard end
		local CAS = svc("ContextActionService")
		W.actions = {}
		function CAS:BindActionAtPriority(n, fn, mk, pri, ...) W.actions[n] = { fn = fn, keys = { ... }, pri = pri } end
		function CAS:BindAction(n, fn, mk, ...) W.actions[n] = { fn = fn, keys = { ... } } end
		function CAS:UnbindAction(n) W.actions[n] = nil end
		local TS = svc("TweenService")
		W.tweens = {}
		function TS:Create(obj, info, props)
			local t = { obj = obj, props = props, PlaybackState = roblox.Enum.PlaybackState.Begin }
			t.Completed = Signal.new()
			function t:Play() for k, v in pairs(props) do obj[k] = v end t.PlaybackState = roblox.Enum.PlaybackState.Completed t.Completed:Fire(roblox.Enum.PlaybackState.Completed) end
			function t:Cancel() t.PlaybackState = roblox.Enum.PlaybackState.Cancelled end
			function t:Pause() end
			table.insert(W.tweens, t)
			return t
		end
		local GS = svc("GuiService")
		function GS:GetGuiInset() return roblox.Vector2.new(0, 58), roblox.Vector2.new(0, 0) end
		function GS:IsTenFootInterface() return opts.console == true end
		local cam = newInst("Instance", { Name = "Camera" })
		cam.__p.ClassName = "Camera"
		cam.__p.FieldOfView = 70
		cam.__p.ViewportSize = opts.viewport or roblox.Vector2.new(1920, 1080)
		W.Workspace.__p.CurrentCamera = cam
		W.UIS, W.CAS, W.TS, W.cam = UIS, CAS, TS, cam
		return p
	end
	-- press a CAS-bound key
	function W.press(action, state, keyName)
		local a = W.actions[action]
		if not a then return nil end
		local input = { KeyCode = roblox.Enum.KeyCode[keyName or "LeftShift"], UserInputType = roblox.Enum.UserInputType.Keyboard }
		return a.fn(action, roblox.Enum.UserInputState[state or "Begin"], input)
	end
	return W
end

-- load the real v229 source of a script from the dumped tree
F.SRC = "/home/user/tab/work/rbx/laneC/src/"
function F.done(name)
	print(string.format("== %s: %d passed, %d failed, %d script errors", name, F.passes, F.fails, #F.errors))
	if F.fails > 0 or #F.errors > 0 then error("TESTS FAILED") end
end
return F
