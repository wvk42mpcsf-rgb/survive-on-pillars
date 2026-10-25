local Players = game:GetService("Players")
local player = Players.LocalPlayer
if not player then return end

local targetFont = Enum.Font.FredokaOne

local function enforceText(inst)
	if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
		inst.Font = targetFont
	end
end

local function watchContainer(container)
	for _, desc in ipairs(container:GetDescendants()) do
		enforceText(desc)
	end
	container.DescendantAdded:Connect(enforceText)
end

local pg = player:WaitForChild("PlayerGui", 10)
if pg then
	watchContainer(pg)
end
