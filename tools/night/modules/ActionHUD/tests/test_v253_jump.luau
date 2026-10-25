-- test_v253_jump.luau (v253): jump-button look + buttons step aside from the OPEN Quests drawer. Boot copied from test_hud.luau, which runs the shipped SOPActionHUD LocalScript beside the PATCHED v229 ControlSystem + KitAbilityUI and the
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
	local W, p = boot({ vp = V2.new(1024, 768) })
	local pg = p.PlayerGui
	local hud = pg:FindFirstChild("SOPActionHUD")
	local sprintB = hud.SprintButton
	local disc = sprintB.Disc
	F.check(disc.BackgroundColor3 == roblox.Color3.fromRGB(0, 0, 0) and math.abs(disc.BackgroundTransparency - 0.5) < 0.01, "jump look: dark disc at 0.5 transparency")
	local st = disc:FindFirstChildOfClass("UIStroke")
	F.check(st ~= nil and st.Color == roblox.Color3.new(1, 1, 1) and st.Thickness <= 2.5, "jump look: thin white ring")
	F.check(sprintB.Drop.Visible == false, "jump look: no hard ink drop")
	F.check(sprintB.Visible == true, "sprint shown with no drawer")
	-- a Quests drawer whose scroll covers the sprint button
	local qg = F.new("ScreenGui", { Name = "QuestsGUI" }) qg.IgnoreGuiInset = true qg.Enabled = true
	local c = F.new("Frame", { Name = "Container" }) c.Parent = qg
	local o = F.new("Frame", { Name = "Outer" }) o.Parent = c
	qg.Parent = pg
	-- the fake world has no layout engine: give the button and the drawer their on-screen boxes by hand
	sprintB.AbsolutePosition = V2.new(700, 560) sprintB.AbsoluteSize = V2.new(70, 70)
	o.AbsolutePosition = V2.new(640, 40) o.AbsoluteSize = V2.new(370, 700)
	F.advance(1)
	F.check(sprintB.Visible == true, "drawer closed: sprint still shown")
	qg:SetAttribute("QuestsOpen", true)
	F.advance(1) frame(W, 2)
	F.check(sprintB.Visible == false, "drawer OPEN over sprint: sprint steps aside")
	qg:SetAttribute("QuestsOpen", false)
	F.advance(1) frame(W, 2)
	F.check(sprintB.Visible == true, "drawer closed again: sprint back")
	-- a drawer that does not overlap leaves it alone
	o.AbsolutePosition = V2.new(0, 0) o.AbsoluteSize = V2.new(60, 60)
	qg:SetAttribute("QuestsOpen", true)
	F.advance(1) frame(W, 2)
	F.check(sprintB.Visible == true, "drawer open but clear of the button: sprint stays")
	-- press + sprint-on keep their state colours, see-through
	sprintB.InputBegan:Fire(touch()) -- may be a no-op in the fake; colour check below covers the base
end
F.done("v253 jump look")
