local player = game.Players.LocalPlayer
if not player then return end
local RS = game:GetService("ReplicatedStorage")
local event = RS:WaitForChild("RoundUIEvent", 10)
if not event then return end

event.OnClientEvent:Connect(function(action, text)
    if action == "RoundStart" or action == "SuddenDeath" or action == "Winner" or action == "KillFeed" then
        local char = player.Character
        if not char then return end
        local head = char:FindFirstChild("Head")
        if not head then return end
        local bb = Instance.new("BillboardGui")
        bb.Size = UDim2.new(0, 180, 0, 40)
        -- v94: stack instead of drawing on top of each other (several eliminations at once = one unreadable blob)
        local stacked = 0
        for _, other in ipairs(head:GetChildren()) do if other.Name == "SOPFloatingText" then stacked += 1 end end
        bb.Name = "SOPFloatingText"
        bb.StudsOffset = Vector3.new(0, 2.5 + math.min(stacked, 4) * 1.6, 0)
        bb.AlwaysOnTop = true
        bb.Parent = head
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1,0,1,0)
        lbl.BackgroundTransparency = 1
        lbl.Text = text or action
        lbl.TextColor3 = action == "RoundStart" and Color3.fromRGB(255,200,40) or
                          (action == "SuddenDeath" and Color3.fromRGB(255,40,20) or
                          (action == "Winner" and Color3.fromRGB(255,215,0) or Color3.fromRGB(255,100,100)))
        lbl.TextSize = 22
        lbl.Font = Enum.Font.FredokaOne
        lbl.TextStrokeTransparency = 0.3
        lbl.Parent = bb
        game.TweenService:Create(lbl, TweenInfo.new(2), {TextTransparency=1}):Play()
        game.Debris:AddItem(bb, 2.5)
    end
end)
