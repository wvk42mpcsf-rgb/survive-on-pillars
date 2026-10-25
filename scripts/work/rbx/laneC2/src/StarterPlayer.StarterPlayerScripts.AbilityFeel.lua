-- AbilityFeel (Tab, Oct 10 2026, SOP Test v55): LOOK-ONLY feel for the in-round ability button (KitAbilityUI.AbilityBtn).
-- Nothing about the ability, cooldown, Q binding or remotes changes. Adds: a press squish, a punch when the ability fires
-- (the cooldown overlay appears), a gold ring + pop when it's READY again (the overlay goes away), a small shake on the
-- "No target!" fail text. Honors Settings > Reduced Motion. ROLLBACK: StarterPlayerScripts.AbilityFeel.Disabled = true.
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local gui = pg:WaitForChild("KitAbilityUI", 60)
local btn = gui and gui:WaitForChild("AbilityBtn", 20)
local cd = btn and btn:WaitForChild("Cooldown", 20)
if not (btn and cd) then return end

local function reduced() return player:GetAttribute("ReducedMotion") == true end
local function tw(o, t, props, style, dir)
	local x = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local sc = btn:FindFirstChild("FeelScale") or Instance.new("UIScale")
sc.Name = "FeelScale"
sc.Scale = 1
sc.Parent = btn

-- press squish (same feel as the HUD tiles / shop buttons)
local down = false
btn.MouseButton1Down:Connect(function() down = true tw(sc, 0.07, { Scale = 0.9 }) end)
btn.MouseButton1Up:Connect(function() if down then down = false tw(sc, 0.14, { Scale = 1 }, Enum.EasingStyle.Back) end end)
btn.MouseLeave:Connect(function() if down then down = false tw(sc, 0.2, { Scale = 1 }) end end)

-- READY ring
local ring = Instance.new("Frame")
ring.Name = "FeelReadyRing"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.Size = UDim2.fromScale(1, 1)
ring.BackgroundTransparency = 1
ring.ZIndex = 15
ring.Visible = false
ring.Active = false
ring.Parent = btn
local rc = Instance.new("UICorner") rc.CornerRadius = UDim.new(0, 18) rc.Parent = ring
local rs = Instance.new("UIStroke") rs.Thickness = 4 rs.Color = Color3.fromRGB(255, 226, 58) rs.Parent = ring

local seq = 0
local function ready()
	if not btn.Visible then return end
	seq += 1
	local my = seq
	ring.Visible = true
	ring.Size = UDim2.fromScale(1, 1)
	rs.Transparency = 0
	if not reduced() then
		tw(ring, 0.45, { Size = UDim2.fromScale(1.5, 1.5) })
		sc.Scale = 1.15
		tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	tw(rs, 0.45, { Transparency = 1 }).Completed:Connect(function()
		if my == seq then ring.Visible = false end
	end)
end
local function cast()
	if reduced() or not btn.Visible then return end
	sc.Scale = 0.85
	tw(sc, 0.15, { Scale = 1 }, Enum.EasingStyle.Back)
end
local was = cd.Visible
cd:GetPropertyChangedSignal("Visible"):Connect(function()
	local now = cd.Visible
	if now and not was then cast() elseif was and not now then ready() end
	was = now
end)

-- "No target!" shake
task.spawn(function()
	local toast = btn:WaitForChild("AbilityFailToast", 30)
	if not toast then return end
	toast:GetPropertyChangedSignal("Text"):Connect(function()
		if reduced() or toast.Text == "" then return end
		task.spawn(function()
			for _, r in ipairs({ -6, 6, -4, 4, 0 }) do
				toast.Rotation = r
				task.wait(0.04)
			end
		end)
	end)
end)

-- v57: Necromancer's skeleton charges as a small badge on the button ("x3"), so "Can't raise right now!" makes sense.
local badge = Instance.new("TextLabel")
badge.Name = "FeelChargeBadge"
badge.AnchorPoint = Vector2.new(0, 1)
badge.Position = UDim2.new(0, -6, 1, 6)
badge.Size = UDim2.fromOffset(34, 22)
badge.BackgroundColor3 = Color3.fromRGB(40, 36, 60)
badge.Font = Enum.Font.FredokaOne
badge.TextSize = 15
badge.TextColor3 = Color3.new(1, 1, 1)
badge.ZIndex = 16
badge.Visible = false
badge.Parent = btn
local bc = Instance.new("UICorner") bc.CornerRadius = UDim.new(0, 8) bc.Parent = badge
local bs = Instance.new("UIStroke") bs.Thickness = 2 bs.Color = Color3.fromRGB(21, 19, 31) bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border bs.Parent = badge
local function refreshBadge()
	local n = player:GetAttribute("SkeletonCharges")
	local isNecro = player:GetAttribute("CurrentKit") == "Necromancer"
	badge.Visible = isNecro and type(n) == "number"
	if badge.Visible then
		badge.Text = "x" .. tostring(n)
		badge.BackgroundColor3 = n > 0 and Color3.fromRGB(60, 170, 90) or Color3.fromRGB(90, 90, 100)
	end
end
player:GetAttributeChangedSignal("SkeletonCharges"):Connect(refreshBadge)
player:GetAttributeChangedSignal("CurrentKit"):Connect(refreshBadge)
refreshBadge()

-- v57: Phantom sees that they're invisible (a soft purple screen edge + "INVISIBLE" over the button while Phased)
local phase = Instance.new("TextLabel")
phase.Name = "FeelPhased"
phase.AnchorPoint = Vector2.new(0.5, 1)
phase.Position = UDim2.new(0.5, 0, 0, -36)
phase.Size = UDim2.fromOffset(150, 26)
phase.BackgroundTransparency = 1
phase.Font = Enum.Font.FredokaOne
phase.TextSize = 18
phase.Text = "👻 INVISIBLE"
phase.TextColor3 = Color3.fromRGB(200, 170, 255)
phase.TextStrokeColor3 = Color3.fromRGB(21, 19, 31)
phase.TextStrokeTransparency = 0
phase.ZIndex = 17
phase.Visible = false
phase.Parent = btn
local edge = Instance.new("Frame")
edge.Name = "FeelPhaseEdge"
edge.Size = UDim2.fromScale(1, 1)
edge.BackgroundTransparency = 1
edge.Visible = false
edge.Active = false
edge.Parent = gui
local es = Instance.new("UIStroke") es.Thickness = 18 es.Color = Color3.fromRGB(150, 110, 255) es.Transparency = 0.55 es.Parent = edge
local charConn
local function bindChar(char)
	if charConn then charConn:Disconnect() charConn = nil end
	phase.Visible = false edge.Visible = false
	if not char then return end
	charConn = char:GetAttributeChangedSignal("Phased"):Connect(function()
		local on = char:GetAttribute("Phased") == true
		phase.Visible = on
		edge.Visible = on
	end)
end
player.CharacterAdded:Connect(bindChar)
if player.Character then bindChar(player.Character) end
