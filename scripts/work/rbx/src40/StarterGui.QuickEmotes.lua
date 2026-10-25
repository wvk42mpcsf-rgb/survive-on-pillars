local player = game.Players.LocalPlayer
if not player then return end

-- Show emote above your head when pressing 1-4 keys
local emotes = {"👋", "😄", "🔥", "💀"}

local function showEmote(emote)
    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end
    
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 40, 0, 40)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head
    
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1,0,1,0)
    label.BackgroundTransparency = 1
    label.Text = emote
    label.TextSize = 30
    label.Parent = bb
    
    game.TweenService:Create(label, TweenInfo.new(1.5), {
        TextTransparency = 1
    }):Play()
    game.Debris:AddItem(bb, 2)
end

local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.One then showEmote(emotes[1])
    elseif input.KeyCode == Enum.KeyCode.Two then showEmote(emotes[2])
    elseif input.KeyCode == Enum.KeyCode.Three then showEmote(emotes[3])
    elseif input.KeyCode == Enum.KeyCode.Four then showEmote(emotes[4])
    end
end)
