-- harness_v18_bl.luau <dev>: BlessingsView in the Lune mock at a device size
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { CurrentKit = "Phoenix" } })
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
for _, n in { "InventoryUpdate", "RequestInventory", "SelectKit" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("BlessingsGUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "BlessingsView"
view.Source = fs.readFile(process.args[2] or (P .. "v24/BlessingsView.lua")) view.Parent = g
L.remoteLog = {}
L.runLocalScript(view)
L.advance(0.2)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "RequestInventory", "asks the server for the kit list on start")
local owned = { Kangaroo = true, Flash = true, Swimmer = true, Phantom = true, Phoenix = true, Berserker = true }
L.fire(L.key(RS.InventoryUpdate, "ev.OnClientEvent"), "FullKitList", owned)
local G = L.wrap(g)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
L.check(not hud.Enabled and not round.Enabled, "open: HUD + RoundUI off (PanelHud)")
local main = g.Main
local pos0, sc0 = main.Position, main.Fit.Scale
for i = 1, 120 do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end
L.check(main.Position == pos0 and main.Fit.Scale == sc0, "stable over 120 frames")
local pp, ps = L.absRect(main.Pop.Panel)
L.check(math.abs(pp.X + ps.X / 2 - vp[1] / 2) <= 4, "centred horizontally")
local tp = L.absRect(main.Pop.TitleIcon)
L.check(tp.Y >= 58 + 6 - 0.5, string.format("title icon below the top bar: %.1f", tp.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5, "panel bottom on screen")
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, main.Fit.Scale, pp.X, pp.Y, ps.X, ps.Y))
L.check(find(g, "FoundText").Text == "6/17 Found!", "counter: " .. find(g, "FoundText").Text)
L.check(find(g, "DetailName").Text == "Phoenix!", "opens on the equipped blessing: " .. find(g, "DetailName").Text)
L.check(find(g, "Card_Phoenix"):FindFirstChild("EquippedTag", true).Visible, "Phoenix card shows Equipped!")
L.check(find(g, "Card_Tank"):FindFirstChild("Lock", true).Visible, "Tank locked")
L.check(not find(g, "Card_Flash"):FindFirstChild("Lock", true).Visible, "Flash unlocked")
L.check(find(g, "Equip"):FindFirstChild("PillText", true).Text == "Equipped!", "detail pill Equipped!")
-- the detail card must fit inside the panel (no clipping at the bottom)
local dp, ds = L.absRect(find(g, "Detail"))
L.check(dp.Y + ds.Y <= pp.Y + ps.Y + 0.5, string.format("detail card inside the panel (%.0f <= %.0f)", dp.Y + ds.Y, pp.Y + ps.Y))
local ep, es = L.absRect(find(g, "Equip"))
L.check(ep.Y + es.Y <= dp.Y + ds.Y + 0.5, "equip pill inside the detail card")
L.writeDump("/tmp/v24b_" .. DEV .. ".json", { g })
-- select Flash and equip
L.remoteLog = {}
L.fire(L.key(find(g, "Card_Flash"):FindFirstChild("Button"), "ev.Activated"))
L.advance(0.2)
L.check(find(g, "DetailName").Text == "Flash!" and find(g, "Equip"):FindFirstChild("PillText", true).Text == "Equip!", "tap Flash -> detail Flash, Equip!")
L.fire(L.key(find(g, "Equip"):FindFirstChild("Button"), "ev.Activated"))
L.advance(0.2)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "SelectKit" and L.remoteLog[1][2] == "Flash", "Equip -> SelectKit(Flash)")
L.check(find(g, "Card_Flash"):FindFirstChild("EquippedTag", true).Visible and not find(g, "Card_Phoenix"):FindFirstChild("EquippedTag", true).Visible, "tag moves to Flash")
-- locked: no remote
L.remoteLog = {}
L.fire(L.key(find(g, "Card_Chronos"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(find(g, "Equip"):FindFirstChild("PillText", true).Text == "Battle Pass!", "Chronos locked -> Battle Pass!")
L.fire(L.key(find(g, "Equip"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.1)
L.check(#L.remoteLog == 0, "locked equip fires nothing")
-- KitAdded
L.fire(L.key(RS.InventoryUpdate, "ev.OnClientEvent"), "KitAdded", "Chronos") L.advance(0.1)
L.check(find(g, "Equip"):FindFirstChild("PillText", true).Text == "Equip!" and find(g, "FoundText").Text == "7/17 Found!", "KitAdded Chronos -> Equip!, 7/17")
-- CurrentKit from the server
L.player:SetAttribute("CurrentKit", "Chronos") L.advance(0.1)
L.check(find(g, "Equip"):FindFirstChild("PillText", true).Text == "Equipped!", "server CurrentKit -> Equipped!")
L.fire(L.key(find(g, "Close"), "ev.Activated"))
L.advance(0.6)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
G.Enabled = true L.advance(1.5)
L.check(g.Enabled and not hud.Enabled, "reopen works")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
