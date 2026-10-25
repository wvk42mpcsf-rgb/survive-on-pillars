-- harness_v20_settings.luau <dev>
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = {} })
local P = "/home/user/tab/work/rbx/patch_gui/"
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, file)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = fs.readFile(file) m.Parent = parent
	return m
end
module(RS, "PanelHud", P .. "v15/PanelHud.lua")
local sop = module(RS, "SopUI", P .. "v17/SopUI.lua")
module(sop, "FX", P .. "v17/SopUI.FX.lua")
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("SettingsGUI")
local ctrl = g:FindFirstChild("SettingsController")
local view = roblox.Instance.new("LocalScript") view.Name = "SettingsView"
view.Source = fs.readFile(P .. "v20/SettingsView.lua") view.Parent = g
L.runLocalScript(ctrl)
L.advance(0.3)
L.runLocalScript(view)
L.advance(0.3)
L.check(L.game:GetService("ReplicatedStorage"):GetAttribute("UIError") == nil, "legacy SettingsController ran clean: " .. tostring(L.game:GetService("ReplicatedStorage"):GetAttribute("UIError")))
L.check(g.Holder.Visible == false, "legacy Holder hidden")
local G = L.wrap(g)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local main = g.Main
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
local pos0, sc0 = main.Position, main.Fit.Scale
for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "stable over 120 frames")
local pp, ps = L.absRect(main.Pop.Panel)
L.check(math.abs(pp.X + ps.X / 2 - vp[1] / 2) <= 4, "centred horizontally")
local tp = L.absRect(main.Pop.TitleIcon)
L.check(tp.Y >= 58 + 6 - 0.5, string.format("title icon below the top bar: %.1f", tp.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5, "panel bottom on screen")
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y))
L.writeDump("/tmp/v20_" .. DEV .. ".json", { g })
local main2 = g.Main
-- toggle
L.check(find(main2, "LowDetailMode"):FindFirstChild("OnOff", true).Text == "Off", "Low Detail starts Off")
L.check(find(main2, "CameraShake"):FindFirstChild("OnOff", true).Text == "On", "Camera Shake starts On (controller default)")
L.fire(L.key(find(main2, "LowDetailMode"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.4)
L.check(L.player:GetAttribute("LowDetailMode") == true, "tap -> LowDetailMode attribute true")
L.check(find(main2, "LowDetailMode"):FindFirstChild("OnOff", true).Text == "On", "switch shows On")
local legacySlider = g.Holder.Main.Settings.Visuals.Settings.LowDetailMode:FindFirstChild("Slider", true)
L.check(legacySlider ~= nil, "legacy controller still bound (its LowDetailMode slider exists)")
-- cycle
L.fire(L.key(find(main2, "TradeRequest"):FindFirstChild("Value", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(L.player:GetAttribute("TradeRequest") == "Friends" and find(main2, "TradeRequest"):FindFirstChild("PillText", true).Text == "Friends", "Trade All -> Friends")
-- mute / unmute
L.player:SetAttribute("MusicVolume", 0.6) L.advance(0.1)
L.check(find(main2, "MusicVolume"):FindFirstChild("Percent", true).Text == "60%", "music 60%")
L.fire(L.key(find(main2, "MusicVolume"):FindFirstChild("Mute", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(L.player:GetAttribute("MusicVolume") == 0 and find(main2, "MusicVolume"):FindFirstChild("Percent", true).Text == "0%", "Mute -> 0%")
L.fire(L.key(find(main2, "MusicVolume"):FindFirstChild("Mute", true):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(math.abs((L.player:GetAttribute("MusicVolume") or 0) - 0.6) < 1e-6, "Unmute -> back to 60%")
-- every card inside the scroll width
for _, n in { "LowDetailMode", "DisableVisualEffects", "GameVolume", "MusicVolume", "AFKMode", "TradeRequest" } do
	local cp, cs = L.absRect(find(main2, n))
	L.check(cp.X >= pp.X and cp.X + cs.X <= pp.X + ps.X + 0.5, n .. " inside the panel width")
end
L.fire(L.key(find(g, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
