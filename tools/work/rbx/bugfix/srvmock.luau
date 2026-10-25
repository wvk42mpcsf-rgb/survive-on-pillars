-- srvmock.luau (Tab, Oct 10 2026): a small Roblox SERVER emulator for the v43+ bugfix harnesses.
-- Runs the game's REAL server scripts with luau.load against mock Instances (tables), a virtual clock and signals.
-- Vector3 / CFrame / Color3 / Enum are Lune's real datatypes.
local roblox = require("@lune/roblox"); local luau = require("@lune/luau")
local M = {}
M.fails, M.errors = 0, {}
function M.check(c, m) if c then print("PASS", m) else M.fails += 1 print("FAIL", m) end return c end
-- clock
local NOW, Q, seq = 1000, {}, 0
local function sched(at, fn, ...) seq += 1 table.insert(Q, { at = at, fn = fn, a = table.pack(...), s = seq }) end
local function runCo(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	local ok, e = coroutine.resume(co, ...)
	if not ok then table.insert(M.errors, tostring(e)) print("[script error] " .. debug.traceback(co, tostring(e))) end
end
M.runCo = runCo
function M.now() return NOW end
function M.advance(sec)
	local target = NOW + sec
	while true do
		table.sort(Q, function(a, b) if a.at == b.at then return a.s < b.s end return a.at < b.at end)
		local j = Q[1]
		if not j or j.at > target then break end
		table.remove(Q, 1)
		NOW = math.max(NOW, j.at)
		j.fn(table.unpack(j.a, 1, j.a.n))
	end
	NOW = target
end
M.task = {
	wait = function(t) local co = coroutine.running() local st = NOW sched(NOW + math.max(t or 0.03, 0.001), function() runCo(co, NOW - st) end) return coroutine.yield() end,
	delay = function(t, fn, ...) local a = table.pack(...) sched(NOW + (t or 0), function() runCo(fn, table.unpack(a, 1, a.n)) end) end,
	spawn = function(fn, ...) runCo(fn, ...) end,
	defer = function(fn, ...) local a = table.pack(...) sched(NOW, function() runCo(fn, table.unpack(a, 1, a.n)) end) end,
	cancel = function() end,
}
-- signal
local function Signal()
	local s = { fns = {} }
	function s:Connect(fn)
		local c = { Connected = true }
		function c.Disconnect() c.Connected = false for i, f in ipairs(s.fns) do if f == fn then table.remove(s.fns, i) break end end end
		table.insert(s.fns, fn) return c
	end
	function s:Once(fn) local c c = s:Connect(function(...) c.Disconnect() fn(...) end) return c end
	function s:Fire(...) for _, f in ipairs(table.clone(s.fns)) do runCo(f, ...) end end
	function s:Wait() local co = coroutine.running() s:Once(function(...) runCo(co, ...) end) return coroutine.yield() end
	return s
end
M.Signal = Signal
-- instances
local Inst = {}
local CLASS_ISA = { Part = { "BasePart" }, MeshPart = { "BasePart" }, Script = { "LuaSourceContainer" }, LocalScript = { "LuaSourceContainer" }, ModuleScript = { "LuaSourceContainer" } }
local function new(className, props)
	local o = { __mock = true, __children = {}, __attrs = {}, __attrSig = {}, __propSig = {},
		__p = { Name = className, ClassName = className } }
	local self = setmetatable(o, Inst)
	if className == "Humanoid" then
		o.__p.Health, o.__p.MaxHealth, o.__p.WalkSpeed, o.__p.JumpPower, o.__p.PlatformStand = 100, 100, 16, 50, false
		o.__p.Died = Signal(); o.__p.FloorMaterial = roblox.Enum.Material.Air; o.__p.DisplayName = ""
	elseif className == "RemoteEvent" then
		o.__p.OnServerEvent = Signal(); rawset(o, "__fired", {})
	elseif className == "RemoteFunction" then
		rawset(o, "__fired", {})
	elseif className == "BindableEvent" then
		o.__p.Event = Signal()
	elseif className == "Part" or className == "MeshPart" then
		o.__p.CFrame = roblox.CFrame.new(); o.__p.Size = roblox.Vector3.new(2, 2, 1); o.__p.Anchored = false
		o.__p.AssemblyLinearVelocity = roblox.Vector3.new(); o.__p.Transparency = 0; o.__p.CanCollide = true
		o.__p.Touched = Signal()
	elseif className == "Player" then
		o.__p.CharacterAdded = Signal(); o.__p.CharacterRemoving = Signal()
	end
	o.__p.ChildAdded = Signal(); o.__p.ChildRemoved = Signal(); o.__p.Destroying = Signal()
	for k, v in pairs(props or {}) do self[k] = v end
	return self
end
M.new = new
Inst.__index = function(self, k)
	local m = rawget(Inst, k)
	if m then return m end
	local p = rawget(self, "__p")
	if k == "Position" and p.CFrame then return p.CFrame.Position end
	if k == "Parent" then return rawget(self, "__parent") end
	if p[k] ~= nil then return p[k] end
	local child = self:FindFirstChild(k)
	if child then return child end
	return nil
end
Inst.__newindex = function(self, k, v)
	local p = rawget(self, "__p")
	if k == "Parent" then
		local old = rawget(self, "__parent")
		if old == v then return end
		if old then
			local ch = rawget(old, "__children")
			for i, c in ipairs(ch) do if c == self then table.remove(ch, i) break end end
			old.ChildRemoved:Fire(self)
		end
		rawset(self, "__parent", v)
		if v then table.insert(rawget(v, "__children"), self) v.ChildAdded:Fire(self) end
		return
	end
	if k == "Position" and p.CFrame then p.CFrame = roblox.CFrame.new(v) * p.CFrame.Rotation k = "CFrame" v = p.CFrame end
	if k == "Health" and rawget(self, "__p").ClassName == "Humanoid" then
		v = math.clamp(v, 0, p.MaxHealth)
		local was = p.Health
		p.Health = v
		if was > 0 and v <= 0 then p.Died:Fire() end
	else
		p[k] = v
	end
	local sig = rawget(self, "__propSig")[k]
	if sig then sig:Fire() end
end
Inst.__tostring = function(self) return self.Name end
function Inst:IsA(c)
	local cn = self.ClassName
	if cn == c or c == "Instance" then return true end
	for _, x in ipairs(CLASS_ISA[cn] or {}) do if x == c then return true end end
	return false
end
function Inst:GetChildren() return table.clone(rawget(self, "__children")) end
function Inst:GetDescendants()
	local out = {}
	local function walk(o) for _, c in ipairs(rawget(o, "__children")) do table.insert(out, c) walk(c) end end
	walk(self) return out
end
function Inst:FindFirstChild(n, rec)
	for _, c in ipairs(rawget(self, "__children")) do if c.Name == n then return c end end
	if rec then for _, c in ipairs(rawget(self, "__children")) do local r = c:FindFirstChild(n, true) if r then return r end end end
	return nil
end
function Inst:FindFirstChildOfClass(cn) for _, c in ipairs(rawget(self, "__children")) do if c.ClassName == cn then return c end end return nil end
function Inst:FindFirstChildWhichIsA(cn) for _, c in ipairs(rawget(self, "__children")) do if c:IsA(cn) then return c end end return nil end
function Inst:FindFirstAncestorOfClass(cn) local p = self.Parent while p do if p.ClassName == cn then return p end p = p.Parent end return nil end
function Inst:WaitForChild(n) return self:FindFirstChild(n) end
function Inst:IsDescendantOf(a) local p = self.Parent while p do if p == a then return true end p = p.Parent end return false end
function Inst:GetFullName() local t = { self.Name } local p = self.Parent while p and p.ClassName ~= "DataModel" do table.insert(t, 1, p.Name) p = p.Parent end return table.concat(t, ".") end
function Inst:SetAttribute(k, v)
	rawget(self, "__attrs")[k] = v
	local s = rawget(self, "__attrSig")[k]
	if s then s:Fire() end
end
function Inst:GetAttribute(k) return rawget(self, "__attrs")[k] end
function Inst:GetAttributes() return table.clone(rawget(self, "__attrs")) end
function Inst:GetAttributeChangedSignal(k) local t = rawget(self, "__attrSig") t[k] = t[k] or Signal() return t[k] end
function Inst:GetPropertyChangedSignal(k) local t = rawget(self, "__propSig") t[k] = t[k] or Signal() return t[k] end
function Inst:Destroy() self.Destroying:Fire() self.Parent = nil rawset(self, "__destroyed", true) end
function Inst:ClearAllChildren() for _, c in ipairs(self:GetChildren()) do c:Destroy() end end
function Inst:Clone()
	local c = new(self.ClassName)
	for k, v in pairs(rawget(self, "__p")) do if type(v) ~= "table" or not v.fns then rawget(c, "__p")[k] = v end end
	for k, v in pairs(rawget(self, "__attrs")) do rawget(c, "__attrs")[k] = v end
	for _, ch in ipairs(self:GetChildren()) do ch:Clone().Parent = c end
	return c
end
-- class methods
function Inst:FireClient(plr, ...) table.insert(rawget(self, "__fired"), { plr = plr, n = select("#", ...), ... }) end
function Inst:FireAllClients(...) table.insert(rawget(self, "__fired"), { all = true, n = select("#", ...), ... }) end
function Inst:Fire(...) self.Event:Fire(...) end
function Inst:Invoke(...) local f = rawget(self, "__p").OnInvoke if f then return f(...) end end
function Inst:EquipTool(t) t.Parent = self.Parent end
function Inst:GetPlayers() local out = {} for _, c in ipairs(self:GetChildren()) do if c.ClassName == "Player" then table.insert(out, c) end end return out end
function Inst:GetPlayerByUserId(id) for _, c in ipairs(self:GetChildren()) do if c.ClassName == "Player" and c.UserId == id then return c end end return nil end
function Inst:GetPlayerFromCharacter(ch) for _, c in ipairs(self:GetChildren()) do if c.ClassName == "Player" and c.Character == ch then return c end end return nil end
function Inst:AddItem(o, t) M.task.delay(t or 10, function() if o.Parent then o:Destroy() end end) end
function Inst:Create(obj, ti, goal) return { Play = function() for k, v in pairs(goal) do obj[k] = v end end, Completed = Signal(), Cancel = function() end } end
function Inst:GetService(n) return self:FindFirstChild(n) end
function Inst:PivotTo(cf) local r = self:FindFirstChild("HumanoidRootPart") if r then r.CFrame = cf end end
function Inst:GetPivot() local r = self:FindFirstChild("HumanoidRootPart") return r and r.CFrame or roblox.CFrame.new() end
function Inst:FillBlock() end
function Inst:ScaleTo() end
function Inst:MoveTo(pos) local r = self.Parent and self.Parent:FindFirstChild("HumanoidRootPart") if r then r.Position = pos end end
function Inst:LoadAnimation() return { Play = function() end, Stop = function() end, AdjustSpeed = function() end } end
function Inst:GetBoundingBox()
	for _, d in ipairs(self:GetDescendants()) do if d:IsA("BasePart") then return d.CFrame, d.Size end end
	return roblox.CFrame.new(), roblox.Vector3.new()
end
function Inst:ReadVoxels() error("no voxels in mock") end
function Inst:FillBall() end
-- world
function M.world()
	local game = new("DataModel"); game.Name = "game"
	for _, n in ipairs({ "Workspace", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "Players", "Debris", "TweenService",
		"RunService", "Lighting", "CollectionService", "HttpService", "MarketplaceService", "SoundService", "StarterGui", "StarterPlayer", "Teams", "AvatarEditorService", "DataStoreService" }) do
		local s = new(n); s.Name = n; s.Parent = game
	end
	game.Players.PlayerAdded = Signal(); game.Players.PlayerRemoving = Signal()
	game.RunService.Heartbeat = Signal(); game.RunService.Stepped = Signal()
	local t = new("Terrain"); t.Name = "Terrain"; t.Parent = game.Workspace
	game.Workspace.Gravity = 196.2
	function game.RunService:IsStudio() return false end
	function game.RunService:IsServer() return true end
	function game.CollectionService:GetTagged() return {} end
	function game.CollectionService:HasTag() return false end
	function game.CollectionService:AddTag() end
	game.CollectionService.GetInstanceAddedSignal = function() return Signal() end
	game.CollectionService.GetInstanceRemovedSignal = function() return Signal() end
	return game
end
-- characters
function M.character(name, pos, parent)
	local m = new("Model"); m.Name = name
	local root = new("Part"); root.Name = "HumanoidRootPart"; root.CFrame = roblox.CFrame.new(pos); root.Parent = m
	local hum = new("Humanoid"); hum.Name = "Humanoid"; hum.Parent = m
	m.PrimaryPart = root
	m.Parent = parent
	return m, root, hum
end
function M.player(game, name, uid, pos)
	local p = new("Player"); p.Name = name; p.UserId = uid
	local bp = new("Backpack"); bp.Name = "Backpack"; bp.Parent = p
	local ch = M.character(name, pos, game.Workspace)
	p.Character = ch
	p:SetAttribute("DataLoaded", true)
	p.Parent = game.Players
	function p:LoadCharacter() local c = M.character(name, roblox.Vector3.new(0, 482, 0), game.Workspace) if p.Character then p.Character:Destroy() end p.Character = c p.CharacterAdded:Fire(c) end
	return p, ch
end
-- run a script source in the mock world. modules = { [Instance] = source } for require()
local MODCACHE = setmetatable({}, { __mode = "k" }) -- shared like Roblox's require cache (per module instance)
function M.run(game, src, scriptInst, modules, extraEnv)
	local cache = MODCACHE
	local env
	local function req(m)
		if type(m) == "table" and rawget(m, "__stub") then return rawget(m, "__stub") end
		if cache[m] then return cache[m] end
		local s = modules and modules[m]
		assert(s, "require of unknown module " .. tostring(m))
		local menv = table.clone(env); menv.script = m
		local f = luau.load(s, { debugName = tostring(m), environment = menv })
		local r = f()
		cache[m] = r
		return r
	end
	local osx = setmetatable({ clock = function() return NOW end, time = function() return math.floor(NOW) + 1760000000 end }, { __index = os })
	env = { game = game, workspace = game.Workspace, Workspace = game.Workspace, script = scriptInst, task = M.task, wait = M.task.wait, delay = M.task.delay, spawn = M.task.spawn,
		require = req, os = osx, tick = function() return NOW end, Instance = { new = function(c, parent) local o = new(c) if parent then o.Parent = parent end return o end },
		Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, UDim2 = roblox.UDim2, UDim = roblox.UDim, Vector2 = roblox.Vector2,
		TweenInfo = roblox.TweenInfo or { new = function() return {} end }, NumberSequence = roblox.NumberSequence, NumberRange = roblox.NumberRange, ColorSequence = roblox.ColorSequence,
		BrickColor = roblox.BrickColor, Region3 = { new = function() return { ExpandToGrid = function(self) return self end } end }, Ray = roblox.Ray, RaycastParams = { new = function() return {} end }, PhysicalProperties = roblox.PhysicalProperties, DateTime = roblox.DateTime,
		typeof = function(v) if type(v) == "table" and rawget(v, "__mock") then return "Instance" end return typeof(v) end,
		print = function(...) if M.verbose then print(...) end end, warn = function(...) if M.verbose then print("WARN", ...) end end,
		math = math, string = string, table = table, pcall = pcall, ipairs = ipairs, pairs = pairs, next = next, select = select, tostring = tostring, tonumber = tonumber,
		type = type, error = error, assert = assert, setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, unpack = table.unpack, coroutine = coroutine, utf8 = utf8, bit32 = bit32, debug = debug, xpcall = xpcall, buffer = buffer,
	}
	for k, v in pairs(extraEnv or {}) do env[k] = v end
	local f = luau.load(src, { debugName = scriptInst and scriptInst.Name or "script", environment = env })
	runCo(f)
	return env, req
end
return M
