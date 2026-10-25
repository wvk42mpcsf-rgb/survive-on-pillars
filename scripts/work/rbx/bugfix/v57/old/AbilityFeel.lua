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
btn.MouseButton1Up:Connect(function() if down then down = false tw(sc, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end end)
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
		tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	tw(rs, 0.45, { Transparency = 1 }).Completed:Connect(function()
		if my == seq then ring.Visible = false end
	end)
end
local function cast()
	if reduced() or not btn.Visible then return end
	sc.Scale = 0.85
	tw(sc, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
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
