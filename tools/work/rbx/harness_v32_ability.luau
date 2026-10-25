-- harness_v32_ability.luau <dev> [skinsrc]
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("./lib_harness")
local DEV = process.args[1] or "shot"
local VPS = { shot = { 1080, 810 }, ipad = { 1180, 820 }, phone = { 844, 390 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = { CurrentKit = "Flash", InRound = true } })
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
for _, n in { "UseKitAbility", "GrappleStart" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
local SPS = L.game:GetService("StarterPlayer").StarterPlayerScripts
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local ka = SPS.KitAbilityUI:Clone() ka.Parent = holder
L.runLocalScript(ka)
L.advance(0.5)
local src = process.args[2] or (P .. "v32/KitAbilitySkin.lua")
local SKIN = src:find("KitAbilitySkin") ~= nil
local sk = roblox.Instance.new("LocalScript") sk.Name = "KitAbilitySkin" sk.Source = fs.readFile(src) sk.Parent = holder
L.runLocalScript(sk)
L.advance(0.5)
-- KitAbilityUI's own final task.defer(refreshKit) sits after the mock-only error: trigger refreshKit the way a round start does
L.player:SetAttribute("InRound", false) L.advance(0.1) L.player:SetAttribute("InRound", true) L.advance(0.2)
local gui = L.playerGui:FindFirstChild("KitAbilityUI")
local btn = gui and gui:FindFirstChild("AbilityBtn")
L.check(btn ~= nil and btn.Visible, "ability button shown in round (script-driven)")
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
if SKIN then
	local art = find(btn, "BlessingArt")
	L.check(art and art.Visible and art.Image == "rbxassetid://108111471479047", "Flash art on the button")
	local emoji
	for _, c in btn:GetChildren() do if c:IsA("TextLabel") and c.Text ~= "Q" then emoji = c end end
	L.check(emoji and emoji.TextTransparency == 1 and emoji.Text ~= "", "emoji hidden (script still sets it: " .. tostring(emoji and emoji.Text) .. ")")
end
local bp, bs = L.absRect(btn)
print(string.format("BTN %s %.0f,%.0f %.0fx%.0f", DEV, bp.X, bp.Y, bs.X, bs.Y))
L.check(bp.X + bs.X <= vp[1] and bp.Y + bs.Y <= vp[2] and bs.X == 68, "button on screen, size unchanged (68)")
-- cooldown overlay still on top
L.fire(L.key(RS.UseKitAbility, "ev.OnClientEvent"), "Flash", 8)
for i = 1, 10 do L.fire("RenderStepped", 0.1) L.advance(0.1) end
local cd = find(btn, "Cooldown")
L.check(cd.Visible and cd.ZIndex > ((find(btn, "BlessingArt") or btn).ZIndex), "cooldown overlay above the art")
L.writeDump("/tmp/v32_" .. DEV .. "_cd.json", { gui })
L.advance(10) L.fire("RenderStepped", 0.1)
L.writeDump("/tmp/v32_" .. DEV .. ".json", { gui })
if SKIN then
	L.player:SetAttribute("CurrentKit", "Web Shooter") L.advance(0.3)
	L.check(find(btn, "BlessingArt").Image == "rbxassetid://78860406099451", "kit change -> Web Shooter art")
	L.player:SetAttribute("CurrentKit", "Tab Test") L.advance(0.3)
	L.check(not find(btn, "BlessingArt").Visible, "kit without art -> emoji back")
end
L.remoteLog = {}
L.fire(L.key(btn, "ev.MouseButton1Click")) L.advance(0.1)
-- the mock Player has no ChildAdded: KitAbilityUI's last 3 lines (a leaderstats hook) error in the mock only
local real = {}
for _, e in L.errors do if not tostring(e):find(":382: attempt to index nil with 'Connect'", 1, true) then table.insert(real, e) end end
L.errors = real
L.check(#L.errors == 0, "no script errors (" .. #L.errors .. ", mock-only ChildAdded line ignored)")
for _, e in L.errors do print("ERR", e) end
print(L.fails == 0 and "ALL PASS" or ("FAILURES " .. L.fails))
