local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local BotAI = require(SSS.BotAI)
local p = BotAI.getPillars()[1]
local m = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
m.Parent = workspace
m:PivotTo(CFrame.new(p.cx, p.top + 4, p.cz))
task.wait(1)
local h, r = m.Humanoid, m.HumanoidRootPart
print("ws", h.WalkSpeed, "anch", r.Anchored, "state", h:GetState().Name, "floor", h.FloorMaterial.Name, "pos", r.Position)
h:MoveTo(r.Position + Vector3.new(8, 0, 0))
task.wait(2)
print("after MoveTo", r.Position, "movedir", h.MoveDirection, "vel", r.AssemblyLinearVelocity)
r.AssemblyLinearVelocity = Vector3.new(20, 0, 0)
task.wait(0.5)
print("after vel", r.Position)
