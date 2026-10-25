-- harness_v48_rewards.luau <dev> [groupId]: v48 Free Rolls panel (BrainrotUI.RewardsView) on the current SopUI/PanelHud sources.
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "shot"
local GID = tonumber(process.args[2] or "0")
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, notch = { 932, 430 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
local B = "/home/user/tab/work/rbx/bugfix/v48/" local B2 = "/home/user/tab/work/rbx/bugfix/v49/"
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { DataLoaded = true, InviteRollsLastClaim = 0 } })
local RS = L.game:GetService("ReplicatedStorage")
local function module(parent, name, src)
	local m = parent:FindFirstChild(name) or roblox.Instance.new("ModuleScript")
	m.Name = name m.Source = src m.Parent = parent
	return m
end
module(RS, "PanelHud", fs.readFile(B2 .. "src/PanelHud.lua"))
local sop = module(RS, "SopUI", fs.readFile(B2 .. "src/SopUI.lua"))
module(sop, "FX", fs.readFile(B2 .. "src/FX.lua"))
module(RS, "ShopConfig", (string.gsub(fs.readFile(B .. "ShopConfig.lua"), "ShopProducts.GroupId = 0", "ShopProducts.GroupId = " .. GID)))
local ev = RS:FindFirstChild("InviteRewards") or roblox.Instance.new("RemoteEvent") ev.Name = "InviteRewards" ev.Parent = RS
-- service mocks
local favNow = false
L.services.SocialService.GameInvitePromptClosed = L.rec("gipc")
L.services.AvatarEditorService = { GetFavorite = function() return favNow end, PromptSetFavoriteCompleted = L.rec("psfc"),
	PromptSetFavorite = function() table.insert(L.prompts, { "favorite" }) L.task.delay(1, function() favNow = true L.fire("psfc", "Success") end) end }
L.services.GroupService = { PromptJoinAsync = function(_, id) table.insert(L.prompts, { "group", id }) return "Joined" end }
local hud = L.mountGui("HUD")
local round = roblox.Instance.new("ScreenGui") round.Name = "RoundUI" round.Parent = L.playerGui
local g = L.mountGui("BrainrotUI")
for _, c in g:GetChildren() do if c:IsA("LocalScript") then c.Parent = nil end end
local view = roblox.Instance.new("LocalScript") view.Name = "RewardsView"
view.Source = fs.readFile(B .. "RewardsView.lua") view.Parent = g
L.runLocalScript(view)
L.advance(0.3)
local G = L.wrap(g)
G.Enabled = true
L.advance(1.5)
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function txt(root, name) local p = find(main or g, name) local l = p and (p:IsA("TextLabel") and p or p:FindFirstChild("PillText", true)) return l and l.Text or "?" end
main = g.Main
local pp, ps = L.absRect(main.Pop.Panel)
local sc = main.Fit.Scale
print(string.format("FIT %s %.3f panel %.0f,%.0f %.0fx%.0f", DEV, sc, pp.X, pp.Y, ps.X, ps.Y))
L.check(pp.Y + ps.Y <= vp[2] + 0.5 and pp.X >= -0.5 and pp.X + ps.X <= vp[1] + 0.5, "panel on screen")
local rects = {}
for _, n in { "InviteCard", "Step1", "Step2", "Step3", "ClaimBar" } do
	local cp, cs = L.absRect(find(main, n)) rects[n] = { cp, cs }
	L.check(cp.X >= pp.X - 0.5 and cp.X + cs.X <= pp.X + ps.X + 0.5 and cp.Y >= pp.Y - 0.5 and cp.Y + cs.Y <= pp.Y + ps.Y + 0.5, n .. " inside the panel")
end
local function overlap(a, b) return a[1].X < b[1].X + b[2].X - 0.5 and b[1].X < a[1].X + a[2].X - 0.5 and a[1].Y < b[1].Y + b[2].Y - 0.5 and b[1].Y < a[1].Y + a[2].Y - 0.5 end
local names = { "InviteCard", "Step1", "Step2", "Step3", "ClaimBar" }
local ov = 0
for i = 1, #names do for j = i + 1, #names do if overlap(rects[names[i]], rects[names[j]]) then ov += 1 print("OVERLAP", names[i], names[j]) end end end
L.check(ov == 0, "no overlaps between the 5 blocks")

do -- v49: header icon must not cover the title, the X or the first row (rotated bounds)
	local ip, is = L.absRect(find(main, "TitleIcon"))
	local g = is.X * 0.079
	local ir = { { X = ip.X - g, Y = ip.Y - g }, { X = is.X + 2 * g, Y = is.Y + 2 * g } }
	local tp, ts = L.absRect(find(main, "CloseX"))
	print(string.format("ICON %s %.0f,%.0f %.0fpx (panel scale %.3f) invite top %.0f", DEV, ip.X, ip.Y, is.X, sc, rects.InviteCard[1].Y))
	for _, n in { "InviteCard", "Step1", "Step2", "Step3", "ClaimBar" } do L.check(not overlap(ir, rects[n]), "icon clear of " .. n) end
	L.check(not overlap(ir, { tp, ts }), "icon clear of the X")
end
L.check(rects.InviteCard[1].Y + rects.InviteCard[2].Y <= rects.Step1[1].Y and rects.Step1[1].Y + rects.Step1[2].Y <= rects.ClaimBar[1].Y, "order: invite on top, steps, claim bar at the bottom")
L.check(rects.Step1[1].X < rects.Step2[1].X and rects.Step2[1].X < rects.Step3[1].X, "steps left to right: like, favorite, group")
L.check(find(find(main, "Step1"), "StepTitle").Text == "LIKE THE GAME", "Step1 = like") L.check(find(find(main, "Step2"), "StepTitle").Text == "FAVORITE THE GAME", "Step2 = favorite") L.check(find(find(main, "Step3"), "StepTitle").Text == "JOIN THE GROUP", "Step3 = group")
-- text: every label fits its box and is >= 11 pt
local minPt, overflow = 999, 0
local TS = L.services.TextService
for _, d in main:GetDescendants() do
	if d:IsA("TextLabel") and d.Text ~= "" and not d.Name:find("Drop$") and d.Name ~= "Thumb" and d.Name ~= "Bang" and d.Visible then
		local vis = true local a = d while a and a ~= main do if a:IsA("GuiObject") and not a.Visible then vis = false end a = a.Parent end
		if vis and not d.TextScaled then
			minPt = math.min(minPt, d.TextSize * sc)
			local tw = TS:GetTextSize(d.Text, d.TextSize).X
			if tw > d.Size.X.Offset + 2 and d.Name ~= "Msg" then overflow += 1 print("OVERFLOW", d.Name, d.Text, math.floor(tw), d.Size.X.Offset) end
		end
	end
end
print(string.format("smallest text %.1f pt", minPt))
L.check(minPt >= 11, "smallest text >= 11 pt")
L.check(overflow == 0, "no text overflow")
-- state A: nothing done, never claimed
L.check(txt(main, "ClaimRolls") == "Do all the steps!", "A: claim reads Do all the steps! (" .. txt(main, "ClaimRolls") .. ")")
local n0 = GID ~= 0 and 4 or 3
L.check(txt(main, "ProgressText") == ("Do ALL steps: 0/" .. n0 .. " done"), "A: progress " .. txt(main, "ProgressText"))
local dot = hud:FindFirstChild("Icon") and hud.Icon:FindFirstChild("RewardsDot")
L.check(dot ~= nil and dot.Visible == true, "HUD dot on (24 h window open)")
if GID == 0 then
	L.check(find(main, "ComingSoon") ~= nil and txt(main, "StepBtn") ~= nil, "group: COMING SOON ribbon")
	L.check(find(find(main, "Step3"), "PillText").Text == "SOON", "group pill: SOON")
else
	L.check(find(main, "ComingSoon") == nil, "group active: no COMING SOON")
end
L.writeDump("/tmp/v49_" .. DEV .. "_A.json", { g })
L.remoteLog = {}
L.fire(L.key(find(main, "ClaimRolls"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(#L.remoteLog == 0 and find(g, "Msg").Text:find("ALL the steps") ~= nil, "locked claim: no remote, toast")
-- the steps
L.fire(L.key(find(main, "Invite"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(L.prompts[#L.prompts][1] == "invite", "Invite -> PromptGameInvite")
L.fire("gipc", L.player, {}) L.advance(0.1)
L.check(#L.remoteLog == 0, "invite closed at once with nobody: not done")
L.fire(L.key(find(main, "Invite"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.fire("gipc", L.player, { 111 }) L.advance(0.1)
L.check(L.remoteLog[1] and L.remoteLog[1][2] == "step" and L.remoteLog[1][3] == "invite", "invite sent -> step invite")
L.player:SetAttribute("InviteStep_Invite", true) L.advance(0.1)
L.check(find(find(main, "InviteCard"), "DoneBadge").Visible, "invite: check badge")
L.remoteLog = {}
local s1 = find(main, "Step1")
L.fire(L.key(find(s1, "StepBtn"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(find(g, "Msg").Text:find("game page") ~= nil, "like: hint toast " .. find(g, "Msg").Text)
L.advance(3)
L.check(L.remoteLog[1] and L.remoteLog[1][3] == "like", "like -> step like (honor)")
L.player:SetAttribute("InviteStep_Like", true)
L.remoteLog = {}
local s2 = find(main, "Step2")
L.fire(L.key(find(s2, "StepBtn"):FindFirstChild("Button"), "ev.Activated")) L.advance(3)
L.check(L.prompts[#L.prompts][1] == "favorite" and L.remoteLog[1] and L.remoteLog[1][3] == "favorite", "favorite -> PromptSetFavorite -> step favorite")
L.player:SetAttribute("InviteStep_Favorite", true) L.advance(1.1)
L.check(find(s2, "DoneBadge").Visible and find(s2, "PillText").Text == "Done!", "favorite: badge + Done!")
L.remoteLog = {}
local s3 = find(main, "Step3")
L.fire(L.key(find(s3, "StepBtn"):FindFirstChild("Button"), "ev.Activated")) L.advance(2.5)
if GID == 0 then
	L.check(#L.remoteLog == 0, "group off: tapping does nothing on the server")
else
	L.check(L.prompts[#L.prompts][1] == "group" and L.prompts[#L.prompts][2] == GID, "group: PromptJoinAsync(GroupId)")
	L.check(L.remoteLog[1] and L.remoteLog[1][2] == "group", "group: asks the server to re-check")
	L.check(txt(main, "ClaimRolls") == "Do all the steps!" and txt(main, "ProgressText") == "Do ALL steps: 3/4 done", "group not yet joined: still locked 3/4")
	L.player:SetAttribute("InviteStep_Group", true) L.advance(0.1)
end
-- state B: all done, ready
L.advance(2.7)
L.check(txt(main, "ClaimRolls") == "CLAIM 10 ROLLS", "B: CLAIM 10 ROLLS (" .. txt(main, "ClaimRolls") .. ")")
L.writeDump("/tmp/v49_" .. DEV .. "_B.json", { g })
L.remoteLog = {}
L.fire(L.key(find(main, "ClaimRolls"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(L.remoteLog[1] and L.remoteLog[1][2] == "claim", "tap -> claim")
L.player:SetAttribute("InviteRollsLastClaim", math.floor(L.workspace:GetServerTimeNow()))
L.fire(L.key(ev, "ev.OnClientEvent"), "claimed", 10) L.advance(1.2)
L.check(find(g, "Msg").Text == "+10 Rolls! Spend them in Roll!", "toast +10 Rolls")
L.advance(2.7)
L.check(txt(main, "ClaimRolls"):match("^Next in 23:59:[45]%d$") ~= nil, "C: countdown " .. txt(main, "ClaimRolls"))
L.check(dot.Visible == false, "HUD dot off after the claim")
L.writeDump("/tmp/v49_" .. DEV .. "_C.json", { g })
L.remoteLog = {}
L.fire(L.key(find(main, "ClaimRolls"):FindFirstChild("Button"), "ev.Activated")) L.advance(0.2)
L.check(#L.remoteLog == 0, "claimed: second tap fires nothing")
L.advance(86400) 
L.check(txt(main, "ClaimRolls") == "CLAIM 10 ROLLS" and dot.Visible, "24 h later: ready again, steps remembered, dot on")
L.fire(L.key(find(main, "Close"), "ev.Activated")) L.advance(0.6)
L.check(not g.Enabled and hud.Enabled, "close: HUD back")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
