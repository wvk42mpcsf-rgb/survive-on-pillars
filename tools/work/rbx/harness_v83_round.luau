-- harness_v80_round.luau <old|new> <scenario>: RoundUI rebuilt on respawn (Tab, day shift Oct 11 2026)
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local MODE, SC = process.args[1] or "new", process.args[2] or "elim"
L.setup({ vp = roblox.Vector2.new(844, 390), touch = true, mouse = false, attrs = { InRound = true } })
local SHARED = {}
local origEnv = L.envFor
L.envFor = function(s) local e = origEnv(s) e.shared = SHARED return e end
local D = "/home/user/tab/work/rbx/day/v83p/" .. MODE .. "/"
local RS = L.game:GetService("ReplicatedStorage")
if not RS:FindFirstChild("RoundUIEvent") then local e = roblox.Instance.new("RemoteEvent") e.Name = "RoundUIEvent" e.Parent = RS end
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local function run(name, file)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = fs.readFile(file) s.Parent = holder
	L.runLocalScript(s)
end
local function build() run("RoundUILocalScript", D .. "RoundUILocalScript.lua") L.advance(0.02) end
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local function ui() return L.playerGui:FindFirstChild("RoundUI") end
local function count() local n = 0 for _, c in L.playerGui:GetChildren() do if c.Name == "RoundUI" then n += 1 end end return n end
run("RoundPopupSkin", D .. "RoundPopupSkin.lua")
L.advance(0.1)
if SC == "elim" then
	build()
	L.fire(key, "RoundStart", "") L.advance(0.3)
	L.fire("Died") L.advance(0.6) -- RespawnTime 0.6
	local p1 = find(ui(), "CenterPopup")
	print("before respawn popup visible", p1.Visible, find(p1, "PopupText").Text)
	build() L.advance(0.2)
	local p = find(ui(), "CenterPopup")
	L.check(count() == 1, "one RoundUI after the rebuild")
	L.check(p.Visible and find(p, "PopupText").Text:find("ELIMINATED") ~= nil, "ELIMINATED popup still up after the respawn rebuild")
	L.advance(1.5)
	L.check(not p.Visible, "popup gone by 1.8 s after death (" .. tostring(p.Visible) .. ")")
elseif SC == "winmorph" then
	build()
	L.fire(key, "Winner", "Nguyen won the round!") L.fire(key, "ResetToLobby", "") L.advance(0.05)
	build() L.advance(0.3)
	local m = find(ui(), "WinnerModal")
	L.check(count() == 1, "one RoundUI after the rebuild")
	L.check(m.Visible and find(m, "WinnerName").Text == "Nguyen won the round!", "winner card still up after the kit respawn: " .. tostring(m.Visible) .. " " .. find(m, "WinnerName").Text)
	L.advance(7)
	L.check(not m.Visible, "card closes on its own ~7 s after it first showed")
elseif SC == "winmissed" then
	-- the old build was removed before its handler ran: only RoundPopupSkin heard "Winner"
	L.fire(key, "Winner", "Bot_Zed won the round!") L.advance(0.1)
	build() L.advance(0.3)
	local m = find(ui(), "WinnerModal")
	L.check(m.Visible and find(m, "WinnerName").Text == "Bot_Zed won the round!", "new build shows the result it missed: " .. tostring(m.Visible))
elseif SC == "dismissed" then
	build()
	L.fire(key, "Winner", "Nguyen won the round!") L.advance(1)
	L.fire(L.key(find(ui(), "AwesomeBtn"), "ev.MouseButton1Click")) L.advance(0.5)
	build() L.advance(0.3)
	L.check(not find(ui(), "WinnerModal").Visible, "a card the player closed is not shown again")
elseif SC == "stale" then
	build()
	L.fire(key, "Winner", "Nguyen won the round!") L.advance(8)
	build() L.advance(0.3)
	L.check(not find(ui(), "WinnerModal").Visible, "an old result (8 s) is not shown again")
	L.check(not find(ui(), "CenterPopup").Visible, "no popup either")
elseif SC == "fresh" then
	build() L.advance(0.3)
	L.check(not find(ui(), "WinnerModal").Visible and not find(ui(), "CenterPopup").Visible, "first join: nothing shown")
end
print("ERRORS", #L.errors) for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 300)) end
print("FAILS", L.fails)
