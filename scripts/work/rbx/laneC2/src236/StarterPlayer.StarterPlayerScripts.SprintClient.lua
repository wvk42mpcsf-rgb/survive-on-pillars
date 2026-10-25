-- SprintClient (StarterPlayerScripts LocalScript) — Tab, lane C, Oct 14 2026.
-- Input for the sprint system + the small stamina bar for keyboard / controller players.
--   PC: Shift (toggle by default; SOPSprint.Config.KeyboardMode = "hold" for hold-to-run). Roblox shift-lock moves to Ctrl.
--   Controller: click the left stick (L3) toggles.
--   Touch: the SPRINT button of the mobile action HUD calls _G.SOPSprint.toggle() (this script owns the state).
-- The server (SprintServer) owns stamina and speed; this script only asks, and shows what the server says
-- (player attributes SprintOn / Sprinting / SprintStamina / SprintWinded).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Sprint = require(RS:WaitForChild("SOPSprint"))
local C = Sprint.Config
local remote = RS:WaitForChild(C.RemoteName, 30)
if not remote then warn("[SprintClient] no " .. C.RemoteName .. " remote (is SprintServer installed?)") return end

-- ===== state + API =====
local changed = Instance.new("BindableEvent")
local exhausted = Instance.new("BindableEvent")
local wanted = false
local lastSent, lastSentAt = nil, -10

local function send(v)
	lastSent, lastSentAt = v, os.clock()
	remote:FireServer(v)
end

local function set(on)
	on = on == true
	if on and player:GetAttribute("SprintWinded") then
		exhausted:Fire("winded") -- still out of breath: the HUD shakes the button, nothing is sent
		return
	end
	if wanted == on then return end
	wanted = on
	send(on)
	changed:Fire(wanted)
end

local API = {}
function API.set(on) set(on) end
function API.toggle() set(not wanted) end
function API.isOn() return wanted end
function API.isActive() return player:GetAttribute("Sprinting") == true end
function API.stamina() return (player:GetAttribute("SprintStamina") or C.StaminaMax) / C.StaminaMax end
function API.winded() return player:GetAttribute("SprintWinded") == true end
API.Changed = changed.Event     -- (wantedOn)
API.Exhausted = exhausted.Event -- ("empty" | "winded")
_G.SOPSprint = API

-- the server switched us off (bar ran dry) or never got our message: follow the server
player:GetAttributeChangedSignal("SprintOn"):Connect(function()
	local s = player:GetAttribute("SprintOn") == true
	if s == wanted then return end
	if os.clock() - lastSentAt < 0.6 then return end -- our own request is still on its way
	if not s and wanted then
		wanted = false
		changed:Fire(false)
		if player:GetAttribute("SprintWinded") then exhausted:Fire("empty") end
	end
end)
-- resync every couple of seconds in case a request was dropped (rate limit / respawn)
task.spawn(function()
	while true do
		task.wait(2)
		local s = player:GetAttribute("SprintOn")
		if s ~= nil and s ~= wanted and os.clock() - lastSentAt > 1.5 and not (wanted and player:GetAttribute("SprintWinded")) then
			send(wanted)
		end
	end
end)

-- ===== input =====
local keys = {}
for _, k in ipairs(C.Keys or {}) do local ok, e = pcall(function() return Enum.KeyCode[k] end) if ok and e then table.insert(keys, e) end end
for _, k in ipairs(C.PadKeys or {}) do local ok, e = pcall(function() return Enum.KeyCode[k] end) if ok and e then table.insert(keys, e) end end

local function onAction(_, state, input)
	local isPad = input and input.KeyCode and tostring(input.KeyCode):find("Button") ~= nil
	if C.KeyboardMode == "hold" and not isPad then
		if state == Enum.UserInputState.Begin then set(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then set(false) end
	elseif state == Enum.UserInputState.Begin then
		API.toggle()
	end
	return Enum.ContextActionResult.Sink -- Shift never also flips shift-lock
end
if #keys > 0 then
	CAS:BindActionAtPriority("SOPSprint", onAction, false, Enum.ContextActionPriority.High.Value, table.unpack(keys))
end

-- shift-lock lives on Shift by default; give it Ctrl (DevForum-documented BoundKeys StringValue on MouseLockController)
if C.ShiftLockKeys then
	task.spawn(function()
		local ps = player:WaitForChild("PlayerScripts", 20)
		local pm = ps and ps:WaitForChild("PlayerModule", 20)
		local cm = pm and pm:WaitForChild("CameraModule", 10)
		local ml = cm and cm:WaitForChild("MouseLockController", 10)
		local bk = ml and ml:WaitForChild("BoundKeys", 10)
		if bk and bk:IsA("StringValue") then pcall(function() bk.Value = C.ShiftLockKeys end) end
	end)
end

-- ===== FOV kick (only when nobody else is using the FOV) =====
local FOV_BASE = 70
local fovTween
local function fov(on)
	if (C.FovKick or 0) <= 0 then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local from, to = on and FOV_BASE or FOV_BASE + C.FovKick, on and FOV_BASE + C.FovKick or FOV_BASE
	if math.abs(cam.FieldOfView - from) > 0.6 and not (fovTween and fovTween.PlaybackState == Enum.PlaybackState.Playing) then return end
	if fovTween then fovTween:Cancel() end
	fovTween = TweenService:Create(cam, TweenInfo.new(on and 0.25 or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FieldOfView = to })
	fovTween:Play()
end
player:GetAttributeChangedSignal("Sprinting"):Connect(function() fov(player:GetAttribute("Sprinting") == true) end)

-- ===== stamina bar (keyboard / controller; touch players see the ring on the SPRINT button instead) =====
local INK = Color3.fromRGB(21, 19, 31)
local pg = player:WaitForChild("PlayerGui")
for _, g in ipairs(pg:GetChildren()) do if g.Name == "SOPSprintBar" then g:Destroy() end end
local gui = Instance.new("ScreenGui")
gui.Name = "SOPSprintBar"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 215
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
gui.Parent = pg

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -118) -- just above the hotbar
bar.Size = UDim2.fromOffset(170, 14)
bar.BackgroundColor3 = Color3.new(1, 1, 1)
bar.BorderSizePixel = 0
bar.Visible = false
bar.Parent = gui
local c1 = Instance.new("UICorner") c1.CornerRadius = UDim.new(1, 0) c1.Parent = bar
local s1 = Instance.new("UIStroke") s1.Thickness = 2.5 s1.Color = INK s1.Parent = bar
local fill = Instance.new("Frame")
fill.Name = "Fill"
fill.Position = UDim2.fromOffset(3, 3)
fill.Size = UDim2.new(1, -6, 1, -6)
fill.BackgroundColor3 = Color3.fromRGB(0, 194, 255)
fill.BorderSizePixel = 0
fill.Parent = bar
local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(1, 0) c2.Parent = fill
local icon = Instance.new("ImageLabel")
icon.Name = "Runner"
icon.AnchorPoint = Vector2.new(1, 0.5)
icon.Position = UDim2.new(0, -4, 0.5, 0)
icon.Size = UDim2.fromOffset(26, 26)
icon.BackgroundTransparency = 1
icon.Image = ""
icon.Parent = bar
pcall(function()
	local Icons = require(RS:WaitForChild("SOPIcons", 5))
	icon.Image = Icons.get("act_sprint_on")
end)
local scale = Instance.new("UIScale") scale.Parent = bar
pcall(function()
	local DP = require(RS:WaitForChild("DeviceProfile", 5))
	DP.onChange(function() scale.Scale = DP.HudScale or 1 end)
end)

local hideAt = 0
local function refreshBar()
	local touchHud = UIS.TouchEnabled and pg:FindFirstChild("SOPActionHUD") ~= nil
	local s = API.stamina()
	local show = not touchHud and (API.isActive() or s < 0.999)
	if show then hideAt = os.clock() + 1.2 end
	bar.Visible = not touchHud and (show or os.clock() < hideAt)
	fill.Size = UDim2.new(math.clamp(s, 0, 1), -6 * math.clamp(s, 0, 1), 1, -6)
	fill.Visible = s > 0.01
	if API.winded() then fill.BackgroundColor3 = Color3.fromRGB(255, 77, 109)
	elseif s < 0.25 then fill.BackgroundColor3 = Color3.fromRGB(255, 176, 32)
	else fill.BackgroundColor3 = Color3.fromRGB(0, 194, 255) end
end
for _, a in ipairs({ "SprintStamina", "Sprinting", "SprintWinded" }) do player:GetAttributeChangedSignal(a):Connect(refreshBar) end
task.spawn(function() while gui.Parent do task.wait(0.5) refreshBar() end end)
refreshBar()
