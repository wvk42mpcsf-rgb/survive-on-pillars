-- real-engine check of the v74 animator pattern: Vide spring -> effect writes UIScale only while moving
local Vide = require(game.ReplicatedStorage.Vide)
local f = Instance.new("Frame")
local us = Instance.new("UIScale"); us.Parent = f
local writes = 0
us:GetPropertyChangedSignal("Scale"):Connect(function() writes += 1 end)
local target = Vide.source(1)
local sp
Vide.root(function()
	sp = Vide.spring(function() return target() end, 0.35, 0.65)
	target(1)
	Vide.effect(function()
		local v = sp()
		if us and us.Parent then us.Scale = v end
	end)
end)
task.wait(1)
local idle = writes
target(1.08)
task.wait(0.15)
local mid = us.Scale
task.wait(2)
local settled, w1 = us.Scale, writes
task.wait(1)
print("idle writes 1s", idle, "mid", mid, "settled", settled, "writes after settle", writes - w1)
return string.format("%d %.3f %.3f %d", idle, mid, settled, writes - w1)
