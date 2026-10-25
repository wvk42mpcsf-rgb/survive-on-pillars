local p = Instance.new("Part"); p.Shape = Enum.PartType.Wedge; p.Size = Vector3.new(2, 4, 4); p.Anchored = true; p.CFrame = CFrame.new(0, 600, 0); p.Parent = workspace
task.wait(0.2)
local function top(z) local r = workspace:Raycast(Vector3.new(0, 610, z), Vector3.new(0, -20, 0)) return r and (r.Position.Y - 600) end
local s = string.format("height at z=+1.5: %.2f, z=-1.5: %.2f", top(1.5) or -99, top(-1.5) or -99)
p:Destroy() print(s) return s