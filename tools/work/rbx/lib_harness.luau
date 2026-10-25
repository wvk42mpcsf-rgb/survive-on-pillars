-- lib_harness.luau (Tab, Oct 10 2026): a small Roblox client emulator on top of Lune's real Instances, for the overnight GUI
-- overhaul. Runs the game's REAL LocalScripts / ModuleScripts (every property set is validated by Lune), with a virtual clock,
-- property / attribute / event signals, absolute layout (Position / Size / AnchorPoint / UIScale / UIPadding), and a JSON
-- dump of a ScreenGui for render_lib2.py.
local roblox = require("@lune/roblox"); local fs = require("@lune/fs"); local luau = require("@lune/luau"); local serde = require("@lune/serde")
local V2, U2 = roblox.Vector2, roblox.UDim2
local E = roblox.Enum
local L = {}
L.VP = V2.new(1080, 810)
L.fails = 0
L.errors = {}
function L.check(c, m) if c then print("PASS", m) else L.fails += 1 print("FAIL", m) end return c end

-- ===== virtual clock =====
local NOW = 0
local Q = {}
local seqn = 0
local function sched(at, fn, ...) seqn += 1 table.insert(Q, { at = at, fn = fn, a = table.pack(...), seq = seqn }) end
local function runCo(fn, ...)
	local co = type(fn) == "thread" and fn or coroutine.create(fn)
	local ok, e = coroutine.resume(co, ...)
	if not ok then
		local tb = debug.traceback(co, tostring(e))
		table.insert(L.errors, tb)
		print("[script error] " .. tb)
	end
end
L.runCo = runCo
function L.now() return NOW end
function L.advance(sec)
	local target = NOW + sec
	while true do
		table.sort(Q, function(a, b) if a.at == b.at then return a.seq < b.seq end return a.at < b.at end)
		local j = Q[1]
		if not j or j.at > target then break end
		table.remove(Q, 1)
		NOW = math.max(NOW, j.at)
		runCo(j.fn, table.unpack(j.a, 1, j.a.n))
	end
	NOW = target
end
local task = {
	spawn = function(fn, ...) runCo(fn, ...) end,
	defer = function(fn, ...) sched(NOW, fn, ...) end,
	delay = function(t, fn, ...) sched(NOW + (t or 0), fn, ...) end,
	wait = function(t) local co = coroutine.running() sched(NOW + (t or 0.03), function() coroutine.resume(co) end) coroutine.yield() return t or 0.03 end,
	cancel = function() end,
}
L.task = task

-- ===== signals =====
local CONNS = {}
local function rec(key)
	return {
		Connect = function(_, fn) CONNS[key] = CONNS[key] or {} table.insert(CONNS[key], fn)
			return { Connected = true, Disconnect = function() for i, f in CONNS[key] or {} do if f == fn then table.remove(CONNS[key], i) break end end end } end,
		Once = function(self, fn) local c c = self:Connect(function(...) c:Disconnect() fn(...) end) return c end,
		Wait = function() return nil end,
		Fire = function(_, ...) for _, f in table.clone(CONNS[key] or {}) do runCo(f, ...) end end,
	}
end
L.rec = rec
function L.connCount(k) return #(CONNS[k] or {}) end
function L.fire(key, ...) for _, f in table.clone(CONNS[key] or {}) do runCo(f, ...) end end
local EVENTS = { MouseEnter = 1, MouseLeave = 1, SelectionGained = 1, SelectionLost = 1, MouseButton1Down = 1, MouseButton1Up = 1,
	Activated = 1, MouseButton1Click = 1, MouseButton2Click = 1, FocusLost = 1, Focused = 1, Changed = 1, Destroying = 1, InputBegan = 1, InputEnded = 1,
	InputChanged = 1, Died = 1, ChildAdded = 1, ChildRemoved = 1, DescendantAdded = 1, DescendantRemoving = 1, OnClientEvent = 1, Event = 1,
	AncestryChanged = 1, Touched = 1, Completed = 1, Played = 1, Ended = 1, MouseWheelForward = 1, MouseWheelBackward = 1, TouchTap = 1,
	HealthChanged = 1, Triggered = 1, PromptShown = 1 }
L.remoteLog = {}
L.invokeHandlers = {}

-- ===== absolute layout =====
local function uiscale(r)
	local s = 1
	for _, c in r:GetChildren() do if c.ClassName == "UIScale" then s *= c.Scale end end
	return s
end
local function padding(r)
	for _, c in r:GetChildren() do if c.ClassName == "UIPadding" then return c end end
	return nil
end
local function absRect(r)
	local p = r.Parent
	if not p or not p:IsA("GuiObject") then
		local s = r:IsA("GuiObject") and r.Size or U2.fromScale(1, 1)
		local k = r:IsA("GuiObject") and uiscale(r) or 1
		local size = V2.new(s.X.Scale * L.VP.X + s.X.Offset, s.Y.Scale * L.VP.Y + s.Y.Offset) * k
		local pos = r:IsA("GuiObject") and (V2.new(r.Position.X.Scale * L.VP.X + r.Position.X.Offset, r.Position.Y.Scale * L.VP.Y + r.Position.Y.Offset) - r.AnchorPoint * size) or V2.zero
		return pos, size, k
	end
	local pp, ps, pk = absRect(p)
	local pad = padding(p)
	if pad then
		local l = pad.PaddingLeft.Scale * ps.X + pad.PaddingLeft.Offset * pk
		local t = pad.PaddingTop.Scale * ps.Y + pad.PaddingTop.Offset * pk
		local rr = pad.PaddingRight.Scale * ps.X + pad.PaddingRight.Offset * pk
		local b = pad.PaddingBottom.Scale * ps.Y + pad.PaddingBottom.Offset * pk
		pp = pp + V2.new(l, t)
		ps = V2.new(ps.X - l - rr, ps.Y - t - b)
	end
	if p.ClassName == "ScrollingFrame" then
		local cp = p.CanvasPosition
		pp = pp - V2.new(cp.X, cp.Y) * pk
		local cs = p.CanvasSize
		ps = V2.new(math.max(ps.X, cs.X.Scale * ps.X + cs.X.Offset * pk), math.max(ps.Y, cs.Y.Scale * ps.Y + cs.Y.Offset * pk))
	end
	local s = r.Size
	local k = uiscale(r)
	local size = V2.new(s.X.Scale * ps.X + s.X.Offset * pk, s.Y.Scale * ps.Y + s.Y.Offset * pk) * k
	local pos = pp + V2.new(r.Position.X.Scale * ps.X + r.Position.X.Offset * pk, r.Position.Y.Scale * ps.Y + r.Position.Y.Offset * pk) - r.AnchorPoint * size
	return pos, size, pk * k
end
L.absRect = absRect

-- ===== instance wrapper =====
local PM = {}
local cache = setmetatable({}, { __mode = "k" })
local function wrap(r)
	if typeof(r) ~= "Instance" then return r end
	if cache[r] then return cache[r] end
	local w = setmetatable({ __real = r }, PM)
	cache[r] = w
	return w
end
local function unwrap(v) if type(v) == "table" and rawget(v, "__real") then return rawget(v, "__real") end return v end
L.wrap, L.unwrap = wrap, unwrap
local function key(r, k) return r:GetDebugId() .. ":" .. k end
L.key = key
L.overrides = {} -- [debugId][prop] = value  (e.g. Image read-back, AbsoluteCanvasSize)
local images = setmetatable({}, { __mode = "k" })
function L.setImage(r, id) images[r] = id end
local function contentImage(r)
	if images[r] then return images[r] end
	local ok, v = pcall(function() return r.ImageContent end)
	if ok and v then local u = tostring(v):match("Uri=([^%)]+)") if u then return u end end
	return ""
end
L.contentImage = contentImage
local TEXTW = function(text, size)
	local w = 0
	for i = 1, #text do
		local b = string.byte(text, i)
		local adv = 0.56
		if string.find("il.,:;'|!", string.char(b), 1, true) then adv = 0.27 elseif string.find("MWmw", string.char(b), 1, true) then adv = 0.85 elseif b == 32 then adv = 0.26 end
		w += adv * size
	end
	return w
end
L.textW = TEXTW
PM.__index = function(p, k)
	local r = rawget(p, "__real")
	if EVENTS[k] then return rec(key(r, "ev." .. k)) end
	if k == "AbsolutePosition" or k == "AbsoluteSize" then
		if not r:IsA("GuiObject") then
			-- optional notched-phone sim (v38): L.SAFE = {Left, Top, Right, Bottom}; L.SAFE_POS_BUG = true reports the
			-- DeviceSafeInsets gui's size shrunk on both sides but its position at 0 (a one-sided read)
			if L.SAFE and r.ClassName == "ScreenGui" then
				local ok, si = pcall(function() return r.ScreenInsets end)
				if ok and tostring(si):find("DeviceSafeInsets") then
					local S = L.SAFE
					local pos = L.SAFE_POS_BUG and V2.zero or V2.new(S.Left, S.Top)
					local size = V2.new(L.VP.X - S.Left - S.Right, L.VP.Y - S.Top - S.Bottom)
					return k == "AbsoluteSize" and size or pos
				end
			end
			return k == "AbsoluteSize" and L.VP or V2.zero
		end
		local pos, size = absRect(r)
		return k == "AbsolutePosition" and pos or size
	end
	if k == "AbsoluteWindowSize" then local _, size = absRect(r) return size end
	if k == "AbsoluteCanvasSize" then local _, size = absRect(r) local cs = r.CanvasSize return V2.new(math.max(size.X, cs.X.Scale * size.X + cs.X.Offset), math.max(size.Y, cs.Y.Scale * size.Y + cs.Y.Offset)) end
	if k == "TextBounds" then local s = r.TextSize return V2.new(TEXTW(r.Text, s), s) end
	if k == "TextFits" then return true end
	if k == "Image" and (r:IsA("ImageLabel") or r:IsA("ImageButton")) then
		return contentImage(r)
	end
	if k == "GetPropertyChangedSignal" then return function(_, pn) return rec(key(r, "p." .. pn)) end end
	if k == "GetAttributeChangedSignal" then return function(_, an) return rec(key(r, "a." .. an)) end end
	if k == "AttributeChanged" then return rec(key(r, "attrs")) end
	if k == "SetAttribute" then return function(_, an, v) local old = r:GetAttribute(an) r:SetAttribute(an, v) if old ~= v then L.fire(key(r, "a." .. an)) L.fire(key(r, "attrs"), an) end end end
	if k == "WaitForChild" then return function(_, name) return wrap(r:FindFirstChild(name)) end end
	if k == "FireServer" then return function(_, ...) table.insert(L.remoteLog, { r.Name, ... }) end end
	if k == "Fire" and r:IsA("BindableEvent") then return function(_, ...) L.fire(key(r, "ev.Event"), ...) end end
	if k == "Invoke" and r:IsA("BindableFunction") then return function(_, ...) local h = L.invokeHandlers[r.Name] if h then return h(...) end return nil end end
	if k == "InvokeServer" then return function(_, ...) local h = L.invokeHandlers[r.Name] if h then return h(...) end return nil end end
	if k == "TweenSize" or k == "TweenPosition" or k == "TweenSizeAndPosition" then
		return function(_, a, b) if k == "TweenSize" then r.Size = unwrap(a) elseif k == "TweenPosition" then r.Position = unwrap(a) else r.Size = unwrap(a) r.Position = unwrap(b) end return true end
	end
	if k == "CaptureFocus" or k == "ReleaseFocus" then return function() end end
	if k == "Play" or k == "Stop" then if r:IsA("Sound") then return function() end end end
	if k == "IsPlaying" and r:IsA("Sound") then return false end -- v199: Lune has no runtime sound state
	if k == "Position" and r:IsA("BasePart") then return r.CFrame.Position end -- v199: Lune reads parts by CFrame
	if k == "LoadAnimation" then return function() return { Play = function() end, Stop = function() end, AdjustSpeed = function() end } end end
	local ok, v = pcall(function() return r[k] end)
	if not ok then error("GET " .. r.ClassName .. "." .. tostring(k) .. ": " .. tostring(v), 2) end
	if type(v) == "function" then
		return function(_, ...)
			local args = table.pack(...)
			for i = 1, args.n do args[i] = unwrap(args[i]) end
			local res = table.pack(v(r, table.unpack(args, 1, args.n)))
			for i = 1, res.n do
				if type(res[i]) == "table" and rawget(res[i], "__real") == nil then
					local arr = {}
					for j, x in res[i] do arr[j] = wrap(x) end
					res[i] = arr
				else
					res[i] = wrap(res[i])
				end
			end
			if k == "Clone" and res[1] then
				-- carry image ids over to the clone tree
				local src, dst = r, unwrap(res[1])
				if images[src] then images[dst] = images[src] end
				local sd, dd = src:GetDescendants(), dst:GetDescendants()
				for i2, d in sd do if images[d] and dd[i2] then images[dd[i2]] = images[d] end end
			end
			return table.unpack(res, 1, res.n)
		end
	end
	return wrap(v)
end
PM.__newindex = function(p, k, v)
	local r = rawget(p, "__real")
	if k == "Image" and (r:IsA("ImageLabel") or r:IsA("ImageButton")) then
		local old = images[r]
		images[r] = unwrap(v)
		pcall(function() r.Image = unwrap(v) end)
		if old ~= images[r] then L.fire(key(r, "p.Image")) end
		return
	end
	if k == "Position" and r:IsA("BasePart") then -- v199: Lune writes parts by CFrame
		local cf = r.CFrame
		r.CFrame = cf - cf.Position + unwrap(v)
		return
	end
	local old
	pcall(function() old = r[k] end)
	local ok, err = pcall(function() r[k] = unwrap(v) end)
	if not ok then error("SET " .. r.ClassName .. "." .. tostring(k) .. " = " .. tostring(v) .. ": " .. tostring(err), 2) end
	if old ~= r[k] then
		L.fire(key(r, "p." .. k))
		if k == "Parent" and r.Parent then
			L.fire(key(r.Parent, "ev.ChildAdded"), wrap(r))
			local a = r.Parent
			while a do L.fire(key(a, "ev.DescendantAdded"), wrap(r)) a = a.Parent end
		end
	end
end
PM.__eq = function(a, b) return unwrap(a) == unwrap(b) end
PM.__tostring = function(p) return rawget(p, "__real").Name end

-- ===== the world =====
function L.setup(opts)
	opts = opts or {}
	L.VP = opts.vp or L.VP
	local game = roblox.deserializePlace(fs.readFile(opts.place or "/home/user/tab/files/game/surviveonpillars-TEST.rbxl"))
	L.game = game
	local RS = game:GetService("ReplicatedStorage")
	local playerGui = roblox.Instance.new("Folder") playerGui.Name = "PlayerGui"
	L.playerGui = playerGui
	local pattrs = opts.attrs or {}
	L.pattrs = pattrs
	local leaderstats = roblox.Instance.new("Folder") leaderstats.Name = "leaderstats"
	for n, v in (opts.stats or { Coins = 1000, Wins = 3, Kills = 7, Rolls = 25 }) do
		local iv = roblox.Instance.new("IntValue") iv.Name = n iv.Value = v iv.Parent = leaderstats
	end
	local playerFolder = roblox.Instance.new("Folder") playerFolder.Name = "Player"
	leaderstats.Parent = playerFolder
	playerGui.Parent = playerFolder
	local humanoid = { Died = rec("Died"), Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, HealthChanged = rec("hc"),
		IsA = function(_, c) return c == "Humanoid" end, GetPropertyChangedSignal = function(_, pn) return rec("hum." .. pn) end }
	local char = { Name = "Nguyen", WaitForChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end,
		FindFirstChild = function(_, n) if n == "Humanoid" then return humanoid end return nil end, FindFirstChildOfClass = function(_, c) if c == "Humanoid" then return humanoid end return nil end,
		GetChildren = function() return {} end, GetDescendants = function() return {} end, IsA = function(_, c) return c == "Model" end }
	-- v199 (respawn harness): L.respawn() swaps in a fresh body (own Died / HealthChanged / ChildAdded keys per life),
	-- a fresh Backpack under the player, and fires player.ChildAdded + CharacterAdded. Life 1 keeps the old signal keys.
	L.life = 1
	char.ChildAdded = rec("char1.ChildAdded") char.ChildRemoved = rec("char1.ChildRemoved") char.AncestryChanged = rec("char1.anc")
	char.Parent = true
	local backpack0 = roblox.Instance.new("Backpack") backpack0.Name = "Backpack" backpack0.Parent = playerFolder
	function L.respawn()
		L.life += 1
		local id = "life" .. L.life
		local oldChar = char
		oldChar.Parent = nil
		L.fire("char" .. (L.life - 1) .. ".anc", oldChar, nil)
		local hum = { Died = rec(id .. ".Died"), Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, HealthChanged = rec(id .. ".hc"),
			IsA = function(_, c) return c == "Humanoid" end, GetPropertyChangedSignal = function(_, pn) return rec(id .. ".hum." .. pn) end }
		local c = { Name = "Nguyen", Life = L.life, Parent = true, ChildAdded = rec("char" .. L.life .. ".ChildAdded"), ChildRemoved = rec("char" .. L.life .. ".ChildRemoved"),
			AncestryChanged = rec("char" .. L.life .. ".anc"),
			WaitForChild = function(_, n) if n == "Humanoid" then return hum end return nil end,
			FindFirstChild = function(_, n) if n == "Humanoid" then return hum end return nil end, FindFirstChildOfClass = function(_, cl) if cl == "Humanoid" then return hum end return nil end,
			GetChildren = function() return {} end, GetDescendants = function() return {} end, IsA = function(_, cl) return cl == "Model" end }
		char = c
		L.char = c
		L.humanoid = hum
		local oldBp = playerFolder:FindFirstChildOfClass("Backpack")
		if oldBp then oldBp:Destroy() end
		local bp = roblox.Instance.new("Backpack") bp.Name = "Backpack" bp.Parent = playerFolder
		L.fire("player.ChildAdded", wrap(bp))
		L.fire("CharacterAdded", c)
		return c, hum
	end
	L.humanoid = humanoid
	L.playerFolder = playerFolder
	local player
	player = setmetatable({}, { __index = function(_, k)
		if k == "Name" then return "Nguyen" end
		if k == "DisplayName" then return "Nguyen" end
		if k == "UserId" then return 681077373 end
		if k == "AccountAge" then return 400 end
		if k == "MembershipType" then return E.MembershipType.None end
		if k == "GetAttribute" then return function(_, a) return pattrs[a] end end
		if k == "GetAttributes" then return function() return table.clone(pattrs) end end
		if k == "SetAttribute" then return function(_, a, v) local old = pattrs[a] pattrs[a] = v if old ~= v then L.fire("pa." .. a) L.fire("pattrs", a) end end end
		if k == "GetAttributeChangedSignal" then return function(_, a) return rec("pa." .. a) end end
		if k == "AttributeChanged" then return rec("pattrs") end
		if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return wrap(playerFolder:FindFirstChild(n)) end end
		if k == "FindFirstChildOfClass" or k == "FindFirstChildWhichIsA" then return function(_, c) if c == "PlayerGui" then return wrap(playerGui) end if c == "Backpack" then return wrap(playerFolder:FindFirstChildOfClass("Backpack")) end return nil end end
		if k == "ChildAdded" then return rec("player.ChildAdded") end
		if k == "Backpack" then return wrap(playerFolder:FindFirstChildOfClass("Backpack")) end
		if k == "GetChildren" then return function() local t = {} for i, c in playerFolder:GetChildren() do t[i] = wrap(c) end return t end end
		if k == "CharacterAdded" then return rec("CharacterAdded") end
		if k == "CharacterRemoving" then return rec("CharacterRemoving") end
		if k == "Character" then return char end
		if k == "PlayerGui" then return wrap(playerGui) end
		if k == "IsA" then return function(_, c) return c == "Player" end end
		if k == "GetMouse" then return function() return { X = 0, Y = 0, Hit = roblox.CFrame.new(), Move = rec("mm"), Button1Down = rec("m1") } end end
		if k == "IsInGroup" then return function() return false end end
		if k == "GetRankInGroup" then return function() return 0 end end
		if k == "Kick" then return function() end end
		return nil
	end })
	L.player = player
	L.char = char
	local camera = { ViewportSize = L.VP, CFrame = roblox.CFrame.new(), FieldOfView = 70, GetPropertyChangedSignal = function(_, pn) return rec("cam." .. pn) end,
		IsA = function(_, c) return c == "Camera" end }
	L.camera = camera
	local W = wrap(game:GetService("Workspace"))
	local wsProxy = setmetatable({}, { __index = function(_, k)
		if k == "CurrentCamera" then return camera end
		if k == "GetServerTimeNow" then return function() return 1760000000 + NOW end end
		return W[k]
	end, __newindex = function(_, k, v) W[k] = v end })
	L.workspace = wsProxy
	L.prompts = {}
	L.notes = {}
	L.coreOn = { PlayerList = false, Backpack = true, Chat = true }
	local services = {
		Players = { LocalPlayer = player, PlayerAdded = rec("PlayerAdded"), PlayerRemoving = rec("PlayerRemoving"), GetPlayers = function() return { player } end,
			GetPlayerByUserId = function() return player end, GetUserThumbnailAsync = function() return "rbxthumb://type=AvatarHeadShot&id=681077373&w=150&h=150", true end,
			GetNameFromUserIdAsync = function() return "Nguyen" end },
		ReplicatedStorage = wrap(RS),
		ReplicatedFirst = wrap(game:GetService("ReplicatedFirst")),
		Workspace = wsProxy,
		Lighting = wrap(game:GetService("Lighting")),
		SoundService = wrap(game:GetService("SoundService")),
		RunService = { Heartbeat = rec("Heartbeat"), RenderStepped = rec("RenderStepped"), Stepped = rec("Stepped"), IsStudio = function() return false end,
			IsClient = function() return true end, IsServer = function() return false end, IsRunning = function() return true end,
			BindToRenderStep = function(_, n, pr, fn) rec("RenderStepped"):Connect(fn) end, UnbindFromRenderStep = function() end },
		TextService = { GetTextSize = function(_, text, size) return V2.new(TEXTW(text, size), size) end,
			GetTextBoundsAsync = function(_, params) return V2.new(TEXTW(params.Text or "", params.Size or 14), params.Size or 14) end },
		UserInputService = { TouchEnabled = opts.touch ~= false, MouseEnabled = opts.mouse == true, KeyboardEnabled = opts.mouse == true, GamepadEnabled = false,
			InputBegan = rec("uis.ib"), InputEnded = rec("uis.ie"), InputChanged = rec("uis.ic"), LastInputTypeChanged = rec("uis.lit"),
			TouchStarted = rec("uis.ts"), TouchEnded = rec("uis.te"), JumpRequest = rec("uis.jr"),
			GetLastInputType = function() return E.UserInputType.Touch end, GetImageForKeyCode = function() return "" end,
			GetStringForKeyCode = function(_, kc) return kc.Name end, IsKeyDown = function() return false end, GetFocusedTextBox = function() return nil end,
			GetMouseLocation = function() return V2.zero end, MouseBehavior = E.MouseBehavior.Default, MouseIconEnabled = true },
		GuiService = { GetGuiInset = function() return V2.new(0, 58), V2.new(0, 0) end, TopbarInset = roblox.Rect.new(V2.new(250, 0), V2.new(L.VP.X - 60, 58)),
			IsTenFootInterface = function() return false end, SelectedObject = nil, MenuOpened = rec("gs.mo"), MenuClosed = rec("gs.mc"),
			GetPropertyChangedSignal = function(_, pn) return rec("gs." .. pn) end, AddSelectionParent = function() end, RemoveSelectionGroup = function() end },
		TweenService = { Create = function(_, obj, info, props)
			local kk = "tw" .. tostring(math.random())
			local cancelled = false
			local t = (type(info) == "table" and info[1]) or 0.2
			local delay = (type(info) == "table" and info[6]) or 0
			local rep = (type(info) == "table" and info[4]) or 0
			local tw
			tw = { PlaybackState = E.PlaybackState.Begin,
				Play = function()
					if rep and rep < 0 then return end -- infinite loops: leave the start state (renders show frame 0)
					sched(NOW + t + delay, function() if cancelled then return end for k2, v in props do obj[k2] = v end tw.PlaybackState = E.PlaybackState.Completed L.fire(kk, E.PlaybackState.Completed) end)
				end,
				Cancel = function() cancelled = true end, Pause = function() cancelled = true end, Destroy = function() cancelled = true end,
				Completed = rec(kk) }
			return tw
		end, GetValue = function(_, a) return a end },
		MarketplaceService = { PromptGamePassPurchase = function(_, _, id) table.insert(L.prompts, { "pass", id }) end,
			PromptProductPurchase = function(_, _, id) table.insert(L.prompts, { "product", id }) end,
			PromptGamePassPurchaseFinished = rec("gpf"), PromptProductPurchaseFinished = rec("ppf"),
			UserOwnsGamePassAsync = function() return false end, GetProductInfo = function() return { PriceInRobux = 99, Name = "x" } end },
		StarterGui = { GetCoreGuiEnabled = function(_, t) return L.coreOn[t.Name] == true end, SetCoreGuiEnabled = function(_, t, on) L.coreOn[t.Name] = on end,
			SetCore = function(_, n, d) table.insert(L.notes, type(d) == "table" and (d.Text or d.Title) or n) end, GetCore = function() return nil end },
		ContentProvider = { PreloadAsync = function() end, RequestQueueSize = 0 },
		Debris = { AddItem = function(_, o, t) task.delay(t or 10, function() pcall(function() o.Parent = nil end) end) end },
		HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, s) return serde.decode("json", s) end,
			GenerateGUID = function() return tostring(math.random(1e9)) end },
		SocialService = { PromptGameInvite = function() table.insert(L.prompts, { "invite" }) end, CanSendGameInviteAsync = function() return true end },
		BadgeService = { UserHasBadgeAsync = function() return false end },
		LocalizationService = { RobloxLocaleId = "en-us" },
		Chat = { },
		TextChatService = { },
		VRService = { VREnabled = false },
		HapticService = { IsVibrationSupported = function() return false end },
		ProximityPromptService = { PromptShown = rec("pps") },
		CollectionService = { GetTagged = function() return {} end, GetInstanceAddedSignal = function() return rec("cs") end, GetInstanceRemovedSignal = function() return rec("cs2") end, HasTag = function() return false end },
		PolicyService = { GetPolicyInfoForPlayerAsync = function() return { ArePaidRandomItemsRestricted = false } end },
		Teams = { },
		StarterPlayer = wrap(game:GetService("StarterPlayer")),
		ServerStorage = {},
	}
	for sname, s in services do
		if type(s) == "table" and rawget(s, "__real") == nil and getmetatable(s) == nil then
			if s.GetPropertyChangedSignal == nil then s.GetPropertyChangedSignal = function(_, pn) return rec("svc." .. sname .. "." .. pn) end end
			if s.Changed == nil then s.Changed = rec("svc." .. sname .. ".Changed") end
		end
	end
	L.services = services
	local gameProxy = setmetatable({}, { __index = function(_, k)
		if k == "GetService" then return function(_, n) local s = services[n] if s then return s end error("no mock service " .. n) end end
		if k == "PlaceId" then return 124238640493920 end
		if k == "PlaceVersion" then return 99 end
		if k == "JobId" then return "lune" end
		if k == "GameId" then return 10770059892 end
		if k == "Workspace" then return wsProxy end
		if k == "IsLoaded" then return function() return true end end
		if k == "Loaded" then return rec("loaded") end
		if k == "BindToClose" then return function() end end
		return services[k]
	end })
	L.gameProxy = gameProxy
	local modules = {}
	local env
	local function loadModule(m)
		local r = unwrap(m)
		if modules[r] ~= nil then return modules[r] end
		local src = (L.sourceOverride and L.sourceOverride[r:GetFullName()]) or r.Source
		local fn = luau.load(src, { debugName = r:GetFullName(), environment = L.envFor(r), injectGlobals = true })
		local res = fn()
		modules[r] = res
		return res
	end
	L.loadModule = loadModule
	function L.envFor(scriptInst)
		local e = {
			game = gameProxy, workspace = wsProxy, Workspace = wsProxy, script = wrap(scriptInst),
			require = function(m)
				if type(m) == "table" and rawget(m, "__real") and rawget(m, "__real"):IsA("ModuleScript") then return loadModule(m) end
				if typeof(m) == "Instance" and m:IsA("ModuleScript") then return loadModule(m) end
				if type(m) == "table" and m.__mock then return m.__mock end
				error("require? " .. tostring(m))
			end,
			Instance = { new = function(c, parent) local o = roblox.Instance.new(c) local w = wrap(o) if parent then w.Parent = parent end return w end },
			UDim2 = U2, UDim = roblox.UDim, Vector2 = V2, Vector3 = roblox.Vector3, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = E,
			ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint, NumberSequence = roblox.NumberSequence,
			NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, NumberRange = roblox.NumberRange, Rect = roblox.Rect, BrickColor = roblox.BrickColor,
			Font = roblox.Font, Faces = roblox.Faces, Axes = roblox.Axes, PhysicalProperties = roblox.PhysicalProperties, Ray = roblox.Ray,
			TweenInfo = { new = function(...) return { ... } end },
			Random = { new = function() return { NextNumber = function(_, a, b) a = a or 0 b = b or 1 return a + (b - a) * math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end },
			task = task, wait = task.wait, delay = task.delay, spawn = task.spawn, tick = function() return 1760000000 + NOW end, time = function() return NOW end,
			elapsedTime = function() return NOW end,
			UserSettings = function() return { GameSettings = { SavedQualityLevel = { Value = 5 }, MasterVolume = 1 }, GetService = function() return { SavedQualityLevel = { Value = 5 } } end } end,
			settings = function() return { Rendering = { QualityLevel = 5 } } end,
			typeof = function(x) if type(x) == "table" and rawget(x, "__real") then return "Instance" end return typeof(x) end,
			warn = function(...) print("[warn]", ...) end,
			os = { clock = function() return NOW end, time = function(t) if t then return os.time(t) end return math.floor(1760000000 + NOW) end, date = os.date, difftime = os.difftime },
			shared = {}, _G = {},
		}
		return e
	end
	function L.runLocalScript(s)
		local r = unwrap(s)
		local src = (L.sourceOverride and L.sourceOverride[r:GetFullName()]) or r.Source
		local fn = luau.load(src, { debugName = r:GetFullName(), environment = L.envFor(r), injectGlobals = true })
		runCo(fn)
	end
	return L
end

-- move a ScreenGui (cloned from StarterGui) into the emulated PlayerGui, with image ids from the place XML map
function L.mountGui(name, imageMap)
	local sg = L.game:GetService("StarterGui"):FindFirstChild(name)
	assert(sg, "no StarterGui." .. name)
	local c = sg:Clone()
	c.Parent = L.playerGui

	return c
end
-- imageMap entries: { path = "Icons/2/Icon" (child indices or names), id = "rbxassetid://..." } resolved by walk order
function L.applyImages(root, list)
	local i = 0
	local function walk(o)
		if o:IsA("ImageLabel") or o:IsA("ImageButton") then
			i += 1
			local e = list[i]
			if e then images[o] = e end
		end
		for _, c in o:GetChildren() do walk(c) end
	end
	walk(root)
end

-- run every LocalScript under a gui (in tree order)
function L.runScriptsIn(root, filter)
	for _, d in root:GetDescendants() do
		if d:IsA("LocalScript") and (not filter or filter(d)) then
			local ok = true
			pcall(function() ok = not d.Disabled end)
			if ok then L.runLocalScript(d) end
		end
	end
end

-- ===== dump for render_lib2.py =====
local function enc(v)
	local t = typeof(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } end
	if t == "UDim" then return { v.Scale, v.Offset } end
	if t == "Vector2" then return { v.X, v.Y } end
	if t == "Color3" then return { v.R, v.G, v.B } end
	if t == "ColorSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value.R, k.Value.G, k.Value.B }) end return o end
	if t == "NumberSequence" then local o = {} for _, k in v.Keypoints do table.insert(o, { k.Time, k.Value }) end return o end
	if t == "EnumItem" then return v.Name end
	if t == "Font" then return v.Family end
	if t == "Rect" then return { v.Min.X, v.Min.Y, v.Max.X, v.Max.Y } end
	if type(v) == "userdata" then return tostring(v) end
	return v
end
local PROPS = { "Size", "Position", "AnchorPoint", "Rotation", "Visible", "ZIndex", "BackgroundColor3", "BackgroundTransparency",
	"ClipsDescendants", "ImageColor3", "ImageTransparency", "ScaleType", "TileSize", "ImageRectOffset", "ImageRectSize", "SliceCenter",
	"Text", "TextSize", "TextScaled", "TextWrapped", "TextColor3", "TextTransparency", "TextXAlignment", "TextYAlignment", "LineHeight", "Font", "PlaceholderText",
	"CornerRadius", "Thickness", "Color", "Transparency", "ApplyStrokeMode", "Offset", "Scale", "CanvasSize", "ScrollBarThickness",
	"ScrollBarImageColor3", "Enabled", "DisplayOrder", "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom", "MaxTextSize", "MinTextSize",
	"CanvasPosition", "RichText" }
function L.dump(i)
	local o = { c = i.ClassName, n = i.Name, p = {}, k = {} }
	for _, pn in PROPS do local ok, v = pcall(function() return i[pn] end) if ok and v ~= nil then o.p[pn] = enc(v) end end
	if (i:IsA("ImageLabel") or i:IsA("ImageButton")) then o.p.Image = contentImage(i) end
	if i:IsA("GuiObject") then local pos, size, k = absRect(i) o.a = { pos.X, pos.Y, size.X, size.Y } o.s = k end
	for _, ch in i:GetChildren() do table.insert(o.k, L.dump(ch)) end
	return o
end
function L.writeDump(path, guis, layout)
	local t = { guis = {}, layout = layout or {} }
	t.layout.vp = { L.VP.X, L.VP.Y }
	for _, g in guis do table.insert(t.guis, L.dump(g)) end
	fs.writeFile(path, serde.encode("json", t))
end
return L
