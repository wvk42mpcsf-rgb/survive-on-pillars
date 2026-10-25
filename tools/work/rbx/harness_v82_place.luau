-- harness_v82_place.luau <old|new> <dev> <place#>: ELIMINATED popup with your placing (Tab, day shift)
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local MODE, DEV, PLACE = process.args[1] or "new", process.args[2] or "phone", tonumber(process.args[3] or "4")
local VPS = { phone = { 844, 390 }, pc = { 1920, 1080 }, ipad = { 1180, 820 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { InRound = true } })
local SHARED = {}
local origEnv = L.envFor
L.envFor = function(s) local e = origEnv(s) e.shared = SHARED return e end
local RS = L.game:GetService("ReplicatedStorage")
local SPS = L.game:GetService("StarterPlayer").StarterPlayerScripts
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local function run(name, srcText)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = srcText s.Parent = holder
	L.runLocalScript(s)
end
run("RoundUILocalScript", fs.readFile("/home/user/tab/work/rbx/day/v82/" .. MODE .. "/RoundUILocalScript.lua"))
L.advance(0.3)
run("RoundUISkin", SPS.RoundUISkin.Source)
run("RoundPopupSkin", SPS.RoundPopupSkin.Source)
L.advance(0.3)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local ui = L.playerGui:FindFirstChild("RoundUI")
L.fire(key, "RoundStart", "") L.advance(0.2)
L.fire(key, "TimerUpdate", "41")
L.fire(key, "AliveCount", "12 players remaining") L.advance(0.2)
L.fire(key, "AliveCount", PLACE .. " players remaining") L.advance(0.2)
L.fire("Died") L.advance(0.5)
local p = find(ui, "CenterPopup")
local sub = find(ui, "PopupSubText")
print("popup", p.Visible, find(p, "PopupText").Text, "| sub", sub and sub.Visible, sub and sub.Text)
if MODE == "new" then
	L.check(sub and sub.Visible and sub.Text:find("#" .. PLACE .. " OF 12") ~= nil, "placing shown")
end
L.writeDump("/tmp/v82_" .. MODE .. "_" .. DEV .. "_" .. PLACE .. ".json", { ui })
L.advance(2)
L.check(not p.Visible and (not sub or not sub.Visible), "popup + placing gone after 1.8 s")
print("ERRORS", #L.errors) for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 200)) end
print("FAILS", L.fails)
