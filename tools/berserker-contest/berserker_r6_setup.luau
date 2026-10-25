-- Berserker R6 setup (Studio command bar). NOT yet tested in Studio — written from the export numbers.
-- 1) Import berserker.fbx with the 3D Importer (it holds 9 MeshParts: 6 body parts + 3 "_Glow" pieces).
-- 2) Put them in a Model named "Berserker" in Workspace, select nothing, paste this in the command bar.
-- Each MeshPart's centre is its mesh bounding-box centre, so the standard R6 Motor6D C0/C1 are shifted by
-- the offsets below (offset = bbox centre minus the standard R6 part centre, in studs, Roblox axes).
local OFF = {
  ["Head"] = Vector3.new(0.02, 0.585, -0.061),
  ["Head_Glow"] = Vector3.new(-0.0, 0.215, -0.728),
  ["Left Arm"] = Vector3.new(-0.486, 0.154, -0.276),
  ["Left Arm_Glow"] = Vector3.new(-0.354, -1.1, -0.179),
  ["Left Leg"] = Vector3.new(-0.113, 0.0, -0.109),
  ["Right Arm"] = Vector3.new(0.486, 0.22, -0.276),
  ["Right Arm_Glow"] = Vector3.new(0.354, -1.1, -0.179),
  ["Right Leg"] = Vector3.new(0.113, 0.0, -0.109),
  ["Torso"] = Vector3.new(-0.0, 0.086, 0.199),
}
local m = workspace:FindFirstChild("Berserker")
local function P(n) return m:FindFirstChild(n, true) end
local torso = P("Torso")
local R6 = { -- standard R6 part centres relative to Torso centre
  Head = Vector3.new(0,1.5,0), ["Left Arm"] = Vector3.new(-1.5,0,0), ["Right Arm"] = Vector3.new(1.5,0,0),
  ["Left Leg"] = Vector3.new(-0.5,-2,0), ["Right Leg"] = Vector3.new(0.5,-2,0) }
local base = CFrame.new(0, 5, 0)
torso.CFrame = base * CFrame.new(OFF["Torso"])
for n, c in pairs(R6) do P(n).CFrame = base * CFrame.new(c + OFF[n]) end
local function motor(name, p1, c0, c1)
  local j = Instance.new("Motor6D"); j.Name = name; j.Part0 = torso; j.Part1 = p1
  j.C0 = CFrame.new(-OFF["Torso"]) * c0
  j.C1 = CFrame.new(-OFF[p1.Name]) * c1
  j.Parent = torso
end
motor("Neck", P("Head"), CFrame.new(0,1,0,-1,0,0,0,0,1,0,1,-0), CFrame.new(0,-0.5,0,-1,0,0,0,0,1,0,1,-0))
motor("Right Shoulder", P("Right Arm"), CFrame.new(1,0.5,0,0,0,1,0,1,0,-1,-0,-0), CFrame.new(-0.5,0.5,0,0,0,1,0,1,0,-1,-0,-0))
motor("Left Shoulder", P("Left Arm"), CFrame.new(-1,0.5,0,-0,-0,-1,0,1,0,1,0,0), CFrame.new(0.5,0.5,0,-0,-0,-1,0,1,0,1,0,0))
motor("Right Hip", P("Right Leg"), CFrame.new(1,-1,0,0,0,1,0,1,0,-1,-0,-0), CFrame.new(0.5,1,0,0,0,1,0,1,0,-1,-0,-0))
motor("Left Hip", P("Left Leg"), CFrame.new(-1,-1,0,-0,-0,-1,0,1,0,1,0,0), CFrame.new(-0.5,1,0,-0,-0,-1,0,1,0,1,0,0))
-- ember glow pieces: Neon, welded to their body part (the only emissive)
for _, g in ipairs({"Head_Glow","Left Arm_Glow","Right Arm_Glow"}) do
  local gp, host = P(g), P((g:gsub("_Glow","")))
  gp.Material = Enum.Material.Neon; gp.Color = Color3.fromRGB(255,106,18)
  gp.CFrame = host.CFrame * CFrame.new(OFF[g] - OFF[host.Name])
  local w = Instance.new("WeldConstraint"); w.Part0 = host; w.Part1 = gp; w.Parent = gp
  gp.CanCollide = false; gp.Massless = true
end
for _, p in ipairs(m:GetDescendants()) do if p:IsA("MeshPart") then p.Anchored = false end end
print("Berserker R6 assembled")
