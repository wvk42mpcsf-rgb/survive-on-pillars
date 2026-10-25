-- HudFeel (Tab, Oct 10 2026, SOP Test v55): LOOK-ONLY. When your cash goes UP, the cash number pops and a green "+N"
-- floats up from under the cash box (reads leaderstats.Coins; nothing about cash, saving or the CurrencyUpdater binding
-- changes). Skips the first load after joining. Honors Reduced Motion. ROLLBACK: StarterPlayerScripts.HudFeel.Disabled = true.
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local ls = player:WaitForChild("leaderstats", 60)
local coins = ls and ls:WaitForChild("Coins", 60)
if not coins then return end
local INK = Color3.fromRGB(21, 19, 31)
local started = os.clock()
local last = coins.Value

local function bar()
	local hud = pg:FindFirstChild("HUD")
	local cc = hud and hud:FindFirstChild("CurrencyContainer")
	return cc and cc:FindFirstChild("CashBar")
end
local function fmt(n)
	if n >= 1e6 then return string.format("%.1fM", math.floor(n / 1e5) / 10) end
	if n >= 1e4 then return string.format("%.1fK", math.floor(n / 100) / 10) end
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function tw(o, t, p, st, dir) local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p) x:Play() return x end

local floats = 0
coins.Changed:Connect(function(v)
	local d = v - last
	last = v
	if d <= 0 or os.clock() - started < 6 then return end
	if player:GetAttribute("ReducedMotion") == true then return end
	local b = bar()
	if not b or not b.Visible then return end
	local view = b:FindFirstChild("AmountView") or b:FindFirstChild("Amount")
	if view then
		local sc = view:FindFirstChild("FeelScale") or Instance.new("UIScale")
		sc.Name = "FeelScale"
		sc.Parent = view
		sc.Scale = 1.25
		tw(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	if floats >= 3 then return end
	floats += 1
	local lab = Instance.new("TextLabel")
	lab.Name = "FeelCashFloat"
	lab.BackgroundTransparency = 1
	lab.AnchorPoint = Vector2.new(0.5, 0)
	lab.Position = UDim2.new(0.5, 0, 1, 2)
	lab.Size = UDim2.new(0.8, 0, 0.62, 0)
	lab.Font = Enum.Font.FredokaOne
	lab.TextScaled = true
	lab.Text = "+" .. fmt(d)
	lab.TextColor3 = Color3.fromRGB(140, 235, 60)
	lab.ZIndex = 20
	lab.Active = false
	local st = Instance.new("UIStroke")
	st.Thickness = 2.5
	st.Color = INK
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Parent = lab
	local sz = Instance.new("UITextSizeConstraint") sz.MinTextSize = 14 sz.MaxTextSize = 30 sz.Parent = lab
	lab.Parent = b
	tw(lab, 0.9, { Position = UDim2.new(0.5, 0, 1, 26) })
	task.delay(0.55, function()
		tw(lab, 0.35, { TextTransparency = 1 })
		tw(st, 0.35, { Transparency = 1 })
	end)
	task.delay(0.95, function() lab:Destroy() floats -= 1 end)
end)
