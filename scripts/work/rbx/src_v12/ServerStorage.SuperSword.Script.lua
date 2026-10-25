local tool = script.Parent
local Players = game:GetService("Players")
local db = {}

tool.Activated:Connect(function()
	local char = tool.Parent
	if not char or not char:IsA("Model") then return end
	local hum = char:FindFirstChildWhichIsA("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return end
	local me = Players:GetPlayerFromCharacter(char)
	if not me then return end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= me then
			local tc = p.Character
			if tc then
				local tr = tc:FindFirstChild("HumanoidRootPart")
				local th = tc:FindFirstChildWhichIsA("Humanoid")
				if tr and th and th.Health > 0 and (tr.Position - root.Position).Magnitude <= 10 then
					if not db[p.UserId] then
						db[p.UserId] = true
						-- th.Health = 0
						task.wait(0.3)
						db[p.UserId] = nil
					end
				end
			end
		end
	end
end)
