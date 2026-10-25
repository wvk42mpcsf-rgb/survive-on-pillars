
-- test_sprint_client.luau — runs the shipped SprintClient against the shipped SprintServer in one fake world.
local F = require("../../_testlib/fake")
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local HERE = "/home/user/tab/files/game/night/modules/Sprint/"
local function boot(opts)
	local W = F.world()
	W.module(W.RS, "SOPSprint", HERE .. "SOPSprint.lua")
	W.module(W.RS, "SOPIcons", "/home/user/tab/files/game/night/modules/Shared/SOPIcons.lua")
	W.module(W.SSS, "CombatUtil", F.SRC .. "ServerScriptService.CombatUtil.lua")
	W.module(W.SSS, "AntiCheat", F.SRC .. "ServerScriptService.AntiCheat.lua")
	W.run(W.script(W.SSS, "SprintServer", HERE .. "SprintServer.lua"))
	F.advance(0.1)
	local p = W.client("Nguyen", opts)
	-- PlayerModule's MouseLockController.BoundKeys (what Roblox ships)
	local pm = F.new("ModuleScript", { Name = "PlayerModule" }) pm.Parent = p.PlayerScripts
	local cm = F.new("ModuleScript", { Name = "CameraModule" }) cm.Parent = pm
	local ml = F.new("ModuleScript", { Name = "MouseLockController" }) ml.Parent = cm
	local bk = F.new("StringValue", { Name = "BoundKeys", Value = "LeftShift,RightShift" }) bk.Parent = ml
	W.run(W.script(W.SSS, "SprintClient", HERE .. "SprintClient.lua", "LocalScript"))
	F.advance(0.5)
	return W, p, bk
end

do
	local W, p, bk = boot({})
	local API = W.G.SOPSprint
	F.check(API ~= nil, "exposes _G.SOPSprint for the mobile HUD")
	F.check(W.actions.SOPSprint ~= nil and #W.actions.SOPSprint.keys == 2, "binds Shift + L3 through ContextActionService")
	F.check(bk.Value == "LeftControl,RightControl", "shift-lock moved from Shift to Ctrl")
	local r = W.press("SOPSprint", "Begin")
	F.flush()
	F.check(r == roblox.Enum.ContextActionResult.Sink, "Shift is sunk (never also flips shift-lock)")
	local hum = W.hum(p)
	F.check(API.isOn() and math.abs(hum.WalkSpeed - 22) < 1e-6, "tap Shift: sprint on, server speed 22")
	F.advance(0.3)
	F.check(W.cam.FieldOfView == 74, "FOV kick +4 while sprinting")
	W.press("SOPSprint", "End") F.flush()
	F.check(API.isOn(), "toggle mode: releasing Shift keeps it on")
	W.press("SOPSprint", "Begin") F.advance(0.3)
	F.check(not API.isOn() and hum.WalkSpeed == 16 and W.cam.FieldOfView == 70, "tap again: off, 16, FOV back")
	-- run dry while holding sprint: server turns it off, client follows and reports Exhausted
	local ex = nil
	API.Exhausted:Connect(function(why) ex = why end)
	API.set(true) F.flush()
	hum.MoveDirection = V3.new(1, 0, 0)
	F.advance(7)
	F.check(not API.isOn() and ex == "empty" and hum.WalkSpeed == 16, "bar empty: client follows the server OFF + Exhausted('empty')")
	ex = nil
	API.toggle() F.flush()
	F.check(not API.isOn() and ex == "winded", "tapping while winded: refused locally with Exhausted('winded')")
	hum.MoveDirection = V3.new(0, 0, 0)
	F.advance(3)
	API.toggle() F.flush()
	F.check(API.isOn() and math.abs(hum.WalkSpeed - 22) < 1e-6, "after recovering, sprint works again")
	-- the bar
	local bar = p.PlayerGui.SOPSprintBar.Bar
	hum.MoveDirection = V3.new(1, 0, 0)
	F.advance(1)
	F.check(bar.Visible == true, "keyboard: stamina bar shows while draining")
	API.set(false) hum.MoveDirection = V3.new(0, 0, 0)
	F.advance(6)
	F.check(bar.Visible == false, "bar hides again once full")
	-- a dropped request is re-sent by the resync loop
	API.set(true) F.flush()
	p:SetAttribute("SprintOn", false) -- pretend the server never heard us (server state says off)
	W.req(W.RS.SOPSprint) -- (no-op)
	F.advance(4)
	F.check(API.isOn(), "client keeps its choice when the server's word looks stale")
end

do -- hold mode
	local W, p = boot({})
	W.req(W.RS.SOPSprint).Config.KeyboardMode = "hold"
	local API = W.G.SOPSprint
	W.press("SOPSprint", "Begin") F.flush()
	F.check(API.isOn(), "hold mode: on while held")
	W.press("SOPSprint", "End") F.flush()
	F.check(not API.isOn() and W.hum(p).WalkSpeed == 16, "hold mode: off on release")
	W.press("SOPSprint", "Begin", "ButtonL3") F.flush() W.press("SOPSprint", "End", "ButtonL3") F.flush()
	F.check(API.isOn(), "controller L3 always toggles (even in hold mode)")
end

do -- touch device with the action HUD present: no keyboard bar
	local W, p = boot({ touch = true })
	local hud = F.new("ScreenGui", { Name = "SOPActionHUD" }) hud.Parent = p.PlayerGui
	W.G.SOPSprint.set(true) W.hum(p).MoveDirection = V3.new(1, 0, 0)
	F.advance(1.5)
	F.check(p.PlayerGui.SOPSprintBar.Bar.Visible == false, "touch + action HUD: the HUD ring shows stamina, no extra bar")
end
F.done("sprint client")
