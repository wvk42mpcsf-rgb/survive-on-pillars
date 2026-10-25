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
    -- v230 (Tab bug sweep): the texture id here (10636239103) was a Roblox PLACE, not an image, so it never loaded and
    -- the trail always drew untextured. The broken id is gone; the trail looks exactly as it did.
    trail.Color = ColorSequence.new(handle.Color)
    trail.Parent = attach
end

-- v199 (Tab, iPad perf): this script now runs ONCE per session (it used to be re-cloned and re-run on every respawn), so it
-- binds each new Backpack itself. The old "character ChildAdded" hook was connected after the character already existed, so
-- it never fired; it is left out so nothing new shows up.
local boundBackpacks = setmetatable({}, { __mode = "k" })
local function bindBackpack(bp)
    if not bp or boundBackpacks[bp] then return end
    boundBackpacks[bp] = true
    bp.ChildAdded:Connect(function(child)
        if child:IsA("Tool") then
            addTrail(child)
        end
    end)
end
bindBackpack(player:FindFirstChildOfClass("Backpack"))
player.ChildAdded:Connect(function(c)
    if c:IsA("Backpack") then bindBackpack(c) end
end)
