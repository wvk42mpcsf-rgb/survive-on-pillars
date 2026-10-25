-- test stub for ReplicatedStorage.DeviceProfile (the real one measures probe frames that the fake runtime cannot lay out)
local T = _G.TEST_DP or {}
local DP = {}
local ev = Instance.new("BindableEvent")
DP.Changed = ev.Event
DP.Viewport = T.vp or Vector2.new(844, 390)
DP.Safe = T.safe or { Left = 47, Top = 0, Right = 47, Bottom = 21 }
DP.HudScale = 0.7
DP.IsTouch = true
function DP.jumpRect()
	local vp = DP.Viewport
	local small = math.min(vp.X, vp.Y) <= 500
	local s = small and 70 or 120
	return Vector2.new(vp.X - (small and 95 or 170) - DP.Safe.Right, vp.Y - (small and 90 or 210) - DP.Safe.Bottom), Vector2.new(s, s), true
end
function DP.toLocal(_, p) return p end
function DP.onChange(fn) fn() return ev.Event:Connect(fn) end
function DP._fire() ev:Fire() end
return DP
