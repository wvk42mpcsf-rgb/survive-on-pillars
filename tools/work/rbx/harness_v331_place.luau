-- harness_v331_place.luau <place.rbxl> <dev>: v331 ELIMINATED! placing (#N OF M) whatever order the server messages and your own Died arrive; real RoundUILocalScript + CenterPopupV2 from the BUILT place (Tab worker 54a19786, Oct 19 2026)
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local PLACE, DEV, DUMP = process.args[1], process.args[2] or "pc", process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = { InRound = true, CurrentKit = "Phantom" } })
local SHARED = {}
local origEnv = L.envFor
L.envFor = function(s) local e = origEnv(s) e.shared = SHARED return e end
local RS = L.game:GetService("ReplicatedStorage")
local SG = L.game:GetService("StarterGui")
local SPS = L.game:GetService("StarterPlayer").StarterPlayerScripts
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local rui = find(SG, "RoundUILocalScript")
L.check(rui ~= nil, "BUILT place: RoundUILocalScript found")
L.check(string.find(SPS.CenterPopupV2.Source, '["FINAL 2!"]', 1, true) ~= nil, "BUILT place: CenterPopupV2 knows FINAL 2!")
L.check(SG.BlessingsGUI.ResetOnSpawn == false, "BUILT place: BlessingsGUI.ResetOnSpawn false")
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local function run(name, srcText)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = srcText s.Parent = holder
	L.runLocalScript(s)
end
run("RoundUILocalScript", rui.Source) L.advance(0.3)
for _, n in { "RoundUISkin", "RoundPopupSkin" } do if SPS:FindFirstChild(n) then run(n, SPS[n].Source) end end
run("CenterPopupV2", SPS.CenterPopupV2.Source)
L.advance(0.5)
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local ui = L.playerGui:FindFirstChild("RoundUI")
local cpg = L.playerGui:FindFirstChild("CenterPopupGUI")
L.check(ui ~= nil and cpg ~= nil, "RoundUI + CenterPopupGUI built")
local cp, word = find(ui, "CenterPopup"), find(ui, "PopupText")
local sub = find(ui, "PopupSubText")
local pop = find(cpg, "Popup")
local function frames(n) for i = 1, n do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end end
local function state() return cp.Visible and word.Text or "-", sub and sub.Text or "" end
local function round(total) L.fire(key, "RoundStart", "") L.advance(0.2) L.fire(key, "AliveCount", total .. " players remaining") L.advance(0.3) end
local function alive(n) L.fire(key, "AliveCount", n .. " players remaining") end

local function inRound(v) L.pattrs.InRound = v L.fire("pa.InRound") end
local function feed(t) L.fire(key, "KillFeed", t) end
local function eliminatedSub()
	-- the ELIMINATED! popup's sub line, from the old popup (RoundUI) or the ribbon (CenterPopupV2)
	local w, s = state()
	local ribbonWord = pop and find(pop, "WordText") and find(pop, "WordText").Text or ""
	local ribbonSub = pop and find(pop, "SubText") and find(pop, "SubText").Text or ""
	if ribbonWord == "ELIMINATED!" and pop.Visible then return "ELIMINATED!", ribbonSub end
	return w, s
end
local function settle() L.advance(3.5) frames(3) end
-- A (the v329 clip): 12 start, 9 alive, the SERVER kills you: InRound off, "<you> was eliminated!", AliveCount 8, THEN your Died
round(12) alive(9) L.advance(0.5)
inRound(false) feed("Nguyen was eliminated! ") alive(8) L.advance(0.05)
L.fire("Died") L.advance(0.1) frames(5)
local w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#9 OF 12", "A: server-first knock-off at 9 alive -> #9 OF 12 (" .. w .. " | " .. s .. ")")
settle() inRound(true)
-- B: your Died first (old order), then the server's messages -> still #9 OF 12
round(12) alive(9) L.advance(0.5)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#9 OF 12", "B: Died-first at 9 alive -> #9 OF 12 (" .. w .. " | " .. s .. ")")
inRound(false) feed("Nguyen was eliminated! ") alive(8)
settle() inRound(true)
-- C: drowned (WaterDeath, then KillFeed, then AliveCount, then Died) at 5 -> #5 OF 12
round(12) alive(5) L.advance(0.5)
inRound(false) L.fire(key, "WaterDeath", "Nguyen drowned!") feed("Nguyen was eliminated! ") alive(4) L.advance(0.05)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#5 OF 12", "C: server-first drown at 5 alive -> #5 OF 12 (" .. w .. " | " .. s .. ")")
settle() inRound(true)
-- D: SOMEONE ELSE goes out first (9 -> 8), then you (server-first) -> #8 OF 12
round(12) alive(9) L.advance(0.5)
feed("Bot_3 was eliminated! ") alive(8) L.advance(0.5)
inRound(false) feed("Nguyen was eliminated! ") alive(7) L.advance(0.05)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#8 OF 12", "D: other player out first, then you at 8 -> #8 OF 12 (" .. w .. " | " .. s .. ")")
settle() inRound(true)
-- E: a player whose name only STARTS with yours ("Nguyen2") goes out: not you -> you keep the live count
round(12) alive(6) L.advance(0.5)
feed("Nguyen2 was eliminated! ") alive(5) L.advance(0.5)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#5 OF 12", "E: Nguyen2 is not you -> #5 OF 12 (" .. w .. " | " .. s .. ")")
settle() inRound(true)
-- F: the last 2, server-first: 2 -> 1 -> you get SO CLOSE! #2 (was: no placing at all)
round(12) alive(2) L.advance(0.5)
inRound(false) feed("Nguyen was eliminated! ") alive(1) L.advance(0.05)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "SO CLOSE! #2 OF 12", "F: server-first at the final 2 -> SO CLOSE! #2 OF 12 (" .. w .. " | " .. s .. ")")
settle() inRound(true)
-- G: a new round forgets the last round's place
round(10) alive(10) L.advance(0.5)
L.fire("Died") L.advance(0.1) frames(5)
w, s = eliminatedSub()
L.check(w == "ELIMINATED!" and s == "#10 OF 10", "G: new round, Died-first at 10 -> #10 OF 10, not last round's (" .. w .. " | " .. s .. ")")
settle()
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 200)) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
