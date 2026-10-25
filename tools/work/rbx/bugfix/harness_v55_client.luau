-- harness_v55_client.luau <dev> <srcdir|old>: v55 look-only client fixes (round popups, winner modal, ability button, cash float)
local process = require("@lune/process"); local fs = require("@lune/fs"); local roblox = require("@lune/roblox")
local L = require("../lib_harness")
local DEV = process.args[1] or "phone"
local SRC = process.args[2] or "/home/user/tab/work/rbx/bugfix/v55/src/"
local OLD = SRC == "old"
local VPS = { phone = { 844, 390 }, notch = { 932, 430 }, portrait = { 390, 844 }, ipad = { 1180, 820 }, pc = { 1920, 1080 } }
local vp = VPS[DEV]
L.setup({ place = "/home/user/tab/files/game/surviveonpillars-TEST-v54backup.rbxl", vp = roblox.Vector2.new(vp[1], vp[2]), touch = DEV ~= "pc", mouse = DEV == "pc", attrs = {}, stats = { Coins = 22750, Wins = 3, Kills = 7, Rolls = 25 } })
local RS = L.game:GetService("ReplicatedStorage")
if L.services and L.services.UserInputService and not L.services.UserInputService.TouchTap then L.services.UserInputService.TouchTap = L.services.UserInputService.TouchStarted end
local SG = L.game:GetService("StarterGui")
local SP = L.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
local holder = roblox.Instance.new("Folder") holder.Name = "Scripts" holder.Parent = L.playerGui
local function find(root, name) for _, d in root:GetDescendants() do if d.Name == name then return d end end end
local function ls(name, src)
	local s = roblox.Instance.new("LocalScript") s.Name = name s.Source = src s.Parent = holder
	L.runLocalScript(s) L.advance(0.2) return s
end
-- RoundUI + its skin
ls("RoundUILocalScript", OLD and SG.RoundUILocalScript.Source or fs.readFile(SRC .. "RoundUILocalScript.lua"))
ls("RoundPopupSkin", SP.RoundPopupSkin.Source)
local ui = L.playerGui:FindFirstChild("RoundUI")
L.check(ui ~= nil, "RoundUI built")
local key = L.key(RS.RoundUIEvent, "ev.OnClientEvent")
local cp = find(ui, "CenterPopup")
local ct
for _, d in ui:GetDescendants() do if d:IsA("TextLabel") and d.Parent == cp then ct = d end end
if not ct then for _, d in cp:GetDescendants() do if d:IsA("TextLabel") then ct = d break end end end
L.fire(key, "Countdown", "3") L.advance(1.0)
L.fire(key, "Countdown", "2") L.advance(0.3)
L.check(cp.Visible and ct.Text == "2" and ct.TextTransparency < 0.1, "countdown '2' still showing 0.3 s after it fired (old fade can't hide it)")
L.fire(key, "Countdown", "1") L.advance(0.7)
L.check(cp.Visible and ct.Text == "1" and ct.TextTransparency < 0.1, "countdown '1' showing")
L.fire(key, "Countdown", "GO!") L.advance(0.5)
L.fire(key, "RoundBanner", "") L.advance(0.5)
L.check(cp.Visible and string.find(ct.Text, "FIGHT") ~= nil and ct.TextTransparency < 0.1, "FIGHT! not cut by GO!'s fade")
L.advance(3)
L.check(not cp.Visible, "popup hides after its duration")
-- winner modal: Winner + ResetToLobby in the same frame (what RoundSystem does)
L.fire(key, "RoundStart", "") L.advance(0.5)
local modal = find(ui, "WinnerModal")
L.fire(key, "Winner", "Bot_Max won the round!") L.fire(key, "ResetToLobby", "") L.advance(1.5)
L.check(modal.Visible, "winner modal stays up after ResetToLobby in the same frame")
local title = find(ui, "WinnerName")
L.check(title and title.Text == "Bot_Max won the round!", "winner name shown")
L.fire(key, "Intermission", "Waiting...") L.advance(1)
L.check(modal.Visible, "Intermission 2.5 s later doesn't cut it short")
L.advance(6)
L.check(not modal.Visible, "modal auto-hides after 7 s")
L.fire(key, "Winner", "DRAW! Nobody won this round") L.fire(key, "ResetToLobby", "") L.advance(1)
local hdr = ""
for _, d in modal:GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, "DRAW") then hdr ..= d.Text .. "|" end end
L.check(modal.Visible and string.find(hdr, "DRAW!") ~= nil and not string.find(hdr, "VICTORY"), "draw modal says DRAW (" .. hdr .. ")")
local vict = false
for _, d in modal:GetDescendants() do if d:IsA("TextLabel") and d.Visible and string.find(d.Text, "Dominator") then vict = true end end
L.check(not vict, "draw modal has no 'Dominator of the Arena!'")
L.advance(8)
L.fire(key, "Winner", "Nguyen won the round!") L.fire(key, "ResetToLobby", "") L.advance(1)
local row = find(modal, "RewardsRow")
L.check(modal.Visible and row and row.Visible, "own win shows reward cards")
L.advance(8)
-- own elimination
L.player:SetAttribute("InRound", true)
L.fire(key, "RoundStart", "") L.advance(0.3)
L.fire("Died") L.advance(0.4)
L.check(cp.Visible and string.find(ct.Text, "ELIMINATED") ~= nil, "own elimination popup")
L.advance(3)
-- ability button
for _, n in { "UseKitAbility", "GrappleStart" } do if not RS:FindFirstChild(n) then local e = roblox.Instance.new("RemoteEvent") e.Name = n e.Parent = RS end end
ls("KitAbilityUI", OLD and SP.KitAbilityUI.Source or fs.readFile(SRC .. "KitAbilityUI.lua"))
if not OLD then ls("KitAbilitySkin", SP.KitAbilitySkin.Source) ls("AbilityFeel", fs.readFile(SRC .. "AbilityFeel.lua")) end
L.player:SetAttribute("CurrentKit", "Kangaroo") L.advance(0.3)
local kgui = L.playerGui:FindFirstChild("KitAbilityUI")
local btn = kgui and kgui:FindFirstChild("AbilityBtn")
L.check(btn and btn.Visible, "ability button visible in round")
local akey = L.key(RS.UseKitAbility, "ev.OnClientEvent")
L.fire(akey, "Kangaroo", 8) L.advance(0.1)
for i = 1, 60 do L.fire("RenderStepped", 0.1) L.advance(0.1) end
local cd = find(btn, "Cooldown")
local cdText
for _, d in cd:GetChildren() do if d:IsA("TextLabel") then cdText = d end end
local bp, bs = L.absRect(btn)
local tp, ts = L.absRect(cdText)
local by, ty = bp.Y + bs.Y / 2, tp.Y + ts.Y / 2
print(string.format("ABIL %s btn cy %.1f text cy %.1f cdText=%s", DEV, by, ty, cdText.Text))
L.check(math.abs(by - ty) < 3, "cooldown number centred on the button at 75% through")
for i = 1, 30 do L.fire("RenderStepped", 0.1) L.advance(0.1) end
L.check(not cd.Visible, "cooldown done")
if not OLD then
	local ring = find(btn, "FeelReadyRing")
	L.check(ring ~= nil, "ready ring exists")
	L.check(find(btn, "FeelScale") ~= nil, "press scale exists")
end
-- cash float
if not OLD then
	local hud = L.mountGui("HUD", require("@lune/serde").decode("json", fs.readFile("/home/user/tab/work/rbx/imagemap.json")))
	ls("HudSkin", find(hud, "HudSkin") and find(hud, "HudSkin").Source or "")
	ls("HudFeel", fs.readFile(SRC .. "HudFeel.lua"))
	L.advance(7)
	local coins = L.playerGui.Parent:FindFirstChild("leaderstats"):FindFirstChild("Coins")
	coins.Value = 22850 L.fire(L.key(coins, "ev.Changed"), 22850) L.advance(0.2)
	local f = find(hud, "FeelCashFloat")
	L.check(f ~= nil and f.Text == "+100", "cash +100 float " .. (f and f.Text or "none"))
	L.advance(1.2)
	L.check(find(hud, "FeelCashFloat") == nil, "float cleaned up")
end
print("ERRORS", #L.errors) for _, e in L.errors do print("ERR", string.sub(tostring(e), 1, 200)) end
print("FAILS", L.fails)
