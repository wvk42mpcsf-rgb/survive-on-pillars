-- harness_v27_spectate.luau <dev> [src]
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
local g = L.mountGui("SpectateGUI")
local ctrl = g:FindFirstChild("SpectateController")
local skin = g:FindFirstChild("SpectateSkin") or roblox.Instance.new("LocalScript")
skin.Name = "SpectateSkin" skin.Source = fs.readFile(process.args[2] or (P .. "v27/SpectateSkin.lua")) skin.Parent = g
local dl = roblox.Instance.new("LocalScript") dl.Name = "DLmock"
dl.Source = 'local DP = require(game:GetService("ReplicatedStorage"):WaitForChild("DeviceProfile")) DP.hud(script.Parent:WaitForChild("Main"))'
dl.Parent = g
g.Enabled = false
L.runLocalScript(ctrl)
L.runLocalScript(skin)
L.runLocalScript(dl)
L.advance(0.3)
local function find(name) for _, d in g:GetDescendants() do if d.Name == name then return d end end end
local main = g.Main
L.check(find("SkinFace") ~= nil and find("StatusPill") ~= nil and find("ArrowGlyph") ~= nil, "skin applied (arrow glyph kept)")
local G = L.wrap(g)
G.Enabled = true
L.advance(0.5)
local st = find("Status")
print("STATUS", st.Text, "TARGET", find("TargetName").Text)
L.check(st.Text ~= "" , "controller still drives Status: " .. st.Text)
local mp, ms, k = L.absRect(main)
print(string.format("BAR %s scale %.3f at %.0f,%.0f %.0fx%.0f", DEV, k, mp.X, mp.Y, ms.X, ms.Y))
L.check(mp.X >= 0 and mp.X + ms.X <= vp[1] and mp.Y + ms.Y <= vp[2] - 8, "bar on screen, above the bottom edge")
L.check(math.abs(mp.X + ms.X / 2 - vp[1] / 2) <= 2, "bar centred")
local function inRect(o, slack)
	local p, s = L.absRect(o)
	slack = slack or 0
	return p.X >= mp.X - slack and p.X + s.X <= mp.X + ms.X + slack and p.Y >= mp.Y - slack and p.Y + s.Y <= mp.Y + ms.Y + slack
end
L.check(inRect(find("PrevBtn")) and inRect(find("NextBtn")) and inRect(find("TargetName")), "arrows + name inside the bar")
local tp, tsz = L.absRect(find("TargetName"))
local pp = L.absRect(find("PrevBtn")) local np, nsz = L.absRect(find("NextBtn"))
local ppos, psz = L.absRect(find("PrevBtn"))
L.check(tp.X >= ppos.X + psz.X and tp.X + tsz.X <= np.X, "name between the arrows")
local xp, xs = L.absRect(find("ExitBtn"))
L.check(xp.Y >= 0 and xp.X + xs.X <= vp[1], "X on screen")
L.check(not (xp.X < np.X + nsz.X and np.X < xp.X + xs.X and xp.Y < np.Y + nsz.Y and np.Y < xp.Y + xs.Y), "X clear of the Next arrow")
-- min text pt (TextScaled max sizes)
local function pt(o) local _, _, kk = L.absRect(o) local c = o:FindFirstChildOfClass("UITextSizeConstraint") return (c and c.MaxTextSize or o.TextSize) * kk end
print(string.format("TEXT %s status<=%.1f name<=%.1f arrows %.1f", DEV, pt(st), pt(find("TargetName")), (find("ArrowGlyph") or find("PrevBtn")).TextSize * k))
L.check(pt(st) >= 11 and pt(find("TargetName")) >= 14, "text readable")
-- long status fits (TextScaled + min size)
st.Text = "TARGET ELIMINATED — SWITCHING..."
L.writeDump("/tmp/v27_" .. DEV .. ".json", { g })
st.Text = "SPECTATING (2/5)" find("TargetName").Text = "xX_PillarKing_Xx"
L.writeDump("/tmp/v27_" .. DEV .. "_b.json", { g })
-- wiring unchanged: X closes
L.fire(L.key(find("ExitBtn"), "ev.MouseButton1Click")) L.advance(0.2)
L.check(not g.Enabled, "X still closes spectate (controller)")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
