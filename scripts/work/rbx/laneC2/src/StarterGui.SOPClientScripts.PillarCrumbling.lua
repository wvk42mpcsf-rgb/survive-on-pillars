local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 5)
if not event then return end

local TweenService = game:GetService("TweenService")
local arena = workspace:FindFirstChild("Arena")
if not arena then return end

-- Collect outer pillar models (Outer1..Outer12)
local pillars = {}
for _, model in ipairs(arena:GetChildren()) do
    if model:IsA("Model") and model.Name:match("^Outer%d+$") then
        local parts = {}
        for _, part in ipairs(model:GetChildren()) do
            if part:IsA("BasePart") then
                table.insert(parts, part)
            end
        end
        if #parts > 0 then
            table.insert(pillars, {model = model, parts = parts})
        end
    end
end

local waterLevel = 0
local shaking = false

event.OnClientEvent:Connect(function(action, text)
    if action == "SuddenDeath" or action == "WaterRising" then
        shaking = true
        waterLevel = 0
    elseif action == "WaterLevel" then
        waterLevel = tonumber(text) or 0
    elseif action == "ResetToLobby" or action == "Winner" then
        shaking = false
        waterLevel = 0
        -- Reset pillar positions
        for _, p in ipairs(pillars) do
            for _, part in ipairs(p.parts) do
                part.Position = part.Position  -- no stored origin, we just stop shaking
            end
        end
    end
end)

-- Store original positions when shaking starts
event.OnClientEvent:Connect(function(action)
    if action == "SuddenDeath" or action == "WaterRising" then
        for _, p in ipairs(pillars) do
            for _, part in ipairs(p.parts) do
                part:SetAttribute("OriginalPos", part.Position)
            end
        end
    end
end)

-- Jitter around the stored original position (single source of truth).
task.spawn(function()
    while true do
        if shaking and waterLevel > 0 then
            local intensity = (waterLevel / 100) * 0.8
            for _, p in ipairs(pillars) do
                for _, part in ipairs(p.parts) do
                    local origPos = part:GetAttribute("OriginalPos")
                    if origPos then
                        local offset = Vector3.new(
                            (math.random() - 0.5) * intensity,
                            (math.random() - 0.5) * intensity * 0.5,
                            (math.random() - 0.5) * intensity
                        )
                        part.Position = origPos + offset
                    end
                end
            end
        end
        task.wait(0.05)
    end
end)

-- Stop jitter and reset on round end
event.OnClientEvent:Connect(function(action)
    if action == "ResetToLobby" or action == "Winner" then
        shaking = false
        waterLevel = 0
        for _, p in ipairs(pillars) do
            for _, part in ipairs(p.parts) do
                local origPos = part:GetAttribute("OriginalPos")
                if origPos then
                    part.Position = origPos
                end
            end
        end
    end
end)

-- v199 (Tab): runs once per session now (it used to restart on every respawn). As before, your respawn stops the local
-- pillar jitter until the next rise starts.
game:GetService("Players").LocalPlayer.CharacterAdded:Connect(function()
    shaking = false
    waterLevel = 0
    -- v230 (Tab bug sweep): put the pillars back where they were. Stopping mid-shake used to leave them up to 0.4 studs
    -- off on your screen until the next rise.
    for _, p in ipairs(pillars) do
        for _, part in ipairs(p.parts) do
            local origPos = part:GetAttribute("OriginalPos")
            if origPos and part.Parent then part.Position = origPos end
        end
    end
end)
