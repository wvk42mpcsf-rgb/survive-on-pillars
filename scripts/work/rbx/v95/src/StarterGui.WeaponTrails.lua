local player = game.Players.LocalPlayer
if not player then return end

local function addTrail(tool)
    local handle = tool:WaitForChild("Handle", 2)
    if not handle then return end
    
    -- Remove existing trail
    for _, child in ipairs(handle:GetChildren()) do
        if child.Name == "TrailAttachment" then
            child:Destroy()
        end
    end
    
    local attach = Instance.new("Attachment")
    attach.Name = "TrailAttachment"
    attach.Parent = handle
    
    local trail = Instance.new("Trail")
    trail.Attachment0 = attach
    trail.Lifetime = 0.3
    trail.MinLength = 0.1
    trail.MaxLength = 1.5
    trail.LightEmission = 0.5
    trail.Texture = "rbxassetid://10636239103"
    trail.Color = ColorSequence.new(handle.Color)
    trail.Parent = attach
end

-- Watch backpack for tools
player.Backpack.ChildAdded:Connect(function(child)
    if child:IsA("Tool") then
        addTrail(child)
    end
end)

-- Also check character when they equip
player.CharacterAdded:Connect(function(char)
    char.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            addTrail(child)
        end
    end)
end)
