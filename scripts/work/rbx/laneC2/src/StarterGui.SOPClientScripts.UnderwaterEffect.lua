--!strict
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
if not player then return end

-- Clean up any duplicate/stale underwater effects from Lighting
for _, child in ipairs(Lighting:GetChildren()) do
    if child.Name == "UnderwaterBlur" or child.Name == "UnderwaterTint" then
        pcall(function() child:Destroy() end)
    end
end

local blur = Instance.new("BlurEffect")
blur.Name = "UnderwaterBlur"
blur.Size = 10
blur.Enabled = false
blur.Parent = Lighting

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "UnderwaterTint"
tint.Brightness = -0.06
tint.Contrast = 0.12
tint.Saturation = -0.15
tint.TintColor = Color3.fromRGB(80, 182, 208) -- SOP Test v211 deeper turquoise to match the v211 water (v210 95,205,225): shop-turquoise wash (v209 105,200,205): bright clear Caribbean-turquoise wash (v208 110,165,180; v207 70,175,205; v206 60,150,235)
tint.Enabled = false
tint.Parent = Lighting

local lastState -- (v198) forward: what update() last applied
local function disableEffects()
    if blur and blur.Parent then blur.Enabled = false end
    if tint and tint.Parent then tint.Enabled = false end
    lastState = "off"
end

local WATER_Y = -3 -- real water surface (was -14, the old glass level) so the tint actually triggers
local LOBBY_MIN_Y = 250

-- v198 (iPad perf): this ran every frame and re-wrote the blur + colour-correction properties every frame (even when
-- nothing changed). Now it checks 10x a second and only touches the effects when the state actually changes.
lastState = nil -- "off" | "under" | "drown"
local function apply(state)
    if state == lastState then return end
    lastState = state
    local active = state ~= "off"
    if blur and blur.Parent then blur.Enabled = active end
    if tint and tint.Parent then
        tint.Enabled = active
        if state == "drown" then
            -- deeper, more saturated blue so it clearly reads as drowning
            tint.TintColor = Color3.fromRGB(34, 122, 165) -- v211 (v210 40,140,180) (v209 50,140,160) (v208 55,110,130)
            tint.Brightness = -0.12
            tint.Saturation = -0.1
            tint.Contrast = 0.18
        elseif state == "under" then
            tint.TintColor = Color3.fromRGB(80, 182, 208) -- v211 (v210 95,205,225)
            tint.Brightness = -0.06
            tint.Saturation = -0.15
            tint.Contrast = 0.12
        end
    end
end

local function update()
    local camera = Workspace.CurrentCamera
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")

    -- If player is dead, in lobby, or no character, disable immediately
    if not char or not hum or hum.Health <= 0 or not root or root.Position.Y >= LOBBY_MIN_Y then
        apply("off")
        return
    end

    -- Drowning (the server marks this while you flail in the water) => strong blue wash
    local drowning = player:GetAttribute("Drowning") == true

    -- Check if camera or player is below water level in the arena
    local camY = camera and camera.CFrame.Position.Y or root.Position.Y
    local isUnder = (camY < WATER_Y or root.Position.Y < WATER_Y) and (root.Position.Y < LOBBY_MIN_Y)

    apply(drowning and "drown" or (isUnder and "under" or "off"))
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
    acc += dt
    if acc < 0.1 then return end
    acc = 0
    update()
end)

local function hookCharacter(char)
    disableEffects()
    local hum = char:WaitForChild("Humanoid", 5)
    if hum then
        hum.Died:Connect(disableEffects)
    end
end

if player.Character then hookCharacter(player.Character) end
player.CharacterAdded:Connect(hookCharacter)

