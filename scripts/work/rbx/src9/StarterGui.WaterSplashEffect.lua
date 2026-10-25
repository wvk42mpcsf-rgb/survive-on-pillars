local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ws = game:GetService("Workspace")

local player = game.Players.LocalPlayer

local function makeRing(pos, size, color)
    local ring = Instance.new("Part")
    ring.Name = "WaterSplashRing"
    ring.Anchored = true
    ring.CanCollide = false
    ring.CastShadow = false
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.25
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.08, size, size)
    ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
    ring.Parent = ws
    TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.04, size * 4, size * 4),
        Transparency = 1
    }):Play()
    Debris:AddItem(ring, 0.65)
end

local function makeEmitter(pos, amount, color)
    local holder = Instance.new("Part")
    holder.Name = "WaterSplashEmitter"
    holder.Anchored = true
    holder.CanCollide = false
    holder.CastShadow = false
    holder.Transparency = 1
    holder.Size = Vector3.new(1,1,1)
    holder.Position = pos
    holder.Parent = ws

    local spray = Instance.new("ParticleEmitter")
    spray.Name = "FoamSpray"
    spray.Texture = "rbxassetid://242203531"
    spray.Color = ColorSequence.new(color, Color3.fromRGB(255,255,255))
    spray.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.1),
        NumberSequenceKeypoint.new(0.35, 2.7),
        NumberSequenceKeypoint.new(1, 0)
    })
    spray.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.1),
        NumberSequenceKeypoint.new(0.7, 0.45),
        NumberSequenceKeypoint.new(1, 1)
    })
    spray.Lifetime = NumberRange.new(0.45, 0.85)
    spray.Rate = 0
    spray.Speed = NumberRange.new(18, 34)
    spray.SpreadAngle = Vector2.new(180, 65)
    spray.Acceleration = Vector3.new(0, -38, 0)
    spray.Drag = 5
    spray.LightEmission = 0.35
    spray.Parent = holder
    spray:Emit(amount)

    local mist = Instance.new("ParticleEmitter")
    mist.Name = "FineMist"
    mist.Texture = "rbxassetid://258128463"
    mist.Color = ColorSequence.new(Color3.fromRGB(190,235,255))
    mist.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.8),
        NumberSequenceKeypoint.new(1, 0)
    })
    mist.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.55),
        NumberSequenceKeypoint.new(1, 1)
    })
    mist.Lifetime = NumberRange.new(0.8, 1.4)
    mist.Rate = 0
    mist.Speed = NumberRange.new(4, 10)
    mist.SpreadAngle = Vector2.new(180, 180)
    mist.Acceleration = Vector3.new(0, 3, 0)
    mist.Drag = 8
    mist.LightEmission = 0.25
    mist.Parent = holder
    mist:Emit(math.floor(amount * 0.5))

    Debris:AddItem(holder, 1.6)
end

local function createSplash(pos, scale)
    scale = scale or 1
    local baseY = -4
    if not pos then
        local char = player and player.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            pos = Vector3.new(hrp.Position.X, baseY + 0.4, hrp.Position.Z)
        else
            pos = Vector3.new(200, baseY + 0.4, 0)
        end
    else
        pos = Vector3.new(pos.X, baseY + 0.4, pos.Z)
    end

    makeRing(pos, 4 * scale, Color3.fromRGB(170, 235, 255))
    task.delay(0.08, function()
        makeRing(pos, 2.5 * scale, Color3.fromRGB(255, 255, 255))
    end)
    makeEmitter(pos + Vector3.new(0, 1, 0), math.floor(36 * scale), Color3.fromRGB(120, 220, 255))
end

event.OnClientEvent:Connect(function(action, text)
    if action == "WaterDeath" then
        createSplash(nil, 1.3)
    end
end)

-- Local backup: splash if the local character drops below water level fast
local function hookCharacter(char)
    local hrp = char:WaitForChild("HumanoidRootPart", 5)
    if not hrp then return end
    local lastY = hrp.Position.Y
    local cooldown = 0
    game:GetService("RunService").Heartbeat:Connect(function()
        if not hrp.Parent then return end
        local y = hrp.Position.Y
        if y < -3 and lastY - y > 0.4 and os.clock() - cooldown > 1.2 then
            cooldown = os.clock()
            createSplash(hrp.Position, 1.5)
        end
        lastY = y
    end)
end

if player and player.Character then hookCharacter(player.Character) end
if player then player.CharacterAdded:Connect(hookCharacter) end

-- NOTE: the old glass OceanMeshFolder tiles are now hidden (transparency 1) and the
-- water is real terrain, so the two duplicated per-frame wave loops that moved those
-- tiles were removed — they animated 25 invisible parts every frame for no visual gain.
