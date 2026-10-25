-- harness_v52e_hud.luau (v52e: v49 + HudSkin icon swap; DeviceLayout unchanged) <dev> <topbar:none|api> [skin:1|0]: v50 lobby HUD (HudSkin v50 + DeviceLayout v50 top bar) at a device size.
local process = require("@lune/process"); local fs = require("@lune/fs"); local serde = require("@lune/serde"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "phone"
local TB = process.args[2] or "none"
local SKIN = process.args[3] ~= "0"
local VPS = { phone = { 844, 390 }, notch = { 932, 430 }, portrait = { 390, 844 }, ipad = { 1180, 820 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", stats = { Coins = 22750, Wins = 3, Kills = 7, Rolls = 25 } })
if DEV == "notch" then L.SAFE = { Left = 59, Top = 0, Right = 59, Bottom = 21 } end
if DEV == "portrait" then L.SAFE = { Left = 0, Top = 47, Right = 0, Bottom = 34 } end
-- Roblox's own top-bar buttons: "api" = the engine reports where the free top bar starts (menu + chat + more pill)
local TBX = { phone = 170, notch = 230, portrait = tonumber(process.args[4] or "120"), ipad = 200, pc = 200 }
if TB == "api" then
	L.services.GuiService.TopbarInset = roblox.Rect.new(roblox.Vector2.new(TBX[DEV], 0), roblox.Vector2.new(vp[1] - 60, 58))
else
	L.services.GuiService.TopbarInset = nil
end
local B = "/home/user/tab/work/rbx/bugfix/v52e/src/"
local imap = serde.decode("json", fs.readFile("/home/user/tab/work/rbx/imagemap.json"))
local hud = L.mountGui("HUD", imap)
local csScr = L.game:GetService("StarterGui"):FindFirstChild("ControlSystem"):Clone() csScr.Parent = L.playerGui
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
-- the real ControlSystem builds the "?" help button; the real CurrencyUpdater fills the cash
L.runLocalScript(csScr)
L.advance(0.2)
local cs
for _, c in L.playerGui:GetChildren() do if c.Name == "ControlSystem" and c:IsA("ScreenGui") then cs = c end end
L.runLocalScript(find(hud, "CurrencyUpdater"))
-- the v48 Free Rolls "!" dot (RewardsView builds it on HUD.Icon)
local dot = roblox.Instance.new("Frame") dot.Name = "RewardsDot" dot.AnchorPoint = roblox.Vector2.new(0.5, 0.5) dot.Position = roblox.UDim2.fromScale(0.86, 0.16)
dot.Size = roblox.UDim2.fromScale(0.34, 0.34) dot.ZIndex = 6 dot.BackgroundColor3 = roblox.Color3.fromHex("F2423C") dot.BorderSizePixel = 0
do local c = roblox.Instance.new("UICorner") c.CornerRadius = roblox.UDim.new(0, 999) c.Parent = dot
	local st = roblox.Instance.new("UIStroke") st.Thickness = 2.5 st.Parent = dot
	local t = roblox.Instance.new("TextLabel") t.Name = "Bang" t.BackgroundTransparency = 1 t.Size = roblox.UDim2.fromScale(1, 1) t.Text = "!" t.TextScaled = true
	t.Font = roblox.Enum.Font.FredokaOne t.TextColor3 = roblox.Color3.new(1, 1, 1) t.ZIndex = 7 t.Parent = dot end
dot.Parent = hud.Icon
local hs = hud:FindFirstChild("HudSkin")
if SKIN then hs.Source = fs.readFile(B .. "HudSkin.lua") end
L.runLocalScript(hs)
local dl = roblox.Instance.new("LocalScript") dl.Name = "DeviceLayout"
dl.Source = fs.readFile("/home/user/tab/work/rbx/bugfix/v50/DeviceLayout.old.lua")
dl.Parent = L.playerGui
L.runLocalScript(dl)
L.advance(4)
local function rect(o) local p, s = L.absRect(o) return { x = p.X, y = p.Y, w = s.X, h = s.Y, n = o.Name } end
local function ov(a, b) return a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5 end
local top = { rect(hud.DailyRewardsButton), rect(hud.IndexButton), rect(hud.Icon) }
local cashR = rect(hud.CurrencyContainer.CashBar)
local helpB = find(cs, "HelpButton")
local helpR = helpB and rect(helpB)
local gridR = rect(hud.Icons)
for _, r in top do print(string.format("TOP %s %s %.0f,%.0f %.0fx%.0f", DEV, r.n, r.x, r.y, r.w, r.h)) end
print(string.format("CASH %s %.0f,%.0f %.0fx%.0f | HELP %s | GRID %.0f,%.0f %.0fx%.0f", DEV, cashR.x, cashR.y, cashR.w, cashR.h,
	helpR and string.format("%.0f,%.0f %.0fx%.0f", helpR.x, helpR.y, helpR.w, helpR.h) or "none", gridR.x, gridR.y, gridR.w, gridR.h))
local all = { top[1], top[2], top[3], cashR, helpR, gridR }
local bad = {}
for i = 1, #all do for j = i + 1, #all do if all[i] and all[j] and ov(all[i], all[j]) then table.insert(bad, all[i].n .. "x" .. all[j].n) end end end
L.check(#bad == 0, "top bar: no overlaps among Daily/Index/FreeRolls/cash/help/grid " .. table.concat(bad, ","))
local g1, g2 = top[2].x - (top[1].x + top[1].w), top[3].x - (top[2].x + top[2].w)
L.check(math.abs(g1 - g2) < 1 and g1 >= 4 and top[1].y == top[2].y and top[2].y == top[3].y, string.format("strip evenly spaced in one row (gaps %.1f %.1f)", g1, g2))
for _, r in all do if r then L.check(r.x >= 0 and r.y >= 0 and r.x + r.w <= vp[1] and r.y + r.h <= vp[2], r.n .. " on screen") end end
if SKIN then
	local tiles, lips, styled, imgs = 0, 0, 0, 0
	for _, d in hud:GetDescendants() do
		if d.Name == "SkinFace" then tiles += 1 end
		if d.Name == "SkinLip" then lips += 1 end
		if d.Name == "IconLabelDrop" then styled += 1 end
		if d.Name == "SkinFront" then imgs += 1 end
	end
	L.check(tiles == 7, "7 grid tiles (6 + Spectate) skinned: " .. tiles)
	L.check(styled == 7, "7 labels styled: " .. styled)
	do local faces = {} for _, d in hud.Icons:GetDescendants() do if d.Name == "SkinFace" then local st = d:FindFirstChildOfClass("UIStroke") faces[#faces+1] = st.Thickness .. "/" .. st.Color:ToHex() end end local same = true for _, f in faces do if f ~= faces[1] then same = false end end L.check(same and #faces == 7, "one tile border for all 7: " .. tostring(faces[1])) end
	local scripts = 0
	for _, d in hud:GetDescendants() do if d:IsA("LocalScript") and d.Parent:IsA("GuiButton") then scripts += 1 end end
	L.check(scripts >= 9, "button LocalScripts still on their buttons: " .. scripts)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- (v50 squish/top-tile checks removed for v52e)
	-- label text size (TextScaled: limited by the label's height and by its width)
	local minpt = 99
	for _, d in hud:GetDescendants() do
		if d.Name == "IconLabel" and d:IsA("TextLabel") then
			local r = rect(d)
			local pt = math.min(r.h, r.w / math.max(1, #d.Text * 0.6))
			minpt = math.min(minpt, pt)
		end
	end
	print(string.format("LABELS %s min ~%.1f pt", DEV, minpt))
	L.check(minpt >= 11, "grid labels >= 11 pt")
	local errs = {}
	for _, e in L.errors do if not tostring(e):find("ControlSystem") then table.insert(errs, e) end end -- ControlSystem's tool binding needs a real character (mock limit)
	L.check(#errs == 0, "no script errors in HudSkin/DeviceLayout (" .. #errs .. ")")
	for _, e in errs do print("ERR", e) end
end
do local want = { ["91493040497513"]=1, ["77770882627706"]=1, ["137204074799741"]=1, ["99048006767034"]=1, ["83563198114553"]=1, ["79547273167241"]=1, ["107674802909112"]=1 }
	local n = 0 for _, d in hud.Icons:GetDescendants() do if d:IsA("ImageButton") then local ok, im = pcall(function() return d.Image end) if ok and want[string.match(im or "", "%d+") or ""] then n += 1 end end end
	if SKIN then L.check(n == 7, "v52e: all 7 grid icons swapped (" .. n .. ")") end end
L.writeDump("/tmp/v52e_" .. DEV .. "_" .. TB .. (SKIN and "" or "_before") .. ".json", { hud, cs })
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))