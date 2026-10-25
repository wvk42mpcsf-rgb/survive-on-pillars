-- harness_v397_badge.luau <place.rbxl> <dev> <out.json> (Tab, task a3da6a5b): runs the REAL v397 countdown-badge code (cut from the
-- candidate's client TemporalStasis) in the emulator at a device's viewport, with RoundUI's top status pills placed the way
-- RoundUILocalScript + DeviceLayout place them (0.5,0,0,16, 360x56, DeviceScale = DP.HudScale) and the kill feed (1,-20,0,62,
-- 320x300 scaled). Checks: on screen, top-centre, under the pills (no overlap), clear of the kill feed, away from the middle of
-- the screen (the characters), every text >= 8.5 px rendered, FredokaOne, number reads 5 at 4.2 s left.
local process = require("@lune/process"); local roblox = require("@lune/roblox"); local fs = require("@lune/fs"); local serde = require("@lune/serde")
local L = require("./lib_harness")
local PLACE, DEV, OUT = process.args[1], process.args[2], process.args[3]
local VPS = { se = { 667, 375 }, iphone15 = { 852, 393 }, android = { 800, 360 }, ipad = { 1024, 768 }, pc = { 1920, 1080 }, console = { 1920, 1080 }, laptop = { 1366, 768 } }
local vp = VPS[DEV]
local touch = DEV == "se" or DEV == "iphone15" or DEV == "android" or DEV == "ipad"
L.setup({ place = PLACE, vp = roblox.Vector2.new(vp[1], vp[2]), touch = touch, mouse = not touch, attrs = { DataLoaded = true, CurrentKit = "Chronos", InRound = true } })
local short = math.min(vp[1], vp[2])
local hud
if DEV == "console" then hud = math.clamp(vp[2] / 900, 1.0, 1.3)
elseif touch and short < 500 then hud = math.clamp(short / 520, 0.62, 0.8)
elseif touch then hud = math.clamp(short / 850, 0.8, 1.0)
else hud = math.clamp(math.min(vp[2] / 1000, vp[1] / 1500), 0.72, 1.0) end
local I = roblox.Instance
-- v398: a decoy first: an old hidden copy of the pills in a disabled gui (what the v397 real client most likely latched onto)
local old = I.new("ScreenGui") old.Name = "AOldRoundUI" old.Enabled = false old.Parent = L.playerGui
local oms = I.new("Frame") oms.Name = "MatchStatusContainer" oms.AnchorPoint = roblox.Vector2.new(0.5, 0) oms.Position = roblox.UDim2.new(0.5, 0, 0, -40) oms.Size = roblox.UDim2.fromOffset(360, 56) oms.Parent = old
local rui = I.new("ScreenGui") rui.Name = "RoundUI" rui.IgnoreGuiInset = true rui.Parent = L.playerGui
local ms = I.new("Frame") ms.Name = "MatchStatusContainer" ms.AnchorPoint = roblox.Vector2.new(0.5, 0) ms.Position = roblox.UDim2.new(0.5, 0, 0, 16) ms.Size = roblox.UDim2.fromOffset(360, 56) ms.Parent = rui
local s1 = I.new("UIScale") s1.Name = "DeviceScale" s1.Scale = hud s1.Parent = ms
local feed = I.new("Frame") feed.Name = "KillFeedContainer" feed.AnchorPoint = roblox.Vector2.new(1, 0) feed.Position = roblox.UDim2.new(1, -20, 0, 62) feed.Size = roblox.UDim2.fromOffset(320, 300) feed.Parent = rui
local s2 = I.new("UIScale") s2.Scale = hud s2.Parent = feed
local ls = I.new("LocalScript") ls.Name = "BadgeHarness"
ls.Source = string.gsub(fs.readFile("/home/user/tab/files/game/stasis-7s/w/tests/badge_wrapper.lua"), "LEFT_AT", "4.2")
ls.Parent = L.playerGui
L.runLocalScript(ls)
L.advance(1.0)
local g = L.playerGui:FindFirstChild("SOPTemporalStasisGui")
L.check(g ~= nil, DEV .. ": badge gui up")
local plate = g and g:FindFirstChild("StasisTimer")
L.check(plate ~= nil, DEV .. ": StasisTimer plate")
local pp, psz = L.absRect(plate)
local mp, msz = L.absRect(ms)
local fp, fsz = L.absRect(feed)
local function inter(a, as, b, bs) return a.X < b.X + bs.X and b.X < a.X + as.X and a.Y < b.Y + bs.Y and b.Y < a.Y + as.Y end
-- the hourglass sticks out of the plate: take the union
local hgl = plate:FindFirstChild("Hourglass") local hp, hs = L.absRect(hgl)
local x0, y0 = math.min(pp.X, hp.X), math.min(pp.Y, hp.Y) local x1, y1 = math.max(pp.X + psz.X, hp.X + hs.X), math.max(pp.Y + psz.Y, hp.Y + hs.Y)
local bp, bs = roblox.Vector2.new(x0, y0), roblox.Vector2.new(x1 - x0, y1 - y0)
print(("%s vp %dx%d hud %.2f | pills y %.0f..%.0f | badge %.0f,%.0f %.0fx%.0f (hourglass incl.)"):format(DEV, vp[1], vp[2], hud, mp.Y, mp.Y + msz.Y, bp.X, bp.Y, bs.X, bs.Y))
L.check(bp.X >= 0 and bp.Y >= 0 and bp.X + bs.X <= vp[1] and bp.Y + bs.Y <= vp[2], DEV .. ": badge fully on screen")
L.check(math.abs((bp.X + bs.X / 2) - vp[1] / 2) < bs.X * 0.25, DEV .. ": badge roughly top-centre")
L.check(not inter(bp, bs, mp, msz) and bp.Y >= mp.Y + msz.Y, DEV .. ": badge under the round pills, not on them")
L.check(not inter(bp, bs, fp, fsz), DEV .. ": badge clear of the kill feed")
L.check(bp.Y + bs.Y <= vp[2] / 3, DEV .. ": badge stays in the top third, away from the characters (bottom " .. math.floor(bp.Y + bs.Y) .. ")")
L.check(bs.X <= vp[1] * 0.2 and bs.Y <= vp[2] * 0.2, DEV .. ": badge is small (" .. math.floor(bs.X) .. "x" .. math.floor(bs.Y) .. ")")
local nTxt, small, badFont = 0, 0, 0
for _, d in plate:GetDescendants() do
	if d:IsA("TextLabel") then nTxt += 1
		local _, _, k = L.absRect(d)
		local px = d.TextSize * k
		if px < 8.5 then small += 1 end
		if d.Font ~= roblox.Enum.Font.FredokaOne then badFont += 1 end
		print("  text", d.Name, d.Text, ("%.1f px"):format(px))
	end
end
L.check(nTxt >= 1 and small == 0, DEV .. ": no text under 8.5 px")
L.check(badFont == 0, DEV .. ": FredokaOne only")
local num = plate:FindFirstChild("Countdown")
L.check(num and num.Text == "5", DEV .. ": countdown reads 5 with 4.2 s left (" .. tostring(num and num.Text) .. ")")
local st, co = nil, nil for _, c in plate:GetChildren() do if c.ClassName == "UIStroke" then st = c end if c.ClassName == "UICorner" then co = c end end
L.check(st and st.Thickness >= 2 and st.Thickness <= 4 and co and co.CornerRadius.Offset >= 8 and co.CornerRadius.Offset <= 14, DEV .. ": UIStroke 2-4 + UICorner 8-14")
L.check(#L.errors == 0, DEV .. ": no script errors (" .. #L.errors .. ")")
L.writeDump(OUT, { g, rui }, { hud = hud })
print(("badge %s: fails %d"):format(DEV, L.fails))
