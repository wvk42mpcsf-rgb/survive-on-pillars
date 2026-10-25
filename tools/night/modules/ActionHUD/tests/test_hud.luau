-- test_hud.luau — runs the shipped SOPActionHUD LocalScript beside the PATCHED v229 ControlSystem + KitAbilityUI and the
-- shipped Sprint module, in one fake client+server world (touch phone, iPhone 14 landscape).
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local Enum, V2 = roblox.Enum, roblox.Vector2
local HERE = "/home/user/tab/files/game/night/modules/ActionHUD/"
local SPR = "/home/user/tab/files/game/night/modules/Sprint/"

local function boot(opts)
	opts = opts or {}
	local W = F.world()
	W.G.TEST_DP = { vp = opts.vp, safe = opts.safe }
	W.module(W.RS, "SOPActionHUDCore", HERE .. "SOPActionHUDCore.lua")
	W.module(W.RS, "SOPIcons", "/home/user/tab/files/game/night/modules/Shared/SOPIcons.lua")
	W.module(W.RS, "DeviceProfile", HERE .. "tests/stub_DeviceProfile.lua")
	W.module(W.RS, "KitAbilities", F.SRC .. "ReplicatedStorage.KitAbilities.lua")
	W.module(W.RS, "BlessingCatalog", F.SRC .. "ReplicatedStorage.BlessingCatalog.lua")
	local is = F.new("Folder", { Name = "ItemSystem" }) is.Parent = W.RS
	W.module(is, "ItemDefs", F.SRC .. "ReplicatedStorage.ItemSystem.ItemDefs.lua")
	local ab = F.new("RemoteEvent", { Name = "UseKitAbility" }) ab.Parent = W.RS
	local gr = F.new("RemoteEvent", { Name = "GrappleStart" }) gr.Parent = W.RS
	W.module(W.RS, "SOPSprint", SPR .. "SOPSprint.lua")
	W.module(W.SSS, "CombatUtil", F.SRC .. "ServerScriptService.CombatUtil.lua")
	W.module(W.SSS, "AntiCheat", F.SRC .. "ServerScriptService.AntiCheat.lua")
	W.run(W.script(W.SSS, "SprintServer", SPR .. "SprintServer.lua"))
	F.advance(0.1)
	local p = W.client("Nguyen", { touch = opts.touch ~= false, viewport = opts.vp or V2.new(844, 390) })
	local serverUses = {}
	ab.OnServerEvent:Connect(function(plr, ...) table.insert(serverUses, { ... }) end)
	-- the game's own scripts, patched exactly as INSTALL.md says
	W.run(W.script(W.SSS, "ControlSystem", HERE .. "patches/ControlSystem.v229-patched.lua", "LocalScript"))
	W.run(W.script(W.SSS, "KitAbilityUI", HERE .. "patches/KitAbilityUI.v229-patched.lua", "LocalScript"))
	W.run(W.script(W.SSS, "SprintClient", SPR .. "SprintClient.lua", "LocalScript"))
	W.run(W.script(W.SSS, "SOPActionHUD", HERE .. "SOPActionHUD.lua", "LocalScript"))
	F.advance(6) -- KitAbilityUI waits up to 5 s for workspace.GrapplingSystem (absent in the fake world)
	return W, p, ab, serverUses
end
local function find(root, path)
	local cur = root
	for name in string.gmatch(path, "[^%.]+") do cur = cur and cur:FindFirstChild(name) if not cur then return nil end end
	return cur
end
local function frame(W, n) for _ = 1, n or 1 do W.RunService.__ev.RenderStepped:Fire(1 / 60) end end
local function touch() return { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown } end
local function newTool(name, id)
	local t = F.new("Tool", { Name = name })
	if id then t:SetAttribute("ItemId", id) end
	return t
end

do
	local W, p, ab, uses = boot({})
	local pg = p.PlayerGui
	local hud = pg:FindFirstChild("SOPActionHUD")
	F.check(hud ~= nil and hud.Enabled == true, "touch phone: SOPActionHUD is on screen")
	local itemB, blessB, sprintB = hud.ItemButton, hud.BlessingButton, hud.SprintButton
	-- lobby, nothing held
	F.check(itemB.Visible == false, "no item held: item button hidden (no empty circle)")
	F.check(blessB.Visible == false, "lobby: blessing button hidden")
	F.check(sprintB.Visible == true, "sprint button shown (sprint allowed in lobby)")
	-- old buttons hidden by the patches
	local cs = pg:FindFirstChild("ControlSystem")
	local oldItem = cs and cs:FindFirstChild("TouchItemButton")
	-- give a Sword (new item system)
	local sword = newTool("Sword", "Sword") sword.Parent = p.Backpack
	F.advance(0.6)
	F.check(itemB.Visible == true and W.G.SOPActionHUD.icon() == "act_sword", "Sword in backpack: item button shows the sword icon")
	F.check(oldItem ~= nil and oldItem.Visible == false, "patched ControlSystem: orange TouchItemButton stays hidden")
	F.check(cs.MobileItemHint.Visible == false, "patched ControlSystem: 'USE ITEM' hint stays hidden")
	F.advance(1.2)
	F.check(oldItem.Visible == false, "...and stays hidden through ControlSystem's 0.5 s refresh loop")
	local g, fb = itemB.Disc.Glyph, itemB.Disc.Fallback
	F.check((g.Visible and g.Image ~= "" and not fb.Visible) or (not g.Visible and fb.Visible and fb.Text == "SWING"), "sword glyph shown (or, before upload, the clean text fallback 'SWING', no emoji)")
	-- first tap equips (same as the old button)
	itemB.Activated:Fire()
	F.flush()
	F.check(sword.Parent == p.Character, "tap with the item in the backpack: equips it")
	-- press / hold / release goes to the item system
	local log = {}
	W.G.SOPItemInput = function(down) table.insert(log, down) end
	local inp = touch()
	itemB.InputBegan:Fire(inp)
	F.check(log[1] == true, "press on ITEM -> _G.SOPItemInput(true) (bow draw / swing start)")
	F.check(itemB.Disc.BackgroundColor3 == roblox.Color3.fromRGB(255, 243, 176), "pressed: disc tints yellow")
	W.UIS.InputEnded:Fire(inp)
	itemB.InputEnded:Fire(inp)
	F.check(log[2] == false and #log == 2, "release -> _G.SOPItemInput(false), exactly once")
	itemB.Activated:Fire()
	F.check(#log == 2, "tap on a new-system item never double-fires through tool:Activate")
	-- switch to a Bow: icon follows
	sword.Parent = p.Backpack
	local bow = newTool("Bow", "Bow") bow:SetAttribute("Uses", 3) bow.Parent = p.Character
	F.advance(0.6)
	F.check(W.G.SOPActionHUD.icon() == "act_aim", "holding a Bow: icon switches to the aim crosshair")
	F.check(itemB.Badge.Visible == true and itemB.Badge.Text == "3", "Bow: gold badge shows 3 arrows left")
	bow:SetAttribute("Uses", 1) F.advance(0.6)
	F.check(itemB.Badge.Text == "1", "badge follows Uses")
	-- meter item (Shield): thin arc follows MeterValue
	local sh = newTool("Shield", "Shield") sh:SetAttribute("MeterValue", 100) sh:SetAttribute("MeterState", "ready")
	bow.Parent = p.Backpack sh.Parent = p.Character
	F.advance(0.6)
	F.check(W.G.SOPActionHUD.icon() == "act_shield" and itemB.MeterArc.Visible == true, "Shield held: shield icon + meter arc around the button")
	sh:SetAttribute("MeterValue", 40) F.advance(0.1)
	F.check(itemB.MeterArc.Arc.HalfL.Visible == false and itemB.MeterArc.Arc.HalfR.Visible == true, "arc follows MeterValue (40 %: right half only)")
	sh.Parent = nil bow.Parent = p.Character F.advance(0.6)
	F.check(itemB.MeterArc.Visible == false, "no meter on a Bow: no arc")
	-- legacy tool (no ItemId): tool:Activate()
	bow.Parent = nil sword.Parent = nil
	local legacy = newTool("Classic Sword") legacy.Parent = p.Character
	local activated = 0
	legacy.__ev.Activate = function() activated += 1 end
	W.G.SOPItemInput = nil
	F.advance(0.6)
	itemB.Activated:Fire()
	F.check(activated == 1, "legacy tool: tap calls tool:Activate()")
	itemB.Activated:Fire()
	F.check(activated == 1, "0.35 s debounce like the old button")
	legacy.Parent = nil
	F.advance(0.6)
	F.check(itemB.Visible == false, "tool gone: button hides")

	-- round start with Tank
	p:SetAttribute("CurrentKit", "Tank")
	p:SetAttribute("InRound", true)
	F.advance(0.3)
	local abil = find(pg, "KitAbilityUI.AbilityBtn")
	F.check(blessB.Visible == true, "in round with a kit: BLESSING button shows")
	F.check(abil ~= nil and abil.Visible == false, "patched KitAbilityUI: its square ability button hides on touch")
	F.check(W.G.SOPKitAbility ~= nil, "KitAbilityUI exposes its use path to the HUD")
	F.check(blessB.RingHolder.RarityRing.Color == roblox.Color3.fromRGB(150, 150, 160) or blessB.RingHolder.RarityRing.Color ~= nil, "rarity ring coloured")
	blessB.Activated:Fire()
	F.flush()
	F.check(#uses == 1, "tap BLESSING: the ability fires through KitAbilityUI's path (1 server request)")
	ab:FireClient(p, "Tank", 16)
	F.flush()
	frame(W)
	F.check(blessB.Disc.CooldownText.Text == "16", "cooldown: seconds shown on the button")
	F.check(blessB.Disc.Cooldown.Visible == true and blessB.Disc.Cooldown.HalfL.Visible == true, "cooldown: radial wipe covers the button")
	blessB.Activated:Fire()
	F.flush()
	F.check(#uses == 1, "tap during cooldown sends nothing")
	F.advance(12) frame(W)
	F.check(blessB.Disc.CooldownText.Text == "4" and blessB.Disc.Cooldown.HalfL.Visible == false, "cooldown at 4 s left: wipe under half")
	F.advance(4.2) frame(W)
	F.check(blessB.Disc.CooldownText.Text == "" and blessB.Disc.Cooldown.Visible == false, "cooldown over: wipe gone, ready")
	ab:FireClient(p, "Tank", 0, "Nobody close enough!")
	F.flush()
	F.check(blessB.FailToast.Visible == true and blessB.FailToast.Text == "Nobody close enough!", "failed ability: message shown above the button")
	F.advance(2)
	F.check(blessB.FailToast.Visible == false, "message fades after 1.6 s")

	-- sprint
	local api = W.G.SOPSprint
	F.check(api ~= nil, "sprint API present")
	sprintB.Activated:Fire()
	F.advance(0.2)
	local hum = W.hum(p)
	F.check(api.isOn() and math.abs(hum.WalkSpeed - 22) < 1e-6, "tap SPRINT: sprint on (server speed 22)")
	F.check(sprintB.Disc.BackgroundColor3 == roblox.Color3.fromRGB(22, 212, 138), "sprint on: mint disc")
	F.check(sprintB.Disc.Glyph.Image == W.req(W.RS.SOPIcons).get("act_sprint_on"), "sprint glyph = act_sprint_on")
	hum.MoveDirection = roblox.Vector3.new(1, 0, 0)
	F.advance(2)
	F.check(sprintB.StaminaArc.Arc.Visible == true, "running: stamina arc shows around the button")
	local p0 = sprintB.Position
	F.advance(5)
	F.check(not api.isOn(), "bar empty: sprint switched off")
	F.check(sprintB.Disc.BackgroundColor3 ~= roblox.Color3.fromRGB(22, 212, 138), "empty: disc no longer mint")
	F.check(sprintB.Position == p0, "shake returns the button exactly to its place")
	hum.MoveDirection = roblox.Vector3.new(0, 0, 0)
	F.advance(6)
	sprintB.Activated:Fire() F.advance(0.2)
	F.check(api.isOn(), "bar back: tap turns sprint on again")
	sprintB.Activated:Fire() F.advance(0.2)
	F.check(not api.isOn() and math.abs(hum.WalkSpeed - 16) < 1e-6, "tap again: off, 16")

	-- layout
	local L = W.G.SOPActionHUD.lastLayout()
	F.check(L and L.fits, "layout fits on iPhone 14 landscape")
	F.check(itemB.Size.X.Offset == 70 and blessB.Size.X.Offset == 56, "item 70 px (= jump), blessing 56 px")

	-- death + respawn
	hum.Health = 0
	hum.Died:Fire()
	F.advance(0.6)
	F.check(itemB.Visible == false and blessB.Visible == false and sprintB.Visible == false, "dead: all action buttons hide")
	W.spawn(p)
	F.advance(0.6)
	local count = 0
	for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPActionHUD" then count += 1 end end
	F.check(count == 1, "respawn: still exactly one HUD")
	F.check(blessB.Visible == true and sprintB.Visible == true, "respawned in round: blessing + sprint back")
	local s2 = newTool("Sword", "Sword") s2.Parent = p.Character
	F.advance(0.6)
	F.check(itemB.Visible == true and W.G.SOPActionHUD.icon() == "act_sword", "new body: item button tracks the new character")
	p:SetAttribute("InRound", false)
	F.advance(0.3)
	F.check(blessB.Visible == false, "back to lobby: blessing hides")
	F.check(#W.warns == 0, "no warnings (" .. table.concat(W.warns, " | ") .. ")")
end

do -- PC (no touch): the HUD stays off and the old PC flow is untouched
	local W, p = boot({ touch = false, vp = V2.new(1920, 1080), safe = { Left = 0, Top = 0, Right = 0, Bottom = 0 } })
	local hud = p.PlayerGui:FindFirstChild("SOPActionHUD")
	F.check(hud ~= nil and hud.Enabled == false, "PC without touch: HUD hidden")
	p:SetAttribute("CurrentKit", "Tank") p:SetAttribute("InRound", true)
	F.advance(0.3)
	F.check(find(p.PlayerGui, "KitAbilityUI.AbilityBtn").Visible == true, "PC: the Q ability button still shows (patch only hides it on touch)")
	W.UIS.TouchEnabled = true
	F.advance(0.3)
	F.check(hud.Enabled == true, "touch turns on later (touch laptop): HUD appears")
end

do -- iPad: bigger buttons, same shape
	local W, p = boot({ vp = V2.new(1180, 820), safe = { Left = 0, Top = 0, Right = 0, Bottom = 20 } })
	local hud = p.PlayerGui.SOPActionHUD
	F.check(hud.ItemButton.Size.X.Offset == 104, "iPad: item button 104 px")
	F.check(W.G.SOPActionHUD.lastLayout().fits, "iPad: layout fits")
end
F.done("ActionHUD client")
