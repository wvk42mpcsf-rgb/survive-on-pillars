local function createLootOrb()
	local orb = Instance.new("Part")
	orb.Name = "CenterLoot"
	orb.Shape = Enum.PartType.Ball
	orb.Size = Vector3.new(4, 4, 4)
	orb.Material = Enum.Material.Neon
	orb.BrickColor = BrickColor.new("Bright gold")
	orb.Anchored = true
	orb.CanCollide = false
	
	-- Glow effect
	local light = Instance.new("PointLight")
	light.Brightness = 3
	light.Range = 15
	light.Color = Color3.fromRGB(255, 200, 0)
	light.Parent = orb
	
	-- Particle effect
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxassetid://243098098"
	particles.Rate = 20
	particles.Lifetime = NumberRange.new(0.5, 1)
	particles.Speed = NumberRange.new(1, 3)
	particles.Size = NumberSequence.new(0.3, 0.8)
	particles.Transparency = NumberSequence.new(0, 1)
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 200, 0))
	particles.Parent = orb
	
	-- v76 (Tab night shift): a soft gold light beam rises from the loot so players can spot it from any pillar
	local a0 = Instance.new("Attachment")
	a0.Name = "BeamBottom"
	a0.Parent = orb
	local a1 = Instance.new("Attachment")
	a1.Name = "BeamTop"
	a1.Position = Vector3.new(0, 70, 0)
	a1.Parent = orb
	local beam = Instance.new("Beam")
	beam.Name = "LootBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Width0 = 2.2
	beam.Width1 = 0.8
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 80), Color3.fromRGB(255, 245, 190))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.6, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = orb

	return orb
end


local orb = createLootOrb()
orb.Position = Vector3.new(0, 600, 0)
orb.Parent = workspace
task.wait(0.3)
local b = orb:FindFirstChild("LootBeam")
local s = string.format("beam %s a0 %s a1 %s top %.1f enabled %s", tostring(b ~= nil), tostring(b and b.Attachment0 and b.Attachment0.Parent == orb), tostring(b and b.Attachment1 and b.Attachment1.Parent == orb), b and b.Attachment1.WorldPosition.Y or -1, tostring(b and b.Enabled))
orb:Destroy()
print(s) return s