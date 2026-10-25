-- PanelHud (Tab, Oct 10 2026, SOP Test v15): the ONE shared "a big panel is open" HUD manager for every panel in the
-- game (shop, battle pass, blessings, items, settings, ...). Nguyen, Oct 10 12:29 AM: "remove all the gui except the shop
-- one when the shop is open". While any panel is open:
--   * the lobby HUD items in SLIDE (HUD/Icons, HUD/CurrencyContainer, the 3 top-left icons, the Quests tab) slide + fade
--     out over 0.2 s (as the v13 shop did), then
--   * EVERY other enabled ScreenGui in PlayerGui is switched off (RoundUI's banner / timer / players-left / kill feed,
--     CrosshairUI, the hotbar, mobile buttons, ...) except the panels themselves, Roblox's own TouchGui (joystick) and the
--     KEEP list below, and Roblox's player list is closed if it was open;
--   * ScreenGuis that appear while a panel is open are switched off too.
-- Close restores EXACTLY: every item / gui gets the value its own scripts want now (if LobbyHUDVisibility or RoundUI
-- shows / hides something while a panel is open, that is what comes back), and a round start keeps the lobby HUD hidden
-- (RoundUIEvent "RoundStart", the same signal LobbyHUDVisibility uses). Several panels share one hide (ref-counted).
-- Rollback: a view that requires this can go back to its old hider (ShopConfig.UsePanelHud = false for the shop).
-- API:  local hud = PanelHud.new(ownerScreenGui, { reduced = fn })   hud:hide()  hud:show()  hud:isHidden()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local PanelHud = {}
PanelHud.__index = PanelHud

-- lobby HUD pieces that slide away (nice motion) before their ScreenGui is switched off
PanelHud.SLIDE = {
	"HUD/Icons", "HUD/CurrencyContainer", "HUD/DailyRewardsButton", "HUD/IndexButton", "HUD/Icon", "QuestsGUI/Container",
}
-- ScreenGuis that are never switched off (Roblox's touch controls, the reward fly-to-counter layer, gamepad hints,
-- chat). Any ScreenGui with the attribute PanelHudKeep = true is kept as well.
PanelHud.KEEP = {
	TouchGui = true, RewardFX = true, DP_GamepadMenuHints = true, Chat = true, BubbleChat = true, Freecam = true,
	DP_Probe = true, DP_ProbeSafe = true,
}
PanelHud.CORE = { "PlayerList" } -- Roblox core guis closed (only if they were open)
PanelHud.DURATION = 0.14

local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" }, ImageButton = { "ImageTransparency" },
	TextLabel = { "TextTransparency", "TextStrokeTransparency" }, TextButton = { "TextTransparency", "TextStrokeTransparency" },
	TextBox = { "TextTransparency", "TextStrokeTransparency" },
	UIStroke = { "Transparency" },
}

-- ===== one shared state for the whole client =====
local S = {
	player = nil, pg = nil, inited = false,
	owners = {},      -- ScreenGui -> true while that panel is open
	panels = {},      -- every ScreenGui that ever registered as a panel (never switched off by another panel)
	hidden = nil,     -- { slides = {...}, guis = {...}, cores = {...} } while any panel is open
	roundHidden = false,
	tweens = {}, token = 0, reduced = function() return false end,
	lastRestored = nil,
}

local function tween(o, props, dur, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(dur or PanelHud.DURATION, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	table.insert(S.tweens, tw)
	return tw
end
local function cancelTweens()
	for _, tw in ipairs(S.tweens) do pcall(function() tw:Cancel() end) end
	S.tweens = {}
end

local function snapshotFade(root)
	local snap = {}
	local function add(o)
		for cls, props in pairs(FADE_PROPS) do
			if o:IsA(cls) then
				for _, p in ipairs(props) do
					local ok, v = pcall(function() return o[p] end)
					if ok and type(v) == "number" and v < 1 then table.insert(snap, { o, p, v }) end
				end
			end
		end
	end
	add(root)
	for _, d in ipairs(root:GetDescendants()) do add(d) end
	return snap
end

local function slideOffset(o, dist)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local c = o.AbsolutePosition + o.AbsoluteSize / 2
	local dl, dr, dt = c.X, vp.X - c.X, c.Y
	if dt < dl and dt < dr and dt < vp.Y * 0.2 then return UDim2.fromOffset(0, -dist) end
	if dr < dl then return UDim2.fromOffset(dist, 0) end
	return UDim2.fromOffset(-dist, 0)
end

local function resolveChild(path)
	local guiName, child = path:match("^([^/]+)/(.+)$")
	if not guiName then return nil end
	local sg = S.pg:FindFirstChild(guiName)
	if not (sg and sg:IsA("ScreenGui")) then return nil end
	local o = sg
	for part in child:gmatch("[^/]+") do o = o and o:FindFirstChild(part) end
	if o and o:IsA("GuiObject") then return o, sg end
	return nil
end

local function keepGui(sg)
	if S.panels[sg] or S.owners[sg] then return true end
	if PanelHud.KEEP[sg.Name] then return true end
	local ok, v = pcall(function() return sg:GetAttribute("PanelHudKeep") end)
	return ok and v == true
end

local function init()
	if S.inited then return end
	S.inited = true
	S.player = Players.LocalPlayer
	S.pg = S.player:WaitForChild("PlayerGui")
	local function onRound(action)
		if action == "RoundStart" then
			if not S.player:GetAttribute("AFKMode") then
				S.roundHidden = true
				task.defer(function()
					-- LobbyHUDVisibility hides every top-level HUD item at round start; never bring them back mid-round
					for _, r in ipairs(S.lastRestored or {}) do
						if r.gui and r.gui.Name == "HUD" and r.obj.Parent == r.gui then r.obj.Visible = false end
					end
					if S.hidden then
						for _, r in ipairs(S.hidden.slides) do if r.gui.Name == "HUD" then r.was = false end end
					end
				end)
			end
		elseif action == "ResetToLobby" or action == "Intermission" then
			S.roundHidden = false
		end
	end
	local ev = ReplicatedStorage:FindFirstChild("RoundUIEvent")
	if ev then ev.OnClientEvent:Connect(onRound)
	else task.spawn(function()
		ev = ReplicatedStorage:WaitForChild("RoundUIEvent", 30)
		if ev then ev.OnClientEvent:Connect(onRound) end
	end) end
	S.player.CharacterAdded:Connect(function() S.roundHidden = false end)
	S.player:GetAttributeChangedSignal("AFKMode"):Connect(function()
		if S.player:GetAttribute("AFKMode") then S.roundHidden = false end
	end)
	-- a ScreenGui that shows up while a panel is open is switched off too (and restored on close)
	S.pg.ChildAdded:Connect(function(c)
		if not S.hidden or not c:IsA("ScreenGui") then return end
		task.defer(function()
			if S.hidden and c.Parent == S.pg then
				local ok = pcall(function() return c.Enabled end)
				if ok then PanelHud._hideGui(c) end
			end
		end)
	end)
end

-- switch one ScreenGui off and keep it off while panels are open (its own scripts' wishes are remembered)
function PanelHud._hideGui(sg)
	local H = S.hidden
	if not H or keepGui(sg) then return end
	for _, r in ipairs(H.guis) do if r.obj == sg then return end end
	local r = { obj = sg, was = sg.Enabled }
	table.insert(H.guis, r)
	r.conn = sg:GetPropertyChangedSignal("Enabled"):Connect(function()
		if S.hidden ~= H or r.dropped then return end
		if keepGui(sg) then return end -- it opened as a panel itself
		if sg.Enabled then
			r.was = true
			sg.Enabled = false
		end
	end)
	if sg.Enabled then sg.Enabled = false end
end

local function hideAll()
	cancelTweens()
	S.token += 1
	local my = S.token
	local H = { slides = {}, guis = {}, cores = {} }
	S.hidden = H
	local instant = S.reduced()
	-- 1) lobby HUD slides away
	local slideGuis = {}
	for _, path in ipairs(PanelHud.SLIDE) do
		local o, sg = resolveChild(path)
		if o and sg and sg.Enabled and not keepGui(sg) and o.Visible then
			local r = { obj = o, gui = sg, was = true, pos = o.Position, fade = snapshotFade(o),
				off = slideOffset(o, math.max(60, o.AbsoluteSize.X * 0.6)), parked = false }
			table.insert(H.slides, r)
			slideGuis[sg] = true
			r.conn = o:GetPropertyChangedSignal("Visible"):Connect(function()
				if S.hidden ~= H or not o.Visible or not r.parked then return end
				r.was = true
				o.Visible = false
			end)
			if instant then
				o.Visible = false
				r.parked = true
			else
				tween(o, { Position = r.pos + r.off }, PanelHud.DURATION, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				for _, f in ipairs(r.fade) do tween(f[1], { [f[2]] = 1 }) end
			end
		end
	end
	local function park()
		if my ~= S.token or S.hidden ~= H then return end
		for _, r in ipairs(H.slides) do
			if not r.parked then
				r.obj.Visible = false
				r.obj.Position = r.pos
				for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
				r.parked = true
			end
		end
		-- 2) every other ScreenGui off (the HUD's own ScreenGui too, once its pieces have slid away)
		for _, c in ipairs(S.pg:GetChildren()) do
			if c:IsA("ScreenGui") then PanelHud._hideGui(c) end
		end
	end
	-- guis that are not sliding go off at once; the sliding ones after their 0.2 s slide
	for _, c in ipairs(S.pg:GetChildren()) do
		if c:IsA("ScreenGui") and not slideGuis[c] then PanelHud._hideGui(c) end
	end
	if instant then park() else task.delay(PanelHud.DURATION + 0.02, park) end
	-- 3) Roblox's player list
	for _, name in ipairs(PanelHud.CORE) do
		local ok, ct = pcall(function() return Enum.CoreGuiType[name] end)
		if ok and ct then
			local ok2, on = pcall(function() return StarterGui:GetCoreGuiEnabled(ct) end)
			if ok2 and on then
				pcall(function() StarterGui:SetCoreGuiEnabled(ct, false) end)
				table.insert(H.cores, ct)
			end
		end
	end
end

local function showAll()
	local H = S.hidden
	if not H then return end
	S.hidden = nil
	cancelTweens()
	S.token += 1
	local instant = S.reduced()
	for _, ct in ipairs(H.cores) do pcall(function() StarterGui:SetCoreGuiEnabled(ct, true) end) end
	-- guis first (so the HUD is on again before its pieces slide back in)
	for _, r in ipairs(H.guis) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		local sg = r.obj
		if sg.Parent and r.was and not r.dropped then
			-- RoundUI etc.: whatever their scripts want now. A popup panel that something enabled meanwhile stays shut.
			sg.Enabled = true
		end
	end
	for _, r in ipairs(H.slides) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		local o = r.obj
		local home = r.parked and o.Position or r.pos
		for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
		local want = r.was
		if S.roundHidden and r.gui.Name == "HUD" then want = false end
		if want and o.Parent then
			if instant then
				o.Position = home
				o.Visible = true
			else
				o.Position = home + r.off
				o.Visible = true
				tween(o, { Position = home })
				for _, f in ipairs(r.fade) do
					pcall(function() f[1][f[2]] = 1 end)
					tween(f[1], { [f[2]] = f[3] })
				end
			end
		else
			o.Position = home
			if not want then o.Visible = false end
		end
	end
	S.lastRestored = H.slides
	task.delay(1, function() if S.lastRestored == H.slides then S.lastRestored = nil end end)
end

function PanelHud.new(owner, opts)
	init()
	opts = opts or {}
	if opts.reduced then S.reduced = opts.reduced end
	S.panels[owner] = true
	return setmetatable({ owner = owner }, PanelHud)
end

function PanelHud:hide()
	local owner = self.owner
	if S.owners[owner] then return end
	S.owners[owner] = true
	if S.hidden then
		-- another panel already hid everything: if it had switched this one off, forget that record
		for _, r in ipairs(S.hidden.guis) do if r.obj == owner then r.dropped = true end end
		return
	end
	hideAll()
end

function PanelHud:show()
	local owner = self.owner
	if not S.owners[owner] then return end
	S.owners[owner] = nil
	if next(S.owners) == nil then showAll() end
end

function PanelHud:isHidden() return S.hidden ~= nil end
function PanelHud.state() return S end -- (harness)

return PanelHud
