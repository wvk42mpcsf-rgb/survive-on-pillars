-- harness_v13_server.luau: GlobalLuckService + LeaderboardManager.ProcessReceipt (v13) with two simulated servers
-- sharing one mocked MemoryStore + MessagingService and a virtual clock.
local fs = require("@lune/fs"); local luau = require("@lune/luau")
local DIR = "/home/user/tab/work/rbx/patch_shop/v14/"
local NOW = 1760000000.0
local fails = 0
local function check(cond, msg) if cond then print("PASS", msg) else fails += 1 print("FAIL", msg) end end

-- virtual scheduler
local queue = {}
local function schedule(at, fn, ...) table.insert(queue, { at = at, fn = fn, args = { ... } }) end
local function advance(sec)
	local target = NOW + sec
	while true do
		table.sort(queue, function(a, b) return a.at < b.at end)
		local j = queue[1]
		if not j or j.at > target then break end
		table.remove(queue, 1)
		NOW = math.max(NOW, j.at)
		j.fn(table.unpack(j.args))
	end
	NOW = target
end
local function mkTask()
	return {
		spawn = function(fn, ...) local co = coroutine.create(fn) local ok, e = coroutine.resume(co, ...) if not ok then error(e) end end,
		defer = function(fn, ...) schedule(NOW, fn, ...) end,
		delay = function(t, fn, ...) schedule(NOW + (t or 0), fn, ...) end,
		wait = function(t)
			local co = coroutine.running()
			schedule(NOW + (t or 0.03), function() coroutine.resume(co) end)
			coroutine.yield()
		end,
	}
end

-- shared store
local STORE = {}
local storeDown = false
local writes = 0
local function sortedMap()
	return {
		UpdateAsync = function(_, key, fn, exp)
			if storeDown then error("MemoryStore: request throttled / unavailable") end
			local cur = STORE[key]
			local nv = fn(cur and table.clone(cur) or nil)
			if nv ~= nil then STORE[key] = nv writes += 1 end
			return nv
		end,
		GetAsync = function(_, key) if storeDown then error("down") end return STORE[key] end,
	}
end
local subs = {}
local Messaging = { PublishAsync = function(_, topic, data) for _, s in ipairs(subs) do if s.topic == topic then s.fn({ Data = data, Sent = NOW }) end end end,
	SubscribeAsync = function(_, topic, fn) table.insert(subs, { topic = topic, fn = fn }) return { Disconnect = function() end } end }

local function signal()
	local s = { fns = {} }
	function s:Connect(fn) table.insert(self.fns, fn) return { Disconnect = function() end } end
	function s:Fire(...) for _, f in ipairs(self.fns) do f(...) end end
	return s
end

local cfgSrc = fs.readFile(DIR .. "ShopConfig.lua")
local function newServer(name, isStudio)
	local attrs = {}
	local ws = { SetAttribute = function(_, k, v) attrs[k] = v end, GetAttribute = function(_, k) return attrs[k] end, attrs = attrs }
	local rsKids = {}
	local cfg = luau.load(cfgSrc, { environment = {}, injectGlobals = true })()
	local RS = {
		WaitForChild = function(_, n) if n == "ShopConfig" or n == "ShopProducts" then return { __cfg = cfg } end return rsKids[n] end,
		FindFirstChild = function(_, n) return rsKids[n] end,
	}
	local players = {}
	local Players = { GetPlayers = function() return players end, PlayerAdded = signal(), PlayerRemoving = signal(),
		GetPlayerByUserId = function(_, id) for _, p in ipairs(players) do if p.UserId == id then return p end end end }
	local function mkInstance(cls)
		local o = { ClassName = cls, Value = 0 }
		return setmetatable(o, { __newindex = function(t, k, v)
			if k == "Parent" and v == RS then rawset(t, k, v) rsKids[t.Name] = t return end
			rawset(t, k, v)
		end })
	end
	local NumberValueIsA = function(self, c) return c == self.ClassName end
	local env
	local loaded = {}
	local MPS = {}
	local SSSKids = {}
	local SSS = { WaitForChild = function(_, n) return SSSKids[n] end, FindFirstChild = function(_, n) return SSSKids[n] end }
	local services = {
		Players = Players, ReplicatedStorage = RS, ServerScriptService = SSS,
		RunService = { IsStudio = function() return isStudio end },
		MemoryStoreService = { GetSortedMap = function() return sortedMap() end },
		MessagingService = Messaging,
		MarketplaceService = MPS,
		DataStoreService = { GetOrderedDataStore = function() return { SetAsync = function() end } end },
	}
	MPS.PromptGamePassPurchaseFinished = signal()
	MPS.GetProductInfo = function() return { PriceInRobux = 2499 } end
	local game = { GetService = function(_, n) return services[n] or error("no service " .. n) end }
	local function req(m)
		if type(m) == "table" and m.__cfg then return m.__cfg end
		if type(m) == "table" and m.__mod then
			if loaded[m.__mod] then return loaded[m.__mod] end
			loaded[m.__mod] = luau.load(fs.readFile(DIR .. m.__mod .. ".lua"), { debugName = m.__mod, environment = env, injectGlobals = true })()
			return loaded[m.__mod]
		end
		if type(m) == "table" and m.__util then return m.__util end
		error("req?")
	end
	SSSKids.GlobalLuckService = { __mod = "GlobalLuckService" }
	SSSKids.ServerUtil = { __util = { addCoins = function(_, p, n) p.coins = (p.coins or 0) + n return true end,
		addAttribute = function(_, p, a, n) p.attrs[a] = (p.attrs[a] or 0) + n end } }
	env = {
		game = game, workspace = setmetatable(ws, { __index = function(_, k) if k == "WaitForChild" then return function() return nil end end end }),
		require = req, task = mkTask(), warn = function(...) print("  [warn " .. name .. "]", ...) end,
		Instance = { new = function(c) local o = mkInstance(c) o.IsA = NumberValueIsA return o end },
		DateTime = { now = function() return { UnixTimestamp = math.floor(NOW), UnixTimestampMillis = math.floor(NOW * 1000) } end },
		Enum = { ProductPurchaseDecision = { PurchaseGranted = "PurchaseGranted", NotProcessedYet = "NotProcessedYet" }, InfoType = { Product = "Product", GamePass = "GamePass" } },
		os = os, math = math, table = table, string = string, pcall = pcall, error = error, tostring = tostring, tonumber = tonumber, type = type, ipairs = ipairs, pairs = pairs, assert = assert, print = print,
	}
	local S = req({ __mod = "GlobalLuckService" }).start()
	-- the receipt handler
	local lb = luau.load(fs.readFile(DIR .. "LeaderboardManager.lua"), { debugName = "LB", environment = env, injectGlobals = true })
	local co = coroutine.create(lb)
	local ok, e = coroutine.resume(co)
	if not ok then error(e) end
	local function addPlayer(uid, dn)
		local p = { UserId = uid, Name = dn, DisplayName = dn, attrs = { DataLoaded = true }, Parent = true }
		p.GetAttribute = function(self, k) return self.attrs[k] end
		p.SetAttribute = function(self, k, v) self.attrs[k] = v end
		p.GetAttributeChangedSignal = function() return signal() end
		table.insert(players, p)
		return p
	end
	return { S = S, ws = ws, RS = RS, rsKids = rsKids, MPS = MPS, addPlayer = addPlayer, cfg = cfg, env = env }
end

local A = newServer("A", false)
local B = newServer("B", false)
local pa = A.addPlayer(101, "Nguyen")
local pid = A.cfg.Products.Global2xLuck1h.productId
check(pid == 3717583297, "ShopConfig product id 3717583297")
local fired = {}
A.rsKids.ShopRewardGranted = { FireClient = function(_, p, info) table.insert(fired, info) end }

check(A.ws.attrs.GlobalLuck2x == false, "A: luck off at start")
local function receipt(srv, uid, purchaseId)
	local r
	local co = coroutine.create(function() r = srv.MPS.ProcessReceipt({ PlayerId = uid, ProductId = pid, PurchaseId = purchaseId, CurrencySpent = 2499 }) end)
	local ok, e = coroutine.resume(co)
	if not ok then error(e) end
	return r
end
local t0 = math.floor(NOW)
check(receipt(A, 101, "P1") == "PurchaseGranted", "buy #1 granted")
check(STORE.GlobalLuckEnd and STORE.GlobalLuckEnd.endsAt == t0 + 3600, "store end = now + 3600")
check(A.ws.attrs.GlobalLuck2x == true and A.ws.attrs.GlobalLuckEndsAt == t0 + 3600, "A: luck ON, endsAt attr")
check(A.rsKids.GlobalLuckEndsAt and A.rsKids.GlobalLuckEndsAt.Value == t0 + 3600, "A: ReplicatedStorage.GlobalLuckEndsAt NumberValue")
check(B.ws.attrs.GlobalLuck2x == true and B.ws.attrs.GlobalLuckEndsAt == t0 + 3600, "B: got it instantly via MessagingService")
check(fired[1] and fired[1].type == "globalluck" and fired[1].amount == 3600, "client reward event {type=globalluck, amount=3600}")
check(pa.attrs.RobuxSpent == 2499, "RobuxSpent tracked once")
advance(600)
check(receipt(A, 101, "P2") == "PurchaseGranted", "buy #2 (10 min later) granted")
check(STORE.GlobalLuckEnd.endsAt == t0 + 7200, "stacks: end = old end + 3600 (2 h total from first buy)")
check(B.ws.attrs.GlobalLuckEndsAt == t0 + 7200, "B updated to stacked end")
-- same PurchaseId retried on server B (player rejoined there): must not add an hour
B.addPlayer(101, "Nguyen")
local w0 = writes
check(receipt(B, 101, "P2") == "PurchaseGranted", "retry of P2 on server B returns PurchaseGranted")
check(STORE.GlobalLuckEnd.endsAt == t0 + 7200 and writes == w0, "retry of P2 did NOT add an hour (idempotent across servers)")
check(receipt(A, 101, "P2") == "PurchaseGranted" and STORE.GlobalLuckEnd.endsAt == t0 + 7200, "retry on A (in-server dedupe) no extra hour")
-- store down -> NotProcessedYet, nothing granted
storeDown = true
check(receipt(A, 101, "P3") == "NotProcessedYet", "store write fails -> NotProcessedYet (Roblox retries)")
check(STORE.GlobalLuckEnd.endsAt == t0 + 7200, "failed write changed nothing")
storeDown = false
advance(5)
check(receipt(A, 101, "P3") == "PurchaseGranted" and STORE.GlobalLuckEnd.endsAt == t0 + 10800, "retry after the store is back -> +1 h (3 h stacked)")
-- a NEW server C starting mid-hour picks it up from the store poll
local C = newServer("C", false)
check(C.ws.attrs.GlobalLuckEndsAt == t0 + 10800 and C.ws.attrs.GlobalLuck2x == true, "new server C reads the running timer from MemoryStore at start")
-- missed broadcast: B misses a message, poll fixes it within 30 s
STORE.GlobalLuckEnd = { endsAt = t0 + 14400, ids = STORE.GlobalLuckEnd.ids }
advance(31)
check(B.ws.attrs.GlobalLuckEndsAt == t0 + 14400, "B: fallback poll (30 s) picks up a change it missed")
-- expiry
advance((t0 + 14400) - NOW + 1)
check(A.ws.attrs.GlobalLuck2x == false and B.ws.attrs.GlobalLuck2x == false and C.ws.attrs.GlobalLuck2x == false, "all servers flip OFF when the time runs out")
-- buy after expiry starts from now, not from the old end
local tn = math.floor(NOW)
check(receipt(A, 101, "P4") == "PurchaseGranted" and STORE.GlobalLuckEnd.endsAt == tn + 3600, "buy after expiry: end = now + 3600")
-- legacy pass owner does not turn luck on (switch off)
advance(3700)
pa.attrs.Pass_Global2xLuck = true
A.S.refresh()
check(A.ws.attrs.GlobalLuck2x == false, "old gamepass owner in server does NOT turn luck on (LegacyPassGivesServerLuck=false)")
-- Studio fallback
local D = newServer("D", true)
D.addPlayer(7, "Studio")
storeDown = true
D.rsKids.ShopRewardGranted = { FireClient = function() end }
check(receipt(D, 7, "S1") == "PurchaseGranted" and D.ws.attrs.GlobalLuck2x == true, "Studio without API access: applied to that server only")
storeDown = false
-- KitHandler reads workspace GlobalLuck2x per roll (unchanged)
print(fails == 0 and "ALL SERVER CHECKS PASSED" or ("FAILURES: " .. fails))
