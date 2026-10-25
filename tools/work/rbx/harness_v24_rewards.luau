-- harness_v24_rewards.luau <dev>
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
local f = RS:FindFirstChild("LikeRewardRemotes") or roblox.Instance.new("Folder") f.Name = "LikeRewardRemotes" f.Parent = RS
for _, n in { "LikeRewardRequest", "LikeRewardResponse" } do if not f:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = f end end
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("BrainrotUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "RewardsView"
view.Source = fs.readFile(P .. "v24/RewardsView.lua") view.Parent = g
L.runLocalScript(view)
L.advance(0.3)
L.check(g.LikeFrame.Visible == false and g.LikeFrame:FindFirstChild("ClaimButton") ~= nil, "legacy LikeFrame kept (ClaimButton for LikeForRewardClient) but hidden")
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
for _, n in { "RewardCard", "Step1", "Step3", "InviteCard" } do
	local cp, cs = L.absRect(find(main, n))
	L.check(cp.X >= pp.X and cp.X + cs.X <= pp.X + ps.X + 0.5 and cp.Y + cs.Y <= pp.Y + ps.Y + 0.5, n .. " inside the panel")
end
local ip, is = L.absRect(find(main, "InviteCard")) local s3p, s3s = L.absRect(find(main, "Step3"))
L.check(s3p.Y + s3s.Y <= ip.Y + 0.5, "steps above the invite card")
L.writeDump("/tmp/v24_" .. DEV .. ".json", { g })
L.remoteLog = {}
L.fire(L.key(find(main, "Claim"):FindFirstChild("Button"), "ev.Activated")) L.advance(3)
L.check(L.remoteLog[1] and L.remoteLog[1][1] == "LikeRewardRequest", "Claim -> LikeRewardRequest(liked)")
L.fire(L.key(f.LikeRewardResponse, "ev.OnClientEvent"), "success", "cash", 500) L.advance(0.2)
L.check(find(main, "Claim"):FindFirstChild("PillText", true).Text == "Claimed!" and find(g, "Msg").Text == "+500 Cash! Thanks for the favorite!", "success -> Claimed! + toast")
L.remoteLog = {}
L.fire(L.key(find(main, "Claim"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(#L.remoteLog == 0, "after claimed: no second request")
L.fire(L.key(find(main, "Invite"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.fire(L.key(find(main, "Close"), "ev.Activated"))
L.advance(0.6)
print("DBG", g.Enabled, hud.Enabled, round.Enabled)
L.check(not g.Enabled and hud.Enabled and round.Enabled, "close: HUD + RoundUI back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
