-- harness_v52_hud.luau <dev> <topbar:none|api> [skin:1|0]: v50 lobby HUD (HudSkin v50 + DeviceLayout v50 top bar) at a device size.
local process = require("@lune/process"); local fs = require("@lune/fs"); local serde = require("@lune/serde"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "phone"
local TB = process.args[2] or "none"
local SKIN = process.args[3] ~= "0"
local VPS = { phone = { 844, 390 }, notch = { 932, 430 }, portrait = { 390, 844 }, small = { 375, 667 }, ipad = { 1180, 820 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ attrs = { RoundsPlayed = tonumber(process.args[7] or "0") }, place = process.args[5], vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", stats = { Coins = 22750, Wins = 3, Kills = 7, Rolls = 25 } })
if DEV == "notch" then L.SAFE = { Left = 59, Top = 0, Right = 59, Bottom = 21 } end
if DEV == "portrait" then L.SAFE = { Left = 0, Top = 47, Right = 0, Bottom = 34 } end
if DEV == "small" then L.SAFE = { Left = 0, Top = 20, Right = 0, Bottom = 0 } end
-- Roblox's own top-bar buttons: "api" = the engine reports where the free top bar starts (menu + chat + more pill)
local TBX = { small = 120, phone = 170, notch = 230, portrait = tonumber(process.args[4] or "120"), ipad = 200, pc = 200 }
if TB == "api" then
	L.services.GuiService.TopbarInset = roblox.Rect.new(roblox.Vector2.new(TBX[DEV], 0), roblox.Vector2.new(vp[1] - 60, 58))
else
	L.services.GuiService.TopbarInset = nil
end
local B = "/home/user/tab/work/rbx/bugfix/v53/src/"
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
L.runLocalScript(hs)
local dl = roblox.Instance.new("LocalScript") dl.Name = "DeviceLayout"
dl.Source = L.game:GetService("StarterPlayer").StarterPlayerScripts.DeviceLayout.Source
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
	local tiles, styled = 0, 0
	for _, d in hud:GetDescendants() do
		if d.Name == "SkinFace" then tiles += 1 end
		if d.Name == "IconLabelDrop" then styled += 1 end
	end
	L.check(tiles == 7 and styled == 7, "v49 tiles kept: 7 skinned tiles, 7 labels: " .. tiles .. "/" .. styled)
	L.check(find(hud, "SkinLip") == nil, "no v50 lip (old tile look)")
	local scripts = 0
	for _, d in hud:GetDescendants() do if d:IsA("LocalScript") and d.Parent:IsA("GuiButton") then scripts += 1 end end
	L.check(scripts >= 9, "button LocalScripts still on their buttons: " .. scripts)
	local want = { ["91493040497513"]=1, ["77770882627706"]=1, ["137204074799741"]=1, ["99048006767034"]=1, ["83563198114553"]=1, ["79547273167241"]=1, ["107674802909112"]=1 }
	local n = 0 for _, d in hud.Icons:GetDescendants() do if d:IsA("ImageButton") then local ok, im = pcall(function() return d.Image end) if ok and want[string.match(im or "", "%d+") or ""] then n += 1 end end end
	L.check(n == 7, "v52 grid icons kept (" .. n .. ")")
	local tw = { [process.env.V53_DAILY or "9100000000"]=1, [process.env.V53_INDEX or "9100000001"]=1, [process.env.V53_FACE or "9100000002"]=1 }
	local tn = 0 for _, nm in { "DailyRewardsButton", "IndexButton", "Icon" } do local f = hud[nm]:FindFirstChild("SkinFront") if f and tw[string.match(f.Image, "%d+") or ""] then tn += 1 end end
	L.check(tn == 3, "v53 top icons swapped (evened outlines): " .. tn)
	local av = hud.CurrencyContainer.CashBar:FindFirstChild("AmountView")
	local am = hud.CurrencyContainer.CashBar.Amount
	L.check(av ~= nil and av.Text == "22.7K" and am.Text == "22,750", "cash shows 22.7K, CurrencyUpdater still writes Amount (" .. (av and av.Text or "nil") .. " / " .. am.Text .. ")")
	if av then local r = rect(av) local pt = math.min(r.h, r.w / math.max(1, #av.Text * 0.6)) print(string.format("CASHPT %s %.1f", DEV, pt)) L.check(pt >= 12, "cash number >= 12 pt") end
	local dot = hud.Icon:FindFirstChild("RewardsDot")
	if dot then local d, ic = rect(dot), top[3] local cx, cy = d.x + d.w / 2, d.y + d.h / 2
		L.check(cx > ic.x + ic.w * 0.75 and cy < ic.y + ic.h * 0.25 and (not helpR or not ov(d, helpR)) and not ov(d, cashR), "! badge on Free Rolls' corner, clear of ? and cash") end
	L.check(math.abs(top[1].w - top[3].w) < 0.5, "strip icons one size")
	local sp = find(hud.Icons, "SpectateIconPanel")
	if sp then local r = rect(sp) print(string.format("SPECT %s %.0f,%.0f %.0fx%.0f", DEV, r.x, r.y, r.w, r.h)) L.check(r.y + r.h <= vp[2] - (L.SAFE and L.SAFE.Bottom or 0) and r.y >= 0, "Spectate fully on screen") end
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

-- v84: RoundUI (intermission banner) + the FirstTimeHint card
do
	local holder = roblox.Instance.new("Folder") holder.Name = "Scripts84" holder.Parent = L.playerGui
	local ru = roblox.Instance.new("LocalScript") ru.Name = "RoundUILocalScript" ru.Source = L.game:GetService("StarterGui").RoundUILocalScript.Source ru.Parent = holder
	L.runLocalScript(ru)
	if process.args[8] == "hint" then
		local h = roblox.Instance.new("LocalScript") h.Name = "FirstTimeHint" h.Source = fs.readFile("/home/user/tab/work/rbx/day/v84/new/FirstTimeHint.lua") h.Parent = holder
		L.runLocalScript(h)
	end
	L.advance(0.5)
	local key = L.key(L.game:GetService("ReplicatedStorage").RoundUIEvent, "ev.OnClientEvent")
	L.fire(key, "Intermission", "Get ready to fight!") L.advance(0.3)
	L.fire(key, "Countdown", "Starting in 8...") L.advance(1)
	local ftg = L.playerGui:FindFirstChild("FirstTimeHint")
	local holderF = ftg and ftg:FindFirstChild("Holder")
	print("HINT", DEV, holderF and holderF.Visible)
	if holderF then
		local p, sz = L.absRect(holderF)
		print(string.format("HINTRECT %s %.0f,%.0f %.0fx%.0f vp %dx%d", DEV, p.X, p.Y, sz.X, sz.Y, vp[1], vp[2]))
		L.check(p.X >= 0 and p.Y >= 0 and p.X + sz.X <= vp[1] and p.Y + sz.Y <= vp[2], "hint card fully on screen")
	end
	EXTRA_GUIS = { L.playerGui:FindFirstChild("RoundUI"), ftg }
end

local gl = { hud, cs }
for _, g in ipairs(EXTRA_GUIS or {}) do if g then table.insert(gl, g) end end
L.writeDump("/tmp/mob_" .. DEV .. (process.args[6] or "") .. ".json", gl)
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
