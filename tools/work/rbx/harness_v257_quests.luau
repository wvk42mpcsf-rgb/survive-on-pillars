-- harness_v257_quests.luau <place.rbxl> <dev> <QuestsView.lua>  (Tab, v257, Oct 15 2026)
-- Nguyen 9:06 PM Oct 14: "players shouldn't be able to see the quests gui when they are in the round". Loads the REAL place
-- in the emulator, swaps in the v257 QuestsView (memory only), and checks: drawer + tab shown in the lobby; hidden the
-- moment InRound turns on (an open drawer closes, QuestsOpen false); stays hidden if something re-shows it mid-round;
-- back (tab shown, drawer closed) when InRound turns off.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("./lib_harness")
local PLACE, DEV, NEWSRC = process.args[1], process.args[2] or "ipad", process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = { CurrentKit = "Phantom", InRound = false } })
local RS = L.game:GetService("ReplicatedStorage")
for _, rn in { "DailyQuestUpdate", "ClaimDailyQuest" } do
	if not RS:FindFirstChild(rn) then local re = roblox.Instance.new("RemoteEvent") re.Name = rn re.Parent = RS end
end
local g = L.mountGui("QuestsGUI")
local ls = g:FindFirstChild("QuestsView", true)
L.check(ls ~= nil, "QuestsView present in the place")
ls.Source = fs.readFile(NEWSRC)
L.runLocalScript(ls)
L.advance(0.6)
local function frames(n) for i = 1, n do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end end
local cont = g:FindFirstChild("Container")
local tab = cont and cont:FindFirstChild("Tab", true)
local function shown(o) local x = o while x and x ~= g do if x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return g.Enabled end
L.check(cont ~= nil and tab ~= nil, "drawer Container + Tab built")
L.check(shown(tab), "lobby: quests tab visible")
-- open it in the lobby
L.wrap(g):SetAttribute("ToggleQuests", 1) L.advance(0.5) frames(10)
L.check(g:GetAttribute("QuestsOpen") == true, "lobby: drawer opens")
-- round starts (the server sets InRound)
L.player:SetAttribute("InRound", true) L.advance(0.3) frames(10)
L.check(not shown(tab) and not shown(cont), "in round: quests drawer AND tab hidden")
L.check(g:GetAttribute("QuestsOpen") ~= true, "in round: the open drawer was closed (action buttons not hidden by it)")
L.check(g:GetAttribute("RoundHidden") == true, "in round: RoundHidden marker set")
-- something else shows it mid-round (a panel closing restores Container.Visible, a respawn ...)
L.wrap(cont).Visible = true L.advance(0.1) frames(5)
L.check(not shown(cont), "in round: re-shown by another script -> hidden again at once")
L.wrap(g):SetAttribute("ToggleQuests", 2) L.advance(0.5) frames(5)
L.check(not shown(cont) and g:GetAttribute("QuestsOpen") ~= true, "in round: the toggle can't open it (not even invisibly)")
-- round over / died -> back in the lobby
L.player:SetAttribute("InRound", false) L.advance(0.3) frames(10)
L.check(shown(tab), "lobby again: quests tab visible")
L.check(g:GetAttribute("RoundHidden") == false, "lobby again: RoundHidden cleared")
L.wrap(g):SetAttribute("ToggleQuests", 3) L.advance(0.5) frames(10)
L.check(g:GetAttribute("QuestsOpen") ~= nil, "lobby again: drawer still toggles")
local errs = L.errors and #L.errors or 0
L.check(errs == 0, "no script errors (" .. tostring(errs) .. ")")
print(L.fails == 0 and "ALL PASS" or ("FAILS " .. L.fails))
