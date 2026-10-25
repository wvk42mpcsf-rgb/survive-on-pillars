-- ShopHud (Tab, Oct 10 2026, shop v13): hides the lobby HUD while the shop is open so the shop can sit dead centre,
-- and restores it exactly on close. The lists live in ShopConfig.HideHudWhenOpen / KeepHudWhenOpen.
--   "Gui/Child"  = a top-level GuiObject inside PlayerGui.Gui  -> slid + faded out, then Visible = false
--   "Gui"        = a whole ScreenGui                          -> Enabled = false
--   "@PlayerList" (any "@<CoreGuiType>")                       -> StarterGui:SetCoreGuiEnabled(type, false) if it was on
-- Exact restore: everything is put back to the value it had when the shop opened. The HUD's own scripts keep
-- authority while the shop is open: if LobbyHUDVisibility (or anything else) shows / hides one of these items while
-- the shop is open, that is the value restored on close, and a round start (RoundUIEvent "RoundStart", the same
-- signal LobbyHUDVisibility hides the lobby HUD on) keeps HUD items hidden instead of bringing them back mid-round.
-- Positions and transparencies are only touched during the 0.2 s slide / fade; while hidden the item sits at its
-- real position with its real transparencies, so DeviceLayout can still move it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local H = {}
H.__index = H

local FADE_PROPS = {
	GuiObject = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" }, ImageButton = { "ImageTransparency" },
	TextLabel = { "TextTransparency", "TextStrokeTransparency" }, TextButton = { "TextTransparency", "TextStrokeTransparency" },
	TextBox = { "TextTransparency", "TextStrokeTransparency" },
	UIStroke = { "Transparency" },
}

local function listSet(list)
	local s = {}
	for _, v in ipairs(list or {}) do s[v] = true end
	return s
end

function H.new(opts)
	local self = setmetatable({}, H)
	self.player = Players.LocalPlayer
	self.pg = self.player:WaitForChild("PlayerGui")
	self.hideList = opts.hide or {}
	self.keep = listSet(opts.keep)
	self.reduced = opts.reduced or function() return false end
	self.dur = opts.duration or 0.14
	self.hidden = nil -- array of records while the shop is open
	self.roundHidden = false -- LobbyHUDVisibility's state, mirrored from the same RoundUIEvent signals
	self.token = 0
	local ev = ReplicatedStorage:FindFirstChild("RoundUIEvent")
	local function onRound(action)
		if action == "RoundStart" then
			if not self.player:GetAttribute("AFKMode") then
				self.roundHidden = true
				task.defer(function() self:_applyRoundHide() end)
			end
		elseif action == "ResetToLobby" or action == "Intermission" then
			self.roundHidden = false
		end
	end
	if ev then ev.OnClientEvent:Connect(onRound)
	else task.spawn(function()
		ev = ReplicatedStorage:WaitForChild("RoundUIEvent", 30)
		if ev then ev.OnClientEvent:Connect(onRound) end
	end) end
	self.player.CharacterAdded:Connect(function() self.roundHidden = false end)
	self.player:GetAttributeChangedSignal("AFKMode"):Connect(function()
		if self.player:GetAttribute("AFKMode") then self.roundHidden = false end
	end)
	return self
end

-- resolve one list entry to { kind = "child"|"gui"|"core", obj = Instance?, core = Enum? }
function H:resolve(entry)
	if self.keep[entry] then return nil end
	if entry:sub(1, 1) == "@" then
		local ok, ct = pcall(function() return Enum.CoreGuiType[entry:sub(2)] end)
		return ok and ct and { kind = "core", core = ct, name = entry } or nil
	end
	local guiName, child = entry:match("^([^/]+)/(.+)$")
	guiName = guiName or entry
	if self.keep[guiName] then return nil end
	local sg = self.pg:FindFirstChild(guiName)
	if not (sg and sg:IsA("ScreenGui")) then return nil end
	if not child then return { kind = "gui", obj = sg, name = entry } end
	local o = sg
	for part in child:gmatch("[^/]+") do
		o = o and o:FindFirstChild(part)
	end
	if o and o:IsA("GuiObject") then return { kind = "child", obj = o, gui = sg, name = entry } end
	return nil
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

-- which way an item slides: off the nearest screen edge
local function slideOffset(o, dist)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local c = o.AbsolutePosition + o.AbsoluteSize / 2
	local dl, dr, dt = c.X, vp.X - c.X, c.Y
	if dt < dl and dt < dr and dt < vp.Y * 0.2 then return UDim2.fromOffset(0, -dist) end
	if dr < dl then return UDim2.fromOffset(dist, 0) end
	return UDim2.fromOffset(-dist, 0)
end

function H:_tween(o, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(self.dur, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	table.insert(self.tweens, tw)
	return tw
end
function H:_cancel()
	for _, tw in ipairs(self.tweens or {}) do pcall(function() tw:Cancel() end) end
	self.tweens = {}
end

-- shop opened
function H:hide()
	if self.hidden then return end
	self:_cancel()
	self.token += 1
	local my = self.token
	local recs = {}
	local instant = self.reduced()
	for _, entry in ipairs(self.hideList) do
		local r = self:resolve(entry)
		if r then
			if r.kind == "core" then
				local ok, on = pcall(function() return StarterGui:GetCoreGuiEnabled(r.core) end)
				if ok and on then
					r.was = true
					pcall(function() StarterGui:SetCoreGuiEnabled(r.core, false) end)
					table.insert(recs, r)
				end
			elseif r.kind == "gui" then
				if r.obj.Enabled then
					r.was = true
					r.obj.Enabled = false
					table.insert(recs, r)
				end
			elseif r.obj.Visible then
				local o = r.obj
				r.was = true          -- what to restore (follows the HUD scripts while the shop is open)
				r.pos = o.Position
				r.fade = snapshotFade(o)
				r.off = slideOffset(o, math.max(60, o.AbsoluteSize.X * 0.6))
				table.insert(recs, r)
				r.parked = false
				r.conn = o:GetPropertyChangedSignal("Visible"):Connect(function()
					-- only "shown by someone else" matters (our own sets are always false; deferred-signal safe):
					-- LobbyHUDVisibility re-shows the lobby HUD on every Intermission tick. Remember that they want it
					-- visible (that is what close restores) and keep it hidden while the shop is open.
					if self.hidden ~= recs or not o.Visible or not r.parked then return end
					r.was = true
					o.Visible = false
				end)
				if instant then
					o.Visible = false
					r.parked = true
				else
					self:_tween(o, { Position = r.pos + r.off }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					for _, f in ipairs(r.fade) do self:_tween(f[1], { [f[2]] = 1 }) end
					task.delay(self.dur + 0.02, function()
						if my ~= self.token or self.hidden ~= recs then return end
						o.Visible = false
						-- park it, invisible, back at its real place with its real transparencies (DeviceLayout may move it)
						o.Position = r.pos
						for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
						r.parked = true
					end)
				end
			end
		end
	end
	self.hidden = recs
end

function H:_applyRoundHide()
	-- LobbyHUDVisibility hides every top-level HUD item at round start; never bring them back in a round
	for _, r in ipairs(self.lastRestored or {}) do
		if r.kind == "child" and r.gui and r.gui.Name == "HUD" and r.obj.Parent == r.gui then r.obj.Visible = false end
	end
	for _, r in ipairs(self.hidden or {}) do
		if r.kind == "child" and r.gui and r.gui.Name == "HUD" then r.was = false end
	end
end

-- shop closed (any way: X, backdrop, console B, round start, death / reset)
function H:show()
	local recs = self.hidden
	if not recs then return end
	self.hidden = nil
	self:_cancel()
	self.token += 1
	local instant = self.reduced()
	for _, r in ipairs(recs) do
		if r.conn then r.conn:Disconnect() r.conn = nil end
		if r.kind == "core" then
			pcall(function() StarterGui:SetCoreGuiEnabled(r.core, true) end)
		elseif r.kind == "gui" then
			if r.obj.Parent then r.obj.Enabled = true end
		else
			local o = r.obj
			-- home = where it really lives: its parked spot (DeviceLayout may have moved it while hidden), or the
			-- spot it had when the shop opened if the slide-out was still running
			local home = r.parked and o.Position or r.pos
			for _, f in ipairs(r.fade) do pcall(function() f[1][f[2]] = f[3] end) end
			local want = r.was
			if self.roundHidden and r.gui and r.gui.Name == "HUD" then want = false end
			if want and o.Parent then
				if instant then
					o.Position = home
					o.Visible = true
				else
					o.Position = home + r.off
					o.Visible = true
					self:_tween(o, { Position = home }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					for _, f in ipairs(r.fade) do
						pcall(function() f[1][f[2]] = 1 end)
						self:_tween(f[1], { [f[2]] = f[3] })
					end
				end
			else
				o.Position = home
				if not want then o.Visible = false end
			end
		end
	end
	self.lastRestored = recs
	task.delay(1, function() if self.lastRestored == recs then self.lastRestored = nil end end)
end

function H:isHidden() return self.hidden ~= nil end

return H
