
local RS = game:GetService("RunService")
local ok, e = pcall(function() RS:Run() end)
print("Run()", ok, e)
local p = Instance.new("Part") p.Anchored = false p.Position = Vector3.new(0, 300, 0) p.Parent = workspace
task.wait(2)
print("part y", p.Position.Y, "IsRunning", RS:IsRunning())
local ok2, e2 = pcall(function() workspace:StepPhysics(1/60, {p}) end)
print("StepPhysics", ok2, e2, p.Position.Y)
return 0
