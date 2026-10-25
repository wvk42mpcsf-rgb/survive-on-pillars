-- harness_v341_bag.luau <place.rbxl>: v341 "Backpack full!" kill-feed toast ONCE per fill (real RoundUILocalScript from the place).
-- Simulates the server exactly as ItemCap + RoundSystem do it: a 10 s item tick that, while the bag is full, calls ItemCap.toast,
-- which is gated to once per 15 s -> the client gets "BackpackFull" every 20 s. Old code: a toast each time. v341: one per fill.
local process = require("@lune/process"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local PLACE = process.args[1]
L.setup({ place = PLACE, vp = roblox.Vector2.new(1920, 1080), touch = false, mouse = true, attrs = { InRound = true, CurrentKit = "Swimmer" } })
local RS = L.game:GetService("ReplicatedStorage")
local SG = L.game:GetService("StarterGui")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local rui = find(SG, "RoundUILocalScript")
print("INFO RoundUILocalScript has v341 block:", string.find(rui.Source, "v341Bag", 1, true) ~= nil)
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local s = roblox.Instance.new("LocalScript") s.Name = "RoundUILocalScript" s.Source = rui.Source s.Parent = holder
L.runLocalScript(s) L.advance(0.5)
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local ui = L.playerGui:FindFirstChild("RoundUI")
L.check(ui ~= nil, "RoundUI built")
L.fire(key, "RoundStart", "") L.advance(0.3)
local MAX, TEXT = 6, "Backpack full! (6 items)"
local function bp() return L.playerFolder:FindFirstChildOfClass("Backpack") end
local function tool(name, starter) local t = roblox.Instance.new("Tool") t.Name = name if starter then t:SetAttribute("SOPStarter", true) end t.Parent = bp() return t end
local function count() local n = 0 for _, t in bp():GetChildren() do if t:IsA("Tool") and not t:GetAttribute("SOPStarter") then n += 1 end end return n end
-- toast counter: every new KillToast whose text says Backpack full
local seen, total = {}, 0
local function scan()
	for _, d in ui:GetDescendants() do
		if d.Name == "KillToast" and not seen[d] then
			seen[d] = true
			for _, x in d:GetDescendants() do
				if x:IsA("TextLabel") and string.find(x.Text, "Backpack full", 1, true) then total += 1 L.lastText = x.Text break end
			end
		end
	end
end
-- the server: 10 s item tick; full -> ItemCap.toast (15 s gate) -> FireClient BackpackFull
local lastToast = -1e9
local function server(seconds)
	local before = total
	for _ = 1, math.floor(seconds / 10) do
		if count() >= MAX and L.now() - lastToast >= 15 then lastToast = L.now() L.fire(key, "BackpackFull", TEXT) end
		for _ = 1, 20 do L.advance(0.5) scan() end
	end
	return total - before
end
tool("Sword", true)
for i = 1, MAX do tool("Item" .. i) end
L.check(count() == MAX, "bag holds " .. MAX .. " items + the Sword")
-- A: bag stays full for 90 s
local nA = server(90)
L.check(nA == 1, "A: bag full for 90 s -> the toast shows ONCE (" .. nA .. " toasts; the old code shows one every 20 s)")
L.check(L.lastText == TEXT, "A: toast text unchanged (" .. tostring(L.lastText) .. ")")
-- B: a refused ground pickup (a 7th tool lands in the bag and is put back on the ground) -> still full, no re-arm
local extra = tool("GroundItem") L.fire(L.key(bp(), "ev.ChildAdded"), extra) L.advance(0.05)
extra.Parent = nil L.fire(L.key(bp(), "ev.ChildRemoved"), extra) L.advance(0.5)
lastToast = -1e9 L.fire(key, "BackpackFull", TEXT) L.advance(0.5) scan()
local nB = server(40)
L.check(nB == 0, "B: refused pickup while full -> no new toast (" .. nB .. ")")
-- C: one item used up (a free slot), then the next tick fills the bag again -> exactly one new toast
local used = bp():FindFirstChild("Item3") used.Parent = nil L.fire(L.key(bp(), "ev.ChildRemoved"), used) L.advance(1)
L.check(count() == MAX - 1, "C: a free slot (" .. count() .. "/" .. MAX .. ")")
local nC0 = server(10)
L.check(nC0 == 0, "C: no toast while there is room (" .. nC0 .. ")")
tool("Item3b") -- the 10 s grant fills the bag again
local nC = server(60)
L.check(nC == 1, "C: bag filled again -> one new toast, then quiet for 60 s (" .. nC .. ")")
-- D: a toast that arrives before the 6th tool has replicated still counts as the one toast; the tool arriving can't re-arm it
local last = bp():FindFirstChild("Item6") last.Parent = nil L.fire(L.key(bp(), "ev.ChildRemoved"), last) L.advance(1)
lastToast = -1e9 L.fire(key, "BackpackFull", TEXT) L.advance(0.5) scan() -- server already full, client still sees 5
local late = tool("Item6b") L.fire(L.key(bp(), "ev.ChildAdded"), late) L.advance(0.5)
local nD = server(60)
L.check(total >= 1 and nD == 0, "D: late-replicated tool -> no repeat (" .. nD .. ")")
-- E: a new life (new Backpack + body) re-arms it
L.respawn() L.advance(0.5)
tool("Sword", true) for i = 1, MAX do tool("Life2Item" .. i) end
lastToast = -1e9
local nE = server(60)
L.check(nE == 1, "E: new life, bag full again -> one toast (" .. nE .. ")")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 200)) end
print("RESULT " .. (L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails)))
