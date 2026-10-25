
local SSS = game:GetService("ServerScriptService")
local p = Instance.new("Part") p.Anchored = false p.Position = Vector3.new(0, 300, 0) p.Parent = workspace
local y0 = p.Position.Y
local BM = require(SSS.BotManager)
local bots = BM:fillEmptyPillars({})
BM:startBots()
task.wait(3)
print("physics: part y", y0, "->", p.Position.Y, "RunService running", game:GetService("RunService"):IsRunning())
for i, b in ipairs(bots) do if i <= 3 then
	local rt = b:FindFirstChild("HumanoidRootPart"); local h = b:FindFirstChildOfClass("Humanoid")
	print(b.Name, rt and tostring(rt.Position), rt and rt.Anchored, h and h:GetState().Name, h and h.WalkSpeed, b:GetAttribute("BotAIRunning"), b:GetAttribute("Frozen"), rt and rt:GetNetworkOwner())
end end
local BotAI = require(SSS.BotAI)
print("pillars", #BotAI.getPillars())
BM:clearBots()
return 0
