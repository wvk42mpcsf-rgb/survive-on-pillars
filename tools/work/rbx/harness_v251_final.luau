-- harness_v251_final.luau <place.rbxl> <dev> [dumpPrefix]: v251 FINAL 3! / FINAL 2! callout, real RoundUILocalScript + CenterPopupV2 from the BUILT place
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
L.check(rui and string.find(rui.Source, "v251Final", 1, true) ~= nil, "BUILT place: RoundUILocalScript has the v251 callout")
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
-- A: 12 -> 3 -> 2
round(12)
L.check(state() == "-", "A: no callout at round start (12)")
alive(5) L.advance(0.6) L.check(state() == "-", "A: no callout at 5")
alive(3) L.advance(0.6) frames(10)
local w, s = state()
L.check(w == "FINAL 3!" and s == "STAY ON!", "A: FINAL 3! with STAY ON! (" .. w .. " | " .. s .. ")")
L.check(pop.Visible and find(pop, "WordText").Text == "FINAL 3!" and find(pop, "SubChip").Visible and find(pop, "SubText").Text == "STAY ON!", "A: CenterPopupV2 ribbon shows FINAL 3! + STAY ON! chip")
L.advance(2.5) L.check(state() == "-", "A: FINAL 3! gone after ~1.7 s")
alive(2) L.advance(0.6) frames(10)
w, s = state()
L.check(w == "FINAL 2!" and s == "1V1! WIN IT!", "A: FINAL 2! with 1V1! WIN IT! (" .. w .. " | " .. s .. ")")
L.check(pop.Visible and find(pop, "WordText").Text == "FINAL 2!" and find(pop, "Burst").Visible and find(pop, "SubText").Text == "1V1! WIN IT!", "A: ribbon FINAL 2! with burst + 1V1! WIN IT! chip")
local b = find(pop, "Burst").ImageColor3
L.check(math.abs(b.R - 1) < 0.01 and b.B < 0.3, "A: FINAL 2! burst is gold")
local ic = find(pop, "IconL")
local icImg = "" if ic then for _, ch in ic:GetDescendants() do if ch:IsA("ImageLabel") then icImg = ch.Image end end end
L.check(string.find(icImg, "125136464314563", 1, true) ~= nil, "A: FINAL 2! uses the trophy icon (" .. icImg .. ")")
if DUMP then L.writeDump(DUMP .. "_final2_" .. DEV .. ".json", { cpg }) end
L.advance(2.5)
-- B: same round, back to 3 / 2 again -> no repeat
alive(3) L.advance(0.6) L.check(state() == "-", "B: FINAL 3! only once per round")
alive(2) L.advance(0.6) L.check(state() == "-", "B: FINAL 2! only once per round")
L.advance(2)
-- C: a round that starts with 2 -> no callout
round(2) L.advance(0.6) L.check(state() == "-", "C: round of 2 -> no FINAL 2!")
alive(2) L.advance(0.6) L.check(state() == "-", "C: still none")
-- D: SUDDEN DEATH up when it hits 3 -> FINAL 3! waits for it
round(8)
L.fire(key, "SuddenDeath", "SUDDEN DEATH!") L.advance(0.1)
alive(3) L.advance(0.8)
L.check(state() == "SUDDEN DEATH!", "D: SUDDEN DEATH! not cut off")
L.advance(2.2) frames(5)
w = state()
L.check(w == "FINAL 3!", "D: FINAL 3! after SUDDEN DEATH! ends (" .. w .. ")")
if DUMP then L.writeDump(DUMP .. "_final3_" .. DEV .. ".json", { cpg }) end
L.advance(2.5)
-- E: count drops past 3 before it can show -> no stale FINAL 3!
round(8)
L.fire(key, "SuddenDeath", "SUDDEN DEATH!") L.advance(0.1)
alive(3) L.advance(0.3) alive(2) L.advance(3.0) frames(5)
w = state()
L.check(w == "FINAL 2!" , "E: skips the stale FINAL 3!, shows FINAL 2! (" .. w .. ")")
L.advance(2.5)
-- F: you get eliminated at 3 -> your ELIMINATED! is not replaced by FINAL 2!
round(8)
alive(3) L.advance(2.5)
L.fire("Died") L.advance(0.1)
alive(2) L.advance(1.0)
w = state()
L.check(w == "ELIMINATED!" or w == "-", "F: ELIMINATED! not replaced (" .. w .. ")")
L.advance(3)
L.check(state() ~= "FINAL 2!", "F: no FINAL 2! after your own elimination")
-- G: watching (not in the round) -> callout without the chip
L.pattrs.InRound = false
round(8) alive(3) L.advance(0.6) frames(5)
w, s = state()
L.check(w == "FINAL 3!" and s == "" and not find(pop, "SubChip").Visible, "G: spectator gets FINAL 3! without a chip (" .. w .. " | " .. s .. ")")
L.advance(2.5)
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 200)) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
