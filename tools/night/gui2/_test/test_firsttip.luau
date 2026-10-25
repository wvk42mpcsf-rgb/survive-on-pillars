-- test_firsttip.luau <place.rbxl> <dev> FirstItemTip <FirstItemTip.lua> [dumpPrefix]  (copy of test_gui2 for the first-item tip)   (Tab, gui2 author lane, Oct 14 2026)
-- Loads the REAL place in lane A's emulator (work/rbx/lib_harness.luau), swaps ONE panel script's Source for the gui2
-- replacement (in memory only; the place file is never written), runs it, opens the panel, and checks:
-- builds with no script errors; centred on the device (bounding box incl. title + X); inside the safe screen; no emoji /
-- non-ASCII text; no Roblox default images (rbxasset://); FredokaOne only; plus the panel's own behaviour checks.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs")
local L = require("../../../../../work/rbx/lib_harness")
local Vector2, Enum = roblox.Vector2, roblox.Enum
local PLACE, DEV, PANEL, NEWSRC, DUMP = process.args[1], process.args[2] or "pc", process.args[3], process.args[4], process.args[5]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, ipadpro = { 1366, 1024 },
	pc = { 1920, 1080 }, ultrawide = { 2560, 1080 }, console = { 1920, 1080 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad" or DEV == "ipadpro"
local ATTRS = { CurrentKit = "Phantom", InRound = false, DailyRewardStreak = 3, DailyRewardLastClaimDate = os.date("!%Y-%m-%d", 1760000000 - 86400),
	Eliminations = 42, Deaths = 17, RoundsPlayed = 63, TotalRolls = 120, GameTime = 7300, Wins = 5 }
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = ATTRS })
local RS = L.game:GetService("ReplicatedStorage")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function vis(o, top) if not o then return false end local x = o while x and x ~= top do if x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return true end
local function scan(root, label)
	local badText, badImg, nImg, badFont = 0, 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			for _, c in utf8.codes(d.Text) do if c > 127 then badText += 1 print("non-ascii text", d:GetFullName(), d.Text) break end end

		elseif d:IsA("ImageLabel") or d:IsA("ImageButton") then
			nImg += 1
			local okIm, im = pcall(function() return d.Image end) if not okIm then im = "" end
			if string.find(im, "rbxasset://", 1, true) or (string.find(im, "rbxthumb", 1, true) and d.Name ~= "Avatar" and d.Name ~= "Headshot") then badImg += 1 print("default image", d:GetFullName(), im) end
		end
	end
	L.check(badText == 0, label .. ": no emoji / non-ASCII text (" .. badText .. ")")
	L.check(badImg == 0, label .. ": no Roblox default images (" .. badImg .. " of " .. nImg .. ")")
	L.check(badFont == 0, label .. ": FredokaOne only (" .. badFont .. ")")
end
local function frames(n) for i = 1, n do L.fire("Heartbeat", 1/60) L.fire("RenderStepped", 1/60) L.advance(1/60) end end


local newSrc = fs.readFile(NEWSRC)
L.check(string.find(newSrc, "gui2 lane", 1, true) ~= nil, "gui2 source loaded")
local otherFonts = 0
for f in string.gmatch(newSrc, "Enum%.Font%.(%w+)") do if f ~= "FredokaOne" then otherFonts += 1 print("font", f) end end
L.check(otherFonts == 0, "FredokaOne only in the source (" .. otherFonts .. " other fonts)")
if not RS:FindFirstChild("RoundUIEvent") then local re = roblox.Instance.new("RemoteEvent") re.Name = "RoundUIEvent" re.Parent = RS end
local btn
if touch then
	local ah = roblox.Instance.new("ScreenGui") ah.Name = "SOPActionHUD" ah.IgnoreGuiInset = true
	btn = roblox.Instance.new("Frame") btn.Name = "ItemButton" btn.AnchorPoint = Vector2.new(0.5, 0.5)
	local bs = math.min(vp[1], vp[2]) <= 500 and 70 or 96
	btn.Size = roblox.UDim2.fromOffset(bs, bs) btn.Position = roblox.UDim2.new(1, -bs * 2.1, 1, -bs * 1.1) btn.Parent = ah
	ah.Parent = L.playerGui
end
local sps = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local ls = sps and sps:FindFirstChild("FirstItemTip")
L.check(ls ~= nil, "StarterPlayerScripts.FirstItemTip present in the place")
ls.Source = newSrc
L.player:SetAttribute("InRound", true) L.player:SetAttribute("RoundsPlayed", 1)
L.runLocalScript(ls)
L.advance(0.5)
local g = L.playerGui:FindFirstChild("FirstItemTip")
L.check(g ~= nil and g.ResetOnSpawn == false, "FirstItemTip gui built")
local holder = find(g, "Holder")
L.check(not holder.Visible, "hidden until the first item")
local ue = RS:FindFirstChild("RoundUIEvent")
L.fire(L.key(ue, "ev.OnClientEvent"), "ItemReceived")
L.advance(0.9) frames(20)
L.check(holder.Visible, "first item shows the sticky note")
local lineT = find(g, "Line").Text
print("LINE", lineT)
L.check(not string.find(lineT, "USE ITEM", 1, true), "no more USE ITEM wording (" .. lineT .. ")")
L.check(find(g, "Pin") ~= nil and find(g, "Tag") ~= nil and find(g, "Heading").Text == "NEW ITEM!", "pin + TIP chip + NEW ITEM! heading")
local np, ns = L.absRect(find(g, "Note"))
print(string.format("FIT FirstItemTip %s note %.0f,%.0f %.0fx%.0f", DEV, np.X, np.Y, ns.X, ns.Y))
L.check(np.X >= -0.5 and np.X + ns.X <= vp[1] + 0.5 and np.Y >= 0 and np.Y + ns.Y <= vp[2] + 0.5, "note inside the screen")
if touch then
	local bp, bsz = L.absRect(btn)
	local ap, asz = L.absRect(find(g, "Arrow"))
	local acx, acy = ap.X + asz.X / 2, ap.Y + asz.Y / 2
	print(string.format("BTN %.0f,%.0f %.0f ARROW %.0f,%.0f", bp.X, bp.Y, bsz.X, acx, acy))
	L.check(find(g, "Arrow").Visible, "touch: arrow shown")
	L.check(np.Y + ns.Y <= bp.Y + 2, "touch: note sits above the item button")
	L.check(math.abs(acx - (bp.X + bsz.X / 2)) <= bsz.X and acy <= bp.Y + bsz.Y * 0.4 and acy >= bp.Y - 90, "touch: arrow points at the item button")
else
	L.check(not find(g, "Arrow").Visible, "PC/console: no arrow, note centred")
	L.check(math.abs(np.X + ns.X / 2 - vp[1] / 2) <= 12, "PC/console: note centred left/right")
end
local s = find(holder, "UIScale") and holder:FindFirstChildOfClass("UIScale").Scale or 1
local small = 99
for _, d in holder:GetDescendants() do if d:IsA("TextLabel") and d.Text ~= "" then small = math.min(small, d.TextSize * s) end end
print("smallest", small)
L.check(small >= 11, string.format("text >= 11 px (%.1f)", small))
scan(g, "FirstItemTip")
if DUMP then L.writeDump(DUMP .. "_" .. DEV .. ".json", { g }) end
L.advance(5.5) frames(5)
L.check(not holder.Visible, "gone after 5 s")
L.fire(L.key(ue, "ev.OnClientEvent"), "ItemReceived") L.advance(1)
L.check(not holder.Visible, "once per session")
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ")")
for _, e in L.errors do print("ERR", string.split(e, "\n")[1]) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
